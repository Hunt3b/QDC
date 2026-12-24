#!/usr/bin/env python3
"""What lives in the Tithewood: the Flock, the ones still hanging, the wild men
and the thing they all belong to.

    python3 tools/make_flock.py              all of them, into qdc/progs
    python3 tools/make_flock.py -p out.png   and draw a picture of them

They use the same frames as the monsters in make_models.py.
"""
import math

import numpy as np

import make_models as mm
from bodies import BONE, OLD_BONE, RAW, cloth, hand, long_bone, ribcage, skull, skull_paint, spine
from make_models import W, body, curl, model, monster_anims, tentacle

mm.MODELS.clear()
S = lambda t: math.sin(t * math.pi)              # up and back down
WOOL = ["#0d0b09", "#2e2820", "#5a5040", "#8a7e66", "#aaa088"]
RUST = ["#120806", "#33160c", "#5c2c16", "#7e4a28", "#8c6a4a"]


def ram_skull(m, bone, at, size=1.0, mat="skull", jaw=14, eyes="ember"):
    """Long in the face, nothing in the sockets but a little light."""
    x, y, z = at
    s = size
    m.tube([(x - 5 * s, y, z + 1.6 * s, 2.2 * s), (x - 1 * s, y, z + 2.2 * s, 4.0 * s), (x + 4 * s, y, z + .6 * s, 3.2 * s), (x + 9 * s, y, z - 2.6 * s, 2.0 * s), (x + 13 * s, y, z - 5.6 * s, 1.5 * s), (x + 14.6 * s, y, z - 7 * s, .7 * s)], bone, mat, 9)
    for q in (1, -1):
        m.ball((x + 2.6 * s, y + q * 2.9 * s, z + 1.2 * s), (1.9 * s, 1.1 * s, 1.7 * s), bone, "black", 5, 7)
        m.ball((x + 3.0 * s, y + q * 3.3 * s, z + 1.1 * s), .75 * s, bone, eyes, 4, 5)
        m.tube([(x + 1 * s, y + q * 3.4 * s, z + 3.4 * s, .9 * s), (x + 4.6 * s, y + q * 2.9 * s, z + 2.8 * s, .7 * s)], bone, mat, 5)     # brow
        m.tube([(x + 12.4 * s, y + q * .8 * s, z - 4.4 * s, .5 * s), (x + 13.8 * s, y + q * .7 * s, z - 5.4 * s, .5 * s)], bone, "black", 4)
        a = math.radians(jaw)
        m.tube([(x, y + q * 2.2 * s, z - 1.6 * s, .8 * s), (x + 5 * s, y + q * 1.6 * s, z - (4 + 5 * math.sin(a)) * s, .8 * s), (x + 11.5 * s, y + q * .4 * s, z - (7.4 + 12 * math.sin(a)) * s, .5 * s)], bone, mat, 5)
        for k in range(5):
            t = .35 + k * .14
            m.tube([(x + (4 + 9 * t) * s, y + q * 1.5 * s, z - (1.4 + 4.6 * t) * s, .45 * s), (x + (4 + 9 * t) * s, y + q * 1.5 * s, z - (3 + 4.9 * t) * s, .12 * s)], bone, "bone", 4)


def horn(m, bone, at, y, size, turns=1.15, mat="horn"):
    """A ram's horn, curling out and round."""
    pts, n = [], 11
    for i in range(n):
        t = i / (n - 1)
        a = -1.2 + t * math.tau * turns
        r = size * (1 - .62 * t)
        pts.append((at[0] - r * math.sin(a) * .9 - size * .55, at[1] + y * (size * .15 + t * size * 1.15), at[2] + r * math.cos(a) - size * .1, size * .3 * (1 - t) ** .8 + .12))
    m.tube(pts, bone, mat, 7)


def antler(m, bone, at, y, size, seed, mat="horn"):
    """Branches, and more of them than there should be."""
    rng = np.random.default_rng(seed)
    o, d = np.array(at, float), np.array((-.25, y * .75, .8))
    pts = []
    for i in range(6):
        t = i / 5
        pts.append((*o, size * .055 * (1 - .8 * t) + .15))
        if i:
            e = np.array((rng.uniform(.2, .9), y * rng.uniform(-.2, .5), rng.uniform(.5, 1)))
            e /= np.linalg.norm(e)
            l = size * rng.uniform(.2, .42) * (1.1 - t * .5)
            q = o + e * l * .6
            m.tube([(*o, size * .035 * (1 - .6 * t) + .1), (*q, size * .026), (*(q + np.array((-.15, y * .1, .4)) * l), .1)], bone, mat, 5)
        d = d + np.array((.12, y * -.12, .05)) + rng.normal(0, .08, 3)
        d /= np.linalg.norm(d)
        o = o + d * size / 5
    m.tube(pts, bone, mat, 7)


def bell(m, bone, at, r, mat="rust", tongue="black"):
    x, y, z = at
    m.tube([(x, y, z + r * 1.2, r * .2), (x, y, z + r, r * .62), (x, y, z + r * .1, r * .74), (x, y, z - r * .7, r), (x, y, z - r * .95, r * 1.22), (x, y, z - r * .8, r * .85), (x, y, z + r * .4, r * .5)], bone, mat, 10, cap=(True, False), smooth=False)
    m.ball((x, y, z - r * .9), r * .28, bone, tongue, 4, 6)


def tufts(m, bone, at, r, n, seed, mat="wool"):
    """Matted wool, in lumps, over whatever is under it."""
    rng = np.random.default_rng(seed)
    for _ in range(n):
        v = rng.normal(0, 1, 3)
        v /= np.linalg.norm(v)
        v[2] = abs(v[2]) * .9
        p = np.array(at) + v * np.array(r)
        q = rng.uniform(.24, .42) * min(r)
        m.ball(p, (q * 1.35, q * 1.2, q * .85), bone, mat, 4, 6, lumps=.22, seed=int(rng.integers(999)))
        if rng.random() < .55:
            m.tube([(*p, q * .5), (*(p + v * q * .6 - (0, 0, q * 1.3)), q * .3), (*(p + v * q * .7 - (0, 0, q * 2.6)), .1)], bone, mat, 4)


