#!/usr/bin/env python3
"""What is kept on the high ground, who keeps it, and what stands about up there.

    python3 tools/make_fell.py              all of them, into qdc/progs
    python3 tools/make_fell.py -p out.png   and draw a picture of them

The monsters use the same frames as those in make_models.py, the two people
those of make_folk.py.
"""
import math

import numpy as np

import make_folk as fo
import make_models as mm
from bodies import BONE, OLD_BONE, RAW, cloth, hand, long_bone, ribcage, skull, skull_paint
from make_flock import bell
from make_horrors import filth
from make_models import W, model, monster_anims, person_anims
from make_props import chain

mm.MODELS.clear()
S = lambda t: math.sin(max(0, min(1, t)) * math.pi)
HIDE = ["#0a0606", "#2a1a16", "#4c3228", "#6e4c3c", "#8e6a54"]
HOOD = ["#080403", "#24100a", "#451e12", "#66301c", "#84482c"]
QUILL = ["#08070a", "#1c1a1e", "#38332f", "#5e5446", "#8a7c62"]
GREY = ["#08080a", "#1c1d21", "#34363b", "#50535a", "#70737a"]
IRON = ["#0a0a0b", "#232326", "#414246", "#66676b", "#8a8987"]
BRASS = ["#0c0a05", "#33270f", "#63501f", "#96803a", "#c4b068"]
STONE = ["#121213", "#2a2a2a", "#474542", "#68655e", "#8a867a"]
PLANK = ["#0c0805", "#271a10", "#45301e", "#64492f"]


def feather(m, bone, a, b, w, mat="quill", bend=(0, 0, 0)):
    """One, from a to b; seen from both sides."""
    a, b = np.array(a, float), np.array(b, float)
    d = (b - a) / np.linalg.norm(b - a)
    side = np.cross(d, (0, 0, 1.0)); side = side / np.linalg.norm(side) if np.linalg.norm(side) > .1 else np.array((0, 1.0, 0))
    v = [a]
    for f, k in ((.3, .8), (.7, 1), (.92, .6)):
        c = a + (b - a) * f + np.array(bend) * math.sin(f * math.pi)
        v += [c + side * w * k, c - side * w * k]
    v.append(b)
    t = [(0, 1, 2), (1, 3, 4), (1, 4, 2), (3, 5, 6), (3, 6, 4), (5, 7, 6)]
    uv = [(.5, 0), (.1, .3), (.9, .3), (0, .7), (1, .7), (.2, .92), (.8, .92), (.5, 1)]
    m.add(v, t + [(x, z, y) for x, y, z in t], uv, bone, mat)


def rufter(m, bone, at, s, plume=True):
    """A hood, as made for a hawk: leather, laced behind, no eyes in it. Something has been biting the front out."""
    x, y, z = at
    m.ball((x, y, z), (5.4 * s, 4.5 * s, 4.7 * s), bone, "hood", 9, 14, lumps=.03, seed=4)
    for k in (-1, 1):                          # the seams stand up, and the eyes under it bulge
        m.ball((x + 1.6 * s, y + k * 3.0 * s, z + .6 * s), (2.2 * s, 1.9 * s, 2.0 * s), bone, "hood", 6, 9)
        m.tube([(x + 5 * s, y + k * .6 * s, z + 1.4 * s, .32 * s), (x + 1.6 * s, y + k * 2.4 * s, z + 4 * s, .4 * s), (x - 4 * s, y + k * 2 * s, z + 2.6 * s, .32 * s)], bone, "lace", 4)
        m.tube([(x - 4.6 * s, y + k * 1.4 * s, z - 1 * s, .4 * s), (x - 8.4 * s, y + k * 2.6 * s, z - 2.4 * s, .34 * s), (x - 10 * s, y + k * 3.4 * s, z - 5.6 * s, .1)], bone, "lace", 4)
    m.tube([(x + 4.4 * s, y - 3.4 * s, z - 2.6 * s, .5 * s), (x + 5.6 * s, y, z - 2.0 * s, .55 * s), (x + 4.4 * s, y + 3.4 * s, z - 2.6 * s, .5 * s)], bone, "lace", 5)
    if plume:
        m.tube([(x - .6 * s, y, z + 4.2 * s, 1.1 * s), (x - .8 * s, y, z + 6.4 * s, .8 * s)], bone, "brass", 6)
        for k in range(6):
            a = k * 1.05
            feather(m, bone, (x - .8 * s, y, z + 6 * s), (x - (4.6 + 1.4 * (k % 3)) * s, y + 3.4 * math.sin(a) * s, z + (10.4 - (k % 2) * 1.6) * s), .7 * s, "quill", (0, 0, 1.4 * s))


def beak(m, bone, at, s, jawbone):
    """What was under it all along."""
    x, y, z = at
    m.tube([(x + 2.4 * s, y, z - .2 * s, 2.5 * s), (x + 6.6 * s, y, z - .2 * s, 1.7 * s), (x + 9.4 * s, y, z - 1.8 * s, .9 * s), (x + 10 * s, y, z - 4.4 * s, .1)], bone, "beak", 8)
    m.tube([(x + 1.2 * s, y, z - 3.2 * s, 2.1 * s), (x + 5.4 * s, y, z - 4 * s, 1.4 * s), (x + 8 * s, y, z - 3.9 * s, .2)], jawbone, "beak", 7)
    m.ball((x + 3 * s, y, z - 2.4 * s), (2.8 * s, 1.6 * s, 1 * s), jawbone, "raw", 5, 8)
    for k in range(4):                         # and people's teeth, down both sides
        for q in (-1, 1):
            m.tube([(x + (3 + k * 1.1) * s, y + q * (1.7 - k * .2) * s, z - 1.4 * s, .42 * s), (x + (3.1 + k * 1.1) * s, y + q * (1.7 - k * .2) * s, z - 2.9 * s, .3 * s)], bone, "bone", 4)


