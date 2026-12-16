"""
Makes the shipped wanted-level music: four loops (low, mid, high, lockon) and a stinger.

Everything is synthesized here from sine, saw and noise, so the music is original and free to ship.
Filters and reverb are applied in the frequency domain on the whole loop, which wraps their tails
around to the start, so each loop repeats without a seam.

The styles follow an analysis of four reference tracks (kept outside the repository), as a style guide only:
    low     120 BPM, dark and muffled, sub bass and pads, a soft backbeat, G with an F sharp leading tone
    mid     130 BPM, a syncopated synth bass pulse over a C drone, Phrygian neighbours, no drum kit
    high    105 BPM, a galloping distorted rock feel in E, double kick and palm-muted chugs
    lockon  174 BPM, a breakbeat with bright cymbals, a deep reese bass and gliding leads, E against F

Each loop is levelled to a loudness target with a true peak ceiling, a little louder each tier up.
Needs numpy and ffmpeg (with libvorbis and the ebur128 filter). Run from anywhere:
    python3 make_loops.py
"""
import os
import re
import subprocess
import sys
import tempfile
import wave

import numpy as np

RATE = 32000
HERE = os.path.dirname(os.path.abspath(__file__))
rng = np.random.default_rng(1312)

# How hard each tier is saturated before levelling: more glue and less crest as the heat rises
GLUE = {"low": 1.2, "mid": 1.6, "high": 2.6, "lockon": 4.0, "stinger": 1.5}
# Integrated loudness targets in LUFS, and the true peak ceiling in dBTP
TARGETS = {"low": -13.0, "mid": -12.5, "high": -12.0, "lockon": -11.5, "stinger": -12.0}
CEILING_DBTP = -1.0

TEMPO = {"low": 120, "mid": 130, "high": 105, "lockon": 174}
BARS = 16


def hz(midi):
	return 440.0 * 2 ** ((midi - 69) / 12)


# ---------------------------------------------------------------- building blocks

def env(length, attack, decay):
	t = np.arange(length) / RATE
	shape = np.exp(-t / max(decay, 1e-4))
	if attack > 0:
		shape *= np.minimum(1.0, t / attack)
	return shape


def gate(length, attack, release):
	"""Flat sustain with a short fade in and out."""
	n = np.arange(length)
	up = np.minimum(1.0, n / max(1, attack * RATE))
	down = np.minimum(1.0, (length - n) / max(1, release * RATE))
	return up * down


def osc(freqs, shape="sine", width=0.5):
	"""An oscillator following a per-sample frequency array, so notes can glide."""
	phase = np.cumsum(freqs) / RATE
	if shape == "sine":
		return np.sin(2 * np.pi * phase)
	if shape == "saw":
		return 2 * (phase % 1.0) - 1
	if shape == "square":
		return np.where(phase % 1.0 < width, 1.0, -1.0)
	if shape == "tri":
		return 2 * np.abs(2 * (phase % 1.0) - 1) - 1
	raise ValueError(shape)


def tone(freq, length, shape="sine", width=0.5):
	return osc(np.full(length, freq), shape, width)


def glide_line(notes, total, glide):
	"""A frequency curve through (start sample, midi) notes, sliding into each over `glide` seconds, wrapping."""
	freqs = np.zeros(total)
	notes = sorted(notes)
	for index, (start, midi) in enumerate(notes):
		end = notes[index + 1][0] if index + 1 < len(notes) else total
		freqs[int(start):int(end)] = hz(midi)
	# Smooth in log frequency with a circular window, which makes the slides
	width = max(1, int(glide * RATE))
	kernel = np.zeros(total)
	kernel[:width] = 1 / width
	log_freqs = np.log(np.maximum(freqs, 1))
	smooth = np.fft.irfft(np.fft.rfft(log_freqs) * np.fft.rfft(kernel), total)
	return np.exp(smooth)


def place(bus, sound, at):
	at = int(at) % len(bus)
	end = at + len(sound)
	if end <= len(bus):
		bus[at:end] += sound
	else:
		cut = len(bus) - at
		bus[at:] += sound[:cut]
		bus[:end - len(bus)] += sound[cut:]


def spectral(bus, low=None, high=None, slope=4):
	"""Circular band filter: gentle slopes, no seam."""
	spec = np.fft.rfft(bus)
	freqs = np.fft.rfftfreq(len(bus), 1 / RATE)
	gain = np.ones_like(freqs)
	if low:
		gain *= 1 / np.sqrt(1 + (low / np.maximum(freqs, 1)) ** slope)
	if high:
		gain *= 1 / np.sqrt(1 + (freqs / high) ** slope)
	return np.fft.irfft(spec * gain, len(bus))


