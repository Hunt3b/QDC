#!/usr/bin/env python3
"""What lives in the snow: the whelp, the yeti, the old one with blood in its
mane, the rangers who froze up there, and what they call the Hoar-Father, once
for each thing it can turn into.

    python3 tools/make_north.py              all of them, into qdc/progs
    python3 tools/make_north.py -p out.png   and a picture

Original work: an ape's bones, a wet mouth where a face should be, and fur.
Same frames as make_models.py.
"""
import math

import numpy as np

import make_models as mm
from bodies import BONE, OLD_BONE, RAW, cloth, hand, long_bone, skull, skull_paint
from make_horrors import RUST, S, filth, spikes
from mdl import hexc
from make_models import W, curl, model, monster_anims, tentacle

mm.MODELS.clear()
PALE = ["#2c2c34", "#5e5e68", "#93939c", "#c0bfc0", "#e2dfd6"]
GREY = ["#17171c", "#38373e", "#5e5c62", "#87858a", "#aeaaa8"]
HIDE = ["#07070a", "#17161c", "#2c2a32", "#46424a", "#645e62"]
ICE = ["#1c3448", "#41677f", "#7ba3b8", "#b9d6e0", "#eef8fa"]
RIME = ["#4a4c58", "#7c808e", "#aeb2be", "#d6d9e0", "#f2f3f4"]


def pelt(cols, seed, more=None):
    """Hair on the finished skin: dark at the root, pale at the end, in fine locks."""
    c = np.array([hexc(v) for v in cols])

    def paint(rgb, g):
        n = rgb.shape[0]
        r = np.random.default_rng(seed)
        y, x = np.mgrid[0:n, 0:n] / n
        lock = np.interp(x * 37, np.arange(38), r.random(38)) * .5 + np.interp(x * 90, np.arange(91), r.random(91)) * .3
        t = np.clip(.16 + .5 * y + .42 * (lock - .3) + .05 * (r.random((n, n)) - .5), 0, 1) * (len(c) - 1)
        i = np.minimum(t.astype(int), len(c) - 2)
        rgb[:] = c[i] + (c[i + 1] - c[i]) * (t - i)[..., None]
        if more:
            more(rgb, g)
    return paint


def tufts(m, bone, mat, at, r, n, long, seed, lo=-1.0, hi=1.0, bare=None, w=1.5, fall=.9, tip=None):
    """Matted fur, hanging the way it grew. bare: (from, to) degrees, 0 ahead, where there is none."""
    rng = np.random.default_rng(seed)
    r = np.array(r if hasattr(r, "__len__") else (r, r, r), float)
    for i in range(n):
        for _ in range(9):
            a, z = rng.uniform(-math.pi, math.pi), rng.uniform(lo, hi)
            if not bare or not bare[0] < math.degrees(a) < bare[1]:
                break
        else:
            continue
        d = np.array((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z))
        p = np.array(at, float) + d * r
        g = d * (.62, .62, .3) + (0, 0, -fall) + rng.normal(0, .15, 3)
        g /= np.linalg.norm(g)
        l, k = long * rng.uniform(.6, 1.35), w * rng.uniform(.7, 1.3)
        side = np.cross(g, d); side /= np.linalg.norm(side) + 1e-6
        q = p + g * l * .55 + d * l * .1
        e = p + g * l
        # a flat blade of hair, seen from both sides
        v = [p - side * k - d * .8, p + side * k - d * .8, q - side * k * .72, q + side * k * .72, e]
        t = [(0, 1, 2), (1, 3, 2), (2, 3, 4)]
        m.add(v, t + [(a_, c, b) for a_, b, c in t], [(.2, .02), (.8, .02), (.25, .55), (.75, .55), (.5, .98)], bone, tip if tip and rng.random() < .3 else mat)