def talons(m, bone, at, s, y):
    x, yy, z = at
    for a in (-32, 0, 32, 180):
        c, q = math.cos(math.radians(a)), math.sin(math.radians(a))
        k = .7 if a == 180 else 1
        m.tube([(x, yy, z + .8 * s, 1.0 * s), (x + 3 * s * c * k, yy + 3 * s * q * k, z + 1.3 * s, .9 * s), (x + 5.4 * s * c * k, yy + 5.4 * s * q * k, z + .5 * s, .65 * s)], bone, "scale", 5)
        m.tube([(x + 5 * s * c * k, yy + 5 * s * q * k, z + 1.0 * s, .7 * s), (x + 7 * s * c * k, yy + 7 * s * q * k, z + 1.4 * s, .5 * s), (x + 8.6 * s * c * k, yy + 8.6 * s * q * k, z - .6 * s, .06)], bone, "beak", 4)


def birdmats(m, seed):
    m.mat("hide", "flesh", HIDE, seed, fine_paint=filth(seed, .35, .6)); m.mat("raw", "muscle", RAW, seed + 1); m.mat("hood", "worn", HOOD, seed + 2, fine_paint=filth(seed + 2, .2, .4))
    m.mat("lace", "cloth", ["#060404", "#1c120c", "#38261a"], seed + 3); m.mat("quill", "leaf", QUILL, seed + 4); m.mat("beak", "bone", ["#0a0908", "#24201c", "#463e34", "#6c6150"], seed + 5)
    m.mat("scale", "scales", ["#0c0a06", "#2c2416", "#544628", "#7c6a40"], seed + 6); m.mat("bone", "bone", OLD_BONE, seed + 7); m.mat("brass", "worn", BRASS, seed + 8); m.mat("rust", "worn", ["#0a0605", "#2c1810", "#5a3018", "#7e4a28"], seed + 9)
    m.mat("black", "plain", ["#020102", "#0a0405"], seed + 10)


@model
def qdc_hood(m):
    """Somebody has been trained. It took a long time, in the dark, with very little to eat."""
    m.fine = 1.1
    birdmats(m, 201)
    m.bone("hips", "root", (-3, 0, 1)); m.bone("chest", "hips", (0, 0, 4)); m.bone("neck", "chest", (9, 0, 15)); m.bone("head", "neck", (13, 0, 21)); m.bone("jaw", "head", (14, 0, 19))
    m.ball((-3, 0, 1), (5.2, 5, 4.4), "hips", "hide", 8, 12, lumps=.05)
    m.tube([(-3, 0, 1, 4.6), (1, 0, 6, 5.2), (6, 0, 12, 6.6), (9, 0, 16, 4.4)], "chest", "hide", 12, flat=.86)
    for k in range(7):                         # starved: you can count them
        for y in (1, -1):
            x, z = 9.4 - k * 1.5, 14.6 - k * 1.6
            m.tube([(x - 3.6, y * 1.4, z + 3.8, .5), (x - 1.4, y * (6.6 - k * .25), z + 1, .6), (x + 2.2, y * 4.4, z - 3, .5), (x + 3, y * 1.2, z - 3.8, .3)], "chest", "bone", 5)
    for k in range(9):
        m.tube([(-7 + k * 1.7, 0, 3.6 + k * 1.75, 1.0), (-9.6 + k * 1.7, 0, 6.2 + k * 1.8, .1)], "hips" if k < 2 else "chest", "bone", 4)
    m.tube([(8, 0, 15, 3.4), (11.4, 0, 18.4, 2.5), (13, 0, 21, 2.7)], "neck", "raw", 9)
    m.tube([(10.6 + 2.9 * math.cos(a), 3.1 * math.sin(a), 18 - .9 * math.cos(a), .7) for a in np.linspace(0, math.tau, 13)], "neck", "lace", 5)
    rufter(m, "head", (14, 0, 23), 1.0)
    beak(m, "head", (14, 0, 22.4), .82, "jaw")
    rng = np.random.default_rng(6)
    for k in range(9):                         # a ruff, moulting
        a = rng.uniform(1.6, 4.7)
        feather(m, "neck", (9.6, 3 * math.sin(a), 17), (4.4 + 2 * math.cos(a), 8 * math.sin(a), 13.4 + rng.uniform(-3, 3)), .9)
    for k in range(5):                         # a tail
        feather(m, "hips", (-7, (k - 2) * .9, 2), (-19 - (k % 2) * 3, (k - 2) * 3.2, -5 + rng.uniform(-2, 2)), 1.3, "quill", (0, 0, 2))
    for s, y in (("l", 1), ("r", -1)):
        m.bone("leg" + s, "hips", (-3, y * 4, 0)); m.bone("shin" + s, "leg" + s, (5, y * 5.4, -6)); m.bone("foot" + s, "shin" + s, (-6, y * 5.6, -14))
        m.tube([(-3.4, y * 3.6, 1.6, 4.0), (1, y * 5.2, -2.4, 3.6), (5, y * 5.4, -6, 2.0)], "leg" + s, "hide", 9)
        m.tube([(5.2, y * 5.4, -5.6, 2.1), (0, y * 5.6, -9.4, 1.9), (-6, y * 5.6, -14, 1.2)], "shin" + s, "raw", 8)
        m.tube([(-6, y * 5.6, -13.8, 1.4), (-3, y * 5.6, -18.6, 1.1), (-1, y * 5.6, -23, 1.2)], "foot" + s, "scale", 7)
        talons(m, "foot" + s, (-1, y * 5.6, -24), .92, y)
        bell(m, "foot" + s, (-4.2, y * 7.8, -17), 1.7, "brass")
        m.tube([(-3.4, y * 5.6, -18, .8), (-9, y * 6.6, -21.4, .5), (-16, y * 5, -23.2, .5), (-22, y * 7.4, -23.4, .12)], "foot" + s, "lace", 4)       # jesses
        # arms, and somebody has sewn quills into them
        m.bone("arm" + s, "chest", (6.4, y * 6, 14)); m.bone("fore" + s, "arm" + s, (-2, y * 11.4, 8)); m.bone("hand" + s, "fore" + s, (9, y * 12, 2.4))
        m.ball((6, y * 6, 14), (3.1, 2.8, 3.0), "arm" + s, "hide", 6, 9)
        m.tube([(6.4, y * 6.2, 14, 2.4), (2, y * 9.6, 11, 2.0), (-2, y * 11.4, 8, 1.6)], "arm" + s, "hide", 8)
        m.tube([(-2, y * 11.4, 8, 1.7), (4, y * 12, 5, 1.5), (9, y * 12, 2.4, 1.0)], "fore" + s, "raw", 8)
        long_bone(m, (-1.4, y * 12.6, 8), (8.6, y * 12.8, 2.8), .55, "fore" + s)
        for k in range(4):
            q = (k - 1.5) * 1.1
            m.tube([(9, y * 12 + q, 2.4, .7), (12.4, y * 12 + q * 1.6, 1.2, .6), (15.6, y * 12 + q * 2.0, -2.0, .08)], "hand" + s, "beak", 4)
        for k in range(6):
            feather(m, "fore" + s, (-1 + k * 1.7, y * 12, 7 - k * .8), (-9 + k * 1.2 + rng.uniform(-2, 1), y * (15.4 + rng.uniform(-1, 2)), -4 - k * .7 + rng.uniform(-3, 2)), 1.25)
        for k in range(3):
            feather(m, "arm" + s, (3.4 - k * 2, y * (9 + k), 11.6 - k), (-6 - k * 2, y * (13 + k), 4 - k), 1.2)

    def step(f, t, k):
        for s, p in (("l", 0), ("r", .5)):
            f["leg" + s] = (0, -38 * k * W(t, 1, p), 0); f["shin" + s] = (0, 34 * k * max(0, W(t, 1, p + .3)), 0); f["foot" + s] = (0, -36 * k * max(0, W(t, 1, p + .3)), 0)
        return f
    monster_anims(m,
        # blind: it turns its head from side to side, listening
        lambda t: step(dict(chest=(0, 3 * W(t), 0), neck=(0, 6 * W(t, 2), 14 * W(t)), head=(26 * W(t), 0, 30 * W(t, 1, .15)), jaw=(0, 6 + 5 * W(t, 2), 0), arml=(-6, 0, 0), armr=(6, 0, 0)), t, .03),
        lambda t: step(dict(root=(0, 0, 0, 0, 0, 2.6 * abs(W(t))), chest=(5 * W(t), 16, 6 * W(t)), neck=(0, -8 + 8 * W(t, 2), 0), head=(8 * W(t), -10, 0), jaw=(0, 14, 0), arml=(-34, 20 + 10 * W(t, 2), 0), armr=(34, 20 + 10 * W(t, 2), 0), forel=(0, 24, 0), forer=(0, 24, 0)), t, 1),
        lambda t: step(dict(root=(0, 0, 0, 5 * S(t), 0, 7 * S(t * 1.3)), chest=(0, -30 * S(t * 2) + 34 * S(t * 1.7 - .7), 0), neck=(0, -22 * S(t * 2) + 46 * S(t * 1.7 - .7), 0), head=(0, 12 * S(t), 0), jaw=(0, 44 * S(t * 1.5), 0), arml=(-70 * S(t), -50 * S(t), 0), armr=(70 * S(t), -50 * S(t), 0), forel=(0, -40 * S(t), 0), forer=(0, -40 * S(t), 0)), t, .25),
        lambda t: step(dict(chest=(16 * S(t), -20 * S(t), 14 * S(t)), neck=(0, -30 * S(t), 30 * S(t)), head=(40 * S(t), 0, 0), jaw=(0, 40 * S(t), 0), arml=(-50 * S(t), 0, 0), armr=(40 * S(t), 0, 0)), t, .2),
        lambda t: dict(root=(80 * min(1, t * 1.5), 0, 14 * t, 0, 0, -15 * min(1, t * 1.5)), neck=(0, 30 * t, 40 * t), head=(20 * t, 30 * t, 0), jaw=(0, 34 * t, 0), legl=(0, -50 * t, 0), legr=(0, 24 * t, 0), shinl=(0, 50 * S(t), 0), arml=(-40 * t, -40 * t, 0), armr=(60 * t, 0, 0), forel=(0, -30 * t, 0)))