def reverb(bus, seconds, mix, low=200, high=5000):
	"""Circular convolution with a decaying noise tail."""
	length = int(seconds * RATE)
	tail = rng.standard_normal(length) * np.exp(-np.arange(length) / (RATE * seconds / 5))
	tail = spectral(np.pad(tail, (0, max(0, len(bus) - length)))[:len(bus)], low=low, high=high)
	tail /= np.sqrt(np.sum(tail ** 2))
	wet = np.fft.irfft(np.fft.rfft(bus) * np.fft.rfft(tail), len(bus))
	return bus + wet * mix


def drive(signal, amount):
	return np.tanh(signal * amount) / np.tanh(amount)


def noise(length, low=None, high=None):
	return spectral(rng.standard_normal(length), low=low, high=high)


# ---------------------------------------------------------------- drums

def kick(punch=1.0, drop=0.04, low=45, decay=0.18):
	n = int(0.4 * RATE)
	t = np.arange(n) / RATE
	freq = low + 100 * np.exp(-t / drop)
	return osc(freq) * env(n, 0.001, decay) * punch


def snare(tone_hz=190, bright=9000, decay=0.07):
	n = int(0.25 * RATE)
	body = tone(tone_hz, n) * env(n, 0.001, 0.05)
	return noise(n, 1500, bright) * env(n, 0.001, decay) * 0.9 + body * 0.6


def hat(open_hat=False, low=7000):
	n = int((0.22 if open_hat else 0.05) * RATE)
	return noise(n, low) * env(n, 0.0005, 0.07 if open_hat else 0.014) * 0.5


def cymbal(length=1.6, low=4000):
	n = int(length * RATE)
	return noise(n, low) * env(n, 0.001, length / 3) * 0.6


def tick(freq=3000):
	n = int(0.03 * RATE)
	return noise(n, freq, freq * 2) * env(n, 0.0005, 0.006)


# ---------------------------------------------------------------- tiers

