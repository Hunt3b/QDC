#!/usr/bin/env python3
"""Compose and render the music: qdc/music/*.ogg

    python3 tools/make_music.py              every track
    python3 tools/make_music.py qdc_e3       just one

Needs numpy and ffmpeg. Everything is synthesised from nothing: no samples,
except the words screamed in the Flesh Temple, which make_voices.py makes.
Each track is a seamless loop, because every sound (and its echo) that runs
past the end wraps round to the beginning.

  qdc_village   plucked twelve-string guitar, slow 6/8, E minor
  qdc_tavern    a jig in the Goose & Gallows, by somebody with four strings and a boot
  qdc_brawl     the same jig, when the furniture is in the air
  qdc_wilds     outside the walls: the village's tune, slowed and gone wrong
  qdc_e1        electronic: sequencers and a steady kick, no voices
  qdc_e2        dungeon ambience: water, chains, something under the floor
  qdc_e3        a heartbeat, and people begging: men, women and sometimes a child
  qdc_e4        ambient doom: slow walls of distortion, feedback, screaming in the distance
  qdc_boss      a boss in the dungeons: strings, horns, drums and a choir, quick
  qdc_boss13    the Masterpiece: the same orchestra, slower, with an organ and the storm in it
  qdc_woods     the Tithewood: hurdy-gurdy, a wooden flute, monks a long way off, a bell
  qdc_caves     under the wood: the same tune in pieces, and the monks nearer
  qdc_far       somewhere else
  qdc_marrow    Marrowby: the same tune again, as people who have to live there play it
  qdc_boss5     the Bellwether: a march in six for bells, a gurdy and guitars
  qdc_rime      the Hoarfell: a drum, a bowed box, and men who sing from under the floor
  qdc_vambrace  an organ, a lute and a bass that only goes down
  qdc_ash       the same dance, further down the hill, with players missing
  qdc_boss8     the Hoar-Father: the mountain's tune with drums and guitars
  qdc_boss9     the dragon: the castle's dance with the organ and everything else
  qdc_boss10    what answers: three notes, asked over and over
  qdc_boss4     the end of the last level: death metal and thrash, guitars first
"""
import math
import os
import subprocess
import sys

import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "music")
TAU = 2 * np.pi
AIR = "--air" in sys.argv       # only the water and wind of the countries the Prince of Mirkwood walks in


class Track:
    def __init__(self, seconds, seed):
        self.n = int(seconds * SR)
        self.len = seconds
        self.dry = np.zeros((2, self.n))
        self.wet = np.zeros((2, self.n))        # goes through the reverb
        self.air = np.zeros((2, 2, self.n))     # of those two, what is weather and water and not music
        self.rng = np.random.default_rng(seed)

    def add(self, snd, at, gain=1.0, pan=0.0, wet=0.5, air=False):
        """Mix a mono sound in at a time in seconds, wrapping round the end."""
        i = int(at * SR) % self.n
        for ch, g in ((0, math.cos((pan + 1) * math.pi / 4)), (1, math.sin((pan + 1) * math.pi / 4))):
            pos, left = i, snd
            while len(left):
                k = min(len(left), self.n - pos)
                self.dry[ch, pos:pos + k] += left[:k] * g * gain * (1 - wet)
                self.wet[ch, pos:pos + k] += left[:k] * g * gain * wet
                if air:
                    self.air[:, ch, pos:pos + k] += np.outer((1 - wet, wet), left[:k] * g * gain)
                left, pos = left[k:], 0

    def bed(self, stereo, gain=1.0, wet=0.3, air=False):
        self.dry += stereo * gain * (1 - wet)
        self.wet += stereo * gain * wet
        if air:
            self.air += np.stack([stereo * gain * (1 - wet), stereo * gain * wet])

    def lfo(self, cycles, lo=0.0, hi=1.0, phase=None):
        """A slow wave that fits the loop a whole number of times."""
        phase = self.rng.uniform(0, TAU) if phase is None else phase
        return lo + (hi - lo) * (0.5 + 0.5 * np.sin(TAU * cycles * np.arange(self.n) / self.n + phase))

    def noise(self):
        return self.rng.normal(0, 1, (2, self.n))

    def render(self, name, reverb=5.0, dark=2600, level=-17.0, wetgain=1.0, sub=0.0, edge=0.0, early=0.0):
        """Reverb, master, write."""
        m = int(reverb * 2.2 * SR)
        t = np.arange(m) / SR
        out, air = self.dry.copy(), self.air[0].copy()
        for ch in range(2):
            ir = self.rng.normal(0, 1, m) * np.exp(-6.9 * t / reverb) * np.minimum(1, t / 0.03)
            ir = band(ir, 90, dark)
            ir /= np.sqrt((ir ** 2).sum())
            full = np.zeros(self.n)
            full[:min(m, self.n)] = ir[:self.n]
            out[ch] += np.fft.irfft(np.fft.rfft(self.wet[ch]) * np.fft.rfft(full), self.n) * wetgain
            air[ch] += np.fft.irfft(np.fft.rfft(self.air[1, ch]) * np.fft.rfft(full), self.n) * wetgain
        if sub or edge:                         # decibels: under 70 Hz, and over 900 Hz
            f = np.fft.rfftfreq(self.n, 1 / SR) + 1e-3
            g = 10 ** ((sub / (1 + (f / 70) ** 4) + edge / (1 + (900 / f) ** 2)) / 20)
            out, air = (np.fft.irfft(np.fft.rfft(x) * g, self.n) for x in (out, air))
        out = band(out, 28, 14000)
        rms = np.sqrt((out ** 2).mean())
        if AIR:
            return self.breeze(name, band(air, 28, 14000) * 10 ** (level / 20) / rms)
        out *= 10 ** (level / 20) / rms
        out = np.tanh(out * 1.1) / 1.1          # soft limit
        out = np.roll(out, int(early * SR), axis=1)          # so much of the end comes first
        self.write(os.path.join(OUT, name + ".ogg"), out)

    def breeze(self, name, air, secs=30, over=3):
        """Half a minute of a track's water and wind, for while the Prince of Mirkwood sings and
        the music gives way (src/csqc/bard.qc). A little louder than in there: he is loud too."""
        n, k = secs * SR, over * SR
        full = (air ** 2).mean()
        at = min(range(0, self.n - n - k, SR), key=lambda i: abs((air[:, i:i + n] ** 2).mean() - full))
        out = air[:, at:at + n].copy()
        x = np.linspace(0, np.pi / 2, k)
        out[:, :k] = out[:, :k] * np.sin(x) + air[:, at + n:at + n + k] * np.cos(x)      # the end runs into the beginning
        db = 10 * np.log10(full)
        out *= 10 ** ((min(max(db + 5, -32), -21) - db) / 20)
        self.write(os.path.join(OUT, "..", "sound", "qdc", name.replace("qdc_", "air_") + ".ogg"), out)

    def write(self, path, out):
        os.makedirs(os.path.dirname(path), exist_ok=True)
        pcm = (np.clip(out, -1, 1).T * 32000).astype("<i2").tobytes()
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "3", path], input=pcm, check=True)
        print(f"  {os.path.basename(path)}: {out.shape[1] / SR:.0f} s, level {10 * np.log10((out ** 2).mean()):.1f} dB, peak {abs(out).max():.2f}, {os.path.getsize(path) // 1024} KB")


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
    v += peaks(rng.normal(0, 1, n), [(tone * 5.3, 30, 1), (tone * 8.1, 50, 0.7)]) * np.exp(-t * 11) * 3.2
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


def said(name, slower=1.0):
    """A line from tools/voices. Slower is also deeper."""
    raw = subprocess.run(["ffmpeg", "-loglevel", "error", "-i", os.path.join(os.path.dirname(os.path.abspath(__file__)), "voices", name + ".ogg"),
                          "-ar", str(SR), "-ac", "1", "-f", "f32le", "-"], capture_output=True, check=True).stdout
    v = np.frombuffer(raw, "<f4").astype(float)
    return np.interp(np.arange(0, len(v) - 1, 1 / slower), np.arange(len(v)), v)


def cry(rng, dur, kind="woman"):
    """Somebody screaming, properly: their own size of throat, and it breaks."""
    pitch, forms, rough = {
        "man": (rng.uniform(210, 330), ((680, 90, 1), (1150, 120, .8), (2450, 200, .5), (3300, 260, .3)), .9),
        "woman": (rng.uniform(430, 620), ((950, 140, 1), (1600, 170, .9), (2950, 260, .6), (4100, 330, .35)), .5)}[kind]
    n = int(dur * SR)
    t = np.linspace(0, 1, n)
    hold = rng.uniform(.45, .7)
    f0 = pitch * np.interp(t, [0, .08, .2, hold, hold + .15, 1], [.55, .95, 1.12, rng.uniform(1.0, 1.22), rng.uniform(.8, .95), .45])
    f0 *= 1 + .022 * np.sin(TAU * 5.8 * t * dur) * np.clip(t * 4, 0, 1)
    k = n // 300 + 2
    f0 *= 1 + np.interp(np.arange(n), np.arange(k) * 300, rng.normal(0, .014, k))
    src = saw(f0)
    # the voice cracking: an octave under, coming and going
    crack = np.clip(np.interp(np.arange(n), np.linspace(0, n, 9), rng.uniform(-.7, 1, 9)), 0, 1)
    src += rough * saw(f0 / 2) * crack
    src += band(rng.normal(0, 1, n), 900, 7000) * (.5 + .9 * t)
    v = np.tanh(peaks(src, forms) * .9)
    v = np.tanh(v / (np.abs(v).max() + 1e-9) * 2.4)
    return v * env(n, .06 * dur, dur * .45, 1.5)


def sobbing(rng, dur):
    """A child crying a long way off: wails, catches of breath, small hiccups."""
    out = np.zeros(int(dur * SR) + SR)
    base, at = rng.uniform(430, 540), 0.0
    while at < dur - .9:
        wail = rng.uniform(.45, 1.15)
        n = int(wail * SR)
        t = np.linspace(0, 1, n)
        f0 = base * rng.uniform(.92, 1.12) * np.interp(t, [0, .18, .55, 1], [.86, 1.2, 1.08, .74]) * (1 + .03 * np.sin(TAU * 7.5 * t * wail))
        src = saw(f0) + rng.normal(0, .35, n)
        a = peaks(src, ((1050, 130, 1), (1750, 170, .7), (3900, 350, .35)))      # "waa"
        b = peaks(src, ((520, 90, 1), (1500, 170, .4), (3500, 350, .15)))        # "uhh"
        v = a * (1 - t) + b * t
        v = v / np.abs(v).max() * env(n, .07, wail * .5) * (1 - .35 * np.clip(np.sin(TAU * 4.6 * t * wail), 0, 1) * t)
        i = int(at * SR)
        out[i:i + n] += v[:len(out) - i]
        at += wail + .05
        for _ in range(int(rng.integers(1, 4))):                                 # breath catching
            g = int(.11 * SR)
            br = band(rng.normal(0, 1, g), 1200, 4800) * np.hanning(g)
            i = int(at * SR)
            if i + g < len(out):
                out[i:i + g] += br / np.abs(br).max() * .22
            at += rng.uniform(.14, .2)
        at += rng.uniform(.05, .5)
    return out * env(len(out), .1, 1.0)


def e1():
    """Outpost 9: nobody left. The machines have the place to themselves, and they have found a groove."""
    b = Beat(108, 76, 11)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(4, "hum"), (8, "pulse"), (12, "beat"), (4, "drop"), (12, "full"), (8, "glide"), (4, "pulse"), (12, "beat2"), (8, "full"), (4, "out")])
    drums = ("beat", "full", "beat2")
    tr.bed(drone(tr, 36.7, (1, 1.5, 2, 2.12), bright=360), 0.5, 0.25)
    tr.bed(band(tr.noise(), 90, 240) * tr.lfo(7, 0.2, 1), 0.45, 0.2)
    up = lambda i: (0, 0, 0, 0, 3, 3, -2, 1)[i % 8]          # the tune moves every bar in the second half of a phrase
    mv = lambda s, k: [x if x is None else x + k for x in s]
    for bar, i, sec in plan:
        if sec in drums:
            b.kick(bar, "x---x---x---x---" if i % 4 < 3 else "x---x---x---x-xo", 0.92, f=47, dur=.38)
        elif sec == "glide":
            b.kick(bar, "x-----x---x-----", 0.8, f=44)
        elif sec in ("drop", "out"):
            b.kick(bar, "x---------------", 0.8, f=42, dur=.8)
    bass = ([0, N, 0, 0, N, 0, 12, N, 0, N, 0, 0, N, 10, 0, N], [0, N, 0, 0, N, 0, 12, N, 0, 3, N, 0, 1, N, 0, 1])
    for bar, i, sec in plan:
        if sec in ("beat", "full", "beat2"):
            b.line(bar, mv(bass[i % 2], up(i) if sec != "beat" else 0), 26, 0.38, .8, bright=600, bite=1500 + 220 * i, drive=3, snap=16)
        elif sec == "glide":
            b.line(bar, mv([0, N, N, N, N, N, 0, N, N, N, 0, N, N, N, 3, N], up(i)), 26, 0.36, 2.4, bright=420, bite=900, snap=6)
        # sixteenth-note machines, opening up as a section goes on
        if sec in ("pulse", "full", "beat2"):
            arp = [0, 7, 12, 7, 15, 12, 7, 12, 0, 7, 12, 19, 15, 12, 10, 7]
            b.line(bar, mv(arp, up(i)), 50, 0.10, .7, -.35, .3, .38, bright=700, bite=1300 + 260 * (i % 12), square=True, snap=24)
        if sec in ("full", "glide"):
            b.line(bar, mv([0, N, N, N, N, N, 3, N, N, N, 7, N, N, N, 6, N] if i % 2 == 0 else [5, N, N, N, N, N, 3, N, N, N, 1, N, N, N, N, N], 0), 62, 0.11, 3, .3, .5, .45, bright=900, bite=2200, drive=1.6, snap=5)
    b.duck(0.65, 0.26)
    for bar, i, sec in plan:
        if sec in drums:
            b.hit(lambda: snare(r, 185, .22, 2.4), bar, "----x-------x---" if i % 4 < 3 else "----x-------x-.o", 0.36, 0.04, 0.25)
            b.hit(lambda: tick(r, .07, 6000, 13500), bar, "--x---x---x---x-", 0.20, 0.3, 0.1)
            b.hit(lambda: tick(r, .03, 7000, 14000), bar, "x.o.x.o.x.o.x.oo", 0.11, -0.3, 0.1)
        if sec in ("full", "beat2"):
            b.hit(lambda: anvil(r, 390, .3), bar, "---o--o----o--.-", 0.09, -0.55, 0.4)
        if sec in ("pulse", "glide"):
            b.hit(lambda: tick(r, .03, 7000, 14000), bar, "..o...o...o...o.", 0.12, 0.35, 0.2)
        # relays and valves
        if i % 2:
            tr.add(tick(r, .16, 1800, 5200), b.at(bar, 14), .13, .7, .5)
        if i % 4 == 3:
            n = int(b.step * 8 * SR)                          # steam, into the next phrase
            tr.add(band(r.normal(0, 1, n), 1500, 9000) * np.linspace(0, 1, n) ** 3, b.at(bar, 8), .10, 0, .5)
        if i % 8 == 0:
            tr.add(metal(r, 61, 5), b.at(bar, 0), 0.26, -0.5, 0.8)
    tr.render("qdc_e1", 2.4, 3200, -15.5, .7, sub=-4, edge=6)


def e2():
    """The Sunken Dungeon: hardly any beat, and nobody there. Water, chains, and something large turning over."""
    b = Beat(60, 34, 22)                                      # only a ruler to place things by: 136 seconds
    tr, r = b.tr, b.tr.rng
    L, t = tr.len, np.arange(tr.n) / SR
    whole = lambda f: round(f * L) / L
    tr.bed(drone(tr, 32.7, (1, 1.498, 2.0, 2.119), cycles=5, bright=240, drive=1.3), 0.8, 0.35)
    tr.bed(band(tr.noise(), 120, 420) * tr.lfo(9, 0, 1) ** 2, 0.30, 0.6)          # wind in the drains
    # Two or three hollow notes hanging in the air, never quite a chord, each sliding a little sour.
    for semis, cyc, g in ((24, 3, .05), (25, 4, .04), (30, 5, .045), (36, 3, .03), (37, 7, .025), (43, 5, .018)):
        for ch in (0, 1):
            f = whole(32.7 * 2 ** (semis / 12))
            wob = .8 * np.sin(TAU * whole(.11 + .03 * ch) * t + semis)
            v = sum(np.sin(TAU * f * k * t + k * wob + r.uniform(0, 6)) * a for k, a in ((1, 1), (2, .35), (3, .18), (4, .06)))
            side = np.zeros((2, tr.n)); side[ch] = v * np.clip(tr.lfo(cyc, -.5, 1), 0, 1)
            tr.bed(side, g, .9)

    def glass(f, dur):
        """A wet finger round the rim of something."""
        n = int(dur * SR); s = np.arange(n) / SR
        v = sum(np.sin(TAU * f * m * s + 1.5 * np.sin(TAU * 4.7 * s) * m * .3) * a for m, a in ((1, 1), (2.01, .3), (2.99, .22), (5.2, .06)))
        return v * env(n, dur * .5, dur * .45) * (1 + .3 * np.sin(TAU * 5.3 * s))

    def turnover(dur=6):
        """The thing under the floor."""
        n = int(dur * SR); s = np.linspace(0, 1, n)
        f = np.interp(s, [0, .4, 1], [38, 54, 31]) * (1 + .05 * np.sin(TAU * 3.1 * s * dur))
        return np.tanh(peaks(saw(f) + r.normal(0, .5, n), ((95, 30, 1), (210, 50, .7), (430, 90, .25))) * 2.5) * env(n, dur * .35, dur * .5)

    def chain():
        n = int(1.6 * SR); v = np.zeros(n)
        for _ in range(16):
            c = anvil(r, r.uniform(1300, 3100), .12); i = int(r.beta(1.5, 2.5) * (n - len(c)))
            v[i:i + len(c)] += c * r.uniform(.1, .6)
        return v

    def drip(f):
        n = int(0.2 * SR); s = np.arange(n) / SR
        return np.sin(TAU * (f * s + f * 0.8 * s ** 2)) * np.exp(-s * 34)

    def steps():
        """Somebody else is down here. They stop when you do."""
        v = np.zeros(int(5.5 * SR))
        for k in range(int(r.integers(4, 8))):
            c = band(thud(r, 70, .25), 50, 900); i = int((k * .68 + r.uniform(0, .04)) * SR)
            v[i:i + len(c)] += c * (.6 + .4 * (k % 2))
        return v
    for bar in range(b.bars):                                 # a slow double knock, and only now and then
        if bar % 8 in (2, 3, 4, 5):
            tr.add(kick(r, 38, 1.0, .2, 1.4), b.at(bar, 0), .62, 0, .35)
            tr.add(kick(r, 36, 1.0, .1, 1.4), b.at(bar, 3), .38, 0, .35)
        for k in range(int(r.integers(2, 5))):
            at, f, p = b.at(bar, r.uniform(0, 16)), r.choice([660, 830, 1108, 1244, 1480, 1975]), r.uniform(-.9, .9)
            for e in range(4):
                tr.add(drip(f), at + e * .37, .13 * .5 ** e, p * (-1) ** e, .75)
    spread = lambda n, o=0.0: [L * (k + o) / n for k in range(n)]
    scatter(tr, lambda: glass(r.choice([523, 554, 740, 784, 831]), r.uniform(6, 10)), spread(9, .3), .10, .95)
    scatter(tr, lambda: turnover(r.uniform(5, 8)), spread(5, .55), .34, .6, .4)
    scatter(tr, chain, spread(6, .15), .10, .85)
    scatter(tr, steps, spread(4, .8), .34, .75, .9)
    scatter(tr, lambda: scrape(r, r.uniform(5, 9), r.uniform(150, 240), r.uniform(100, 200)), spread(5, .1), .17, .85)
    scatter(tr, lambda: metal(r, r.uniform(44, 74), 9, .6), spread(8, .45), .30, .92)
    scatter(tr, lambda: metal(r, r.uniform(44, 74), 8, .8)[::-1].copy(), spread(4, .65), .24, .9)      # the same, arriving
    tr.render("qdc_e2", 7.5, 2300, -17, 1.0, sub=-2, edge=5)