@model
def qdc_austringer(m):
    """A gentleman. You would let him in."""
    m.fine = 1.3
    fo.common(m, 221, GREY, ["#070707", "#18171a", "#2c2a2d", "#454246"], skin=["#241c18", "#5a4a40", "#8c7868", "#b4a08e", "#cdbcaa"], blood=.02, mud=.25)
    m.mat("coat", "cloth", GREY, 226, fine_paint=filth(226, .02, .3)); m.mat("hat", "cloth", ["#050506", "#121215", "#222328", "#363840"], 227); m.mat("glove", "worn", HOOD, 228, fine_paint=filth(228, .5, .1)); m.mat("lace", "cloth", ["#060404", "#1c120c", "#38261a"], 229)
    m.mat("brass", "worn", BRASS, 230); m.mat("linen", "cloth", ["#24221e", "#5c574c", "#8c8676", "#b0aa98"], 231); m.mat("quill", "leaf", QUILL, 232); m.mat("raw", "muscle", RAW, 233); m.mat("black", "plain", ["#020102", "#0a0405"], 234); m.mat("hair", "bark", ["#141414", "#3a3936", "#6a6862"], 235)
    fo.person(m, "coat", "legs", .95, bare=False, robe="coat")
    fo.head(m, 236, .5, 0, "#6a6862", skin=["#241c18", "#5a4a40", "#8c7868", "#b4a08e", "#cdbcaa"])
    # a cape over the coat, and the coat to the ground
    m.tube([(-.4, 0, 9, 9.4), (-.4, 0, 15, 8.8), (-.4, 0, 19.4, 6.6), (-.3, 0, 22, 3.6)], "chest", "coat", 16, flat=.84, up=(1, 0, 0), cap=(False, False))
    cloth(m, [(4.6, -6.4, 12), (0, -9.6, 12), (-6, -6.4, 12), (-7.4, 0, 12), (-6, 6.4, 12), (0, 9.6, 12), (4.6, 6.4, 12)], 9, "chest", "coat", 4, 21, 4)
    cloth(m, [(-3.6, 5.6, 2), (-5.4, 0, 2), (-3.6, -5.6, 2)], 25, "hips", "coat", 6, 13, 5)
    m.tube([(4.2, 0, 20.6, 1.9), (5.0, 0, 18.4, 1.5), (5.4, 0, 15.6, .5)], "chest", "linen", 7, flat=.6, up=(1, 0, 0))
    for k in range(6):
        m.ball((5.6, 1.7, 14 - k * 2.6), (.4, .6, .6), "chest", "brass", 3, 6)
    # the hat: low in the crown, wide in the brim
    n = 24
    brim = [[(-.2 + R * math.cos(a) * 1.04, R * math.sin(a), z + 1.3 * abs(math.sin(a)) ** 3 * (R > 6)) for a in -np.arange(n) * math.tau / n] for R, z in ((9.4, 30.0), (7.2, 30.3), (4.9, 30.9))]
    m._grid(brim, "head", "hat", cap=(False, False)); m._grid([q[::-1] for q in brim], "head", "hat", cap=(False, False))
    m.tube([(-.2, 0, 30.4, 5.0), (-.2, 0, 33.2, 4.8), (-.3, 0, 35.2, 4.2), (-.3, 0, 35.6, .3)], "head", "hat", 15, cap=(False, False))
    m.tube([(-.2, 0, 31.0, 5.2), (-.2, 0, 32.2, 5.1)], "head", "lace", 15, cap=(False, False))
    feather(m, "head", (-1, -5, 31.6), (-9, -8.4, 38), 1.2, "quill", (0, 0, 1.6))
    # the glove. It comes up past the elbow, and it has been stained and washed for two hundred years
    m.tube([(0, 8.8, 9.4, 3.6), (.7, 8.9, 6, 3.0), (1.4, 8.9, 1, 2.6)], "forel", "glove", 11, cap=(False, False))
    m.ball((1.7, 8.8, -1.4), (2.2, 2.4, 2.6), "forel", "glove", 7, 10); hand(m, (1.9, 8.8, -1.8), "forel", "glove", 1, r=.85, curl=1.2)
    for k in range(5):
        m.tube([(1.4, 11.6, 4 - k, .3), (.8, 13, 0 - k, .3), (1.2, 12.6, -5 - k, .1)], "forel", "lace", 3)
    chain(m, (1.6, 8.8, -3), (4.8, 11, -13), "forel", "brass", .7)
    # at his belt: hoods, small ones. A bag. Bells
    fo.belt(m, 6.2, "lace", 1.6, "brass")
    for a, s in ((1.0, .42), (1.7, .36), (2.4, .42), (-2.3, .38)):
        x, y = 6.0 * math.cos(a), 6.8 * math.sin(a)
        m.ball((x, y, -1.4), (2.0 * s * 2, 1.7 * s * 2, 1.9 * s * 2), "chest", "glove", 6, 9); feather(m, "chest", (x, y, 0), (x * 1.1, y * 1.2, 3.4), .4)
    m.ball((-1, -8, -3), (2.6, 2.4, 3.8), "chest", "lace", 7, 10); m.tube([(3, 6, 17, .5), (5.6, 0, 9, .5), (-.6, -7.4, 0, .5)], "chest", "lace", 4)
    for k in range(3):
        bell(m, "chest", (4.6 - k * 1.2, -4.4 - k * 1.2, -.6), 1.0, "brass")
    # the lure: a pair of wings and a piece of meat, on a cord
    m.bone("lure", "forer", (1.6, -8.8, -4))
    m.tube([(1.8, -8.8, -3, .3), (2.4, -8.8, -10, .3), (2, -8.8, -15, .3)], "lure", "lace", 4)
    m.ball((2, -8.8, -17), (1.8, 1.8, 2.8), "lure", "raw", 6, 9, lumps=.2)
    for k in range(4):
        y = -8.8 + (k - 1.5) * .9
        feather(m, "lure", (2, y, -15.6), (.5 + k, y + (k - 1.5) * 2.6, -23), 1.1)
    walk = lambda f, t, k: {**f, "legl": (0, -20 * k * W(t), 0), "legr": (0, 20 * k * W(t), 0), "shinl": (0, 18 * k * max(0, W(t, 1, .3)), 0), "shinr": (0, 18 * k * max(0, W(t, 1, .8)), 0)}
    fist = dict(arml=(-14, -58, 0), forel=(0, -34, 0))           # held out, for something to come back to
    monster_anims(m,
        lambda t: walk({**fist, "chest": (0, W(t), 0), "head": (3 * W(t), 2, 9 * W(t, 1, .2)), "armr": (6, -4 + 3 * W(t), 0), "lure": (6 * W(t), 8 * W(t, 1, .2), 0)}, t, .02),
        lambda t: walk({**fist, "root": (0, 0, 0, 0, 0, .7 * abs(W(t))), "chest": (0, 3, 4 * W(t)), "head": (0, -2, -4 * W(t)), "armr": (6, 20 * W(t), 0), "lure": (0, 24 * W(t, 1, .3), 0)}, t, .8),
        # round over his head with it, and let it go
        lambda t: walk(dict(chest=(0, -8 * S(t * 1.6) + 16 * S(t * 1.6 - .6), 24 * S(t * 1.6) - 30 * S(t * 1.6 - .6)), arml=(-20, -40 * S(t), 0), forel=(0, -20, 0), armr=(20 * S(t), -168 * min(1, t * 2.4) + 96 * min(1, max(0, t - .55) * 4), 0), forer=(0, -14 * S(t), 0), lure=(0, 90 * S(t), 60 * W(t, 2)), head=(0, -6 * S(t), 0)), t, .1),
        lambda t: walk(dict(chest=(10 * S(t), -14 * S(t), 10 * S(t)), head=(12 * S(t), -8, 20 * S(t)), arml=(-30, -40 * S(t), 0), armr=(30 * S(t), -10, 0)), t, .1),
        lambda t: dict(root=(0, 0, 0, 0, 0, -17 * min(1, t * 1.4) ** 1.5), hips=(0, 10 * t, 0), chest=(6 * t, 24 * t, 0), head=(0, 30 * t, 10 * t), legl=(0, -60 * min(1, t * 1.6), 0), legr=(0, -70 * min(1, t * 1.6), 0), shinl=(0, 118 * min(1, t * 1.6), 0), shinr=(0, 118 * min(1, t * 1.6), 0), arml=(-20 * t, -70 * S(t), 0), armr=(20 * t, 0, 0)))