def low():
	"""Lying low: dark pads and a gliding sub, a soft backbeat, everything behind a curtain."""
	bpm = TEMPO["low"]
	beat = 60 / bpm * RATE
	step = beat / 4
	bar = beat * 4
	total = int(round(bar * BARS))
	drums, bass, pads, bells = (np.zeros(total) for _ in range(4))
	# G minor, i VI iv V, the V carrying the F sharp
	roots = [43, 39, 36, 38]
	chords = {43: [55, 58, 62], 39: [55, 58, 63], 36: [55, 60, 63], 38: [54, 57, 62]}
	bass_notes = []
	pad_lines = [[], [], []]
	for bar_index in range(BARS):
		start = bar_index * bar
		root = roots[(bar_index // 2) % 4]
		bass_notes.append((start, root - 12))
		bass_notes.append((start + 10 * step, root - 12 + (7 if bar_index % 2 else 0)))
		for voice, midi in enumerate(chords[root]):
			pad_lines[voice].append((start, midi))
		thin = bar_index % 8 in (2, 3)
		for s in range(16):
			at = start + s * step
			if s == 0 or s == 12 or (s == 15 and bar_index % 2 == 1):
				place(drums, kick(0.75 if s else 0.9, drop=0.05, low=42, decay=0.22), at)
			if s in (4, 12) and not thin:
				place(drums, spectral(snare(170, 4000, 0.09), high=3000) * 0.45, at)
			if s in (3, 7, 11, 14) and rng.random() < 0.6:
				place(drums, tick(2200) * 0.25, at)
		if bar_index % 2 == 0:
			note = chords[root][rng.integers(0, 3)] + 12
			n = int(1.5 * RATE)
			partials = sum(tone(hz(note) * ratio, n) * amp * env(n, 0.002, 0.6 / ratio) for ratio, amp in ((1, 1), (2.76, 0.4), (5.4, 0.15)))
			place(bells, partials * 0.35, start + 6 * step)
	sub = osc(glide_line(bass_notes, total, 0.12))
	bass += sub * 0.6 + osc(glide_line(bass_notes, total, 0.12) * 2, "tri") * 0.5
	for line in pad_lines:
		freqs = glide_line(line, total, 0.35)
		pads += (osc(freqs, "saw") + osc(freqs * 1.005, "saw") + osc(freqs * 0.995, "saw")) / 3
	# A slow swell in the second half, from the low end rather than the drums
	swell = 0.8 + 0.25 * np.clip(np.sin(np.pi * (np.arange(total) / total - 0.45) * 2), 0, 1)
	drums = spectral(drums, low=30, high=5000)
	bass = spectral(bass, low=28, high=250) * swell
	pads = spectral(pads, low=90, high=700)
	bells = spectral(bells, low=600, high=4000)
	mix = drums * 0.8 + bass * 0.7 + pads * 0.28 + bells * 0.22
	mix = reverb(mix, 1.6, 0.25, high=2500)
	return spectral(mix, high=2600)


def mid():
	"""Moderate heat: a pushing synth bass pulse over a C drone, no kit, Phrygian rub."""
	bpm = TEMPO["mid"]
	beat = 60 / bpm * RATE
	step = beat / 4
	bar = beat * 4
	total = int(round(bar * BARS))
	pulse, sub, drone, seq, fx = (np.zeros(total) for _ in range(5))
	pattern = (0, 2, 5, 6, 10, 13)
	# The root stays on C, with the C sharp and B neighbours as the tension
	neighbours = [36, 36, 37, 36, 36, 36, 35, 36]
	arp = [60, 63, 67, 61, 60, 63, 66, 59]
	for bar_index in range(BARS):
		start = bar_index * bar
		root = neighbours[bar_index % 8]
		for s in pattern:
			at = start + s * step
			length = int(step * (1.6 if s in (5, 13) else 0.9))
			note = root + (12 if s == 6 and bar_index % 2 else 0)
			body = (tone(hz(note), length, "saw") * 0.7 + tone(hz(note) * 0.5, length, "square") * 0.3)
			body = body * env(length, 0.002, length / RATE * 0.7)
			accent = 1.0 if s in (0, 10) else 0.75
			place(pulse, body * accent, at)
			place(sub, tone(hz(root), length) * gate(length, 0.004, 0.03) * accent, at)
		for s in range(16):
			if rng.random() < 0.75:
				length = int(step * 0.8)
				note = arp[(s + bar_index) % 8] + (12 if s % 4 == 3 else 0)
				place(seq, tone(hz(note), length, "square", 0.3) * env(length, 0.002, 0.05) * 0.5, start + s * step)
		if bar_index % 3 == 2:
			for s in (6, 14):
				place(fx, hat(open_hat=s == 14, low=6000) * 0.8, start + s * step)
	t = np.arange(total) / RATE
	drone += sum(osc(np.full(total, hz(m)) * detune, "saw") for m in (36, 43, 48) for detune in (0.997, 1.003)) / 6
	drone *= 0.85 + 0.15 * np.sin(2 * np.pi * t / (total / RATE / 2))
	pulse = spectral(pulse, low=50, high=1400)
	sub = spectral(sub, low=40, high=160)
	drone = spectral(drone, low=60, high=1200)
	seq = spectral(seq, low=400, high=3500)
	fx = spectral(fx, low=5000)
	mix = pulse * 0.6 + sub * 0.55 + drone * 0.22 + seq * 0.16 + fx * 0.35
	return reverb(mix, 1.2, 0.2, high=4000)


def high():
	"""High heat: a galloping, distorted rock feel, double kick under palm-muted chugs."""
	bpm = TEMPO["high"]
	beat = 60 / bpm * RATE
	step = beat / 4
	bar = beat * 4
	total = int(round(bar * BARS))
	drums, guitar, bass, crash = (np.zeros(total) for _ in range(4))
	# E5, E5, C5, D5, the usual climb back home
	roots = [40, 40, 36, 38]
	gallop = [s for b in range(4) for s in (b * 4, b * 4 + 2, b * 4 + 3)]
	for bar_index in range(BARS):
		start = bar_index * bar
		root = roots[bar_index % 4]
		breakdown = bar_index in (8, 9)
		if bar_index % 4 == 0:
			place(crash, cymbal(2.0, 3500), start)
		for s in range(16):
			at = start + s * step
			if not breakdown:
				if s in gallop:
					place(drums, kick(0.85, drop=0.02, low=55, decay=0.09), at)
					place(drums, hat(low=6000) * (0.9 if s % 4 == 0 else 0.6), at)
				if s in (4, 12):
					place(drums, snare(200, 10000, 0.1) * 1.1, at)
				elif s in gallop and rng.random() < 0.3:
					place(drums, snare(200, 10000, 0.05) * 0.3, at)
			length = int(step * (0.95 if s in (0, 8) else 0.55))
			if s in gallop or s in (0, 8):
				chord = sum(tone(hz(root + 12 + interval) * detune, length, "saw") for interval in (0, 7, 12) for detune in (0.996, 1.004))
				muted = s not in (0, 8)
				shape = env(length, 0.002, 0.06 if muted else 0.3)
				place(guitar, chord * shape * (0.7 if muted else 1.0), at)
				place(bass, tone(hz(root), length, "saw") * env(length, 0.003, 0.12), at)
		if breakdown:
			# The band drops out and one chord rings
			length = int(bar)
			chord = sum(tone(hz(root + 12 + interval) * detune, length, "saw") for interval in (0, 7, 12) for detune in (0.996, 1.004))
			place(guitar, chord * env(length, 0.005, 1.2) * 0.8, start)
		if bar_index == 9:
			for s in range(8, 16):
				place(drums, snare(210 + s * 6, 10000, 0.06) * (0.4 + s * 0.05), start + s * step)
	guitar = spectral(drive(spectral(guitar, low=80, high=5000) * 1.0, 5.0), low=90, high=4200)
	bass = spectral(drive(bass, 2.0), low=45, high=600)
	drums = spectral(drums, low=40, high=12000)
	crash = spectral(crash, low=3000)
	mix = drums * 0.75 + guitar * 0.34 + bass * 0.55 + crash * 0.3
	return reverb(mix, 0.9, 0.12, high=6000)


def lockon():
	"""Locked on: a 174 breakbeat with bright cymbals, a reese bass and gliding leads, E pushed against F."""
	bpm = TEMPO["lockon"]
	beat = 60 / bpm * RATE
	step = beat / 4
	bar = beat * 4
	total = int(round(bar * BARS))
	drums, cymbals, lead_bus = (np.zeros(total) for _ in range(3))
	bass_notes = []
	lead_notes = []
	kicks = [(0, 10), (0, 7, 10), (0, 10, 14), (0, 3, 10)]
	for bar_index in range(BARS):
		start = bar_index * bar
		drum_break = bar_index in (8, 9)
		root = 41 if bar_index % 4 == 3 else 40
		bass_notes.append((start, root - 12))
		if bar_index % 2:
			bass_notes.append((start + 12 * step, root - 12 + 3))
		if bar_index % 8 == 0:
			place(cymbals, cymbal(2.4, 5000) * 1.1, start)
		for s in range(16):
			at = start + s * step
			if s in kicks[bar_index % 4]:
				place(drums, kick(0.9, drop=0.025, low=50, decay=0.12), at)
			if s in (4, 12):
				place(drums, snare(220, 12000, 0.09) * 1.1, at)
			elif s % 2 == 1 and rng.random() < (0.55 if drum_break else 0.3):
				place(drums, snare(240, 12000, 0.04) * 0.35, at)
			if s % 2 == 1:
				place(cymbals, hat(open_hat=s in (7, 15), low=8000) * (0.9 if s % 4 == 3 else 0.6), at)
			elif drum_break:
				place(cymbals, hat(low=9000) * 0.4, at)
		# The gliding lead sings over the break and the last phrase
		if drum_break or bar_index >= 12:
			for s, note in ((0, 64), (6, 65), (10, 71), (14, 67)):
				lead_notes.append((start + s * step, note + (12 if bar_index % 2 else 0)))
		elif not lead_notes or lead_notes[-1][1] != 0:
			lead_notes.append((start, 0))
	# Reese: two detuned saws over a sine sub, the bass drops out for the break
	freqs = glide_line(bass_notes, total, 0.05)
	reese = (osc(freqs * 2 * 0.993, "saw") + osc(freqs * 2 * 1.007, "saw")) / 2
	bass = spectral(drive(reese, 1.8), low=60, high=900) * 0.6 + osc(freqs) * 0.45
	silent = np.ones(total)
	silent[int(8 * bar):int(10 * bar)] = 0.15
	silent = spectral(silent, high=20)
	bass *= silent
	# The lead: a sine and a soft saw, gliding, only where it has notes
	lead_freqs = glide_line([(at, note if note else 64) for at, note in lead_notes], total, 0.08)
	lead_on = np.zeros(total)
	for index, (at, note) in enumerate(lead_notes):
		end = lead_notes[index + 1][0] if index + 1 < len(lead_notes) else total
		if note:
			lead_on[int(at):int(end)] = 1
	lead_on = spectral(lead_on, high=8)
	lead_bus += (osc(lead_freqs) * 0.6 + osc(lead_freqs, "saw") * 0.3) * np.clip(lead_on, 0, 1)
	drums = spectral(drums, low=35, high=14000)
	cymbals = spectral(cymbals, low=6000)
	lead_bus = spectral(lead_bus, low=400, high=2500)
	mix = drums * 0.8 + cymbals * 0.55 + bass * 0.6 + lead_bus * 0.25
	return reverb(mix, 1.0, 0.12, high=9000)


def stinger():
	"""A keyless hit for a change up a tier: a sub drop, a snare crack and a crash."""
	length = int(2.2 * RATE)
	bus = np.zeros(length)
	n = int(1.2 * RATE)
	t = np.arange(n) / RATE
	boom = osc(35 + 110 * np.exp(-t / 0.06)) * env(n, 0.001, 0.45)
	bus[:n] += boom
	place(bus, snare(180, 12000, 0.12) * 0.9, 0)
	place(bus, cymbal(2.0, 3000) * 0.8, 0)
	bus = spectral(bus, low=25, high=14000)
	# Fade to silence well before the end, so nothing wraps back to the start
	bus *= np.minimum(1.0, (length - np.arange(length)) / (0.6 * RATE))
	return bus


BUILDERS = {"low": low, "mid": mid, "high": high, "lockon": lockon, "stinger": stinger}


# ---------------------------------------------------------------- levelling

def oversampled(signal, factor=4):
	"""Circular FFT upsampling, to see the peaks between samples."""
	spec = np.fft.rfft(signal)
	padded = np.zeros(len(signal) * factor // 2 + 1, dtype=complex)
	padded[:len(spec)] = spec
	return np.fft.irfft(padded, len(signal) * factor) * factor


def limit(signal, ceiling):
	"""A circular, look-around limiter: holds the gain down a few milliseconds either side of every true peak."""
	peaks = np.abs(oversampled(signal)).reshape(-1, 4).max(axis=1)
	need = np.minimum(1.0, ceiling / np.maximum(peaks, 1e-9))
	width = int(0.004 * RATE)
	padded = np.concatenate([need[-width:], need, need[:width]])
	held = np.lib.stride_tricks.sliding_window_view(padded, 2 * width + 1).min(axis=1)
	kernel = np.zeros(len(signal))
	window = np.hanning(2 * width + 1)
	window /= window.sum()
	kernel[:len(window)] = window
	kernel = np.roll(kernel, -width)
	smooth = np.fft.irfft(np.fft.rfft(held) * np.fft.rfft(kernel), len(signal))
	return signal * np.minimum(smooth, held * 1.0 + 0.0)


def write_wav(path, audio):
	with wave.open(path, "wb") as out:
		out.setnchannels(1)
		out.setsampwidth(2)
		out.setframerate(RATE)
		out.writeframes((np.clip(audio, -1, 1) * 32767).astype("<i2").tobytes())


def measure(path):
	"""Integrated loudness (LUFS) and true peak (dBTP), from ffmpeg's EBU R128 meter."""
	result = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True)
	summary = result.stderr[result.stderr.rfind("Summary:"):]
	loudness = float(re.search(r"I:\s+(-?[\d.]+) LUFS", summary).group(1))
	peak = float(re.search(r"Peak:\s+(-?[\d.]+|-inf) dBFS", summary).group(1))
	return loudness, peak


def encode(path_wav, target):
	subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path_wav, "-c:a", "libvorbis", "-q:a", "3", target], check=True)