def e3():
    """The Flesh Temple: the heartbeat, the breathing, and everybody who is still alive in the walls."""
    b = Beat(84, 44, 33)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(8, "heart"), (12, "beat"), (8, "alone"), (12, "beat"), (4, "alone")])
    tr.bed(drone(tr, 32.7, (1, 1.414, 2, 2.97), bright=320, drive=2.4), 0.7, 0.25)
    for bar, i, sec in plan:
        b.kick(bar, "x-o-----x-o-----" if sec != "beat" or i % 2 else "x-o-----x-o---o-", 0.9 if sec != "alone" else .6, f=42, click=0.25, dur=.6)
    for bar, i, sec in plan:
        if sec == "beat":
            b.line(bar, [0, N, N, 0, N, N, 6, N, 0, N, N, 5, N, N, 1, N], 24, 0.28, 1.4, bright=420, bite=1300, drive=4, snap=10)
        if sec != "heart" and i % 2 == 0:                      # something bowed, down in the floor
            for step, note in ((0, 31), (6, 30), (11, 25)):
                n = int(b.step * 6 * SR)
                f = 440 * 2 ** ((note - 69) / 12) * (1 + .012 * np.sin(TAU * 4.1 * np.arange(n) / SR))
                v = np.tanh(band(saw(f) + saw(f * 1.011) + r.normal(0, .5, n), 40, 620) * 1.6)
                tr.add(v * env(n, .25, .7), b.at(bar, step), .13, .3 * (-1) ** step, .55)
    b.duck(0.55, 0.3)
    for bar, i, sec in plan:
        n = int(b.step * 16 * SR); s = np.linspace(0, 1, n)
        br = peaks(r.normal(0, 1, n), [(300, 90, 1), (700, 140, 0.5), (1700, 300, 0.2)])
        br = br / np.abs(br).max() * (np.exp(-((s - 0.25) / 0.10) ** 2) * 0.6 + np.exp(-((s - 0.70) / 0.14) ** 2))
        tr.add(br, b.at(bar, 0), 0.28, 0.4 * math.sin(bar), 0.45)
        if sec == "beat":
            b.hit(lambda: snare(r, 140, 0.5, 2), bar, "--------x-------", 0.36, 0, 0.5)
            if i % 4 == 2:
                b.hit(lambda: anvil(r, 98, 0.9), bar, "------x--x------", 0.16, -0.5, 0.6)
        if i % 2 == 0:                                         # wet things underfoot
            m = int(.3 * SR)
            sq = band(r.normal(0, 1, m), 250, 1500) * np.hanning(m) * (1 + np.sin(TAU * 34 * np.arange(m) / SR))
            tr.add(sq / np.abs(sq).max(), b.at(bar, r.uniform(0, 14)), .13, r.uniform(-.8, .8), .4)
    L = tr.len
    far = Track(L, 34)                                         # everyone else, somewhere down the hall
    man, woman = lambda: cry(r, r.uniform(1.8, 3.4), "man"), lambda: cry(r, r.uniform(1.6, 3.0), "woman")
    # The ones with words: when (0 to 1), who, how loud, which side
    for at, who, g, pan in (
            (.030, "m_letdie", .17, -.5), (.075, "m_ohgod2", .38, .35), (.125, "w_please", .24, -.6), (.170, "m_hurts", .25, .6),
            (.215, "w_ohgod", .31, -.2), (.262, "m_stop", .27, .5), (.300, "w_kill", .22, -.7), (.345, "m_no", .30, .1),
            (.400, "w_help", .22, .7), (.435, "m_killme", .27, -.3), (.505, "w_skin", .20, .4), (.545, "m_ohgod", .38, -.5),
            (.590, "w_no", .25, .3), (.640, "m_hurts", .20, -.8), (.685, "w_kill", .24, .6), (.725, "m_ohgod2", .38, -.1),
            (.770, "w_please", .20, .8), (.810, "m_stop", .27, -.4), (.850, "w_ohgod", .24, .2), (.895, "m_killme", .27, .5),
            (.955, "m_letdie", .19, -.2)):
        far.add(said(who, r.uniform(1.0, 1.14)), L * at, g, pan * .7, .92)
    # The ones past words. Never evenly: they set each other off.
    scatter(far, woman, (L * .06, L * .24, L * .41, L * .61, L * .83), .17, .88)
    scatter(far, man, (L * .10, L * .19, L * .32, L * .38, L * .57, L * .66, L * .75, L * .87), .24, .84)
    scatter(far, lambda: scream(r, r.uniform(3, 5), r.uniform(75, 120), "moan"), (L * .02, L * .30, L * .47, L * .52, L * .70, L * .93), .28, .85)
    for at, d, p in ((.455, 9, -.6), (.91, 8, .65)):           # sometimes, in the quiet parts, a child
        far.add(sobbing(r, d), L * at, .15, p, .9)
    scatter(far, lambda: whisper(r, r.uniform(3, 6)), (L * .10, L * .47, L * .80), 0.09, 0.5)
    # Walls take the edge off a voice and leave the echo.
    muffled = band(far.dry * .5 + far.wet, 170, 1050, .8)
    tr.wet += muffled * .46
    tr.dry += muffled * .025
    tr.render("qdc_e3", 3.6, 2900, -15.5, .9, sub=-3, edge=2)


def rumble(tr, cyc):
    return band(tr.noise(), 26, 95) * tr.lfo(cyc, 0.3, 1) * 5


def slam(rng, midi, dur=.42):
    """A bass hit you feel in the desk: a note, a kick and a door, all at once."""
    n = int(dur * SR); t = np.arange(n) / SR
    f = 440 * 2 ** ((midi - 69) / 12)
    v = np.sin(TAU * (f * t + 1.6 * (1 - np.exp(-t * 30))))
    v += .5 * np.sin(TAU * f * 2 * t) + .28 * np.sin(TAU * f * 3 * t) + .16 * np.sin(TAU * f * 5 * t) * np.exp(-t * 9)
    v = np.tanh(v * 2.6) * np.exp(-t * 5.2)
    return (v + band(rng.normal(0, 1, n), 150, 2400) * np.exp(-t * 55) * .5) * env(n, .002, .12)


def wall(midi, dur, seed=1):
    """A chord left ringing in front of a wall of amplifiers: more fuzz than string, and it hardly dies away."""
    key = ("wall", midi, round(dur, 3), seed)
    if key not in _synths:
        rng = np.random.default_rng(seed * 131 + midi)
        n = int(dur * SR)
        t = np.arange(n) / SR
        out = np.zeros(n)
        for semis, g in ((0, 1), (7, .75), (12, .55), (-12, .5)):
            f = 440 * 2 ** ((midi + semis - 69) / 12) * (1 + rng.uniform(-.003, .003))
            for k in range(1, int(min(30, 4200 / f))):
                out += g * np.sin(TAU * f * k * t + rng.uniform(0, 6)) / k ** .8 * np.exp(-t * .22 * (1 + k * .06))
        out = band(out, 45, 4200)
        out = np.tanh(out * 22) + .3 * np.sign(out) * np.minimum(1, np.abs(out) * 30)
        out += band(rng.normal(0, 1, n), 300, 4000) * .07                      # the hiss of it
        out = peaks(out, [(90, 60, 1), (240, 160, .8), (700, 400, .5), (1700, 700, .55), (2700, 600, .35)])
        out = band(out, 38, 3600)
        _synths[key] = out / np.abs(out).max() * env(n, .012, min(1.2, dur * .25))
    return _synths[key]


def feedback(rng, midi, dur, slide=0.0):
    """A string that has started to sing by itself: it swells up out of the chord, and wavers."""
    n = int(dur * SR)
    t = np.linspace(0, 1, n)
    f = 440 * 2 ** ((midi + slide * np.clip((t - .55) * 4, 0, 1) - 69) / 12)
    f = f * (1 + .006 * np.sin(TAU * 4.7 * t * dur) * np.clip(t * 2 - .4, 0, 1))
    ph = np.cumsum(f) / SR
    v = np.sin(TAU * ph) + .35 * np.sin(TAU * 2 * ph + .4) * t + .2 * np.sin(TAU * 3 * ph) * t ** 2
    v = np.tanh(v * (1 + 3 * t)) * np.clip(t * 1.6, 0, 1) ** 2
    return (v + band(rng.normal(0, 1, n), 1500, 6000) * .03) * env(n, dur * .4, dur * .22)


def growl(rng, dur, pitch=74, vowel="o"):
    """From the stomach, not the throat."""
    n = int(dur * SR)
    t = np.linspace(0, 1, n)
    k = n // 220 + 2
    f0 = pitch * np.interp(t, [0, .15, .7, 1], [1.12, 1, .94, .72]) * (1 + np.interp(np.arange(n), np.arange(k) * 220, rng.normal(0, .05, k)))
    src = saw(f0) + .8 * saw(f0 * .5) + rng.normal(0, 1.3, n)
    src *= 1 + .7 * np.sign(np.sin(TAU * np.cumsum(f0) / SR / 3))              # the rattle
    forms = {"o": ((380, 80, 1), (760, 110, .8), (2250, 260, .35)), "a": ((640, 110, 1), (1080, 140, .8), (2400, 260, .5)),
             "u": ((290, 70, 1), (620, 100, .7), (2100, 260, .25)), "e": ((480, 90, 1), (1500, 170, .6), (2500, 260, .5))}[vowel]
    v = peaks(src, forms)
    v = np.tanh(v / np.abs(v).max() * 5)
    return band(v, 70, 5200) * env(n, min(.03, dur * .2), dur * .35)


def toll(rng, f, dur=9):
    """A bell the size of a house."""
    n = int(dur * SR); t = np.arange(n) / SR
    v = sum(np.sin(TAU * f * m * t + rng.uniform(0, 6)) * a * np.exp(-t * d) for m, a, d in ((.5, .8, .28), (1, 1, .4), (1.19, .7, .55), (1.51, .5, .7), (2.0, .6, .8), (2.74, .35, 1.4), (4.1, .2, 2.4)))
    return np.tanh(v + band(rng.normal(0, 1, n), 300, 4000) * np.exp(-t * 50)) * env(n, .002, 2)


