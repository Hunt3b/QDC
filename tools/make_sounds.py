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

from make_music import SR, band, jingle, monk, said, whisper, whistled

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


def modes(rng, x, partials):
    """What a hollow wooden thing makes of a noise: a few fixed, short-lived notes of its own."""
    n = len(x) + int(.35 * SR)
    t = np.arange(int(.35 * SR)) / SR
    ir = np.zeros(len(t))
    for f, g, d in partials:
        ir += g * np.sin(2 * np.pi * f * t + rng.uniform(0, 6)) * np.exp(-d * t)
    ir[0] += .5
    return np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)


LID = ((168, .25, 38), (263, .4, 44), (417, .7, 52), (655, .9, 60), (940, 1, 75), (1390, 1, 95), (1930, .85, 120), (2780, .6, 160))


def creak(rng, pulls):
    """A rusted hinge pulled round by hand. It holds, gives, and holds again: a groan is
    those little slips coming faster than you can count. Nothing in it has a pitch of its
    own; the wood it is screwed to does the singing.
    pulls: (when, how long, slips a second at the start, the middle and the end, how loud)"""
    dur = max(at + d for at, d, *_ in pulls) + .1
    x = np.zeros(int(dur * SR))
    for at, d, r0, r1, r2, loud in pulls:
        t, p, wander = 0.0, 0.0, 0.0
        while t < d:
            k = t / d
            rate = r0 + (r1 - r0) * min(1, k * 2) + (r2 - r1) * max(0, k * 2 - 1)
            wander = wander * .93 + rng.normal(0, .035)
            gap = 1 / (rate * (1 + wander)) * rng.uniform(.93, 1.07)
            if rng.random() < .035:
                gap *= rng.uniform(1.8, 4)                      # it catches
            hit = loud * min(1, k * 9) * min(1, (1 - k) * 5) * rng.uniform(.55, 1)
            m = int(rng.uniform(.0012, .003) * SR)
            put(x, at + t, hit * rng.normal(0, 1, m) * np.linspace(1, 0, m) ** 2 + hit * np.hanning(m) * 1.4)
            t += gap
    scrape = band(rng.normal(0, 1, len(x)), 900, 5200)          # rust, under all of it
    env = np.convolve(np.abs(x), np.hanning(int(.03 * SR)), "same")
    return x + scrape * env / (env.max() + 1e-9) * .10


def knock(rng, dur, lo, hi, fall, gain):
    """Wood on wood, or iron on wood: no note, only weight."""
    t = np.arange(int(dur * SR)) / SR
    x = band(rng.normal(0, 1, len(t)), lo, hi) * np.exp(-fall * t)
    return gain * x / np.abs(x).max()


def chest():
    """The hasp lifted, a long groan out of the hinges, and the lid falling back."""
    rng = np.random.default_rng(618)
    x = np.zeros(int(1.7 * SR))
    for at, g in ((.0, .35), (.045, .22), (.11, .5)):                       # iron, dull and loose
        put(x, at, knock(rng, .09, 500, 2600, 70, g))
    c = modes(rng, creak(rng, ((.0, .17, 34, 60, 44, .5), (.21, .52, 40, 132, 84, 1), (.76, .26, 74, 52, 21, .75))), LID)
    put(x, .17, band(c, 110, 4200) / np.abs(c).max() * .85)
    lid = modes(rng, knock(rng, .16, 40, 420, 30, 1.0), LID[:4])
    put(x, 1.16, lid / np.abs(lid).max() * .55)
    put(x, 1.16, thud(52, .35, .5))
    put(x, 1.18, knock(rng, .12, 300, 1500, 55, .22))
    put(x, 1.29, knock(rng, .08, 200, 900, 60, .12))                       # and it settles
    save("chest", room(rng, x, .7, .3, 120, 2600))


def coins():
    """A handful of old coins let fall in a wooden box: a dull chinking, no bells."""
    rng = np.random.default_rng(62)
    x = np.zeros(int(.8 * SR))
    for i in range(16):
        at = .02 + .5 * (i / 16) ** 1.3 + rng.uniform(0, .03)
        t = np.arange(int(.09 * SR)) / SR
        ring = sum(rng.uniform(.3, 1) * np.sin(2 * np.pi * f * rng.uniform(.96, 1.04) * t + rng.uniform(0, 6)) for f in (2350, 3620, 4870, 6130))
        put(x, at, (ring * .22 * np.exp(-60 * t) + band(rng.normal(0, 1, len(t)), 1800, 7000) * np.exp(-95 * t)) * rng.uniform(.25, .8))
        put(x, at, knock(rng, .06, 180, 700, 80, rng.uniform(.1, .3)))
    save("coins", room(rng, x, .4, .25, 300, 4000))


