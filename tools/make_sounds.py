#!/usr/bin/env python3
"""Sounds of our own, written to qdc/sound/qdc: the whispers of the last level
(whisper1-4), a heartbeat, and what you hear when a nemesis comes back.

Breath with no voice in it: three layers of nonsense syllables, one of them
close to the ear, and somewhere inside it one line from tools/voices, slowed
down and pushed back. The game plays one when the madness takes hold.
"""
import os
import subprocess
import sys

import numpy as np

from make_music import SR, band, said, whisper

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "sound", "qdc")


def save(name, x):
    x = x / np.abs(x).max() * 0.9
    path = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "3", path], input=(x * 32000).astype("<i2").tobytes(), check=True)
    print("wrote", path)


def thud(f, dur, gain):
    """One valve closing, from inside."""
    t = np.arange(int(dur * SR)) / SR
    return gain * np.sin(2 * np.pi * (f * t + f * 0.9 * (1 - np.exp(-22 * t)) / 22)) * np.exp(-13 * t) * np.minimum(1, t * 300)


def put(x, at, y):
    a = int(at * SR)
    y = y[:max(0, len(x) - a)]
    x[a:a + len(y)] += y


def heartbeat():
    rng = np.random.default_rng(41)
    x = np.zeros(int(2.4 * SR))
    for at in (0.02, 1.02):
        put(x, at, thud(46, .5, 1.0))
        put(x, at + .27, thud(58, .4, .7))
        for d in (0, .27):                                  # wet
            t = np.arange(int(.09 * SR)) / SR
            put(x, at + d, band(rng.normal(0, 1, len(t)), 150, 900) * np.exp(-40 * t) * .35)
    save("heartbeat", x)