def maw(m, bone, at, r, seed, lower="jaw", teeth=11, long=5.0):
    """A head that is mostly a mouth. No eyes: it never needed them down there."""
    x, y, z = at
    m.ball((x - r * .1, y, z + r * .28), (r * 1.02, r * .92, r * .82), bone, "hide", 9, 14, lumps=.05, seed=seed)
    m.bone(lower, bone, (x - r * .5, y, z - r * .1))
    m.ball((x + r * .02, y, z - r * .5), (r * .92, r * .8, r * .42), lower, "hide", 7, 13, lumps=.05, seed=seed + 1)
    m.ball((x + r * .3, y, z - r * .1), (r * .72, r * .7, r * .34), bone, "wet", 6, 11)
    m.ball((x + r * .28, y, z - r * .36), (r * .7, r * .62, r * .2), lower, "wet", 5, 11)
    rng = np.random.default_rng(seed)
    for up in (1, -1):
        b, n = (bone, teeth) if up > 0 else (lower, teeth - 1)
        for i in range(n):
            a = (i / (n - 1) - .5) * 2.5
            c, s = math.cos(a), math.sin(a)
            l = long * rng.uniform(.55, 1.1) * (1.35 if abs(a) > .5 and abs(a) < 1.0 else 1)
            zz = z + (r * .06 if up > 0 else -r * .42)
            m.tube([(x + r * (.12 + .84 * c), y + r * .78 * s, zz, r * .1), (x + r * (.2 + .9 * c), y + r * .8 * s, zz - up * l * .6, r * .075), (x + r * (.14 + .86 * c), y + r * .74 * s, zz - up * l, .06)], b, "tooth", 5)
    for i in range(7):                                      # wrinkled back over the gums, where the eyes would be
        a = (i / 6 - .5) * 2.2
        m.tube([(x + r * (.1 + .9 * math.cos(a)), y + r * .86 * math.sin(a), z + r * .16, r * .14), (x + r * .62 * math.cos(a), y + r * .66 * math.sin(a), z + r * .78, r * .1), (x, y + r * .3 * math.sin(a), z + r * 1.06, r * .04)], bone, "hide", 5)
    for k in range(3):                                      # spit
        m.tube([(x + r * .8, y + (k - 1) * r * .4, z - r * .1, .25), (x + r * .86, y + (k - 1) * r * .42, z - r * .1 - 3 - k, .16), (x + r * .84, y + (k - 1) * r * .42, z - r * .1 - 6 - k * 2, .3)], bone, "wet", 4)