def pot():
    """A clay pot: one dull crack, and then all of it on the floor."""
    rng = np.random.default_rng(1986)
    x = np.zeros(int(.9 * SR))
    put(x, 0, knock(rng, .12, 250, 2400, 45, 1.0))
    put(x, 0, thud(120, .12, .4))
    for i in range(22):
        at, dur = .015 + .42 * (i / 22) ** 1.7 + rng.uniform(0, .02), .07
        t = np.arange(int(dur * SR)) / SR
        f = rng.uniform(900, 3400)
        ring = sum(g * np.sin(2 * np.pi * f * k * t + k) for k, g in ((1, 1), (1.83, .6), (2.71, .4)))
        put(x, at, (ring * .3 * np.exp(-70 * t) + band(rng.normal(0, 1, len(t)), 900, 5200) * np.exp(-90 * t)) * rng.uniform(.2, .7) * (1 - i / 34))
    save("pot", room(rng, x, .3, .2, 250, 4200))


def bow(name, seed, heavy, iron):
    """An arrow let go: the catch, the string slapping home, the limbs shaking, and the
    shaft hissing away. iron: a crossbow of the marines' own making, more lever than string."""
    rng = np.random.default_rng(seed)
    x = np.zeros(int(.6 * SR))
    put(x, 0, knock(rng, .03, 900, 3800, 160, .30 + .3 * iron))                      # the catch
    at = .010
    t = np.arange(int(.30 * SR)) / SR
    f = (88 if heavy else 112) * rng.uniform(.96, 1.04)
    # A slack string: it drops as it settles, and it is mostly slap
    ph = 2 * np.pi * (f * t + f * .5 * (1 - np.exp(-40 * t)) / 40)
    string = sum(g * np.sin(k * ph + k) * np.exp(-t * (20 + 9 * k)) for k, g in ((1, 1), (2, .8), (3, .55), (4, .35), (6, .2)))
    put(x, at, string * (.62 - .25 * iron))
    put(x, at, knock(rng, .05, 250, 1500, 75, .85))
    put(x, at + .012, modes(rng, knock(rng, .02, 150, 900, 120, .2), LID[:4])[:int(.16 * SR)] * .22)
    n = int((.30 if heavy else .22) * SR)                                             # the shaft in the air
    k = np.arange(n) / n
    hiss = band(rng.normal(0, 1, n), 1900, 6500) * (1 - k) + band(rng.normal(0, 1, n), 700, 2400) * k
    hiss *= np.minimum(1, k * 9) * (1 - k) ** 2.2
    put(x, at + .008, hiss / np.abs(hiss).max() * (.55 - .15 * iron))
    if iron:
        put(x, .055, knock(rng, .06, 400, 2200, 70, .28))                             # the lever
    x = room(rng, x, .35, .12, 200, 3000)
    save(name, x * np.minimum(1, (len(x) - np.arange(len(x))) / (.05 * SR)))


def bows():
    for i in range(3):
        bow(f"bow{i + 1}", 700 + i, False, 0)
    bow("bowheavy", 711, True, 0)
    bow("crossbow", 712, True, 1)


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


def hawking():
    """A whistle, and the bell on something's foot."""
    rng = np.random.default_rng(71)
    x = np.zeros(int(3.2 * SR))
    put(x, .05, whistled(rng))
    save("whistle", room(rng, x, 1.6, .5))
    x = np.zeros(int(1.6 * SR))
    put(x, 0, jingle(rng, 1.4))
    save("jess", room(rng, x, .6, .25))