@model
def qdc_gyre(m):
    """The one he is proudest of. 0-7 flying, 8-11 coming down, 12-15 on the ground with something in its feet."""
    m.fine = 1.2
    birdmats(m, 241)
    m.mat("ember", "plain", ["#a02408", "#ff8a30"], 253, glow=("#ff8a30", 9))
    m.bone("body", "root", (0, 0, 0)); m.bone("neck", "body", (17, 0, 3)); m.bone("head", "neck", (27, 0, 7)); m.bone("jaw", "head", (30, 0, 4)); m.bone("tail", "body", (-18, 0, 0))
    m.tube([(-22, 0, 0, 3), (-14, 0, 0, 8), (-2, 0, 1, 11.5), (10, 0, 2, 11), (18, 0, 4, 6)], "body", "hide", 13, flat=.8, up=(0, 0, 1))
    for k in range(8):
        for y in (1, -1):
            x = 13 - k * 3.4
            m.tube([(x - 1, y * 2, 10.6 - k * .5, .7), (x, y * 10.4, 3, .9), (x + 1.4, y * 6.4, -6.6, .7), (x + 2, y * 1.4, -8, .4)], "body", "bone", 5)
    for k in range(10):
        m.tube([(-18 + k * 3.8, 0, 7 + 3 * S(k / 10), 1.2), (-21 + k * 3.8, 0, 13 + 3 * S(k / 10), .1)], "body", "bone", 4)
    m.tube([(15, 0, 3, 6), (22, 0, 6.6, 4), (27, 0, 7, 4)], "neck", "raw", 10)
    rufter(m, "head", (29, 0, 8), 1.5); beak(m, "head", (29, 0, 7.4), 1.35, "jaw")
    m.ball((31, 0, 4), (2, 2, 1.4), "jaw", "ember", 5, 7)
    rng = np.random.default_rng(12)
    for k in range(16):
        a = rng.uniform(0, math.tau)
        feather(m, "neck", (19, 5 * math.sin(a), 5 + 4 * math.cos(a)), (8, 12 * math.sin(a), 5 + 9 * math.cos(a)), 1.7)
    for k in range(9):
        feather(m, "tail", (-18, (k - 4) * 1.1, 0), (-46 + abs(k - 4) * 2.4, (k - 4) * 6, -2), 2.5, "quill", (0, 0, 2))
    for s, y in (("l", 1), ("r", -1)):
        m.bone("w1" + s, "body", (6, y * 9, 6)); m.bone("w2" + s, "w1" + s, (10, y * 38, 10))
        m.tube([(6, y * 7, 5, 5.4), (9, y * 22, 9, 3.6), (10, y * 38, 10, 2.6)], "w1" + s, "hide", 9)
        m.tube([(10, y * 38, 10, 2.8), (6, y * 58, 9, 2.0), (-2, y * 76, 7, .8)], "w2" + s, "raw", 8)
        long_bone(m, (10, y * 39, 12), (0, y * 74, 9), .9, "w2" + s)
        for k in range(12):
            f = k / 11
            feather(m, "w1" + s, (7 + 2 * f, y * (12 + 25 * f), 8), (-22 - 6 * f, y * (13 + 30 * f), 4), 3.0, "quill", (0, 0, 2))
        for k in range(14):
            f = k / 13
            feather(m, "w2" + s, (9 - 10 * f, y * (39 + 36 * f), 9 - 2 * f), (-28 + 6 * f, y * (46 + 52 * f), 4), 2.9, "quill", (0, 0, 2))
        for k in range(4):                     # fingers, at the bend
            m.tube([(11, y * (37 + k), 10, 1), (18, y * (36 + k * 2), 8, .9), (22, y * (36 + k * 2.4), 2, .1)], "w2" + s, "beak", 5)
        m.bone("leg" + s, "body", (-6, y * 6, -5)); m.bone("shin" + s, "leg" + s, (-2, y * 7, -14))
        m.tube([(-6, y * 5.6, -3, 4.6), (-4, y * 7, -9, 3.6), (-2, y * 7, -14, 2.2)], "leg" + s, "hide", 8)
        m.tube([(-2, y * 7, -14, 2.0), (-5, y * 7, -21, 1.6), (-5, y * 7, -25, 1.6)], "shin" + s, "scale", 7)
        talons(m, "shin" + s, (-5, y * 7, -27), 1.6, y); bell(m, "shin" + s, (-7, y * 10, -19), 2.6, "brass")
        m.tube([(-5, y * 7, -20, .9), (-18, y * 9, -26, .7), (-34, y * 6, -28, .5), (-44, y * 10, -34, .1)], "shin" + s, "lace", 4)

    def fold(f, k):
        f.update(w1l=(40 * k, 0, -52 * k), w1r=(-40 * k, 0, 52 * k), w2l=(0, 0, -64 * k), w2r=(0, 0, 64 * k))
        return f
    m.anim("fly", 8, lambda t: dict(body=(0, 3 * W(t, 1, .2), 0, 0, 0, -4 * W(t)), w1l=(30 * W(t), 0, 0), w1r=(-30 * W(t), 0, 0), w2l=(26 * W(t, 1, -.16), 0, 0), w2r=(-26 * W(t, 1, -.16), 0, 0), neck=(0, 4 * W(t), 0), head=(0, 0, 14 * W(t)), jaw=(0, 8, 0), tail=(0, 6 * W(t, 1, .3), 0), legl=(0, 60, 0), legr=(0, 60, 0)))
    m.anim("stoop", 4, lambda t: fold(dict(body=(8 * W(t), 38, 0), neck=(0, -14, 0), jaw=(0, 34, 0), legl=(0, -50, 0), legr=(0, -50, 0), shinl=(0, 10, 0), shinr=(0, 10, 0)), .62))
    m.anim("down", 4, lambda t: dict(body=(0, -16, 0), w1l=(-34 + 12 * W(t), 0, 10), w1r=(34 - 12 * W(t), 0, -10), w2l=(30 * W(t, 1, .2), 0, -20), w2r=(-30 * W(t, 1, .2), 0, 20), neck=(0, 40 + 24 * W(t, 2), 0), head=(0, 10, 20 * W(t)), jaw=(0, 30, 0)))
    m.show = [0, 9, 13]


