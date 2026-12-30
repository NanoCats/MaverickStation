"""
Makes the shipped going-loud music: one loop per antagonist, plus "assault" for anything without its own.

These are placeholders, meant to be replaced by a server's own tracks (see config/maverick/loud_music/README.md).
Everything is synthesized from sine, saw, square and noise with the building blocks of the wanted music's script
(modular_~maverick/sound/amas/wanted/make_loops.py), so the music is original and free to ship. Each loop wraps without
a seam and is levelled the same way as the wanted music.

    assault     128 BPM, a plain driving action loop in E minor
    wizard      140 BPM, a bouncy, slightly silly harpsichord in D harmonic minor over an oom-pah bass
    changeling   92 BPM, a wet heartbeat, a throbbing low pulse and squelches, a minor second that never resolves
    lone_op     160 BPM, a military snare, staccato strings and low brass hits in C minor
    nightmare    72 BPM, a sub drone and a heartbeat in the dark, with a far-off gliding whistle
    voidwalker   90 BPM, cold shimmering bells in a huge space over a deep pad
    fleshmind   126 BPM, industrial: clanking metal, ticking machinery and a driven bass
    blob        112 BPM, a B-movie: a lumbering chromatic bass, bongos and a theremin

Needs numpy and ffmpeg (with libvorbis and the ebur128 filter). Run from anywhere:
    python3 make_loops.py
"""
import importlib.util
import os
import sys
import tempfile

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("wanted_loops", os.path.join(HERE, "..", "amas", "wanted", "make_loops.py"))
w = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(w)

RATE = w.RATE
BARS = 8
rng = np.random.default_rng(1958)
hz, env, gate, osc, tone, glide_line, place, spectral, reverb, drive, noise = (
	w.hz, w.env, w.gate, w.osc, w.tone, w.glide_line, w.place, w.spectral, w.reverb, w.drive, w.noise)
kick, snare, hat, cymbal, tick = w.kick, w.snare, w.hat, w.cymbal, w.tick


def grid(bpm):
	beat = 60 / bpm * RATE
	step = beat / 4
	bar = beat * 4
	return step, bar, int(round(bar * BARS))


def pluck(freq, length, bright=0.6):
	"""A harpsichord-ish pluck: a saw and a narrow square, both dying fast."""
	body = tone(freq, length, "saw") * 0.6 + tone(freq * 2, length, "square", 0.2) * 0.25 * bright
	return body * env(length, 0.001, 0.18)


def clank(freq):
	"""A struck piece of metal: inharmonic partials and a noise click."""
	n = int(0.5 * RATE)
	partials = sum(tone(freq * ratio, n) * amp * env(n, 0.0005, 0.25 / ratio) for ratio, amp in ((1, 1), (2.41, 0.6), (3.87, 0.4), (5.3, 0.25)))
	return partials * 0.5 + noise(n, 2000, 9000) * env(n, 0.0005, 0.01) * 0.6


def bongo(freq):
	n = int(0.25 * RATE)
	t = np.arange(n) / RATE
	return osc(freq * (1 + 0.3 * np.exp(-t / 0.01))) * env(n, 0.0005, 0.08)


def assault():
	step, bar, total = grid(128)
	drums, bass, stabs = (np.zeros(total) for _ in range(3))
	roots = [40, 40, 36, 38]
	for b in range(BARS):
		start = b * bar
		root = roots[b % 4]
		if b % 4 == 0:
			place(drums, cymbal(1.8, 4000) * 0.7, start)
		for s in range(16):
			at = start + s * step
			if s % 4 == 0:
				place(drums, kick(0.9, drop=0.03, low=50, decay=0.14), at)
			if s in (4, 12):
				place(drums, snare(200, 10000, 0.09), at)
			if s % 4 == 2:
				place(drums, hat(open_hat=True, low=7000) * 0.5, at)
			length = int(step * 0.8)
			note = root + (12 if s % 2 else 0)
			place(bass, tone(hz(note), length, "saw") * env(length, 0.002, 0.1), at)
			if s in (0, 3, 6, 10) and b % 2 == 1:
				chord = sum(tone(hz(root + 24 + i), int(step * 1.5), "saw") for i in (0, 3, 7))
				place(stabs, chord * env(int(step * 1.5), 0.002, 0.12) * 0.5, at)
	mix = spectral(drums, low=40, high=12000) * 0.8 + spectral(drive(bass, 2.0), low=40, high=900) * 0.5 + spectral(stabs, low=300, high=4000) * 0.3
	return reverb(mix, 0.8, 0.12, high=6000)