def beast(m, s=1.0, seed=1, fur=PALE, mane=0, blood=.55, belly=True, arms=(1, 1), hair=1.0, hump=1.0, ice=False):
    """The bones all of them share. s: how big. Feet at -24 whatever its size."""
    m.mat("fur", "plain", fur, seed, fine_paint=pelt(fur, seed, filth(seed, blood * .7, .2))); m.mat("furr", "plain", RAW, seed + 1, fine_paint=pelt(["#120000", "#300000", "#520202", "#700c08", "#8c1c14"], seed + 1))
    m.mat("hide", "muscle", HIDE, seed + 2, fine_paint=filth(seed + 2, .75, 0)); m.mat("wet", "flesh", ["#140203", "#470a0c", "#7e1c1c", "#aa4a42"], seed + 3)
    m.mat("tooth", "bone", BONE, seed + 4, fine_paint=filth(seed + 4, .45, 0)); m.mat("claw", "bone", ["#0a0a0c", "#24232a", "#47454c", "#78747a"], seed + 5, fine_paint=filth(seed + 5, .7, 0))
    B = -24                                                  # the floor
    q = lambda x, y, z, *r: (x * s, y * s, B + z * s, *[v * s for v in r])
    P = lambda x, y, z: (x * s, y * s, B + z * s)
    m.bone("hips", "root", P(-3, 0, 28)); m.bone("chest", "hips", P(-3, 0, 34)); m.bone("head", "chest", P(9, 0, 60))
    m.ball(P(-3, 0, 28), (9 * s, 11 * s, 8 * s), "hips", "fur", 8, 13, lumps=.05, seed=seed)
    m.tube([q(-3, 0, 28, 9.4), q(-1, 0, 38, 11), q(1, 0, 48, 14), q(1, 0, 57, 13.6), q(4, 0, 64, 8)], "chest", "fur", 13, flat=.82, up=(1, 0, 0))
    m.ball(P(-6, 0, 58), (11 * s * hump, 14 * s * hump, 10 * s * hump), "chest", "fur", 9, 13, lumps=.07, seed=seed + 1)
    # chest and belly are bare, and scarred
    m.ball(P(5.4, 0, 50), (8.6 * s, 10.6 * s, 8 * s), "chest", "hide", 8, 13, lumps=.03, seed=seed + 2)
    for y in (1, -1):
        m.ball(P(9.4, y * 4.8, 52), (4.6 * s, 5.2 * s, 4.4 * s), "chest", "hide", 6, 10)
    if belly:
        m.ball(P(4, 0, 38), (6.4 * s, 8 * s, 7 * s), "chest", "hide", 7, 11, lumps=.03, seed=seed + 3)
    maw(m, "head", P(17, 0, 62), 9 * s, seed + 7, long=5.6 * s)
    n = lambda k: int(k * hair)
    tufts(m, "head", "fur", P(11, 0, 65), (8.4 * s, 9.6 * s, 8.6 * s), n(30), 11 * s, seed + 8, -.2, .8, (-74, 74), 2.4 * s, .5, "furr" if mane else None)
    tufts(m, "chest", "fur", P(-4, 0, 57), (13 * s, 16 * s, 12 * s), n(62), 15 * s, seed + 9, -.5, .95, (-40, 40), 3.4 * s, 1.0)
    tufts(m, "chest", "fur", P(-1, 0, 43), (11.4 * s, 12.6 * s, 10 * s), n(46), 13 * s, seed + 10, -.7, .6, (-46, 46), 3.2 * s, 1.3)
    tufts(m, "hips", "fur", P(-3, 0, 29), (9.4 * s, 11.4 * s, 8 * s), n(38), 12 * s, seed + 11, -.6, .6, None, 3 * s, 1.5)
    if mane:
        for ring, (z, x, r, k, l) in enumerate(((66, 6, 12, 34, 22), (61, 4, 15, 40, 26), (55, 2, 15, 30, 24))):
            tufts(m, "chest", "furr" if ring == 1 else "fur", P(x, 0, z), (r * s, r * 1.05 * s, 7 * s), int(k * mane), l * s * mane, seed + 20 + ring, -.4, .8, (-20, 20), 2.6 * s, .8, "furr")
    for side, y in (("l", 1), ("r", -1)):
        big = arms[0 if y > 0 else 1]
        a = s * big
        sh = np.array(P(0, y * 16, 58)); el = sh + np.array((2, y * 6, -19)) * s; wr = el + np.array((7, y * .6, -19)) * s
        m.bone("arm" + side, "chest", sh); m.bone("fore" + side, "arm" + side, el); m.bone("hand" + side, "fore" + side, wr)
        m.ball(sh, 7.6 * a, "arm" + side, "fur", 8, 11, lumps=.05, seed=seed + 4)
        m.tube([(*sh, 6.6 * a), (*((sh + el) / 2 + (1, y, 0)), 5.8 * a), (*el, 4.4 * a)], "arm" + side, "fur", 9)
        m.tube([(*el, 4.6 * a), (*(el * .6 + wr * .4), 6.0 * a), (*wr, 4.0 * a)], "fore" + side, "fur", 9)
        tufts(m, "arm" + side, "fur", (sh + el) / 2 + (0, 0, 4 * s), (6.8 * a, 6.8 * a, 11 * s), n(34), 11 * a, seed + 12 + (y > 0), -.9, .8, None, 2.7 * a, 1.3)
        tufts(m, "fore" + side, "fur", (el + wr) / 2, (6.2 * a, 6.2 * a, 9 * s), n(38), 12 * a, seed + 14 + (y > 0), -.7, .8, None, 2.7 * a, 1.5, "furr")
        m.ball(wr + np.array((1.6, 0, -3.4)) * a, (3.8 * a, 4.4 * a, 4.6 * a), "hand" + side, "hide", 7, 10)
        for k in range(4):
            yy = wr[1] + (k - 1.5) * 2.5 * a
            m.tube([(wr[0] + 2 * a, yy, wr[2] - 5.4 * a, 1.5 * a), (wr[0] + 4.6 * a, yy + (k - 1.5) * .5 * a, wr[2] - 9 * a, 1.5 * a), (wr[0] + 7 * a, yy + (k - 1.5) * .8 * a, wr[2] - 11 * a, 1.2 * a)], "hand" + side, "hide", 6)
            m.tube([(wr[0] + 6.6 * a, yy + (k - 1.5) * .8 * a, wr[2] - 10.4 * a, 1.2 * a), (wr[0] + 10.6 * a, yy + (k - 1.5) * 1.1 * a, wr[2] - 12.6 * a, .8 * a), (wr[0] + 13 * a, yy + (k - 1.5) * 1.2 * a, wr[2] - 16.6 * a, .07)], "hand" + side, "claw", 5)
        m.tube([(wr[0] + 1 * a, wr[1] - y * 3.4 * a, wr[2] - 2 * a, 1.5 * a), (wr[0] + 5 * a, wr[1] - y * 6 * a, wr[2] - 4.6 * a, 1.2 * a), (wr[0] + 8.6 * a, wr[1] - y * 5.6 * a, wr[2] - 8 * a, .07)], "hand" + side, "claw", 5)
        # legs short and bowed: it was made for climbing
        hp = np.array(P(-3, y * 7, 27)); kn = np.array(P(4, y * 10, 14)); an = np.array(P(-2, y * 9.6, 4))
        m.bone("leg" + side, "hips", hp); m.bone("shin" + side, "leg" + side, kn)
        m.tube([(*hp, 7 * s), (*((hp + kn) / 2), 6.6 * s), (*kn, 4.8 * s)], "leg" + side, "fur", 9)
        m.tube([(*kn, 4.8 * s), (*((kn + an) / 2), 4.6 * s), (*an, 3.6 * s)], "shin" + side, "fur", 9)
        tufts(m, "leg" + side, "fur", (hp + kn) / 2, (7 * s, 7 * s, 8 * s), n(20), 9 * s, seed + 16 + (y > 0), -.6, .6, None, 2.7 * s, 1.5)
        tufts(m, "shin" + side, "fur", (kn + an) / 2, (5 * s, 5 * s, 6 * s), n(18), 7 * s, seed + 18 + (y > 0), -.4, .7, None, 1.9 * s, 1.6)
        m.ball((an[0] + 3 * s, an[1], B + 2.4 * s), (7 * s, 4.2 * s, 2.5 * s), "shin" + side, "hide", 6, 11)
        for k in range(3):
            m.tube([(an[0] + 8 * s, an[1] + (k - 1) * 2.4 * s, B + 2.4 * s, 1.5 * s), (an[0] + 13 * s, an[1] + (k - 1) * 3.2 * s, B + .8 * s, .08)], "shin" + side, "claw", 5)
    if ice:
        m.mat("ice", "metal", ICE, seed + 6)
    return P