@model
def qdc_shadebird(m):
    """The same bird, gone over to somebody else: what the harness calls (src/ssqc/sets.qc)."""
    m.fine = .7
    m.mat("smoke", "plain", ["#5a6a80", "#a8bcd8"], 261, glow=("#a8bcd8", 5))
    m.bone("body", "root", (0, 0, 0))
    m.tube([(-9, 0, 0, .6), (-4, 0, 0, 2.4), (3, 0, .6, 2.6), (7, 0, 1.4, 1.5), (9, 0, 1, .2)], "body", "smoke", 7)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("w" + s, "body", (2, y * 2, 1))
        for k in range(7):
            feather(m, "w" + s, (3 - k * .3, y * (2 + k * 1.9), 1), (-5 + k * .5, y * (4 + k * 2.4), .4), .9, "smoke")
        feather(m, "body", (-7, y * .5, 0), (-15, y * 2.6, 0), .9, "smoke")
    m.anim("fly", 8, lambda t: dict(wl=(28 * W(t), 0, 0), wr=(-28 * W(t), 0, 0)))
    m.show = [0, 3]


# ---------------------------------------------------------------------------
# Two people who will talk to you
# ---------------------------------------------------------------------------
OD = ["#080906", "#1d2016", "#353828", "#525340", "#74715a"]