@model
def qdc_lamb(m):
    """The Fleeced: people, once. They go on all fours now, and somebody has sewn them into a fleece."""
    m.fine = 1.0
    m.mat("raw", "muscle", RAW, 101); m.mat("wool", "leaf", WOOL, 102); m.mat("bone", "bone", OLD_BONE, 103)
    m.mat("skull", "bone", OLD_BONE, 104); m.mat("black", "plain", ["#020102", "#0a0405"], 105)
    m.mat("ember", "plain", ["#c86a10", "#ffb030"], 106, glow=("#ffb030", 9)); m.mat("rust", "worn", RUST, 107); m.mat("horn", "bone", ["#0c0806", "#2a2018", "#55452f", "#857050"], 108)
    m.bone("body", "root", (0, 0, 4)); m.bone("fore", "body", (2, 0, 6)); m.bone("neck", "fore", (13, 0, 8)); m.bone("head", "neck", (19, 0, 11))
    m.tube([(-15, 0, 5, 4.6), (-9, 0, 7.4, 5.6), (-1, 0, 7.0, 4.6)], "body", "raw", 10)
    m.tube([(-2, 0, 7, 4.6), (6, 0, 8.4, 6.8), (13, 0, 8, 5.2)], "fore", "raw", 10)
    for k in range(6):                       # the ribs show through underneath
        for y in (1, -1):
            m.tube([(9 - k * 2.4, y * 1, 13.6 - k * .3, .5), (9 - k * 2.4, y * 6.6, 9, .55), (8.6 - k * 2.4, y * 4.6, 3.4, .5), (8 - k * 2.4, y * 1.2, 1.8, .3)], "fore", "bone", 4)
    for k in range(9):
        m.tube([(-14 + k * 3, 0, 12 + math.sin(k * .5) * 1.6, .9), (-15.6 + k * 3, 0, 16 + math.sin(k * .5) * 1.6, .12)], "body" if k < 5 else "fore", "bone", 4)
    tufts(m, "body", (-9, 0, 8), (7.5, 6.6, 5.2), 13, 5)
    tufts(m, "fore", (6, 0, 9), (8, 7.6, 6.4), 15, 6)
    m.tube([(12, 0, 8, 3.6), (17, 0, 10.6, 2.6), (20, 0, 12, 2.4)], "neck", "raw", 8)
    tufts(m, "neck", (14.5, 0, 9), (3.6, 4.6, 3.8), 7, 7)
    ram_skull(m, "head", (22, 0, 12), .82)
    for y in (1, -1):
        horn(m, "head", (20.5, y * 2.4, 15), y, 5.2, 1.0)
    bell(m, "neck", (17, 0, 2.2), 2.7)
    m.tube([(16, 3.4, 9, .4), (17, 0, 5.4, .4), (16, -3.4, 9, .4)], "neck", "black", 4)
    for s, y in (("l", 1), ("r", -1)):
        # arms at the front, still hands; legs at the back, folded the wrong way
        m.bone("arm" + s, "fore", (9, y * 5, 8)); m.bone("hand" + s, "arm" + s, (11, y * 8, -7))
        m.tube([(9, y * 5, 9, 2.8), (11.6, y * 7.6, 1, 2.2), (11, y * 8, -7, 1.6)], "arm" + s, "raw", 8)
        m.tube([(11, y * 8, -6.6, 1.7), (13.4, y * 8.2, -14, 1.5), (14.4, y * 8, -21.4, 1.1)], "hand" + s, "raw", 7)
        for k in range(4):
            m.tube([(14.2, y * 8 + (k - 1.5) * .8, -21.4, .55), (17.4, y * 8 + (k - 1.5) * 1.6, -23.1, .45), (20, y * 8 + (k - 1.5) * 2.1, -23.8, .1)], "hand" + s, "bone", 4)
        m.bone("leg" + s, "body", (-11, y * 4, 6)); m.bone("shin" + s, "leg" + s, (-6, y * 6, -5)); m.bone("foot" + s, "shin" + s, (-16, y * 6, -13))
        m.tube([(-11, y * 4, 7, 3.6), (-8.4, y * 5.6, 0, 3.0), (-6, y * 6, -5, 1.8)], "leg" + s, "raw", 8)
        m.tube([(-6, y * 6, -4.6, 1.9), (-11, y * 6, -9.4, 1.6), (-16, y * 6, -13, 1.1)], "shin" + s, "raw", 7)
        m.tube([(-16, y * 6, -12.6, 1.2), (-14.4, y * 6, -19, 1.1), (-12.6, y * 6, -23, 1.7), (-10.4, y * 6, -23.8, .5)], "foot" + s, "bone", 6)
        tufts(m, "leg" + s, (-9.6, y * 5, 3), (2.8, 2.6, 3.4), 5, 8 + (y > 0))

    def legs(f, t, k, bound=False):
        for s, p in (("l", 0), ("r", .12 if bound else .5)):
            f["arm" + s] = (0, -46 * k * W(t, 1, p), 0); f["hand" + s] = (0, 34 * k * max(0, W(t, 1, p + .3)), 0)
            f["leg" + s] = (0, -40 * k * W(t, 1, p + .45), 0); f["shin" + s] = (0, 30 * k * max(0, W(t, 1, p + .7)), 0); f["foot" + s] = (0, -26 * k * max(0, W(t, 1, p + .8)), 0)
        return f
    monster_anims(m,
        lambda t: legs(dict(body=(0, 2 * W(t), 0), neck=(0, 22 + 8 * W(t), 10 * W(t, 1, .3)), head=(18 * W(t, 2), 14, 0)), t, .04),
        lambda t: legs(dict(root=(0, 0, 0, 0, 0, 3.4 * max(0, W(t))), body=(0, 13 * W(t, 1, .1), 0), fore=(0, -16 * W(t, 1, .1), 0), neck=(0, 6 - 10 * W(t), 0), head=(10 * W(t), 6, 0)), t, 1, True),
        lambda t: legs(dict(body=(0, -22 * S(min(1, t * 1.7)), 0, 6 * S(t), 0, 2 * S(t)), neck=(0, -30 * S(min(1, t * 2)) + 24 * (t > .5), 24 * W(t, 2)), head=(0, 36 * W(t, 2), 0), arml=(0, -90 * S(t), 0), armr=(0, -70 * S(t), 0)), t, .1),
        lambda t: legs(dict(body=(14 * S(t), 8, 0), neck=(30 * S(t), -40 * S(t), 30), head=(40 * S(t), 0, 0)), t, .3),
        lambda t: dict(root=(96 * min(1, t * 1.4), 0, 0, 0, 0, -13 * min(1, t * 1.4)), neck=(0, 40 * t, 34 * t), head=(30 * t, 30 * t, 0), arml=(0, -60 * t, 0), armr=(0, -30 * t, 0), legl=(0, 40 * t, 0), legr=(0, 10 * t, 0), shinl=(0, 30 * S(t * 2), 0)))