def moves(m, s=1.0, extra=None, heavy=1.0):
    """How they stand, run on their knuckles, swing, flinch and fall."""
    e = extra or (lambda f, t, k: f)
    up = lambda t: min(1, t * 2.5) - (min(1, (t - .45) * 5) if t > .45 else 0) * 1.35          # lift, and bring it down

    def run(t):
        b = W(t)
        return e(dict(root=(0, 0, 0, 0, 0, 3 * s * abs(W(t, 1, .1))), hips=(0, 20 + 9 * b, 0), chest=(3 * b, 24 - 6 * b, 5 * b), head=(0, -40 + 6 * b, 0), jaw=(0, 26 + 10 * b, 0),
                      arml=(-4, -46 - 44 * b, 0), armr=(4, -46 - 44 * W(t, 1, .16), 0), forel=(0, 14 + 16 * W(t, 1, .2), 0), forer=(0, 14 + 16 * W(t, 1, .36), 0),
                      legl=(0, -18 + 46 * b, 0), legr=(0, -18 + 46 * W(t, 1, .14), 0), shinl=(0, 14 - 24 * W(t, 1, .2), 0), shinr=(0, 14 - 24 * W(t, 1, .34), 0)), t, 1)

    def attack(t):
        k = up(t)
        return e(dict(root=(0, 0, 0, 10 * s * S(t), 0, 0), chest=(0, -20 * k, 0), head=(0, 4 - 16 * k, 0), jaw=(0, 18 + 34 * S(t), 0), arml=(-26 * max(0, k), -166 * k, 0), armr=(26 * max(0, k), -166 * k, 0),
                      forel=(0, -30 * max(0, k), 0), forer=(0, -30 * max(0, k), 0), legl=(0, -20 * S(t), 0), legr=(0, 24 * S(t), 0)), t, 1.6)
    monster_anims(m,
        lambda t: e(dict(chest=(2 * W(t), 9 + 3 * W(t), 0), head=(9 * W(t, 1, .1), -14 - 3 * W(t), 10 * W(t)), jaw=(0, 18 + 8 * W(t, 2), 0), arml=(-4, 5 + 4 * W(t, 1, .2), 0), armr=(4, 5 - 4 * W(t, 1, .1), 0), forel=(0, -12, 0), forer=(0, -12, 0)), t, .4),
        run, attack,
        lambda t: e(dict(chest=(12 * S(t), -20 * S(t), 16 * S(t)), head=(22 * S(t), -24 * S(t), 0), jaw=(0, 38 * S(t), 0), arml=(-40 * S(t), 14, 0), armr=(40 * S(t), 14, 0)), t, 1.5),
        lambda t: e(dict(root=(0, 0, 0, 0, 0, -3 * s * t), hips=(6 * t, 74 * t * t, 10 * t, 0, 0, -18 * s * t * t), chest=(8 * t, 16 * t, 14 * t), head=(26 * t, -34 * t, 0), jaw=(0, 34 * t, 0), arml=(-46 * t, -90 * t * t, 0), armr=(38 * t, -70 * t * t, 0),
                         legl=(8 * t, 12 * t, 0), legr=(-6 * t, -30 * t, 0), shinl=(0, 40 * t, 0), shinr=(0, 60 * t, 0)), t, 1 - t))


# ---------------------------------------------------------------------------
@model
def qdc_whelp(m):
    """This year's. They hunt by the dozen, and they already know how to bite."""
    m.fine = .9
    beast(m, .62, 211, ["#26262c", "#54545c", "#85858c", "#b0b0b2", "#d6d3cc"], blood=.6, hair=.62, hump=.85)
    moves(m, .62)


@model
def qdc_yeti(m):
    """Grown. White where it isn't red, and there are icicles in the fur."""
    P = beast(m, 1.0, 221, PALE, blood=.55, ice=True)
    rng = np.random.default_rng(3)
    for i in range(16):                                     # hanging from its arms and its back
        side, y = ("l", 1) if i % 2 else ("r", -1)
        x, yy, z = rng.uniform(-5, 7), y * rng.uniform(17, 24), rng.uniform(30, 48)
        m.tube([(*P(x, yy, z), 1.1), (*P(x + .4, yy, z - 4), .8), (*P(x, yy, z - rng.uniform(8, 14)), .05)], "fore" + side if z < 38 else "arm" + side, "ice", 4)
    moves(m)


