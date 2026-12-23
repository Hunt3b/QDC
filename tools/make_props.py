#!/usr/bin/env python3
"""Build everything that stands about in the levels: chests, the working parts
of traps, and what has been done to people.

    python3 tools/make_props.py                 all of them, into qdc/progs
    python3 tools/make_props.py -p out.png qdc_cross qdc_hung     some, and a picture

These stand on the floor at z = 0 and face +x. A model with m.loop set moves by
itself. src/ssqc/decor.qc says which level gets which.
"""
import math
import os
import sys

import numpy as np

import make_models as mm
from make_models import CELL, W, body, curl, tentacle
from mdl import Model, hexc, rot

MODELS = {}


def model(fn):
    MODELS[fn.__name__] = fn
    return fn


RAW = ["#160304", "#4a0a0a", "#8a1814", "#b8402e", "#ecc09c"]     # no skin on it
BONE = ["#3a2e20", "#83714f", "#c2ae86", "#ece0c0"]
HIDE = ["#24130f", "#543429", "#86604c", "#b08c70"]
IRON = ["#0e0d0d", "#2a2725", "#4a4541", "#746c64"]
PLANK = ["#160d07", "#382414", "#5c3f24", "#7e5c38"]


def stuff(m, *names):
    """The usual materials, by name."""
    kinds = dict(raw=("muscle", RAW, 11), bone=("plain", BONE, 12), hide=("flesh", HIDE, 13), iron=("metal", IRON, 14), plank=("bark", PLANK, 15),
                 gore=("flesh", ["#180203", "#440607", "#74090a", "#a41612"], 16), black=("plain", ["#020102", "#0a0607"], 17),
                 gut=("flesh", ["#2a090b", "#742420", "#b85c4c", "#e8b094"], 18), stone=("stone", ["#17171b", "#34343c", "#56565f", "#7c7c85"], 19),
                 boot=("flesh", RAW, 20), belt=("flesh", RAW[:4], 21), steel=("metal", ["#101114", "#2b2d33", "#4c4f58", "#777b86", "#b4b8c2"], 22))
    for n in names:
        kind, cols, seed = kinds[n]
        m.mat(n, kind, cols, seed)


def skullface(rgb, g):
    for x in (23, 35):
        rgb[24:32, x:x + 6] = hexc("#0a0405")
    rgb[33:37, 30:34] = hexc("#160a08")
    rgb[40:45, 23:41] = hexc("#2a1810")
    for x in range(24, 41, 3):
        rgb[40:45, x:x + 2] = hexc("#e4d6b2")


def flayed(m, bulk=.95, spill=-1, scalp=True):
    """Somebody without their skin, opened from the breastbone down. The bones
    match make_models.body(), so the same poses work. spill: which way what was
    inside hangs out of them, -1 toward the feet, 1 toward the head."""
    stuff(m, "raw", "bone", "gore", "gut", "black")
    m.mat("face", "muscle", ["#160404", "#561410", "#9a4432", "#d8b494", "#f0dcb8"], 30)
    m.mat("scalp", "bark", ["#080504", "#16100c", "#2a1e16"], 36)
    b = bulk
    m.bone("hips", "root", (0, 0, -1)); m.bone("chest", "hips", (0, 0, 4)); m.bone("head", "chest", (0, 0, 21))
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "chest", (0, y * 7.5 * b, 18)); m.bone("fore" + s, "arm" + s, (0, y * 9 * b, 9))
        m.bone("leg" + s, "hips", (0, y * 3.4, -1)); m.bone("shin" + s, "leg" + s, (0, y * 3.6, -12))
        # shoulder, upper arm, elbow, forearm, and a hand clawed open
        m.ball((0, y * 7.3 * b, 18.2), (2.5, 2.7, 2.9), "arm" + s, "raw", 6, 8)
        m.tube([(0, y * 7.4 * b, 18, 1.7), (.2, y * 8.4 * b, 14, 2.1), (0, y * 8.9 * b, 11, 1.7), (0, y * 9 * b, 8.8, 1.25)], "arm" + s, "raw", 8)
        m.tube([(0, y * 9 * b, 9.6, 1.35), (.5, y * 9.4 * b, 7, 1.85), (1, y * 9.2 * b, 3.4, 1.25), (1.4, y * 9.2 * b, .2, .8)], "fore" + s, "raw", 8)
        m.tube([(-.3, y * 9.0 * b, 8.8, .35), (.6, y * 8.6 * b, 1.2, .4)], "fore" + s, "bone", 4)
        m.ball((1.6, y * 9.2 * b, -1.0), (.8, 1.5, 1.7), "fore" + s, "raw", 4, 7)
        for k in range(4):
            q = y * 9.2 * b + (k - 1.5) * .85
            m.tube([(1.7, q, -2.0, .42), (2.6, q + (k - 1.5) * .3, -3.9, .36), (3.9, q + (k - 1.5) * .45, -4.3, .2)], "fore" + s, "raw", 4)
        # thigh, knee, calf, foot
        m.tube([(-.2, y * 2.9, 1, 3.0), (.3, y * 3.7, -4, 3.2), (.2, y * 3.7, -8.6, 2.3), (0, y * 3.6, -12.4, 1.6)], "leg" + s, "raw", 9)
        m.ball((1.1, y * 3.6, -11.8), (1.0, 1.2, 1.4), "leg" + s, "bone", 4, 6)
        m.tube([(0, y * 3.6, -11.6, 1.5), (-.8, y * 3.8, -15.2, 2.2), (-.3, y * 3.7, -19, 1.2), (0, y * 3.7, -22.6, .95)], "shin" + s, "raw", 8)
        m.tube([(1.2, y * 3.6, -12.8, .45), (.9, y * 3.6, -21.6, .4)], "shin" + s, "bone", 4)
        m.tube([(-1.2, y * 3.7, -22.8, 1.0), (1.6, y * 3.8, -22.9, 1.05), (4.6, y * 4.0, -23.5, .8)], "shin" + s, "raw", 6, flat=.8)
    # pelvis, spine showing through the belly, chest
    m.ball((-.3, 0, -.6), (3.2, 4.9, 3.0), "hips", "raw", 6, 10)
    m.tube([(-1.8, 0, 0, 2.6 * b), (-1.9, 0, 6, 2.7 * b), (-1.4, 0, 10, 3.6 * b)], "chest", "gore", 9, flat=.8, up=(1, 0, 0))
    m.tube([(-.6, 0, 9.5, 4.6 * b), (0, 0, 12, 5.8 * b), (0, 0, 16, 6.6 * b), (0, 0, 19, 5.2 * b), (0, 0, 21, 1.9)], "chest", "raw", 12, flat=.66, up=(1, 0, 0))
    m.ball((.9, 0, 9.6), (3.4, 4.2, 2.0), "chest", "black", 5, 9)
    for y in (1, -1):
        m.ball((2.6, y * 2.9, 16.4), (1.9, 3.1, 2.5), "chest", "raw", 5, 8, turn=(y * 14, 0, 0))
        m.tube([(-1.4, y * 1.5, 1, 1.0), (-.4, y * 4.1 * b, 4.5, 1.1), (-.2, y * 4.4 * b, 9.5, 1.2)], "chest", "raw", 6)                # what is left of the flanks
        for k in range(4):                                                                                       # broken ribs, prised outward
            z, r = 8.2 + k * 1.7, 4.5 + k * .35
            m.tube([(-.6, y * r * 1.0, z + 1, .5), (2.6, y * r * .98, z + .3, .5), (4.6 - k * .3, y * (r * .78 - k * .5), z - .8, .32)], "chest", "bone", 4)
    # guts
    d = spill
    m.ball((1.4, 0, 4.4), (2.8, 3.4, 3.0), "chest", "gut", 6, 9, lumps=.22, seed=2)
    for i, (y, l, out) in enumerate(((-1.7, 11, 3.6), (.2, 17, 4.4), (1.9, 8, 3.4), (1.0, 13, 5.2))):
        z0 = 4.5 if d < 0 else 6
        m.tube([(2.2, y * .6, z0, 1.0), (out + 1, y, z0 + d * 1.2, 1.15), (out + 1.1, y + .9, z0 + d * l * .4, .95), (out + .8, y - .8, z0 + d * l * .75, 1.05), (out + .6, y + .5, z0 + d * l, .6)], "chest", "gut", 6)
    # neck cords, and a head thrown open
    m.tube([(-.6, 0, 19.5, 1.7), (0, 0, 23.6, 1.6)], "head", "raw", 7)
    for y in (1, -1):
        m.tube([(1.0, y * 1.9, 20, .5), (.8, y * 1.6, 24, .5)], "head", "bone", 4)
    m.ball((-.2, 0, 27.8), (3.9, 3.2, 3.7), "head", "face", 8, 11)
    m.ball((2.0, 0, 25.9), (2.2, 2.4, 2.5), "head", "face", 6, 9)
    for y in (1, -1):
        m.ball((3.25, y * 1.25, 27.0), (.85, .85, .8), "head", "black", 5, 7)
        m.tube([(3.0, y * 2.4, 25.4, .55), (3.9, y * 1.1, 25.6, .5)], "head", "bone", 4)
    m.tube([(3.9, 0, 25.9, .5), (3.7, 0, 25.2, .55)], "head", "black", 4)
    m.ball((2.5, 0, 22.9), (1.7, 1.6, 1.9), "head", "black", 5, 8)                                                # the mouth
    m.tube([(-.2, 2.2, 23.8, .7), (2.2, 1.9, 21.4, .75), (3.7, 0, 20.7, .8), (2.2, -1.9, 21.4, .75), (-.2, -2.2, 23.8, .7)], "head", "face", 6)
    for z, r in ((24.3, 1.5), (21.6, 1.4)):
        m.tube([(2.6, r, z, .3), (3.9, r * .5, z, .32), (3.9, -r * .5, z, .32), (2.6, -r, z, .3)], "head", "bone", 4)
    if scalp:                                                                                                     # a strip they missed
        m.ball((-1.5, .9, 29.0), (3.1, 2.7, 3.0), "head", "scalp", 5, 8, lumps=.08)


def chain(m, a, b, bone="root", mat="iron", r=1.1):
    a, b = np.array(a, float), np.array(b, float)
    n = max(2, int(np.linalg.norm(b - a) / 5))
    d = (b - a) / np.linalg.norm(b - a)
    side = np.cross(d, (1.0, 0, 0) if abs(d[0]) < .8 else (0, 1.0, 0)); side /= np.linalg.norm(side)
    other = np.cross(d, side)
    for i in range(n):
        c = a + (b - a) * (i + .5) / n
        s = side if i % 2 else other
        h = np.linalg.norm(b - a) / n * .62
        m.tube([(*(c - d * h), r * .45), (*(c + s * r), r * .55), (*(c + d * h), r * .45)], bone, mat, 4)
        m.tube([(*(c - d * h), r * .45), (*(c - s * r), r * .55), (*(c + d * h), r * .45)], bone, mat, 4)


def drips(m, spots, mat="gore", bone="root"):
    for x, y, z, l in spots:
        m.tube([(x, y, z, .7), (x, y, z - l * .6, .5), (x, y, z - l, .8)], bone, mat, 4)


def puddle(m, r, mat="gore", seed=1, at=(0, 0), z=.35, k=32, spots=9):
    """A flat pool that has crept outward in fingers, and what splashed past it."""
    rng = np.random.default_rng(seed)
    ang = np.arange(k) * math.tau / k
    rad = np.ones(k) * .72
    for f in (2, 3, 5):
        rad += .16 / f ** .5 * np.sin(ang * f + rng.uniform(0, 6))
    for _ in range(4):
        rad += rng.uniform(.15, .5) * np.exp(-(np.angle(np.exp(1j * (ang - rng.uniform(0, 6.28)))) / .16) ** 2)
    rad *= r
    v = [(at[0], at[1], z)]
    uv = [(.5, .5)]
    for q, h in ((.6, z), (1, z * .4)):
        v += [(at[0] + math.cos(a) * w * q, at[1] + math.sin(a) * w * q, h) for a, w in zip(ang, rad)]
        uv += [(.5 + .46 * q * math.cos(a), .5 + .46 * q * math.sin(a)) for a in ang]
    t = [(0, 1 + (i + 1) % k, 1 + i) for i in range(k)]
    for i in range(k):
        j = (i + 1) % k
        t += [(1 + i, 1 + j, 1 + k + i), (1 + j, 1 + k + j, 1 + k + i)]
    m.add(v, t, uv, "root", mat)
    for _ in range(spots if r > 12 else 0):                # flung drops, longer the further they went
        a, d = rng.uniform(0, math.tau), r * rng.uniform(1.0, 1.65)
        w = rng.uniform(.5, 1.7); l = w * (1 + 2.6 * (d / r - .9))
        c, s_ = math.cos(a), math.sin(a)
        ring = [(at[0] + c * (d + l * math.cos(q)) - s_ * w * math.sin(q), at[1] + s_ * (d + l * math.cos(q)) + c * w * math.sin(q), z * .5) for q in np.arange(7) * math.tau / 7]
        m.add([(at[0] + c * d, at[1] + s_ * d, z * .5)] + ring, [(0, 1 + (i + 1) % 7, 1 + i) for i in range(7)], [(.5, .5)] * 8, "root", mat)


UP = 24                       # body() stands with its feet at -24


# ---------------------------------------------------------------------------
# The Flesh Temple
# ---------------------------------------------------------------------------
@model
def qdc_cross(m):
    """Flayed and nailed up, and not quite dead."""
    stuff(m, "plank", "iron")
    m.box((-6, -4.5, 0), (-1, 4.5, 92), "root", "plank")
    m.box((-6.6, -34, 62), (-1.6, 34, 71), "root", "plank")
    m.box((-1, -5, 21), (4, 5, 23.4), "root", "plank")
    flayed(m)
    for s, y in (("l", 1), ("r", -1)):
        m.tube([(-2, y * 27.5, 66.5, .9), (4.5, y * 27.5, 66.5, .9)], "root", "iron", 5)
        m.ball((4.8, y * 27.5, 66.5), 1.6, "root", "iron", 3, 6)
    drips(m, [(3.5, 27, 65, 14), (3.5, -27, 65, 19), (3, 4, 24, 14), (3.4, -3, 23, 11)])
    puddle(m, 24, seed=3)

    def hang(t):
        b = .5 + .5 * W(t)
        return dict(root=(0, 0, 0), hips=(0, 0, 0, 2, 0, UP + 23), chest=(3 * W(t), 6 + 3 * b, 0),
                    head=(16 + 7 * W(t, 1, .2), 34 + 7 * b, 10 * W(t, 1, .1)), arml=(104, 0, 0), armr=(-104, 0, 0), forel=(8, 0, 0), forer=(-8, 0, 0),
                    legl=(-4, -16, 0), legr=(5, -10, 0), shinl=(0, 26, 0), shinr=(0, 22, 0))
    m.anim("hang", 10, hang)
    m.loop = .22