@model
def qdc_hanger(m):
    """The Unburied: cut down by nobody. The rope goes up into the fog, and it moves."""
    m.fine = 1.0
    m.mat("raw", "muscle", RAW, 111); m.mat("skin", "flesh", ["#15110e", "#3c342a", "#6a5e4c", "#938670"], 112); m.mat("bone", "bone", BONE, 113)
    m.mat("rope", "cloth", ["#120d07", "#33271a", "#5c492f", "#7d6644"], 114); m.mat("shroud", "cloth", ["#0b0908", "#241d18", "#40362c", "#5a4d3e"], 115)
    m.mat("root", "bark", ["#0c0806", "#291b12", "#46301f", "#63472e"], 116); m.mat("skull", "bone", BONE, 117, fine_paint=skull_paint())
    m.mat("ember", "plain", ["#4a8a30", "#a8ff60"], 118, glow=("#a8ff60", 9))
    m.bone("sway", "root", (0, 0, 190)); m.bone("chest", "sway", (0, 0, 22)); m.bone("head", "chest", (0, 0, 20)); m.bone("hips", "chest", (0, 0, 2))
    # the rope, with a knot behind the ear
    m.tube([(-1, 2.2, 23, .9), (-1.6, 2.6, 60, .8), (0, 1, 120, .8), (0, 0, 190, .8)], "sway", "rope", 5)
    m.tube([(2.6, 0, 20.4, .8), (0, 2.8, 21.4, .8), (-2.6, 0, 22.4, .8), (0, -2.8, 21, .8), (2.6, 0, 20.4, .8)], "chest", "rope", 5)
    for k in range(4):
        m.tube([(-1.4, 2.7, 22 + k * 1.3, 1.4), (-1.4, 2.7, 22.9 + k * 1.3, 1.4)], "chest", "rope", 6)
    # neck, much too long now
    m.tube([(0, 0, 14, 2.4), (0, 0, 20, 1.5), (.8, 0, 24, 1.4)], "chest", "raw", 8)
    skull(m, (3.4, -1.2, 24.6), (34, 46, -10), 1.05, "head", "skull", "bone", jaw=44, eyes="ember")
    m.tube([(5.4, -1.6, 19.6, .8), (6.4, -1.6, 15, .75), (6.0, -1.6, 10, .3)], "head", "raw", 5, flat=.5)
    m.tube([(-.6, 0, -4, 3.4), (-.4, 0, 3, 4.0), (0, 0, 10, 5.6), (0, 0, 15, 4.4)], "chest", "skin", 11, flat=.66, up=(1, 0, 0))
    ribcage(m, "chest", r=1.04, n=8, thick=.5)
    m.ball((2.4, 0, 1.4), (2.6, 3.6, 4.2), "chest", "raw", 6, 9, lumps=.15, seed=3)
    # roots have come up into it and gone on growing
    for i, (y, l) in enumerate(((-2.4, 34), (0, 42), (2.2, 30), (1, 38))):
        tentacle(m, f"r{i}_", "hips", (1.5 + (i % 2), y, 1), (.12 * (i % 3 - 1), y * .05, -1), l, 2.0, "root", 5, 5)
    cloth(m, [(3.6, -5, 13), (5, 0, 11), (3.6, 5, 13)], 26, "chest", "shroud", 4)
    cloth(m, [(-3.2, 5, 16), (-4, 0, 17), (-3.2, -5, 16)], 34, "chest", "shroud", 5)
    for s, y in (("l", 1), ("r", -1)):       # arms that have stretched
        m.bone("arm" + s, "chest", (0, y * 6, 13)); m.bone("fore" + s, "arm" + s, (0, y * 8, -4))
        m.tube([(0, y * 5.4, 14, 1.9), (.4, y * 7.4, 6, 1.7), (0, y * 8, -4, 1.1)], "arm" + s, "skin", 7)
        m.tube([(0, y * 8, -3.6, 1.3), (1, y * 8.2, -12, 1.2), (1.4, y * 8, -22, .8)], "fore" + s, "raw", 7)
        long_bone(m, (.4, y * 8.6, -3), (1.6, y * 8.6, -21), .45, "fore" + s, "bone")
        for k in range(4):
            q = y * 8 + (k - 1.5) * .9
            m.tube([(1.4, q, -22, .55), (3.2, q + (k - 1.5) * .5, -28, .5), (6.4, q + (k - 1.5) * .9, -33, .1)], "fore" + s, "bone", 4)

    def roots(f, t, k=1.0):
        for i in range(4):
            curl(f, f"r{i}_", 5, 9 * k, 12 * k, t, i * .23)
        return f
    monster_anims(m,
        lambda t: roots(dict(sway=(3 * W(t), 0, 0), chest=(0, 0, 14 * W(t)), head=(0, 6 * W(t, 2), 0), arml=(-3, -4 * W(t), 0), armr=(3, 4 * W(t), 0)), t),
        lambda t: roots(dict(sway=(4 * W(t), 9 + 3 * W(t, 2), 0), chest=(6 * W(t), -6, 8 * W(t)), arml=(-8, -54 + 10 * W(t), 0), armr=(8, -54 - 10 * W(t), 0), forel=(0, -26, 0), forer=(0, -26, 0), head=(0, -8, 12 * W(t))), t, 1.2),
        lambda t: roots(dict(sway=(0, -12 * S(min(1, t * 2)) + 24 * S(max(0, t - .4) / .6), 0), chest=(0, 12 * S(t), 0), arml=(-10, -40 - 100 * S(t), 0), armr=(10, -40 - 100 * S(t), 0), forel=(0, -20 * S(t), 0), forer=(0, -20 * S(t), 0), head=(0, -40 * S(t), 0)), t, 2),
        lambda t: roots(dict(sway=(8 * W(t, 2), -10 * S(t), 0), chest=(0, 0, 60 * S(t)), arml=(-50 * S(t), 0, 0), armr=(50 * S(t), 0, 0)), t, 2),
        lambda t: roots(dict(sway=(0, 0, 0, 0, 0, -36 * min(1, t * 1.6) ** 2), chest=(0, 78 * max(0, t - .4) / .6, 16 * t), arml=(-70 * t, 0, 0), armr=(60 * t, 0, 0), head=(0, 30 * t, 0)), t, 1 - t))


