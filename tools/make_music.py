#!/usr/bin/env python3
"""Compose and render the music: qdc/music/*.ogg

    python3 tools/make_music.py              every track
    python3 tools/make_music.py qdc_e3       just one

Needs numpy and ffmpeg. Everything is synthesised from nothing: no samples.
Each track is a seamless loop, because every sound (and its echo) that runs
past the end wraps round to the beginning.

  qdc_village   plucked twelve-string guitar, slow 6/8, E minor
  qdc_e1..e4    dark ambience: drones, machines, water, breath, distant screams
  qdc_boss      the same, with a pulse
"""
import math
import os
import subprocess
import sys

import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "music")
TAU = 2 * np.pi


class Track:
    def __init__(self, seconds, seed):
        self.n = int(seconds * SR)
        self.len = seconds
        self.dry = np.zeros((2, self.n))
        self.wet = np.zeros((2, self.n))        # goes through the reverb
        self.rng = np.random.default_rng(seed)

    def add(self, snd, at, gain=1.0, pan=0.0, wet=0.5):
        """Mix a mono sound in at a time in seconds, wrapping round the end."""
        i = int(at * SR) % self.n
        for ch, g in ((0, math.cos((pan + 1) * math.pi / 4)), (1, math.sin((pan + 1) * math.pi / 4))):
            pos, left = i, snd
            while len(left):
                k = min(len(left), self.n - pos)
                self.dry[ch, pos:pos + k] += left[:k] * g * gain * (1 - wet)
                self.wet[ch, pos:pos + k] += left[:k] * g * gain * wet
                left, pos = left[k:], 0

    def bed(self, stereo, gain=1.0, wet=0.3):
        self.dry += stereo * gain * (1 - wet)
        self.wet += stereo * gain * wet

    def lfo(self, cycles, lo=0.0, hi=1.0, phase=None):
        """A slow wave that fits the loop a whole number of times."""
        phase = self.rng.uniform(0, TAU) if phase is None else phase
        return lo + (hi - lo) * (0.5 + 0.5 * np.sin(TAU * cycles * np.arange(self.n) / self.n + phase))

    def noise(self):
        return self.rng.normal(0, 1, (2, self.n))

    def render(self, name, reverb=5.0, dark=2600, level=-17.0, wetgain=1.0):
        """Reverb, master, write."""
        m = int(reverb * 2.2 * SR)
        t = np.arange(m) / SR
        out = self.dry.copy()
        for ch in range(2):
            ir = self.rng.normal(0, 1, m) * np.exp(-6.9 * t / reverb) * np.minimum(1, t / 0.03)
            ir = band(ir, 90, dark)
            ir /= np.sqrt((ir ** 2).sum())
            full = np.zeros(self.n)
            full[:min(m, self.n)] = ir[:self.n]
            out[ch] += np.fft.irfft(np.fft.rfft(self.wet[ch]) * np.fft.rfft(full), self.n) * wetgain
        out = band(out, 28, 14000)
        rms = np.sqrt((out ** 2).mean())
        out *= 10 ** (level / 20) / rms
        out = np.tanh(out * 1.1) / 1.1          # soft limit
        os.makedirs(OUT, exist_ok=True)
        path = os.path.join(OUT, name + ".ogg")
        pcm = (np.clip(out, -1, 1).T * 32000).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "3", path], input=pcm, check=True)
        print(f"  {name}: {self.len:.0f} s, peak {abs(out).max():.2f}, {os.path.getsize(path) // 1024} KB")


def band(x, lo, hi, soft=0.35):
    """Smooth band-pass (works on the whole sound at once, so it wraps)."""
    f = np.fft.rfftfreq(x.shape[-1], 1 / SR)
    f[0] = 1e-3
    g = 1 / (1 + (lo / f) ** (2 / soft)) if lo else np.ones_like(f)
    g = g / (1 + (f / hi) ** (2 / soft))
    return np.fft.irfft(np.fft.rfft(x) * g, x.shape[-1])


def peaks(x, formants):
    """Shape a sound with resonances: (frequency, width, gain)."""
    f = np.fft.rfftfreq(len(x), 1 / SR)
    g = sum(a / (1 + ((f - c) / w) ** 2) for c, w, a in formants)
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))