@model
def qdc_kesh(m):
    """What is left of a sergeant: most of her."""
    fo.common(m, 271, ["#070707", "#171514", "#2a2624", "#3f3935"], ["#070807", "#181a13", "#2c2e22", "#434537"], blood=.35)
    m.mat("plate", "worn", OD, 277, fine_paint=filth(277, .4, .6)); m.mat("gun", "worn", ["#060607", "#17181b", "#2d2e32", "#4b4b4e"], 278); m.mat("wrap", "cloth", ["#1c1814", "#4c443a", "#7a7060", "#98907e"], 279, fine_paint=filth(279, .8, .3)); m.mat("hair", "bark", ["#0c0a08", "#2a2420", "#544c44"], 280); m.mat("glow", "plain", ["#308038", "#88f090"], 281, glow=("#88f090", 7))
    fo.person(m, "top", "legs", 1.04, bare=True)
    fo.head(m, 282, .75, 0, "#2a2420")
    fo.locks(m, 16, "hair", 5, 2.6, 1.4, 1.0)
    m.tube([(0, 0, 7, 6.0), (.4, 0, 11, 6.9), (.2, 0, 16, 7.4), (0, 0, 19.6, 5.8), (0, 0, 21, 3.4)], "chest", "plate", 14, flat=.76, up=(1, 0, 0))
    m.box((4.8, -3.6, 10), (6.4, 3.6, 17), "chest", "plate", taper=.86); m.ball((5.9, -2.2, 14), (.5, .6, .6), "chest", "glow", 3, 5)
    for a in np.linspace(0, 1, 4):                       # bandages, over one eye and under the arm
        m.tube([(.6 + 4.7 * math.cos(q), 4.2 * math.sin(q), 28.2 + a * 1.4 - 1.4 * math.sin(q), .5) for q in np.linspace(0, math.tau, 13)], "head", "wrap", 4)
        m.tube([(5.2 * math.cos(q), 6.9 * math.sin(q), 4.4 + a * 3.4, .6) for q in np.linspace(0, math.tau, 15)], "chest", "wrap", 4)
    for s, y in (("l", 1), ("r", -1)):
        m.ball((0, y * 9, 18.4), (4.2, 3.6, 3.7), "arm" + s, "plate", 7, 11, lumps=.03, seed=3)
        m.tube([(1.0, y * 3.7, -13.6, 2.8), (.8, y * 3.7, -17, 3.0), (.7, y * 3.7, -20.4, 2.5)], "shin" + s, "plate", 9)
    fo.belt(m, 5.4); fo.pouch(m, 4.6); fo.pouch(m, -4.4)
    # a long gun, held across her
    m.box((1, -12, -3.6), (6, -9.6, .4), "forer", "gun"); m.tube([(6, -10.8, -1.4, 1.3), (17, -10.8, -1.4, 1.1), (24, -10.8, -1.4, .9), (25.4, -10.8, -1.4, 1.5)], "forer", "gun", 8); m.box((-7, -11.8, -4.4), (1, -9.8, -.8), "forer", "wood", taper=.8)
    person_anims(m, 3, hold=((14, -10, 26), (0, -52, 0)))