@model
def qdc_woodwose(m):
    """A wild man of the wood. The mask was hammered on hot. The arm was their own idea."""
    m.fine = 1.0
    m.mat("hide", "bark", ["#0b0806", "#241a11", "#43331f", "#62502f"], 121); m.mat("raw", "muscle", RAW, 122); m.mat("iron", "worn", ["#0b0a0a", "#262424", "#454241", "#6a6460", "#8c847c"], 123)
    m.mat("rust", "worn", RUST, 124); m.mat("fur", "leaf", ["#0a0806", "#1e1710", "#382c1e", "#54452f"], 125); m.mat("bone", "bone", OLD_BONE, 126)
    m.mat("skull", "bone", OLD_BONE, 131, fine_paint=skull_paint()); m.mat("ember", "plain", ["#d86010", "#ffc040"], 127, glow=("#ffc040", 9)); m.mat("black", "plain", ["#020102", "#0a0405"], 128)
    m.mat("log", "wood", ["#0e0906", "#2c1c10", "#4c331d", "#6b4c2c"], 129); m.mat("horn", "bone", ["#0c0806", "#2a2018", "#55452f", "#857050"], 130)
    m.bone("hips", "root", (0, 0, 4)); m.bone("chest", "hips", (0, 0, 10)); m.bone("head", "chest", (6, 0, 42))
    m.ball((0, 0, 5), (10, 12, 9), "hips", "hide", 8, 12, lumps=.05)
    m.tube([(0, 0, 6, 11), (1, 0, 16, 13), (-1, 0, 28, 16.5), (-1, 0, 38, 14), (2, 0, 44, 7)], "chest", "hide", 14, flat=.78, up=(1, 0, 0))
    m.ball((8.6, 0, 16), (5, 8.4, 9), "chest", "raw", 8, 12, lumps=.08, seed=2)      # a belly with a seam in it
    for k in range(5):
        m.tube([(13.4 - abs(k - 2) * .9, -2.4, 10 + k * 3, .5), (14.0 - abs(k - 2) * .9, 2.4, 11 + k * 3, .5)], "chest", "iron", 4)
    tufts(m, "chest", (-3, 0, 34), (11, 15, 10), 26, 3, "fur")
    tufts(m, "hips", (-1, 0, 3), (10, 11, 5), 12, 4, "fur")
    # an iron mask, riveted, with a grille to breathe through
    m.ball((9, 0, 45), (6.6, 6.2, 7.6), "head", "raw", 7, 10)
    m.tube([(9.4, 0, 53, 4.4), (10, 0, 49, 7.0), (10.4, 0, 43, 6.8), (11, 0, 37.4, 4.6)], "head", "iron", 12, smooth=False)
    m.tube([(15.8, 0, 52, 1.0), (17.2, 0, 45, 1.2), (16.2, 0, 38, .9)], "head", "rust", 5)
    for y in (1, -1):
        m.box((15.4, y * 3.2 - 1.8, 45.8), (17.4, y * 3.2 + 1.8, 47.4), "head", "ember")
        m.box((15.2, y * 3.2 - 2.4, 47.5), (17.8, y * 3.2 + 2.4, 48.6), "head", "iron")
        for k in range(3):
            m.box((15.0, y * 2.4 - 1.5, 38.8 + k * 1.7), (16.5, y * 2.4 + 1.5, 39.5 + k * 1.7), "head", "black")
        antler(m, "head", (8, y * 4.4, 50), y, 20, 14 + y, "horn")
    for s, y in (("l", 1), ("r", -1)):
        m.bone("leg" + s, "hips", (0, y * 7, 2)); m.bone("shin" + s, "leg" + s, (3, y * 9, -9))
        m.tube([(0, y * 6.6, 4, 7), (3, y * 8.4, -4, 6), (3, y * 9, -10, 4)], "leg" + s, "hide", 9)
        m.tube([(3, y * 9, -8.6, 4.6), (0, y * 9.4, -16, 4.2), (0, y * 9.4, -21, 4), (4.4, y * 9.6, -23, 3)], "shin" + s, "hide", 8)
        m.ball((2.4, y * 9.6, -22), (6, 3.8, 2.3), "shin" + s, "hide", 5, 8)
        tufts(m, "shin" + s, (0, y * 9.4, -14), (4.4, 4.2, 3), 6, 11 + y, "fur")
        m.bone("arm" + s, "chest", (0, y * 15, 37)); m.bone("fore" + s, "arm" + s, (2, y * 20, 20))
        m.ball((-1, y * 15, 38), (7.6, 6.6, 7), "arm" + s, "hide", 7, 10, lumps=.06)
        m.tube([(0, y * 16, 37, 6), (1, y * 19, 28, 5.4), (2, y * 20, 19, 4)], "arm" + s, "hide", 9)
        tufts(m, "arm" + s, (-1, y * 16, 38), (6.6, 5.6, 5.4), 8, 21 + y, "fur")
    # the left hand
    m.tube([(2, 20, 21, 4.4), (6, 21, 11, 4.8), (9, 20.6, 2, 3.4)], "forel", "hide", 9)
    for k in range(4):
        m.tube([(9, 18.4 + k * 1.6, 2, 1.5), (13, 17.6 + k * 2.2, -3, 1.3), (14.6, 17.6 + k * 2.2, -8, .2)], "forel", "bone", 5)
    # and what they did with the right: a post, driven in, with iron through it
    m.tube([(2, -20, 21, 4.4), (5, -21, 13, 5.0), (7, -21, 8, 4.4)], "forer", "raw", 9)
    m.tube([(5.6, -21, 12, 4.0), (12, -21.6, -2, 4.8), (18, -22, -14, 5.6), (20, -22, -18, 5.0)], "forer", "log", 9, smooth=False)
    for k in (0, 1, 2):
        c = np.array((9 + k * 4.2, -21.3 - k * .3, 4 - k * 8.6))
        m.tube([(*(c - (1, 0, -2.2)), 5.6), (*(c + (1, 0, -2.2)), 5.8)], "forer", "rust", 9, smooth=False)
    for k in range(9):
        a, z = k * 2.4, k % 3
        c = np.array((13 + z * 2.4, -21.7, -4 - z * 4.8))
        d = np.array((math.cos(a) * .8, math.sin(a), math.cos(a) * .5))
        m.tube([(*(c + d * 4), 1.0), (*(c + d * 10.5), .1)], "forer", "iron", 4)
    for k, (y, z) in enumerate(((-8, 3), (0, 1), (8, 3))):        # belt trophies
        skull(m, (9.5 - abs(y) * .28, y, z), (0, 20, y * 5), .72, "hips", "skull", "bone", jaw=None if k else 20, lat=7, lon=10)

    def walk(f, t, k):
        for s, p in (("l", 0), ("r", .5)):
            f["leg" + s] = (0, -30 * k * W(t, 1, p), 0); f["shin" + s] = (0, 34 * k * max(0, W(t, 1, p + .3)), 0)
        return f
    monster_anims(m,
        lambda t: walk(dict(chest=(0, 6 + 2 * W(t), 0), head=(0, 4 * W(t), 10 * W(t, 1, .3)), armr=(0, 6 * W(t), 0), arml=(0, -5 * W(t), 0)), t, 0),
        lambda t: walk(dict(hips=(0, 0, 0, 0, 0, 2 * abs(W(t))), chest=(5 * W(t), 16, 8 * W(t)), head=(0, -10, -8 * W(t)), arml=(0, 28 * W(t), 0), armr=(0, -22 * W(t) + 8, 0), forel=(0, -30, 0)), t, 1),
        lambda t: walk(dict(chest=(0, -20 * S(min(1, t * 1.6)) + (52 * min(1, (t - .45) * 5) if t > .45 else 0), 16 * S(t)), armr=(0, -150 * min(1, t * 2.4) + (150 * min(1, (t - .45) * 5) if t > .45 else 0), 0), arml=(-20 * S(t), 24 * S(t), 0), head=(0, -20 * S(t), 0)), t, .1),
        lambda t: walk(dict(chest=(12 * S(t), -20 * S(t), 14 * S(t)), head=(20 * S(t), -14, 0), arml=(-30 * S(t), 0, 0)), t, .2),
        lambda t: dict(root=(0, 0, 0, 0, 0, -14 * min(1, t * 1.3)), hips=(0, 84 * max(0, min(1, (t - .25) * 1.6)), 0), chest=(0, 10 * S(t), 8 * t), legl=(0, -80 * min(1, t * 2) * (1 - t * .6), 0), legr=(0, -70 * min(1, t * 2) * (1 - t * .6), 0), shinl=(0, 90 * min(1, t * 2) * (1 - t * .7), 0), shinr=(0, 90 * min(1, t * 2) * (1 - t * .7), 0), arml=(0, -100 * t, 0), armr=(0, -60 * t, 0), head=(20 * t, 0, 0)))