@model
def qdc_downcross(m):
    """The cross stands on its head, and so do they. It takes longer this way."""
    stuff(m, "plank", "iron")
    m.box((-6, -4.5, 0), (-1, 4.5, 100), "root", "plank")
    m.box((-6.6, -34, 30), (-1.6, 34, 39), "root", "plank")
    flayed(m, spill=1)
    for y in (1, -1):
        m.tube([(-2, y * 25.5, 34.5, .9), (4.5, y * 25.5, 34.5, .9)], "root", "iron", 5)
    m.tube([(-3, 0, 84, 1.0), (5.5, 0, 84, 1.0)], "root", "iron", 5)                 # one through both feet
    for z in (70, 72.5, 75):
        m.tube([(-6.5, 5.2, z, .5), (3.6, 4.6, z, .5), (3.6, -4.6, z, .5), (-6.5, -5.2, z, .5)], "root", "iron", 4)
    drips(m, [(3.0, 25, 33, 15), (3.0, -25, 33, 21), (3.4, 1, 20, 9), (4.2, -1.4, 22, 14), (3.0, 3, 24, 7)])
    for y, z, l in ((2.4, 84, 40), (-1.6, 82, 30), (.4, 80, 22)):                    # run down the post behind them
        m.tube([(-.7, y, z, .9), (-.7, y + .5, z - l * .5, .6), (-.7, y - .3, z - l, .9)], "root", "gore", 4)
    puddle(m, 32, seed=9)

    def hang(t):
        b = .5 + .5 * W(t, 2)
        return dict(hips=(180, 0, 0, 2, 0, 60), chest=(2.5 * W(t), 3 + 3 * b, 0), head=(9 * W(t, 1, .2), -14 - 16 * b, 12 * W(t, 1, .1)),
                    arml=(98, 0, 0), armr=(-98, 0, 0), forel=(-9, 0, 0), forer=(9, 0, 0), legl=(-9, 0, 0), legr=(9, 0, 0), shinl=(3, 4, 0), shinr=(-3, 4, 0))
    m.anim("hang", 12, hang)
    m.loop = .17


@model
def qdc_xcross(m):
    """Two beams crossed, and somebody spread across them with their skin still hanging from the wrists."""
    stuff(m, "plank", "iron", "hide")
    for y in (1, -1):
        m.box((-5.6 + y * .4, -4, -52), (-1.4 + y * .4, 4, 52), "root", "plank", turn=(y * 32, 0, 0))
    m.parts = [(b, v + (0, 0, 44), t, u, k) for b, v, t, u, k in m.parts]
    flayed(m)
    for y in (1, -1):
        rows = [[(1.6 + .5 * math.sin(i + k), y * (10 + i * 3.4 + k * .5), 60 + i * 3.4 - k * (4.2 + (i % 2) * 1.4)) for i in range(5)] for k in range(6)]
        vs = [p for r in rows for p in r]
        uv = [(i / 4, k / 5) for k in range(6) for i in range(5)]
        tr = []
        for k in range(5):
            for i in range(4):
                q = k * 5 + i
                tr += [(q, q + 1, q + 5), (q + 1, q + 6, q + 5), (q, q + 5, q + 1), (q + 1, q + 5, q + 6)]
        m.add(vs, tr, uv, "root", "hide")
    drips(m, [(2, 21, 58, 16), (2, -22, 60, 22), (3, 0, 30, 9)])
    puddle(m, 26, seed=5)
    m.anim("still", 1, lambda t: dict(hips=(0, 0, 0, 2, 0, UP + 19), chest=(0, 4, 0), head=(-20, 26, 12), arml=(134, 0, 0), armr=(-134, 0, 0), forel=(6, 0, 0), forer=(-6, 0, 0),
                                      legl=(33, 0, 0), legr=(-33, 0, 0), shinl=(2, 6, 0), shinr=(-2, 6, 0)))


@model
def qdc_hung(m):
    """Head down, on a chain."""
    stuff(m, "iron")
    m.bone("swing", "root", (0, 0, 190))
    chain(m, (0, 0, 98), (0, 0, 190), "swing")
    m.tube([(0, 0, 100, 1.2), (3.4, 0, 97, 1.2), (3, 0, 92, 1.1), (-1.6, 0, 91, .9), (-3, 0, 95, .2)], "swing", "iron", 6)
    flayed(m, spill=1)
    m.bones["hips"] = ("swing", np.array((0, 0, -1.0)))
    puddle(m, 28, seed=8)

    def sway(t):
        return dict(swing=(3.2 * W(t), 2.0 * W(t, 1, .25), 14 * W(t)), hips=(180, 0, 0, 0, 0, 72), legl=(-2, 4, 0), legr=(9, -26, 0), shinr=(0, 62, 0), shinl=(0, 4, 0),
                    chest=(3 * W(t, 1, .1), 5 * W(t, 1, .2), 0), head=(4 * W(t, 1, .2), -24, 0), arml=(18 + 5 * W(t, 1, .1), -158 - 6 * W(t, 1, .3), 0), armr=(-22 + 5 * W(t, 1, .1), -166 + 6 * W(t, 1, .2), 0),
                    forel=(0, -10, 0), forer=(0, -12, 0))
    m.anim("sway", 16, sway)
    m.loop = .2


@model
def qdc_skin(m):
    """What was taken off, drying on a frame."""
    stuff(m, "plank", "iron")

    def markings(rgb, g):
        rng = np.random.default_rng(4)
        yy, xx = np.mgrid[0:CELL, 0:CELL]
        for x, y, a, b in ((28.6, 8.6, 1.3, .8), (34.6, 8.2, 1.2, 1.0), (31.4, 13.6, 1.5, 2.6)):   # pulled out of shape
            d = ((xx - x) / a) ** 2 + ((yy - y) / b) ** 2
            rgb[d < 4] *= .55
            rgb[d < 1.2] = hexc("#080203")
        for _ in range(26):                                  # blood soaking down from the cuts
            x, y = rng.uniform(0, 64), rng.uniform(0, 50); L = int(rng.integers(6, 26))
            for q in range(L):
                rgb[min(63, int(y + q)), int(x + math.sin(q * .4)) % 64] = hexc("#3c0808") * (1.1 - .5 * q / L)
        edge = np.minimum.reduce([xx, 63 - xx, yy, 63 - yy])
        rgb[edge < 7] = rgb[edge < 7] * .45 + hexc("#3a0808") * .5
    m.mat("hide", "flesh", HIDE, 13, paint=markings)
    for y in (-27, 27):
        m.tube([(-4, y, 0, 2.0), (0, y * .93, 78, 1.6)], "root", "plank", 6)
        m.tube([(-22, y * .8, 0, 1.5), (0, y * .95, 66, 1.4)], "root", "plank", 6)
    m.tube([(-.4, -31, 72, 1.6), (-.4, 31, 72, 1.6)], "root", "plank", 6)
    m.tube([(-3, -30, 12, 1.6), (-3, 30, 12, 1.6)], "root", "plank", 6)
    # the outline of a person, arms and legs pulled to the corners
    half = [(0, 69), (4.5, 68), (5, 60), (9, 58), (23, 67), (22, 59), (13, 48), (11, 36), (13, 28), (22, 17), (15, 17), (6, 27), (0, 30)]
    out = half + [(-x, z) for x, z in half[-2:0:-1]]
    c = (0, 44)
    vs = [(1.6, *c)] + [(0 - (72 - z) * .04 + (.5 if i % 2 else -.3), y, z) for i, (y, z) in enumerate(out)]
    uv = [(.5, .5)] + [(.5 + y / 50, 1 - (z - 14) / 58) for y, z in out]
    n = len(out)
    tr = [(0, 1 + i, 1 + (i + 1) % n) for i in range(n)] + [(0, 1 + (i + 1) % n, 1 + i) for i in range(n)]
    m.add(vs, tr, uv, "root", "hide")
    for y, z, y2, z2 in ((23, 64, 27, 70), (-23, 64, -27, 70), (21, 18, 27, 12), (-21, 18, -27, 12), (0, 68, 0, 72)):
        m.tube([(0, y, z, .4), (-1, y2, z2, .4)], "root", "iron", 4)


@model
def qdc_impaled(m):
    """A stake, and what was dropped on it."""
    stuff(m, "plank")
    m.tube([(0, 0, 0, 3.4), (.6, 0, 40, 2.6), (0, 0, 78, .2)], "root", "plank", 7)
    flayed(m)
    drips(m, [(1, 3, 40, 18), (2, -2, 40, 25)])
    puddle(m, 26, seed=11)
    m.anim("still", 1, lambda t: dict(hips=(0, -84, 0, 9, 0, UP + 26), chest=(5, -20, 0), head=(8, -44, 14), arml=(30, 104, 0), armr=(-34, 118, 0), forel=(0, 16, 0), forer=(0, 24, 0),
                                      legl=(14, 40, 0), legr=(-12, 58, 0), shinl=(0, 14, 0), shinr=(0, 22, 0)))


@model
def qdc_pile(m):
    """Nobody came to bury them."""
    stuff(m, "raw", "bone", "gore", "hide", "gut")
    m.mat("skull", "plain", BONE, 31, paint=skullface)
    rng = np.random.default_rng(6)
    puddle(m, 40, seed=6)
    m.ball((0, 0, 3), (26, 30, 9), "root", "gore", 6, 12, lumps=.14)
    for i in range(13):                                    # trunks and limbs, heaped
        a, r = rng.uniform(0, math.tau), rng.uniform(4, 24)
        x, y, z = math.cos(a) * r, math.sin(a) * r, 13 - r * .35 + rng.uniform(-1, 3)
        b = rng.uniform(0, math.tau); L = rng.uniform(9, 15)
        dx, dy, dz = math.cos(b) * L, math.sin(b) * L, rng.uniform(-4, 4)
        mat = ("raw", "hide", "raw", "gut")[i % 4]
        m.tube([(x - dx, y - dy, z - dz, 2.6), (x, y, z + 1, 3.4 if i % 3 else 5.6), (x + dx, y + dy, z + dz, 1.8)], "root", mat, 7)
        if i % 3 == 0:
            m.ball((x + dx * 1.15, y + dy * 1.15, z + dz), (2.4, 1.8, 1.6), "root", mat, 4, 6)
    for i in range(6):
        a = i * 1.1 + .3
        x, y = math.cos(a) * (12 + i * 2.4), math.sin(a) * (14 + i * 2.2)
        m.ball((x, y, 13 - i * 1.5), (3.7, 3.1, 4.0), "root", "skull", 6, 9, turn=(rng.uniform(-60, 60), rng.uniform(-40, 40), rng.uniform(0, 360)))
    keep = list(m.parts)
    m.parts = []
    flayed(m)                                              # and the last one, thrown on top
    m.parts = keep + m.parts
    m.anim("still", 1, lambda t: dict(hips=(0, -74, 40, -4, 6, 17), chest=(8, -24, 14), head=(24, -34, 20), arml=(66, 30, 0), armr=(-88, 20, 0), forel=(0, -20, 0), forer=(20, -30, 0),
                                      legl=(24, 12, 0), legr=(-30, 24, 0), shinl=(0, 40, 0), shinr=(0, 18, 0)))


@model
def qdc_ribs(m):
    """The temple's own."""
    stuff(m, "bone", "gut", "gore")
    for i in range(5):
        y = -40 + i * 20
        h = 66 - abs(i - 2) * 9
        m.tube([(-12, y, -4, 5), (-7, y, h * .45, 4.4), (4, y, h * .82, 3.4), (20, y, h, 2.2), (34, y, h * .88, .2)], "root", "bone", 7)
        m.ball((-12, y, 2), (9, 9, 7), "root", "gut", 5, 9, lumps=.12, seed=i)
    for i in range(4):                                     # skin between them
        y = -40 + i * 20
        vs, uv = [], []
        for k in range(5):
            t = k / 4
            for j in range(4):
                u = j / 3
                vs.append((-12 + 16 * t ** 1.5 - 5 * math.sin(u * math.pi) * (1 - .4 * t), y + 20 * u, 52 * t * (1 - .35 * math.sin(u * math.pi) * t)))
                uv.append((u, 1 - t))
        tr = []
        for k in range(4):
            for j in range(3):
                q = k * 4 + j
                tr += [(q, q + 1, q + 4), (q + 1, q + 5, q + 4), (q, q + 4, q + 1), (q + 1, q + 4, q + 5)]
        m.add(vs, tr, uv, "root", "gut")


@model
def qdc_tendrils(m):
    """Looking for something to hold."""
    m.mat("arm", "flesh", ["#0c0406", "#2c0d10", "#571f1c", "#8a4a3a"], 5)
    stuff(m, "gore")
    puddle(m, 25, seed=17)
    m.ball((0, 0, 1), (15, 17, 5), "root", "gore", 5, 11, lumps=.16)
    for i, (x, y, l) in enumerate(((0, 0, 46), (8, 7, 30), (-7, 8, 36), (5, -9, 34), (-8, -6, 26), (10, -1, 20))):
        tentacle(m, f"t{i}_", "root", (x, y, 2), (x * .04, y * .04, 1), l, 3.6 if i else 4.6, "arm", 5, 6)

    def move(t):
        f = {}
        for i in range(6):
            curl(f, f"t{i}_", 5, 17, 19, t, i * .19)
        return f
    m.anim("sway", 14, move)
    m.loop = .13


@model
def qdc_sac(m):
    """There is somebody in there."""
    def veins(rgb, g):
        rng = np.random.default_rng(12)
        for _ in range(16):
            x, y = rng.uniform(0, 64), rng.uniform(0, 64); a = rng.uniform(0, 6)
            for _ in range(22):
                i, j = int(y) % 64, int(x) % 64
                rgb[i, j] = hexc("#200406"); g[i, j] = False
                x += math.cos(a); y += math.sin(a); a += rng.normal(0, .4)
    m.mat("sac", "flesh", ["#200707", "#5a1a16", "#984434", "#cc8464"], 33, paint=veins)
    stuff(m, "gut", "gore")
    puddle(m, 30, seed=13)
    for i, (x, y, r) in enumerate(((0, 0, 13), (6, 17, 9), (3, -16, 10), (-10, 11, 7), (14, -4, 6))):
        b = m.bone(f"s{i}", "root", (x, y, 0))
        m.ball((x, y, r * 1.1), (r, r, r * 1.35), b, "sac", 8, 11, lumps=.03, seed=i)
        for k in range(5):
            a = k * 1.257 + i
            m.tube([(x + math.cos(a) * r * .8, y + math.sin(a) * r * .8, r * .7, r * .16), (x + math.cos(a) * r * 1.15, y + math.sin(a) * r * 1.15, 1, r * .22), (x + math.cos(a) * r * 1.7, y + math.sin(a) * r * 1.7, 0, .3)], "root", "gut", 5)
    m.ball((9.5, 1, 17), (3.6, 4.4, 5), "s0", "gore", 5, 7)                       # a hand, or a face, against the inside
    m.anim("beat", 8, lambda t: {f"s{i}": (3 * W(t, 1, i * .2), 3 * W(t, 1, .25 + i * .2), 0, 0, 0, .9 * W(t, 2, i * .2)) for i in range(5)})
    m.loop = .16