def env(n, a, r, curve=2.0):
    """Fade in for a seconds, out for r seconds."""
    e = np.ones(n)
    a, r = min(n, int(a * SR)), min(n, int(r * SR))
    e[:a] = np.linspace(0, 1, a) ** 1.5
    e[n - r:] *= np.linspace(1, 0, r) ** curve
    return e


def saw(freq):
    """Band-limited-ish saw from a frequency curve."""
    ph = np.cumsum(freq) / SR
    out = np.zeros(len(freq))
    top = freq.max()
    for k in range(1, max(2, int(min(40, SR / 2.2 / top)))):
        out += np.sin(TAU * k * ph) / k
    return out


# --- the sounds of bad places ---------------------------------------------------
def drone(tr, root, ratios, cycles=7, bright=420, drive=2.0):
    """A thick, slowly beating low chord."""
    t = np.arange(tr.n) / SR
    out = np.zeros((2, tr.n))
    for r in ratios:
        for ch in range(2):
            for d in (-1, 1):
                # whole number of cycles in the loop, so it joins up
                f = round(root * r * (1 + d * tr.rng.uniform(0.001, 0.004)) * tr.len) / tr.len
                v = sum(np.sin(TAU * f * k * t + tr.rng.uniform(0, 6)) / k ** 1.1 for k in range(1, 9))
                out[ch] += v * tr.lfo(tr.rng.integers(2, cycles + 1), 0.25, 1) / len(ratios)
    out = np.tanh(out * drive * 0.4)
    a, b = band(out, 25, bright * 0.45), band(out, 25, bright * 1.8)
    sweep = tr.lfo(3)
    return a * (1 - sweep) + b * sweep