@model
def qdc_bellwether(m):
    """What the Flock follows. Half as tall again as a shambler, most of it leg."""
    m.fine = 1.3
    m.mat("raw", "muscle", RAW, 141); m.mat("wool", "leaf", ["#0b0a09", "#25211c", "#4a4338", "#746b5a", "#968c76"], 142); m.mat("bone", "bone", OLD_BONE, 143); m.mat("skull", "bone", OLD_BONE, 144)
    m.mat("black", "plain", ["#020102", "#0a0405"], 145); m.mat("ember", "plain", ["#d84010", "#ff8a30"], 146, glow=("#ff8a30", 9)); m.mat("bell", "worn", ["#0c0a06", "#2f2814", "#5a4c24", "#857238", "#a8965a"], 147)
    m.mat("horn", "bone", ["#080605", "#1e1611", "#3f3223", "#66553a"], 148); m.mat("rope", "cloth", ["#120d07", "#33271a", "#5c492f"], 149); m.mat("gut", "flesh", ["#180505", "#4c1713", "#84392e", "#b47862"], 150)
    m.mat("face", "bone", BONE, 151, fine_paint=skull_paint()); m.mat("shroud", "cloth", ["#070605", "#171310", "#2c251e", "#413829"], 152)
    m.bone("hips", "root", (-20, 0, 62)); m.bone("chest", "hips", (-6, 0, 72)); m.bone("neck", "chest", (20, 0, 96)); m.bone("head", "neck", (44, 0, 122)); m.bone("bell", "chest", (14, 0, 84))
    # a long back, high at the shoulder
    m.tube([(-34, 0, 60, 7), (-24, 0, 66, 11), (-8, 0, 74, 10), (0, 0, 78, 9)], "hips", "raw", 12)
    m.tube([(-4, 0, 78, 10), (8, 0, 88, 15), (20, 0, 95, 12), (24, 0, 97, 7)], "chest", "raw", 12)
    for k in range(7):                       # the ribs hang open, and the bell hangs in them
        for y in (1, -1):
            x = 22 - k * 4.4
            m.tube([(x, y * 3, 101 - k * 3.4, 1.4), (x + 1, y * 15, 92 - k * 3.2, 1.5), (x + 2, y * 16, 78 - k * 2.4, 1.3), (x + 4, y * (9 - k * .4), 66 - k * 1.2, .9), (x + 6, y * (6 - k * .4), 63 - k, .2)], "chest", "bone", 5)
    for k in range(11):
        x = -30 + k * 5.2
        z = 71 + 32 / (1 + math.exp(-(x + 2) / 9))
        m.tube([(x, 0, z, 2.0), (x - 4, 0, z + 9 + 3 * S(k / 10), .2)], "hips" if k < 5 else "chest", "bone", 5)
    m.tube([(14, 0, 92, .8), (14, 0, 84, .8)], "bell", "rope", 5)
    bell(m, "bell", (14, 0, 74), 8.4, "bell", "ember")
    tufts(m, "chest", (8, 0, 93), (17, 14, 9), 30, 5)
    tufts(m, "hips", (-20, 0, 68), (15, 11, 8), 20, 6)
    m.ball((-8, 0, 62), (11, 7, 7), "hips", "gut", 7, 10, lumps=.12, seed=4)
    for i, (x, y, l) in enumerate(((-12, 3, 26), (-6, -3, 32), (-1, 2, 20))):
        m.tube([(x, y, 60, 1.6), (x + 3, y + 2, 60 - l * .4, 1.4), (x - 1, y - 1, 60 - l * .8, 1.3), (x + 1, y, 60 - l, .3)], "hips", "gut", 6)
    for i, (x, y, z, q) in enumerate(((2, 13, 88, 1), (4, -14, 86, -1), (-22, 10, 66, 1), (-18, -11, 68, -1), (18, 11, 98, 1))):       # those it has taken look out of the wool
        skull(m, (x, y, z), (0, 0, 90 * q), 1.05, "chest" if x > -10 else "hips", "face", "bone", jaw=36, lat=8, lon=12)
    m.tube([(20, 0, 95, 7), (30, 0, 106, 5), (40, 0, 118, 4), (46, 0, 123, 4)], "neck", "raw", 10)
    for k in range(6):
        t = k / 5
        m.tube([(20 + 24 * t, 0, 101 + 24 * t, 1.4), (15 + 24 * t, 0, 108 + 24 * t, .2)], "neck", "bone", 4)
    tufts(m, "neck", (27, 0, 103), (7, 7, 8), 14, 8)
    ram_skull(m, "head", (48, 0, 124), 1.75, jaw=24)
    for y in (1, -1):
        horn(m, "head", (46, y * 6, 131), y, 13, 1.2)
        antler(m, "head", (42, y * 4, 130), y, 52, 30 + y)
        for k, (dx, dy, l) in enumerate(((-8, 26, 15), (-2, 36, 22))):       # ropes on the antlers, and what's on the ropes
            p = (42 + dx, y * dy, 152 + k * 5)
            m.tube([(*p, .5), (p[0], p[1], p[2] - l, .5)], "head", "rope", 4)
            skull(m, (p[0], p[1], p[2] - l - 4), (0, 10, 20 * y), .95, "head", "face", "bone", jaw=30 if k else None, lat=7, lon=10)
    cloth(m, [(20, 12, 100), (4, 16, 92), (-12, 13, 80), (-28, 10, 70)], 40, "chest", "shroud", 3, 13, 6)
    cloth(m, [(20, -12, 100), (4, -16, 92), (-12, -13, 80), (-28, -10, 70)], 44, "chest", "shroud", 6, 13, 6)
    for s, y in (("l", 1), ("r", -1)):
        # in front, arms: three joints of them, and hands to walk on
        m.bone("arm" + s, "chest", (18, y * 10, 92)); m.bone("fore" + s, "arm" + s, (28, y * 22, 50)); m.bone("hand" + s, "fore" + s, (38, y * 24, -4))
        m.tube([(18, y * 9, 94, 7), (24, y * 17, 74, 5), (28, y * 22, 50, 3.2)], "arm" + s, "raw", 9)
        m.tube([(28, y * 22, 52, 3.8), (31, y * 24, 32, 3.4), (37, y * 24, 6, 2.2), (38, y * 24, -4, 2)], "fore" + s, "raw", 8)
        long_bone(m, (26, y * 23.4, 50), (36, y * 26, -3), 1.1, "fore" + s, "bone")
        for k in range(5):
            q = (k - 2) * 3.0
            m.tube([(38, y * 24 + q * .3, -4, 1.7), (45 - abs(k - 2), y * 24 + q, -10, 1.5), (51 - abs(k - 2) * 2, y * 24 + q * 1.7, -20, 1.0), (54 - abs(k - 2) * 2, y * 24 + q * 1.8, -24, .15)], "hand" + s, "bone", 5)
        # behind, a goat's legs
        m.bone("leg" + s, "hips", (-24, y * 8, 62)); m.bone("shin" + s, "leg" + s, (-12, y * 13, 32)); m.bone("foot" + s, "shin" + s, (-34, y * 14, 10))
        m.tube([(-24, y * 7, 66, 9), (-18, y * 11, 48, 7), (-12, y * 13, 32, 3.6)], "leg" + s, "raw", 10)
        m.tube([(-12, y * 13, 34, 4), (-22, y * 13.6, 22, 3.4), (-34, y * 14, 10, 2.2)], "shin" + s, "raw", 8)
        m.tube([(-34, y * 14, 11, 2.4), (-31, y * 14, -6, 2.0), (-28, y * 14, -18, 2.4), (-25, y * 14, -23.6, 4.2)], "foot" + s, "bone", 8)
        tufts(m, "leg" + s, (-21, y * 9.5, 56), (7, 6, 8), 9, 31 + y)

    def go(f, t, k):
        for s, p in (("l", 0), ("r", .5)):
            f["arm" + s] = (0, -20 * k * W(t, 1, p), 0); f["fore" + s] = (0, 22 * k * max(0, W(t, 1, p + .28)), 0); f["hand" + s] = (0, 26 * k * max(0, W(t, 1, p + .3)), 0)
            f["leg" + s] = (0, -22 * k * W(t, 1, p + .5), 0); f["shin" + s] = (0, -20 * k * max(0, W(t, 1, p + .78)), 0); f["foot" + s] = (0, 24 * k * max(0, W(t, 1, p + .8)), 0)
        return f
    ring = lambda t, k=1: dict(bell=(10 * k * W(t, 2), 26 * k * W(t, 2, .1), 0))
    monster_anims(m,
        lambda t: go({**ring(t, .25), "neck": (0, 10 + 5 * W(t), 12 * W(t, 1, .2)), "head": (16 * W(t, 1, .1), 16, 0), "chest": (0, 2 * W(t), 0)}, t, .03),
        lambda t: go({**ring(t, .8), "root": (0, 0, 0, 0, 0, 3 * abs(W(t))), "chest": (4 * W(t), 3, 5 * W(t)), "neck": (0, 26 + 6 * W(t, 2), -6 * W(t)), "head": (6 * W(t), -4, 0)}, t, 1),
        # reared up on the hind legs, then everything comes down
        lambda t: go({**ring(t, 1.4), "hips": (0, -34 * S(min(1, t * 1.4)) + (30 * min(1, (t - .5) * 4) if t > .5 else 0), 0, 8 * t, 0, 0), "neck": (0, -30 * S(min(1, t * 1.6)) + (50 * min(1, (t - .5) * 4) if t > .5 else 0), 0), "head": (0, 30 * S(t), 0),
                         "arml": (-10 * S(t), -80 * S(t), 0), "armr": (10 * S(t), -80 * S(t), 0), "forel": (0, -30 * S(t), 0), "forer": (0, -30 * S(t), 0)}, t, 0),
        lambda t: go({**ring(t, 1.5), "chest": (8 * W(t, 2), -8 * S(t), 10 * S(t)), "neck": (30 * S(t), -36 * S(t), 24 * S(t)), "head": (40 * S(t), 0, 0)}, t, .2),
        lambda t: {"root": (0, 0, 0, 0, 0, -50 * min(1, t * 1.25) ** 1.5), "hips": (24 * t, -6 * t, 0), "chest": (20 * t, 14 * t, 0), "neck": (30 * t, 58 * t, 26 * t), "head": (60 * t, 10 * t, 0), "arml": (-64 * t, -30 * t, 0), "armr": (50 * t, -76 * t, 0), "forel": (0, 40 * t, 0), "forer": (0, 20 * t, 0), "legl": (-50 * t, 30 * t, 0), "legr": (40 * t, 66 * t, 0), "shinl": (0, -50 * t, 0), "shinr": (0, -60 * t, 0), "bell": (60 * t, 0, 0)})