def beast(rng, dur, pitch, rough, breathy, vowel):
    """A throat: a rasping pulse whose pitch follows `pitch`, through a mouth that opens and shuts.
    pitch and vowel are lists of (when 0..1, Hz)."""
    n = int(dur * SR)
    t = np.linspace(0, 1, n)
    f = np.interp(t, [a for a, _ in pitch], [b for _, b in pitch])
    wob = np.convolve(rng.normal(0, 1, n), np.ones(900) / 900, "same")
    f = f * (1 + rough * 6 * wob / (np.abs(wob).max() + 1e-9) * .16)
    ph = np.cumsum(f) / SR
    saw = 2 * (ph % 1) - 1
    sub = 2 * ((ph / 2) % 1) - 1
    growl = 1 + rough * np.sin(2 * np.pi * np.cumsum(f * .27) / SR)
    src = np.tanh((saw + .8 * sub) * growl * 1.6) + breathy * rng.normal(0, 1, n)
    out = np.zeros(n)
    hop = 1024
    win = np.hanning(hop * 2)
    fr = np.fft.rfftfreq(hop * 2, 1 / SR)
    src = np.concatenate([src, np.zeros(hop * 2)])
    out = np.zeros(n + hop * 2)
    for a in range(0, n, hop):
        k = min(1, a / n)
        f1 = np.interp(k, [q for q, _ in vowel], [q for _, q in vowel])
        g = np.exp(-((fr - f1) / (f1 * .38)) ** 2) + .6 * np.exp(-((fr - f1 * 2.3) / (f1 * .5)) ** 2) + .25 * np.exp(-((fr - f1 * 4.1) / (f1 * .9)) ** 2) + .02
        out[a:a + hop * 2] += np.fft.irfft(np.fft.rfft(src[a:a + hop * 2] * win) * g, hop * 2)
    return out[:n]


def shape(n, up, down):
    s = np.arange(n) / SR
    return np.clip(s / up, 0, 1) * np.clip((n / SR - s) / down, 0, 1)


def ice(rng, dur, big):
    """Something that has been frozen a long time gives way."""
    x = np.zeros(int(dur * SR))
    for i in range(int(26 * big)):
        at = rng.uniform(0, dur * .55) ** 1.4
        put(x, at, click(rng, rng.uniform(900, 5200), .09, rng.uniform(.15, .7)))
    for i in range(int(3 * big)):
        put(x, rng.uniform(0, .25), click(rng, rng.uniform(180, 420), .3, .9))
    return x


def country():
    """The mountain and the burnt march: yetis, the dragon, ice, wind, oil."""
    rng = np.random.default_rng(81)
    x = beast(rng, 1.9, [(0, 95), (.25, 150), (.7, 120), (1, 62)], .8, .35, [(0, 380), (.3, 760), (1, 330)])
    save("yeti", room(rng, x * shape(len(x), .06, .8), 1.5, .45, 80, 3000))
    x = beast(rng, .7, [(0, 210), (.4, 170), (1, 90)], .9, .4, [(0, 820), (1, 420)])
    save("yetihurt", room(rng, x * shape(len(x), .02, .4), .7, .25, 100, 3000))
    x = beast(rng, 2.4, [(0, 120), (.2, 96), (1, 38)], 1, .5, [(0, 700), (1, 210)])
    save("yetidie", room(rng, x * shape(len(x), .03, 1.6), 1.6, .4, 70, 2600))
    # Small and shrill, and there are always more of them
    x = beast(rng, .8, [(0, 330), (.3, 520), (1, 260)], .6, .3, [(0, 900), (.4, 1500), (1, 800)])
    save("whelp", room(rng, x * shape(len(x), .03, .4), .8, .25, 200, 4500))
    # The dragon: two throats, one a good deal further down than the other
    a = beast(rng, 4.2, [(0, 70), (.12, 150), (.5, 118), (1, 40)], .9, .5, [(0, 300), (.2, 900), (.7, 640), (1, 240)])
    b = beast(rng, 4.2, [(0, 38), (.2, 62), (1, 28)], 1, .3, [(0, 160), (.3, 320), (1, 130)])
    x = (a / np.abs(a).max() + .8 * b / np.abs(b).max()) * shape(len(a), .12, 2.0)
    save("roar", room(rng, np.tanh(x * 1.5), 3.6, .7, 50, 2400))
    x = beast(rng, 1.1, [(0, 130), (.3, 170), (1, 60)], 1, .5, [(0, 700), (1, 300)])
    save("roarhurt", room(rng, x * shape(len(x), .03, .6), 1.6, .45, 60, 2600))
    n = int(3.0 * SR)
    t = np.arange(n) / SR
    y = rng.normal(0, 1, n)
    x = band(y, 60, 700) * 1.2 + band(y, 700, 5200) * (.45 + .25 * np.sin(2 * np.pi * 13 * t + 3 * np.sin(9 * t)))
    save("breath", x * shape(n, .12, .9))
    n = int(.62 * SR)
    t = np.arange(n) / SR
    x = band(rng.normal(0, 1, n), 50, 520) * np.sin(np.pi * np.clip(t / .42, 0, 1)) ** 2
    put(x, .08, thud(46, .4, 1.2 * np.abs(x).max()))
    save("wing", x * shape(n, .02, .2))
    save("icecrack", room(rng, ice(rng, 1.0, .7), .9, .35, 200, 6000))
    save("icebreak", room(rng, ice(rng, 1.7, 2.4), 1.4, .45, 150, 7000))
    n = int(5.5 * SR)
    t = np.arange(n) / SR
    y = rng.normal(0, 1, n)
    x = band(y, 180, 700) * (1 + .5 * np.sin(2.1 * t)) + band(y, 700, 1500) * (.4 + .4 * np.sin(1.3 * t + 1))
    save("gust", x * np.sin(np.pi * t / 5.5) ** 1.2)
    # Hot oil: it bubbles, then it is out
    x = np.zeros(int(2.2 * SR))
    for i in range(44):
        q = np.arange(int(.09 * SR)) / SR
        f0 = rng.uniform(160, 420)
        put(x, rng.uniform(0, 1.9), rng.uniform(.2, .6) * np.sin(2 * np.pi * (f0 * q + f0 * 3 * q * q)) * np.sin(np.pi * q / .09) ** 2)
    n = len(x)
    x += band(rng.normal(0, 1, n), 1500, 7000) * .25 * shape(n, .5, .9)
    save("oil", room(rng, x, .5, .25))