@model
def qdc_bloodmane(m):
    """The one they follow. It has never washed, and it has eaten well."""
    P = beast(m, 1.24, 231, GREY, mane=1.0, blood=.95, arms=(1.12, 1.12), hump=1.12)
    m.mat("skull", "bone", OLD_BONE, 236, fine_paint=skull_paint()); m.mat("bone", "bone", OLD_BONE, 237); m.mat("rope", "cloth", ["#120d08", "#33281a", "#574630"], 238); m.mat("steel", "worn", RUST, 239, fine_paint=filth(239, .5, .2))
    for i, (y, x, z) in enumerate(((-9, 12.5, 40), (-3, 15, 37), (3.4, 15, 37), (9, 12.5, 40))):          # rangers, mostly
        m.tube([(*P(x - 4, y * 1.2, 54), .5), (*P(x, y, z + 5), .5)], "chest", "rope", 4)
        skull(m, P(x, y, z), (0, 10, (i - 1.5) * 14), 1.0, "chest", "skull", "bone", jaw=None if i % 2 else 24, lat=8, lon=11)
    for side, y in (("l", 1), ("r", -1)):                   # horns: they aren't its own
        m.tube([(*P(9, y * 6, 70), 3.2), (*P(8, y * 13, 74), 2.7), (*P(13, y * 18, 80), 1.7), (*P(20, y * 17, 86), .1)], "head", "claw", 8)
        m.ball(P(-1, y * 19, 63), (8.6, 7.4, 6.2), "chest", "steel", 7, 11, lumps=.05, seed=3)                         # somebody's armour, hammered flat
    m.tube([(*P(-8, -20, 60), 1.3), (*P(-13, -8, 68), 1.3), (*P(-16, 6, 78), 1.0)], "chest", "bone", 5)
    moves(m, 1.24)


