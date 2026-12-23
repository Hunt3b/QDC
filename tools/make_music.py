#!/usr/bin/env python3
"""Compose and render the music: qdc/music/*.ogg

    python3 tools/make_music.py              every track
    python3 tools/make_music.py qdc_e3       just one

Needs numpy and ffmpeg. Everything is synthesised from nothing: no samples.
Each track is a seamless loop, because every sound (and its echo) that runs
past the end wraps round to the beginning.

  qdc_village   plucked twelve-string guitar, slow 6/8, E minor
  qdc_wilds     outside the walls: the village's tune, slowed and gone wrong
  qdc_e1..e4    drones, water, breath and screams over slow industrial beats
  qdc_boss      industrial metal: drop-tuned guitars and a double kick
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

    def render(self, name, reverb=5.0, dark=2600, level=-17.0, wetgain=1.0, sub=0.0, edge=0.0):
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
        if sub or edge:                         # decibels: under 70 Hz, and over 900 Hz
            f = np.fft.rfftfreq(self.n, 1 / SR) + 1e-3
            g = 10 ** ((sub / (1 + (f / 70) ** 4) + edge / (1 + (900 / f) ** 2)) / 20)
            out = np.fft.irfft(np.fft.rfft(out) * g, self.n)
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


# --- machines with a beat ------------------------------------------------------
# Everything below is played on a grid of sixteenths. The drones and screams
# above sit on top, and duck out of the way each time the kick lands.
def kick(rng, f=46, dur=0.5, click=1.0, drive=2.0):
    n = int(dur * SR)
    t = np.arange(n) / SR
    v = np.sin(TAU * (f * t + 3.2 * (1 - np.exp(-t * 34)))) * np.exp(-t * 7.5)
    v = np.tanh(v * drive) / np.tanh(drive)
    return v + click * 0.35 * band(rng.normal(0, 1, n), 1200, 5000) * np.exp(-t * 260)


def snare(rng, tone=180, dur=0.34, dirt=2.0):
    """More sheet metal than drum."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    v = np.sin(TAU * (tone * t + 1.4 * (1 - np.exp(-t * 40)))) * np.exp(-t * 20) * 0.8
    v += band(rng.normal(0, 1, n), 700, 7000) * np.exp(-t * 15) * 0.9
    v += peaks(rng.normal(0, 1, n), [(tone * 5.3, 30, 1), (tone * 8.1, 50, 0.7)]) * np.exp(-t * 11) * 6
    return np.tanh(v * dirt) * env(n, 0.001, 0.08)


def tick(rng, dur=0.05, lo=5000, hi=12000):
    n = int(dur * SR)
    return band(rng.normal(0, 1, n), lo, hi) * np.exp(-np.arange(n) / SR * 70 * 0.05 / dur)