def scream(rng, dur, pitch, kind="far"):
    """A throat: rough buzzing source, vowel resonances, breath, strain."""
    n = int(dur * SR)
    t = np.linspace(0, 1, n)
    rise = np.interp(t, [0, 0.12, 0.35, 0.7, 1], [0.62, 1, rng.uniform(1.05, 1.3), rng.uniform(0.85, 1.1), 0.5])
    wob = 1 + 0.03 * np.sin(TAU * 6.3 * t * dur + rng.uniform(0, 6)) * np.clip(t * 3, 0, 1)
    jit = np.interp(np.arange(n), np.arange(0, n + 400, 400), rng.normal(0, 0.018, n // 400 + 2)[: len(np.arange(0, n + 400, 400))])
    f0 = pitch * rise * (wob + jit)
    src = saw(f0)
    # Strain: the voice splits into a sub-octave now and then.
    src += 0.6 * saw(f0 / 2) * (0.5 + 0.5 * np.sin(TAU * 1.7 * t * dur + rng.uniform(0, 6)))
    src += rng.normal(0, 0.7, n) * (0.4 + 0.6 * t)
    if kind == "moan":
        v = peaks(src, [(420, 70, 1), (820, 90, 0.6), (2300, 160, 0.12)])
    else:
        a = peaks(src, [(820, 110, 1), (1350, 130, 0.8), (2700, 220, 0.5), (3600, 300, 0.25)])
        b = peaks(src, [(600, 90, 1), (1050, 120, 0.7), (2500, 220, 0.35)])
        v = a * (1 - t) + b * t
    v = np.tanh(v / (np.abs(v).max() + 1e-9) * 3)
    return v * env(n, dur * 0.12, dur * 0.5)


def metal(rng, base, dur, bright=1.0):
    """Something big and iron being struck, far away."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for k in range(14):
        f = base * (k + 1) ** 1.37 * rng.uniform(0.96, 1.04)
        if f > SR / 2.5:
            break
        out += np.sin(TAU * f * t + rng.uniform(0, 6)) * np.exp(-t * (1.1 + k * 0.55) / dur * 4) * rng.uniform(0.3, 1) / (1 + k / (3 * bright))
    out += band(rng.normal(0, 1, n), 200, 3000) * np.exp(-t * 40) * 1.5
    return out / np.abs(out).max() * env(n, 0.002, dur * 0.3)


def thud(rng, f=52, dur=0.7):
    n = int(dur * SR)
    t = np.arange(n) / SR
    return np.sin(TAU * (f * t + 14 * (1 - np.exp(-t * 26)) / 26 * 4)) * np.exp(-t * 7) + band(rng.normal(0, 1, n), 60, 500) * np.exp(-t * 30) * 0.5


def scrape(rng, dur, lo, hi):
    """Metal dragged over stone, sliding in pitch."""
    n = int(dur * SR)
    t = np.linspace(0, 1, n)
    x = rng.normal(0, 1, n)
    grain = np.interp(np.arange(n), np.linspace(0, n, int(dur * 23) + 2), rng.uniform(0.1, 1, int(dur * 23) + 2))
    a = peaks(x, [(lo, lo * 0.03, 1), (lo * 2.76, lo * 0.05, 0.6)])
    b = peaks(x, [(hi, hi * 0.03, 1), (hi * 2.4, hi * 0.05, 0.6)])
    v = (a * (1 - t) + b * t) * grain
    return v / np.abs(v).max() * env(n, dur * 0.3, dur * 0.4)


def whisper(rng, dur):
    n = int(dur * SR)
    x = rng.normal(0, 1, n)
    v = np.zeros(n)
    k, i = int(0.16 * SR), 0
    while i < n - k:
        f1, f2 = rng.uniform(400, 900), rng.uniform(1300, 2600)
        L = int(k * rng.uniform(0.5, 1.4))
        seg = peaks(x[i:i + L], [(f1, 120, 0.6), (f2, 200, 1), (4800, 900, 0.5)])
        v[i:i + len(seg)] += seg * np.hanning(len(seg)) * rng.uniform(0.2, 1)
        i += int(L * rng.uniform(0.8, 1.6))
    return v / np.abs(v).max() * env(n, 0.3, 0.6)


def scatter(tr, make, times, gain, wet=0.85, spread=0.8):
    for at in times:
        tr.add(make(), at + tr.rng.uniform(-1.2, 1.2), gain * tr.rng.uniform(0.6, 1.1), tr.rng.uniform(-spread, spread), wet)


def e1():
    """Outpost 9: generators running with nobody left to mind them."""
    tr = Track(100, 11)
    r = tr.rng
    tr.bed(drone(tr, 36.7, (1, 1.5, 2, 2.12), bright=380), 1.0, 0.25)
    hum = band(tr.noise(), 90, 260) * tr.lfo(5, 0.2, 1)
    tr.bed(hum, 1.0, 0.2)
    for i in range(25):                                   # a machine, every four seconds
        tr.add(thud(r, 44, 1.0), i * 4, 0.55, 0, 0.45)
        tr.add(metal(r, 92, 1.6, 0.5), i * 4 + 2.02, 0.10, 0.4, 0.75)
        if i % 4 == 3:
            tr.add(metal(r, 61, 5), i * 4 + 3.0, 0.28, -0.5, 0.8)
    scatter(tr, lambda: scrape(r, r.uniform(3, 6), r.uniform(260, 420), r.uniform(150, 700)), (9, 33, 52, 77), 0.16)
    scatter(tr, lambda: scream(r, r.uniform(1.8, 3.0), r.uniform(330, 520)), (21, 46, 68, 71, 93), 0.20, 0.95)
    scatter(tr, lambda: scream(r, r.uniform(3, 4.5), r.uniform(80, 120), "moan"), (14, 58, 84), 0.22, 0.9)
    scatter(tr, lambda: whisper(r, r.uniform(2, 4)), (28, 63, 88), 0.05, 0.6)
    tr.render("qdc_e1", 5.5, 2400)


def e2():
    """The Sunken Dungeon: water, stone, a choir with no breath in it."""
    tr = Track(104, 22)
    r = tr.rng
    tr.bed(drone(tr, 34.65, (1, 1.498, 2.0, 2.378), bright=300, drive=1.4), 0.9, 0.35)
    t = np.arange(tr.n) / SR
    for semis, cyc in ((24, 3), (27, 4), (31, 3), (32, 5)):     # hollow voices
        f = round(34.65 * 2 ** (semis / 12) * tr.len) / tr.len
        for d in (0, 1, 2):
            v = sum(np.sin(TAU * (f + d / tr.len * 9) * k * t + r.uniform(0, 6)) * (1, 0.5, 0.22, 0.1)[k - 1] for k in (1, 2, 3, 4))
            tr.bed(np.stack([v * tr.lfo(cyc, 0, 1), v * tr.lfo(cyc, 0, 1)]), 0.035, 0.9)
    for _ in range(46):                                    # drips
        n = int(0.25 * SR)
        s = np.arange(n) / SR
        f = r.uniform(700, 1900)
        tr.add(np.sin(TAU * (f * s + f * 0.8 * s ** 2)) * np.exp(-s * 30), r.uniform(0, 104), r.uniform(0.05, 0.16), r.uniform(-0.9, 0.9), 0.8)
    for at in (7, 26, 45, 60, 83):
        tr.add(metal(r, r.uniform(48, 70), 7, 0.7), at, 0.30, r.uniform(-0.6, 0.6), 0.85)
    scatter(tr, lambda: scream(r, r.uniform(3, 5), r.uniform(75, 130), "moan"), (12, 31, 51, 70, 95), 0.26, 0.92)
    scatter(tr, lambda: scream(r, r.uniform(1.6, 2.6), r.uniform(380, 600)), (38, 65, 90), 0.15, 0.97)
    scatter(tr, lambda: scrape(r, 5, 180, 130), (18, 76), 0.18)
    tr.render("qdc_e2", 7.5, 2200)


def e3():
    """The Flesh Temple: a heartbeat, something breathing, too many throats."""
    tr = Track(96, 33)
    r = tr.rng
    tr.bed(drone(tr, 32.7, (1, 1.414, 2, 2.97), bright=340, drive=2.6), 0.9, 0.25)
    for i in range(64):
        tr.add(thud(r, 47, 0.6), i * 1.5, 0.62, 0, 0.25)
        tr.add(thud(r, 41, 0.6), i * 1.5 + 0.34, 0.42, 0, 0.25)
    n = int(6 * SR)
    for i in range(16):                                    # in, and out
        s = np.linspace(0, 1, n)
        b = peaks(r.normal(0, 1, n), [(300, 90, 1), (700, 140, 0.5), (1700, 300, 0.2)])
        b = b / np.abs(b).max() * (np.exp(-((s - 0.25) / 0.12) ** 2) * 0.6 + np.exp(-((s - 0.62) / 0.17) ** 2))
        tr.add(b, i * 6, 0.30, 0.3 * math.sin(i), 0.5)
    scatter(tr, lambda: scream(r, r.uniform(2, 3.6), r.uniform(280, 620)), (6, 17, 19, 34, 49, 51, 66, 80, 91), 0.21, 0.94)
    scatter(tr, lambda: scream(r, r.uniform(3, 5), r.uniform(70, 110), "moan"), (11, 27, 42, 58, 73, 87), 0.28, 0.85)
    scatter(tr, lambda: whisper(r, r.uniform(3, 6)), (23, 45, 62, 84), 0.08, 0.5)
    tr.render("qdc_e3", 5.0, 2600)


def rumble(tr, cyc):
    return band(tr.noise(), 26, 95) * tr.lfo(cyc, 0.3, 1) * 5


def e4():
    """The Molten Deep: the earth moving, bells under it."""
    tr = Track(108, 44)
    r = tr.rng
    tr.bed(drone(tr, 30.87, (1, 1.06, 1.5, 2.0, 2.52), bright=460, drive=3.2), 1.0, 0.25)
    tr.bed(rumble(tr, 6), 0.6, 0.15)
    crackle = np.zeros((2, tr.n))
    for _ in range(900):
        crackle[r.integers(0, 2), r.integers(0, tr.n)] += r.uniform(-1, 1) ** 3 * 14
    tr.bed(band(crackle, 500, 5000), 0.35, 0.2)
    for i, at in enumerate(range(0, 108, 12)):             # a slow toll: root, tritone, minor second
        tr.add(metal(r, (61.7, 87.3, 65.4)[i % 3], 10, 0.8), at + 0.5, 0.42, (-0.3, 0.3, 0)[i % 3], 0.7)
        tr.add(thud(r, 38, 1.6), at + 0.5, 0.8, 0, 0.5)
    scatter(tr, lambda: scream(r, r.uniform(2.2, 4), r.uniform(300, 700)), (8, 22, 37, 40, 56, 69, 71, 86, 101), 0.19, 0.95)
    scatter(tr, lambda: scream(r, r.uniform(4, 6), r.uniform(60, 90), "moan"), (15, 47, 78, 94), 0.32, 0.8)
    scatter(tr, lambda: scrape(r, r.uniform(4, 7), 320, 110), (30, 63, 90), 0.2)
    tr.render("qdc_e4", 6.0, 2400)


def boss():
    """The Furnace God: 84 beats a minute and a wall of iron."""
    beat = 60 / 84
    tr = Track(beat * 4 * 24, 55)
    r = tr.rng
    tr.bed(drone(tr, 32.7, (1, 1.06, 1.5, 2), bright=700, drive=5), 0.55, 0.2)
    tr.bed(rumble(tr, 8), 0.3, 0.1)
    riff = [0, 0, 3, 0, 0, 1, 0, -2]                       # eighths, semitones from the root
    for bar in range(24):
        for i, s in enumerate(riff):
            n = int(beat * 0.5 * SR)
            f = 65.4 * 2 ** ((s + (6 if bar % 8 in (6, 7) else 0)) / 12)
            v = np.tanh(saw(np.full(n, f)) * 3) + np.tanh(saw(np.full(n, f * 1.007)) * 3)
            tr.add(band(v, 40, 900 + 500 * (bar % 4)) * env(n, 0.004, beat * 0.35), (bar * 4 + i / 2) * beat, 0.20, (-1) ** i * 0.15, 0.2)
        for b in (0, 1.5, 2, 3.5):
            tr.add(thud(r, 46, 0.6), (bar * 4 + b) * beat, 0.85, 0, 0.15)
        for b in (1, 3):
            tr.add(metal(r, 170, 0.9, 1.6), (bar * 4 + b) * beat, 0.32, 0.2, 0.45)
        if bar % 4 == 0:
            tr.add(metal(r, 58, 7), bar * 4 * beat, 0.5, -0.3, 0.7)
        if bar % 4 == 3:
            tr.add(scream(r, 2.8, r.uniform(420, 700)), (bar * 4 + 1) * beat, 0.30, r.uniform(-0.7, 0.7), 0.85)
    scatter(tr, lambda: scream(r, 4, r.uniform(65, 90), "moan"), (10, 30, 50), 0.3, 0.7)
    tr.render("qdc_boss", 3.5, 3200, -15.5)


# --- the village: a guitar ------------------------------------------------------
_strings = {}


def pluck(midi, rng, bright=1.0):
    """A plucked gut-and-wire string, from its overtones."""
    key = (midi, round(bright, 1), int(rng.integers(0, 3)))
    if key in _strings:
        return _strings[key]
    f = 440 * 2 ** ((midi - 69) / 12) * (1 + (key[2] - 1) * 0.0006)
    dur = 4.2 if midi < 60 else 3.2
    t = np.arange(int(dur * SR)) / SR
    out = np.zeros(len(t))
    where = 0.17 + 0.03 * key[2]                            # where along the string it's plucked
    for k in range(1, 34):
        fk = f * k * math.sqrt(1 + 0.00009 * k * k)
        if fk > 9500:
            break
        a = math.sin(k * math.pi * where) / k ** (1.25 / bright)
        d = 0.75 + 0.0011 * f + 0.17 * k ** 1.15             # high overtones die first
        out += a * np.sin(TAU * fk * t + 0.3 * k) * (0.75 * np.exp(-d * t * 1.9) + 0.25 * np.exp(-d * t * 0.6))
    out += band(rng.normal(0, 1, len(t)), 900, 5200) * np.exp(-t * 130) * 0.25       # the finger
    # the box it's built on
    out = out * 0.75 + peaks(out, [(105, 18, 0.9), (208, 28, 0.8), (420, 60, 0.4)])
    out *= env(len(t), 0.0015, 0.5)
    _strings[key] = out / np.abs(out).max()
    return _strings[key]


CHORDS = {
    "Em": (40, 47, 52, 55, 59, 64), "D": (38, 45, 50, 57, 62, 66), "C": (36, 48, 52, 55, 60, 64), "Am": (45, 52, 57, 60, 64, 69),
    "G": (43, 50, 55, 59, 62, 67), "B": (35, 47, 54, 57, 63, 66), "F": (41, 48, 53, 57, 60, 65), "Bm": (35, 47, 54, 59, 62, 66),
    "Em9": (40, 47, 54, 55, 59, 66),
}
# One bar per entry: chord, then the tune as (eighth, note) pairs.
PART_A = [("Em", ((0, 71), (3, 67))), ("Em9", ((0, 69), (1, 67), (2, 66), (3, 64))), ("D", ((0, 66), (3, 69))), ("Em", ((0, 64),)),
          ("C", ((0, 67), (2, 69), (3, 71))), ("D", ((0, 74), (2, 71), (3, 69))), ("Bm", ((0, 66), (1, 67), (2, 69), (3, 66))), ("Em", ((0, 64),))]
PART_A2 = [("Em", ((0, 71), (3, 76))), ("F", ((0, 77), (2, 76), (3, 72))), ("Em", ((0, 71), (1, 72), (2, 71), (3, 67))), ("D", ((0, 69), (3, 66))),
           ("Am", ((0, 72), (2, 71), (3, 69))), ("C", ((0, 67), (3, 64))), ("B", ((0, 63), (2, 66), (3, 69))), ("Em", ((0, 64), (4, 67), (5, 66)))]
PART_B = [("G", ((0, 74), (2, 72), (3, 71))), ("D", ((0, 69), (3, 66))), ("Am", ((0, 72), (1, 71), (2, 69), (3, 64))), ("Em", ((0, 67), (3, 71))),
          ("C", ((0, 76), (3, 74))), ("G", ((0, 71), (2, 69), (3, 67))), ("F", ((0, 65), (2, 67), (3, 69))), ("B", ((0, 66), (3, 63)))]


def village():
    e = 0.315                                               # length of an eighth note
    song = [(PART_A, 0), (PART_A2, 1), (PART_B, 1), (PART_A, 2), (PART_B, 2), (PART_A2, 2)]
    bars = [(b, lvl) for part, lvl in song for b in part]
    tr = Track(len(bars) * 6 * e, 66)
    r = tr.rng

    def note(m, at, g, pan, bright=1.0, double=True):
        at += r.normal(0, 0.007)
        g *= r.uniform(0.85, 1.1)
        tr.add(pluck(m, r, bright), at, g, pan, 0.3)
        if double:                                          # twelve strings: each has a twin
            tr.add(pluck(m + (12 if m < 57 else 0), r, bright), at + r.uniform(0.004, 0.013), g * 0.42, pan + 0.25, 0.35)

    for i, ((name, tune), lvl) in enumerate(bars):
        c, t0 = CHORDS[name], i * 6 * e
        # The tempo breathes a little: a slight wait before each phrase.
        if i % 8 == 7:
            pattern = ((0, 0), (0.12, 1), (0.24, 2), (0.36, 3), (0.48, 4))
        else:
            pattern = ((0, 0), (1, 2), (2, 3), (3, 1), (4, 3), (5, 2)) if i % 2 else ((0, 0), (1, 2), (2, 4), (3, 3), (4, 4), (5, 2))
        for p, s in pattern:
            note(c[s], t0 + p * e, 0.34 if s else 0.46, -0.3, 0.85)
        if lvl == 2 and i % 2 == 0:                          # a slow strum under the later verses
            for k, m in enumerate(c):
                note(m, t0 + k * 0.022, 0.20, 0.35, 0.8, False)
        for p, m in tune:
            at = t0 + p * e
            if lvl and p == 0 and i % 4 in (0, 2):           # a grace note, lute fashion
                note(m + 2 if m not in (64, 71, 76) else m + 1, at - 0.07, 0.22, 0.15, 1.1, False)
            note(m, at, 0.62, 0.12, 1.1)
            if lvl == 2 and m >= 66:
                note(m - 12, at + 0.01, 0.22, 0.3, 0.9, False)
        if lvl >= 1:                                         # a hand on a drum skin
            tr.add(thud(r, 70, 0.5), t0, 0.10 + 0.05 * lvl, 0, 0.5)
            if i % 2:
                tr.add(thud(r, 92, 0.3), t0 + 3 * e, 0.06, 0.1, 0.5)
    wind = band(tr.noise(), 250, 900) * tr.lfo(5, 0.1, 1)
    tr.bed(wind, 0.012, 0.5)
    low = np.sin(TAU * round(82.4 * tr.len) / tr.len * np.arange(tr.n) / SR) * tr.lfo(6, 0, 1)
    tr.bed(np.stack([low, low]), 0.03, 0.5)
    tr.render("qdc_village", 2.6, 4200, -18.5, 0.8)


if __name__ == "__main__":
    tracks = dict(qdc_village=village, qdc_e1=e1, qdc_e2=e2, qdc_e3=e3, qdc_e4=e4, qdc_boss=boss)
    for k, f in tracks.items():
        if len(sys.argv) < 2 or k in sys.argv[1:]:
            f()