def wizard():
	step, bar, total = grid(140)
	harp, bass, drums, ding = (np.zeros(total) for _ in range(4))
	# D harmonic minor: i, iv, V with the C sharp, and a cheeky tritone on the way back
	chords = [(50, (62, 65, 69)), (55, (62, 67, 70)), (57, (61, 64, 69)), (56, (62, 65, 68))]
	for b in range(BARS):
		start = b * bar
		root, notes = chords[b % 4]
		arp = list(notes) + [notes[1] + 12, notes[2] + 12, notes[1] + 12]
		for s in range(16):
			at = start + s * step
			length = int(step * 1.2)
			note = arp[(s * 2 + b) % len(arp)] if s % 4 != 3 else notes[0] + 12
			place(harp, pluck(hz(note), length), at)
			# Oom-pah: the root on the beat, the fifth on the off-beat
			if s % 4 == 0:
				place(bass, tone(hz(root - 12), int(step * 1.5), "tri") * env(int(step * 1.5), 0.002, 0.15), at)
				place(drums, kick(0.6, drop=0.03, low=55, decay=0.1), at)
			elif s % 4 == 2:
				place(bass, tone(hz(root - 5), int(step * 1.2), "tri") * env(int(step * 1.2), 0.002, 0.1) * 0.7, at)
				place(drums, snare(260, 9000, 0.05) * 0.45, at)
		if b % 2 == 1:
			n = int(1.2 * RATE)
			place(ding, sum(tone(hz(93) * r, n) * a * env(n, 0.001, 0.5 / r) for r, a in ((1, 1), (2.76, 0.4))), start + 14 * step)
	mix = spectral(harp, low=250, high=6000) * 0.4 + spectral(bass, low=40, high=500) * 0.6 + spectral(drums, low=40, high=10000) * 0.5 + spectral(ding, low=1500) * 0.15
	return reverb(mix, 1.2, 0.18, high=5000)


def changeling():
	step, bar, total = grid(92)
	beat_bus, throb, squelch, pad = (np.zeros(total) for _ in range(4))
	for b in range(BARS):
		start = b * bar
		for s in range(16):
			at = start + s * step
			# A heartbeat: lub-dub on beats one and three
			if s in (0, 8):
				place(beat_bus, kick(0.9, drop=0.06, low=40, decay=0.2), at)
			if s in (1, 9):
				place(beat_bus, kick(0.6, drop=0.05, low=45, decay=0.15), at + step * 0.5)
			if rng.random() < 0.18:
				n = int(0.25 * RATE)
				t = np.arange(n) / RATE
				wet = osc(300 + 900 * np.exp(-t / 0.05) * rng.uniform(0.5, 1.5), "saw")
				place(squelch, spectral(wet, low=200, high=1500) * env(n, 0.002, 0.06) * 0.6, at)
	t = np.arange(total) / RATE
	# A throbbing low pulse, a minor second that rubs and never resolves
	wobble = 0.5 + 0.5 * np.sin(2 * np.pi * t * (92 / 60) / 2)
	throb += (osc(np.full(total, hz(33)), "saw") + osc(np.full(total, hz(34)), "saw") * 0.8) * wobble
	pad += sum(osc(np.full(total, hz(m) * d), "saw") for m in (57, 58, 64) for d in (0.994, 1.006)) / 6
	pad *= 0.6 + 0.4 * np.sin(2 * np.pi * t / (total / RATE / 2)) ** 2
	mix = spectral(beat_bus, low=30, high=3000) * 0.9 + spectral(drive(throb, 1.5), low=30, high=400) * 0.35 + squelch * 0.5 + spectral(pad, low=200, high=1500) * 0.12
	return reverb(mix, 1.4, 0.2, high=3000)


