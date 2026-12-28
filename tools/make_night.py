#!/usr/bin/env python3
"""What you hear on the title screen, written to qdc/sound/title: the swamp at night
(night, 26 seconds, faded at both ends so that one can be laid over the next), frogs,
an owl, something going into the water, Joss's chair, and a stone on an axe.
Names as arguments make only those. The guitar is in tools/make_music.py (qdc_title)."""
import os
import sys

import numpy as np

import make_sounds
from make_music import SR, band
from make_sounds import creak, knock, modes, put, room, save

make_sounds.OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "sound", "title")
TAU = 2 * np.pi


def secs(d):
    return np.arange(int(d * SR)) / SR


def cricket(rng, f, dur, rate, pulses):
    """Chirps of a few pulses each, from one leg that is never quite in tune with itself."""
    x = np.zeros(int(dur * SR))
    at = rng.uniform(0, 1 / rate)
    while at < dur - .2:
        for k in range(pulses):
            t = secs(.016)
            put(x, at + k * .026, np.sin(TAU * f * (1 + .004 * k) * t + rng.uniform(0, 6)) * np.sin(np.pi * t / .016) ** 2 * rng.uniform(.8, 1))
        at += (1 + rng.normal(0, .05)) / rate
    return x


def croak(rng, f, dur, rate, shape):
    """A throat like a leather bag: slow pulses, and the bag's own notes."""
    n = int(dur * SR); x = np.zeros(n); at = 0.0
    while at < dur - .02:
        k = at / dur
        put(x, at, np.hanning(int(.004 * SR)) * np.sin(np.pi * min(1, k * 1.1 + .06)) ** .6 * rng.uniform(.85, 1.1))
        at += 1 / (rate * (1 + .12 * np.sin(np.pi * k)) * (1 + rng.normal(0, .02)))
    x += band(rng.normal(0, 1, n), 200, 1500) * np.convolve(x, np.ones(200) / 200, "same") * .15
    t = secs(.12); ir = np.zeros(len(t))
    for m, g, d in shape:
        ir += g * np.sin(TAU * f * m * t) * np.exp(-d * t)
    m = n + len(ir)
    return np.fft.irfft(np.fft.rfft(x, m) * np.fft.rfft(ir, m), m)


def bull(rng, f=98):
    return croak(rng, f, rng.uniform(.65, .9), f * .5, ((1, .5, 26), (2.02, 1, 30), (4.1, .55, 45), (6.3, .3, 60), (11, .10, 80)))


def tree_frog(rng, f=640):
    return croak(rng, f, rng.uniform(.22, .32), 74, ((1, 1, 60), (2.03, .8, 70), (3.6, .25, 90)))


def night():
    rng = np.random.default_rng(9)
    d = 26.0; n = int(d * SR); t = secs(d); x = np.zeros(n)
    for f, rate, pulses, g in ((4350, 2.3, 3, .17), (4720, 1.9, 4, .11), (3980, 2.7, 3, .07), (5300, 3.4, 2, .045)):
        x += cricket(rng, f, d, rate, pulses) * g * (.65 + .35 * np.sin(TAU * t / 13 * rng.integers(1, 3) + rng.uniform(0, 6)))
    # so many, so far away, that there's no telling them apart
    x += band(rng.normal(0, 1, n), 3700, 5600) * (.75 + .25 * np.sin(TAU * 17 * t)) * .030
    far = np.zeros(n)
    for _ in range(46):
        put(far, rng.uniform(0, d - .5), tree_frog(rng, rng.choice([520, 570, 690, 760])) * rng.uniform(.10, .45))
    for _ in range(5):
        put(far, rng.uniform(1, d - 2), bull(rng, rng.choice([88, 104])) * .06)
    x += band(room(rng, far, 1.6, .9)[:n], 120, 1700) * .07
    x += band(rng.normal(0, 1, n), 120, 480) * (.6 + .4 * np.sin(TAU * t / 13 + 1)) * .020                 # air in the moss
    lap = np.zeros(n)                                                                                       # water, against the posts
    for _ in range(20):
        s = secs(rng.uniform(.25, .5)); f = rng.uniform(260, 520)
        put(lap, rng.uniform(0, d - 1), np.sin(TAU * (f * s + 180 * s * s)) * np.sin(np.pi * s / s[-1]) ** 2 * rng.uniform(.3, 1))
    x += lap * .022
    k = 2.0
    save("night", x * np.sqrt(np.clip(t / k, 0, 1) * np.clip((d - t) / k, 0, 1)))