def anvil(rng, f=420, dur=0.5):
    """Short, hard and in tune with nothing."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    v = sum(np.sin(TAU * f * r * t) * np.exp(-t * d) * a for r, d, a in ((1, 9, 1), (1.51, 12, .8), (2.76, 15, .7), (4.07, 22, .5), (5.4, 30, .4)))
    v += band(rng.normal(0, 1, n), 2000, 8000) * np.exp(-t * 120)
    return np.tanh(v * 1.4) * env(n, 0.001, 0.1)


_synths = {}


def synth(midi, dur, bright=900, bite=2600, drive=2.5, snap=14, square=False):
    """A dirty mono synth: the filter opens on each note and falls shut."""
    key = (midi, round(dur, 3), bright, bite, drive, snap, square)
    if key not in _synths:
        n = int(dur * SR)
        t = np.arange(n) / SR
        f = 440 * 2 ** ((midi - 69) / 12)
        out = np.zeros(n)
        for d in (0.997, 1.0, 1.004):
            for k in range(1, int(min(46, SR / 2.3 / f)), 2 if square else 1):
                out += np.sin(TAU * f * d * k * t + k * d) / k
        out = np.tanh(out * drive * 0.6)
        low, high = band(out, 30, bright * 0.4), band(out, 30, bite)
        e = np.exp(-t * snap)
        v = low * (1 - e) + high * e
        v += 0.5 * np.sin(TAU * f / (2 if midi > 40 else 1) * t)
        _synths[key] = v / np.abs(v).max() * env(n, 0.003, min(0.06, dur * 0.4))
    return _synths[key]


def guitar(midi, dur, seed=1, mute=False, fifth=True):
    """A detuned power chord through far too much gain and a small speaker."""
    key = ("gtr", midi, round(dur, 3), seed, mute, fifth)
    if key not in _synths:
        rng = np.random.default_rng(seed * 100 + midi)
        n = int(dur * SR)
        t = np.arange(n) / SR
        out = np.zeros(n)
        for semis, g in ((0, 1), (7, .8), (12, .6)) if fifth else ((0, 1), (0.08, .6)):
            f = 440 * 2 ** ((midi + semis - 69) / 12) * (1 + rng.uniform(-.0025, .0025))
            damp = 5 if mute else .5
            for k in range(1, int(min(40, SR / 2.3 / f))):
                out += g * np.sin(TAU * f * k * t + rng.uniform(0, 6)) / k ** .9 * np.exp(-t * damp * (1 + k * (.5 if mute else .07))) * abs(math.sin(k * math.pi * .13))
        out = band(out, 100, 6000)
        out = np.tanh(out * (9 if mute else 13))
        out += .35 * np.tanh(out * 3) * np.exp(-t * 60)
        out = peaks(out, [(130, 70, .8), (420, 260, .7), (1500, 700, .75), (2900, 800, .9)])       # the speaker
        out = band(out, 75, 5200)
        _synths[key] = out / np.abs(out).max() * env(n, 0.002, .03 if mute else .05)
    return _synths[key]


class Beat:
    """A grid of sixteenths over a track."""

    def __init__(self, bpm, bars, seed):
        self.step = 60 / bpm / 4
        self.bars = bars
        self.tr = Track(self.step * 16 * bars, seed)
        self.kicks = []

    def at(self, bar, step):
        return (bar * 16 + step) * self.step

    def hit(self, make, bar, pattern, gain, pan=0.0, wet=0.2, loose=0.0):
        """pattern: sixteen characters; x loud, o softer, . quiet, - nothing."""
        for i, c in enumerate(pattern):
            if c in "xo.":
                g = {"x": 1, "o": 0.6, ".": 0.32}[c]
                self.tr.add(make(), self.at(bar, i) + self.tr.rng.normal(0, loose), gain * g * self.tr.rng.uniform(0.92, 1.05), pan, wet)

    def kick(self, bar, pattern, gain=0.9, wet=0.08, **k):
        self.hit(lambda: kick(self.tr.rng, **k), bar, pattern, gain, 0, wet)
        self.kicks += [self.at(bar, i) for i, c in enumerate(pattern) if c in "xo"]

    def line(self, bar, notes, root, gain, length=0.9, pan=0.0, wet=0.15, echo=0.0, **k):
        """notes: semitones above the root, or None, one per sixteenth."""
        for i, m in enumerate(notes):
            if m is None:
                continue
            s = synth(root + m, self.step * length, **k)
            self.tr.add(s, self.at(bar, i), gain, pan, wet)
            for e in range(1, 4):
                if echo:
                    self.tr.add(s, self.at(bar, i + 3 * e), gain * echo ** e, pan + (0.6 if e % 2 else -0.6), wet + 0.15)

    def duck(self, depth=0.6, hold=0.22):
        """Everything so far breathes with the kick. Call before adding drums' neighbours that shouldn't."""
        g = np.ones(self.tr.n)
        n = int(hold * SR)
        dip = 1 - depth * (1 - np.linspace(0, 1, n)) ** 1.6
        for at in self.kicks:
            i = int(at * SR) % self.tr.n
            j = min(self.tr.n, i + n)
            g[i:j] = np.minimum(g[i:j], dip[:j - i])
        self.tr.dry *= g
        self.tr.wet *= g


N = None


def later(b, plan):
    """plan: a list of (bars, name). Gives every bar number with the name of its section."""
    out, bar = [], 0
    for n, name in plan:
        for i in range(n):
            out.append((bar, i, name))
            bar += 1
    assert bar == b.bars, bar
    return out


def e1():
    """Outpost 9: generators running with nobody left to mind them. The machines have found a groove."""
    b = Beat(92, 40, 11)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(4, "hum"), (8, "beat"), (4, "full"), (4, "hum"), (8, "beat"), (8, "full"), (4, "out")])
    tr.bed(drone(tr, 36.7, (1, 1.5, 2, 2.12), bright=380), 0.8, 0.25)
    tr.bed(band(tr.noise(), 90, 260) * tr.lfo(5, 0.2, 1), 0.8, 0.2)
    seq = [0, N, 0, 12, N, 0, N, 3, 0, N, 0, N, 1, N, 0, 10]
    for bar, i, sec in plan:
        if sec in ("beat", "full"):
            b.kick(bar, "x-----x---x-----" if i % 4 < 3 else "x-----x---x--x-o", 0.95)
        elif sec == "out":
            b.kick(bar, "x---------------", 0.8)
    for bar, i, sec in plan:
        if sec != "hum":
            b.line(bar, seq if i % 4 != 3 else seq[:8] + [6, N, 6, N, 5, N, 3, 1], 26, 0.34, bright=500 if sec == "beat" else 900, bite=1500 if sec == "beat" else 3000)
        if sec == "full":
            b.line(bar, [0, N, N, 7, N, N, 8, N, N, 7, N, N, 3, N, 1, N], 50, 0.085, pan=-0.3, echo=0.5, bright=900, bite=3600, square=True, snap=20)
    b.duck(0.65, 0.3)
    for bar, i, sec in plan:
        if sec in ("beat", "full"):
            b.hit(lambda: snare(r, 160), bar, "----x-------x---", 0.42, 0.05, 0.35)
            b.hit(lambda: tick(r), bar, "..o...o...o...oo", 0.17, 0.35, 0.1)
        if sec == "full":
            b.hit(lambda: anvil(r, 390), bar, "---o------o---.-", 0.13, -0.55, 0.45)
        if i % 4 == 3:
            tr.add(metal(r, 61, 5), b.at(bar, 12), 0.30, -0.5, 0.8)
        b.hit(lambda: metal(r, 92, 1.4, 0.5), bar, "--------x-------", 0.10, 0.4, 0.7)      # the old generator still turns
    L = tr.len
    scatter(tr, lambda: scrape(r, r.uniform(3, 6), r.uniform(260, 420), r.uniform(150, 700)), (L * .08, L * .43, L * .62, L * .95), 0.16)
    scatter(tr, lambda: scream(r, r.uniform(1.8, 3.0), r.uniform(330, 520)), (L * .04, L * .26, L * .42, L * .47, L * .70, L * .90), 0.23, 0.93)
    scatter(tr, lambda: scream(r, r.uniform(3, 4.5), r.uniform(80, 120), "moan"), (L * .15, L * .55, L * .82), 0.24, 0.9)
    scatter(tr, lambda: whisper(r, r.uniform(2, 4)), (L * .02, L * .44, L * .92), 0.07, 0.5)
    tr.render("qdc_e1", 4.0, 2600, -16, sub=-4, edge=6)


def e2():
    """The Sunken Dungeon: slow and wide. The drips keep time, and something answers them."""
    b = Beat(80, 36, 22)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(4, "still"), (8, "beat"), (8, "full"), (4, "still"), (8, "full"), (4, "beat")])
    tr.bed(drone(tr, 34.65, (1, 1.498, 2.0, 2.378), bright=300, drive=1.4), 0.75, 0.35)
    t = np.arange(tr.n) / SR
    for semis, cyc in ((24, 3), (27, 4), (31, 3), (32, 5)):     # hollow voices
        f = round(34.65 * 2 ** (semis / 12) * tr.len) / tr.len
        for d in (0, 1, 2):
            v = sum(np.sin(TAU * (f + d / tr.len * 9) * k * t + r.uniform(0, 6)) * (1, 0.5, 0.22, 0.1)[k - 1] for k in (1, 2, 3, 4))
            tr.bed(np.stack([v * tr.lfo(cyc, 0, 1), v * tr.lfo(cyc, 0, 1)]), 0.035, 0.9)
    for bar, i, sec in plan:
        if sec != "still":
            b.kick(bar, "x----------x----" if i % 2 == 0 else "x--x-------x--o-", 0.95, f=42, dur=0.7, click=0.6)
    for bar, i, sec in plan:
        if sec != "still":
            b.line(bar, ([0, N, N, N, N, N, N, 0, N, N, 0, N, N, N, 3, N], [0, N, N, N, N, N, N, 1, N, N, N, N, -2, N, N, N])[i % 2], 25, 0.42, 2.2, bright=420, bite=1000, snap=6)
        if sec == "full":
            b.line(bar, [0, N, N, 3, N, N, 7, N, N, N, 8, N, 7, N, 3, N] if i % 4 < 2 else [0, N, N, 3, N, N, 6, N, N, N, 7, N, 6, N, 1, N], 49, 0.075, 0.8, 0.25, 0.4, 0.6, bright=700, bite=2400, square=True, snap=18, drive=1.2)
    b.duck(0.5, 0.4)

    def drip(f):
        n = int(0.2 * SR)
        s = np.arange(n) / SR
        return np.sin(TAU * (f * s + f * 0.8 * s ** 2)) * np.exp(-s * 34)
    for bar, i, sec in plan:
        for k, f in ((2, 830), (5, 1244), (9, 988), (13, 1480)) if i % 2 else ((3, 830), (6, 1108), (10, 1661)):
            for e in range(4):                              # each with its own echoes
                tr.add(drip(f), b.at(bar, k + 3 * e), 0.14 * 0.55 ** e, (0.7, -0.7)[e % 2], 0.55)
        if sec != "still":
            b.hit(lambda: snare(r, 130, 0.45, 1.4), bar, "--------x-------", 0.45, 0, 0.6)
            b.hit(lambda: tick(r, 0.04, 6000, 13000), bar, ".-.-..o-.-.-..o.", 0.12, -0.3, 0.2)
        if i % 4 == 0:
            tr.add(metal(r, r.uniform(48, 70), 7, 0.7), b.at(bar, 0), 0.30, r.uniform(-0.6, 0.6), 0.85)
    L = tr.len
    scatter(tr, lambda: scream(r, r.uniform(3, 5), r.uniform(75, 130), "moan"), (L * .03, L * .21, L * .45, L * .60, L * .86), 0.28, 0.92)
    scatter(tr, lambda: scream(r, r.uniform(1.6, 2.6), r.uniform(380, 600)), (L * .10, L * .38, L * .58, L * .74), 0.19, 0.96)
    scatter(tr, lambda: scrape(r, 5, 180, 130), (L * .07, L * .62), 0.18)
    tr.render("qdc_e2", 6.0, 2400, -16, sub=-3, edge=6)


def e3():
    """The Flesh Temple: the heartbeat is the kick drum now, and the walls breathe in time."""
    b = Beat(100, 40, 33)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(4, "heart"), (8, "beat"), (8, "full"), (4, "heart"), (12, "full"), (4, "beat")])
    tr.bed(drone(tr, 32.7, (1, 1.414, 2, 2.97), bright=340, drive=2.6), 0.8, 0.25)
    for bar, i, sec in plan:
        b.kick(bar, "x-o-----x-o-----" if sec == "heart" else ("x-o---x-x-o-----" if i % 2 else "x-o-----x-o---x-"), 0.92, f=44, click=0.3 if sec == "heart" else 0.8)
    seq = [0, 0, N, 0, N, 0, 0, N, 6, N, 0, 0, N, 5, N, 1]
    for bar, i, sec in plan:
        if sec != "heart":
            b.line(bar, seq, 24, 0.33, 0.7, bright=500, bite=1800 if sec == "beat" else 3400, drive=4, snap=20)
        if sec == "full":
            up = (0, 0, 1, -2)[(i // 2) % 4]
            b.line(bar, [x if x is None else x + up for x in [0, N, 6, N, N, 7, N, N, 0, N, 6, N, 11, N, 7, N]], 48, 0.08, 0.6, 0.3, 0.3, 0.45, bright=1200, bite=4200, drive=4, snap=22)
    b.duck(0.7, 0.24)
    for bar, i, sec in plan:
        n = int(b.step * 16 * SR)                          # in, and out, once a bar
        s = np.linspace(0, 1, n)
        br = peaks(r.normal(0, 1, n), [(300, 90, 1), (700, 140, 0.5), (1700, 300, 0.2)])
        br = br / np.abs(br).max() * (np.exp(-((s - 0.25) / 0.10) ** 2) * 0.6 + np.exp(-((s - 0.70) / 0.14) ** 2))
        tr.add(br, b.at(bar, 0), 0.28, 0.4 * math.sin(bar), 0.45)
        if sec != "heart":
            b.hit(lambda: snare(r, 200, 0.26, 3), bar, "----x-------x---" if i % 4 != 3 else "----x-------x-oo", 0.38, 0, 0.3)
            b.hit(lambda: tick(r, 0.06, 3000, 9000), bar, "x.o.x.o.x.o.x.o.", 0.12, 0.3, 0.15)
        if sec == "full" and i % 2:
            b.hit(lambda: anvil(r, 233, 0.7), bar, "------x--x------", 0.16, -0.5, 0.5)
    L = tr.len
    scatter(tr, lambda: scream(r, r.uniform(2, 3.6), r.uniform(280, 620)), (L * .05, L * .16, L * .19, L * .35, L * .50, L * .53, L * .55, L * .72, L * .85, L * .95), 0.24, 0.92)
    scatter(tr, lambda: scream(r, r.uniform(3, 5), r.uniform(70, 110), "moan"), (L * .09, L * .28, L * .44, L * .60, L * .78, L * .90), 0.28, 0.85)
    scatter(tr, lambda: whisper(r, r.uniform(3, 6)), (L * .03, L * .52, L * .57), 0.10, 0.45)
    tr.render("qdc_e3", 3.6, 2800, -15.5, sub=-4, edge=4)


def rumble(tr, cyc):
    return band(tr.noise(), 26, 95) * tr.lfo(cyc, 0.3, 1) * 5


def e4():
    """The Molten Deep: a foundry at full tilt, a bell tolling under it."""
    b = Beat(110, 48, 44)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(4, "deep"), (8, "beat"), (12, "full"), (4, "deep"), (4, "beat"), (16, "full")])
    tr.bed(drone(tr, 30.87, (1, 1.06, 1.5, 2.0, 2.52), bright=460, drive=3.2), 0.8, 0.25)
    tr.bed(rumble(tr, 6), 0.45, 0.15)
    crackle = np.zeros((2, tr.n))
    for _ in range(900):
        crackle[r.integers(0, 2), r.integers(0, tr.n)] += r.uniform(-1, 1) ** 3 * 14
    tr.bed(band(crackle, 500, 5000), 0.35, 0.2)
    for bar, i, sec in plan:
        if sec != "deep":
            b.kick(bar, "x---x---x---x---" if i % 4 != 3 else "x---x---x---x-xo", 0.92, f=48, click=1.1, drive=3)
    for bar, i, sec in plan:
        if sec != "deep":
            up = (0, 0, 1, 0, 0, 0, 6, 5)[i % 8]
            b.line(bar, [x if x is None else x + up for x in [N, 0, 0, 12, N, 0, 0, 0, N, 0, 12, 0, N, 0, 0, 1]], 23, 0.36, 0.75, bright=700, bite=2200 if sec == "beat" else 3800, drive=4, snap=18)
        if sec == "full" and i % 8 >= 4:
            for k, m in enumerate((47, 48, 53, 52)):
                if i % 4 == k:
                    tr.add(guitar(m - 12, b.step * 15, 3), b.at(bar, 0), 0.13, 0.5, 0.35)
                    tr.add(guitar(m - 12, b.step * 15, 4), b.at(bar, 0), 0.13, -0.5, 0.35)
    b.duck(0.7, 0.22)
    for bar, i, sec in plan:
        if sec != "deep":
            b.hit(lambda: snare(r, 170, 0.3, 3), bar, "----x-------x---", 0.40, 0, 0.3)
            b.hit(lambda: tick(r), bar, "--o---o---o---o-", 0.20, 0.25, 0.1)
            b.hit(lambda: anvil(r, 520, 0.4), bar, "x--x--x---x--x--" if sec == "full" else "------x-------x-", 0.11, -0.45, 0.4)
        if i % 4 == 0:                                       # a slow toll: root, tritone, minor second
            tr.add(metal(r, (61.7, 87.3, 65.4)[(bar // 4) % 3], 8, 0.8), b.at(bar, 0), 0.42, (-0.3, 0.3, 0)[(bar // 4) % 3], 0.7)
    L = tr.len
    scatter(tr, lambda: scream(r, r.uniform(2.2, 4), r.uniform(300, 700)), (L * .04, L * .20, L * .36, L * .51, L * .53, L * .55, L * .66, L * .80, L * .93), 0.24, 0.92)
    scatter(tr, lambda: scream(r, r.uniform(4, 6), r.uniform(60, 90), "moan"), (L * .02, L * .30, L * .50, L * .75), 0.34, 0.8)
    scatter(tr, lambda: scrape(r, r.uniform(4, 7), 320, 110), (L * .06, L * .56, L * .88), 0.2)
    tr.render("qdc_e4", 4.0, 2600, -15.5, sub=-5, edge=6)


def boss():
    """Something that size gets guitars. 126 beats a minute, drop-tuned, double kick."""
    b = Beat(126, 52, 55)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(4, "in"), (8, "riff"), (8, "verse"), (8, "riff"), (4, "break"), (8, "half"), (12, "riff")])
    R = 35                                                   # a low B
    # x muted chug on the root; numbers are ringing chords, semitones up
    riffs = {"riff": ["xx-xx-xx3-1-xx-x", "xx-xx-xx6-5-3-1-", "xx-xx-xx3-1-xx-x", "0---1---6---5-3-"],
             "verse": ["x--xx---x--xx---", "x--xx---x--x3-1-", "x--xx---x--xx---", "x--xx---6---5---"],
             "half": ["0-------1-------", "3-------1---0---", "0-------6-------", "5---3---1---1---"],
             "in": ["0---------------", "0---------------", "0-----------1---", "0---1---3---xxxx"], "break": ["x-------x-------", "x-------x-----x-", "x---x---x---x---", "x-x-x-x-xxxxxxxx"]}
    for bar, i, sec in plan:
        pat = riffs[sec][i % 4]
        for k, c in enumerate(pat):
            if c == "-":
                continue
            ring = 1
            while k + ring < 16 and pat[k + ring] == "-":
                ring += 1
            m, mute = (R, True) if c == "x" else (R + int(c), False)
            ln = b.step * (1.5 if mute else ring * .98)
            g = .52 if mute else .46
            for seed, pan in ((1, -.75), (2, .75)):          # played twice, one each side
                tr.add(guitar(m, ln, seed, mute), b.at(bar, k) + (seed - 1) * .006, g, pan, .06)
            tr.add(synth(m - 12, ln, bright=500, bite=1500, drive=4, snap=8), b.at(bar, k), .22, 0, .05)     # bass under it
        if sec == "verse" or (sec == "riff" and bar >= 40):
            b.line(bar, [0, 0, 12, 0, 1, 0, 0, 13, 0, 0, 12, 0, 6, 0, 5, 1], R + 12, .075, .7, .2, .2, .4, bright=1500, bite=5000, drive=4, snap=22)
        if sec == "half":                                    # a siren of a lead
            for k, m in ((0, (12, 15, 12, 18)[i % 4]), (8, (13, 13, 18, 17)[i % 4])):
                for pan in (-.4, .4):
                    tr.add(guitar(R + 12 + m, b.step * 7.8, 5 if pan < 0 else 6, fifth=False), b.at(bar, k), .10, pan, .5)
    for bar, i, sec in plan:
        if sec == "riff":
            b.kick(bar, ("xx-xx-xxx-x-xx-x", "xx-xx-xxx-x-x-x-", "xx-xx-xxx-x-xx-x", "x-x-x-x-xxxxxxxx")[i % 4], .85, f=50, dur=.3, click=2.4, drive=3)
        elif sec == "verse":
            b.kick(bar, "x--xx---x--xx---", .9, f=50, dur=.35, click=2.2, drive=3)
        elif sec == "half":
            b.kick(bar, "x--x--x---x-----" if i % 2 else "x-----x---x---xx", .95, f=46, dur=.45, click=2, drive=3)
        elif sec == "break":
            b.kick(bar, ("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "xxxxxxxxxxxxxxxx")[i % 4], .85, f=48, dur=.3, click=2, drive=3)
        else:
            b.kick(bar, "x---------------" if i < 3 else "x---x---x-x-xxxx", .95, f=44, dur=.6, click=1.5, drive=3)
    b.duck(0.4, 0.09)
    for bar, i, sec in plan:
        if sec in ("riff", "verse"):
            b.hit(lambda: snare(r, 190, .3, 3.2), bar, "----x-------x---" if i % 4 != 3 else "----x-------x-xx", .62, 0, .22)
            b.hit(lambda: tick(r, .09, 4500, 13000), bar, "x-o-x-o-x-o-x-o-", .22, .3, .1)
            if i % 2:
                b.hit(lambda: anvil(r, 610, .3), bar, "--x---x---x---x-", .10, -.5, .3)
        elif sec == "half":
            b.hit(lambda: snare(r, 150, .5, 3), bar, "--------x-------", .75, 0, .4)
            b.hit(lambda: metal(r, 520, .5, 2), bar, "x---x---x---x---", .16, .35, .3)
        elif sec == "break":
            b.hit(lambda: anvil(r, 300, .6), bar, "x--x--x-x--x--x-", .24, 0, .4)
            if i == 3:
                b.hit(lambda: snare(r, 190, .2, 3), bar, "--------xxxxxxxx", .5, 0, .2)
        if (i % 4 == 0 and sec != "break"):                  # crash
            tr.add(band(r.normal(0, 1, SR * 2), 2500, 13000) * np.exp(-np.arange(SR * 2) / SR * 2.6), b.at(bar, 0), .22, .4, .3)
            tr.add(metal(r, 58, 5), b.at(bar, 0), .35, -.3, .6)
        if i % 4 == 3:
            tr.add(scream(r, 2.4, r.uniform(420, 700)), b.at(bar, 4), .32, r.uniform(-.7, .7), .7)
    tr.bed(drone(tr, 30.87, (1, 1.06, 1.5, 2), bright=700, drive=5), 0.25, 0.2)
    scatter(tr, lambda: scream(r, 4, r.uniform(65, 90), "moan"), (3, 30, 57, 80), 0.3, 0.6)
    tr.render("qdc_boss", 1.6, 4200, -13.5, 0.8, sub=-6, edge=3)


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


def wilds():
    """Outside the walls: the same tune, but there's hardly anyone left playing it."""
    e = 0.315 * 1.25
    song = [PART_A, PART_A2, PART_B, PART_A]
    bars = [x for part in song for x in part]
    tr = Track(len(bars) * 6 * e, 77)
    r = tr.rng
    tr.bed(drone(tr, 41.2, (1, 1.5, 2, 2.12), bright=320, drive=1.8), 0.42, 0.4)
    tr.bed(band(tr.noise(), 220, 800) * tr.lfo(7, 0.05, 1), 0.06, 0.5)
    for i, (name, tune) in enumerate(bars):
        c, t0 = CHORDS[name], i * 6 * e
        for p, k in ((0, 0), (3, 1)) if i % 2 else ((0, 0), (2, 2), (4, 1)):      # a few low notes of the village's chords
            tr.add(pluck(c[k] - (12 if c[k] > 45 else 0), r, 0.7), t0 + p * e, 0.40, -0.25, 0.55)
        if i % 8 not in (3, 7):
            for p, m in tune[:2]:                                                # the tune, an octave down and full of holes
                at = t0 + p * e
                tr.add(pluck(m - 12, r, 0.8), at, 0.42, 0.2, 0.7)
                if i % 4 == 2:
                    tr.add(pluck(m - 11, r, 0.8), at + e * 1.5, 0.13, 0.5, 0.9)  # and an echo a half step out
        tr.add(kick(r, 42, 0.8, 0.1, 1.2), t0, 0.40, 0, 0.35)
        tr.add(kick(r, 40, 0.8, 0.1, 1.2), t0 + e * 0.8, 0.24, 0, 0.35)
        if i % 4 == 1:
            tr.add(metal(r, 82.4, 6, 0.6), t0 + 3 * e, 0.16, r.uniform(-0.6, 0.6), 0.85)
        if i >= 8:
            for p in range(6):
                tr.add(tick(r, 0.05, 4000, 9000), t0 + p * e, 0.05 if p % 3 else 0.09, 0.4, 0.4)
        if i >= 16:
            tr.add(synth(c[0] - 12 if c[0] > 40 else c[0], e * 5.5, 260, 700, 2, 2), t0, 0.20, 0, 0.25)
    L = tr.len
    scatter(tr, lambda: scream(r, r.uniform(2, 3.4), r.uniform(300, 520)), (L * .12, L * .38, L * .55, L * .81), 0.13, 0.97)
    scatter(tr, lambda: scream(r, r.uniform(3, 5), r.uniform(75, 110), "moan"), (L * .22, L * .47, L * .70, L * .92), 0.17, 0.94)
    scatter(tr, lambda: whisper(r, r.uniform(2, 4)), (L * .31, L * .62), 0.05, 0.6)
    tr.render("qdc_wilds", 4.5, 3000, -17.5)


if __name__ == "__main__":
    tracks = dict(qdc_village=village, qdc_wilds=wilds, qdc_e1=e1, qdc_e2=e2, qdc_e3=e3, qdc_e4=e4, qdc_boss=boss)
    for k, f in tracks.items():
        if len(sys.argv) < 2 or k in sys.argv[1:]:
            f()
