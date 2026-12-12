"""
Makes the shipped wanted-level music loops: low, mid, high and lockon.

Everything is synthesized here from sine, saw and noise, so the loops are original and free to ship.
Filters and reverb are applied in the frequency domain on the whole loop, which wraps their tails
around to the start, so each file loops without a seam.

Needs numpy and ffmpeg (with libvorbis). Run from anywhere:
    python3 make_loops.py
"""
import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

RATE = 32000
HERE = os.path.dirname(os.path.abspath(__file__))
rng = np.random.default_rng(1312)

# A minor. Bars walk i, VI, VII, i, the usual chase loop; lockon leans on the flat second.
A2 = 110.0


def hz(semitones, base=A2):
	return base * 2 ** (semitones / 12)


def env(length, attack, decay):
	t = np.arange(length) / RATE
	shape = np.exp(-t / max(decay, 1e-4))
	if attack > 0:
		shape *= np.minimum(1.0, t / attack)
	return shape


def saw(freq, length):
	t = np.arange(length) / RATE
	return 2 * ((t * freq) % 1.0) - 1


def square(freq, length, width=0.5):
	t = np.arange(length) / RATE
	return np.where((t * freq) % 1.0 < width, 1.0, -1.0)


def sine(freq, length):
	t = np.arange(length) / RATE
	return np.sin(2 * np.pi * freq * t)


def place(bus, sound, at):
	at = int(at) % len(bus)
	end = at + len(sound)
	if end <= len(bus):
		bus[at:end] += sound
	else:
		cut = len(bus) - at
		bus[at:] += sound[:cut]
		bus[:end - len(bus)] += sound[cut:]


def spectral(bus, low=None, high=None):
	"""Circular band filter: gentle slopes, no seam."""
	spec = np.fft.rfft(bus)
	freqs = np.fft.rfftfreq(len(bus), 1 / RATE)
	gain = np.ones_like(freqs)
	if low:
		gain *= 1 / np.sqrt(1 + (low / np.maximum(freqs, 1)) ** 4)
	if high:
		gain *= 1 / np.sqrt(1 + (freqs / high) ** 4)
	return np.fft.irfft(spec * gain, len(bus))


def reverb(bus, seconds, mix):
	"""Circular convolution with a decaying noise tail."""
	length = int(seconds * RATE)
	tail = rng.standard_normal(length) * np.exp(-np.arange(length) / (RATE * seconds / 5))
	tail = spectral(np.pad(tail, (0, max(0, len(bus) - length)))[:len(bus)], low=200, high=5000)
	tail /= np.sqrt(np.sum(tail ** 2))
	wet = np.fft.irfft(np.fft.rfft(bus) * np.fft.rfft(tail), len(bus))
	return bus + wet * mix


def kick(punch=1.0):
	n = int(0.35 * RATE)
	t = np.arange(n) / RATE
	freq = 45 + 90 * np.exp(-t / 0.04)
	phase = 2 * np.pi * np.cumsum(freq) / RATE
	return np.sin(phase) * env(n, 0.001, 0.18) * punch


def snare():
	n = int(0.25 * RATE)
	noise = spectral(rng.standard_normal(n), low=1500, high=9000) * env(n, 0.001, 0.07)
	body = sine(190, n) * env(n, 0.001, 0.05)
	return noise * 0.9 + body * 0.6


def hat(open_hat=False):
	n = int((0.18 if open_hat else 0.05) * RATE)
	noise = spectral(rng.standard_normal(n), low=7000)
	return noise * env(n, 0.0005, 0.06 if open_hat else 0.012) * 0.5


def tom(freq):
	n = int(0.3 * RATE)
	t = np.arange(n) / RATE
	f = freq * (1 + 0.5 * np.exp(-t / 0.03))
	return np.sin(2 * np.pi * np.cumsum(f) / RATE) * env(n, 0.001, 0.12)


def bass_note(freq, length):
	tone = saw(freq, length) * 0.7 + square(freq / 2, length) * 0.3
	return tone * env(length, 0.003, length / RATE * 0.9)


def stab(chord, length):
	tone = sum(square(f, length, 0.3) + saw(f * 1.004, length) for f in chord) / (2 * len(chord))
	return tone * env(length, 0.004, 0.09)


def pad(chord, length):
	tone = sum(saw(f, length) + saw(f * 1.006, length) + saw(f * 0.994, length) for f in chord) / (3 * len(chord))
	fade = np.minimum(1.0, np.arange(length) / (0.4 * RATE)) * np.minimum(1.0, (length - np.arange(length)) / (0.3 * RATE))
	return tone * fade


def pluck(freq, length):
	return (square(freq, length, 0.25) * 0.6 + sine(freq * 2, length) * 0.4) * env(length, 0.002, 0.07)


# Chord roots over 4 bars, in semitones from A
PROGRESSIONS = {
	"chase": [0, -4, -2, 0],      # Am F G Am
	"menace": [0, 1, 0, -2],      # Am Bb Am G
}


def minor_triad(root):
	return [root, root + 3, root + 7]


def major_triad(root):
	return [root, root + 4, root + 7]


def chord_for(root):
	return minor_triad(root) if root in (0, 5) else major_triad(root)