def nemesis():
    """A horn made of people, a door dragged over stone, and a heart under it."""
    rng = np.random.default_rng(77)
    n = int(5.2 * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    env = np.minimum(1, t / 1.1) * np.minimum(1, (5.2 - t) / 1.8)
    for f, g in ((55, 1), (58.3, .8), (82.4, .6), (87.3, .55), (116.5, .4), (155.6, .3)):
        wob = f * (1 + .006 * np.sin(2 * np.pi * (3.1 + f * .01) * t + f)) * (1 - .05 * np.exp(-1.5 * t))
        ph = 2 * np.pi * np.cumsum(wob) / SR
        x += g * np.tanh(2.5 * (np.sin(ph) + .5 * np.sin(2 * ph + 1) + .3 * np.sin(3 * ph)))
    x = band(x, 40, 1500) * env
    x /= np.abs(x).max()
    grind = band(rng.normal(0, 1, n), 90, 700) * (.5 + .5 * np.sin(2 * np.pi * (7 + 3 * np.sin(t * 2)) * t)) * np.exp(-((t - 1.6) / 1.1) ** 2)
    x += .5 * grind / np.abs(grind).max()
    for at in (.3, 1.2, 2.1, 3.0, 3.9):
        put(x, at, thud(44, .6, .9))
        put(x, at + .26, thud(54, .5, .6))
    save("nemesis", x)


def room(rng, x, secs, wet, lo=150, hi=3500):
    """The same thing heard through trees, or down a stone hole."""
    t = np.arange(int(secs * SR)) / SR
    ir = band(rng.normal(0, 1, len(t)) * np.exp(-4.6 / secs * t), lo, hi)
    ir /= np.sqrt((ir ** 2).sum())
    m = len(x) + len(t)
    return np.fft.irfft(np.fft.rfft(x, m) * (1 + wet * np.fft.rfft(ir, m)), m)


def bell():
    """Cracked, a third flat, and somewhere among trees."""
    rng = np.random.default_rng(19)
    t = np.arange(int(4.6 * SR)) / SR
    x = np.zeros(len(t))
    for f, g, d in ((104, 1, .7), (208.6, .9, .9), (247.5, .85, 1.0), (311, .5, 1.4), (417, .6, 1.7), (523, .35, 2.2), (628, .3, 2.8), (842, .22, 3.8), (1106, .16, 5), (1571, .1, 7)):
        for det in (-.35, .4):                       # every partial beats against itself
            x += g * .5 * np.sin(2 * np.pi * (f + det * (1 + f / 400)) * t + rng.uniform(0, 6)) * np.exp(-d * t)
    x *= np.minimum(1, t * 700)
    put(x, 0, band(rng.normal(0, 1, int(.05 * SR)), 300, 3000) * np.exp(-90 * np.arange(int(.05 * SR)) / SR) * .8)
    buzz = np.sign(np.sin(2 * np.pi * 208.6 * t)) * np.exp(-5 * t) * .16             # the crack
    x = room(rng, x + band(buzz, 400, 3000), 2.6, .7)
    save("bell", x * np.minimum(1, (len(x) - np.arange(len(x))) / SR))


def bleat(name, seed, dur, f0, rough, people):
    """A sheep, if a sheep were several people."""
    rng = np.random.default_rng(seed)
    n = int(dur * SR)
    t = np.arange(n) / SR
    env = np.minimum(1, t / .07) * np.minimum(1, (dur - t) / (dur * .45))
    x = np.zeros(n)
    for k in range(people):
        f = f0 * (1 + .09 * k * rng.choice((-1, 1))) * (1.12 - .3 * t / dur) * (1 + .02 * np.sin(2 * np.pi * 2.3 * t + k))
        shake = 1 - .75 * (.5 + .5 * np.sin(2 * np.pi * (7.5 + k * .6) * t * (1 - .15 * t / dur) + k)) ** 1.5
        ph = 2 * np.pi * np.cumsum(f * (1 + rough * band(rng.normal(0, 1, n), 5, 60) / 3)) / SR
        saw = sum(np.sin(h * ph + h) / h for h in range(1, 22))
        v = band(saw, 420, 1000) * 1.3 + band(saw, 1500, 2300) * .9 + band(saw, 60, 300) * .5
        x += np.tanh(v * 2.2) * shake
    breath = band(rng.normal(0, 1, n), 700, 3600)
    x += .3 * breath / np.abs(breath).max() * np.abs(x).max()
    save(name, room(rng, x * env, 1.4, .5))


def horn(name, seed, dur, f0, wet):
    """A horn on a rock, for ships. Two notes, the second one lower than it ought to be."""
    rng = np.random.default_rng(seed)
    n = int(dur * SR)
    s = np.arange(n) / SR
    f = np.where(s < dur * .55, f0, f0 * .79) * (1 - .05 * np.exp(-s * 5)) * (1 - .04 * np.clip(s / dur * 3 - 2, 0, 1))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = sum(np.sin(ph * k + k) / k ** .85 for k in range(1, 16)) * (1 + .12 * np.sin(2 * np.pi * 17 * s))
    x += .4 * band(rng.normal(0, 1, n), 100, 1200)
    save(name, room(rng, np.tanh(x * .8) * np.clip(s / .12, 0, 1) * np.clip((dur - s) / .7, 0, 1), 3.4, .7, 60, 1800))


def deep():
    """Something a long way up, singing to something a long way off."""
    rng = np.random.default_rng(61)
    n = int(7 * SR)
    s = np.arange(n) / SR
    f = np.interp(s, (0, 1.2, 2.6, 3.2, 4.6, 7), (58, 92, 74, 131, 88, 46)) * (1 + .015 * np.sin(2 * np.pi * 6 * s))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = (np.sin(ph) + .6 * np.sin(2 * ph + .4) + .35 * np.sin(3.01 * ph) + .2 * np.sin(5.02 * ph)) * (.6 + .4 * np.sin(2 * np.pi * .7 * s) ** 2)
    x += .25 * band(rng.normal(0, 1, n), 200, 900) * np.clip(np.sin(2 * np.pi * .23 * s), 0, 1)
    save("deep", room(rng, x * np.clip(s / .8, 0, 1) * np.clip((7 - s) / 1.6, 0, 1), 5, .9, 50, 1500))


def beam():
    """A great lamp being struck, and starting to turn."""
    rng = np.random.default_rng(71)
    n = int(3.4 * SR)
    s = np.arange(n) / SR
    x = np.zeros(n)
    for f, d, g in ((523, 1.1, .5), (784, 1.5, .34), (1318, 2.2, .2), (2093, 3, .1)):
        x += np.sin(2 * np.pi * f * (1 + .002 * np.sin(2 * np.pi * 3 * s)) * s) * np.exp(-s * d) * g * np.clip(s / .3, 0, 1)
    ph = 2 * np.pi * np.cumsum(np.interp(s, (0, 1.2, 3.4), (30, 55, 50))) / SR
    x += .7 * np.sign(np.sin(ph)) * .3 * np.clip(s / 1, 0, 1) + .12 * band(rng.normal(0, 1, n), 60, 400)
    save("beam", room(rng, x * np.clip((3.4 - s) / .8, 0, 1), 2, .5, 60, 5000))


def whorl():
    """Water, going round and going down."""
    rng = np.random.default_rng(81)
    n = int(6 * SR)
    s = np.arange(n) / SR
    x = band(rng.normal(0, 1, n), 120, 900) * (.6 + .4 * np.sin(2 * np.pi * s / 1.5)) + .4 * band(rng.normal(0, 1, n), 1200, 4200) * (.5 + .5 * np.sin(2 * np.pi * s / 1.5 + 1)) ** 2
    for _ in range(26):                                      # swallowing
        a, f = rng.uniform(.2, 5.4), rng.uniform(90, 260)
        k = int(.22 * SR)
        q = np.arange(k) / SR
        i = int(a * SR)
        x[i:i + k] += .16 * np.sin(2 * np.pi * (f * q + f * 2.2 * q * q)) * np.exp(-q * 14) * np.abs(x).max()
    save("whorl", x * np.clip(s / .5, 0, 1) * np.clip((6 - s) / .5, 0, 1))


def click(rng, f, dur, gain):
    """Metal or stone on the same: a knock with a few partials."""
    t = np.arange(int(dur * SR)) / SR
    x = sum(g * np.sin(2 * np.pi * f * k * t + k) * np.exp(-t * (18 + 14 * k)) for k, g in ((1, 1), (2.76, .6), (5.4, .35), (8.9, .2)))
    return gain * (x + band(rng.normal(0, 1, len(t)), 800, 6000) * np.exp(-t * 90) * 1.2)


def creak(rng, dur, f0, f1):
    """A dry hinge: it sticks and slips, faster and faster."""
    n = int(dur * SR)
    t = np.arange(n) / SR
    k = t / dur
    rate = f0 + (f1 - f0) * k + 9 * np.sin(2 * np.pi * 2.3 * t) + 5 * band(rng.normal(0, 1, n), 1, 12)
    slips = np.diff(np.floor(np.cumsum(rate) / SR), prepend=0) > 0
    x = np.zeros(n)
    for a in np.where(slips)[0]:
        put(x, a / SR, click(rng, 310 + 240 * a / n + rng.uniform(-25, 25), .06, rng.uniform(.5, 1)))
    return band(x, 180, 3800) * np.minimum(1, t * 25) * np.minimum(1, (dur - t) * 12)


def chest():
    """The latch, the hinges, and the lid falling back."""
    rng = np.random.default_rng(61)
    x = np.zeros(int(1.5 * SR))
    put(x, .01, click(rng, 1150, .12, .7))
    put(x, .07, click(rng, 620, .2, .9))
    c = creak(rng, .62, 26, 58)
    put(x, .14, c / np.abs(c).max() * .8)
    put(x, .78, thud(72, .4, 1.0))
    put(x, .78, click(rng, 240, .25, .6))
    save("chest", room(rng, x, .5, .25))


def coins():
    rng = np.random.default_rng(62)
    x = np.zeros(int(.9 * SR))
    for i in range(11):
        put(x, .02 + i * .045 + rng.uniform(0, .03), click(rng, rng.uniform(2100, 3900), .3, rng.uniform(.25, .8)))
    save("coins", room(rng, x, .4, .2, 600, 6000))


def tread():
    """A flagstone that gives: stone on stone, and something let go under it."""
    rng = np.random.default_rng(63)
    x = np.zeros(int(.6 * SR))
    n = int(.12 * SR)
    put(x, 0, band(rng.normal(0, 1, n), 200, 1800) * np.hanning(n) * 1.6)
    put(x, .1, click(rng, 190, .2, 1.0))
    put(x, .19, click(rng, 880, .15, .5))
    save("tread", room(rng, x, .5, .3))


def boulder():
    """Three and a half seconds of a very big stone on its way."""
    rng = np.random.default_rng(64)
    n = int(3.5 * SR)
    t = np.arange(n) / SR
    x = band(rng.normal(0, 1, n), 28, 220)
    x = x / np.abs(x).max() * (.6 + .4 * np.sin(2 * np.pi * 2.1 * t) ** 2)
    for i in range(24):
        put(x, .05 + i * .14 + rng.uniform(0, .06), thud(rng.uniform(38, 64), .3, rng.uniform(.3, .7)))
        put(x, .05 + i * .14, click(rng, rng.uniform(120, 260), .1, .15))
    save("boulder", x * np.minimum(1, t * 6) * np.minimum(1, (3.5 - t) * 2))


def hiss():
    rng = np.random.default_rng(65)
    n = int(2.4 * SR)
    t = np.arange(n) / SR
    save("hiss", band(rng.normal(0, 1, n), 1800, 8000) * np.minimum(1, t * 14) * np.exp(-1.3 * t) * np.minimum(1, (2.4 - t) * 4))


def rubble():
    """The roof lets go of a little, then of the rest."""
    rng = np.random.default_rng(66)
    x = np.zeros(int(2.0 * SR))
    for i in range(46):
        at = rng.uniform(0, 1.5) ** 1.2
        put(x, at, click(rng, rng.uniform(140, 900), .12, rng.uniform(.1, .45)))
    n = int(1.6 * SR)
    put(x, 0, band(rng.normal(0, 1, n), 60, 900) * np.hanning(n) * .5)
    save("rubble", room(rng, x, .8, .3))


def traps():
    chest(), coins(), tread(), boulder(), hiss(), rubble()


def main():
    if sys.argv[1:] == ["traps"]:
        os.makedirs(OUT, exist_ok=True)
        traps()
        return
    if sys.argv[1:] == ["far"]:
        os.makedirs(OUT, exist_ok=True)
        horn("horn", 51, 4.2, 82, .7), deep(), beam(), whorl()
        return
    os.makedirs(OUT, exist_ok=True)
    heartbeat()
    nemesis()
    bell()
    bleat("bleat", 5, 2.2, 92, .5, 4)
    bleat("lamb", 8, .75, 236, .3, 2)
    horn("horn", 51, 4.2, 82, .7), deep(), beam(), whorl()
    traps()
    for i, (line, slower) in enumerate((("w_help", 1.5), ("m_letdie", 1.7), ("w_skin", 1.6), ("m_killme", 1.8))):
        rng = np.random.default_rng(900 + i)
        n = int(5.5 * SR)
        x = np.zeros(n)
        for k, (at, dur, gain) in enumerate(((0.0, 2.6, 0.5), (1.1, 3.2, 1.0), (2.6, 2.6, 0.6))):
            w = whisper(rng, dur)
            a = int(at * SR)
            x[a:a + len(w)] += w[:n - a] * gain
        v = band(said(line, slower), 250, 2400)
        v = v / np.abs(v).max() * 0.35
        a = int(1.4 * SR)
        v = v[:n - a]
        x[a:a + len(v)] += v
        t = np.arange(int(2.2 * SR)) / SR                       # a long stone room
        ir = band(rng.normal(0, 1, len(t)) * np.exp(-3.2 * t), 200, 4200)
        ir /= np.sqrt((ir ** 2).sum())
        m = n + len(t)
        x = np.fft.irfft(np.fft.rfft(x, m) * (1 + 0.8 * np.fft.rfft(ir, m)), m)
        x *= np.minimum(1, (m - np.arange(m)) / SR)
        x = x / np.abs(x).max() * 0.8
        path = os.path.join(OUT, f"whisper{i + 1}.ogg")
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
                        "-c:a", "libvorbis", "-q:a", "2", path], input=(x * 32000).astype("<i2").tobytes(), check=True)
        print("wrote", path)


if __name__ == "__main__":
    main()