def level(name, audio, folder):
	"""
	Gain to the loudness target and limit to the ceiling, measured on the encoded file, since Vorbis adds a little
	overshoot of its own. A few rounds until both hold.
	"""
	target_lufs = TARGETS[name]
	ceiling_db = CEILING_DBTP - 0.5
	audio = drive(audio / (np.max(np.abs(audio)) + 1e-9), GLUE[name]) * 0.5
	path_wav = os.path.join(folder, f"{name}.wav")
	target = os.path.join(HERE, f"{name}.ogg")
	for _ in range(16):
		limited = limit(audio, 10 ** (ceiling_db / 20))
		write_wav(path_wav, limited)
		encode(path_wav, target)
		loudness, peak = measure(target)
		if abs(loudness - target_lufs) < 0.3 and peak <= CEILING_DBTP:
			break
		if peak > CEILING_DBTP:
			ceiling_db -= peak - CEILING_DBTP + 0.1
		audio = audio * 10 ** ((target_lufs - loudness) / 20)
	return limited, loudness, peak


def main():
	with tempfile.TemporaryDirectory() as folder:
		for name, build in BUILDERS.items():
			audio, loudness, peak = level(name, build(), folder)
			seconds = len(audio) / RATE
			size = os.path.getsize(os.path.join(HERE, f"{name}.ogg")) // 1024
			print(f"{name:8} {seconds:5.1f} s  {loudness:6.1f} LUFS  {peak:5.1f} dBTP  {size} KB")


if __name__ == "__main__":
	sys.exit(main())