@model
def qdc_wallface(m):
    """The wall is several people. They are pushing. Hangs on a wall: the back is at x = 0."""
    m.mat("skin", "flesh", ["#1c0606", "#561816", "#93402e", "#cc8a68"], 34)
    stuff(m, "gore", "bone")
    m.mat("hole", "plain", ["#030101", "#0e0203"], 35)
    m.ball((-1, 0, 56), (3.2, 34, 38), "root", "skin", 9, 18, lumps=.13, seed=3)
    heads = ((0, 70, 1.0, 0), (-16, 48, .86, 24), (15, 38, .9, -16))
    for i, (y, z, k, roll) in enumerate(heads):
        f, j = m.bone(f"face{i}", "root", (0, y, z)), m.bone(f"jaw{i}", f"face{i}" if i else "face0", (2, y, z - 3 * k))
        m.ball((2, y, z + 2 * k), (5.6 * k, 6.4 * k, 7.6 * k), f, "skin", 9, 12)
        for s in (1, -1):
            m.ball((6.5 * k, y + s * 2.6 * k, z + 2.6 * k), (1.2, 1.7 * k, 1.5 * k), f, "hole", 5, 8)                    # hollow, the skin sucked in
            m.tube([(7.4 * k, y + s * .7 * k, z + 4.6 * k, .8), (6.9 * k, y + s * 4.2 * k, z + 4.4 * k, .7)], f, "skin", 5)
            m.tube([(6.6 * k, y + s * 3.6 * k, z - .4 * k, .7), (6.4 * k, y + s * 3.0 * k, z - 7 * k, .6)], j, "skin", 5)     # cheeks stretched over the scream
        m.tube([(7.6 * k, y, z + 3.4 * k, .7), (8.6 * k, y, z + .6 * k, .9)], f, "skin", 5)
        m.ball((5.6 * k, y, z - 4.6 * k), (2.4 * k, 2.5 * k, 4.4 * k), j, "hole", 6, 9)
        m.tube([(5.6 * k, y + 2.6 * k, z - 7 * k, .8), (7.4 * k, y, z - 9.6 * k, 1.0), (5.6 * k, y - 2.6 * k, z - 7 * k, .8)], j, "skin", 6)
        m.tube([(6.8 * k, y + 1.6 * k, z - 1.6 * k, .35), (7.6 * k, y, z - 1.8 * k, .35), (6.8 * k, y - 1.6 * k, z - 1.6 * k, .35)], f, "bone", 4)
    hands = ((25, 60, 20), (-25, 72, -30), (-29, 30, -14), (3, 24, 8), (27, 82, 34))
    for i, (y, z, lean) in enumerate(hands):                                    # reaching through it
        h = m.bone(f"hand{i}", "root", (0, y, z - 8))
        c, s = math.cos(math.radians(lean)), math.sin(math.radians(lean))
        at = lambda u, v, x: (x, y + u * c + v * s, z - u * s + v * c)
        m.tube([(*at(0, -11, 0), 1.6), (*at(0, -4, 6), 1.5), (*at(0, 0, 9), 1.2)], h, "skin", 7)
        m.ball(at(0, 1.4, 10), (1.3, 2.1, 2.3), h, "skin", 5, 8)
        for k in range(5):
            u = (k - 2) * 1.05
            m.tube([(*at(u, 2.6 - (k == 0) * 2, 10.4), .6), (*at(u * 1.6, 5.6 - abs(k - 2) * .8 - (k == 0) * 2, 11.8), .5), (*at(u * 1.9, 7.6 - abs(k - 2) * 1.2 - (k == 0) * 2, 10.6), .25)], h, "skin", 5)
    for y, z, l in ((24, 40, 26), (-17, 34, 30), (3, 26, 24), (-6, 60, 22), (12, 30, 28), (-27, 40, 18)):
        m.tube([(2.2, y, z, 1.0), (1.8, y, z - l * .6, .6), (1.6, y, z - l, .9)], "root", "gore", 5)

    def push(t):
        f = {}
        for i in range(3):
            f[f"face{i}"] = (6 * W(t, 1, i * .3) + heads[i][3], 4 * W(t, 2, i * .3), 13 * W(t, 1, .2 + i * .4), 1.4 + 1.8 * W(t, 2, i * .37), 0, 0)
            f[f"jaw{i}"] = (0, 7 + 9 * W(t, 2, .3 + i * .29), 0)
        for i in range(5):
            f[f"hand{i}"] = (9 * W(t, 1, i * .23), 8 * W(t, 2, i * .31), 10 * W(t, 1, .4 + i * .17), 1.5 * W(t, 2, i * .2), 0, 0)
        return f
    m.anim("push", 16, push)
    m.loop = .11


@model
def qdc_crawler(m):
    """Half of somebody, still trying to leave."""
    stuff(m, "gore", "gut")
    flayed(m)
    m.parts = [p for p in m.parts if p[0][0] not in ("hips", "legl", "legr", "shinl", "shinr")]
    v, uv = [], []
    for i in range(12):                                    # the way they came
        x, w, c = -10 - i * 6.5, 6.5 + 2.2 * math.sin(i * 1.7) - i * .2, 5 * math.sin(i * .45)
        v += [(x, c - w, .45), (x, c + w, .45)]
        uv += [(i / 11, .1), (i / 11, .9)]
    m.add(v, [t for i in range(11) for t in ((2 * i, 2 * i + 2, 2 * i + 1), (2 * i + 1, 2 * i + 2, 2 * i + 3))], uv, "root", "gore")
    puddle(m, 21, seed=31, at=(-6, 0))
    for y, seed in ((-2, 1), (2.5, 4), (0, 7)):            # and what is trailing behind
        rng = np.random.default_rng(seed)
        m.tube([(-6 - i * 5.2, y + rng.uniform(-3.4, 3.4) * min(1, i / 2), 2.6 if i == 0 else 1.2, 1.35 - i * .1) for i in range(8 - seed % 3)], "root", "gut", 6)

    def crawl(t):
        a, b = W(t), W(t, 1, .5)
        return dict(hips=(0, 82, 0, -10 + 1.5 * a, 0, 4.4), chest=(4 * a, -12 - 3 * W(t, 2), 5 * a), head=(6 * a, -46 - 10 * W(t, 2, .2), 14 * a),
                    arml=(-26, -140 - 22 * a, 0), armr=(26, -140 - 22 * b, 0), forel=(0, -18 + 16 * a, 0), forer=(0, -18 + 16 * b, 0))
    m.anim("crawl", 14, crawl)
    m.loop = .19