@model
def qdc_perrin(m):
    """A boy in a coat that was somebody's father's. He has been eleven for a very long time."""
    fo.common(m, 291, ["#0a0806", "#2a2018", "#483828", "#66523c"], ["#08070a", "#1e1c22", "#36323a", "#4e4a52"], blood=.05, mud=1)
    m.mat("glove", "worn", HOOD, 297, fine_paint=filth(297, .4, .4)); m.mat("hair", "bark", ["#1a1008", "#4a3018", "#7a5830"], 298); m.mat("quill", "leaf", QUILL, 299); m.mat("lace", "cloth", ["#060404", "#1c120c", "#38261a"], 300); m.mat("brass", "worn", BRASS, 301); m.mat("black", "plain", ["#020102", "#0a0405"], 303)
    fo.person(m, "top", "legs", .86, bare=False)
    fo.head(m, 302, .15, 0, "#4a3018", size=1.08)
    fo.locks(m, 22, "hair", 9, 4, 1.4, 1.08)
    cloth(m, [(4.2, 4, 3), (0, 5.2, 3), (-4.4, 3, 3), (-4.8, 0, 3), (-4.4, -3, 3), (0, -5.2, 3), (4.2, -4, 3)], 19, "hips", "top", 4, 19, 5)
    m.tube([(-.2, 0, 17, 6.8), (-.3, 0, 20, 5.4), (-.3, 0, 22.6, 3.6)], "chest", "top", 13, flat=.84, up=(1, 0, 0), cap=(False, False))
    fo.belt(m, 5.0, "lace"); m.ball((-.6, -5.6, -2), (2.2, 2.0, 3), "chest", "lace", 6, 9)
    m.tube([(.2, 7.8, 9.4, 3.1), (1.2, 7.8, 1, 2.4)], "forel", "glove", 10, cap=(False, False)); hand(m, (1.7, 7.8, -1.4), "forel", "glove", 1, r=.7, curl=1.1)
    for k in range(3):
        feather(m, "chest", (-.6, -5.6 + k * .4, .6), (-3 + k, -8.4 + k, 6), .7)
    # a block perch on a stick, with nothing on it
    m.tube([(2, -8.2, -24, .7), (2, -8.2, 12, .7)], "root", "wood", 6); m.tube([(2, -8.2, 12, 2.4), (2, -8.2, 14.6, 2.8)], "root", "wood", 9); bell(m, "root", (4.6, -8.2, 11), 1.2, "brass")
    person_anims(m, 2, hold=((4, -14, 0), (0, -30, 0)))


# ---------------------------------------------------------------------------
# What stands about
# ---------------------------------------------------------------------------
def still(m):
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


def furniture(m):
    m.mat("plank", "bark", PLANK, 311); m.mat("iron", "worn", IRON, 312); m.mat("lace", "cloth", ["#060404", "#1c120c", "#38261a"], 313); m.mat("bone", "bone", OLD_BONE, 314); m.mat("skull", "bone", OLD_BONE, 315, fine_paint=skull_paint())
    m.mat("quill", "leaf", QUILL, 316); m.mat("brass", "worn", BRASS, 317); m.mat("raw", "muscle", RAW, 318); m.mat("white", "stone", ["#3a3830", "#6a675a", "#96927f", "#b6b19c"], 319); m.mat("hood", "worn", HOOD, 320); m.mat("cloth", "cloth", ["#0a0a08", "#23231c", "#403f33", "#5c5a4a"], 321); m.mat("stone", "stone", STONE, 322); m.mat("black", "plain", ["#020102", "#0a0405"], 323)


@model
def qdc_perch(m):
    """A block, for something a good deal heavier than a hawk to sit on, and what it leaves round the foot of it."""
    furniture(m)
    m.tube([(0, 0, -2, 4), (0, 0, 24, 3.2)], "root", "plank", 8)
    m.tube([(0, 0, 24, 8), (0, 0, 27, 10.4), (0, 0, 38, 11.4), (0, 0, 40, 10.6)], "root", "plank", 13)
    m.tube([(0, 0, 29, 11.2), (0, 0, 31, 11.4)], "root", "iron", 13, cap=(False, False))
    rng = np.random.default_rng(3)
    for k in range(9):
        a = rng.uniform(0, math.tau)
        m.tube([(9 * math.cos(a), 9 * math.sin(a), 40.6, 1.3), (11.6 * math.cos(a), 11.6 * math.sin(a), 38, 1.0), (11.8 * math.cos(a), 11.8 * math.sin(a), 38 - rng.uniform(4, 16), .3)], "root", "white", 5)
    m.tube([(5 * math.cos(a), 5 * math.sin(a), 8, .9) for a in np.linspace(0, math.tau, 11)], "root", "iron", 5)
    chain(m, (5, 0, 7), (16, 7, 1), "root", "iron", 1.2); chain(m, (16, 7, 1), (24, -4, 1), "root", "iron", 1.2)
    for k in range(9):
        a, d = rng.uniform(0, math.tau), rng.uniform(9, 26)
        x, y = d * math.cos(a), d * math.sin(a)
        if k % 3:
            feather(m, "root", (x, y, 1), (x + 7 * math.cos(a + 1.4), y + 7 * math.sin(a + 1.4), 1), 1.0)
        else:
            long_bone(m, (x, y, 1), (x + 8 * math.cos(a + 2), y + 8 * math.sin(a + 2), 1), .8, "root")
    m.ball((14, -9, 2.4), (3.6, 3.0, 2.4), "root", "cloth", 6, 9, lumps=.3, seed=2)        # what it couldn't keep down
    skull(m, (-13, 8, 3.4), (20, 10, 140), .9, jaw=None)
    still(m)


@model
def qdc_mewsbow(m):
    """A bow perch, and somebody is on it. Not awake."""
    furniture(m)
    birdmats(m, 331)
    m.tube([(0, 26 * math.cos(a), 26 * math.sin(a) - 1, 1.7) for a in np.linspace(0, math.pi, 13)], "root", "iron", 6)
    m.tube([(0, 11 * math.cos(a), 25.4 + 2 * math.sin(a), 2.8) for a in np.linspace(.5, math.pi - .5, 6)], "root", "hood", 7)
    m.bone("b", "root", (0, 0, 28)); m.bone("h", "b", (4, 0, 54))
    m.tube([(-4, 0, 32, 4), (-3, 0, 40, 8), (0, 0, 49, 8), (3, 0, 55, 4)], "b", "hide", 11)
    for y in (1, -1):
        m.tube([(-2, y * 4, 34, 3.4), (1, y * 4.6, 29, 1.6)], "b", "scale", 6); talons(m, "b", (1, y * 4.6, 27), .7, y)
        for k in range(8):
            feather(m, "b", (1 - k * .5, y * (7 + k * .3), 51 - k * 1.6), (-8 - k * .6, y * (9 - k * .5), 27 - k * .8), 2.0)
    for k in range(5):
        feather(m, "b", (-6, (k - 2) * 1.4, 36), (-13, (k - 2) * 2.6, 14), 1.8)
    rufter(m, "h", (5, 0, 59), 1.05); beak(m, "h", (5, 0, 58), .8, "h")
    chain(m, (1, 6, 28), (4, 22, 10), "root", "iron", 1)
    for k in range(10):
        a = k * 2.4
        feather(m, "root", (14 * math.cos(a), 18 * math.sin(a), 1), (14 * math.cos(a) + 6 * math.cos(a * 3), 18 * math.sin(a) + 6 * math.sin(a * 3), 1), 1.0)
    m.anim("sleep", 16, lambda t: dict(b=(1.5 * W(t), 2 * W(t, 1, .2), 0), h=(8 * W(t, 1, .1), 6 + 5 * W(t), 16 * W(t, 1, .3))))
    m.loop = .2
    m.show = [0]