def mine():
    """Dwarves: broad throats, a long way down, and one of them has a crown."""
    rng = np.random.default_rng(140)
    x = beast(rng, .75, [(0, 118), (.25, 150), (.6, 126), (1, 84)], .45, .12, [(0, 420), (.2, 720), (.55, 520), (1, 340)])
    save("dwarf1", room(rng, x * shape(len(x), .02, .25), .7, .22, 90, 3600))
    x = beast(rng, .34, [(0, 170), (1, 104)], .6, .2, [(0, 700), (1, 420)])
    save("dwarf2", room(rng, x * shape(len(x), .01, .2), .5, .18, 100, 3600))
    x = beast(rng, 1.2, [(0, 150), (.2, 122), (1, 58)], .7, .3, [(0, 680), (.5, 420), (1, 260)])
    save("dwarf3", room(rng, x * shape(len(x), .02, .7), .9, .25, 80, 3200))
    x = beast(rng, 2.1, [(0, 72), (.18, 104), (.45, 84), (.6, 98), (1, 50)], .5, .15, [(0, 340), (.2, 640), (.45, 420), (.65, 600), (1, 260)])
    save("king1", room(rng, np.tanh(x / np.abs(x).max() * 1.6) * shape(len(x), .05, .8), 2.4, .5, 60, 2800))
    x = beast(rng, .9, [(0, 112), (.3, 128), (1, 58)], .7, .3, [(0, 640), (1, 320)])
    save("king2", room(rng, x * shape(len(x), .02, .5), 1.4, .4, 60, 2800))
    x = beast(rng, 2.8, [(0, 100), (.3, 82), (1, 32)], .9, .4, [(0, 600), (.6, 360), (1, 190)])
    c = modes(rng, creak(rng, ((.0, .5, 9, 24, 14, .8), (.62, .9, 12, 30, 8, 1), (1.7, .4, 16, 9, 6, .6))), tuple((f * .42, g, d * .6) for f, g, d in LID))      # a hull, taking the weight
    save("creak", room(rng, band(c, 60, 2200), 1.6, .4, 60, 2400))
    save("king3", room(rng, x * shape(len(x), .04, 1.8), 2.6, .5, 50, 2600))