# ---------------------------------------------------------------------------
# The wood itself. qdc/scripts/qdc_wood.shader names these: they open up where
# they would hide a hero.
# ---------------------------------------------------------------------------
NEEDLE = ["#060908", "#10190f", "#1c2a17", "#2c3a20", "#414a2c"]
BARK = ["#0b0806", "#231a13", "#3e3024", "#5a4838"]


def pine(m, seed, tall, bare=0.0):
    m.mat("bark", "bark", BARK, seed); m.mat("needle", "leaf", NEEDLE, seed + 1); m.mat("twig", "bark", ["#0b0907", "#1f1812", "#352a20"], seed + 2)
    r = np.random.default_rng(seed)
    lean = r.normal(0, .03, 2)
    at = lambda z: np.array((lean[0] * z + 2 * math.sin(z * .03 + seed), lean[1] * z, z))
    m.tube([(*at(z), tall * .042 * (1 - z / tall * .93)) for z in np.linspace(-6, tall, 6)], "root", "bark", 7)
    for i in range(5):
        a = i * math.tau / 5 + r.uniform(0, .5)
        m.tube([(0, 0, 8, tall * .03), (math.cos(a) * 14, math.sin(a) * 14, 2, tall * .02), (math.cos(a) * 27, math.sin(a) * 27, -4, .4)], "root", "bark", 4)
    n = int(tall / 17)
    for i in range(n):
        t = i / (n - 1)
        z = tall * (.2 + .78 * t)
        reach = tall * (.27 * (1 - t) ** .85 + .035)
        c = at(z)
        if t < .28 or r.random() < bare:            # dead ones, low down
            for _ in range(3):
                a, l = r.uniform(0, math.tau), reach * r.uniform(.4, .8)
                m.tube([(*c, 1.4), (*(c + (math.cos(a) * l * .6, math.sin(a) * l * .6, -4)), .9), (*(c + (math.cos(a) * l, math.sin(a) * l, -16 + r.uniform(-4, 8))), .1)], "root", "twig", 3)
            continue
        k = 7 + int(5 * (1 - t))                   # a ragged skirt: points out, hollows between
        v, uv, tr = [c + (0, 0, reach * .34)], [(.5, .03)], []
        for j in range(k * 2):
            a = j * math.pi / k + i * 1.3 + r.uniform(-.12, .12)
            q = reach * (r.uniform(.78, 1.18) if j % 2 == 0 else r.uniform(.34, .5))
            v.append(c + (math.cos(a) * q, math.sin(a) * q, -reach * (.34 if j % 2 == 0 else .04) + r.uniform(-3, 3)))
            uv.append((.05 + .9 * j / (k * 2), .97 if j % 2 == 0 else .5))
        for j in range(k * 2):
            e = 1 + (j + 1) % (k * 2)
            tr += [(0, e, 1 + j), (0, 1 + j, e)] if j % 2 == 0 else [(0, e, 1 + j), (0, 1 + j, e)]
        m.add(v, tr, uv, "root", "needle")
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