def lone_op():
	step, bar, total = grid(160)
	drums, strings, brass = (np.zeros(total) for _ in range(3))
	roots = [48, 48, 44, 46]
	for b in range(BARS):
		start = b * bar
		root = roots[b % 4]
		for s in range(16):
			at = start + s * step
			if s in (0, 6, 10):
				place(drums, kick(0.9, drop=0.025, low=48, decay=0.12), at)
			# A military snare: the backbeat and a roll into each fourth bar
			if s in (4, 12) or (b % 4 == 3 and s >= 8) or (s % 2 == 1 and rng.random() < 0.25):
				place(drums, snare(210, 11000, 0.06) * (1.0 if s in (4, 12) else 0.45), at)
			if s % 2 == 0:
				length = int(step * 0.7)
				note = root + 12 + (0, 3, 7, 3)[(s // 2) % 4]
				body = sum(tone(hz(note) * d, length, "saw") for d in (0.995, 1.005)) / 2
				place(strings, body * env(length, 0.003, 0.06), at)
		if b % 2 == 0:
			length = int(bar * 0.4)
			hit = sum(tone(hz(root - 12 + i), length, "saw") for i in (0, 7, 12))
			place(brass, hit * env(length, 0.02, 0.35), start)
	mix = spectral(drums, low=40, high=12000) * 0.8 + spectral(strings, low=200, high=4000) * 0.3 + spectral(drive(brass, 1.8), low=60, high=1800) * 0.35
	return reverb(mix, 1.0, 0.15, high=6000)


def nightmare():
	step, bar, total = grid(72)
	heart, whistle_notes = np.zeros(total), []
	for b in range(BARS):
		start = b * bar
		for s in (0, 8):
			place(heart, kick(0.8, drop=0.08, low=35, decay=0.3), start + s * step)
			place(heart, kick(0.5, drop=0.07, low=38, decay=0.25), start + (s + 1) * step)
		whistle_notes.append((start, (76, 77, 75, 70)[b % 4]))
	t = np.arange(total) / RATE
	drone = sum(osc(np.full(total, hz(m) * d), "saw") for m in (26, 33) for d in (0.997, 1.003)) / 4
	drone *= 0.7 + 0.3 * np.sin(2 * np.pi * t / (total / RATE))
	whistle = osc(glide_line(whistle_notes, total, 0.6)) * (0.4 + 0.6 * np.sin(2 * np.pi * t / (total / RATE / 4)) ** 2)
	mix = spectral(heart, low=25, high=1500) * 0.9 + spectral(drone, low=25, high=300) * 0.4 + spectral(whistle, low=800, high=3000) * 0.07
	mix = reverb(mix, 2.5, 0.35, high=2000)
	return spectral(mix, high=2500)


def voidwalker():
	step, bar, total = grid(90)
	bells, hits = np.zeros(total), np.zeros(total)
	scale = [69, 72, 76, 79, 81, 84, 88]
	for b in range(BARS):
		start = b * bar
		for s in range(0, 16, 2):
			if rng.random() < 0.7:
				note = scale[rng.integers(0, len(scale))]
				n = int(1.6 * RATE)
				ring = sum(tone(hz(note) * r, n) * a * env(n, 0.002, 0.8 / r) for r, a in ((1, 1), (2.01, 0.3), (3.98, 0.1)))
				place(bells, ring * 0.4, start + s * step)
		if b % 2 == 0:
			place(hits, kick(0.9, drop=0.1, low=30, decay=0.6), start)
	t = np.arange(total) / RATE
	pad = sum(osc(np.full(total, hz(m) * d), "saw") for m in (33, 40, 45, 52) for d in (0.996, 1.004)) / 8
	pad *= 0.6 + 0.4 * np.sin(2 * np.pi * t / (total / RATE / 2)) ** 2
	mix = spectral(bells, low=600, high=8000) * 0.3 + spectral(hits, low=20, high=800) * 0.7 + spectral(pad, low=40, high=900) * 0.25
	return reverb(mix, 3.5, 0.6, low=300, high=6000)


def fleshmind():
	step, bar, total = grid(126)
	drums, metal, bass, ticks = (np.zeros(total) for _ in range(4))
	for b in range(BARS):
		start = b * bar
		for s in range(16):
			at = start + s * step
			if s % 4 == 0:
				place(drums, kick(1.0, drop=0.02, low=45, decay=0.12), at)
			if s in (4, 12):
				place(metal, clank(310), at)
			if s in (7, 15) and rng.random() < 0.6:
				place(metal, clank(470) * 0.6, at)
			place(ticks, tick(4000) * (0.5 if s % 2 else 0.25), at)
			length = int(step * 0.9)
			note = (31, 31, 34, 31)[(s // 4)] + (12 if s % 4 == 3 else 0)
			place(bass, tone(hz(note), length, "square", 0.4) * env(length, 0.002, 0.09), at)
	mix = spectral(drums, low=35, high=8000) * 0.85 + spectral(metal, low=200, high=9000) * 0.35 + spectral(drive(bass, 3.0), low=40, high=1200) * 0.35 + spectral(ticks, low=3000) * 0.4
	return reverb(mix, 0.7, 0.15, high=5000)


def blob():
	step, bar, total = grid(112)
	bass, perc, theremin_notes = np.zeros(total), np.zeros(total), []
	# A lumbering chromatic walk, up and back down
	walk = [36, 37, 38, 39, 40, 39, 38, 37]
	for b in range(BARS):
		start = b * bar
		for s in range(0, 16, 4):
			at = start + s * step
			note = walk[(b * 4 + s // 4) % len(walk)]
			length = int(step * 3)
			place(bass, tone(hz(note), length, "square", 0.5) * env(length, 0.01, 0.25), at)
		for s in range(16):
			if s in (0, 3, 6, 10, 12) or rng.random() < 0.15:
				place(perc, bongo(220 if s % 3 else 330) * (0.8 if s in (0, 6) else 0.5), start + s * step)
		theremin_notes.append((start, (67, 66, 70, 63)[b % 4]))
	t = np.arange(total) / RATE
	vibrato = 1 + 0.012 * np.sin(2 * np.pi * 5.5 * t)
	theremin = osc(glide_line(theremin_notes, total, 0.5) * vibrato)
	theremin *= 0.5 + 0.5 * np.sin(2 * np.pi * t / (total / RATE / 4)) ** 2
	mix = spectral(bass, low=40, high=900) * 0.6 + spectral(perc, low=100, high=6000) * 0.5 + spectral(theremin, low=300, high=3000) * 0.12
	return reverb(mix, 1.3, 0.2, high=5000)


BUILDERS = {"assault": assault, "wizard": wizard, "changeling": changeling, "lone_op": lone_op, "nightmare": nightmare,
	"voidwalker": voidwalker, "fleshmind": fleshmind, "blob": blob}


def main():
	only = sys.argv[1:]
	w.HERE = HERE
	for name in BUILDERS:
		w.TARGETS[name] = -12.5
		w.GLUE[name] = 1.8
	with tempfile.TemporaryDirectory() as folder:
		for name, build in BUILDERS.items():
			if only and name not in only:
				continue
			audio, loudness, peak = w.level(name, build(), folder)
			seconds = len(audio) / RATE
			size = os.path.getsize(os.path.join(HERE, f"{name}.ogg")) // 1024
			print(f"{name:10} {seconds:5.1f} s  {loudness:6.1f} LUFS  {peak:5.1f} dBTP  {size} KB")


if __name__ == "__main__":
	sys.exit(main())