def e4():
    """The Hollow Star: doom. A chord every few seconds, and what the amplifiers do in between."""
    b = Beat(52, 40, 44)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(4, "void"), (8, "riff"), (4, "void"), (8, "march"), (4, "bells"), (8, "riff"), (4, "fall")])
    R = 28                                                   # E, as low as a guitar goes and then some
    tr.bed(drone(tr, 20.6, (1, 1.498, 2, 2.119, 3.17), cycles=5, bright=300, drive=3.2), .62, .3)
    tr.bed(rumble(tr, 5), .26, .1)
    tr.bed(band(tr.noise(), 400, 2600) * tr.lfo(9, 0, 1) ** 3, .05, .6)          # wind, where there is no air
    # riffs: (sixteenth, how long, semitones up). The second half of each pair falls instead of resolving.
    riffs = {"riff": (((0, 12, 0), (12, 4, 1)), ((0, 10, 6), (10, 6, 5)), ((0, 12, 0), (12, 4, 3)), ((0, 8, 1), (8, 8, -1))),
             "march": (((0, 6, 0), (6, 2, 0), (8, 6, 0), (14, 2, 3)), ((0, 6, 1), (6, 2, 1), (8, 8, 1)), ((0, 6, 0), (6, 2, 0), (8, 6, 6), (14, 2, 5)), ((0, 8, 3), (8, 4, 1), (12, 4, 0))),
             "bells": (((0, 16, 0),), ((0, 16, 1),), ((0, 16, -2),), ((0, 16, -1),)),
             "fall": (((0, 16, 6),), ((0, 16, 3),), ((0, 16, 1),), ((0, 16, 0),)),
             "void": (((0, 16, 0),), (), ((0, 16, 1),), ())}
    for bar, i, sec in plan:
        for at, ln, up in riffs[sec][i % 4]:
            quiet = sec == "void"
            for seed, pan in ((1, -.8), (2, .8)):
                tr.add(wall(R + up, b.step * ln * 1.06, seed), b.at(bar, at) + (seed - 1) * .013, .20 if quiet else .43, pan, .5 if quiet else .16)
            tr.add(synth(R + up - (0 if up < 0 else 0), b.step * ln, bright=260, bite=700, drive=5, snap=2), b.at(bar, at), .16 if quiet else .30, 0, .06)
    for bar, i, sec in plan:
        if sec == "riff":                                    # drums that wait for you
            b.kick(bar, ("x-----------o-x-", "x---------x-----", "x-----------o-x-", "x-------x---x-xx")[i % 4], .95, .2, f=40, dur=.9, click=.9, drive=2.6)
        elif sec == "march":
            b.kick(bar, "x-----x-x-------" if i % 4 < 3 else "x-----x-x-x-x-xx", .95, .2, f=41, dur=.8, click=1.0, drive=2.8)
        elif sec in ("bells", "fall"):
            b.kick(bar, "x---------------", .9, .35, f=37, dur=1.3, click=.4, drive=2.2)
    b.duck(.45, .4)
    for bar, i, sec in plan:
        if sec in ("riff", "march"):
            b.hit(lambda: snare(r, 128, .7, 2.6), bar, "--------x-------" if sec == "riff" or i % 4 < 3 else "--------x-----oo", .66, 0, .42)
            b.hit(lambda: band(r.normal(0, 1, int(SR * 1.1)), 2600, 10500) * np.exp(-np.arange(int(SR * 1.1)) / SR * 4.5), bar, "x---x---x---x---" if sec == "march" else "x-------x-------", .13, .35, .3)
        if i % 4 == 0 and sec != "void":
            tr.add(band(r.normal(0, 1, SR * 5), 1500, 9000) * np.exp(-np.arange(SR * 5) / SR * .9), b.at(bar, 0), .24, -.3, .45)
        if sec in ("bells", "void") and i % 2 == 0 or sec == "fall":
            tr.add(toll(r, 41.2 * (1 if i % 4 else 1.0595)), b.at(bar, 0), .34, (-.4, .4)[i // 2 % 2], .7)
        # a lead that can't find the key
        if sec == "march" and i >= 4 or sec == "fall":
            for at, m, ln in ((0, (24, 25, 30, 27)[i % 4], 9), (8, (23, 28, 29, 24)[i % 4], 9)):
                tr.add(feedback(r, R + 12 + m, b.step * ln, -1), b.at(bar, at), .085, .5 if at else -.5, .65)
    L = tr.len
    sing = [L * x for x in (.045, .125, .20, .285, .36, .43, .52, .60, .69, .775, .86, .95)]
    for k, at in enumerate(sing):                            # feedback, never on the beat
        tr.add(feedback(r, (64, 71, 75, 59, 76, 70)[k % 6], r.uniform(6, 11), (0, 5, -1, 7, -2, 1)[k % 6]), at, .10, r.uniform(-.8, .8), .55)
    far = Track(L, 45)
    # Whoever got here first. They are a long way down, and slowed.
    for at, who, g, pan, slow in ((.07, "m_ohgod2", .30, -.5, 1.5), (.16, "w_skin", .22, .6, 1.35), (.31, "m_no", .32, .2, 1.6), (.44, "w_help", .24, -.7, 1.4),
                                  (.57, "m_letdie", .28, .5, 1.5), (.66, "w_ohgod", .26, -.3, 1.45), (.80, "m_killme", .30, .7, 1.6), (.92, "w_kill", .24, -.6, 1.4)):
        far.add(said(who, slow), L * at, g, pan, .95)
    scatter(far, lambda: cry(r, r.uniform(2.6, 5.0), "man"), [L * x for x in (.02, .14, .27, .41, .49, .63, .74, .89)], .32, .9, .9)
    scatter(far, lambda: cry(r, r.uniform(2.4, 4.4), "woman"), [L * x for x in (.10, .23, .38, .55, .71, .83, .97)], .22, .92, .9)
    scatter(far, lambda: growl(r, r.uniform(3, 6), r.uniform(48, 62), "u"), [L * x for x in (.05, .34, .46, .59, .78, .90)], .42, .8, .5)
    far.dry = band(far.dry, 150, 1500, .8); far.wet = band(far.wet, 150, 1500, .8)
    tr.wet += (far.dry * .4 + far.wet) * .62
    tr.dry += far.dry * .08
    scatter(tr, lambda: whisper(r, r.uniform(4, 8)), [L * x for x in (.0, .37, .46, .61, .93)], .10, .45, .95)
    scatter(tr, lambda: scrape(r, r.uniform(6, 10), 210, 90), [L * x for x in (.08, .29, .58, .81)], .16, .8)
    tr.render("qdc_e4", 6.0, 2600, -14.5, .85, sub=-1, edge=4)


def buzzsaw(midi, dur, seed=1, mute=False, fifth=True):
    """The Stockholm sound: every knob on the pedal at ten, all grit round 1 kHz and a wall of low end."""
    key = ("buzz", midi, round(dur, 3), seed, mute, fifth)
    if key not in _synths:
        rng = np.random.default_rng(seed * 100 + midi)
        n = int(dur * SR)
        t = np.arange(n) / SR
        out = np.zeros(n)
        for semis, g in ((0, 1), (7, .75), (12, .5)) if fifth else ((0, 1), (.07, .7)):
            f = 440 * 2 ** ((midi + semis - 69) / 12) * (1 + rng.uniform(-.003, .003))
            damp = 7 if mute else .4
            for k in range(1, int(min(44, SR / 2.3 / f))):
                out += g * np.sin(TAU * f * k * t + rng.uniform(0, 6)) / k ** .85 * np.exp(-t * damp * (1 + k * (.5 if mute else .05))) * abs(math.sin(k * math.pi * .11))
        out = np.tanh(band(out, 90, 7000) * 24)
        out = np.tanh(peaks(out, [(120, 60, .5), (950, 260, 1), (1300, 300, .9)]) * 3.2)
        out = peaks(out, [(115, 65, 1.0), (260, 130, .45), (1000, 420, .95), (1500, 500, .6), (3000, 900, .5)])
        out = band(out, 72, 6200)
        _synths[key] = out / np.abs(out).max() * env(n, .0015, .025 if mute else .04)
    return _synths[key]


def wail(points, dur, seed=1, shake=5.6, wide=.35):
    """A lead guitar with an arm on it. points: (when 0..1, midi note), slid between; ends however it ends."""
    rng = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    at, note = zip(*points)
    m = np.interp(t / dur, at, note)
    k = int(.012 * SR)                                       # fingers, not switches
    m = np.convolve(np.pad(m, (k, k), mode="edge"), np.ones(k) / k, "same")[k:-k]
    m = m + wide * np.sin(TAU * shake * t + rng.uniform(0, 6)) * np.clip(t * 4 - .3, 0, 1)
    v = saw(440 * 2 ** ((m - 69) / 12))
    v = np.tanh(band(v, 200, 7000) * 5)
    v = band(peaks(v, [(700, 400, .8), (1500, 700, 1), (2900, 900, .8)]), 260, 6200)
    return v / np.abs(v).max() * env(n, .004, min(.09, dur * .3))


def boss4():
    """What lives in the Hollow Star. Two parents: Swedish death metal for the
    sound, the grooves and the graveyard tunes, and Californian thrash for the
    speed, the chromatic riffs and the screaming leads. The riffs are our own.
    The guitars are the front of it; the drums sit behind them and stay dry."""
    b = Beat(196, 116, 56)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(4, "in"), (12, "thrash"), (12, "groove"), (8, "tomb"), (12, "thrash"), (8, "leads"), (8, "crawl"), (12, "groove"), (8, "tomb"), (12, "thrash"), (8, "leads"), (12, "crawl")])
    R = 33                                                   # A
    DRUMS = .56                                              # the whole kit, against everything else
    # x: the open string, muted. A number: a chord that many semitones up, held to the next stroke.
    thrash = ("xx1xx2xx1xx0xx6-", "xx1xx2xx1xx06-5-", "xx1xx2xx1xx0xx6-", "8-7-6-xx3-2-1-xx")
    groove = ("0---xx3-x-1---x-", "0---xx3-x-6-5-3-", "0---xx3-x-1---x-", "8--7--6-3--1--xx")
    crawl = ("0-------1-------", "0-------6---5---", "0-------1-------", "3-------2---1-x-")
    tomb = ((0, 0, 3, 3), (1, 1, 0, 0), (6, 6, 5, 5), (3, 3, 1, 1))       # what is under the tune
    tune = ((12, 15, 13, 12, 8, 7, 8, 12), (13, 16, 13, 12, 13, 8, 7, 7), (18, 17, 15, 12, 17, 15, 13, 12), (15, 13, 12, 8, 13, 12, 8, 7))

    def both(m, ln, at, g, mute=False):
        for seed, pan in ((1, -.95), (2, .95), (3, -.55), (4, .55)):       # four takes, never quite together
            tr.add(buzzsaw(m, ln, seed, mute), at + (seed - 1) * .003, g * (.75 if seed < 3 else .5), pan, .04)
        tr.add(synth(m - 12, ln, bright=420, bite=1500, drive=5, snap=10), at, g * .5, 0, .03)

    def riff(pat, bar, g):
        for k, c in enumerate(pat):
            if c == "-":
                continue
            ring = 1
            while k + ring < 16 and pat[k + ring] == "-":
                ring += 1
            both(R if c == "x" else R + int(c, 16), b.step * (1.1 if c == "x" else ring * .98), b.at(bar, k), g * (.88 if c == "x" else 1), c == "x")
    for bar, i, sec in plan:
        if sec == "thrash":
            riff(thrash[i % 4], bar, .52)
        elif sec == "leads":
            riff(thrash[i % 4], bar, .42)
        elif sec == "groove":
            riff(groove[i % 4], bar, .56)
        elif sec == "crawl":
            riff(crawl[i % 4], bar, .60)
            if i % 4 == 2:                                   # a cold little tune over the top
                for k, m in enumerate((24, 25, 30, 27)):
                    tr.add(wail([(0, R + m), (1, R + m)], b.step * 3.9, 20 + k), b.at(bar, k * 4), .13, .35, .5)
        elif sec == "tomb":
            for k in range(16):                              # tremolo picking, in two parts
                both(R + tomb[i % 4][k // 4], b.step * 1.04, b.at(bar, k), .33 * (1 if k % 4 == 0 else .86))
                m = R + 12 + tune[i % 4][k // 2]
                for pan, up, seed in ((-.45, 0, 5), (.45, 3 if tune[i % 4][k // 2] in (12, 13, 17) else 4, 6)):
                    tr.add(buzzsaw(m + up, b.step * 1.04, seed, fifth=False), b.at(bar, k), .24, pan, .2)
        elif sec == "in":
            if i == 0:
                for seed, pan in ((1, -.8), (2, .8)):
                    tr.add(wall(R, b.step * 46, seed), b.at(bar, 0), .45, pan, .15)
                tr.add(feedback(r, 76, b.step * 50, 7), b.at(bar, 0), .15, .3, .5)
            elif i == 3:
                riff("0---1---6-5-3-1-", bar, .5)
        if sec == "leads":                                   # two of them, taking turns and then not
            who, pan = (30, -.4) if i % 4 < 2 else (31, .4)
            if i % 2 == 0:
                q = R + 36
                run = [q + int(r.choice([0, 1, 3, 4, 6, 7, 10, 12])) for _ in range(12)]
                pts = [(0, q + 7), (.05, q + 12), (.22, q + 12), (.23, q + 13), (.30, q + 13)]
                for k, m in enumerate(run):                  # a flurry
                    pts += [(.31 + k * .032, m), (.335 + k * .032, m)]
                pts += [(.70, q + 15), (.84, q + 15.5), (1, q - (12 if i % 4 else -6))]       # and the arm goes down, or up
                tr.add(wail(pts, b.step * 31, who + i, 6.4, .5), b.at(bar, 0), .25, pan, .3)
            if i >= 6:
                tr.add(wail([(0, R + 40), (.5, R + 43), (1, R + 28)], b.step * 15, 50 + i, 7, .6), b.at(bar, 0), .17, -pan, .35)
    # ---- the kit: tight, dry, and behind the guitars ----
    hit = dict(f=54, dur=.15, click=1.1, drive=2.2)
    for bar, i, sec in plan:
        if sec in ("thrash", "leads"):
            b.kick(bar, ("x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-xxxx")[i % 4 == 3], .74 * DRUMS, .03, **hit)
        elif sec == "groove":
            b.kick(bar, ("x---xxx-x-x---x-", "x---xxx-x-xxxxxx")[i % 2], .84 * DRUMS, .03, **hit)
        elif sec == "tomb":
            b.kick(bar, "xoxoxoxoxoxoxoxo", .56 * DRUMS, .03, **hit)
        elif sec == "crawl":
            b.kick(bar, ("x-------x-----x-", "x-------x---xxxx")[i % 4 == 3], .95 * DRUMS, .05, f=48, dur=.3, click=1, drive=2.2)
        else:
            b.kick(bar, "x-------x-------" if i < 3 else "x---x---x-x-x-x-", .85 * DRUMS, .06, f=48, dur=.3, click=1, drive=2.2)
    b.duck(.14, .05)
    ride = lambda: tick(r, .11, 3800, 11000)
    for bar, i, sec in plan:
        if sec in ("thrash", "leads"):                       # the skank beat
            b.hit(lambda: snare(r, 205, .16, 2.0), bar, "--x---x---x---x-" if i % 4 < 3 else "--x---x-x-x-xxxx", .50 * DRUMS, 0, .09)
            b.hit(ride, bar, "x-x-x-x-x-x-x-x-", .20 * DRUMS, .35, .08)
        elif sec == "groove":
            b.hit(lambda: snare(r, 190, .22, 2.2), bar, "----x-------x---" if i % 4 < 3 else "----x---x--x--xx", .70 * DRUMS, 0, .12)
            b.hit(ride, bar, "x---x---x---x---", .28 * DRUMS, .35, .1)
        elif sec == "tomb":
            b.hit(lambda: snare(r, 200, .18, 2.0), bar, "----x-------x---", .58 * DRUMS, 0, .12)
            b.hit(ride, bar, "x---x---x---x---", .24 * DRUMS, .35, .1)
        elif sec == "crawl":
            b.hit(lambda: snare(r, 172, .34, 2.4), bar, "--------x-------", .85 * DRUMS, 0, .2)
            b.hit(ride, bar, "x-------x-------", .30 * DRUMS, -.35, .2)
        if i % 4 == 0 and (sec != "in" or i == 0):
            tr.add(band(r.normal(0, 1, SR * 2), 2300, 11000) * np.exp(-np.arange(SR * 2) / SR * 2.6), b.at(bar, 0), .26 * DRUMS, .4, .2)
        # the voice: low, and a line to every two bars
        lines = {"thrash": ((3, "a"), (3, "o"), (4, "a"), (12, "e")), "groove": ((6, "o"), (6, "u"), (4, "a"), (10, "o")), "crawl": ((12, "u"), (16, "o"))}
        if sec in lines and i % 2 == 0:
            at = 0
            for ln, vow in lines[sec]:
                tr.add(growl(r, b.step * ln * .95, r.uniform(60, 74) * (.8 if sec == "crawl" else 1), vow), b.at(bar, at), .38, 0, .16)
                at += ln
        if sec == "tomb" and i % 4 == 0:
            tr.add(cry(r, b.step * 46, "man"), b.at(bar, 0), .17, -.2, .55)
        if sec == "crawl" and i % 4 == 0:
            tr.add(toll(r, 110, 7), b.at(bar, 0), .16, 0, .5)
    tr.bed(drone(tr, 27.5, (1, 1.06, 1.5, 2), bright=600, drive=5), .08, .2)
    tr.render("qdc_boss4", .9, 4600, -13.0, .6, sub=-2, edge=1)


def boss_metal():
    """Something that size gets a band. A swaggering drop-tuned riff, a backbeat, a chorus, and machines filling the gaps."""
    b = Beat(116, 56, 55)
    tr, r = b.tr, b.tr.rng
    plan = later(b, [(4, "in"), (8, "riff"), (8, "verse"), (8, "chorus"), (8, "riff"), (4, "break"), (8, "chorus"), (8, "riff")])
    R = 35                                                   # a low B
    # x muted chug on the root, X the same an octave of nothing: letters are ringing chords, semitones up in hex
    riffs = {"riff": ["0--x3-x-5-6-5-3-", "0--x3-x-0---a-c-", "0--x3-x-5-6-5-3-", "0--x6---5---3-1-"],
             "verse": ["x-----x---x-----", "x-----x---x-3-5-", "x-----x---x-----", "x-----x-6-5-3-1-"],
             "chorus": ["0-------0---0-0-", "8-------8---8-8-", "3-------3---3-3-", "a-------a---6-5-"],
             "in": ["----------------", "0---------------", "----------------", "0-------xxxxxxxx"], "break": ["x---x---x---x---", "x---x---x-x-x---", "x---x---x---x---", "x-x-x-x-xxxxxxxx"]}
    for bar, i, sec in plan:
        pat = riffs[sec][i % 4]
        for k, c in enumerate(pat):
            if c == "-":
                continue
            ring = 1
            while k + ring < 16 and pat[k + ring] == "-":
                ring += 1
            m, mute = (R, True) if c == "x" else (R + int(c, 16), False)
            ln = b.step * (1.6 if mute else min(ring * .97, 8))
            for seed, pan in ((1, -.75), (2, .75)):          # played twice, one each side
                tr.add(guitar(m, ln, seed, mute), b.at(bar, k) + (seed - 1) * .007, .50 if mute else .46, pan, .06)
            tr.add(synth(m - 12, ln, bright=500, bite=1500, drive=4, snap=8), b.at(bar, k), .27, 0, .05)     # bass under it
        if sec in ("verse", "in", "break"):                  # the sequencer carries these
            b.line(bar, [0, 12, 0, 0, 12, 0, 3, 0, 0, 12, 0, 0, 6, 0, 5, 3], R, .17, .7, 0, .1, bright=900, bite=1600 + 500 * (i % 8), drive=4, snap=20)
        if sec == "riff":
            b.line(bar, [0, 0, 12, 0, 0, 0, 12, 0, 0, 0, 12, 0, 0, 0, 12, 0], R + 12, .07, .6, .2, .2, bright=1500, bite=5000, drive=4, snap=24)
        if sec == "chorus":                                  # a tune you could shout
            tune = ((12, 12, 15), (12, 17, 15), (10, 10, 15), (10, 13, 12))[i % 4]
            for k, m, d in ((0, tune[0], 5.8), (6, tune[1], 3.8), (10, tune[2], 5.8)):
                for pan in (-.35, .35):
                    tr.add(guitar(R + 12 + m, b.step * d, 5 if pan < 0 else 6, fifth=False), b.at(bar, k), .12, pan, .4)
                tr.add(synth(R + 24 + m, b.step * d, bright=1600, bite=4200, drive=3, snap=5), b.at(bar, k), .06, 0, .4)
    for bar, i, sec in plan:
        if sec == "riff":
            b.kick(bar, ("x--x--x---x-x---", "x--x--x---x---x-", "x--x--x---x-x---", "x--x--x-x-x-x-x-")[i % 4], .95, f=50, dur=.32, click=2.2, drive=3)
        elif sec == "verse":
            b.kick(bar, "x---x---x---x---", .92, f=49, dur=.34, click=1.8, drive=3)
        elif sec == "chorus":
            b.kick(bar, "x-----x-x-------" if i % 2 == 0 else "x-----x-x-----x-", .95, f=48, dur=.4, click=2, drive=3)
        elif sec == "break":
            b.kick(bar, ("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-xxxxxxxx")[i % 4], .85, f=48, dur=.3, click=2, drive=3)
        else:
            b.kick(bar, "x-------x-------" if i < 3 else "x---x---x-x-x-xx", .95, f=46, dur=.5, click=1.5, drive=3)
    b.duck(0.4, 0.1)
    for bar, i, sec in plan:
        if sec in ("riff", "verse", "chorus"):
            b.hit(lambda: snare(r, 185, .34, 3.2), bar, "----x-------x---" if i % 4 != 3 else "----x-------x-xx", .72, 0, .24)
            b.hit(lambda: tick(r, .10, 4500, 13000), bar, "x-x-x-x-x-x-x-x-", .24, .3, .1)
            b.hit(lambda: tick(r, .04, 7000, 14000), bar, "--o---o---o---o-", .12, -.4, .1)
            if sec == "verse":
                b.hit(lambda: anvil(r, 610, .3), bar, "--x--x----x--x--", .13, -.5, .3)
        if sec == "chorus":
            b.hit(lambda: metal(r, 520, .5, 2), bar, "x---x---x---x---", .15, .35, .3)
        elif sec == "break":
            b.hit(lambda: anvil(r, 300, .6), bar, "x--x--x-x--x--x-", .26, 0, .4)
            b.hit(lambda: snare(r, 185, .3, 3), bar, "------------x---" if i < 3 else "----x---xxxxxxxx", .55, 0, .25)
        if i % 4 == 0 and sec != "in" or sec == "chorus" and i % 2 == 0:      # crash
            tr.add(band(r.normal(0, 1, SR * 2), 2500, 13000) * np.exp(-np.arange(SR * 2) / SR * 2.4), b.at(bar, 0), .26, .4, .3)
        if i % 4 == 0:
            tr.add(metal(r, 58, 5), b.at(bar, 0), .32, -.3, .6)
    tr.bed(drone(tr, 30.87, (1, 1.06, 1.5, 2), bright=700, drive=5), 0.16, 0.2)
    tr.render("qdc_boss", 1.4, 4200, -13.5, 0.8, sub=-5, edge=3)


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


JIG = ((("Em", "64 67 71 71 69 67"), ("Em", "69 67 64 62 64 --"), ("D", "62 66 69 69 71 69"), ("D", "66 64 62 57 62 --"),
        ("Em", "64 67 71 71 69 67"), ("G", "69 71 74 76 74 71"), ("D", "69 66 62 64 66 69"), ("Em", "67 64 63 64 -- --")),
       (("G", "71 74 79 79 78 76"), ("D", "78 76 74 69 71 74"), ("Em", "76 74 71 67 69 71"), ("B", "69 66 63 59 63 66"),
        ("G", "71 74 79 79 78 76"), ("D", "78 81 78 74 71 69"), ("Em", "71 67 64 66 64 63"), ("Em", "64 -- 64 64 -- --")))
JIG_CHORDS = dict(Em=(40, 52, 55, 59), D=(38, 50, 54, 57), G=(43, 50, 55, 59), B=(47, 51, 54, 59))


def tavern(name="qdc_tavern", e=0.2, form=((0, 0), (0, 1), (1, 1), (0, 2), (1, 2), (1, 3)), brawl=False):
    """The Goose & Gallows: a jig for a lute with four strings, a fiddle that has had
    some, a whistle from somebody at the back, and boots. In a fight it is only faster."""
    bars = [(b, lvl, i) for part, lvl in form for i, b in enumerate(JIG[part])]
    tr = Track(len(bars) * 6 * e, 443 if brawl else 442)
    r = tr.rng
    for i, ((ch, tune), lvl, k) in enumerate(bars):
        c, t0 = JIG_CHORDS[ch], i * 6 * e
        for p, s, g in ((0, 0, .5), (2, 2, .2), (3, 1, .34), (5, 3, .2)):
            tr.add(pluck(c[s], r, .8), t0 + p * e + r.normal(0, .008), g, -.3, .25)
        if lvl >= 2:
            for n, m in enumerate(c[1:]):
                for p in (2, 5):
                    tr.add(pluck(m, r, .9), t0 + p * e + n * .012, .17, .35, .25)
        for p, m in enumerate(tune.split()):
            if m == "--":
                continue
            m, at = int(m), t0 + (p + (.12 if p % 3 == 1 else 0)) * e + r.normal(0, .007)     # it limps, as jigs do
            held = 2 if tune.split()[(p + 1) % 6] == "--" else 1
            tr.add(pluck(m, r, 1.15), at, .5 if p % 3 == 0 else .36, .1, .25)
            if lvl >= 1:                                                               # the fiddle: nearly in tune
                tr.add(reed(m + r.normal(0, .07), e * held * .98, r, 1.1, -.35 if p == 0 else 0), at + .015, (.24, .24, .27, .3)[lvl], .3, .35)
            if lvl >= 2 and p % 3 != 1:
                tr.add(flute(m + 12 + r.normal(0, .05), e * held * 1.1, r), at, .1, -.5, .5)
        tr.add(thud(r, 62, .4), t0, .34 if lvl else .2, 0, .3)                         # a boot on boards
        tr.add(thud(r, 88, .25), t0 + 3 * e, .2 if lvl else .1, .1, .3)
        if lvl >= 1:
            for p in (2, 3, 5):                                                        # mugs
                tr.add(tick(r, .06, 1800, 5200), t0 + p * e, .1, -.4, .35)
        if brawl:
            tr.add(kick(r, 50, .35, .5, 1.6), t0, .5, 0, .1)
            tr.add(kick(r, 50, .35, .5, 1.6), t0 + 3 * e, .42, 0, .1)
            tr.add(skin(r, 96, .35, .5), t0 + 2 * e, .3, .3, .2)
            tr.add(skin(r, 96, .35, .5), t0 + 5 * e, .34, .3, .2)
            if k == 7:                                                                 # there went a table
                tr.add(thud(r, 45, .9), t0 + 4 * e, .5, -.5, .5)
    room = band(tr.noise(), 220, 1100) * tr.lfo(9, .3, 1)                              # people, being there
    tr.bed(room, .014 if brawl else .02, .4)
    tr.render(name, 1.5, 4600, -16.5 if brawl else -18.5, .7)


def brawl():
    tavern("qdc_brawl", .142, ((0, 2), (1, 2), (0, 3), (1, 3)), True)


def wilds():
    """Outside the walls: the same tune, but there's hardly anyone left playing it.
    No voices: the screaming is kept for the Flesh Temple."""
    e = 0.315 * 1.25
    song = [PART_A, PART_A2, PART_B, PART_A]
    bars = [x for part in song for x in part]
    tr = Track(len(bars) * 6 * e, 77)
    r = tr.rng
    tr.bed(drone(tr, 41.2, (1, 1.5, 2, 2.12), bright=320, drive=1.8), 0.42, 0.4)
    tr.bed(band(tr.noise(), 220, 800) * tr.lfo(7, 0.05, 1), 0.06, 0.5, air=True)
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
    tr.render("qdc_wilds", 4.5, 3000, -17.5)


# --- the Tithewood: old instruments, played by nobody you can see ----------------
def reed(midi, dur, rng, bright=1.0, bend=0.0):
    """A hurdy-gurdy's melody string: a wheel for a bow, a box like a throat, and a rattle on the way in."""
    n = int(dur * SR); s = np.arange(n) / SR
    f = 440 * 2 ** ((midi - 69 + bend * np.exp(-s * 9) + .10 * np.sin(TAU * 5.1 * s + rng.uniform(0, 6)) * np.clip(s * 2 - .4, 0, 1)) / 12)
    v = saw(f) + .6 * saw(f * 1.004)
    v += band(rng.normal(0, 1, n), 1200, 5000) * .22
    v = peaks(v, ((330, 90, .8), (760, 160, 1.0), (1450, 260, .7 * bright), (2700, 420, .35 * bright)))
    v *= 1 + .16 * np.sin(TAU * 11 * s)                      # the wheel isn't quite round
    return v / np.abs(v).max() * env(n, .05, min(.35, dur * .4))


def flute(midi, dur, rng, fall=0.0):
    """A wooden pipe with more breath than note. It sags at the end if it's asked to."""
    n = int(dur * SR); s = np.arange(n) / SR; x = s / dur
    f = 440 * 2 ** ((midi - 69 - .5 * np.exp(-s * 16) - fall * np.clip(x * 3 - 2, 0, 1) ** 2 + .16 * np.sin(TAU * 4.6 * s) * np.clip(s * 1.6 - .5, 0, 1)) / 12)
    ph = TAU * np.cumsum(f) / SR
    v = np.sin(ph) + .22 * np.sin(2 * ph) + .13 * np.sin(3 * ph) + .03 * np.sin(4 * ph)
    mid = 440 * 2 ** ((midi - 69) / 12)
    v += band(rng.normal(0, 1, n), mid * .8, mid * 3.5) * .30 + band(rng.normal(0, 1, n), 2500, 7000) * np.exp(-s * 30) * .5
    return v * env(n, .07, min(.5, dur * .45)) * .6


def monk(midi, dur, rng, vowel="o"):
    """Three men on one note, none of them opening their mouths very far."""
    n = int(dur * SR); s = np.arange(n) / SR
    v = np.zeros(n)
    for _ in range(3):
        drift = np.interp(s, np.linspace(0, dur, 6), rng.normal(0, .10, 6))
        f = 440 * 2 ** ((midi - 69 + drift + .07 * np.sin(TAU * rng.uniform(4, 5.4) * s + rng.uniform(0, 6)) - .8 * np.exp(-s * 6)) / 12)
        late = int(rng.uniform(0, .10) * SR)
        v[late:] += saw(f)[:n - late] * rng.uniform(.8, 1.1)
    shape = {"o": ((420, 70, 1), (780, 90, .5), (2500, 200, .07)), "u": ((310, 55, 1), (640, 80, .28), (2300, 200, .03)), "a": ((650, 90, 1), (1080, 110, .7), (2500, 220, .16))}[vowel]
    v = peaks(v, ((130, 60, .5),) + shape) + band(rng.normal(0, 1, n), 400, 2500) * .02
    return v / np.abs(v).max() * env(n, min(.5, dur * .3), min(.9, dur * .4))


def skin(rng, f=74, dur=.7, jingle=0.0):
    """A hoop of wood, a goat, and sometimes a few bits of tin."""
    v = thud(rng, f, dur); s = np.arange(len(v)) / SR
    v = v + band(rng.normal(0, 1, len(v)), 200, 1800) * np.exp(-s * 38) * .5
    return v + band(rng.normal(0, 1, len(v)), 4500, 11000) * np.exp(-s * 13) * jingle


# The tune the wood hums, in D: eight bars of three, as (beat, note, beats). It keeps
# leaning on the E flat, which belongs to some other tune.
TITHE_A = [((0, 62, 2), (2, 65, 1)), ((0, 64, 1.5), (1.5, 62, .5), (2, 60, 1)), ((0, 62, 1), (1, 65, 1), (2, 67, 1)), ((0, 69, 3),),
           ((0, 70, 1.5), (1.5, 69, .5), (2, 67, 1)), ((0, 65, 1), (1, 67, 1), (2, 64, 1)), ((0, 63, 2), (2, 60, 1)), ((0, 62, 3),)]
TITHE_B = [((0, 69, 2), (2, 72, 1)), ((0, 74, 1.5), (1.5, 72, .5), (2, 69, 1)), ((0, 70, 1), (1, 69, 1), (2, 67, 1)), ((0, 69, 3),),
           ((0, 65, 2), (2, 69, 1)), ((0, 67, 1.5), (1.5, 65, .5), (2, 64, 1)), ((0, 65, 1), (1, 63, 1), (2, 60, 1)), ((0, 62, 3),)]
# What the monks stand on under each bar (they sing it and the fifth above: nobody has told them about thirds)
UNDER_A = (50, 48, 50, 53, 55, 53, 51, 50)
UNDER_B = (50, 50, 55, 53, 50, 48, 51, 50)


def gurdy_drone(tr, cyc, gain):
    """The two strings that never stop, and the loose bridge that buzzes when the wheel is jerked."""
    t = np.arange(tr.n) / SR
    for f0, g, ch in ((73.42, 1, 0), (110.0, .7, 1), (146.83, .5, 0), (73.42, .8, 1)):
        f = round(f0 * (1 + (.0015 if ch else 0)) * tr.len) / tr.len
        v = sum(np.sin(TAU * f * k * t + k * .7) / k ** .8 for k in range(1, 14))
        v = peaks(v, ((300, 120, 1), (820, 200, .8), (1700, 300, .35)))
        side = np.zeros((2, tr.n)); side[ch] = v / np.abs(v).max() * tr.lfo(cyc + ch, .35, 1)
        tr.bed(side * g, gain, .45)


def woods():
    """Walking pace, if you were walking behind a coffin."""
    beat = 60 / 63
    form = [("in", None, None), ("flute", TITHE_A, UNDER_A), ("gurdy", TITHE_A, UNDER_A), ("both", TITHE_B, UNDER_B), ("hollow", None, UNDER_B), ("round", TITHE_A, UNDER_A), ("both", TITHE_B, UNDER_B)]
    tr = Track(len(form) * 8 * 3 * beat, 191); r = tr.rng; L = tr.len
    gurdy_drone(tr, 5, .13)
    tr.bed(drone(tr, 36.71, (1, 1.498, 2.0, 2.119), cycles=5, bright=230, drive=1.4), .42, .4)
    tr.bed(band(tr.noise(), 260, 900) * tr.lfo(11, 0, 1) ** 2, .11, .6, air=True)            # the trees
    tr.bed(band(tr.noise(), 1800, 5200) * tr.lfo(7, 0, 1) ** 3, .022, .6, air=True)          # and what's left on them
    for part, (kind, tune, under) in enumerate(form):
        for bar in range(8):
            t0 = (part * 8 + bar) * 3 * beat
            at = lambda b: t0 + b * beat
            if kind != "in" or bar >= 4:                                           # a skin drum: one, and then not quite two
                tr.add(skin(r, 62, .9), at(0), .30, -.1, .5)
                if bar % 2:
                    tr.add(skin(r, 78, .5, .10), at(1.5), .13, .2, .5)
                if kind in ("gurdy", "both"):
                    tr.add(skin(r, 84, .4, .16), at(2), .16, .25, .45)
            for b, m, d in (tune[bar] if tune else ()):
                j = r.normal(0, .018)
                if kind in ("flute", "both", "round"):
                    tr.add(flute(m + 12, d * beat * 1.04, r, 1.1 if d >= 3 else 0), at(b) + j, .19 if kind == "flute" else .13, .3, .7)
                if kind in ("gurdy", "both"):
                    tr.add(reed(m, d * beat * 1.02, r, bend=-1), at(b) + j, .17, -.25, .4)
                if kind == "round":                                                # the same thing again, from further back and a bar late
                    tr.add(reed(m, d * beat, r, .5), at(b + 3) + j, .10, -.6, .8)
                    tr.add(flute(m + 11 if bar == 6 else m + 12, d * beat, r, .7), at(b + 6), .05, .8, .95)
            if kind in ("both", "hollow", "round") and under:
                m = under[bar]
                for up, g, pan in ((0, .19, -.4), (7, .15, .4)) + (((12, .07, 0),) if kind == "hollow" else ()):
                    tr.add(monk(m + up - (12 if m > 52 else 0), 3 * beat * 1.12, r, "ou"[bar % 2]), at(0), g * (1.35 if kind == "hollow" else 1), pan, .85)
            if kind == "hollow" and bar % 2 == 0:                                  # a harp somebody left out in the rain
                for k, up in enumerate((0, 7, 12, 13 if bar == 6 else 15)):
                    tr.add(pluck(under[bar] + up, r, .8), at(k * .75), .22, .5 - k * .3, .7)
    for x, f in ((.0, 73.4), (.143, 73.4), (.33, 69.3), (.57, 73.4), (.645, 77.8), (.72, 73.4), (.93, 69.3)):
        tr.add(toll(r, f, 10), L * x, .16, r.uniform(-.6, .6), .9)                 # it's the bell round something's neck
    scatter(tr, lambda: scrape(r, r.uniform(5, 8), 180, 120), [L * x for x in (.05, .30, .60, .87)], .07, .9)      # one tree leaning on another
    scatter(tr, lambda: whisper(r, r.uniform(4, 7)), [L * x for x in (.02, .52, .61)], .07, .6, .95)
    tr.render("qdc_woods", 5.5, 3200, -17.5, .95, edge=3)


def caves():
    """Under the hill. Somebody is still singing the office for a village that isn't there."""
    beat = 60 / 50; bars = 40
    tr = Track(bars * 3 * beat, 207); r = tr.rng; L = tr.len
    tr.bed(drone(tr, 36.71, (1, 1.498, 2.119, 2.997), cycles=5, bright=250, drive=1.7), .60, .35)
    tr.bed(band(tr.noise(), 110, 420) * tr.lfo(9, 0, 1) ** 2, .22, .6)
    under = (38, 38, 41, 39, 38, 36, 39, 38)

    def drip(f):
        s = np.arange(int(.2 * SR)) / SR
        return np.sin(TAU * (f * s + f * .8 * s ** 2)) * np.exp(-s * 34)
    for bar in range(bars):
        t0, sec, i = bar * 3 * beat, bar // 8, bar % 8
        at = lambda b: t0 + b * beat
        if sec in (1, 3, 4):                                                       # organum: two lines a fifth apart, moving together like one animal
            for up, g, pan in ((0, .26, -.5), (7, .20, .5), (12, .09 if sec == 4 else 0, 0)):
                if g:
                    tr.add(monk(under[i] + up, 3 * beat * 1.15, r, "uoua"[i % 4]), at(0), g, pan, .82)
        if sec in (0, 2, 4):                                                       # the tune, with most of it missing
            for b, m, d in (TITHE_A, TITHE_B)[sec // 2 % 2][i]:
                if r.random() < .62:
                    tr.add(pluck(m - (0 if sec == 2 else 12), r, .8), at(b), .30, r.uniform(-.5, .5), .75)
                    if r.random() < .3:
                        tr.add(pluck(m + 1, r, .7), at(b) + beat * 1.5, .07, r.uniform(-.9, .9), .95)
        if sec in (2, 3) and i % 4 == 3:
            tr.add(flute(TITHE_A[i][0][1] + 12, 4 * beat, r, 2.2), at(0), .09, .5, .92)
        if sec in (1, 2, 3):                                                       # a pulse, under the floor
            tr.add(skin(r, 48, 1.1), at(0), .42, 0, .4)
            tr.add(skin(r, 46, 1.0), at(.45), .24, 0, .4)
        for _ in range(int(r.integers(1, 4))):
            w, f, pn = at(r.uniform(0, 3)), r.choice([587, 698, 880, 1047, 1244, 1760]), r.uniform(-.9, .9)
            for e in range(4):
                tr.add(drip(f), w + e * .41, .055 * .5 ** e, pn * (-1) ** e, .8)
    spread = lambda n, o=0.0: [L * (k + o) / n for k in range(n)]
    scatter(tr, lambda: toll(r, r.choice([73.4, 69.3, 77.8]), 11), spread(5, .1), .20, .92, .6)
    scatter(tr, lambda: toll(r, 73.4, 8)[::-1].copy(), spread(3, .6), .13, .92, .6)                    # and one being un-rung
    scatter(tr, lambda: scrape(r, r.uniform(6, 9), r.uniform(120, 200), r.uniform(80, 150)), spread(5, .3), .13, .85)
    scatter(tr, lambda: whisper(r, r.uniform(4, 8)), spread(6, .45), .10, .5, .95)
    tr.render("qdc_caves", 7.5, 2500, -17, 1.0, sub=-1, edge=5)


def marrow():
    """Marrowby: a harp, a fiddle that needs a new string, and a drum to keep the cold off."""
    beat = 60 / 84
    form = [(TITHE_A, UNDER_A, 0), (TITHE_A, UNDER_A, 1), (TITHE_B, UNDER_B, 1), (TITHE_A, UNDER_A, 2), (TITHE_B, UNDER_B, 2), (None, UNDER_B, 0)]
    tr = Track(len(form) * 8 * 3 * beat, 223); r = tr.rng
    gurdy_drone(tr, 4, .045)
    tr.bed(band(tr.noise(), 240, 800) * tr.lfo(7, .05, 1), .035, .5, air=True)               # wind over the marsh
    for part, (tune, under, lvl) in enumerate(form):
        for bar in range(8):
            t0, m = (part * 8 + bar) * 3 * beat, under[bar]
            at = lambda b: t0 + b * beat + r.normal(0, .008)
            third = 4 if m in (48, 53, 55, 51) else 3
            for b, up in ((0, 0), (.5, 7), (1, 12), (1.5, 12 + third), (2, 12), (2.5, 7)) if bar % 2 == 0 else ((0, 0), (1, 12), (1.5, 7), (2, 12 + third)):
                tr.add(pluck(m + up - (12 if m > 53 and up == 0 else 0), r, .9), at(b), .34 if up else .44, -.3, .35)
            for b, n, d in tune[bar] if tune else ():
                tr.add(pluck(n + 12, r, 1.0), at(b), .42 if lvl == 0 else .22, .2, .4)
                if lvl == 1:
                    tr.add(flute(n + 12, d * beat, r), at(b), .16, .25, .5)
                if lvl == 2:
                    tr.add(reed(n, d * beat * 1.03, r, .7, -.6), at(b), .17, .15, .4)
                    if d >= 1.5:
                        tr.add(flute(n + 15 if n in (62, 69, 74) else n + 16, d * beat, r), at(b), .07, .55, .6)
            if lvl:
                tr.add(skin(r, 70, .6), at(0), .20, 0, .4)
                tr.add(skin(r, 96, .3, .15), at(1), .07, .3, .4)
                tr.add(skin(r, 96, .3, .15), at(2 if bar % 2 else 2.5), .08, .3, .4)
            if tune is None and bar % 4 == 0:                                      # the chapel, across the green
                tr.add(toll(r, 146.8, 6), at(0), .10, .5, .85)
    tr.render("qdc_marrow", 3.0, 4000, -18.5, .85)


def twang(midi, rng, bright=1.0):
    """A banjo's string: a skin for a box, so it is loud at once and gone soon."""
    key = ("twang", midi, round(bright, 1), int(rng.integers(0, 3)))
    if key not in _strings:
        f = 440 * 2 ** ((midi - 69) / 12) * (1 + (key[3] - 1) * .0007)
        t = np.arange(int(1.9 * SR)) / SR
        out = np.zeros(len(t))
        for k in range(1, 40):
            fk = f * k * math.sqrt(1 + .00006 * k * k)
            if fk > 9000:
                break
            out += math.sin(k * math.pi * (.11 + .015 * key[3])) / k ** (.95 / bright) * np.sin(TAU * fk * t + .4 * k) * np.exp(-(2.4 + .0022 * f + .22 * k) * t * 1.15)
        out = out * .5 + peaks(out, [(330, 70, .9), (690, 130, .8), (1500, 400, .3)]) + band(rng.normal(0, 1, len(t)), 1200, 6000) * np.exp(-t * 150) * .3
        out *= env(len(t), .001, .3)
        _strings[key] = out / np.abs(out).max()
    return _strings[key]


# A tune for sitting still to, in G: four beats to a bar, as (beat, note, beats). The
# second half slips into the town's own (PART_A), as if somebody across the water had it.
PORCH_A = [("G", ((0, 67, 1), (1, 69, .5), (1.5, 71, 1.5), (3, 74, 1))), ("G", ((0, 71, 2.5), (3, 69, .5), (3.5, 67, .5))),
           ("C", ((0, 64, 1.5), (1.5, 67, .5), (2, 69, 1), (3, 67, 1))), ("G", ((0, 62, 3),)),
           ("Em", ((0, 64, 1), (1, 67, .5), (1.5, 71, 1.5), (3, 69, 1))), ("C", ((0, 67, 1.5), (1.5, 69, .5), (2, 72, 1), (3, 71, 1))),
           ("D", ((0, 69, 2), (2, 66, 1), (3, 64, 1))), ("G", ((0, 67, 3.5),))]
PORCH_B = [("Em", ((0, 71, 2), (2, 67, 1.5))), ("D", ((0, 69, 1), (1, 67, 1), (2, 66, 1), (3, 64, 1))), ("C", ((0, 64, 1), (1, 67, 1), (2, 72, 2))), ("G", ((0, 71, 3),)),
           ("Am", ((0, 72, 1.5), (1.5, 71, .5), (2, 69, 2))), ("C", ((0, 67, 1), (1, 64, 1), (2, 62, 1), (3, 64, 1))), ("Bm", ((0, 66, 2), (2, 69, 1), (3, 66, 1))), ("Em", ((0, 64, 3.5),))]


def title():
    """The title screen: a banjo and a guitar with nowhere to be, a squeezebox across the
    water, and very low down something that isn't an instrument."""
    beat = 60 / 69
    form = [(PORCH_A, 0), (PORCH_A, 1), (PORCH_B, 1), (PORCH_A, 2), (PORCH_B, 2), (None, 0)]
    tr = Track(sum(8 if p else 4 for p, _ in form) * 4 * beat, 361); r = tr.rng
    bar = 0
    for part, lvl in form:
        for i in range(8 if part else 4):
            name, tune = part[i] if part else (("Em9", ()), ("C", ()), ("Em", ()), ("D", ()))[i]
            c, t0 = CHORDS[name], bar * 4 * beat
            at = lambda b: t0 + (b + (.09 if b % 1 else 0)) * beat + r.normal(0, .008)      # the off beats lean back
            wait = part and i in (3, 7)
            tr.add(pluck(c[0], r, .8), at(0), .50, -.25, .3)
            tr.add(pluck(c[1] if c[1] - c[0] < 8 else c[2], r, .8), at(2), .38, -.25, .3)
            for b, k in ((1, 4), (3, 3)):                                                    # thumb, then a brush upwards
                for j in range(3):
                    tr.add(pluck(c[min(5, k - 1 + j)], r, .8), at(b) + j * .016, .15, -.2, .35)
            roll = ((.5, 3), (1.5, 5), (2.5, 4), (3.5, 5)) if lvl or not part else ((1.5, 5), (3.5, 4))
            if lvl == 2 and not wait:
                roll = ((.5, 3), (1, 5), (1.5, 4), (2.5, 3), (3, 5), (3.5, 4))
            for b, k in roll:
                tr.add(twang(c[k] + (0 if c[k] > 59 else 12), r, .8), at(b), .15 * r.uniform(.8, 1.1), .35, .35)
            for b, n, d in tune:
                if lvl == 0 or lvl == 2:
                    tr.add(twang(n, r, 1.0), at(b), .46, .12, .3)
                    if d >= 1.5 and i % 2 == 0:                                              # he can't leave a long note alone
                        tr.add(twang(n + (2 if n in (62, 67, 69, 72, 74) else 3), r, .8), at(b + d - .5), .16, .2, .4)
                        tr.add(twang(n, r, .8), at(b + d - .25), .18, .2, .4)
                if lvl == 1:
                    tr.add(squeeze(n, d * beat * 1.02, r, .55), at(b), .115, .5, .72)
                    tr.add(pluck(n - 12, r, .9), at(b), .24, 0, .35)
                if lvl == 2 and d >= 1:
                    tr.add(squeeze(n - (3 if n in (62, 67, 69, 72, 74) else 4), d * beat * 1.02, r, .4), at(b), .05, .55, .8)
            if part and lvl == 2:
                tr.add(thud(r, 62, .5), at(0), .10, 0, .3)                                   # a boot on the boards
                tr.add(thud(r, 84, .25), at(2), .05, .1, .3)
            bar += 1
    # Under the water. You'd have to be listening for it.
    low = np.sin(TAU * round(49 * tr.len) / tr.len * np.arange(tr.n) / SR) + .5 * np.sin(TAU * round(51.9 * tr.len) / tr.len * np.arange(tr.n) / SR)
    low = low * tr.lfo(3, 0, 1) ** 2
    tr.bed(np.stack([low, low]), .035, .5)
    tr.add(toll(r, 98, 7), (bar - 4) * 4 * beat, .06, -.5, .95)
    tr.render("qdc_title", 2.4, 3600, -19.5, .8)


def boss5():
    """The Bellwether. Six in a bar, as a thing with that many legs would count it."""
    q = 60 / 132 / 2                                                               # an eighth note: six to the bar
    form = [("in", 4), ("riff", 8), ("tune", 8), ("riff", 4), ("tune2", 8), ("chant", 8), ("riff", 4), ("tune", 8), ("tune2", 8)]
    plan = [(sec, i) for sec, n in form for i in range(n)]
    tr = Track(len(plan) * 12 * q, 239); r = tr.rng                                # twelve steps: two beats of six
    R = 38 - 12                                                                    # D, dropped
    tr.bed(drone(tr, 36.71, (1, 1.498, 2, 2.119), bright=420, drive=3), .16, .25)
    riff = ("0-xx0-x3-1--", "0-xx0-x6-5--", "0-xx0-x3-1--", "8---7---1---")
    chug = {50: 0, 48: -2, 53: 3, 55: 5, 51: 1}
    for bar, (sec, i) in enumerate(plan):
        t0 = bar * 12 * q
        at = lambda k: t0 + k * q
        tune, under = (TITHE_B, UNDER_B) if sec == "tune2" else (TITHE_A, UNDER_A)
        root = chug[under[i % 8]]
        pat = {"in": "0-----------", "riff": riff[i % 4], "chant": "0-----0-----"}.get(sec, "0-x0-x0-x0xx")
        for k, c in enumerate(pat):
            if c == "-":
                continue
            ring = 1
            while k + ring < 12 and pat[k + ring] == "-":
                ring += 1
            up = 0 if c == "x" else int(c, 16)
            m, mute = R + 12 + up + (root if sec != "riff" and sec != "in" else 0), c == "x"
            ln = q * (1.3 if mute else ring * .98)
            for seed, pan in ((1, -.75), (2, .75)):
                tr.add(guitar(m, ln, seed, mute), at(k) + (seed - 1) * .008, .44, pan, .07)
            tr.add(synth(m - 12, ln, bright=420, bite=1300, drive=4, snap=8), at(k), .26, 0, .05)
        if sec in ("tune", "tune2"):                                               # the wood's own tune, out in the open at last
            for b, n, d in tune[i % 8]:
                for pan, seed in ((-.3, 5), (.35, 6)):
                    tr.add(guitar(n, d * 4 * q, seed, fifth=False), at(b * 4), .11, pan, .35)
                tr.add(reed(n + 12, d * 4 * q, r, 1.3, -1), at(b * 4), .20, .1, .35)
        if sec in ("chant", "tune2"):
            for up, g, pan in ((0, .30, -.5), (7, .24, .5), (12, .16, 0)):
                tr.add(monk(under[i % 8] + up, 12 * q * 1.08, r, "ao"[i % 2]), at(0), g * (1 if sec == "chant" else .6), pan, .6)
        if sec == "chant" and i % 2:
            for k in range(6):
                tr.add(pluck(under[i % 8] + (0, 7, 12, 13, 12, 7)[k] + 12, r, 1.1), at(k * 2), .20, .5 - k * .2, .5)
        # drums: a stamp and a clap, and they keep out of the way
        for k in {"in": (0,), "chant": (0, 6)}.get(sec, (0, 3, 6, 9) if i % 4 == 3 else (0, 5, 6)):
            tr.add(kick(r, 47, .4, 1.4, 2.6), at(k), .62, 0, .1)
        if sec != "in":
            tr.add(skin(r, 66, .7), at(0), .30, -.2, .35)
            for k in ((6,) if sec == "chant" else (3, 9) if sec != "riff" else (6,)):
                tr.add(snare(r, 170, .32, 2.6), at(k), .44, 0, .28)
            if sec != "chant":
                for k in range(0, 12, 2 if sec == "riff" else 3):
                    tr.add(tick(r, .07, 5000, 12000), at(k), .13, .35, .15)
        if i % 4 == 0:
            tr.add(toll(r, 73.4 if i % 8 == 0 else 77.8, 7), at(0), .36, (-.4, .4)[i // 4 % 2], .6)
        if i == 0 and sec != "in":
            tr.add(band(r.normal(0, 1, SR * 2), 2500, 12000) * np.exp(-np.arange(SR * 2) / SR * 2.2), at(0), .22, .4, .35)
    tr.render("qdc_boss5", 1.9, 3800, -14.5, .85, sub=-3, edge=3)


# --- further off: a shanty with nobody left to haul on it -------------------------------
SHANTY_A = [((0, 57, 1.5), (1.5, 60, .5), (2, 62, 1), (3, 64, 1)), ((0, 65, 2), (2, 64, 1), (3, 60, 1)), ((0, 62, 1.5), (1.5, 60, .5), (2, 57, 1), (3, 55, 1)), ((0, 57, 4),),
            ((0, 57, 1.5), (1.5, 60, .5), (2, 62, 1), (3, 64, 1)), ((0, 67, 2), (2, 65, 1), (3, 64, 1)), ((0, 62, 1), (1, 64, 1), (2, 58, 1), (3, 60, 1)), ((0, 57, 4),)]
SHANTY_U = (45, 41, 43, 45, 45, 48, 46, 45)


def squeeze(midi, dur, rng, bright=1.0):
    """A squeezebox with sand in it: two reeds that no longer agree, and the bellows breathing."""
    n = int(dur * SR); s = np.arange(n) / SR
    f = 440 * 2 ** ((midi - 69) / 12)
    v = saw(np.full(n, f)) + .8 * saw(np.full(n, f * 1.007)) + .4 * saw(np.full(n, f * 1.996))
    v = peaks(v, ((420, 120, 1), (980, 200, .7 * bright), (1900, 300, .4 * bright)))
    v += band(rng.normal(0, 1, n), 300, 2400) * .10
    return v / np.abs(v).max() * env(n, .12, min(.4, dur * .4)) * (.85 + .15 * np.sin(TAU * .8 * s))


def sonar(rng, f, dur=5):
    n = int(dur * SR); s = np.arange(n) / SR
    return (np.sin(TAU * f * s) + .3 * np.sin(TAU * f * 2.01 * s)) * np.exp(-s * 1.5) * np.clip(s * 200, 0, 1)


def whale(rng, dur):
    n = int(dur * SR); s = np.arange(n) / SR
    f = np.interp(s, np.linspace(0, dur, 7), rng.choice([55, 73, 82, 98, 110, 131, 165], 7)) * (1 + .02 * np.sin(TAU * 5.5 * s))
    ph = TAU * np.cumsum(f) / SR
    return (np.sin(ph) + .5 * np.sin(2 * ph) + .25 * np.sin(3 * ph)) * env(n, dur * .25, dur * .4)


def far():
    beat = 60 / 58
    form = ["in", "bones", "tune", "hollow", "tune", "both", "out"]
    tr = Track(len(form) * 8 * 4 * beat, 311); r = tr.rng; L = tr.len
    tr.bed(drone(tr, 27.5, (1, 1.498, 2.0, 3.17), cycles=5, bright=210, drive=1.6), .5, .4)
    tr.bed(band(tr.noise(), 70, 320) * tr.lfo(17, .1, 1) ** 2, .30, .6)                # the weight of it
    tr.bed(band(tr.noise(), 500, 2600) * tr.lfo(23, 0, 1) ** 4, .06, .6)                # surf, very far out
    for part, kind in enumerate(form):
        for bar in range(8):
            t0 = (part * 8 + bar) * 4 * beat
            at = lambda b: t0 + b * beat
            u = SHANTY_U[bar]
            if kind not in ("in", "out"):                                                 # the capstan: a stamp and a drag of chain
                tr.add(skin(r, 52, 1.0), at(0), .38, -.1, .45)
                tr.add(skin(r, 58, .7), at(2), .20, .1, .45)
                if bar % 2:
                    tr.add(metal(r, 98 + 11 * (bar % 4), 2.5, .4), at(3), .07, .5, .6)
            for b, m, d in SHANTY_A[bar] if kind in ("tune", "both") else ():
                tr.add(squeeze(m, d * beat * 1.03, r, .8), at(b) + r.normal(0, .02), .20, -.25, .5)
                if kind == "both":
                    tr.add(flute(m + 12, d * beat, r, 1.0 if d > 2 else 0), at(b), .10, .4, .75)
            if kind in ("bones", "out"):
                for b, m, d in SHANTY_A[bar]:
                    if r.random() < .6:
                        tr.add(pluck(m, r, .7), at(b), .30, r.uniform(-.5, .5), .75)
            if kind in ("hollow", "both"):                                                # the crew
                for up, g, pan in ((0, .24, -.4), (7, .17, .4), (12, .07, 0)):
                    tr.add(monk(u + up, 4 * beat * 1.08, r, "uo"[bar % 2]), at(0), g, pan, .85)
            if bar % 4 == 2:
                tr.add(sonar(r, 880 if part % 2 else 831), at(1), .07, r.uniform(-.7, .7), .9)
                tr.add(sonar(r, 880 if part % 2 else 831), at(1) + 1.1, .025, r.uniform(-.7, .7), .95)
    for x in (.04, .21, .38, .52, .66, .83, .95):
        tr.add(whale(r, r.uniform(5, 8)), L * x, .13, r.uniform(-.7, .7), .92)
    for x in (.0, .29, .57, .86):
        tr.add(toll(r, 110, 9), L * x, .15, r.uniform(-.5, .5), .85)                      # a buoy, rolling
        tr.add(toll(r, 110, 7), L * x + 1.9, .08, r.uniform(-.5, .5), .85)
    scatter(tr, lambda: scrape(r, r.uniform(5, 9), 110, 70), [L * x for x in (.12, .46, .74)], .09, .9)       # a hull, settling
    tr.render("qdc_far", 5.5, 3000, -17.5, .95, edge=3)


def boss6():
    """The same shanty, with the whole crew on it."""
    q = 60 / 116 / 4                                                                      # sixteen to the bar
    form = [("in", 4), ("riff", 8), ("tune", 8), ("riff", 4), ("chant", 8), ("tune", 8), ("blast", 8)]
    plan = [(sec, i) for sec, n in form for i in range(n)]
    tr = Track(len(plan) * 16 * q, 317); r = tr.rng
    R = 33                                                                                 # A, dropped as low as it goes
    tr.bed(drone(tr, 27.5, (1, 1.498, 2, 2.119), bright=380, drive=3), .16, .25)
    riff = ("0-xx0-xx3---1-0-", "0-xx0-xx6-5-3-1-", "0-xx0-xx3---1-0-", "8---7---1---0-xx")
    for bar, (sec, i) in enumerate(plan):
        t0 = bar * 16 * q
        at = lambda k: t0 + k * q
        root = (SHANTY_U[i % 8] - 45) % 12
        pat = {"in": "0---------------", "riff": riff[i % 4], "chant": "0-------0-----xx", "blast": "0x0x0x0x0x0x0x0x"}.get(sec, "0-xx0-xx0-xx0x0x")
        for k, c in enumerate(pat):
            if c == "-":
                continue
            ring = 1
            while k + ring < 16 and pat[k + ring] == "-":
                ring += 1
            m, mute = R + (0 if c == "x" else int(c, 16)) + (root if sec not in ("riff", "in") else 0), c == "x"
            ln = q * (1.3 if mute else ring * .98)
            for seed, pan in ((1, -.75), (2, .75)):
                tr.add(guitar(m, ln, seed, mute), at(k) + (seed - 1) * .008, .44, pan, .07)
            tr.add(synth(m - 12, ln, bright=400, bite=1200, drive=4, snap=8), at(k), .26, 0, .05)
        if sec in ("tune", "blast"):
            for b, n, d in SHANTY_A[i % 8]:
                for pan, seed in ((-.3, 5), (.35, 6)):
                    tr.add(guitar(n, d * 4 * q, seed, fifth=False), at(b * 4), .12, pan, .35)
                tr.add(squeeze(n + 12, d * 4 * q, r, 1.3), at(b * 4), .13, .1, .35)
        if sec in ("chant", "blast"):
            for up, g, pan in ((0, .32, -.5), (7, .24, .5), (12, .15, 0)):
                tr.add(monk(SHANTY_U[i % 8] + up, 16 * q * 1.06, r, "ao"[i % 2]), at(0), g * (1 if sec == "chant" else .6), pan, .6)
        kicks = {"in": (0,), "chant": (0, 8, 14), "blast": tuple(range(0, 16, 2))}.get(sec, (0, 3, 6, 8, 11, 14) if i % 2 else (0, 6, 8, 14))
        for k in kicks:
            tr.add(kick(r, 46, .4, 1.4, 2.6), at(k), .60, 0, .1)
        if sec != "in":
            for k in ((8,) if sec == "chant" else (4, 12)):
                tr.add(snare(r, 165, .34, 2.6), at(k), .46, 0, .28)
                tr.add(metal(r, 196, 1.4, .5), at(k), .06, .4, .4)
            for k in range(0, 16, 4 if sec == "chant" else 2):
                tr.add(tick(r, .07, 5000, 12000), at(k), .12, .35, .15)
        if i % 4 == 0:
            tr.add(toll(r, 110 if i % 8 == 0 else 103.8, 6), at(0), .30, (-.4, .4)[i // 4 % 2], .6)
        if i == 0 and sec != "in":
            tr.add(band(r.normal(0, 1, SR * 2), 2500, 12000) * np.exp(-np.arange(SR * 2) / SR * 2.2), at(0), .22, .4, .35)
    tr.render("qdc_boss6", 1.9, 3800, -14.5, .85, sub=-3, edge=3)


# A dance, for people with good manners. (beat, note, length), three to the bar
GALL_A = (((0, 64, 1), (1, 67, 1), (2, 71, 1)), ((0, 72, 1.5), (1.5, 71, .5), (2, 69, 1)), ((0, 71, 1), (1, 67, 1), (2, 64, 1)), ((0, 65, 2), (2, 64, 1)),
          ((0, 64, 1), (1, 67, 1), (2, 71, 1)), ((0, 74, 1.5), (1.5, 72, .5), (2, 71, 1)), ((0, 69, 1), (1, 67, .5), (1.5, 65, .5), (2, 63, 1)), ((0, 64, 3),))
GALL_B = (((0, 76, 1.5), (1.5, 74, .5), (2, 72, 1)), ((0, 71, 2), (2, 67, 1)), ((0, 72, 1.5), (1.5, 71, .5), (2, 69, 1)), ((0, 67, 3),),
          ((0, 65, 1), (1, 69, 1), (2, 72, 1)), ((0, 71, 1), (1, 67, 1), (2, 64, 1)), ((0, 65, 1), (1, 64, .5), (1.5, 62, .5), (2, 63, 1)), ((0, 64, 3),))
GALL_U = (40, 45, 40, 41, 40, 43, 41, 40)
GALL_V = (45, 40, 45, 43, 41, 40, 41, 40)


def jingle(r, dur=2.0):
    """The bell on a hawk's foot: very small, very hard, and it carries a mile."""
    t = np.arange(int(dur * SR)) / SR
    x = np.zeros(len(t))
    for i in range(r.integers(2, 6)):
        a = int(r.uniform(0, .35) * SR); f = r.uniform(3050, 3180)
        q = t[:len(t) - a]
        x[a:] += (np.sin(2 * np.pi * f * q) + .6 * np.sin(2 * np.pi * f * 1.503 * q) + .3 * np.sin(2 * np.pi * f * 2.41 * q)) * np.exp(-q * r.uniform(5, 9)) * r.uniform(.4, 1)
    return x * .3


def whistled(r, notes=((81, .5), (76, 1.2))):
    """Two notes, down. He does it without thinking."""
    out = []
    for m, d in notes:
        t = np.arange(int(d * SR)) / SR
        f = 440 * 2 ** ((m - 69) / 12) * (1 + .006 * np.sin(2 * np.pi * 5.2 * t) - .02 * np.exp(-t * 18))
        breath = band(r.normal(0, 1, len(t)), 440 * 2 ** ((m - 69) / 12) * .9, 440 * 2 ** ((m - 69) / 12) * 1.12)
        out.append((np.sin(2 * np.pi * np.cumsum(f) / SR) + .5 * breath / (np.abs(breath).max() + 1e-9)) * np.minimum(1, t * 25) * np.minimum(1, (d - t) * 9))
    return np.concatenate(out) * .5


def fell():
    beat = 60 / 76
    form = [("in", None, None), ("lute", GALL_A, GALL_U), ("lute", GALL_B, GALL_V), ("hollow", None, GALL_U), ("both", GALL_A, GALL_U), ("both", GALL_B, GALL_V), ("wrong", GALL_A, GALL_U), ("hollow", None, GALL_V)]
    tr = Track(len(form) * 8 * 3 * beat, 401); r = tr.rng; L = tr.len
    tr.bed(drone(tr, 41.2, (1, 1.498, 2.0, 2.119), cycles=5, bright=200, drive=1.4), .40, .4)
    tr.bed(band(tr.noise(), 180, 700) * tr.lfo(9, .1, 1) ** 2, .22, .5, air=True)                 # the wind, and what it finds to blow through
    tr.bed(band(tr.noise(), 700, 1500) * tr.lfo(13, 0, 1) ** 4, .07, .6, air=True)
    for part, (kind, tune, under) in enumerate(form):
        for bar in range(8):
            t0 = (part * 8 + bar) * 3 * beat
            at = lambda b: t0 + b * beat
            if tune:
                u = under[bar]
                tr.add(pluck(u, r, .7), at(0), .30, -.2, .5)
                for b, up in ((1, 12), (2, 7)):
                    tr.add(pluck(u + up, r, .6), at(b) + r.normal(0, .012), .16, -.3, .5)
                if kind != "wrong" or bar % 2:
                    tr.add(skin(r, 70, .6), at(0), .20, 0, .5)
                    tr.add(skin(r, 92, .3, .1), at(2), .09, .2, .5)
                for b, m, d in tune[bar]:
                    j = r.normal(0, .014)
                    m2 = m - (1 if kind == "wrong" and (bar * 3 + b) % 4 == 1 else 0)      # he is enjoying himself
                    tr.add(pluck(m2, r, 1.0), at(b) + j, .30, .2, .5)
                    if kind in ("both", "wrong"):
                        tr.add(flute(m2 + 12, d * beat, r, .8 if d > 2 else 0), at(b) + j, .11, .45, .8)
                        tr.add(reed(m2 - 12, d * beat * 1.02, r, .5), at(b) + j, .07, -.55, .7)
            if kind == "hollow":
                for up, g, pan in ((0, .24, -.4), (7, .17, .4), (13 if bar == 6 else 12, .08, 0)):
                    tr.add(monk(under[bar] + up, 3 * beat * 1.12, r, "ou"[bar % 2]), at(0), g, pan, .9)
                if bar % 4 == 1:
                    tr.add(whistled(r), at(1), .09, r.uniform(-.7, .7), .95)
    scatter(tr, lambda: jingle(r), [L * x for x in (.03, .09, .19, .28, .41, .44, .57, .66, .79, .88, .96)], .10, .7, .9)
    scatter(tr, lambda: scrape(r, r.uniform(5, 8), 150, 100), [L * x for x in (.07, .40, .93)], .06, .9)
    tr.render("qdc_fell", 5.5, 3300, -17.5, .95, edge=3)


def boss7():
    """The same dance. He has taken his coat off."""
    q = 60 / 138 / 4                                                                          # twelve to the bar, three beats
    form = [("in", 4), ("riff", 8), ("tuneA", 8), ("tuneB", 8), ("riff", 4), ("half", 8), ("blast", 8), ("tuneB", 8), ("blast", 8)]
    plan = [(sec, i) for sec, n in form for i in range(n)]
    tr = Track(len(plan) * 12 * q, 407); r = tr.rng
    R = 28                                                                                     # E
    tr.bed(drone(tr, 41.2, (1, 1.498, 2, 2.119), bright=380, drive=3), .13, .25)
    riff = ("0-xx0-x3-xx1", "0-xx0-x6-5-3", "0-xx0-x3-xx1", "8---7---1-xx")
    for bar, (sec, i) in enumerate(plan):
        t0 = bar * 12 * q
        at = lambda k: t0 + k * q
        root = ((GALL_V if sec == "tuneB" else GALL_U)[i % 8] - 40) % 12
        pat = {"in": "0-----------", "riff": riff[i % 4], "half": "0-----0---xx", "blast": "0x0x0x0x0x0x"}.get(sec, "0-xx0-xx0-xx")
        for k, c in enumerate(pat):
            if c == "-":
                continue
            ring = 1
            while k + ring < 12 and pat[k + ring] == "-":
                ring += 1
            m, mute = R + (0 if c == "x" else int(c, 16)) + (root if sec not in ("riff", "in") else 0), c == "x"
            ln = q * (1.3 if mute else ring * .98)
            for seed, pan in ((1, -.75), (2, .75)):
                tr.add(guitar(m, ln, seed, mute), at(k) + (seed - 1) * .008, .44, pan, .07)
            tr.add(synth(m - 12 if m > 34 else m, ln, bright=400, bite=1200, drive=4, snap=8), at(k), .24, 0, .05)
        if sec in ("tuneA", "tuneB", "blast"):
            for b, n, d in (GALL_B if sec == "tuneB" else GALL_A)[i % 8]:
                for pan, seed in ((-.3, 5), (.35, 6)):
                    tr.add(guitar(n, d * 4 * q, seed, fifth=False), at(b * 4), .13, pan, .35)
                tr.add(pluck(n + 12, r, 1.2), at(b * 4), .16, .1, .4)                          # the lute hasn't noticed
        if sec in ("half", "blast"):
            for up, g, pan in ((0, .32, -.5), (7, .24, .5), (12, .15, 0)):
                tr.add(monk(GALL_U[i % 8] + up, 12 * q * 1.06, r, "ao"[i % 2]), at(0), g * (1 if sec == "half" else .6), pan, .6)
        kicks = {"in": (0,), "half": (0, 6), "blast": tuple(range(0, 12, 2))}.get(sec, (0, 2, 4, 6, 8, 10) if i % 4 == 3 else (0, 4, 7, 10))
        for k in kicks:
            tr.add(kick(r, 46, .4, 1.4, 2.6), at(k), .58, 0, .1)
        if sec != "in":
            for k in ((8,) if sec == "half" else (4, 8)):
                tr.add(snare(r, 170, .32, 2.6), at(k), .42, 0, .28)
            for k in range(0, 12, 4 if sec == "half" else 2):
                tr.add(tick(r, .07, 5000, 12000), at(k), .11, .35, .15)
        if i % 4 == 0:
            tr.add(jingle(r), at(0), .16, (-.5, .5)[i // 4 % 2], .5)
        if i == 0 and sec != "in":
            tr.add(band(r.normal(0, 1, SR * 2), 2500, 12000) * np.exp(-np.arange(SR * 2) / SR * 2.2), at(0), .22, .4, .35)
        if i == 7 and sec in ("tuneB", "half"):
            tr.add(whistled(r), at(4), .16, 0, .7)
    tr.render("qdc_boss7", 1.9, 3800, -14.5, .85, sub=-3, edge=3)


# What they sing in Skarhold with the door shut: eight bars of four, (beat, note, beats)
SKAR_A = (((0, 57, 2), (2, 60, 1), (3, 62, 1)), ((0, 64, 3), (3, 62, 1)), ((0, 60, 1.5), (1.5, 62, .5), (2, 60, 1), (3, 57, 1)), ((0, 55, 4),),
          ((0, 57, 2), (2, 60, 1), (3, 64, 1)), ((0, 67, 2), (2, 65, 1), (3, 64, 1)), ((0, 62, 1.5), (1.5, 60, .5), (2, 58, 1), (3, 55, 1)), ((0, 57, 4),))
SKAR_B = (((0, 69, 2), (2, 67, 1), (3, 64, 1)), ((0, 65, 3), (3, 64, 1)), ((0, 64, 1), (1, 62, 1), (2, 60, 2)), ((0, 62, 4),),
          ((0, 69, 1.5), (1.5, 72, .5), (2, 71, 1), (3, 67, 1)), ((0, 65, 2), (2, 64, 2)), ((0, 62, 1), (1, 60, 1), (2, 58, 2)), ((0, 57, 4),))
SKAR_U = (33, 33, 41, 43, 33, 36, 34, 33)
SKAR_V = (33, 41, 36, 38, 33, 41, 34, 33)
# The hall at Vambrace, when there were dances in it: a bass that only ever goes down
VAMB_U = (50, 49, 48, 47, 46, 45, 46, 45)
VAMB_A = (((0, 74, 2), (2, 77, 1)), ((0, 76, 2), (2, 73, 1)), ((0, 72, 1.5), (1.5, 74, .5), (2, 75, 1)), ((0, 74, 2), (2, 71, 1)),
          ((0, 70, 1), (1, 72, 1), (2, 74, 1)), ((0, 73, 1.5), (1.5, 74, .5), (2, 76, 1)), ((0, 77, 1), (1, 74, 1), (2, 70, 1)), ((0, 73, 3),))
VAMB_B = (((0, 81, 1.5), (1.5, 79, .5), (2, 77, 1)), ((0, 76, 1), (1, 77, 1), (2, 79, 1)), ((0, 75, 2), (2, 72, 1)), ((0, 74, 1), (1, 71, 1), (2, 67, 1)),
          ((0, 70, 1.5), (1.5, 74, .5), (2, 77, 1)), ((0, 76, 1), (1, 73, 1), (2, 69, 1)), ((0, 70, 1), (1, 69, 1), (2, 67, 1)), ((0, 69, 3),))


def pipes(midi, dur, r, full=1.0):
    """An organ with some of its pipes out for repair."""
    n = int(dur * SR); s = np.arange(n) / SR
    f = 440 * 2 ** ((midi - 69) / 12)
    v = np.zeros(n)
    for k, a in ((.5, .5), (1, 1), (2, .7), (3, .28), (4, .4 * full), (6, .16 * full), (8, .2 * full)):
        w = f * k * (1 + r.normal(0, .0009))
        if w < 9000:
            v += a * (np.sin(TAU * w * s + r.uniform(0, 6)) + .25 * np.sin(2 * TAU * w * s))
    v += band(r.normal(0, 1, n), 500, 3000) * .05
    v *= 1 + .03 * np.sin(TAU * 5.6 * s)
    return v / np.abs(v).max() * env(n, .06, min(.6, dur * .4))


def horn(midi, dur, r):
    """A goat's horn, from the other side of the valley."""
    n = int(dur * SR); s = np.arange(n) / SR
    f = 440 * 2 ** ((midi - 69 - 1.2 * np.exp(-s * 7) - .7 * np.clip(s / dur * 4 - 3, 0, 1)) / 12)
    v = saw(f) + .5 * saw(f * 1.003)
    v = peaks(v, ((280, 110, 1), (640, 160, .7), (1200, 260, .25))) + band(r.normal(0, 1, n), 300, 1800) * .05
    return v / np.abs(v).max() * env(n, .16, min(.8, dur * .4))


def rime():
    """The mountain: a drum, a bowed box, and men who sing from under the floor."""
    beat = 60 / 66
    form = [("in", None, SKAR_U), ("bowed", SKAR_A, SKAR_U), ("bowed", SKAR_B, SKAR_V), ("throat", None, SKAR_U), ("both", SKAR_A, SKAR_U), ("both", SKAR_B, SKAR_V), ("wind", None, SKAR_V)]
    tr = Track(len(form) * 8 * 4 * beat, 521); r = tr.rng; L = tr.len
    tr.bed(drone(tr, 55, (1, 1.498, 2.0), cycles=5, bright=230, drive=1.5), .34, .4)
    tr.bed(band(tr.noise(), 220, 800) * tr.lfo(9, .1, 1) ** 2, .24, .5, air=True)
    tr.bed(band(tr.noise(), 900, 2200) * tr.lfo(14, 0, 1) ** 4, .08, .6, air=True)
    for part, (kind, tune, under) in enumerate(form):
        for bar in range(8):
            t0 = (part * 8 + bar) * 4 * beat
            at = lambda b: t0 + b * beat
            if kind != "wind" and (kind != "in" or bar >= 4):
                tr.add(skin(r, 52, 1.1), at(0), .40, -.1, .5)
                tr.add(skin(r, 58, .8), at(2.5 if bar % 2 else 2), .24, .15, .5)
                if kind in ("both", "throat"):
                    for b in (1, 3, 3.5):
                        tr.add(skin(r, 96, .3, .12), at(b), .13, .3, .45)
            for b, m, d in (tune[bar] if tune else ()):
                j = r.normal(0, .016)
                tr.add(reed(m, d * beat * 1.05, r, .7, bend=-1), at(b) + j, .20, -.2, .5)
                tr.add(reed(m - 12, d * beat * 1.05, r, .4), at(b) + j, .10, -.5, .5)
                if kind == "both":
                    tr.add(flute(m + 12, d * beat, r, .9 if d >= 3 else 0), at(b) + j, .10, .45, .85)
            if kind in ("throat", "both", "wind"):
                for up, g, pan in ((0, .34, -.3), (12, .16, .3), (19, .07, 0)):
                    tr.add(monk(under[bar] + up, 4 * beat * 1.1, r, "uo"[bar % 2]), at(0), g * (1 if kind != "both" else .6), pan, .8)
            elif under and bar % 2 == 0:
                tr.add(pluck(under[bar] + 12, r, .7), at(0), .24, .3, .6)
                tr.add(pluck(under[bar] + 19, r, .7), at(1), .14, .4, .6)
    for x, m in ((.02, 45), (.31, 52), (.46, 45), (.86, 48)):
        tr.add(horn(m, 5, r), L * x, .15, r.uniform(-.8, .8), .95)
    tr.render("qdc_rime", 5.0, 3200, -17.5, .95, edge=2)


def vambrace():
    """A castle with nobody left to wind the clocks."""
    beat = 60 / 58
    form = [("in", None), ("lute", VAMB_A), ("organ", VAMB_B), ("choir", None), ("organ", VAMB_A), ("late", VAMB_B), ("choir", None)]
    tr = Track(len(form) * 8 * 3 * beat, 541); r = tr.rng; L = tr.len
    tr.bed(drone(tr, 36.71, (1, 1.498, 2.0, 2.119), cycles=5, bright=220, drive=1.5), .40, .4)
    tr.bed(band(tr.noise(), 120, 420) * tr.lfo(7, .1, 1) ** 2, .20, .5)
    for part, (kind, tune) in enumerate(form):
        for bar in range(8):
            t0 = (part * 8 + bar) * 3 * beat
            at = lambda b: t0 + b * beat
            u = VAMB_U[bar]
            tr.add(pipes(u - 12, 3 * beat * 1.05, r, .15), at(0), .24 if kind != "in" else .15, 0, .7)
            if kind in ("lute", "late"):
                for b, up in ((0, 0), (1, 7), (2, 12)):
                    tr.add(pluck(u + up - (0 if up else 0), r, .8), at(b) + r.normal(0, .015), .22, -.3, .6)
            for b, m, d in (tune[bar] if tune else ()):
                j = r.normal(0, .016)
                if kind == "organ":
                    tr.add(pipes(m, d * beat * 1.02, r, .8), at(b) + j, .13, .2, .8)
                    tr.add(pipes(m - 12, d * beat * 1.02, r, .3), at(b) + j, .09, -.2, .8)
                else:
                    tr.add(pluck(m, r, 1.0), at(b) + j, .26, .25, .6)
                    if kind == "late":                                         # and again, in the next room
                        tr.add(pluck(m - 1 if (bar + b) % 3 == 2 else m, r, .5), at(b + 1.5) + j, .12, .8, .95)
            if kind in ("choir", "late"):
                for up, g, pan in ((0, .24, -.4), (7, .16, .4), (15 if bar % 2 else 12, .08, 0)):
                    tr.add(monk(u + up, 3 * beat * 1.12, r, "oa"[bar % 2]), at(0), g * (1 if kind == "choir" else .5), pan, .9)
            if kind == "choir" and bar % 2 == 0:
                tr.add(thud(r, 44, 1.6), at(0), .5, 0, .8)
    scatter(tr, lambda: metal(r, r.uniform(210, 330), 3, .6), [L * x for x in (.05, .22, .37, .51, .74, .91)], .06, .9)
    scatter(tr, lambda: scrape(r, r.uniform(4, 7), 140, 90), [L * x for x in (.12, .45, .66)], .08, .9)
    for x in (.0, .286, .43, .857):
        tr.add(toll(r, 73.4, 10), L * x, .20, r.uniform(-.5, .5), .9)
    tr.render("qdc_vambrace", 6.0, 3000, -17.5, 1.0, sub=-1, edge=2)


def ash():
    """What's left of a harvest dance, played by what's left of the band."""
    beat = 60 / 60
    form = [("in", None), ("lute", VAMB_A), ("both", VAMB_A), ("hollow", None), ("lute", VAMB_B), ("both", VAMB_B), ("hollow", None)]
    tr = Track(len(form) * 8 * 3 * beat, 557); r = tr.rng; L = tr.len
    tr.bed(drone(tr, 43.65, (1, 1.498, 2.0), cycles=5, bright=200, drive=1.4), .32, .4)
    tr.bed(band(tr.noise(), 150, 600) * tr.lfo(11, .1, 1) ** 2, .22, .5, air=True)
    for _ in range(int(L * 2.2)):                                                # it is still burning, somewhere
        tr.add(band(r.normal(0, 1, 900), 1500, 8000) * np.exp(-np.arange(900) / 130), r.uniform(0, L), r.uniform(.02, .07), r.uniform(-.9, .9), .35, air=True)
    low = lambda m: m - 9                                                        # the same dance as in the castle, further down the hill
    for part, (kind, tune) in enumerate(form):
        for bar in range(8):
            t0 = (part * 8 + bar) * 3 * beat
            at = lambda b: t0 + b * beat
            u = low(VAMB_U[bar])
            if kind != "hollow":
                tr.add(pluck(u, r, .7), at(0), .30, -.2, .5)
                if kind != "in":
                    tr.add(pluck(u + 12, r, .6), at(1) + r.normal(0, .02), .15, -.35, .5)
                    tr.add(pluck(u + 7, r, .6), at(2) + r.normal(0, .02), .15, -.3, .5)
            elif bar % 2 == 0:
                for up, g, pan in ((0, .22, -.4), (7, .15, .4)):
                    tr.add(monk(u + 12 + up, 6 * beat, r, "u"), at(0), g, pan, .9)
            for b, m, d in (tune[bar] if tune else ()):
                j = r.normal(0, .02)
                if (part * 5 + bar * 3 + int(b)) % 11 == 7:                       # somebody isn't there to play that one
                    continue
                tr.add(pluck(low(m), r, .9), at(b) + j, .28, .2, .5)
                if kind == "both":
                    tr.add(reed(low(m), d * beat, r, .6), at(b) + j, .11, -.4, .6)
    for x in (.14, .43, .71, .95):                                               # and that is what they stop playing for
        tr.add(horn(27, 7, r) + .5 * band(r.normal(0, 1, int(7 * SR)), 60, 300) * env(int(7 * SR), 1, 4), L * x, .16, r.uniform(-.8, .8), .98)
    tr.render("qdc_ash", 5.5, 3000, -17.5, .95, edge=2)


def heavy(name, seed, bpm, form, tuning, riff, tunes, unders, base, lead, extra, steps=16):
    """A boss: what the country's own tune turns into when it stands up."""
    q = 60 / bpm / 4
    plan = [(sec, i) for sec, n in form for i in range(n)]
    tr = Track(len(plan) * steps * q, seed); r = tr.rng
    tr.bed(drone(tr, 440 * 2 ** ((tuning - 69) / 12), (1, 1.498, 2, 2.119), bright=380, drive=3), .14, .25)
    for bar, (sec, i) in enumerate(plan):
        t0 = bar * steps * q
        at = lambda k: t0 + k * q
        which = 1 if sec == "tuneB" else 0
        u = unders[which][i % 8]
        root = (u - base) % 12
        pat = {"in": "0" + "-" * (steps - 1), "riff": riff[i % 4], "half": "0-------0-----xx"[:steps], "blast": "0x" * (steps // 2)}.get(sec, "0-xx0-xx0-xx0-xx"[:steps])
        for k, c in enumerate(pat):
            if c == "-":
                continue
            ring = 1
            while k + ring < steps and pat[k + ring] == "-":
                ring += 1
            m, mute = tuning + (0 if c == "x" else int(c, 16)) + (root if sec not in ("riff", "in") else 0), c == "x"
            ln = q * (1.3 if mute else ring * .98)
            for sd, pan in ((1, -.75), (2, .75)):
                tr.add(guitar(m, ln, sd, mute), at(k) + (sd - 1) * .008, .44, pan, .07)
            tr.add(synth(m - 12 if m > 34 else m, ln, bright=400, bite=1200, drive=4, snap=8), at(k), .24, 0, .05)
        if sec in ("tuneA", "tuneB", "blast"):
            for b, n, d in tunes[which][i % 8]:
                for pan, sd in ((-.3, 5), (.35, 6)):
                    tr.add(guitar(n, d * 4 * q, sd, fifth=False), at(b * 4), .13, pan, .35)
                tr.add(lead(n, d * 4 * q, r), at(b * 4), .14, .1, .4)
        if sec in ("half", "blast"):
            for up, g, pan in ((0, .34, -.5), (7, .24, .5), (12, .16, 0)):
                tr.add(monk(u + up, steps * q * 1.06, r, "ao"[i % 2]), at(0), g * (1 if sec == "half" else .6), pan, .6)
        kicks = {"in": (0,), "half": (0, steps // 2, steps - 2), "blast": tuple(range(0, steps, 2))}.get(sec, tuple(range(0, steps, 2)) if i % 4 == 3 else (0, 3, 6, 8, 11, 14))
        for k in kicks:
            tr.add(kick(r, 46, .4, 1.4, 2.6), at(k), .58, 0, .1)
        if sec != "in":
            for k in ((8,) if sec == "half" else (4, 12)):
                tr.add(snare(r, 168, .33, 2.6), at(k), .44, 0, .28)
            for k in range(0, steps, 4 if sec == "half" else 2):
                tr.add(tick(r, .07, 5000, 12000), at(k), .11, .35, .15)
        if i == 0 and sec != "in":
            tr.add(band(r.normal(0, 1, SR * 2), 2500, 12000) * np.exp(-np.arange(SR * 2) / SR * 2.2), at(0), .22, .4, .35)
        extra(tr, r, sec, i, at, q)
    tr.render(name, 1.9, 3800, -14.5, .85, sub=-3, edge=3)


def boss8():
    """The Hoar-Father: the drums came up the mountain first."""
    def drums(tr, r, sec, i, at, q):
        for k, f, g in ((0, 48, .5), (3, 60, .25), (6, 60, .3), (8, 48, .45), (11, 60, .25), (13, 70, .22), (14, 70, .26)):
            if sec in ("in", "half") or k in (0, 8):
                tr.add(skin(r, f, .8), at(k), g, (-.5, .5)[k % 2], .4)
        if i % 4 == 0:
            tr.add(horn(33 if i % 8 == 0 else 34, 16 * q * 1.6, r), at(0), .22, (-.5, .5)[i // 4 % 2], .6)
        if sec == "half" and i % 4 == 3:
            tr.add(growl(r, 2.2, 60), at(4), .28, 0, .5)
    heavy("qdc_boss8", 563, 104, [("in", 4), ("half", 4), ("riff", 8), ("tuneA", 8), ("half", 8), ("tuneB", 8), ("riff", 4), ("blast", 8)], 33,
          ("0--x0-xx3--x1-xx", "0--x0-xx6-5-3-1-", "0--x0-xx3--x1-xx", "a---8---3-1-0-xx"), (SKAR_A, SKAR_B), (SKAR_U, SKAR_V), 33, lambda m, d, r: reed(m, d, r, 1.2), drums)


def boss9():
    """The dragon. They used to waltz to this."""
    four = lambda tune: tuple(tuple((b * 4 / 3, n, d * 4 / 3) for b, n, d in bar) for bar in tune)      # three into four, by force
    def hall(tr, r, sec, i, at, q):
        if sec in ("tuneA", "tuneB", "blast", "half"):
            u = VAMB_U[i % 8]
            for up, g in ((-12, .16), (0, .10), (7, .07)):
                tr.add(pipes(u + up, 16 * q * 1.02, r, .7), at(0), g, 0, .5)
        if i % 8 == 0:
            tr.add(toll(r, 73.4, 7), at(0), .30, -.3, .6)
        if sec in ("riff", "in") and i % 4 == 0:
            tr.add(growl(r, 2.8, 52, "a"), at(0), .30, .2, .6)
    heavy("qdc_boss9", 569, 156, [("in", 4), ("riff", 8), ("tuneA", 8), ("tuneB", 8), ("half", 8), ("riff", 8), ("blast", 8), ("tuneB", 8), ("half", 8), ("blast", 8)], 26,
          ("0-xx0-xx0-xx3-1-", "0-xx0-xx6-5-3-1-", "0-xx0-xx0-xx3-1-", "8---7---6---1-xx"), (four(VAMB_A), four(VAMB_B)), (VAMB_U, VAMB_U), 50, lambda m, d, r: pipes(m, d, r, 1.0), hall)



def boss10():
    """What answers. Three notes, asked over and over; the second and the third are the same."""
    W, C = 64, 58
    ask = (((0, W, 1.5), (1.5, C, 1), (2.5, C, 1.5)), ((0, W, 1.5), (1.5, C + 1, 1), (2.5, C + 1, 1.5)), ((0, W + 3, 1.5), (1.5, C, 1), (2.5, C, 1.5)), ((0, W - 1, .75), (.75, C, .75), (1.5, C, 2.5)),
           ((0, W, 1.5), (1.5, C, 1), (2.5, C, 1.5)), ((0, W + 5, 1.5), (1.5, C + 3, 1), (2.5, C + 3, 1.5)), ((0, W + 4, 1), (1, C + 1, 1), (2, C + 1, 2)), ((0, C, 4),))
    told = tuple(tuple((b, n + (12 if i % 2 else 7), d) for b, n, d in reversed(bar)) for i, bar in enumerate(ask))
    low = (52, 53, 52, 51, 52, 55, 53, 46)

    def three(tr, r, sec, i, at, q):
        for k, f in ((0, 82.4), (6, 58.3), (10, 58.3)):               # somebody is ringing it, too
            if sec in ("in", "half") or i % 4 == 0:
                tr.add(toll(r, f * 2, 5), at(k), .26, (-.5, .2, .5)[k % 3], .65)
        if sec in ("tuneA", "tuneB", "blast", "half"):
            for up, g in ((-12, .15), (0, .08), (6, .05)):
                tr.add(pipes(low[i % 8] + up, 16 * q * 1.02, r, .6), at(0), g, 0, .55)
        if i % 8 == 0:
            tr.add(horn(28, 26 * q, r), at(0), .24, 0, .6)
        if sec in ("riff", "in", "half") and i % 4 == 2:
            tr.add(growl(r, 3.2, 44, "a"), at(4), .30, -.2, .6)
    heavy("qdc_boss10", 577, 132, [("in", 4), ("riff", 8), ("tuneA", 8), ("half", 8), ("riff", 8), ("tuneB", 8), ("blast", 8), ("half", 8), ("blast", 8)], 28,
          ("0--0--0xx0-xx1-x", "0--0--0xx0-xx6-5", "0--0--0xx0-xx1-x", "6-5-6-5-3-1-0-xx"), (ask, told), (low, low), 52, lambda m, d, r: pipes(m, d, r, 1.0), three)


# What they sing on the way down: a line, and everybody's answer. Then what the crews sang when there was water.
DELF_A = (((0, 45, 1), (1, 48, 1), (2, 50, 1.5), (3.5, 48, .5)), ((0, 45, 2), (2, 43, 1), (3, 45, 1)), ((0, 52, 1), (1, 50, 1), (2, 48, 1), (3, 50, 1)), ((0, 45, 4),),
          ((0, 52, 1), (1, 55, 1), (2, 57, 1.5), (3.5, 55, .5)), ((0, 52, 2), (2, 50, 1), (3, 48, 1)), ((0, 50, 1), (1, 48, 1), (2, 46, 2)), ((0, 45, 4),))
DELF_B = (((0, 57, 1.5), (1.5, 55, .5), (2, 52, 2)), ((0, 55, 1.5), (1.5, 52, .5), (2, 50, 2)), ((0, 52, 1), (1, 53, 1), (2, 52, 1), (3, 50, 1)), ((0, 48, 2), (2, 50, 2)),
          ((0, 57, 1.5), (1.5, 58, .5), (2, 57, 2)), ((0, 55, 1), (1, 52, 1), (2, 50, 2)), ((0, 48, 1), (1, 46, 1), (2, 43, 2)), ((0, 45, 4),))
DELF_U, DELF_V = (33, 31, 36, 33, 33, 36, 34, 33), (33, 36, 29, 31, 33, 31, 34, 33)
SHAN_A = (((0, 62, 2), (2, 65, 1)), ((0, 69, 2), (2, 67, 1)), ((0, 65, 1), (1, 64, 1), (2, 62, 1)), ((0, 57, 3),), ((0, 62, 2), (2, 65, 1)), ((0, 70, 2), (2, 69, 1)), ((0, 67, 1), (1, 65, 1), (2, 64, 1)), ((0, 62, 3),))
SHAN_B = (((0, 74, 2), (2, 72, 1)), ((0, 69, 3),), ((0, 70, 2), (2, 67, 1)), ((0, 69, 1), (1, 65, 2)), ((0, 74, 1), (1, 72, 1), (2, 69, 1)), ((0, 70, 2), (2, 69, 1)), ((0, 67, 1), (1, 64, 2)), ((0, 62, 3),))
SHAN_U, SHAN_V = (38, 41, 38, 33, 38, 34, 36, 38), (38, 41, 43, 41, 38, 34, 36, 38)


def mine():
    """The Long Want: anvils a long way off, and a crew that owes too much to stop singing."""
    beat = 60 / 72
    form = [("in", None, DELF_U), ("one", DELF_A, DELF_U), ("all", DELF_A, DELF_U), ("work", None, DELF_V), ("one", DELF_B, DELF_V), ("all", DELF_B, DELF_V), ("work", None, DELF_U)]
    tr = Track(len(form) * 8 * 4 * beat, 601); r = tr.rng; L = tr.len
    tr.bed(drone(tr, 55, (.5, 1, 1.498), cycles=5, bright=200, drive=1.5), .34, .4)
    tr.bed(band(tr.noise(), 90, 380) * tr.lfo(8, .2, 1) ** 2, .20, .5)
    for part, (kind, tune, under) in enumerate(form):
        for bar in range(8):
            t0 = (part * 8 + bar) * 4 * beat
            at = lambda b: t0 + b * beat
            tr.add(skin(r, 50, 1.0), at(0), .34 if kind != "in" else .2, -.1, .5)
            if kind != "one":
                tr.add(skin(r, 62, .6), at(2), .2, .1, .5)
            for b in ((1, 3) if kind in ("work", "all") else ((3,) if bar % 2 else ())):       # three hammers, and they don't quite agree
                for k, pan in enumerate((-.7, .1, .65) if kind == "work" else (.5,)):
                    tr.add(anvil(r, (390, 440, 520)[k], .5), at(b) + k * .09 + r.normal(0, .012), .055, pan, .85)
            for b, m, d in (tune[bar] if tune else ()):
                j = r.normal(0, .014)
                tr.add(monk(m, d * beat * 1.06, r, "oa"[int(b) % 2]), at(b) + j, .3, -.15, .55)
                if kind == "all":
                    tr.add(monk(m - 12, d * beat * 1.06, r, "o"), at(b) + j + .02, .24, .4, .6)
                    tr.add(monk(m + (7 if d >= 2 else 12), d * beat * 1.06, r, "a"), at(b) + j - .01, .11, -.5, .7)
                    tr.add(reed(m, d * beat, r, .5), at(b) + j, .07, .3, .5)
            if kind in ("in", "work"):
                tr.add(pluck(under[bar] + 12, r, .7), at(0), .22, .25, .6)
                tr.add(pluck(under[bar] + 19, r, .7), at(1.5), .13, .35, .6)
                if bar % 4 == 3:
                    tr.add(monk(under[bar], 4 * beat, r, "u"), at(0), .24, 0, .8)
    scatter(tr, lambda: scrape(r, r.uniform(4, 7), 130, 80), [L * x for x in (.08, .39, .62, .9)], .07, .9)
    scatter(tr, lambda: thud(r, 40, 2), [L * x for x in (.17, .52, .81)], .3, .95)                 # somebody is still blasting
    tr.render("qdc_mine", 4.5, 3200, -17.5, .95, edge=2)


def pans():
    """The Pans: a hauling song, at the pace of people with nothing left to haul."""
    beat = 60 / 63
    form = [("in", None, SHAN_U), ("box", SHAN_A, SHAN_U), ("box", SHAN_B, SHAN_V), ("dry", None, SHAN_U), ("both", SHAN_A, SHAN_U), ("both", SHAN_B, SHAN_V), ("dry", None, SHAN_V)]
    tr = Track(len(form) * 8 * 3 * beat, 607); r = tr.rng; L = tr.len
    tr.bed(drone(tr, 36.71, (1, 1.498, 2.0), cycles=5, bright=210, drive=1.4), .34, .4)
    tr.bed(band(tr.noise(), 260, 1000) * tr.lfo(9, .1, 1) ** 2, .22, .5, air=True)
    tr.bed(band(tr.noise(), 2500, 7000) * tr.lfo(15, 0, 1) ** 4, .05, .6, air=True)                 # sand, on everything
    for part, (kind, tune, under) in enumerate(form):
        for bar in range(8):
            t0 = (part * 8 + bar) * 3 * beat
            at = lambda b: t0 + b * beat
            u = under[bar]
            if kind in ("box", "both"):
                tr.add(pluck(u, r, .7), at(0), .28, -.2, .5)
                tr.add(pluck(u + 12, r, .6), at(1) + r.normal(0, .02), .14, -.3, .5)
                tr.add(pluck(u + 15 if u in (38, 33) else u + 16, r, .6), at(2) + r.normal(0, .02), .12, -.35, .5)
                if kind == "both":
                    tr.add(skin(r, 60, .7), at(0), .22, 0, .5)
            elif bar % 2 == 0:
                for up, g, pan in ((0, .2, -.4), (7, .13, .4)):
                    tr.add(monk(u + up, 6 * beat, r, "u"), at(0), g, pan, .9)
            for b, m, d in (tune[bar] if tune else ()):
                j = r.normal(0, .018)
                tr.add(reed(m, d * beat * 1.04, r, .6, bend=-.5), at(b) + j, .16, .2, .5)
                tr.add(reed(m - 12, d * beat * 1.04, r, .4), at(b) + j, .09, -.4, .5)
                if kind == "both":
                    tr.add(flute(m + 12, d * beat, r, .7 if d >= 2 else 0), at(b) + j, .09, .5, .85)
    scatter(tr, lambda: whale(r, r.uniform(5, 8)), [L * x for x in (.04, .27, .49, .71, .93)], .10, .97)       # there is nothing out there to sing that
    scatter(tr, lambda: creak_wood(r), [L * x for x in (.12, .33, .58, .8)], .08, .7)
    tr.render("qdc_pans", 5.5, 3200, -17.5, .95, edge=2)


def creak_wood(r, dur=2.4):
    """A hull, settling."""
    n = int(dur * SR); s = np.arange(n) / SR
    f = 34 + 22 * np.sin(TAU * .35 * s + r.uniform(0, 6)) + 9 * np.sin(TAU * 1.3 * s)
    v = np.maximum(0, np.sin(TAU * np.cumsum(f) / SR)) ** 24
    v = peaks(v, ((420, 60, 1), (760, 90, .7), (1350, 160, .4)))
    return v / np.abs(v).max() * env(n, .2, .8)


def boss11():
    """Hadrak Nine-Debts: the same song, and now he is singing it."""
    def forge(tr, r, sec, i, at, q):
        for k in ((4, 12) if sec != "in" else (0, 4, 8, 12)):
            tr.add(anvil(r, 392, .6), at(k), .11, -.5, .4)
            tr.add(anvil(r, 523, .4), at(k) + 2 * q, .06, .55, .4)
        if i % 4 == 0:
            tr.add(growl(r, 2.6, 56, "o"), at(0), .28, .1, .5)
    heavy("qdc_boss11", 613, 118, [("in", 4), ("riff", 8), ("tuneA", 8), ("half", 8), ("tuneB", 8), ("riff", 4), ("blast", 8), ("half", 4)], 33,
          ("0--00-xx3--0-5--", "0--00-xx6-5-3-xx", "0--00-xx3--0-5--", "a---7---5-3-1-xx"), (DELF_A, DELF_B), (DELF_U, DELF_V), 33, lambda m, d, r: monk(m, d, r, "a"), forge)


def boss12():
    """The Meridian: all hands."""
    four = lambda tune: tuple(tuple((b * 4 / 3, n, d * 4 / 3) for b, n, d in bar) for bar in tune)
    def sea(tr, r, sec, i, at, q):
        if i % 8 == 0:
            tr.add(whale(r, 6), at(0), .22, -.4, .7)
            tr.add(toll(r, 146.8, 5), at(0), .22, .3, .6)
        if i % 4 == 2:
            tr.add(horn(26, 14 * q * 1.6, r), at(0), .22, .5, .6)
        if sec in ("half", "in"):
            tr.add(creak_wood(r, 1.6), at(8), .14, (-.6, .6)[i % 2], .4)
    heavy("qdc_boss12", 617, 126, [("in", 4), ("riff", 8), ("tuneA", 8), ("half", 8), ("tuneB", 8), ("riff", 4), ("blast", 8), ("tuneA", 8), ("half", 4)], 26,
          ("0-----xx3-2-0-xx", "0-----xx7-6-5-3-", "0-----xx3-2-0-xx", "8---7---5---3-xx"), (four(SHAN_A), four(SHAN_B)), (SHAN_U, SHAN_V), 38, lambda m, d, r: reed(m, d, r, 1.2), sea)


# The Clints: the brothers' tune, in G with the seventh flat, eight bars of three. They
# don't sing it any more. They hum, and leave a gap at the end of each line, and wait.
HUSH_A = [((0, 67, 2), (2, 69, 1)), ((0, 71, 2), (2, 69, 1)), ((0, 67, 1), (1, 65, 1), (2, 67, 1)), ((0, 62, 3),),
          ((0, 65, 1.5), (1.5, 67, .5), (2, 69, 1)), ((0, 72, 2), (2, 71, 1)), ((0, 69, 1), (1, 67, 1), (2, 65, 1)), ((0, 67, 3),)]
HUSH_B = [((0, 74, 2), (2, 72, 1)), ((0, 71, 1), (1, 72, 1), (2, 74, 1)), ((0, 69, 2), (2, 67, 1)), ((0, 65, 3),),
          ((0, 64, 1), (1, 65, 1), (2, 67, 1)), ((0, 69, 1.5), (1.5, 71, .5), (2, 72, 1)), ((0, 71, 1), (1, 69, 1), (2, 65, 1)), ((0, 67, 3),)]
HUSH_U = (43, 43, 48, 50, 53, 48, 50, 43)
HUSH_V = (43, 55, 50, 53, 48, 53, 50, 43)


def clints():
    beat = 60 / 84
    form = [("air", None, HUSH_U), ("lute", HUSH_A, HUSH_U), ("both", HUSH_B, HUSH_V), ("hum", HUSH_A, HUSH_U), ("both", HUSH_A, HUSH_U), ("lute", HUSH_B, HUSH_V), ("echo", HUSH_A, HUSH_U), ("hum", HUSH_B, HUSH_V)]
    tr = Track(len(form) * 8 * 3 * beat, 431); r = tr.rng; L = tr.len
    tr.bed(drone(tr, 49, (1, 1.5, 2.0, 3.0), cycles=5, bright=240, drive=1.1), .22, .4)
    tr.bed(band(tr.noise(), 500, 3200) * tr.lfo(5, .5, 1), .09, .6, air=True)                       # water, falling off something
    tr.bed(band(tr.noise(), 200, 800) * tr.lfo(9, .1, 1) ** 2, .12, .5, air=True)
    for part, (kind, tune, under) in enumerate(form):
        for bar in range(8):
            t0 = (part * 8 + bar) * 3 * beat
            at = lambda b: t0 + b * beat
            u = under[bar] + (12 if under[bar] < 45 else 0)
            for b, up in ((0, 0), (.5, 7), (1, 12), (1.5, 16 if u % 12 in (7, 0, 5) else 15), (2, 19), (2.5, 12)) if kind in ("lute", "both") else ((0, 0), (1.5, 7)):
                tr.add(pluck(u + up, r, .7 if b else .9), at(b) + r.normal(0, .010), .22 if not b else .12, -.3 + b * .15, .5)
            if kind == "both" and bar % 2 == 0:
                tr.add(skin(r, 78, .5, .15), at(0), .12, .1, .5)
            if kind in ("hum", "air", "echo"):
                for up, g, pan in ((0, .20, -.45), (7, .14, .45), (12, .07, 0)):
                    if bar % 4 != 3:                                                 # the gap
                        tr.add(monk(u + up, 3 * beat * 1.08, r, "u"), at(0), g, pan, .92)
            for b, m, d in tune[bar] if tune else ():
                j = r.normal(0, .013)
                if kind == "hum":
                    tr.add(monk(m - 12, d * beat * 1.1, r, "o"), at(b) + j, .20, .1, .85)
                else:
                    tr.add(pluck(m, r, 1.05), at(b) + j, .27, .2, .5)
                if kind == "both":
                    tr.add(flute(m + 12, d * beat * 1.05, r), at(b) + j, .13, .4, .8)
                if kind == "echo":                                                   # ... and what comes back is nearly right
                    tr.add(flute(m + (11 if bar in (2, 6) else 12), d * beat, r, .5), at(b + 1.5), .09, (-.8, .8)[bar % 2], .98)
    scatter(tr, lambda: toll(r, 392, 7), [L * x for x in (.004, .377, .753)], .10, .9, .6)
    scatter(tr, lambda: whistled(r, ((88, .16), (91, .12), (88, .3))), [L * x for x in (.06, .21, .33, .48, .59, .71, .9)], .045, .9)
    tr.render("qdc_clints", 5.5, 3800, -18, .9, edge=2)


# ---------------------------------------------------------------------------
# An orchestra, for the fights that are the end of something: strings that never stop running,
# horns that carry the tune, drums as wide as a door, an organ, and a great many people singing.
# ---------------------------------------------------------------------------
def section(midi, dur, r, bright=1.0, short=False, players=6):
    """Strings. short: the bow bounces."""
    n = int(dur * SR); s = np.arange(n) / SR
    v = np.zeros(n)
    for _ in range(players):
        wob = 0 * s if short else .10 * np.sin(TAU * r.uniform(4.8, 6) * s + r.uniform(0, 6)) * np.minimum(1, s / .5)
        v += saw(440 * 2 ** ((midi - 69 + r.normal(0, .07) + wob) / 12))
    f = 440 * 2 ** ((midi - 69) / 12)
    v = band(v, f * .8, min(9000, (1500 + f * 3) * bright)) + band(v, 250, 700) * .4
    v /= np.abs(v).max() + 1e-9
    if short:
        return (v + band(r.normal(0, 1, n), 1500, 6000) * np.exp(-s * 90) * .15) * np.minimum(1, s / .008) * np.exp(-s * 11 / max(dur, .2) * .32)
    return v * env(n, min(.16, dur * .3), min(.5, dur * .35))


def brass(midi, dur, r, force=1.0, players=4):
    """Horns and trombones. The harder they are blown the brighter they are, and it takes them a moment."""
    n = int(dur * SR); s = np.arange(n) / SR
    v = np.zeros(n)
    for _ in range(players):
        v += saw(440 * 2 ** ((midi - 69 + r.normal(0, .05) - .5 * np.exp(-s * 28) + .05 * np.sin(TAU * 5.2 * s + r.uniform(0, 6)) * np.minimum(1, s)) / 12))
    f = 440 * 2 ** ((midi - 69) / 12)
    soft, loud = band(v, f * .7, 500 + f * 1.6), band(v, f * .7, min(8000, 1400 + f * 5))
    blow = np.minimum(1, s / .09) * (.55 + .45 * np.exp(-s * 2.2)) * force
    v = np.tanh((soft * (1 - blow * .6) + loud * blow) / players * 1.5)
    return v / np.abs(v).max() * env(n, .035, min(.35, dur * .3))


def crowd(midi, dur, r, vowel="a"):
    """Everybody. Men below, women an octave over them."""
    low = monk(midi, dur, r, vowel)
    n = len(low); s = np.arange(n) / SR
    v = sum(saw(440 * 2 ** ((midi + 12 - 69 + r.normal(0, .06) + .16 * np.sin(TAU * r.uniform(5, 6) * s + r.uniform(0, 6))) / 12)) for _ in range(5))
    v = peaks(v, ((820, 120, 1), (1250, 150, .7), (2900, 260, .3)) if vowel == "a" else ((480, 90, 1), (950, 120, .5), (2800, 260, .15)))
    return low * .7 + v / np.abs(v).max() * env(n, min(.3, dur * .3), min(.8, dur * .4)) * .6


def war(r, f=48, dur=1.6):
    """A drum it takes two to carry."""
    v = thud(r, f, dur); s = np.arange(len(v)) / SR
    return np.tanh(v * 1.6) + band(r.normal(0, 1, len(v)), 150, 900) * np.exp(-s * 22) * .5 + band(r.normal(0, 1, len(v)), 2000, 6000) * np.exp(-s * 60) * .2


def crash(r, dur=3.5, swell=False):
    n = int(dur * SR); s = np.arange(n) / SR
    v = band(r.normal(0, 1, n), 2500, 12000) + band(r.normal(0, 1, n), 400, 2500) * .3
    v /= np.abs(v).max()
    return v * ((s / dur) ** 3 * np.minimum(1, (dur - s) / .03) if swell else np.exp(-s * 1.7))


def epic(name, seed, bpm, key, A, under_a, B, under_b, run, stabs, thunder=False, bells=None):
    """The engine starts a track over from the disk and loses a moment of it, so the file begins
    with the last bar, the roll of drums, and not with the blow. And the first bars can't be quiet:
    in a long fight it would sound as if the music had stopped.
    A, B: eight bars of (beat, note, beats). under: the chord of each bar as (bass, minor?). All in
    steps from the key note. run: what the low strings run on, sixteen steps from the bass of the
    bar, None = a rest. stabs: the beats where all the brass falls in, in the march."""
    beat = 60 / bpm
    form = [(4, "in"), (8, "tune"), (8, "tune2"), (4, "hush"), (8, "soar"), (8, "march"), (8, "all"), (4, "out")]
    bars = sum(n for n, _ in form)
    tr = Track(bars * 4 * beat, seed); r = tr.rng
    keep = {}

    def once(f, *a, **k):                       # (three takes of every short note, and then again)
        q = (f.__name__, a, tuple(sorted(k.items())), int(r.integers(3)))
        if q not in keep:
            keep[q] = f(*a[:2], r, *a[2:], **k)
        return keep[q]
    tr.bed(drone(tr, 440 * 2 ** ((key - 24 - 69) / 12), (1, 1.498, 2.0), cycles=5, bright=260, drive=1.5), .16, .4)
    bar = 0
    for count, kind in form:
        for i in range(count):
            t0 = bar * 4 * beat; bar += 1
            at = lambda b: t0 + b * beat
            tune, under = (B, under_b) if kind in ("soar", "hush") else (A, under_a)
            (bass, minor), full = under[i % 8], kind in ("tune2", "soar", "march", "all")
            root = key + bass; third = 3 if minor else 4
            last = i == count - 1
            # the strings that run
            if kind != "hush":
                for k, st in enumerate(run):
                    if st is None:
                        continue
                    hard = 1 if k % 4 == 0 else .62
                    note = root + (third if st == 3 else st)
                    tr.add(once(section, note - 12, beat * .42, .8, short=True), at(k / 4) + r.normal(0, .004), .20 * hard, -.35, .35)
                    if full or kind == "in" or kind == "tune" and i > 3:
                        tr.add(once(section, note, beat * .36, 1.1, short=True), at(k / 4) + r.normal(0, .004), .11 * hard, .4, .4)
            # what they all stand on
            tr.add(section(root - 24 if root - 24 > 26 else root - 12, 4 * beat * 1.02, r, .6), at(0), .20, 0, .4)
            if kind != "out":
                for up, pan in ((0, -.5), (third, .5), (7, .15)):
                    tr.add(section(root + up, 4 * beat * 1.05, r, .7), at(0), .07, pan, .6)
            # the drums
            if kind == "in":
                hits = ((0, 1), (.75, .5), (1.5, .75), (2, .9), (3, .6), (3.5, .7))
            elif kind == "tune":
                hits = ((0, 1), (1.5, .45), (2, .8), (3.5, .5))
            elif kind == "hush":
                hits = ((0, .5),)
            elif kind == "out":
                hits = ((0, 1), (.75, .6), (1.5, .8), (2.5, .6), (3, .7))
            else:
                hits = ((0, 1), (.75, .5), (1, .4), (1.5, .75), (2, .9), (2.75, .5), (3, .6), (3.5, .7))
            for b, g in hits:
                tr.add(war(r, 46 if b in (0, 2) else 60), at(b), .62 * g, r.uniform(-.3, .3), .4)
            if full:                                                    # smaller ones, all the time
                for k in range(16):
                    if k % 4 or kind == "march":
                        tr.add(skin(r, 118 + 14 * (k % 3), .22), at(k / 4), .10 + .05 * (k % 4 == 2), .55 - 1.1 * (k % 2), .4)
            if last:                                                    # into the next part
                for k in range(8):
                    tr.add(war(r, 58 - k * 1.5, .9), at(2 + k / 4), .22 + .05 * k, (-.6, .6)[k % 2], .4)
                tr.add(crash(r, 4 * beat, True), at(0), .16, 0, .5)
            if i == 0 and kind != "hush":
                tr.add(crash(r), at(0), .26, .2, .6); tr.add(war(r, 38, 2.6), at(0), .8, 0, .6)
            # who has the tune
            for b, m, d in (() if kind in ("in", "out") else tune[i % 8]):
                m += key; long = d * beat * 1.04
                if kind in ("tune", "tune2", "all"):
                    tr.add(brass(m, long, r, .8 if kind == "tune" else 1), at(b), .25, -.15, .5)
                    tr.add(brass(m - 12, long, r, .7), at(b), .15, .25, .5)
                if kind in ("tune2", "all"):
                    tr.add(section(m + 12, long, r, 1.2), at(b), .13, .45, .6)
                if kind in ("soar", "hush"):
                    tr.add(section(m + 12, long, r, 1.2 if kind == "soar" else .6), at(b), .20 if kind == "soar" else .15, -.3, .65)
                    tr.add(section(m, long, r, 1.0), at(b), .14, .3, .6)
                if kind == "soar":
                    tr.add(brass(m, long, r, .8), at(b), .16, 0, .6)
                if kind == "all":
                    tr.add(crowd(m, long, r, "a"), at(b), .19, 0, .75)
                    tr.add(brass(m + 12, long, r, 1), at(b), .11, .5, .5)
            if kind in ("tune2", "soar", "hush", "all"):                  # the choir, on the chord
                for up, g, pan in ((0, .16, -.5), (third, .11, .5), (7, .13, 0)):
                    tr.add(crowd(root + up, 4 * beat * 1.08, r, "o" if kind == "hush" else "a"), at(0), g * (1.1 if kind == "hush" else .75), pan, .85)
            if kind in ("hush", "all", "march"):
                for up in (-12, 0, 7):
                    tr.add(pipes(root + up, 4 * beat * 1.03, r, .7), at(0), .09, up / 24, .7)
            if kind in ("march", "out", "in"):
                for b in stabs:
                    for up, pan in ((-12, 0), (0, -.4), (third, .4), (7, .2)):
                        tr.add(brass(root + up, beat * .42, r, 1.2), at(b), .17, pan, .45)
                    if kind == "march":
                        tr.add(crowd(root + 7, beat * .5, r, "a"), at(b), .16, 0, .7)
            if bells and (kind in ("hush", "all") or i == 0) and i % 2 == 0:
                tr.add(toll(r, 440 * 2 ** ((key + bells - 69) / 12), 7), at(0), .16, .3, .8)
    if thunder:
        for x in (.0, .23, .44, .62, .9):
            n = int(6 * SR); s = np.arange(n) / SR
            v = band(r.normal(0, 1, n), 30, 260) * (np.exp(-s * .8) * (1 + .7 * np.sin(TAU * 1.7 * s + 1) * np.sin(TAU * .6 * s)))
            tr.add(v / np.abs(v).max(), tr.len * x, .32, r.uniform(-.7, .7), .6)
    tr.render(name, 3.2, 4600, -15.5, .75, sub=1, edge=4, early=4 * beat)


def boss13():
    """What Doctor Crake made: in D, with the storm in it. The tune climbs, and never gets there."""
    A = [((0, 0, 1.5), (1.5, 2, .5), (2, 3, 2)), ((0, 7, 3), (3, 5, 1)), ((0, 8, 1.5), (1.5, 7, .5), (2, 3, 2)), ((0, 2, 4),),
         ((0, 0, 1.5), (1.5, 3, .5), (2, 7, 2)), ((0, 10, 2), (2, 8, 1), (3, 7, 1)), ((0, 8, 1.5), (1.5, 10, .5), (2, 12, 2)), ((0, 11, 4),)]
    B = [((0, 12, 3), (3, 10, 1)), ((0, 8, 2), (2, 7, 2)), ((0, 5, 1), (1, 7, 1), (2, 8, 2)), ((0, 7, 4),),
         ((0, 12, 2), (2, 14, 2)), ((0, 15, 3), (3, 14, 1)), ((0, 12, 1), (1, 10, 1), (2, 8, 2)), ((0, 11, 2), (2, 14, 2))]
    epic("qdc_boss13", 701, 104, 50, A, ((0, 1), (0, 1), (-4, 0), (-5, 0), (0, 1), (3, 0), (-4, 0), (-5, 0)), B, ((0, 1), (-4, 0), (5, 1), (3, 0), (0, 1), (3, 0), (-4, 0), (-5, 0)),
         (0, 0, 12, 0, 0, 7, 0, 3, 0, 0, 12, 0, 7, 0, 3, 7), (0, .75, 1.5, 2.5, 3), thunder=True, bells=12)


def boss():
    """Whoever is at the bottom of the stairs: in E, quicker, and mostly drums."""
    A = [((0, 7, 2), (2, 8, 1), (3, 7, 1)), ((0, 3, 4),), ((0, 5, 2), (2, 7, 1), (3, 5, 1)), ((0, 2, 4),),
         ((0, 7, 2), (2, 8, 1), (3, 10, 1)), ((0, 12, 3), (3, 10, 1)), ((0, 8, 2), (2, 5, 2)), ((0, 7, 4),)]
    B = [((0, 3, 2), (2, 7, 2)), ((0, 10, 4),), ((0, 8, 2), (2, 7, 1), (3, 5, 1)), ((0, 7, 4),),
         ((0, 12, 2), (2, 10, 2)), ((0, 8, 2), (2, 12, 2)), ((0, 10, 1), (1, 8, 1), (2, 7, 1), (3, 5, 1)), ((0, 7, 4),)]
    epic("qdc_boss", 709, 118, 52, A, ((0, 1), (-4, 0), (-7, 1), (-2, 0), (0, 1), (-4, 0), (-7, 1), (-5, 0)), B, ((-4, 0), (3, 0), (-7, 1), (0, 1), (-4, 0), (-7, 1), (-2, 0), (-5, 0)),
         (0, None, 0, 0, 12, None, 0, 0, 0, None, 7, 0, 3, 0, 7, 12), (0, 1, 1.5, 2.5, 3.5))


if __name__ == "__main__":
    tracks = dict(qdc_title=title, qdc_village=village, qdc_tavern=tavern, qdc_brawl=brawl, qdc_wilds=wilds, qdc_e1=e1, qdc_e2=e2, qdc_e3=e3, qdc_e4=e4, qdc_boss=boss, qdc_boss4=boss4,
                  qdc_woods=woods, qdc_caves=caves, qdc_marrow=marrow, qdc_boss5=boss5, qdc_far=far, qdc_boss6=boss6, qdc_fell=fell, qdc_boss7=boss7,
                  qdc_rime=rime, qdc_vambrace=vambrace, qdc_ash=ash, qdc_boss8=boss8, qdc_boss9=boss9, qdc_boss10=boss10,
                  qdc_mine=mine, qdc_pans=pans, qdc_boss11=boss11, qdc_boss12=boss12, qdc_clints=clints, qdc_boss13=boss13)
    only = [a for a in sys.argv[1:] if a != "--air"] or (["qdc_" + k for k in "wilds woods marrow fell rime ash pans clints".split()] if AIR else [])
    for k, f in tracks.items():
        if not only or k in only:
            f()