def storm():
    """Rain on stone, to be started every four seconds (it swells and fades over eight), a clap of
    thunder close by, and one that only rolls."""
    rng = np.random.default_rng(77)
    n = 8 * SR
    t = np.arange(n) / SR
    x = band(rng.normal(0, 1, n), 500, 6500) * .5 + band(rng.normal(0, 1, n), 120, 500) * .5
    for _ in range(900):                                    # drops near enough to tell apart
        d = np.arange(int(.03 * SR)) / SR
        put(x, rng.uniform(0, 7.9), np.sin(2 * np.pi * rng.uniform(900, 3200) * d) * np.exp(-160 * d) * rng.uniform(.1, .6))
    save("rain", x * np.sin(np.pi * t / 8) ** 2)
    for name, dur, near in (("thunder1", 5.5, 1), ("thunder2", 6.5, 0)):
        n = int(dur * SR)
        t = np.arange(n) / SR
        x = np.zeros(n)
        for k in range(16):                                 # it comes from all along the bolt
            at = 0 if not k else rng.uniform(.05, dur * .55)
            m = n - int(at * SR)
            u = np.arange(m) / SR
            put(x, at, band(rng.normal(0, 1, m), 28, 170) * np.minimum(1, u * (40 if near else 5)) * np.exp(-u * 1.6) * rng.uniform(.4, 1) * (1 - at / dur))
        if near:
            for at in (0, .05, .13, .21):
                m = int(.5 * SR)
                u = np.arange(m) / SR
                put(x, at, band(rng.normal(0, 1, m), 200, 5000) * np.exp(-u * 14) * rng.uniform(.5, 1))
        save(name, np.tanh(x / np.abs(x).max() * 1.8) * np.minimum(1, (dur - t) * 1.5))


def legend():
    """A legendary falls: the floor is struck, light goes up out of it, and bells and voices
    stay behind in D, open and bright."""
    rng = np.random.default_rng(1217)
    n = int(4.2 * SR)
    s = np.arange(n) / SR
    x = np.zeros(n)
    put(x, 0, thud(41, 1.1, 1.5))                                          # the blow
    put(x, 0, knock(rng, .3, 60, 900, 16, .7))
    m = int(.9 * SR)                                                       # and the light going up
    q = np.arange(m) / SR
    air = sum(band(rng.normal(0, 1, m), f, f * 1.9) * np.exp(-((q - at) / .13) ** 2) for f, at in ((300, .07), (800, .17), (2000, .29), (4600, .42)))
    put(x, 0, air / np.abs(air).max() * .55)
    for at, f, g in ((.03, 293.66, .62), (.13, 440, .5), (.23, 587.33, .5), (.33, 739.99, .46), (.45, 880, .42), (.6, 1174.66, .4)):
        t = np.arange(int(3.4 * SR)) / SR                                  # bells, climbing with it
        ring = sum(a * np.sin(2 * np.pi * f * k * (1 + det) * t + k) * np.exp(-d * t)
                   for k, a, d in ((1, 1, 1.3), (2, .5, 2), (2.76, .3, 3.2), (4.07, .16, 5), (5.4, .1, 8)) for det in (-.0009, .0011))
        put(x, at, ring * .5 * g * np.minimum(1, t * 900))
    v = sum(g * monk(k, 3.2, rng, "a") for k, g in ((50, 1), (57, .8), (62, .8), (66, .5), (69, .45)))
    put(x, .12, v / np.abs(v).max() * .5)
    x = room(rng, x * np.clip((4.2 - s) / 1.4, 0, 1), 2.4, .5, 120, 6500)
    save("legend", np.tanh(x / np.abs(x).max() * 1.7) * np.clip((len(x) - np.arange(len(x))) / (1.2 * SR), 0, 1))


def main():
    if sys.argv[1:] == ["legend"]:
        legend()
        return
    if sys.argv[1:] == ["mine"]:
        os.makedirs(OUT, exist_ok=True)
        mine()
        return
    if sys.argv[1:] == ["country"]:
        os.makedirs(OUT, exist_ok=True)
        country()
        return
    if sys.argv[1:] == ["hawking"]:
        os.makedirs(OUT, exist_ok=True)
        hawking()
        return
    if sys.argv[1:] == ["traps"]:
        os.makedirs(OUT, exist_ok=True)
        traps()
        return
    if sys.argv[1:] == ["pot"]:
        pot()
        return
    if sys.argv[1:] == ["bows"]:
        bows()
        return
    if sys.argv[1:] == ["far"]:
        os.makedirs(OUT, exist_ok=True)
        horn("horn", 51, 4.2, 82, .7), deep(), beam(), whorl()
        return
    os.makedirs(OUT, exist_ok=True)
    pot()
    heartbeat()
    nemesis()
    bell()
    bleat("bleat", 5, 2.2, 92, .5, 4)
    bleat("lamb", 8, .75, 236, .3, 2)
    horn("horn", 51, 4.2, 82, .7), deep(), beam(), whorl()
    traps(), bows(), hawking(), legend()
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