def oak(m, seed, tall, girth):
    """Old, split, and with more in the trunk than wood."""
    m.mat("bark", "bark", BARK, seed); m.mat("moss", "leaf", ["#0a0e08", "#1c2814", "#33421f", "#505a2e"], seed + 1); m.mat("hole", "plain", ["#020201", "#0a0705"], seed + 2)
    r = np.random.default_rng(seed)

    def limb(o, d, l, w, depth):
        o, d, pts, n = np.array(o, float), np.array(d, float), [], 5 if depth == 0 else 4
        pts.append((*o, w))
        for i in range(n):
            d = d + r.normal(0, .03 if depth == 0 and i < 2 else .2 + depth * .08, 3) + np.array((0, 0, .1 if i % 2 else -.02))
            d /= np.linalg.norm(d)
            o = o + d * l / n
            w2 = w * (1 - (.5 if depth == 0 else .8) * (i + 1) / n)
            pts.append((*o, w2))
            if depth < 3 and i >= (2 if depth == 0 else 1):
                for _ in range(2 if depth < 2 else 1):
                    a = r.uniform(0, math.tau)
                    e = d * .4 + np.array((math.cos(a), math.sin(a), r.uniform(-.15, .45)))
                    limb(o, e / np.linalg.norm(e), l * r.uniform(.42, .7), w2 * .72, depth + 1)
            if depth in (1, 2) and r.random() < .3:             # moss, hanging
                q = r.uniform(10, 26)
                m.tube([(*o, w2 + 1.1), (*(o - (0, 0, q * .5)), 1.4), (*(o - (0, 0, q)), .1)], "root", "moss", 3)
        m.tube(pts, "root", "bark", (9, 6, 4, 3)[depth], smooth=False)
    limb((0, 0, 0), (r.normal(0, .08), r.normal(0, .08), 1), tall, girth, 0)
    for i in range(8):
        a, l = i * math.tau / 8 + r.uniform(-.25, .25), girth * r.uniform(2, 3.4)
        c, s = math.cos(a), math.sin(a)
        m.tube([(c * girth * .3, s * girth * .3, girth * 1.5, girth * .55), (c * girth * .95, s * girth * .95, girth * .5, girth * .42), (c * l * .7, s * l * .7 + 3, 1, girth * .22), (c * l, s * l, -5, .5)], "root", "bark", 5)
    for z, k, y in ((girth * 2.6, 1.0, .3), (girth * 2.7, .85, -.34), (girth * 1.7, 1.5, 0)):       # it has what you could take for a face
        m.ball((-girth * .0 + y * girth * 1.15, -girth * .84, z), (girth * .17 * k, girth * .16, girth * .24 * k), "root", "hole", 5, 7)
        m.tube([(y * girth * 1.15 - girth * .2 * k, -girth * .84, z + girth * .2, 1.4), (y * girth * 1.15, -girth * 1.0, z + girth * .3 * k, 1.9), (y * girth * 1.15 + girth * .2 * k, -girth * .84, z + girth * .2, 1.4)], "root", "bark", 4)
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