def frogs():
    for i, f in enumerate((92, 108)):
        rng = np.random.default_rng(60 + i); x = np.zeros(int((2.6 if i else 1.2) * SR))
        for at in (0, 1.15)[:1 + i]:
            put(x, at, bull(rng, f))
        save(f"frog{i + 1}", room(rng, x, 1.0, .25, 90, 2200))
    rng = np.random.default_rng(66); x = np.zeros(int(2.4 * SR))
    for k in range(6):
        put(x, k * .36 + rng.uniform(0, .04), tree_frog(rng, 610 + 8 * k) * min(1, .4 + k * .2))
    save("frog3", room(rng, x, 1.0, .3, 200, 4000))


def owl():
    rng = np.random.default_rng(12); x = np.zeros(int(4.2 * SR))
    # who cooks for you: a barred owl, a long way back
    for at, d, f, down in ((0, .22, 300, 0), (.34, .22, 305, 0), (.72, .3, 320, 10), (1.2, .85, 312, 70)):
        t = secs(d); e = np.sin(np.pi * np.clip(t / d, 0, 1)) ** .7
        ph = TAU * np.cumsum(f + 14 * np.sin(np.pi * t / d) - down * (t / d) ** 3) / SR
        put(x, at, (np.sin(ph) + .16 * np.sin(2 * ph) + .06 * np.sin(3 * ph)) * e + band(rng.normal(0, 1, len(t)), 250, 900) * e * .05)
    save("owl", band(room(rng, x, 2.6, .8, 150, 1800), 180, 1500))


def water():
    for i, (big, seed) in enumerate(((.5, 3), (1, 4), (2.2, 5))):
        rng = np.random.default_rng(seed); x = np.zeros(int((1.2 + big * .8) * SR))
        t = secs(.10 + .06 * big)                                   # going in
        put(x, .01, band(rng.normal(0, 1, len(t)), 250, 3800 / big ** .5) * np.exp(-t * 34 / big) * .5)
        for k in range(int(5 + 9 * big)):                            # and the air that comes back up
            s = secs(rng.uniform(.03, .08) * (.6 + big * .5)); f = rng.uniform(380, 1100) / big ** .6
            put(x, .03 + rng.exponential(.13 * big), np.sin(TAU * (f * s + f * 3.2 * s * s)) * np.sin(np.pi * s / s[-1]) * np.exp(-s * 12) * rng.uniform(.25, 1))
        save(f"plop{i + 1}", room(rng, x, 1.1, .2, 150, 3500))


def chair():
    """Back, and forward: old joints, and the runners finding the boards."""
    wood = ((190, 1, 30), (310, .8, 40), (520, .6, 55), (880, .3, 80), (1500, .15, 110))
    for i in (0, 1):
        rng = np.random.default_rng(30 + i)
        pulls = ((.05, .55, 34, 62, 28, .5), (.75, .28, 26, 40, 22, .3)) if i == 0 else ((.0, .42, 26, 48, 30, .4), (.55, .5, 40, 30, 20, .28))
        x = modes(rng, creak(rng, pulls), wood)
        put(x, .5, knock(rng, .2, 80, 420, 34, .22)); put(x, .62, knock(rng, .16, 90, 500, 40, .12))
        save(f"rock{i + 1}", band(x, 70, 2600))


def hone():
    """One stroke away along the edge, .8 seconds, and the little ring when it leaves."""
    for i in range(3):
        rng = np.random.default_rng(80 + i); d = .80 + .02 * i; t = secs(d); k = t / d
        e = np.sin(np.pi * np.clip(k * .95 + .03, 0, 1)) ** .8
        grit = rng.normal(0, 1, len(t)) * (1 + .7 * np.abs(band(rng.normal(0, 1, len(t)), 20, 90)))
        lo, hi = band(grit, 1700, 3600), band(grit, 3400, 8000)      # the note rises as the stone comes to the thin end
        x = np.zeros(int(2.0 * SR))
        put(x, 0, (lo * (1 - .6 * k) + hi * (.25 + .8 * k)) * e * .5)
        s = secs(1.9)
        for f, g, q in ((2130, .10, 6), (3370, .13, 7.5), (5210, .08, 10), (7440, .04, 14)):
            f *= 1 + .004 * i
            put(x, .05, np.sin(TAU * f * s + rng.uniform(0, 6)) * np.clip(s / .5, 0, 1) * np.exp(-np.clip(s - .74, 0, 9) * q) * g * .35)
        save(f"hone{i + 1}", x)


if __name__ == "__main__":
    os.makedirs(make_sounds.OUT, exist_ok=True)
    for f in (night, frogs, owl, water, chair, hone):
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