def build(tier):
	settings = {
		"low": dict(bpm=100, bars=8, prog="chase", drums=1, bass=1, stabs=False, arp=False, siren=False, drive=1.0),
		"mid": dict(bpm=116, bars=8, prog="chase", drums=2, bass=2, stabs=True, arp=False, siren=False, drive=1.2),
		"high": dict(bpm=132, bars=8, prog="chase", drums=3, bass=2, stabs=True, arp=True, siren=False, drive=1.5),
		"lockon": dict(bpm=140, bars=8, prog="menace", drums=3, bass=3, stabs=True, arp=True, siren=True, drive=2.4),
	}[tier]
	beat = 60 / settings["bpm"] * RATE
	sixteenth = beat / 4
	bar = beat * 4
	total = int(round(bar * settings["bars"]))
	drums = np.zeros(total)
	bass = np.zeros(total)
	keys = np.zeros(total)
	lead = np.zeros(total)
	fx = np.zeros(total)
	prog = PROGRESSIONS[settings["prog"]]

	for bar_index in range(settings["bars"]):
		start = bar_index * bar
		root = prog[bar_index % len(prog)]
		chord = [hz(n + 12) for n in chord_for(root)]
		last_bar = bar_index == settings["bars"] - 1

		# Drums
		for step in range(16):
			at = start + step * sixteenth
			level = settings["drums"]
			if level == 1:
				if step in (0, 8):
					place(drums, kick(0.9), at)
				if step % 4 == 2:
					place(drums, hat(), at)
			else:
				if step in (0, 6, 8, 10) or (level >= 3 and step == 14):
					place(drums, kick(), at)
				if step in (4, 12):
					place(drums, snare(), at)
				if level == 2 and step % 2 == 0:
					place(drums, hat(step % 4 == 2), at)
				if level >= 3:
					place(drums, hat(step % 8 == 6) * (1.0 if step % 2 == 0 else 0.6), at)
			if last_bar and level >= 2 and step >= 12:
				place(drums, tom(hz(12 - (step - 12) * 3, A2)) * 0.8, at)

		# Bass: a pulsing ostinato on the root
		step_len = 2 if settings["bass"] == 1 else 1
		for step in range(0, 16, step_len):
			at = start + step * sixteenth
			freq = hz(root - 12 if settings["bass"] < 3 else root - 12 + (0 if step % 8 else 0))
			if settings["bass"] >= 2 and step % 8 == 7:
				freq = hz(root - 12 + 12)
			length = int(sixteenth * step_len * 0.85)
			accent = 1.0 if step % 4 == 0 else 0.7
			place(bass, bass_note(freq, length) * accent, at)

		# Pad underneath, the tension bed
		place(keys, pad([hz(n) for n in chord_for(root)], int(bar)) * 0.5, start)

		# Brassy stabs on the offbeats
		if settings["stabs"]:
			for step in (3, 6, 11) if bar_index % 2 == 0 else (3, 6, 10, 14):
				place(keys, stab(chord, int(sixteenth * 1.5)) * 0.8, start + step * sixteenth)

		# Arpeggio over the top
		if settings["arp"]:
			notes = [chord[0], chord[1], chord[2], chord[1] * 2]
			for step in range(16):
				place(lead, pluck(notes[step % 4] * 2, int(sixteenth * 0.9)) * 0.5, start + step * sixteenth)

	# Siren: a two-tone wail across the whole loop, two cycles per four bars
	if settings["siren"]:
		t = np.arange(total) / RATE
		cycle = 4 * bar / RATE / 2
		sweep = 0.5 - 0.5 * np.cos(2 * np.pi * t / cycle)
		freq = 660 + 320 * sweep
		phase = 2 * np.pi * np.cumsum(freq) / RATE
		fx += (np.sin(phase) + 0.3 * np.sin(2 * phase)) * 0.18

	drums = spectral(drums, low=30, high=12000)
	bass = spectral(bass, low=35, high=900 if tier == "low" else 1500)
	keys = spectral(keys, low=120, high=2200 if tier == "low" else 3500)
	lead = spectral(lead, low=300, high=6000)
	fx = spectral(fx, low=300, high=3000)

	mix = drums * 0.9 + bass * 0.55 + keys * 0.35 + lead * 0.25 + fx
	mix = reverb(mix, 1.2, 0.18)
	mix = np.tanh(mix * settings["drive"]) / np.tanh(settings["drive"])
	mix /= np.max(np.abs(mix)) + 1e-9
	return mix * 0.8


def write(tier, audio, folder):
	path_wav = os.path.join(folder, f"{tier}.wav")
	with wave.open(path_wav, "wb") as out:
		out.setnchannels(1)
		out.setsampwidth(2)
		out.setframerate(RATE)
		out.writeframes((audio * 32767).astype("<i2").tobytes())
	target = os.path.join(HERE, f"{tier}.ogg")
	subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path_wav, "-c:a", "libvorbis", "-q:a", "2", target], check=True)
	return target


def main():
	with tempfile.TemporaryDirectory() as folder:
		for tier in ("low", "mid", "high", "lockon"):
			target = write(tier, build(tier), folder)
			print(tier, os.path.getsize(target) // 1024, "KB")


if __name__ == "__main__":
	sys.exit(main())