@model
def qdc_stonehawk(m):
    """Carved before there was anybody to carve it."""
    furniture(m)
    m.tube([(0, 0, -3, 13), (0, 0, 8, 11.4), (0, 0, 34, 9.4), (0, 0, 37, 11), (0, 0, 40, 11)], "root", "stone", 7, smooth=False)
    m.tube([(-7, 0, 40, 4), (-4, 0, 50, 7.4), (0, 0, 60, 7.6), (3, 0, 67, 4.4)], "root", "stone", 9)
    m.ball((4.6, 0, 70), (5.6, 4.6, 4.8), "root", "stone", 7, 10); m.tube([(8, 0, 70, 2.4), (12.4, 0, 69, 1.4), (13.2, 0, 65.4, .2)], "root", "stone", 6)
    for y in (1, -1):
        m.tube([(1, y * 6.4, 62, 2.6), (-6, y * 7.4, 50, 3.4), (-12, y * 4, 36, .6)], "root", "stone", 6)
    m.tube([(0, 11 * math.cos(a), 32 + 2 * math.sin(a), .8) for a in np.linspace(0, math.pi, 7)], "root", "lace", 4)
    m.bone("bell", "root", (13, 0, 38))
    m.tube([(8, 0, 40.4, 1), (13, 0, 39.6, 1)], "root", "iron", 5); m.tube([(13, 0, 39, .5), (13, 0, 34, .5)], "bell", "lace", 4); bell(m, "bell", (13, 0, 30.6), 3.4, "brass", "stone")
    m.anim("ring", 8, lambda t: dict(bell=(0, 34 * W(t, 1), 14 * W(t, 2))))
    m.show = [0]


@model
def qdc_dish(m):
    """It is pointed at the sky, and it is on, and nobody is on the other end."""
    furniture(m)
    m.mat("od", "worn", OD, 341, fine_paint=filth(341, .1, .7)); m.mat("lamp", "plain", ["#a01808", "#ff5030"], 342, glow=("#ff5030", 9))
    for k in range(3):
        a = k * math.tau / 3 + .4
        m.tube([(26 * math.cos(a), 26 * math.sin(a), -2, 2), (5 * math.cos(a), 5 * math.sin(a), 74, 1.6)], "root", "iron", 6); m.tube([(18 * math.cos(a), 18 * math.sin(a), 26, 1), (18 * math.cos(a + 2.094), 18 * math.sin(a + 2.094), 26, 1)], "root", "iron", 4)
    m.box((-9, -9, 0), (9, 9, 15), "root", "od"); m.tube([(0, 0, 14, 2.6), (0, 0, 90, 2)], "root", "iron", 7)
    m.bone("dish", "root", (0, 0, 90))
    d = np.array((math.cos(.7), 0, math.sin(.7)))
    p = lambda k: tuple(np.array((0, 0, 92)) + d * k)
    m.tube([(*p(0), 5), (*p(4), 16), (*p(11), 27), (*p(19), 34)], "dish", "od", 18, cap=(True, False)); m.tube([(*p(19), 34), (*p(12), 26), (*p(6), 15), (*p(3), 2)], "dish", "iron", 18, cap=(False, True))
    m.tube([(*p(3), 1), (*p(30), .8)], "dish", "iron", 5); m.ball(p(31), 2.6, "dish", "lamp", 5, 7)
    m.anim("turn", 32, lambda t: dict(dish=(0, 0, 50 * W(t))))
    m.loop = .12
    m.show = [0]


@model
def qdc_leaf(m):
    """One leaf of a gate, 60 wide, hung at the origin and shutting towards +y. The chain is newer than the rest."""
    furniture(m)
    m.tube([(0, 0, 0, 2.6), (0, 0, 108, 2.4)], "root", "iron", 7); m.tube([(0, 58, 0, 2), (0, 58, 98, 2)], "root", "iron", 6)
    for z in (8, 50, 92):
        m.tube([(0, 0, z, 1.7), (0, 58, z, 1.7)], "root", "iron", 6)
    for k in range(7):
        y = 7 + k * 7.4
        m.tube([(0, y, 5, 1.3), (0, y, 104, 1.3)], "root", "iron", 6); m.tube([(0, y, 103, 2.4), (0, y, 108, 1.4), (0, y, 116, .1)], "root", "iron", 5)
    for k in range(5):
        a = k * .9
        m.tube([(1.6, 50 + 7 * math.cos(a + q), 52 + 9 * math.sin(a + q) + k - 2, .9) for q in np.linspace(0, 3, 5)], "root", "brass", 5)
    m.box((-3, 53, 44), (3.4, 60, 52), "root", "brass")
    still(m)


@model
def qdc_quill(m):
    """Thrown, point first."""
    m.fine = .6
    furniture(m)
    m.tube([(16, 0, 0, .1), (10, 0, 0, 1.1), (-6, 0, 0, .8)], "root", "bone", 5)
    for r in (0, 1):
        v = [(4, 0, 0)] + ([(-4, 3.4, 0), (-16, 2.4, 0), (-18, 0, 0), (-16, -2.4, 0), (-4, -3.4, 0)] if r else [(-4, 0, 3.4), (-16, 0, 2.4), (-18, 0, 0), (-16, 0, -2.4), (-4, 0, -3.4)])
        t = [(0, k, k + 1) for k in range(1, 5)]
        m.add(v, t + [(a, c, b) for a, b, c in t], [(.5, 0), (0, .3), (.1, .9), (.5, 1), (.9, .9), (1, .3)], "root", "quill")
    still(m)


if __name__ == "__main__":
    mm.main()