@model
def qdc_rimed(m):
    """A ranger who sat down for a minute. The cold got up again, and took them with it."""
    m.mat("plate", "worn", ["#0d0b0a", "#2c2420", "#544339", "#7d6656", "#a18b7a"], 241, fine_paint=filth(241, .5, .2)); m.mat("cloth", "cloth", ["#0b0a0a", "#241d18", "#433629", "#665340"], 242, fine_paint=filth(242, .4, .4))
    m.mat("skin", "flesh", ["#1a222c", "#3c4a5a", "#64768a", "#8fa2b2"], 243, fine_paint=filth(243, .5, 0)); m.mat("ice", "metal", ICE, 244); m.mat("rime", "stone", RIME, 245)
    m.mat("iron", "metal", ["#0b0c0f", "#23262d", "#434852", "#717885"], 246); m.mat("glow", "plain", ["#4c9cc8", "#c8f0ff"], 247, glow=("#d8f8ff", 9)); m.mat("face", "flesh", ["#1a222c", "#44525f", "#6c7e8e", "#94a7b4"], 248, fine_paint=skull_paint(False))
    m.mat("bone", "bone", BONE, 249); m.mat("black", "plain", ["#020102", "#0a0405"], 250)
    m.bone("hips", "root", (0, 0, -1)); m.bone("chest", "hips", (0, 0, 4)); m.bone("head", "chest", (0, 0, 21))
    m.ball((0, 0, -.6), (4.4, 6, 3.6), "hips", "cloth", 7, 11)
    m.tube([(0, 0, 0, 5.4), (0, 0, 6, 5.4), (.2, 0, 11, 7.0), (0, 0, 17, 7.6), (0, 0, 21, 3.4)], "chest", "plate", 13, flat=.76, up=(1, 0, 0))
    m.box((4.6, -4.4, 9), (6.4, 4.4, 17.4), "chest", "plate", taper=.85)
    m.tube([(6, 6, 7, .8), (6.9, 0, 12, .8), (4, -6, 19, .8)], "chest", "iron", 4)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "chest", (0, y * 8.6, 18)); m.bone("fore" + s, "arm" + s, (0, y * 10.4, 9)); m.bone("leg" + s, "hips", (0, y * 3.4, -1)); m.bone("shin" + s, "leg" + s, (0, y * 3.6, -12))
        m.ball((0, y * 9.6, 18.4), (4.6, 4.0, 4.0), "chest", "plate", 7, 10)
        m.tube([(0, y * 8.6, 18, 2.8), (0, y * 10.4, 9, 2.3)], "arm" + s, "cloth", 8); m.tube([(0, y * 10.4, 9.4, 2.5), (1.4, y * 10.6, .6, 1.9)], "fore" + s, "plate", 8)
        hand(m, (1.8, y * 10.6, -1), "fore" + s, "skin", y, r=.55, curl=1)
        m.tube([(0, y * 3.2, 0, 3.5), (.4, y * 3.8, -7, 3.1), (0, y * 3.6, -13, 2.4)], "leg" + s, "cloth", 9); m.tube([(0, y * 3.6, -11, 2.8), (-.4, y * 3.7, -17, 2.9), (0, y * 3.7, -22, 2.3)], "shin" + s, "plate", 9)
        m.box((-2.6, y * 3.8 - 2, -24), (5.4, y * 3.8 + 2, -20.6), "shin" + s, "iron", taper=.86)
    m.tube([(0, 0, 20, 2.0), (.4, 0, 23, 1.8)], "head", "skin", 8)
    skull(m, (1.2, 0, 26.2), (0, 8, 0), 1.04, "head", "face", "bone", jaw=22)
    m.tube([(-.4, 0, 27, 5.1), (-.2, 0, 30, 4.7), (0, 0, 32.4, 2.2)], "head", "plate", 12)               # the helmet
    for y in (1.35, -1.35):
        m.ball((4.5, y, 26.6), .62, "head", "glow", 4, 6)
    for i in range(9):                                      # a beard of it, and what stands out of the shoulders
        a = (i - 4) * .2
        m.tube([(4.6 - abs(a), a * 4, 24, .8), (5.4, a * 4.4, 20, .6), (5.0, a * 4.6, 17 - (i % 3) * 2, .05)], "head", "ice", 4)
    rng = np.random.default_rng(6)
    for i in range(17):
        y = rng.choice((1, -1)); x = rng.uniform(-6, 0); z = rng.uniform(9, 21); yy = y * rng.uniform(3, 11)
        m.tube([(x + 1, yy, z, 1.7), (x - 4, yy * 1.25, z + 6, 1.1), (x - 7, yy * 1.4, z + rng.uniform(9, 17), .06)], "chest", "ice", 5, smooth=False)
    m.ball((-3, 0, 15), (6.5, 8, 7), "chest", "rime", 7, 11, lumps=.1, seed=5)
    m.ball((-.4, 9.8, 20.6), (4.6, 4.4, 2.6), "chest", "rime", 5, 9, lumps=.1, seed=6); m.ball((-.6, -9.8, 20.6), (4.4, 4.4, 2.4), "chest", "rime", 5, 9, lumps=.1, seed=7); m.ball((-1, 0, 32), (4.6, 4.4, 2), "head", "rime", 5, 9, lumps=.1, seed=8)
    # its axe is one with its hand now
    m.tube([(2, -10.6, -10, 1.1), (4, -10.8, 0, 1.0), (7, -11, 15, 1.1)], "forer", "cloth", 6)
    v = [(6.4 + dx, -11, z) for dx, z in ((0, 8), (7, 5.5), (10, 11), (8, 17), (0, 14.5))]
    m.add([(*p[:1], p[1] + .8, p[2]) for p in v] + [(*p[:1], p[1] - .8, p[2]) for p in v], [(0, 1, 2), (0, 2, 3), (0, 3, 4), (5, 7, 6), (5, 8, 7), (5, 9, 8)] + [(a, a + 5, (a + 1) % 5) for a in range(5)] + [((a + 1) % 5, a + 5, (a + 1) % 5 + 5) for a in range(5)], [(.5, .5), (.9, .1), (.95, .5), (.9, .9), (.1, .9)] * 2, "forer", "iron")
    spikes(m, "forer", (4, -11, 3), 2, 8, 9, "ice", 6, -.8)
    monster_anims(m,
        lambda t: dict(chest=(2 * W(t), 9, 0), head=(12, 8 + 3 * W(t), 6 * W(t)), arml=(-6, -8, 0), armr=(6, -34 - 4 * W(t), 0), forer=(0, -30, 0)),
        lambda t: dict(root=(0, 0, 0, 0, 0, abs(W(t))), chest=(7 * W(t), 15, 9 * W(t)), head=(10 * W(t), 0, 0), legl=(0, -30 * W(t), 0), legr=(0, 30 * W(t), 0), shinl=(0, max(0, 34 * W(t, 1, .28)), 0), shinr=(0, max(0, 34 * W(t, 1, .78)), 0), arml=(-8, -30 + 20 * W(t), 0), armr=(8, -66, 0), forer=(0, -24, 0)),
        lambda t: dict(root=(0, 0, 0, 6 * S(t), 0, 0), chest=(0, 8 + (26 * min(1, (t - .4) * 5) if t > .4 else -20 * t), 0), armr=(10, -170 * min(1, t * 2.6) + (120 * min(1, (t - .4) * 5) if t > .4 else 0), 0), arml=(-10, -40, 0), legl=(0, -18, 0), legr=(0, 18, 0)),
        lambda t: dict(chest=(12 * S(t), -14 * S(t), 10), arml=(-24, 0, 0), armr=(24, -20, 0)),
        lambda t: dict(root=(0, 88 * min(1, t * 1.2) ** 2, 0, 12 * t, 0, -20 * min(1, t * 1.2)), arml=(-30 * t, -60 * t, 0), armr=(24 * t, -90 * t, 0), head=(20 * t, -20 * t, 0)))