@model
def qdc_pine1(m):
    pine(m, 501, 270)


@model
def qdc_pine2(m):
    pine(m, 517, 330, .12)


@model
def qdc_pine3(m):
    """Dead on its feet."""
    pine(m, 533, 240, .62)


@model
def qdc_oak1(m):
    oak(m, 551, 150, 21)


@model
def qdc_oak2(m):
    oak(m, 574, 175, 17)


@model
def qdc_bracken(m):
    """Dead ferns, about knee high."""
    m.mat("frond", "leaf", ["#150f08", "#372712", "#5a4220", "#7a6030", "#5a5a30"], 581)
    r = np.random.default_rng(581)
    for i in range(13):
        a, l, h = r.uniform(0, math.tau), r.uniform(17, 32), r.uniform(12, 24)
        o = np.array((r.uniform(-6, 6), r.uniform(-6, 6), 0))
        d, s = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0))
        v, uv, tr = [], [], []
        for k in range(6):
            t = k / 5
            c = o + d * l * t + (0, 0, h * math.sin(t * 2.5))
            w = (1.2 + 7 * t * (1 - t) * 2.2) * (1 if k % 2 else .55)
            v += [c - s * w - (0, 0, w * .4), c + (0, 0, .8), c + s * w - (0, 0, w * .4)]
            uv += [(.1, .05 + .9 * t), (.5, .05 + .9 * t), (.9, .05 + .9 * t)]
        for k in range(5):
            q = k * 3
            for a1, b1 in ((0, 1), (1, 2)):
                t1 = [(q + a1, q + b1, q + a1 + 3), (q + b1, q + b1 + 3, q + a1 + 3)]
                tr += t1 + [(x, z, y) for x, y, z in t1]
        m.add(v, tr, uv, "root", "frond")
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


@model
def qdc_deadfall(m):
    """A trunk that came down, and what grows on it."""
    m.mat("bark", "bark", BARK, 591); m.mat("wood", "wood", ["#140d08", "#3a281a", "#64482e", "#876844"], 592); m.mat("shelf", "plain", ["#2a1c12", "#6a5236", "#a08660", "#c2ac82"], 593)
    m.mat("moss", "leaf", ["#0a0e08", "#1c2814", "#33421f", "#505a2e"], 594)
    m.tube([(-88, 4, 11, 14), (-40, -3, 13, 15), (20, 2, 12, 12), (70, -4, 9, 9), (86, -5, 8, 6)], "root", "bark", 9, smooth=False)
    m.tube([(-93, 4, 11, 8), (-86, 4, 11, 13)], "root", "wood", 9)
    for i in range(7):
        a = i * .9
        m.tube([(-84, 4 + math.cos(a) * 8, 11 + math.sin(a) * 8, 4), (-98 - i % 3 * 4, 4 + math.cos(a) * 20, 11 + math.sin(a) * 20, 2), (-108, 4 + math.cos(a) * 30, 11 + math.sin(a) * 27, .3)], "root", "bark", 4)
    for x, y, l in ((10, 1, 40), (42, -1, 30), (60, 1, 24)):
        m.tube([(x, 0, 14, 4), (x + l * .5, y * l * .5, 26, 2.4), (x + l * .9, y * l, 38, .3)], "root", "bark", 4)
    for i in range(6):
        m.ball((-60 + i * 21, -13 + (i % 2) * 2, 13 + (i % 3) * 3), (7, 5, 1.6), "root", "shelf", 4, 8)
    for i in range(6):
        m.ball((-70 + i * 24, 1, 22 - i), (13, 9, 4), "root", "moss", 4, 7, lumps=.2, seed=i)
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


@model
def qdc_wicker(m):
    """Sticks tied into something with arms. There is one at every turning."""
    m.mat("stick", "bark", ["#0d0906", "#2c2015", "#4e3b28", "#6c543a"], 601); m.mat("cord", "cloth", ["#160f08", "#4a3820", "#7a6040"], 602); m.mat("horn", "bone", OLD_BONE, 603)
    m.mat("skull", "bone", OLD_BONE, 604); m.mat("black", "plain", ["#020102", "#0a0405"], 605); m.mat("ember", "plain", ["#020102", "#0a0405"], 606); m.mat("bone", "bone", OLD_BONE, 607)
    r = np.random.default_rng(601)

    def bundle(a, b, w, n=5):
        a, b = np.array(a, float), np.array(b, float)
        for _ in range(n):
            o, q, j = r.normal(0, w, 3), r.normal(0, w, 3), r.normal(0, w * .8, 3)
            m.tube([(*(a + o), .9), (*((a + b) / 2 + j), 1.1), (*(b + q + (b - a) * r.uniform(0, .12)), .5)], "root", "stick", 4)
        for t in (.12, .88):
            c, d = a + (b - a) * t, (b - a) / np.linalg.norm(b - a)
            m.tube([(*(c - d * 1.6), w * 1.6), (*(c + d * 1.6), w * 1.6)], "root", "cord", 6)
    bundle((0, -13, -2), (0, -4, 42), 2.2); bundle((0, 13, -2), (0, 4, 42), 2.2)
    bundle((0, 0, 38), (0, 0, 84), 4.2, 9)
    bundle((0, -2, 76), (3, -40, 88), 2.0); bundle((0, 2, 76), (3, 40, 92), 2.0)
    for y in (-1, 1):
        for k in range(4):
            m.tube([(3, y * 40, 90, .7), (4 + r.uniform(-4, 6), y * (52 + r.uniform(0, 8)), 82 + k * 8, .1)], "root", "stick", 3)
    ram_skull(m, "head" if "head" in m.bones else "root", (2, 0, 95), 1.15, jaw=6)
    for y in (1, -1):
        antler(m, "root", (0, y * 3, 98), y, 34, 77 + y)
    for y in (-30, -18, 20, 32):
        m.tube([(3, y, 84, .3), (3, y, 66 - abs(y) * .3, .3)], "root", "cord", 3)
        m.tube([(3, y - 2, 64 - abs(y) * .3, .7), (3, y + 2, 58 - abs(y) * .3, .7)], "root", "bone", 4)
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


if __name__ == "__main__":
    mm.main()