# ---- blood coming out of the building ----
def bleeding(m, seed, runs, wide=30):
    """A stretch of wall that is bleeding. The back is at x = 0; every run is
    alive: it swells, and drops slide down it and vanish into the pool."""
    stuff(m, "gore")
    m.mat("wet", "flesh", ["#3a0405", "#7e0a0a", "#b8130f", "#ee5a44"], 44)
    m.mat("old", "flesh", ["#0a0102", "#260405", "#480708", "#6a0d0c"], 45)
    rng = np.random.default_rng(seed)

    def strip(y, top, end, w, mat, x, wob):
        n = 9
        v, uv = [], []
        for i in range(n):
            t = i / (n - 1)
            z = top + (end - top) * t
            ww = w * (1.0 - .62 * t ** .6 + .25 * max(0, t - .8) * 5 * (end > 6)) * (1 + .15 * math.sin(i * 2.1 + wob))
            c = y + .9 * math.sin(t * 5 + wob)
            v += [(x, c + ww, z), (x + min(1.0, ww * .35), c, z), (x, c - ww, z)]
            uv += [(.05, t), (.5, t), (.95, t)]
        m.add(v, [q for i in range(n - 1) for a in (3 * i, 3 * i + 1) for q in ((a, a + 3, a + 1), (a + 1, a + 3, a + 4))], uv, "root", mat)
    # where it comes through: a dark soaked band with a ragged hem
    for i in range(7):
        y = -wide + (i + .5) * wide * 2 / 7
        strip(y, 124 + rng.uniform(-5, 0), rng.uniform(62, 100), wide / 7 * 1.6, "old", .5 + .05 * (i % 2), i)
    slots = rng.permutation(np.linspace(-wide * .9, wide * .9, runs))
    for i, y in enumerate(slots):
        strip(y, rng.uniform(106, 124), 0 if i < runs * .6 else rng.uniform(16, 60), rng.uniform(1.3, 3.6), "wet" if i % 3 else "gore", .9 + .08 * i, i * 1.3)
    for i, y in enumerate(slots[:max(3, runs // 2)]):
        b = m.bone(f"d{i}", "root", (0, 0, 0))
        m.ball((1.6, y, 0), (.9, 1.1, 2.6), b, "wet", 5, 6)
    # the pool along the foot of the wall
    n = 17
    v, uv = [], []
    for i in range(n):
        y = -wide - 3 + (wide * 2 + 6) * i / (n - 1)
        out = (9 + 6 * math.sin(i * .9 + seed) + rng.uniform(0, 9)) * math.sin(math.pi * (i + .6) / (n + .2)) ** .5
        v += [(.2, y, .4), (out * .6, y, .4), (out, y, .15)]
        uv += [(i / (n - 1), .1), (i / (n - 1), .5), (i / (n - 1), .9)]
    m.add(v, [q for i in range(n - 1) for a in (3 * i, 3 * i + 1) for q in ((a, a + 3, a + 1), (a + 1, a + 3, a + 4))], uv, "root", "gore")
    nd = max(3, runs // 2)
    speed = rng.integers(1, 3, nd); start = rng.random(nd)

    def run(t):
        f = {}
        for i in range(nd):
            u = (t * speed[i] + start[i]) % 1
            f[f"d{i}"] = (0, 0, 0, -9 if u > .93 or u < .04 else 0, 0, 112 * (1 - u ** 1.5))     # behind the wall while it goes back up
        return f
    m.anim("run", 24, run)
    m.loop = .12


@model
def qdc_bleed1(m):
    bleeding(m, 1, 9)


@model
def qdc_bleed2(m):
    bleeding(m, 5, 13)


@model
def qdc_bleed3(m):
    bleeding(m, 9, 6)


@model
def qdc_drip(m):
    """It is coming through the ceiling too: drops falling out of the dark into a pool."""
    m.mat("wet", "flesh", ["#3a0405", "#7e0a0a", "#b8130f", "#ee5a44"], 44)
    stuff(m, "gore")
    puddle(m, 25, seed=61, spots=12)
    rng = np.random.default_rng(7)
    drops = [(rng.uniform(-13, 13), rng.uniform(-13, 13), i / 7 + rng.uniform(-.05, .05)) for i in range(7)]
    for i, (x, y, _) in enumerate(drops):
        m.bone(f"d{i}", "root", (x, y, 0)); m.bone(f"r{i}", "root", (x, y, 0))
        m.tube([(x, y, 5.5, .15), (x, y, 2.4, .8), (x, y, .6, 1.15), (x, y, -.4, .5)], f"d{i}", "wet", 6)
        for k in range(5):                                 # the crown it throws up
            a = k * math.tau / 5 + i
            m.tube([(x + math.cos(a) * 1.6, y + math.sin(a) * 1.6, 0, .55), (x + math.cos(a) * 3.4, y + math.sin(a) * 3.4, 3.6, .3), (x + math.cos(a) * 4.4, y + math.sin(a) * 4.4, 4.0, .55)], f"r{i}", "wet", 4)

    def fall(t):
        f = {}
        for i, (_, _, p) in enumerate(drops):
            u = (t + p) % 1                                # falls for the first half, splashes, waits under the floor
            f[f"d{i}"] = (0, 0, 0, 0, 0, 170 * (1 - (u / .5) ** 2)) if u <= .5 else (0, 0, 0, 0, 0, -14)
            f[f"r{i}"] = (0, 0, 0, 0, 0, -.6) if .5 < u < .62 else (0, 0, 0, 0, 0, -9)
        return f
    m.anim("fall", 20, fall)
    m.loop = .075


# ---------------------------------------------------------------------------
# The Sunken Dungeon
# ---------------------------------------------------------------------------
def skeleton(m, bulk=.8):
    stuff(m, "bone", "black")
    m.mat("skull", "plain", BONE, 31, paint=skullface)
    m.mat("boot", "plain", BONE, 32); m.mat("belt", "plain", BONE, 33); m.mat("thin", "plain", BONE, 34)
    m.bone("hips", "root", (0, 0, -1)); m.bone("chest", "hips", (0, 0, 4)); m.bone("head", "chest", (0, 0, 21))
    m.tube([(-1, 0, 0, 1.1), (-1.6, 0, 10, 1.1), (-.6, 0, 21, 1.1)], "chest", "bone", 5)
    m.ball((0, 0, 0), (2.6, 4.8, 2.4), "hips", "bone", 4, 8)
    m.ball((.8, 0, 26), (4.0, 3.5, 4.6), "head", "skull", 7, 10)
    for k in range(5):
        z, r = 9 + k * 2.4, 4.2 + k * .4
        for y in (1, -1):
            m.tube([(-1.4, 0, z + 1, .5), (0, y * r, z + .8, .5), (4.2, y * 1.2, z - .6, .4)], "chest", "bone", 4)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "chest", (0, y * 6, 18)); m.bone("fore" + s, "arm" + s, (0, y * 7.2, 9)); m.bone("leg" + s, "hips", (0, y * 3.4, -1)); m.bone("shin" + s, "leg" + s, (0, y * 3.6, -12))
        m.tube([(0, y * 1, 19, .8), (0, y * 6, 18.6, 1.1), (0, y * 7.2, 9, .8)], "arm" + s, "bone", 5)
        m.tube([(0, y * 7.2, 9, .9), (1, y * 7.4, 0, .6), (1.6, y * 7.4, -3, 1.2)], "fore" + s, "bone", 5)
        m.tube([(0, y * 3.2, 0, 1.3), (0, y * 3.6, -12, 1.0)], "leg" + s, "bone", 5)
        m.tube([(0, y * 3.6, -12, 1.2), (0, y * 3.7, -23, .8), (4, y * 3.7, -23.4, .8)], "shin" + s, "bone", 5)


@model
def qdc_gibbet(m):
    """An iron cage on a chain, with its last guest."""
    stuff(m, "iron")
    m.bone("swing", "root", (0, 0, 190))
    chain(m, (0, 0, 96), (0, 0, 190), "swing")
    for z, r in ((30, 12), (52, 14), (74, 13), (88, 7)):
        m.tube([(math.cos(a) * r, math.sin(a) * r, z, .8) for a in np.linspace(0, math.tau, 13)], "swing", "iron", 4)
    for i in range(8):
        a = i * math.tau / 8
        c, s = math.cos(a), math.sin(a)
        m.tube([(c * 5, s * 5, 26, .8), (c * 12, s * 12, 30, .8), (c * 14, s * 14, 52, .8), (c * 13, s * 13, 74, .8), (c * 7, s * 7, 88, .8), (0, 0, 97, .8)], "swing", "iron", 4)
    m.ball((0, 0, 27), (12, 12, 1.4), "swing", "iron", 3, 10)
    skeleton(m)
    m.bones["hips"] = ("swing", np.array((0, 0, -1.0)))
    m.anim("sway", 14, lambda t: dict(swing=(2.6 * W(t), 2.0 * W(t, 1, .25), 18 * W(t, 1, .1)), hips=(0, 0, 0, -3, 0, 36), chest=(6, 14, 0), head=(20, 26, 0), arml=(4, 6, 0), forel=(0, -30, 0),
                                      armr=(-46, -20, 0), forer=(0, -58, 0), legl=(10, -78, 0), shinl=(0, 104, 0), legr=(-14, -66, 0), shinr=(0, 92, 0)))
    m.loop = .2


@model
def qdc_skulls(m):
    """Somebody has been collecting."""
    m.mat("skull", "plain", BONE, 31, paint=skullface)
    m.mat("wax", "plain", ["#8a7650", "#c8b484", "#ece0bc"], 36)
    m.mat("flame", "plain", ["#ff9020", "#ffe08a"], 37, glow=("#ffc850", 9))
    stuff(m, "bone")
    rng = np.random.default_rng(2)
    n = 0
    for level, (count, r) in enumerate(((9, 17), (6, 10.5), (3, 5), (1, 0))):
        for i in range(count):
            a = i * math.tau / count + level * .5
            m.ball((math.cos(a) * r, math.sin(a) * r, 4 + level * 6.2), (4.6, 4.0, 4.9), "root", "skull", 6, 9, turn=(rng.uniform(-14, 14), rng.uniform(-14, 14), math.degrees(a) + rng.uniform(-25, 25)))
    for x, y, h in ((17, 10, 9), (20, -7, 13), (-3, 21, 7)):
        m.tube([(x, y, 0, 2.0), (x, y, h, 1.7)], "root", "wax", 6)
        m.tube([(x, y, h, 1.0), (x, y, h + 1.6, 1.1), (x, y, h + 4.4, .1)], "root", "flame", 5)
    for i in range(4):
        a = rng.uniform(0, 6.28)
        m.tube([(math.cos(a) * 14, math.sin(a) * 14, 1.4, 1.1), (math.cos(a + .7) * 27, math.sin(a + .7) * 27, 1.0, 1.1)], "root", "bone", 5)


@model
def qdc_tomb(m):
    """The lid has been pushed aside. From which side is hard to say."""
    stuff(m, "stone", "black")
    m.mat("carved", "stone", ["#1d1d22", "#3c3c46", "#63636e", "#8a8a94"], 38)
    m.box((-17, -34, 0), (17, 34, 5), "root", "stone")
    m.box((-14, -31, 5), (14, 31, 25), "root", "carved")
    m.box((-11.5, -28, 24.4), (11.5, 28, 25.6), "root", "black")
    m.box((-15, -33, 25.5), (15, 33, 31), "root", "stone", turn=(0, 0, 17))
    v = m.parts[-1]
    m.parts[-1] = (v[0], v[1] + (9, 7, 0), *v[2:])
    skeleton(m)
    drop = ("chest", "hips", "head", "legl", "legr", "shinl", "shinr", "arml", "forel")
    m.parts = [p for p in m.parts if p[0][0] not in drop]                          # only an arm
    m.anim("still", 1, lambda t: dict(hips=(0, 0, 90, -4, -23, 13), armr=(0, -70, 0), forer=(0, -20, 0)))


@model
def qdc_stocks(m):
    """An iron chair with straps on it."""
    stuff(m, "iron", "plank", "gore")
    m.box((-12, -11, 14), (10, 11, 17), "root", "plank")
    m.box((-14, -11, 14), (-11, 11, 58), "root", "plank", turn=(0, -6, 0))
    for x in (-11, 8):
        for y in (-10, 10):
            m.tube([(x, y, 0, 1.4), (x, y, 15, 1.4)], "root", "iron", 5)
    for y in (-11, 11):
        m.box((-12, y - 1.6, 27), (9, y + 1.6, 29.4), "root", "plank")
        m.tube([(5, y - 2.4, 29, .7), (5, y, 32.5, .7), (5, y + 2.4, 29, .7)], "root", "iron", 4)
    for z in (20, 26, 32, 38, 44, 50):
        for y in (-7, -2.4, 2.4, 7):
            m.tube([(-10.4 - (z - 36) * -.10, y, z, .8), (-6.6 - (z - 36) * -.10, y, z, .05)], "root", "iron", 4)
    puddle(m, 26, seed=21)
    m.ball((2, 1, 17.4), (7, 8, 1.0), "root", "gore", 3, 9, lumps=.1)


# ---------------------------------------------------------------------------
# Outpost 9
# ---------------------------------------------------------------------------
@model
def qdc_pod(m):
    """They were growing something. The light is still on."""
    stuff(m, "steel", "raw", "bone", "boot", "belt", "gore")
    m.mat("rim", "metal", ["#1c1a12", "#4c4426", "#7e7038", "#a89a58"], 40)
    m.mat("water", "plain", ["#0c3014", "#1e6a2c", "#3ca048"], 41, glow=("#50e060", 9))
    m.box((-15, -17, 0), (15, 17, 12), "root", "steel", taper=.88)
    m.tube([(0, 0, 12, 13.6), (0, 0, 15, 13.6)], "root", "rim", 12)
    m.tube([(0, 0, 66, 13.6), (0, 0, 74, 9)], "root", "rim", 12)
    m.box((-14, -9, 12), (-9.4, 9, 70), "root", "steel")
    m.tube([(-8.8, 0, 15, 8.6), (-8.8, 0, 66, 8.6)], "root", "water", 9, flat=.12, up=(1, 0, 0))         # the lit back of the tank
    for i in range(7):                                       # what holds the glass, and there is no glass left to see
        a = -1.9 + i * 3.8 / 6
        m.tube([(math.cos(a) * 12.8, math.sin(a) * 12.8, 15, .5), (math.cos(a) * 12.8, math.sin(a) * 12.8, 66, .5)], "root", "steel", 4)
    m.mat("skull", "flesh", ["#4e3c30", "#8a7462", "#b8a28c"], 42, paint=lambda rgb, g: mm.face(rgb, g, eyes="#0a0808", mouth="#0a0405"))
    m.mat("pale", "flesh", ["#3a3a30", "#74745e", "#a4a488", "#c8c8ac"], 43)
    body(m, "pale", "pale", head="skull", hands="pale", bulk=.8)
    m.tube([(3, 0, 23, 1.0), (7, 3, 34, .9), (2, 5, 44, .9)], "chest", "rim", 5)
    m.anim("float", 12, lambda t: dict(hips=(3 * W(t), 0, 8 * W(t, 1, .2), 0, 0, UP + 17 + 1.6 * W(t)), chest=(0, 12, 0), head=(6 * W(t), 24, 0), arml=(10 + 5 * W(t), -14, 0), armr=(-9 + 5 * W(t, 1, .3), -20, 0), forel=(0, -34, 0), forer=(0, -26, 0),
                                       legl=(2, -12 + 5 * W(t), 0), legr=(-2, 6 - 5 * W(t), 0), shinl=(0, 26, 0), shinr=(0, 18, 0)))
    m.loop = .22


@model
def qdc_console(m):
    """Somebody put a fist through it. It keeps trying."""
    stuff(m, "steel", "black")
    m.mat("case", "metal", ["#1a1712", "#3e382a", "#665c44", "#8c805e"], 44)

    def text(rgb, g):
        rng = np.random.default_rng(8)
        rgb[:] = hexc("#04140a")
        for y in range(6, 58, 5):
            for x in range(5, 58, 4):
                if rng.random() < .55:
                    rgb[y:y + 3, x:x + 3] = hexc("#48f070"); g[y:y + 3, x:x + 3] = True
        rgb[20:44, 34:56] = hexc("#050505"); g[20:44, 34:56] = False
    m.mat("screen", "plain", ["#04140a", "#0a2a14"], 45, paint=text)
    m.mat("spark", "plain", ["#60c0ff", "#e0f8ff"], 46, glow=("#c0f0ff", 9))
    m.box((-14, -26, 0), (8, 26, 26), "root", "case")
    m.box((-14, -26, 26), (-4, 26, 58), "root", "case", taper=.92)
    m.box((-4.6, -20, 32), (-3.4, 4, 52), "root", "screen", turn=(0, -6, 0))
    m.box((-4.6, 8, 34), (-3.6, 20, 50), "root", "steel", turn=(0, -6, 0))
    m.box((-2, -20, 26), (9, 20, 29), "root", "steel", turn=(0, 10, 0))
    for i in range(3):
        m.tube([(-4, 10 + i * 4, 46, .6), (2 + i, 11 + i * 4, 40, .6), (0 + i * 2, 9 + i * 5, 32, .5)], "root", "black", 4)
    m.bone("s", "root", (2, 13, 35))
    m.ball((2, 13, 33), (2.2, 2.6, 2.2), "s", "spark", 3, 5)
    m.anim("flicker", 9, lambda t: dict(s=(0, 0, 400 * t, 0, 0, 0 if int(t * 9) in (1, 2, 6) else -24)))
    m.loop = .12


@model
def qdc_fallen(m):
    """One of ours."""
    import make_heroes as mh
    mh.suit(m, 1.0, ["#14160f", "#33382a", "#565e46", "#7c8664", "#aab38c"], 301, lamp=("#401008", .02), visor=("#0c0a08", "#201a14", "#3a3228"))
    mh.pad(m, 1.0, "l"); mh.pad(m, 1.0, "r")
    mh.helmet(m, "wide")
    stuff(m, "gore", "gut")
    m.ball((6.4, 0, 9), (2.0, 4.2, 4.6), "chest", "gore", 5, 9, lumps=.2)
    for y in (-2, 1, 3):
        m.tube([(7, y, 8, 1.2), (10, y * 1.6, 2, 1.2), (9, y * 3, -3, .9)], "chest", "gut", 5)
    puddle(m, 32, seed=31, at=(8, 0))
    m.anim("still", 1, lambda t: dict(hips=(0, -10, 0, -8, 0, 6), chest=(12, 6, 0), head=(26, 30, 0), arml=(26, 8, 0), armr=(-30, -16, 0), forel=(0, -14, 0), forer=(0, -34, 0),
                                      legl=(12, -78, 0), legr=(-16, -66, 0), shinl=(0, 12, 0), shinr=(0, 30, 0)))


@model
def qdc_drums(m):
    """Leaking."""
    m.mat("drum", "metal", ["#2c2408", "#6a5814", "#a48c28", "#d0bc50"], 47, paint=lambda rgb, g: rgb.__setitem__((slice(24, 40), slice(None)), rgb[24:40] * .25))
    stuff(m, "steel")
    m.mat("goo", "plain", ["#0c3008", "#208018", "#58d030"], 48, glow=("#80ff40", .25))
    puddle(m, 32, mat="goo", seed=17, at=(10, 6))
    for x, y in ((-7, -10), (-8, 11)):
        m.tube([(x, y, 0, 9), (x, y, 28, 9)], "root", "drum", 11)
        for z in (1, 14, 27):
            m.tube([(x, y, z - .7, 9.5), (x, y, z + .7, 9.5)], "root", "steel", 11, cap=(False, False))
    m.tube([(6, -6, 9, 9), (14, 18, 9, 9)], "root", "drum", 11)
    m.ball((14.6, 19.8, 7), (3, 2, 4), "root", "goo", 4, 7)


# ---------------------------------------------------------------------------
# The Hollow Star
# ---------------------------------------------------------------------------
@model
def qdc_obelisk(m):
    """Warm to the touch, and humming."""
    def runes(rgb, g):
        rng = np.random.default_rng(15)
        for y in range(6, 58, 9):
            for x in (22, 34):
                for _ in range(5):
                    a, b = int(rng.integers(0, 7)), int(rng.integers(0, 7))
                    if rng.random() < .5:
                        s = (slice(y + a, y + a + 1), slice(x, x + 7))
                    else:
                        s = (slice(y, y + 7), slice(x + b, x + b + 1))
                    rgb[s] = hexc("#ff8a20"); g[s] = True
    m.mat("rune", "bark", ["#060507", "#141116", "#262129", "#3a333e"], 50, paint=runes)
    stuff(m, "stone")
    m.mat("lava", "plain", ["#4a14a0", "#a050ff", "#e0b0ff"], 51, glow=("#d0a0ff", 9))
    m.box((-15, -15, 0), (15, 15, 6), "root", "stone", taper=.9)
    m.tube([(0, 0, 5, 13.6), (0, 0, 7, 13.2)], "root", "lava", 4, cap=(False, False))
    m.box((-10, -10, 6), (10, 10, 74), "root", "rune", taper=.62)
    m.tube([(0, 0, 74, 8.6), (0, 0, 86, .1)], "root", "rune", 4)


@model
def qdc_charred(m):
    """Chained between two posts, a little too near the fire."""
    m.mat("char", "bark", ["#0a0807", "#241c18", "#46382e", "#6c5a4a"], 52, glow=("#ff6a18", .05))
    m.mat("skull", "bark", ["#0c0908", "#2a211c", "#4c4038"], 53, paint=lambda rgb, g: skullface(rgb, g))
    m.mat("boot", "bark", ["#050404", "#14100e", "#2a211c"], 54); m.mat("belt", "bark", ["#050404", "#14100e"], 55)
    stuff(m, "iron", "black")
    body(m, "char", "char", head="skull", hands="char", bulk=.86)
    for y in (1, -1):
        m.tube([(0, y * 34, 0, 3), (0, y * 33, 66, 2.4)], "root", "iron", 6)
        m.ball((0, y * 33, 67), 3.4, "root", "iron", 4, 7)
        chain(m, (0, y * 32, 60), (9, y * 25, 41))
    puddle(m, 28, mat="black", seed=22)
    m.anim("still", 1, lambda t: dict(hips=(0, 8, 0, -3, 0, UP - 11), chest=(0, 22, 0), head=(12, 30, 0), arml=(118, 0, 0), armr=(-118, 0, 0), forel=(8, 0, 0), forer=(-8, 0, 0),
                                      legl=(7, -14, 0), legr=(-7, -10, 0), shinl=(0, 92, 0), shinr=(0, 88, 0)))


# ---------------------------------------------------------------------------
# On any floor
# ---------------------------------------------------------------------------
@model
def qdc_blood1(m):
    stuff(m, "gore")
    puddle(m, 34, seed=41, k=20)
    for i, (x, y, r) in enumerate(((38, 12, 7), (-30, 28, 5), (10, -42, 6), (46, -8, 3))):
        puddle(m, r, seed=50 + i, at=(x, y), k=9)


@model
def qdc_blood2(m):
    """Somebody was dragged."""
    stuff(m, "gore")
    puddle(m, 20, seed=42)
    v, uv = [], []
    for i in range(9):
        x = i * 11
        w = 8 - i * .6 + (i % 2) * 1.6
        c = 6 * math.sin(i * .6)
        v += [(x, c - w, .5), (x, c + w, .5)]
        uv += [(i / 8, .1), (i / 8, .9)]
    m.add(v, [t for i in range(8) for t in ((2 * i, 2 * i + 1, 2 * i + 2), (2 * i + 1, 2 * i + 3, 2 * i + 2))], uv, "root", "gore")
    puddle(m, 9, seed=43, at=(94, 0), k=10)


# ---------------------------------------------------------------------------
# Chests. Frame 0 shut, 1-9 opening, 9 open.
# ---------------------------------------------------------------------------
def opening(m, wide=-108):
    def lid(k):
        a = min(1, k * 1.25)
        a = a * a * (3 - 2 * a) + (.05 * math.sin((k - .8) * 15.7) if k > .8 else 0)
        return dict(lid=(0, wide * a, 0))
    m.frames = [(f"open{i}", lid(i / 9)) for i in range(10)]
    m.show = [0, 9]


def shine(m, x1, y1, x2, y2, z, cols=("#c07818", "#ffc848", "#fff0b0"), glow="#ffd870"):
    m.mat("shine", "plain", list(cols), 60, glow=(glow, 9))
    m.box((x1, y1, z - .6), (x2, y2, z), "root", "shine")


@model
def qdc_chest1(m):
    """Marine stores: a steel case with a lamp on the lock."""
    m.mat("case", "metal", ["#14170f", "#343c26", "#5a663f", "#829060"], 61, paint=lambda rgb, g: rgb.__setitem__((slice(28, 36), slice(None)), hexc("#b09028") * .8))
    stuff(m, "steel", "black")
    m.mat("lamp", "plain", ["#208018", "#70ff50"], 62, glow=("#90ff60", 9))
    m.bone("lid", "root", (-11, 0, 17))
    m.box((-12, -20, 0), (12, 20, 17), "root", "case")
    m.box((-10.5, -18.5, 16.5), (10.5, 18.5, 17.2), "root", "black")
    shine(m, -9, -17, 9, 17, 17.6, ("#2060a0", "#60c0ff", "#d0f0ff"), "#90d8ff")
    m.box((-12.4, -20.4, 17.6), (12.4, 20.4, 25), "lid", "case", taper=.92)
    for y in (-13, 13):
        m.box((-12.9, y - 2, 0), (12.9, y + 2, 17.4), "root", "steel")
        m.box((-13, y - 2, 17.6), (13, y + 2, 25.6), "lid", "steel", taper=.92)
    m.box((11.6, -3, 11), (14, 3, 20), "lid", "steel")
    m.ball((14, 0, 15.6), (.9, 1.6, 1.6), "lid", "lamp", 4, 6)
    opening(m)


@model
def qdc_chest2(m):
    """Oak and iron, the old-fashioned kind."""
    stuff(m, "plank", "iron", "black")
    m.mat("brass", "metal", ["#3a2408", "#7c5818", "#b88c30", "#e8c868"], 63)
    m.bone("lid", "root", (-11, 0, 15))
    m.box((-12, -19, 0), (12, 19, 15), "root", "plank")
    m.box((-10.5, -17.5, 14.5), (10.5, 17.5, 15.2), "root", "black")
    shine(m, -9, -16, 9, 16, 15.6)
    rows = [[(12 * math.cos(a), y, 15.6 + 9.5 * math.sin(a)) for a in np.linspace(0, math.pi, 9)] + [(-12, y, 15.4)] for y in (19, -19)]
    m._grid(rows, "lid", "plank")
    m._grid([[(x * .93, y * .97, 15.5 + (z - 15.5) * .9) for x, y, z in r] for r in rows[::-1]], "lid", "plank")
    for y in (-14, 0, 14):
        m.box((-12.6, y - 1.6, 0), (12.6, y + 1.6, 15.2), "root", "iron")
        rows = [[(12.7 * math.cos(a), yy, 15.6 + 10.3 * math.sin(a)) for a in np.linspace(0, math.pi, 9)] + [(-12.6, yy, 15.4)] for yy in (y + 1.6, y - 1.6)]
        m._grid(rows, "lid", "iron")
    m.box((12, -3.4, 9), (14.2, 3.4, 18), "lid", "brass")
    opening(m)


@model
def qdc_chest3(m):
    """Made of what there was to hand. It would rather stay shut."""
    stuff(m, "gut", "bone", "gore")
    m.mat("skin", "flesh", HIDE, 64)
    m.bone("lid", "root", (-11, 0, 14))
    m.ball((0, 0, 6), (15, 21, 9.0), "root", "skin", 7, 13, lumps=.05)
    shine(m, -8, -14, 8, 14, 17.0, ("#701010", "#e04028", "#ffb090"), "#ff7050")
    m.box((-9.5, -16, 12.4), (9.5, 16, 16.2), "root", "gore")
    m.ball((0, 0, 16.5), (15, 21, 9), "lid", "skin", 7, 13, lumps=.05, seed=4)
    for i in range(7):                                     # ribs for hoops, teeth for a clasp
        y = -15 + i * 5
        w = math.sqrt(1 - (y / 22) ** 2)
        m.tube([(-14 * w, y, 16, 1.0), (-9 * w, y, 24.4 * w + 2, 1.2), (5 * w, y, 25 * w + 1.4, 1.2), (15 * w, y, 18, 1.0), (16.4 * w, y, 11, .1)], "lid", "bone", 5)
    for i in range(6):
        y = -12.5 + i * 5
        m.tube([(14.6, y, 10, 1.3), (16.4, y, 18.4, .1)], "root", "bone", 5)
    opening(m, -96)


@model
def qdc_chest4(m):
    """Iron with the heat still in it."""
    m.mat("slab", "bark", ["#070608", "#1b171c", "#342d36", "#524a54"], 65)
    m.mat("seam", "plain", ["#a01804", "#ff6a10", "#ffd060"], 66, glow=("#ff9030", 9))
    stuff(m, "iron", "black")
    m.bone("lid", "root", (-12, 0, 16))
    m.box((-13, -20, 0), (13, 20, 15.6), "root", "slab", taper=1.0)
    m.box((-12, -19, 15.4), (12, 19, 16.4), "root", "seam")
    m.box((-14, -21, 16.4), (14, 21, 26), "lid", "slab", taper=.72)
    for y in (-15, 15):
        m.box((-13.8, y - 2.2, 0), (13.8, y + 2.2, 15.4), "root", "iron")
        m.box((-14.4, y - 2.2, 16.5), (14.4, y + 2.2, 26.7), "lid", "iron", taper=.72)
    for y in (1, -1):
        m.tube([(13, y * 5, 21, 1.6), (17, y * 7, 25, 1.2), (17, y * 6, 30, .1)], "lid", "iron", 6)
    m.ball((13.4, 0, 19), (2, 3, 3), "lid", "seam", 5, 8)
    opening(m)


# ---------------------------------------------------------------------------
# Traps
# ---------------------------------------------------------------------------
def spitter(m, skin, glow, teeth=True):
    """A face in the wall with its mouth open: the back is at x = 0, the mouth 40 up."""
    stuff(m, "iron", "black")
    m.mat("face", *skin)
    m.mat("hot", "plain", list(glow), 71, glow=(glow[1], 9))
    m.box((0, -20, 20), (5, 20, 64), "root", "iron", taper=1)
    m.ball((3, 0, 44), (11, 15, 17), "root", "face", 8, 12, lumps=.03)
    m.ball((9.6, 0, 38), (5.4, 8, 7), "root", "hot", 6, 10)
    m.tube([(9, 9.5, 41, 2.6), (12.4, 6, 47, 2.6), (13.6, 0, 48.6, 2.8), (12.4, -6, 47, 2.6), (9, -9.5, 41, 2.6)], "root", "face", 6)
    m.tube([(9, 9.5, 41, 2.6), (12.6, 6.4, 31.4, 2.6), (13.4, 0, 29.4, 2.8), (12.6, -6.4, 31.4, 2.6), (9, -9.5, 41, 2.6)], "root", "face", 6)
    for y in (1, -1):
        m.ball((11.8, y * 5.6, 54), (2.4, 2.8, 1.9), "root", "hot", 4, 7)
        m.tube([(10, y * 2, 57, 2), (12.6, y * 9, 58.6, 2.2)], "root", "face", 6)
        m.tube([(5, y * 10, 58, 3.0), (8, y * 17, 64, 2.2), (14, y * 19, 73, .1)], "root", "iron", 6)
        if teeth:
            for q in (2.2, 5.4):
                m.tube([(14, y * q, 46.6, 1.2), (14.6, y * q, 41.4, .1)], "root", "iron", 4)
                m.tube([(14, y * q, 31.4, 1.1), (14.6, y * q, 35.4, .1)], "root", "iron", 4)
    m.tube([(12, 0, 53, 1.6), (15.4, 0, 49.6, 2.2)], "root", "face", 6)


@model
def qdc_spit1(m):
    """The base has pipes instead of faces."""
    stuff(m, "steel", "iron", "black")
    m.mat("hazard", "plain", ["#8c7010", "#d8b828"], 72, paint=lambda rgb, g: rgb.__setitem__(np.add.outer(np.arange(64), np.arange(64)) % 16 < 8, hexc("#141210")))
    m.mat("hot", "plain", ["#a03808", "#ff9a28", "#ffe8a0"], 73, glow=("#ffb040", 9))
    m.box((0, -19, 22), (4, 19, 60), "root", "hazard")
    m.tube([(3, 0, 40, 13), (9, 0, 40, 12), (18, 0, 40, 9)], "root", "steel", 11)
    m.tube([(18, 0, 40, 8.8), (18.4, 0, 40, 5.8)], "root", "iron", 11, cap=(False, False))
    m.tube([(17.4, 0, 40, 6.4), (18.9, 0, 40, 5.9)], "root", "hot", 10)
    for y in (1, -1):
        m.tube([(4, y * 14, 26, 2), (9, y * 14, 40, 2), (4, y * 14, 56, 2)], "root", "iron", 6)


@model
def qdc_spit2(m):
    spitter(m, ("bark", ["#1a1a1e", "#3a3a42", "#62626c", "#8c8c96"], 70), ("#a03808", "#ff9a28", "#ffe8a0"))


@model
def qdc_spit3(m):
    spitter(m, ("flesh", ["#2a0c0c", "#6a2420", "#a04c3c", "#c88068"], 70), ("#801008", "#ff4a28", "#ffc090"))


@model
def qdc_spit4(m):
    spitter(m, ("metal", ["#0c0a0c", "#252026", "#453c46", "#6e626e"], 70), ("#a01804", "#ff7a18", "#ffe080"))


@model
def qdc_plate(m):
    """Frame 0 waiting, 1 trodden on."""
    stuff(m, "iron", "stone")
    m.mat("top", "metal", ["#2c2620", "#5e5140", "#8c7c60", "#b8a884"], 74)
    m.bone("pad", "root", (0, 0, 0))
    m.box((-30, -30, 0), (30, 30, 1.2), "root", "iron")
    m.box((-25, -25, .6), (25, 25, 5.0), "pad", "top", taper=.94)
    for x in (-1, 1):
        for y in (-1, 1):
            m.ball((x * 19, y * 19, 5), (2.4, 2.4, 1.2), "pad", "iron", 3, 7)
    m.box((-9, -9, 4.4), (9, 9, 5.8), "pad", "iron", turn=(0, 0, 45))
    m.frames = [("up", {}), ("down", dict(pad=(0, 0, 0, 0, 0, -3.8)))]


@model
def qdc_press(m):
    """One half of a crusher: the spikes point along +x. 50 deep, 116 wide, 104 high."""
    stuff(m, "iron", "steel", "gore")
    m.mat("block", "bark", ["#141318", "#2f2d35", "#504d58", "#78747f"], 75)
    m.box((-50, -58, 1), (-6, 58, 104), "root", "block")
    m.box((-7, -58, 1), (0, 58, 104), "root", "iron")
    for z in (14, 38, 62, 86):
        for y in (-44, -22, 0, 22, 44):
            y2 = y + (11 if z in (38, 86) else 0) * (1 if y < 44 else 0)
            m.tube([(0, y2, z, 3.6), (13, y2, z, .1)], "root", "steel", 5)
    for y, z, r in ((-20, 50, 13), (18, 30, 10), (30, 66, 8)):
        m.ball((.2, y, z), (.8, r, r * 1.2), "root", "gore", 4, 9, lumps=.2)


@model
def qdc_vent(m):
    """A grate with fire under it."""
    stuff(m, "iron")
    m.mat("hot", "plain", ["#3a0c04", "#a03008", "#ff8a20"], 76, glow=("#ff7818", .35))
    m.box((-24, -24, 0), (24, 24, .8), "root", "hot")
    for k in (-24, 24):
        m.box((k - 3, -27, 0), (k + 3, 27, 3), "root", "iron"); m.box((-27, k - 3, 0), (27, k + 3, 3), "root", "iron")
    for i in range(5):
        y = -16 + i * 8
        m.box((-23, y - 1.4, .6), (23, y + 1.4, 2.4), "root", "iron")


@model
def qdc_coil(m):
    """One end of a fence made of lightning."""
    stuff(m, "steel", "iron")
    m.mat("copper", "metal", ["#2a1408", "#6a3818", "#a8643a", "#dc9c68"], 77)
    m.mat("spark", "plain", ["#4090ff", "#c0e8ff"], 78, glow=("#c0f0ff", 9))
    m.box((-10, -10, 0), (10, 10, 10), "root", "steel", taper=.8)
    m.tube([(0, 0, 10, 3), (0, 0, 52, 3)], "root", "iron", 7)
    for i in range(6):
        z = 14 + i * 6
        m.tube([(0, 0, z, 7 - i * .4), (0, 0, z + 2.6, 7 - i * .4)], "root", "copper", 9)
    m.ball((0, 0, 56), 6, "root", "spark", 6, 9)


@model
def qdc_snap(m):
    """A mouth in the floor. Frame 0 nearly shut and breathing, 1-4 gaping, 5-8 the bite."""
    stuff(m, "gut", "bone")
    m.mat("throat", "flesh", ["#0c0203", "#3a0608", "#6a1010"], 79, glow=("#c02008", .06))
    n = 18
    ring = lambda r, z: [(r * math.cos(i * math.tau / n), r * math.sin(i * math.tau / n), z) for i in range(n)]
    m._grid([ring(r, z) for r, z in ((52, 0), (46, 6), (38, 8), (31, 3))], "root", "gut", cap=(False, False))
    m._grid([ring(r, z) for r, z in ((32, 4), (22, 1.2), (.2, .8))], "root", "throat", cap=(False, False))
    for i in range(14):
        a = i * math.tau / 14
        c, s = math.cos(a), math.sin(a)
        b = m.bone(f"t{i}", "root", (c * 36, s * 36, 4))
        m.tube([(c * 36, s * 36, 3, 4.0), (c * 34, s * 34, 16, 3.0), (c * 27, s * 27, 30, .1)], b, "bone", 6)

    def teeth(k):                                          # k: 0 lying outwards, 1 closed over the middle
        f = {}
        for i in range(14):
            a = i * math.tau / 14
            q = -44 + 100 * k
            f[f"t{i}"] = rot(-math.sin(a) * 0, 0, math.degrees(a)) @ rot(0, -q, 0) @ rot(0, 0, -math.degrees(a))
        return f
    m.frames = [(f"f{i}", teeth(k)) for i, k in enumerate((.02, .0, -.05, -.12, -.18, .4, .85, 1.0, .9, .6, .3))]
    m.show = [0, 7]


# ---------------------------------------------------------------------------
# Round 12: more to look at
# ---------------------------------------------------------------------------
def around(n, r, z=0, start=0.0):
    return [(r * math.cos(start + i * math.tau / n), r * math.sin(start + i * math.tau / n), z) for i in range(n)]


def candle(m, x, y, z, h, r=1.7):
    m.tube([(x, y, z, r * 1.15), (x, y, z + h, r)], "root", "wax", 6)
    m.tube([(x, y, z + h, r * .55), (x, y, z + h + 1.6, r * .65), (x, y, z + h + 4.4, .1)], "root", "flame", 5)


def candles(m):
    m.mat("wax", "plain", ["#8a7650", "#c8b484", "#ece0bc"], 36)
    m.mat("flame", "plain", ["#ff9020", "#ffe08a"], 37, glow=("#ffc850", 9))


@model
def qdc_valve(m):
    """Pipes, and the wheel that nobody turned in time."""
    stuff(m, "steel", "iron")
    m.mat("pipe", "metal", ["#1c1410", "#4a3426", "#7a5a40", "#a8845e"], 60)
    m.mat("wheel", "metal", ["#2a0806", "#70180e", "#a83420", "#d06848"], 61)
    for y, r, top in ((-20, 5.5, 84), (-7, 4, 66), (18, 6.5, 84)):
        m.tube([(-9, y, 0, r), (-9, y, top, r)], "root", "pipe", 9)
        for z in (3, 34, 62):
            m.tube([(-9, y, z, r + 1.8), (-9, y, z + 3, r + 1.8)], "root", "steel", 9)
    m.tube([(-9, -20, 26, 4), (-9, 18, 26, 4)], "root", "pipe", 8)
    m.tube([(-9, -7, 66, 4), (-9, 5, 71, 4), (-9, 18, 71, 4)], "root", "pipe", 8)
    m.tube([(-9, 0, 26, 2.6), (5, 0, 26, 1.8)], "root", "iron", 6)
    ring = around(12, 9)
    m.tube([(5, a, 26 + b, 1.3) for a, b, _ in ring + ring[:1]], "root", "wheel", 5, up=(1, 0, 0))
    for a, b, _ in around(4, 9):
        m.tube([(5, 0, 26, 1.0), (5, a, 26 + b, 1.0)], "root", "wheel", 4)
    m.tube([(-9, 18, 46, 3.4), (2, 18, 49, 2.8)], "root", "steel", 7)           # where it leaks


@model
def qdc_servers(m):
    """Still thinking about something."""
    stuff(m, "steel", "black")

    def lights(rgb, g):
        rng = np.random.default_rng(62)
        rgb[:] = hexc("#0a0b0e")
        for y in range(3, 60, 7):
            rgb[y:y + 5, 3:61] = hexc("#1e2128")
            rgb[y + 4, 3:61] = hexc("#3a3e48")
            for x in range(6, 58, 4):
                if rng.random() < .5:
                    rgb[y + 1:y + 3, x:x + 2] = hexc(("#ff3010", "#40ff60", "#ffb020", "#40a0ff")[int(rng.integers(0, 4))])
                    g[y + 1:y + 3, x:x + 2] = True
    m.mat("lights", "plain", ["#0a0b0e", "#1e2128"], 62, paint=lights)
    for y, top in ((-18, 74), (0, 74), (18, 68)):
        m.box((-14, y - 8.4, 0), (4, y + 8.4, top), "root", "steel")
        m.box((3.4, y - 7, 5), (5, y + 7, top - 4), "root", "lights")
    for i in range(4):
        m.tube([(4, 12 + i * 2, 60, .8), (13 + i, 15 + i * 2, 30, .8), (12 + i * 3, 10 + i * 5, .9, .8), (24 + i, 4 + i * 8, .8, .8)], "root", "black", 4)


@model
def qdc_worklamp(m):
    """Set up by whoever was still working on the evacuation."""
    stuff(m, "steel", "black")
    m.mat("yellow", "metal", ["#3a2c08", "#8a6a14", "#c89c24", "#e8c860"], 63)
    m.mat("bulb", "plain", ["#fff0c0", "#ffffff"], 64, glow=("#fff4d0", 9))
    for x, y, _ in around(3, 15):
        m.tube([(0, 0, 26, 1.2), (x, y, 0, 1.2)], "root", "yellow", 5)
    m.tube([(0, 0, 22, 1.5), (0, 0, 52, 1.2)], "root", "steel", 6)
    m.tube([(0, -13, 52, 1.2), (0, 13, 52, 1.2)], "root", "steel", 5)
    for y in (-9, 9):
        m.box((-4, y - 7, 47), (3, y + 7, 58), "root", "yellow", turn=(0, 14, 0))
        m.box((3, y - 5.6, 47), (4, y + 5.6, 56), "root", "bulb", turn=(0, 14, 0))
    m.tube([(0, 0, 24, .7), (8, -6, 6, .7), (18, -8, .8, .7), (30, 4, .8, .7)], "root", "black", 4)


@model
def qdc_banner(m):
    """The colours of the thing they went down there for."""
    def cloth(rgb, g):
        rgb[:3] = rgb[61:] = hexc("#8a6a20")
        rgb[:, 20:23] = hexc("#8a6a20"); rgb[:, 41:44] = hexc("#8a6a20")
        for y in range(16, 46):                                    # an eye, looking down
            for x in range(23, 41):
                u, v = (x - 31.5) / 8.0, (y - 30) / 11.0
                if u * u + v * v < 1:
                    rgb[y, x] = hexc("#c8a848")
                if (u * 1.7) ** 2 + (v * 1.5) ** 2 < 1:
                    rgb[y, x] = hexc("#1a0404")
                if (u * 5) ** 2 + (v * 1.9) ** 2 < 1:
                    rgb[y, x] = hexc("#f0d880")
    m.mat("cloth", "muscle", ["#1c0406", "#4a0a10", "#78141a", "#96282a"], 65, paint=cloth)
    m.mat("back", "muscle", ["#1c0406", "#4a0a10", "#5c0e14"], 66)
    stuff(m, "iron")
    m.tube([(3, -21, 104, 1.5), (3, 21, 104, 1.5)], "root", "iron", 6)
    for y in (-21, 21):
        m.ball((3, y, 104), 2.8, "root", "iron", 5, 7)
        m.tube([(-1, y * .8, 104, 1.1), (3, y * .8, 104, 1.1)], "root", "iron", 5)
    # Three lengths of cloth, so that it can stir
    b = "root"
    for i, (z1, z2) in enumerate(((104, 78), (78, 52), (52, 27))):
        b = m.bone(f"c{i}", b, (3, 0, z1))
        rows = [[(3.6 + .8 * math.sin(k * 1.3 + z * .1), 17.0 - k * 34 / 8, z - (0 if z > 28 else (k * 7 % 5) * 2.2)) for k in range(9)] for z in (z1, z2)]
        front = [r + [(2.2, p[1], p[2]) for p in r[::-1]] for r in rows]
        m._grid(front, b, "cloth", vspan=(.02 + i * .32, .34 + i * .32), uspan=(.33, 1.0), cap=(False, False))
    m.anim("stir", 14, lambda t: dict(c0=(0, 1.5 * W(t), 0), c1=(0, 3 * W(t, 1, .12), 0), c2=(1.5 * W(t, 1, .1), 5 * W(t, 1, .24), 0)))
    m.loop = .16


@model
def qdc_statue(m):
    """The mason was told what the face looked like and left it out."""
    stuff(m, "stone", "black")
    m.mat("robe", "stone", ["#1b1c20", "#3a3c44", "#5c606a", "#868a94"], 67)
    m.mat("eye", "plain", ["#40c8ff", "#c0f4ff"], 68, glow=("#60d0ff", 9))
    m.box((-15, -15, 0), (15, 15, 8), "root", "stone", taper=.92)
    m.box((-12, -12, 8), (12, 12, 14), "root", "stone", taper=.94)
    m.tube([(0, 0, 14, 10.5), (0, 0, 24, 8.6), (-.5, 0, 42, 7.6), (-1, 0, 54, 9.4), (-.5, 0, 60, 8), (0, 0, 63, 3)], "root", "robe", 11)
    m.ball((.8, 0, 67), (6.4, 6.2, 7.6), "root", "robe", 7, 10)                              # the hood
    m.ball((4.4, 0, 66), (3.4, 4.0, 5.2), "root", "black", 6, 8)
    for y in (-1.7, 1.7):
        m.ball((7.6, y, 67), (.7, .9, .7), "root", "eye", 4, 6)
    for k in (-1, 1):
        m.tube([(0, k * 8.6, 55, 4.2), (4, k * 9.8, 45, 4.0), (10, k * 2.6, 41, 3.4)], "root", "robe", 7)
    m.box((9.2, -1.8, 16), (10.8, 1.8, 47), "root", "stone")                                # both hands on a sword
    m.box((8.4, -7, 45), (11.6, 7, 48), "root", "stone")
    m.tube([(10, 0, 48, 1.4), (10, 0, 57, 1.4)], "root", "stone", 6)


@model
def qdc_candles(m):
    """Somebody comes by and lights them again."""
    stuff(m, "iron")
    candles(m)
    for x, y, _ in around(3, 10, 0, .4):
        m.tube([(0, 0, 8, 1.3), (x, y, 0, 1.6)], "root", "iron", 5)
    m.tube([(0, 0, 5, 1.7), (0, 0, 46, 1.3)], "root", "iron", 6)
    m.ball((0, 0, 26), 3, "root", "iron", 5, 7)
    for i, (x, y, _) in enumerate(around(5, 12)):
        m.tube([(0, 0, 34, 1.1), (x * .7, y * .7, 32, 1.1), (x, y, 40, 1.1)], "root", "iron", 5)
        m.tube([(x, y, 40, 2.6), (x, y, 41.4, 3.0)], "root", "iron", 7)
        candle(m, x, y, 41, 5 + (i * 3) % 5)
    candle(m, 0, 0, 46, 9, 2.0)
    for x, y, h in ((13, 9, 5), (-12, 12, 8), (2, -15, 4)):
        candle(m, x, y, 0, h, 2.2)


@model
def qdc_altar(m):
    """What is on it changes. What it is for doesn't."""
    stuff(m, "stone", "bone", "gore", "gut")
    candles(m)
    m.mat("skull", "plain", BONE, 31, paint=skullface)
    m.mat("wet", "plain", ["#3a0406", "#7a0a0a", "#b01810"], 69, glow=("#600404", .3))
    m.box((-14, -30, 0), (14, 30, 5), "root", "stone")
    m.box((-10, -25, 5), (10, 25, 24), "root", "stone", taper=.86)
    m.box((-14, -30, 24), (14, 30, 29), "root", "stone")
    for y in (-16, 0, 16):
        m.ball((10.4, y, 14), (4, 4.4, 5.4), "root", "skull", 6, 9)
    m.tube([(0, 0, 29, 5), (0, 0, 33, 10), (0, 0, 35, 11)], "root", "bone", 11, cap=(True, False))
    m.tube([(0, 0, 33.6, 9.8), (0, 0, 34, 9.8)], "root", "wet", 11)
    for y, z in ((-6, 6), (3, 0), (9, 10)):                               # it runs down the front
        m.tube([(9, y * .5, 34.6, 1.4), (14.2, y, 29, 1.5), (14.5, y, 24, 1.3), (14.3, y, z + 8, .5)], "root", "wet", 5)
    for y, h in ((-26, 9), (-21, 5), (26, 7), (20, 11)):
        candle(m, -4 if h > 6 else 5, y, 29, h, 2.0)
    m.ball((5, -13, 30.6), (3.4, 4.2, 2.6), "root", "gut", 5, 8, lumps=.2)
    puddle(m, 28, seed=70, at=(12, 0))


@model
def qdc_heart(m):
    """It is not clear whose, or how large the rest of them is."""
    stuff(m, "gore", "bone")
    m.mat("meat", "muscle", ["#2a0406", "#74100e", "#b0281c", "#e06a4c"], 71, glow=("#400404", .25))
    m.mat("vein", "flesh", ["#14060e", "#3a1026", "#6a2440", "#94405c"], 72)
    for i, (x, y, _) in enumerate(around(7, 26, 0, .3)):
        m.tube([(x, y, 0, 3.0), (x * .92, y * .92, 16, 2.6), (x * .66, y * .66, 34, 2.0), (x * .3, y * .3, 46 + i % 3 * 3, .2)], "root", "bone", 6)
    b = m.bone("heart", "root", (0, 0, 25))
    m.ball((1, 0, 25), (13, 14, 15), b, "meat", 9, 13, lumps=.12, seed=5)
    m.ball((3, -7, 33), (8, 8, 8), b, "meat", 6, 9, lumps=.1)
    m.tube([(0, 3, 36, 4.4), (1, 6, 46, 4.0), (-4, 13, 50, 3.6), (-9, 18, 44, 3.0)], b, "vein", 8)
    m.tube([(0, -5, 38, 3.4), (-4, -8, 48, 3.0), (-10, -12, 50, 2.6)], b, "vein", 7)
    for a in (.2, 1.3, 2.6, 3.7, 5.0):
        c, s = math.cos(a), math.sin(a)
        m.tube([(c * 10, s * 11, 16, 2.0), (c * 18, s * 18, 5, 1.7), (c * 34, s * 34, .8, 1.2), (c * 44 + s * 8, s * 44 - c * 8, .6, .3)], "root", "vein", 6)
    puddle(m, 24, seed=73)
    # Two knocks and a rest. The bone can only turn and move, so it lurches.
    beat = (0, 3.4, .8, 2.4, .4, 0, 0, 0, 0)
    m.anim("beat", 9, lambda t: dict(heart=(beat[int(t * 9 + .5) % 9] * 1.6, -beat[int(t * 9 + .5) % 9] * 1.2, 0, 0, 0, beat[int(t * 9 + .5) % 9])))
    m.loop = .11


@model
def qdc_crystal(m):
    """It grew in the time it took to read the first report."""
    stuff(m, "stone")

    def veins(rgb, g):
        """Hot at the root, and lit from inside along the edges."""
        for y in range(64):
            k = y / 63
            rgb[y] = np.array(hexc("#1c0844")) * k + np.array(hexc("#b070ff")) * (1 - k)
        for x in range(1, 64, 12):
            rgb[:, x:x + 2] = hexc("#e0c8ff"); g[:, x:x + 2] = True
        g[:14] = True
    m.mat("shard", "plain", ["#1c0844", "#5020a8", "#9858f0", "#d8b8ff"], 74, paint=veins)
    m.mat("cold", "metal", ["#0c0a18", "#241c3c", "#443866", "#7864a0"], 75)
    m.ball((0, 0, 1), (20, 18, 7), "root", "stone", 6, 11, lumps=.22, seed=8)
    rng = np.random.default_rng(76)
    for i in range(11):
        a, lean = i * 2.4, .16 + i * .055
        h = 62 - i * 4.4 + rng.uniform(-4, 4)
        c, s = math.cos(a), math.sin(a)
        r = 6.4 - i * .32
        x, y = c * i * 1.1, s * i * 1.1
        m.tube([(x, y, 1, r * .8), (x + c * h * lean * .75, y + s * h * lean * .75, h * .78, r), (x + c * h * lean, y + s * h * lean, h, .1)], "root", "shard" if i % 3 != 1 else "cold", 5)


@model
def qdc_idol(m):
    """Every one of them is facing the same way, whichever way you turn it."""
    m.mat("idol", "bark", ["#0a0c0c", "#1e2624", "#38443e", "#5c6c60"], 77)
    m.mat("eye", "plain", ["#ff5010", "#ffd060"], 78, glow=("#ff9030", 9))
    stuff(m, "stone")
    m.box((-14, -14, 0), (14, 14, 9), "root", "stone", taper=.86)
    m.ball((-1, 0, 22), (11, 12, 14), "root", "idol", 8, 12, lumps=.05)
    m.ball((2, 0, 43), (10, 10.5, 12), "root", "idol", 8, 12, lumps=.04)
    for y in (-4.6, 4.6):
        m.ball((10.2, y, 45), (1.8, 2.6, 1.6), "root", "eye", 5, 7)
    m.ball((11.6, 0, 50), (1.4, 1.6, 2.2), "root", "eye", 5, 7)
    for i in range(7):                                                      # where a mouth would be
        y = (i - 3) * 2.5
        m.tube([(9, y, 39, 2.1), (14, y * 1.2, 32, 1.9), (13 + (i % 3), y * 1.5, 22, 1.5), (16 + (i * 5 % 4), y * 1.7 + (i % 2) * 2, 13 + i % 2 * 3, .4)], "root", "idol", 6)
    for k in (-1, 1):
        m.tube([(0, k * 10, 31, 3.6), (8, k * 13, 24, 3.2), (12, k * 9, 14, 2.8), (13, k * 6, 9.6, 2.2)], "root", "idol", 7)
        m.tube([(-6, k * 6, 34, 1.2), (-14, k * 17, 54, 1.4), (-12, k * 24, 38, 1.0), (-9, k * 22, 22, .3)], "root", "idol", 5, flat=.4)


@model
def qdc_sigil(m):
    """Drawn on the floor, by someone who knew when to stop."""
    m.mat("line", "plain", ["#a01804", "#ff5a18", "#ffb050"], 79, glow=("#ff6820", 9))
    z = .5

    def stroke(pts, w=1.3):
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            d = math.hypot(x2 - x1, y2 - y1) or 1
            nx, ny = -(y2 - y1) / d * w, (x2 - x1) / d * w
            m.add([(x1 + nx, y1 + ny, z), (x2 + nx, y2 + ny, z), (x2 - nx, y2 - ny, z), (x1 - nx, y1 - ny, z)], [(0, 1, 2), (0, 2, 3)],
                  [(.1, .1), (.9, .1), (.9, .9), (.1, .9)], "root", "line")
    circle = lambda n, r, a=0.0: [p[:2] for p in around(n, r, 0, a)]
    for n, r, w in ((36, 60, 1.6), (36, 53, .9), (24, 25, 1.2)):
        c = circle(n, r)
        stroke(c + c[:1], w)
    star = circle(7, 53)
    stroke([star[i * 3 % 7] for i in range(8)], 1.3)
    rng = np.random.default_rng(80)
    for i in range(14):                                                     # letters, if they are letters
        a = i * math.tau / 14 + .22
        c, s = math.cos(a), math.sin(a)
        p = [(rng.uniform(-3, 3), rng.uniform(-3, 3)) for _ in range(4)]
        stroke([(c * (43 + u) - s * v, s * (43 + u) + c * v) for u, v in p], .8)
    stroke([(-9, 0), (0, 6), (9, 0), (0, -6), (-9, 0)], 1.2)


# ---------------------------------------------------------------------------
# Furniture for the places in tools/plans.py. Long things run along y.
# ---------------------------------------------------------------------------
@model
def qdc_bunk(m):
    """Two up, two down, and nobody made theirs."""
    stuff(m, "steel", "gore")
    m.mat("sheet", "cloth", ["#1c1e18", "#3c4032", "#606650", "#8a8e74"], 100)
    m.mat("pillow", "cloth", ["#3c3a34", "#726e62", "#a09a88"], 101)
    for x in (-23, 23):
        for y in (-12, 12):
            m.box((x - 1, y - 1, 0), (x + 1, y + 1, 50), "root", "steel")
    for z, slip in ((13, 0), (39, 5)):
        m.box((-23, -12, z), (23, 12, z + 2), "root", "steel")
        m.box((-22, -11, z + 2), (22, 11, z + 6), "root", "sheet")
        m.ball((-17, 0, z + 7), (4.5, 8, 2.2), "root", "pillow", 5, 8)
        m.ball((6, slip, z + 6), (14, 10, 2.6), "root", "sheet", 5, 9, lumps=.25, seed=int(z))
        m.box((2, 11 + slip * .2, z - 9), (16, 12.6, z + 5), "root", "sheet", taper=.8)
    m.ball((-4, -3, 21.2), (7, 6, .8), "root", "gore", 3, 9, lumps=.3)


@model
def qdc_mess(m):
    """A long table and its benches. Dinner was interrupted."""
    stuff(m, "plank", "iron", "gore", "bone", "gut")
    m.box((-10, -48, 24), (10, 48, 27), "root", "plank")
    for y in (-38, 38):
        m.box((-8, y - 2, 0), (8, y + 2, 24), "root", "plank")
    for x in (-18, 18):
        m.box((x - 4, -44, 12), (x + 4, 44, 14), "root", "plank")
        for y in (-36, 36):
            m.box((x - 3, y - 1.5, 0), (x + 3, y + 1.5, 12), "root", "plank")
    rng = np.random.default_rng(103)
    for i in range(8):
        x, y = (-5 if i % 2 else 5), -40 + i * 11 + rng.uniform(-3, 3)
        m.tube([(x, y, 27, 3.4), (x, y, 27.8, 4)], "root", "iron", 9)
        if i % 3:
            m.ball((x, y, 28.2), (2.4, 2.6, 1.6), "root", ("gut", "gore")[i % 2], 4, 7, lumps=.3, seed=i)
        else:
            m.tube([(x - 3, y, 28.4, .9), (x + 3, y + 2, 28.6, .7)], "root", "bone", 5)
    m.ball((2, 8, 27.3), (7, 12, .5), "root", "gore", 3, 10, lumps=.3)


@model
def qdc_slab(m):
    """They were still awake for some of it."""
    stuff(m, "steel", "iron")
    m.box((-24, -11, 18), (24, 11, 21), "root", "steel")
    m.box((-5, -6, 0), (5, 6, 18), "root", "iron", taper=.8)
    flayed(m)
    for x in (-13, 15):
        m.tube([(x, -11.5, 21, 1), (x, -7, 27.6, 1), (x, 7, 27.6, 1), (x, 11.5, 21, 1)], "root", "iron", 4, flat=.5)
    m.tube([(-20, 14, 0, 1.2), (-20, 14, 52, 1), (-10, 6, 58, 1), (-2, 2, 56, 1)], "root", "steel", 5)
    m.mat("bulb", "plain", ["#fff0c0", "#ffffff"], 64, glow=("#fff4d0", 9))
    m.tube([(-2, 2, 57, 5), (-2, 2, 54, 6.5)], "root", "steel", 9)
    m.tube([(-2, 2, 53.8, 5.4), (-2, 2, 53.4, 5.4)], "root", "bulb", 9)
    puddle(m, 26, seed=105, at=(4, 4))
    m.anim("twitch", 8, lambda t: dict(hips=(0, -90, 0, -1, 0, 24), chest=(3 * W(t), -4 - 3 * abs(W(t, 2)), 0), head=(20 * W(t), -8, 0), arml=(12, -6 + 5 * W(t, 2), 0), armr=(-12, -6, 0),
                                       forel=(0, -8, 0), forer=(0, -14 * abs(W(t, 2, .2)), 0), legl=(4, 0, 0), legr=(-4, -5 * abs(W(t, 1, .1)), 0), shinl=(0, 4, 0), shinr=(0, 8, 0)))
    m.loop = .14


@model
def qdc_reactor(m):
    """The heart of the outpost. It should not be that colour."""
    stuff(m, "steel", "iron", "black")
    m.mat("core", "plain", ["#1c8c28", "#50e060", "#c8ffb0"], 106, glow=("#b0ff90", 9))
    m.mat("band", "metal", ["#2c2408", "#6a5814", "#a48c28", "#d0bc50"], 47)
    m.tube([(0, 0, 0, 34), (0, 0, 8, 31)], "root", "steel", 14)
    m.tube([(0, 0, 8, 22), (0, 0, 14, 17)], "root", "iron", 14)
    m.tube([(0, 0, 78, 17), (0, 0, 88, 24), (0, 0, 104, 21)], "root", "steel", 14)
    m.tube([(0, 0, 14, 9), (0, 0, 46, 11), (0, 0, 78, 9)], "root", "core", 10)
    for i in range(6):
        c, s_ = math.cos(i * math.tau / 6), math.sin(i * math.tau / 6)
        m.tube([(c * 28, s_ * 28, 6, 3), (c * 19, s_ * 19, 28, 2.4), (c * 19, s_ * 19, 64, 2.4), (c * 23, s_ * 23, 90, 3)], "root", "steel", 5)
        m.tube([(c * 31, s_ * 31, 3, 2), (c * 40, s_ * 40, 1.4, 1.6)], "root", "black", 5)
    for k in range(3):
        m.bone(f"r{k}", "root", (0, 0, 0))
        n = 18
        pts = [(math.cos(i * math.tau / n) * 14, math.sin(i * math.tau / n) * 14, 0, 1.5) for i in range(n + 1)]
        m.tube(pts, f"r{k}", "band", 4)
    m.anim("hum", 16, lambda t: {f"r{k}": (6 * W(t, 1, k / 3), 6 * W(t, 1, k / 3 + .25), 0, 0, 0, 46 + (k - 1) * 14 + 9 * W(t, 1, k * .21)) for k in range(3)})
    m.loop = .07


@model
def qdc_rack(m):
    """Mostly empty."""
    stuff(m, "plank", "steel", "iron")
    m.box((-4, -26, 0), (4, 26, 5), "root", "plank")
    for y in (-26, 26):
        m.box((-4, y - 2, 0), (0, y + 2, 58), "root", "plank")
    for z in (24, 48):
        m.box((-4, -26, z), (-1, 26, z + 4), "root", "plank")
    m.tube([(1.5, -17, 5, 1.1), (.4, -17, 56, 1.1)], "root", "plank", 5)
    m.box((-.4, -24, 46), (1.6, -17, 58), "root", "steel", taper=.7)
    m.box((0, -5, 14), (1.4, -1, 52), "root", "steel", taper=.6)
    m.box((-1, -8, 11), (2.4, 2, 13.6), "root", "iron")
    m.tube([(.7, -3, 4, 1), (.7, -3, 12, 1)], "root", "plank", 5)
    m.tube([(3, 11, 5, 1.0), (.6, 14, 62, 1.0)], "root", "plank", 5)
    m.tube([(.6, 14, 60, 2.2), (.2, 14.6, 72, .1)], "root", "steel", 5)


@model
def qdc_pew(m):
    """Worn smooth by kneeling."""
    stuff(m, "plank", "gore")
    m.box((-8, -48, 13), (6, 48, 15.4), "root", "plank")
    m.box((-10, -48, 15), (-7.6, 48, 34), "root", "plank")
    for y in (-48, 0, 48):
        m.box((-10, y - 1.6, 0), (6, y + 1.6, 15 if y == 0 else 26), "root", "plank")
    m.box((9, -46, 6), (14, 46, 8), "root", "plank")
    for y in (-40, 40):
        m.box((9, y - 1, 0), (13, y + 1, 6), "root", "plank")
    m.ball((-1, 22, 15.6), (6, 12, .5), "root", "gore", 3, 9, lumps=.3)


@model
def qdc_shelf(m):
    """Some of the books are bound in something else."""
    stuff(m, "plank", "hide", "bone")

    def books(rgb, g):
        rng = np.random.default_rng(110)
        rgb[:] = hexc("#0c0806")
        for y in range(0, 42, 20):
            x = 0
            while x < 62:
                w, h = int(rng.integers(3, 7)), int(rng.integers(12, 19))
                c = np.array(hexc(("#5a1c14", "#2c3a24", "#54401c", "#2a2436", "#7c5a44", "#1c2c38")[int(rng.integers(0, 6))])) * rng.uniform(.7, 1.3)
                rgb[y + 20 - h:y + 20, x:x + w] = np.clip(c, 0, 255)
                rgb[y + 20 - h:y + 20, x] = np.clip(c * .5, 0, 255)
                rgb[y + 23 - h, x:x + w] = np.clip(c * 1.8, 0, 255)
                x += w + int(rng.random() < .12) * 4
            rgb[y + 20:y + 21] = hexc("#5c3f24")
    m.mat("books", "plain", ["#0c0806", "#5a1c14"], 110, paint=books)
    m.box((-9, -46, 0), (-6, 46, 80), "root", "plank")
    for y in (-46, -15.4, 15.4, 46):
        m.box((-9, y - 1.5, 0), (8, y + 1.5, 82), "root", "plank")
    for z in (0, 27, 53, 79):
        m.box((-9, -46, z), (8, 46, z + 2.4), "root", "plank")
    for k in range(3):
        y = -30.7 + k * 30.7
        m.box((-6, y - 14, 2.4), (5, y + 14, 79), "root", "books")
    m.ball((7, -30, 32), 3.4, "root", "bone", 5, 8)


@model
def qdc_font(m):
    """It fills itself."""
    stuff(m, "stone", "gore", "bone")
    m.tube([(0, 0, 0, 22), (0, 0, 6, 20)], "root", "stone", 8)
    m.tube([(0, 0, 6, 9), (0, 0, 18, 7), (0, 0, 26, 12)], "root", "stone", 8)
    m.tube([(0, 0, 26, 14), (0, 0, 31, 25), (0, 0, 37, 26)], "root", "stone", 12)
    m.bone("b", "root", (0, 0, 0))
    m.tube([(0, 0, 36.6, 23), (0, 0, 37.6, 23)], "b", "gore", 14)
    for i in range(5):
        a = i * 1.3 + .4
        c, s_ = math.cos(a), math.sin(a)
        m.tube([(c * 24, s_ * 24, 37, 2.4), (c * 26.6, s_ * 26.6, 32, 1.8), (c * 20, s_ * 20, 26, 1.4), (c * 12, s_ * 12, 20 - i * 2, 1.0)], "root", "gore", 5)
    for k in range(3):
        m.bone(f"u{k}", "root", (0, 0, 0))
        m.ball((-8 + k * 8, (k % 2) * 9 - 4, 36), (3.4, 3.4, 2.6), f"u{k}", "gore", 5, 8)
    puddle(m, 34, seed=113)
    m.anim("fill", 12, lambda t: dict(b=(0, 0, 0, 0, 0, .6 * W(t)), **{f"u{k}": (0, 0, 0, 0, 0, 2.4 * W(t, 1, k / 3)) for k in range(3)}))
    m.loop = .1


# ---------------------------------------------------------------------------
# The Hollow Star
# ---------------------------------------------------------------------------
VOID = ["#050409", "#141020", "#2a2340", "#4c4268"]
PALE = ["#241e2c", "#5c5264", "#948a98", "#cdc4cc"]


def eye(rgb, g):
    """An iris in the middle of the skin's front half, and veins running to it."""
    rng = np.random.default_rng(120)
    y, x = np.mgrid[0:64, 0:64]
    rgb[:] = hexc("#c8bcae")
    for i in range(26):
        a, px, py = rng.uniform(0, math.tau), 32.0, 32.0
        px += math.cos(a) * 12; py += math.sin(a) * 12
        for _ in range(26):
            a += rng.normal(0, .3)
            px += math.cos(a); py += math.sin(a)
            if 0 <= px < 64 and 0 <= py < 64:
                rgb[int(py), int(px)] = hexc("#a02424")


@model
def qdc_watcher(m):
    """It was already looking at you when you came in."""
    m.mat("stalk", "flesh", VOID, 121)
    m.mat("lid", "flesh", ["#1c1020", "#442a48", "#7a5474", "#a88098"], 122)
    m.mat("white", "plain", ["#a89c90", "#e0d4c4"], 123, paint=eye)
    m.mat("iris", "plain", ["#7020ff", "#c080ff"], 124, glow=("#c890ff", 9))
    stuff(m, "black")
    m.ball((0, 0, 2), (15, 16, 7), "root", "stalk", 6, 11, lumps=.2, seed=3)
    m.bone("s", "root", (0, 0, 4)); m.bone("e", "s", (0, 0, 52))
    m.tube([(0, 0, 2, 7), (-5, 1, 18, 4.6), (-3, -2, 34, 3.8), (-2, 0, 46, 4.6)], "s", "stalk", 8)
    for i, (x, y, _) in enumerate(around(7, 14)):
        m.tube([(x * .6, y * .6, 4, 2.4), (x * 1.3, y * 1.3, 6 + i % 3 * 3, 1.8), (x * 1.8, y * 1.8, 1, .4)], "root", "stalk", 5)
    m.ball((0, 0, 56), 12.5, "e", "white", 9, 13)
    m.ball((-2, 0, 57), (13, 13.6, 13.4), "e", "lid", 7, 12, lumps=.05)
    m.ball((9.5, 0, 56), (4, 6.4, 6.4), "e", "iris", 6, 11)
    m.ball((12.4, 0, 56), (1.6, 1.7, 4.6), "e", "black", 5, 8)
    m.anim("look", 24, lambda t: dict(s=(5 * W(t), 4 * W(t, 1, .3), 0), e=(0, 14 + 6 * W(t, 2), 34 * max(-1, min(1, 1.8 * W(t))))))
    m.loop = .1


@model
def qdc_monolith(m):
    """Nobody carried it in."""
    m.mat("slab", "stone", ["#020205", "#0a0a12", "#181824", "#2c2c40"], 125)

    def runes(rgb, g):
        rng = np.random.default_rng(126)
        rgb[:] = hexc("#06060c")
        for y in range(5, 60, 8):
            for x in range(8, 56, 8):
                if rng.random() < .75:
                    for _ in range(3):
                        a, b = int(rng.integers(0, 5)), int(rng.integers(0, 5))
                        if rng.random() < .5: rgb[y + a, x:x + 5] = hexc("#b070ff"); g[y + a, x:x + 5] = True
                        else: rgb[y:y + 5, x + b] = hexc("#b070ff"); g[y:y + 5, x + b] = True
    m.mat("runes", "plain", ["#06060c", "#b070ff"], 126, paint=runes)
    m.box((-7, -15, 0), (7, 15, 96), "root", "slab", taper=.8)
    m.box((5.6, -10, 14), (6.9, 10, 78), "root", "runes", turn=(0, -1.0, 0))
    for x, y, _ in around(5, 17):
        m.ball((x, y, 1), (5, 6, 3.4), "root", "slab", 4, 7, lumps=.2, seed=int(x + 30))


@model
def qdc_pilgrim(m):
    """They came a long way to kneel here. Look under the hood."""
    m.mat("robe", "cloth", ["#0a080c", "#1e1822", "#38303c", "#544a58"], 127)
    m.mat("skin", "flesh", PALE, 128)
    stuff(m, "black", "bone")
    m.ball((-3, 0, 6), (15, 12.5, 9), "root", "robe", 7, 12, lumps=.12, seed=5)
    m.bone("t", "root", (-4, 0, 10)); m.bone("h", "t", (3, 0, 32))
    m.tube([(-4, 0, 8, 11), (-3, 0, 20, 9), (0, 0, 29, 7), (2, 0, 33, 4)], "t", "robe", 10)
    m.ball((4, 0, 37), (6.4, 6, 7.4), "h", "robe", 7, 10, lumps=.05)
    m.ball((7.4, 0, 36.4), (4, 4.4, 5.4), "h", "black", 6, 9)
    for k in (-1, 1):
        m.tube([(0, k * 8, 27, 3.4), (7, k * 9, 20, 3.4), (12, k * 3, 23, 2.6)], "t", "robe", 7)
        m.ball((14, k * 1.7, 25), (1.6, 1.5, 3), "t", "skin", 5, 7)
        for q in range(3):
            m.tube([(14, k * 1.7, 27, .6), (14.6 + q * .5, k * (1.4 + q * .8), 31 - q * .6, .4)], "t", "skin", 4)
    for i in range(5):
        m.tube([(10, (i - 2) * 1.6, 33, .8), (12, (i - 2) * 2.2, 27, .7), (11 + i % 2 * 2, (i - 2) * 2.6, 20 - i % 3 * 3, .2)], "h", "skin", 5)
    m.anim("rock", 16, lambda t: dict(t=(0, 10 + 9 * W(t), 0), h=(4 * W(t, 2), 8 + 6 * W(t, 1, .2), 0)))
    m.loop = .12


@model
def qdc_lonedoor(m):
    """A door, standing by itself. There is light under it, and somebody walks past."""
    stuff(m, "plank", "iron")
    m.mat("light", "plain", ["#e0d0ff", "#ffffff"], 129, glow=("#f0e0ff", 9))
    for y in (-20, 20):
        m.box((-5, y - 3, 0), (5, y + 3, 84), "root", "plank")
    m.box((-5, -23, 80), (5, 23, 87), "root", "plank")
    m.box((-1.6, -17, 3.4), (1.6, 17, 80), "root", "plank")
    for z in (18, 56):
        for y in (-8, 8):
            m.box((1.4, y - 5.6, z - 11), (2.4, y + 5.6, z + 12), "root", "plank", taper=.9)
    m.box((-1, -17, .2), (4, 17, 3.2), "root", "light")
    m.ball((3.6, 12.5, 39), 1.9, "root", "iron", 5, 7)
    m.bone("f", "root", (0, 0, 0))
    for y in (-3, 3):
        m.box((3.6, y - 2, .3), (4.4, y + 2, 3.2), "f", "iron")
    m.anim("steps", 20, lambda t: dict(f=(0, 0, 0, 0, max(-14, min(14, 40 * W(t))), 0 if abs(W(t)) < .34 else -30)))
    m.loop = .15


@model
def qdc_hands(m):
    """Under the floor, more of them than there is floor."""
    m.mat("skin", "flesh", PALE, 130)
    m.mat("hole", "plain", ["#010103", "#08060e"], 131)
    puddle(m, 24, mat="hole", seed=132)
    rng = np.random.default_rng(133)
    for i in range(9):
        a, r = i * 2.4, 3 + i * 2.1
        x, y, h = math.cos(a) * r, math.sin(a) * r, 26 - i * 1.4 + rng.uniform(-3, 3)
        b = f"a{i}"
        m.bone(b, "root", (x, y, 0)); m.bone(b + "h", b, (x, y, h))
        m.tube([(x, y, -1, 2.3), (x + rng.uniform(-2, 2), y + rng.uniform(-2, 2), h * .5, 2.0), (x, y, h, 1.4)], b, "skin", 6)
        m.ball((x, y, h + 2), (1.4, 2.7, 3.0), b + "h", "skin", 5, 7)
        for q in range(5):
            f = (q - 2) * 1.2
            l = 5.6 - abs(q - 1.6) * .9
            m.tube([(x, y + f * .9, h + 3.8, .75), (x + .6, y + f * 1.5, h + 3.8 + l * .6, .65), (x + 2.4, y + f * 1.7, h + 3.8 + l, .35)], b + "h", "skin", 4)
    m.anim("reach", 16, lambda t: {k: v for i in range(9) for k, v in ((f"a{i}", (15 * W(t, 1, i * .37), 14 * W(t, 1, i * .61), 30 * i)), (f"a{i}h", (20 * W(t, 2, i * .3), 24 * W(t, 1, i * .5), 0)))})
    m.loop = .1


@model
def qdc_orrery(m):
    """A model of the sky, with one thing in it too many."""
    m.mat("brass", "metal", ["#1c1408", "#4c3814", "#8a6c2c", "#c8a858"], 134)
    m.mat("star", "plain", ["#a060ff", "#e8d0ff"], 135, glow=("#d8b0ff", 9))
    m.mat("rock", "stone", VOID, 136)
    stuff(m, "black", "stone")
    m.tube([(0, 0, 0, 26), (0, 0, 7, 23)], "root", "stone", 10)
    m.tube([(0, 0, 7, 8), (0, 0, 20, 3.4), (0, 0, 46, 3)], "root", "brass", 8)
    m.ball((0, 0, 56), 9.5, "root", "black", 8, 12)
    for i, (x, y, _) in enumerate(around(9, 11.5)):
        m.tube([(x * .7, y * .7, 56, 1.4), (x * 1.5, y * 1.5, 56 + (i % 3 - 1) * 6, .2)], "root", "star", 4)
    for k, (r, tilt, z) in enumerate(((22, 14, 56), (32, -10, 54), (42, 6, 58))):
        m.bone(f"o{k}", "root", (0, 0, z))
        n = 24
        ring = [(math.cos(i * math.tau / n) * r, math.sin(i * math.tau / n) * r, z + math.sin(i * math.tau / n) * r * math.tan(math.radians(tilt)), .9) for i in range(n + 1)]
        m.tube(ring, f"o{k}", "brass", 4)
        m.ball((r, 0, z), 3.4 + k, f"o{k}", ("rock", "star", "rock")[k], 6, 9, lumps=.08)
    m.ball((-42, 0, 58), (2, 3.6, 3.6), "o2", "star", 5, 8)
    m.anim("turn", 32, lambda t: {f"o{k}": (0, 0, (-1 if k == 1 else 1) * 360 * t) for k in range(3)})
    m.loop = .1


@model
def qdc_bed(m):
    """Straps, and the shape of somebody."""
    stuff(m, "iron", "belt")
    m.mat("sheet", "cloth", ["#3a3638", "#6e686a", "#a09a98", "#c4beb8"], 137)
    m.mat("stain", "flesh", ["#1a1208", "#3c2a14", "#5a4224"], 138)
    for x, h in ((-25, 40), (25, 26)):
        for y in (-12, 12):
            m.tube([(x, y, 0, 1.1), (x, y, h, 1.1)], "root", "iron", 5)
        m.tube([(x, -12, h, 1.1), (x, 12, h, 1.1)], "root", "iron", 5)
        for y in (-7, 0, 7):
            m.tube([(x, y, 16, .7), (x, y, h, .7)], "root", "iron", 4)
    m.box((-24, -11.6, 15), (24, 11.6, 19), "root", "sheet")
    m.bone("b", "root", (0, 0, 19))
    m.ball((-16, 0, 21), (5, 7, 2.4), "root", "sheet", 5, 8)
    m.ball((-15, 0, 23), (4, 4, 4), "b", "sheet", 6, 9)
    m.ball((0, 0, 21), (13, 7.6, 4.4), "b", "sheet", 7, 10, lumps=.12, seed=4)
    for k in (-1, 1):
        m.tube([(8, k * 3, 21, 3.4), (20, k * 3.4, 21, 2.6), (23, k * 3.6, 23, 2.6)], "b", "sheet", 7)
    for x in (-6, 12):
        m.tube([(x, -12.4, 17, 1.3), (x, -7, 25.6, 1.3), (x, 7, 25.6, 1.3), (x, 12.4, 17, 1.3)], "root", "belt", 4, flat=.4)
    m.ball((-15.4, 0, 26.4), (2.0, 2.6, 1.0), "b", "stain", 4, 7)
    m.anim("breathe", 12, lambda t: dict(b=(3 * W(t, 2), 0, 0, 0, 0, .9 * W(t))))
    m.loop = .1


def main():
    args = sys.argv[1:]
    pic = None
    if args[:1] == ["-p"]:
        pic, args = args[1], args[2:]
    shots = []
    for name in args or MODELS:
        m = Model(name)
        MODELS[name](m)
        v, t, f, size = m.write(os.path.join(mm.OUT, name + ".mdl"))
        print(f"{name}: {v} points, {t} triangles, {f} frames, {size // 1024} KB")
        if pic:
            for i, fr in enumerate(getattr(m, "show", [0])):
                shots.append((name, m.preview(fr, size=300, view=(42, 150))))
    if pic:
        from PIL import Image, ImageDraw
        cols = 6
        im = Image.new("RGB", (cols * 304, ((len(shots) + cols - 1) // cols) * 304))
        for i, (n, s) in enumerate(shots):
            im.paste(s, (i % cols * 304, i // cols * 304))
            ImageDraw.Draw(im).text((i % cols * 304 + 4, i // cols * 304 + 4), n, fill=(255, 255, 255))
        im.save(pic)


if __name__ == "__main__":
    main()