# ---------------------------------------------------------------------------
# The Hoar-Father: a yeti that ate one of the things that came through, and kept
# growing. One model for each set of what it has grafted on to itself, so that
# everybody can see what is coming next.
# ---------------------------------------------------------------------------
def father(m, form):
    m.fine = 1.1
    P = beast(m, 2.0, 251, PALE if form != 3 else GREY, mane=.8 if form in (0, 3) else .45, blood=.8, arms=((1.0, 1.0), (1.45, 1.1), (1.0, 1.35), (1.2, 1.2))[form], hair=1.15, hump=1.2, ice=True)
    m.mat("bone", "bone", OLD_BONE, 262); m.mat("skull", "bone", OLD_BONE, 263, fine_paint=skull_paint()); m.mat("raw", "muscle", RAW, 264); m.mat("iron", "worn", RUST, 265)
    m.mat("arc", "plain", ["#5868d8", "#a8b8ff", "#f4f6ff"], 266, glow=("#e8ecff", 9)); m.mat("dark", "metal", ["#0b0c0f", "#23262d", "#434852", "#717885"], 267); m.mat("cloth", "cloth", ["#0b0a0a", "#241d18", "#433629", "#665340"], 268, fine_paint=filth(268, .8, .3))
    rng = np.random.default_rng(12)
    # always: two crooked horns, one broken, and a harness somebody once put on it
    m.tube([(*P(9, 7, 69), 7), (*P(7, 15, 75), 6), (*P(12, 21, 83), 4), (*P(22, 20, 90), .2)], "head", "claw", 9)
    m.tube([(*P(9, -7, 69), 7), (*P(7, -14, 74), 6), (*P(10, -18, 79), 5)], "head", "claw", 9)
    for y in (1, -1):
        m.tube([(*P(-15, y * 9, 66), 1.6), (*P(4, y * 13, 64), 1.6), (*P(15, y * 2, 47), 1.6), (*P(6, y * -11, 36), 1.6)], "chest", "iron", 5)
    m.tube([(*P(15.6, -3, 46), 3.2), (*P(15.6, 3, 46), 3.2)], "chest", "iron", 9)
    if form == 0:                                          # winter: a crown of it, and a fist like a boulder
        for i in range(15):
            a = i * math.tau / 15
            x, y = 10 + 8 * math.cos(a), 8.6 * math.sin(a)
            m.tube([(*P(x, y, 67), 3.4), (*P(x + 2.4 * math.cos(a), y * 1.25, 74), 2.6), (*P(x + 5 * math.cos(a), y * 1.6, 82 + 7 * (i % 3)), .1)], "head", "ice", 5, smooth=False)
        for i in range(30):
            x, y, z = rng.uniform(-16, -4), rng.uniform(-17, 17), rng.uniform(44, 68)
            l = rng.uniform(9, 20)
            m.tube([(*P(x + 4, y, z), 3.6), (*P(x - l * .4, y * 1.15, z + l * .4), 2.4), (*P(x - l * .8, y * 1.3, z + l), .1)], "chest", "ice", 5, smooth=False)
        for sd, y in (("l", 1), ("r", -1)):
            m.ball(P(10, y * 23, 15), (15, 15, 15), "hand" + sd, "ice", 6, 9, lumps=.16, seed=4)
            spikes(m, "hand" + sd, P(10, y * 23, 15), 12, 12, 5 + (y > 0), "ice", 13, -.9)
    if form == 1:                                          # the storm: what the rangers brought, and what it did with it
        for i in range(5):
            y = (i - 2) * 7.5
            h = 98 - abs(i - 2) * 7
            m.tube([(*P(-8, y, 62), 3.4), (*P(-14, y * 1.1, 78), 2.6), (*P(-13, y * 1.2, h), 2.0)], "chest", "dark", 7)
            for k in range(5):
                m.tube([(*P(-9 - k * 1.1, y * 1.04, 66 + k * 5), 5.0 - k * .5), (*P(-9.3 - k * 1.1, y * 1.05, 67.6 + k * 5), 5.0 - k * .5)], "chest", "iron", 9)
            m.ball(P(-13, y * 1.2, h + 1), 4.4, "chest", "arc", 6, 9)
        fx, fy, fz = P(8, 23, 22)
        m.box((fx - 10, fy - 9, fz - 16), (fx + 14, fy + 9, fz + 12), "forel", "dark", taper=.8)
        for k in range(3):
            a = k * math.tau / 3 + .5
            m.tube([(fx + 6, fy + 7 * math.cos(a), fz - 10 + 7 * math.sin(a), 2.4), (fx + 34, fy + 5 * math.cos(a), fz - 26 + 5 * math.sin(a), 1.6)], "forel", "iron", 7)
        m.ball((fx + 30, fy, fz - 24), 6.4, "forel", "arc", 7, 10)
        for a, b in ((P(-10, 14, 70), P(2, 21, 40)), (P(-12, 4, 72), P(0, 17, 58)), (P(-10, -12, 68), P(12, -7, 62))):
            c = (np.array(a) + b) / 2 + (-8, 0, -10)
            m.tube([(*a, 1.4), (*c, 1.6), (*b, 1.4)], "chest", "dark", 6)
        for i in range(8):
            a, z = rng.uniform(0, math.tau), rng.uniform(38, 60)
            m.tube([(*P(1 + 14 * math.cos(a), 15 * math.sin(a), z), .7), (*P(1 + 17 * math.cos(a + .2), 18 * math.sin(a + .2), z + 3), .5), (*P(1 + 15 * math.cos(a + .4), 16 * math.sin(a + .4), z + 7), .3)], "chest", "arc", 4, smooth=False)
    if form == 2:                                          # the larder: other people's arms, and a second mouth to feed
        for i in range(6):
            y = (1 if i % 2 else -1)
            k = i // 2
            sh = np.array(P(-6 + k * 4, y * (13 - k), 66 - k * 8)); el = sh + (6 + k * 4, y * (26 - 3 * k), 16 - k * 14); wr = el + (24, y * -4, -8 - k * 5)
            b = f"x{i}"
            m.bone(b, "chest", sh); m.bone(b + "b", b, el)
            m.tube([(*sh, 5), (*((sh + el) / 2), 4.6), (*el, 3.2)], b, "raw" if k % 2 else "cloth", 8); m.tube([(*el, 3.3), (*((el + wr) / 2), 3.6), (*wr, 2.2)], b + "b", "raw", 8)
            for q in range(4):
                m.tube([(*wr, 1.8), (*(wr + (7, (q - 1.5) * 3, -2)), 1.5), (*(wr + (12, (q - 1.5) * 4.4, -8)), .1)], b + "b", "bone", 5)
        at = P(11.5, 0, 38)
        m.ball(at, (7, 15, 13), "chest", "wet", 8, 13)
        for i in range(15):
            a = i * math.tau / 15
            m.tube([(at[0] + 5, at[1] + 15 * math.cos(a), at[2] + 13 * math.sin(a), 2.4), (at[0] + 12, at[1] + 11 * math.cos(a), at[2] + 9 * math.sin(a), 1.7), (at[0] + 13, at[1] + 4 * math.cos(a), at[2] + 3 * math.sin(a), .1)], "chest", "tooth", 5)
        for i in range(6):
            for y in (1, -1):
                m.tube([(*P(-9, y * 6, 40 + i * 5), 2.2), (*P(-19, y * (12 + i), 44 + i * 5.4), 1.9), (*P(-24, y * (8 + i), 54 + i * 6), .1)], "chest", "bone", 6)
    if form == 3:                                          # red: nothing on it that isn't its own, and nothing left to lose
        for i in range(11):
            m.tube([(*P(-9, (i - 5) * 2.4, 66 - abs(i - 5)), 2.6), (*P(-19, (i - 5) * 3.6, 74 - abs(i - 5)), 2.0), (*P(-23, (i - 5) * 4.4, 88 - abs(i - 5) * 3), .1)], "chest", "bone", 6)
        for y in (1, -1):
            m.ball(P(11, y * 6, 51), (8, 9, 9), "chest", "raw", 7, 11, lumps=.12, seed=2)
            for k in range(5):
                m.tube([(*P(12, y * 2, 56 - k * 4), 1.4), (*P(16, y * 6, 55 - k * 4), 1.5), (*P(9, y * 12, 54 - k * 4), 1.2)], "chest", "bone", 5)
        m.ball(P(15, 0, 49), (5, 5, 7), "chest", "wet", 7, 11, lumps=.1, seed=6)
        m.ball(P(17.4, 0, 49), 2.4, "chest", "arc", 6, 8)

    def extra(f, t, k):
        if form == 2:
            for i in range(6):
                y = 1 if i % 2 else -1
                f[f"x{i}"] = (y * 14 * k * W(t, 1, i * .17), 18 * k * W(t, 1, i * .13), y * 10 * W(t, 1, i * .21)); f[f"x{i}b"] = (0, 24 * k * W(t, 1, i * .3), y * -16 * k * W(t, 1, i * .11))
        return f
    moves(m, 2.0, extra)


@model
def qdc_hoar1(m):
    """Winter."""
    father(m, 0)


@model
def qdc_hoar2(m):
    """The storm."""
    father(m, 1)


@model
def qdc_hoar3(m):
    """The larder."""
    father(m, 2)


@model
def qdc_hoar4(m):
    """Red."""
    father(m, 3)


if __name__ == "__main__":
    mm.main()
