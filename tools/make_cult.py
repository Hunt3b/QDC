#!/usr/bin/env python3
"""The congregation under the Tithewood: people who went down into the caves to
pray, and what they have been eating since.

    python3 tools/make_cult.py                 all of it, into qdc/progs
    python3 tools/make_cult.py -p out.png      and a picture

Scenery stands on the floor at z = 0; the ones that hang come down from 190.
qdc_carver is a monster and uses the frames of make_models.py.
"""
import math

import numpy as np

import make_models as mm
import make_props as mp
from bodies import BONE, OLD_BONE, RAW, cloth, flayed, hand, lay, long_bone, ribcage, skeleton, skull, skull_paint
from make_flock import antler, ram_skull
from make_models import W, monster_anims
from make_props import candle, candles, chain, drips, model, puddle, skulls, stuff
from mdl import hexc

mp.MODELS.clear()
S = lambda t: math.sin(t * math.pi)
SACK = ["#0e0a06", "#2c2215", "#4e3f29", "#6e5c40"]
APRON = ["#0a0504", "#24120d", "#432519", "#5f3a28"]
ROBE = ["#070304", "#1c0708", "#360d0d", "#501614"]


def soaked(seed, k=.5):
    """Old blood, worked in: heaviest in the middle, and running down."""
    def paint(rgb, g):
        r = np.random.default_rng(seed)
        n = rgb.shape[0]
        yy, xx = np.mgrid[0:n, 0:n] / n
        d = np.zeros((n, n))
        for _ in range(7):
            x, y, a, b = r.uniform(.1, .9), r.uniform(.1, .8), r.uniform(.05, .2), r.uniform(.1, .34)
            d = np.maximum(d, np.clip(1.2 - np.hypot((xx - x) / a, (yy - y) / b), 0, 1))
        for _ in range(12):
            x, y, l = r.uniform(0, 1), r.uniform(0, .7), r.uniform(.1, .4)
            d[(abs(xx - x) < .012) & (yy > y) & (yy < y + l)] = 1
        d = np.clip(d * (.7 + .6 * r.random((n, n))), 0, 1)[..., None] * k * 1.7
        d = np.clip(d, 0, .9)
        rgb[:] = rgb * (1 - d) + hexc("#2c0606") * d
    return paint


def embers(m):
    m.mat("ember", "plain", ["#2a0a04", "#8a2408", "#e0701c"], 71, glow=("#e0701c", 5))
    m.mat("flame", "plain", ["#c04808", "#ff9a28", "#ffd878"], 72, glow=("#ffb040", 9))
    m.mat("coal", "stone", ["#060505", "#151211", "#292422", "#3c3532"], 73)


def fire(m, r, tall, seed, z=0):
    """Logs, coals and a low flame that moves."""
    rng = np.random.default_rng(seed)
    for i in range(9):
        a, d = rng.uniform(0, math.tau), r * rng.uniform(.1, .85)
        m.ball((d * math.cos(a), d * math.sin(a), z + 1.6), rng.uniform(2, 4), "root", "ember" if i % 2 else "coal", 4, 6, lumps=.2, seed=i)
    for i in range(5):
        a = i * math.tau / 5 + .3
        m.tube([(r * 1.15 * math.cos(a), r * 1.15 * math.sin(a), z + 1.4, 2.2), (r * .1 * math.cos(a), r * .1 * math.sin(a), z + 4.6, 1.7)], "root", "coal", 6)
    for i in range(5):
        a, d = i * 2.4, r * (.12 + .11 * i)
        x, y, h = d * math.cos(a), d * math.sin(a), tall * rng.uniform(.6, 1)
        m.bone(f"f{i}", "root", (x, y, z + 3))
        m.tube([(x, y, z + 2, 2.6), (x + 1, y, z + 2 + h * .35, 2.2), (x - .8, y + .8, z + 2 + h * .7, 1.1), (x, y, z + 2 + h, .1)], f"f{i}", "flame", 5)
    return lambda t: {f"f{i}": (13 * W(t, 1, i * .23), 13 * W(t, 1, i * .37 + .2), 0) for i in range(5)}


def log(m, a, b, r, mat="plank"):
    m.tube([(*a, r), (*(np.add(a, b) / 2 + (0, 0, r * .15)), r * .96), (*b, r * .92)], "root", mat, 7)


@model
def qdc_roast(m):
    """Somebody's supper. It wants turning."""
    stuff(m, "plank", "iron", "bone", "gore")
    m.mat("raw", "muscle", ["#080403", "#24100a", "#4a2212", "#6e3a1e"], 79); m.mat("gut", "flesh", ["#0c0604", "#2c150c", "#4c2816"], 78)      # done on this side
    embers(m)
    burn = fire(m, 13, 17, 1)
    for x in (-31, 31):
        for s in (-1, 1):
            log(m, (x, s * 11, -1), (x, s * -3, 41), 1.7)
        m.tube([(x, 0, 32, 2.3), (x, 0, 36, 2.3)], "root", "iron", 6)
    m.bone("turn", "root", (0, 0, 40))
    m.tube([(-38, 0, 40, 1.1), (38, 0, 40, 1.1)], "turn", "iron", 6)
    m.tube([(38, 0, 40, 1), (38, 0, 31, 1), (43, 0, 31, 1.2)], "turn", "iron", 5)
    base = len(m.parts)
    lay(m, lambda b: flayed(b, bulk=.92), dict(hips=(0, 90, 0), arml=(8, 172, 0), armr=(-8, 172, 0), forel=(0, 6, 0), forer=(0, 6, 0), head=(0, -30, 0), legl=(-6, 0, 0), legr=(6, 0, 0)), at=(-3, 0, 41), turn=0)
    for i in range(base, len(m.parts)):               # it goes round with the spit
        b, v, t, uv, mat = m.parts[i]
        m.parts[i] = (["turn"] * len(v), v, t, uv, mat)
    for x in (-22, -9, 5, 17):                             # wired on
        m.tube([(x + math.sin(a) * .6, 5.4 * math.cos(a), 40 + 5.4 * math.sin(a), .4) for a in np.linspace(0, math.tau, 9)], "turn", "iron", 4)
    rng = np.random.default_rng(3)
    for i in range(6):
        a = rng.uniform(0, math.tau)
        long_bone(m, (24 * math.cos(a), 24 * math.sin(a), .8), (31 * math.cos(a + .3), 31 * math.sin(a + .3), .8), .6, "root", "bone")
    # hands and feet char first
    for x in (-27, 22):
        m.ball((x, 0, 40), (4.4, 5, 4), "turn", "coal", 5, 8, lumps=.25, seed=int(x) + 40)
    m.anim("turn", 24, lambda t: dict(turn=(360 * t, 0, 0), **burn(t)))
    m.loop = .16


@model
def qdc_block(m):
    """The butcher's block, in the middle of the week."""
    stuff(m, "iron", "steel", "gore", "raw", "gut", "bone")
    m.mat("wood", "bark", ["#0e0805", "#2a1a10", "#48301d", "#62452b"], 81, paint=soaked(81, .75))
    skulls(m)
    puddle(m, 34, seed=12, spots=22)
    rng = np.random.default_rng(5)
    for x in (-14, 14):
        for y in (-22, 22):
            log(m, (x, y, 0), (x, y, 26), 3.2, "wood")
    m.box((-19, -29, 25), (19, 29, 34), "root", "wood")
    m.box((-20, -30, 27), (20, 30, 29), "root", "iron")
    lay(m, flayed, dict(hips=(0, -90, 0), chest=(0, 8, 6), head=(0, 34, 30), arml=(60, 10, 0)), at=(4, 1, 37.4), turn=90, keep=lambda n: n in ("chest", "head", "arml", "forel"))
    m.ball((3, -4, 37), (5, 5, 3.4), "root", "raw", 6, 10, lumps=.2, seed=2)
    long_bone(m, (3, -4, 37), (5, -12, 38), 1.1, "root", "bone")
    # a leg, taken off at the hip, and what it was done with
    lay(m, flayed, dict(hips=(0, -90, 0)), at=(-11, -9, 36.5), turn=-80, keep=lambda n: n in ("legr", "shinr"))
    m.blade([(-13, 8), (-13, 21), (-4, 21), (-4, 9)], 1.0, "root", "steel")
    b, v, t, uv, mat = m.parts[-1]
    v = v + np.array((0, 0, 0))
    c = v - (-9, 15, 0)
    m.parts[-1] = (b, np.column_stack([c[:, 2] * 1.4 - 13, c[:, 1] + 12, c[:, 0] * 1.15 + 38.5]), t, uv, mat)
    m.tube([(-13, 18, 42, 1.2), (-13, 30, 44, 1.3)], "root", "wood", 6)
    drips(m, [(19.6, 6, 27, 13), (19.8, -3, 27, 21), (19.6, -14, 27, 9), (19.4, 15, 27, 16), (19.4, 22, 27, 7)])
    # the bucket, and what goes in it
    m.tube([(28, 14, 0, 7), (28, 14, 13, 8.6)], "root", "iron", 10, cap=(True, False))
    m.ball((28, 14, 10), (7.4, 7.4, 3), "root", "gut", 5, 10, lumps=.25, seed=4)
    hand(m, (30, 12, 14), "root", "raw", 1, r=.5, curl=-1)
    skull(m, (26, 17, 14), (20, -40, 60), .8, jaw=None)
    for i in range(4):
        a = rng.uniform(-1, 1)
        long_bone(m, (30 + i, -20 + i * 6, .8), (36 + i, -16 + i * 6 + a * 5, .8), .7, "root", "bone")


@model
def qdc_hooks(m):
    """The larder. It is well stocked."""
    stuff(m, "iron", "raw", "gore", "bone")
    m.mat("sack", "cloth", SACK, 83, paint=soaked(83, .6))
    puddle(m, 24, seed=21, spots=10)
    m.bone("a", "root", (0, 0, 190)); m.bone("b", "root", (4, -22, 190)); m.bone("c", "root", (-5, 21, 190))

    def hook(bone, x, y, z):
        chain(m, (x, y, z + 6), (x, y, 190), bone)
        m.tube([(x, y, z + 7, 1), (x + 3, y, z + 4, 1.1), (x + 2.6, y, z - 1, 1), (x - 1.4, y, z - 2, .8), (x - 2.6, y, z + 2, .15)], bone, "iron", 6)

    def hung(bone, build, pose, at, turn, keep):
        base = len(m.parts)
        lay(m, build, pose, at, turn, keep)
        for i in range(base, len(m.parts)):
            _, v, t, uv, mat = m.parts[i]
            m.parts[i] = ([bone] * len(v), v, t, uv, mat)
    hook("a", 0, 0, 92)
    hung("a", lambda b: flayed(b, spill=-1), dict(), (0, 0, 72), 20, lambda n: n in ("chest", "hips"))        # half of one
    hook("b", 4, -22, 84)
    hung("b", flayed, dict(hips=(180, 0, 0)), (4, -25, 60), 90, lambda n: n in ("legl", "shinl"))
    hook("c", -5, 21, 88)
    m.tube([(-5, 21, 88, 1.2), (-5, 21, 82, 5), (-5, 21, 70, 8.4), (-5, 21, 56, 8), (-5, 21, 48, 3)], "c", "sack", 10)   # still tied up
    m.tube([(-5, 21, 85, 2.8), (-5, 21, 84, 2.8)], "c", "iron", 7)
    drips(m, [(-5, 21, 48, 9), (0, 1, 60, 14)], bone="root")
    m.anim("sway", 16, lambda t: dict(a=(1.8 * W(t), 1.4 * W(t, 1, .2), 10 * W(t, 1, .1)), b=(-2.2 * W(t, 1, .3), 1.2 * W(t), 16 * W(t, 1, .4)), c=(1.5 * W(t, 1, .6), -1.8 * W(t, 1, .1), 8 * W(t, 2))))
    m.loop = .2


@model
def qdc_cauldron(m):
    """Broth."""
    stuff(m, "iron", "plank", "gore", "bone", "raw")
    skulls(m); embers(m)
    burn = fire(m, 15, 12, 5)
    m.mat("broth", "flesh", ["#1a0804", "#46160a", "#7a3414", "#a05c28"], 86)
    for i in range(3):
        a = i * math.tau / 3 + .5
        log(m, (31 * math.cos(a), 31 * math.sin(a), 0), (-3 * math.cos(a), -3 * math.sin(a), 92), 1.9)
    m.tube([(0, 0, 83, 3.4), (0, 0, 87, 3.2)], "root", "iron", 7)
    for s in (-1, 1):
        chain(m, (0, s * 17, 39), (0, 0, 84), "root")
    m.tube([(0, 0, 13, 6), (0, 0, 17, 14), (0, 0, 25, 19), (0, 0, 33, 19), (0, 0, 38, 16.6), (0, 0, 41, 18.6)], "root", "iron", 16, cap=(True, False))
    m.tube([(0, 0, 41, 18.6), (0, 0, 40, 16.4), (0, 0, 34, 16)], "root", "iron", 16, cap=(False, False))
    m.bone("soup", "root", (0, 0, 37))
    m.ball((0, 0, 37), (16.6, 16.6, 1.6), "soup", "broth", 5, 16, lumps=.05)
    rng = np.random.default_rng(8)
    for i in range(6):
        a, d = i * 1.9, 4 + 1.8 * i
        m.bone(f"b{i}", "soup", (d * math.cos(a), d * math.sin(a), 37))
        m.ball((d * math.cos(a), d * math.sin(a), 38), rng.uniform(1.2, 2.6), f"b{i}", "broth", 4, 7)
    m.bone("bob", "soup", (-5, 6, 38))
    skull(m, (-5, 6, 39), (-20, -50, 40), .95, "bob", jaw=18)
    m.bone("arm", "soup", (6, -6, 36))
    m.tube([(6, -6, 34, 2.4), (8, -9, 43, 2.0), (9, -11, 50, 1.4)], "arm", "raw", 8)
    hand(m, (9.4, -11.6, 51.6), "arm", "raw", 1, r=.5, curl=-1.2)
    long_bone(m, (9, 7, 36), (16, 13, 46), .9, "soup", "bone")
    m.tube([(-9, -8, 37, 1), (-19, -17, 58, 1)], "soup", "plank", 5)                       # the ladle, left in
    m.anim("boil", 12, lambda t: dict(soup=(1.2 * W(t), 1.2 * W(t, 1, .25), 0), bob=(8 * W(t), 10 * W(t, 1, .3), 6 * W(t), 0, 0, 1.4 * W(t, 1, .1)), arm=(5 * W(t, 1, .5), 6 * W(t, 1, .2), 0),
                                      **{f"b{i}": (0, 0, 0, 0, 0, 2.2 * abs(W(t, .5, i * .17)) - 1) for i in range(6)}, **burn(t)))
    m.loop = .12


@model
def qdc_feast(m):
    """Grace has been said."""
    stuff(m, "iron", "gore", "raw", "bone", "gut")
    skulls(m); candles(m)
    m.mat("wood", "bark", ["#0e0805", "#2a1a10", "#48301d", "#62452b"], 87, paint=soaked(87, .45))
    m.mat("linen", "cloth", ["#17120d", "#3c3226", "#645641", "#85765c"], 88, paint=soaked(88, .7))
    m.mat("pewter", "metal", ["#121315", "#2c2e33", "#4a4d54", "#6e727a"], 89)
    for y in (-46, 0, 46):
        for x in (-11, 11):
            m.tube([(x * 1.2, y, 0, 2.8), (x, y, 27, 2.4)], "root", "wood", 6)
    m.box((-16, -58, 26), (16, 58, 30), "root", "wood")
    cloth(m, [(16.4, -46, 30.4), (16.6, 0, 30.4), (16.4, 46, 30.4)], 17, "root", "linen", 3, 23, 4)
    cloth(m, [(-16.4, 46, 30.4), (-16.6, 0, 30.4), (-16.4, -46, 30.4)], 15, "root", "linen", 4, 23, 4)
    m.box((-16.6, -46, 29.8), (16.6, 46, 30.7), "root", "linen")
    for x in (-29, 29):                                                                    # benches
        m.box((x - 5, -48, 13), (x + 5, 48, 16), "root", "wood")
        for y in (-38, 38):
            m.box((x - 4, y - 2, 0), (x + 4, y + 2, 13), "root", "wood")
    # the dish of the day
    m.ball((0, 0, 31.4), (10, 17, 1.2), "root", "pewter", 5, 16)
    lay(m, flayed, dict(hips=(0, -90, 0), chest=(0, 6, 0), head=(0, 50, 0)), at=(0, 5, 35), turn=90, keep=lambda n: n in ("chest", "head"))
    m.ball((1, 1, 37), (4.6, 7, 3), "root", "gut", 6, 10, lumps=.22, seed=7)
    rng = np.random.default_rng(9)
    for i, y in enumerate((-47, -33, -20, 24, 36, 49)):
        for x in (-10, 10):
            m.ball((x, y, 31), (4.4, 4.4, .7), "root", "pewter", 4, 11)
            if rng.random() < .6:
                a = rng.uniform(0, 6.3)
                long_bone(m, (x - 3 * math.cos(a), y - 3 * math.sin(a), 32.2), (x + 4 * math.cos(a), y + 4 * math.sin(a), 32.2), .55, "root", "bone")
            else:
                m.ball((x, y, 32), (2.4, 2.0, 1.4), "root", "raw", 5, 7, lumps=.25, seed=i)
            m.tube([(x * .4, y + 4, 30.6, 1.1), (x * .4, y + 4, 33, .5), (x * .4, y + 4, 34, 1.7), (x * .4, y + 4, 37, 1.9)], "root", "pewter", 7)
    for y, h in ((-27, 9), (-24, 6), (29, 10), (32, 7), (43, 6), (-41, 8)):
        candle(m, rng.uniform(-3, 3), y, 30.6, h, 1.3)
    skull(m, (0, -54, 34), (0, 0, -90), .95, jaw=26); skull(m, (1, 54, 34), (0, 0, 80), .95, jaw=14)
    puddle(m, 17, seed=31, at=(22, -8), spots=8)


@model
def qdc_totem(m):
    """What they pray to. They made it out of what was left over."""
    stuff(m, "plank", "gore", "raw", "iron")
    skulls(m); candles(m)
    m.mat("horn", "bone", ["#0c0806", "#2a1e14", "#4a3826", "#6c563c"], 91); m.mat("black", "plain", ["#020102", "#0a0405"], 92); m.mat("ember", "plain", ["#a02408", "#ff7a28"], 93, glow=("#ff7a28", 9))
    m.mat("cloak", "cloth", ROBE, 94, paint=soaked(94, .5)); m.mat("cord", "cloth", ["#160f08", "#4a3820", "#7a6040"], 95)
    puddle(m, 30, seed=41, spots=16)
    m.tube([(0, 0, 0, 3.6), (.8, .5, 50, 3.0), (0, 0, 98, 2.4)], "root", "plank", 7)
    m.tube([(0, -29, 73, 1.6), (.6, 0, 76, 2.4), (0, 29, 74, 1.6)], "root", "plank", 6)
    m.bone("head", "root", (0, 0, 92))
    ram_skull(m, "head", (3, 0, 97), 1.5, jaw=20)
    for y in (1, -1):
        antler(m, "head", (0, y * 4, 101), y, 42, 60 + y)
    cloth(m, [(4, -27, 73), (5, -9, 71), (5, 9, 71), (4, 27, 74)], 46, "root", "cloak", 7, 21, 6)
    cloth(m, [(-3, 27, 74), (-4, 0, 80), (-3, -27, 73)], 58, "root", "cloak", 9, 17, 6)
    ribcage(m, "root", mat="bone", r=1.35, n=9, thick=.6)
    for i in range(len(m.parts) - 1, -1, -1):              # up from where a body would wear it
        b, v, t, uv, mat = m.parts[i]
        if v[:, 2].max() > 26 or v[:, 2].min() < 2 or mat != "bone":
            continue
        m.parts[i] = (b, v + (4, 0, 46), t, uv, mat)
    rng = np.random.default_rng(11)
    for y in (-26, -19, 17, 24):                               # hands, strung up by the wrist
        l = rng.uniform(9, 17)
        m.tube([(2, y, 73, .4), (2, y, 73 - l, .4)], "root", "cord", 3)
        m.tube([(2, y, 74 - l, 1.1), (2, y, 70 - l, 1.3)], "root", "raw", 6)
        hand(m, (2, y, 69 - l), "root", "raw", 1 if y > 0 else -1, r=.46, curl=.6)
    for i in range(7):
        a = i * math.tau / 7 + .2
        d = 14 + 5 * (i % 2)
        if i % 3 == 0:
            skull(m, (d * math.cos(a), d * math.sin(a), 3.6), (0, 0, math.degrees(a)), .95, jaw=None)
        else:
            candle(m, d * math.cos(a), d * math.sin(a), 0, 5 + 4 * (i % 2), 1.8)
    m.anim("nod", 14, lambda t: dict(head=(3 * W(t), 4 * W(t, 1, .2), 5 * W(t, 1, .1))))
    m.loop = .2


@model
def qdc_kneeler(m):
    """One of the congregation. It has stopped to give thanks."""
    m.mat("robe", "cloth", ROBE, 101, paint=soaked(101, .35)); m.mat("sack", "cloth", SACK, 102, paint=soaked(102, .4)); m.mat("cord", "cloth", ["#1a1208", "#4c3a20", "#7c6238"], 103)
    stuff(m, "raw", "black"); candles(m)
    m.ball((-4, 0, 6), (15, 12, 8), "root", "robe", 8, 14, lumps=.14, seed=6)
    m.bone("t", "root", (-4, 0, 9)); m.bone("h", "t", (5, 0, 30))
    m.tube([(-5, 0, 7, 11), (-4, 0, 18, 9.4), (0, 0, 27, 8), (3, 0, 32, 4.4)], "t", "robe", 11)
    cloth(m, [(4, -8, 29), (-4, -9, 30), (-7, 0, 31), (-4, 9, 30), (4, 8, 29)], 17, "t", "robe", 5, 15, 4)
    m.tube([(5, 0, 29, 4.2), (7, 0, 34, 5.4), (6, 0, 39, 4.8), (3, 0, 43, 2.6), (-1, 0, 45, .3)], "h", "sack", 10, up=(1, 0, 0))
    m.tube([(5.4, 0, 30, 5.0), (5.6, 0, 31.4, 5.0)], "h", "cord", 9)
    for y in (-1, 1):
        m.ball((11.4, y * 2.2, 35.4), (.8, 1.2, 1.4), "h", "black", 5, 7)
        m.tube([(-1, y * 8, 26, 3.2), (7, y * 9, 18, 3.0), (13, y * 3, 20, 2.4)], "t", "robe", 7)
        hand(m, (15, y * 2.4, 21), "t", "raw", y, r=.46, curl=-.6)
    m.tube([(11.6, -2.4, 32, .5), (12, 0, 31.4, .7), (11.6, 2.4, 32, .5)], "h", "black", 4)
    m.tube([(16, 0, 20, 1.6), (16, 0, 28, 1.4)], "t", "wax", 6)
    m.tube([(16, 0, 28, .8), (16, 0, 32.6, .1)], "t", "flame", 5)
    m.anim("rock", 16, lambda t: dict(t=(2 * W(t), 9 + 8 * W(t), 0), h=(5 * W(t, 2), 10 + 7 * W(t, 1, .2), 0)))
    m.loop = .13


@model
def qdc_carver(m):
    """Does the carving. Under the sack is somebody who used to sing in the choir."""
    m.fine = 1.0
    m.mat("sack", "cloth", SACK, 111, paint=soaked(111, .45)); m.mat("apron", "flesh", APRON, 112, paint=soaked(112, .8)); m.mat("robe", "cloth", ROBE, 113, paint=soaked(113, .3))
    m.mat("skin", "flesh", ["#1c120d", "#4a3427", "#775844", "#987a60"], 114, paint=soaked(114, .5)); m.mat("cord", "cloth", ["#1a1208", "#4c3a20", "#7c6238"], 115); m.mat("black", "plain", ["#020102", "#0a0405"], 116)
    m.mat("iron", "worn", ["#0c0c0d", "#26262a", "#45464c", "#686a72"], 117); m.mat("edge", "metal", ["#1c0c0a", "#4c3430", "#85807c", "#b8b8b4"], 118, paint=soaked(118, .6)); m.mat("wood", "bark", ["#0e0805", "#2a1a10", "#48301d", "#62452b"], 119)
    m.mat("bone", "bone", BONE, 120); m.mat("raw", "muscle", RAW, 121); m.mat("ember", "plain", ["#c06010", "#ffc060"], 122, glow=("#ffc060", 9))
    m.bone("hips", "root", (0, 0, -1)); m.bone("chest", "hips", (0, 0, 4)); m.bone("head", "chest", (1, 0, 21))
    # a heavy body with a stoop
    m.ball((0, 0, 0), (5.6, 6.6, 4.6), "hips", "robe", 8, 12)
    m.tube([(0, 0, -1, 6.4), (1.6, 0, 6, 7.8), (.6, 0, 12, 7.8), (-1, 0, 18, 6.6), (.6, 0, 22, 3.0)], "chest", "robe", 13, flat=.82, up=(1, 0, 0))
    cloth(m, [(6.8, -5.4, 17), (7.6, 0, 17.6), (6.8, 5.4, 17)], 29, "chest", "apron", 7, 11, 6)                 # skin side out, and not from a cow
    cloth(m, [(-3, 6.4, 3), (-6, 3, 3), (-6, -3, 3), (-3, -6.4, 3)], 21, "hips", "robe", 8, 13, 4)
    for y in (-1, 1):
        m.tube([(6.8, y * 5, 17, .7), (2, y * 5, 22, .7), (-5, y * 2.4, 19, .7)], "chest", "cord", 5)
    m.tube([(5.6 * math.cos(a) + .8, 7.4 * math.sin(a), 4 + math.sin(a * 2) * .4, .9) for a in np.linspace(0, math.tau, 15)], "chest", "cord", 5)
    for k, (y, l) in enumerate(((-5, 7), (4.6, 9), (6.4, 5))):                                             # what hangs from the belt
        m.tube([(4.4, y, 3.4, .35), (5, y, 3.4 - l * .4, .35)], "chest", "cord", 3)
        long_bone(m, (5, y, 3.2 - l * .4), (5.2, y, 2 - l), .6, "chest", "bone")
    # the sack: gathered at the neck, two holes cut in it, and a mouth sewn on to it
    m.tube([(2.0, 0, 20.4, 3.6), (3.2, 0, 24.4, 5.0), (2.8, 0, 29, 5.1), (1.4, 0, 32.6, 3.8), (-1.8, 0, 35.4, 1.3), (-3.6, 0, 35.6, .2)], "head", "sack", 12, up=(1, 0, 0))
    m.tube([(2.2 + 4.4 * math.cos(a), 4.4 * math.sin(a), 21.6, .7) for a in np.linspace(0, math.tau, 13)], "head", "cord", 5)
    for y in (-1, 1):
        m.ball((7.3, y * 2.1, 28.4), (1.1, 1.25, 1.35), "head", "black", 5, 8)
        m.ball((7.9, y * 2.1, 28.2), .42, "head", "ember", 4, 5)
    m.tube([(7.4, -3, 25, .5), (8.2, 0, 24.2, .75), (7.4, 3, 25, .5)], "head", "black", 5)
    for i in range(6):
        y = (i - 2.5) * 1.0
        m.tube([(8.0, y, 25.7, .22), (8.4, y + .2, 23.2, .22)], "head", "bone", 3)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("leg" + s, "hips", (0, y * 3.6, -1)); m.bone("shin" + s, "leg" + s, (.4, y * 4, -12)); m.bone("arm" + s, "chest", (-.4, y * 7.6, 18)); m.bone("fore" + s, "arm" + s, (.2, y * 10, 8.6))
        m.tube([(0, y * 3.4, 0, 4), (.6, y * 4, -7, 3.2), (.4, y * 4, -12, 2.6)], "leg" + s, "robe", 9)
        m.tube([(.4, y * 4, -11.4, 2.5), (-.4, y * 4, -16, 2.7), (-.6, y * 4, -21, 1.9)], "shin" + s, "skin", 8)
        for k in range(3):
            m.tube([(-.2 + 2.6 * math.cos(a), y * 4 + 2.6 * math.sin(a), -14.6 - k * 2.4 + math.sin(a), .5) for a in np.linspace(0, math.tau, 9)], "shin" + s, "sack", 4)
        m.tube([(-2.4, y * 4, -22.6, 1.7), (1.4, y * 4.2, -22.4, 1.9), (5, y * 4.6, -23.2, 1.1)], "shin" + s, "skin", 7)
        m.ball((-.4, y * 7.6, 17.6), (4.2, 3.8, 4.0), "arm" + s, "robe", 7, 10)
        m.tube([(-.2, y * 7.8, 18, 3.4), (.4, y * 9.8, 13, 3.1), (.2, y * 10, 8.6, 2.4)], "arm" + s, "skin", 9)
        m.tube([(.2, y * 10, 9, 2.4), (2, y * 10.2, 5, 2.5), (5, y * 10, 0, 1.6)], "fore" + s, "skin", 9)
        for k in range(3):
            m.tube([(1.6 + k * 1.1 + 2.5 * math.cos(a), y * 10.1 + 2.5 * math.sin(a), 5.4 - k * 1.6 + math.cos(a), .45) for a in np.linspace(0, math.tau, 9)], "fore" + s, "sack", 4)
        hand(m, (5.8, y * 10, -1), "fore" + s, "skin", y, r=.55, curl=1.2)
    # a cleaver in the one hand, and in the other the hook that brings you to it
    m.tube([(3, -10, -2.4, .95), (11.5, -10, .6, .95)], "forer", "wood", 6)
    base = len(m.parts)
    m.blade([(11, -5), (24, -5.6), (25, 3.4), (21, 4), (11.4, 3)], .9, "forer", "edge", axis=1)
    b, v, t, uv, mat = m.parts[base]
    m.parts[base] = (b, v + (0, -10, 2), t, uv, mat)
    m.tube([(5, 10, -1, .9), (12, 10, 1, .8), (18, 10, 0, .8), (20, 10, -4.6, .75), (16.6, 10, -7.4, .6), (13.6, 10, -5.2, .1)], "forel", "iron", 6)

    def step(f, t, k):
        f.update(legl=(0, 34 * k * W(t), 0), legr=(0, -34 * k * W(t), 0), shinl=(0, 24 * k * (1 + W(t, 1, .3)), 0), shinr=(0, 24 * k * (1 - W(t, 1, .3)), 0))
        return f
    monster_anims(m,
        lambda t: step(dict(chest=(2 * W(t), 10 + 2 * W(t, 1, .2), 0), head=(9 * W(t, 1, .3), -4, 12 * W(t, 1, .1)), arml=(-4, -6, 0), armr=(4, -10 + 5 * W(t), 0), forer=(0, -14, 0)), t, .04),
        lambda t: step(dict(hips=(3 * W(t), 0, 0, 0, 0, 1.2 * abs(W(t))), chest=(-5 * W(t), 22, 10 * W(t)), head=(6 * W(t), -18, 0), arml=(-10, -34 - 26 * W(t), 0), armr=(8, -46 + 18 * W(t), 0), forer=(0, -44, 0), forel=(0, -22, 0)), t, .95),
        lambda t: step(dict(chest=(0, -14 * S(min(1, t * 2)) + 40 * S(max(0, t - .35) / .65), 30 * S(min(1, t * 2)) - 36 * S(max(0, t - .35) / .65)), armr=(0, -150 * min(1, t * 2.8) + 138 * min(1, max(0, t - .38) * 5), 0), forer=(0, -40 * S(min(1, t * 1.6)), 0), arml=(-16, -60 * S(t), 0), head=(0, -12 * S(t), 0)), t, .2),
        lambda t: step(dict(chest=(12 * S(t), -24 * S(t), 18 * S(t)), head=(20 * S(t), -22 * S(t), 0), arml=(-40 * S(t), -20, 0), armr=(30 * S(t), -20, 0)), t, .2),
        lambda t: dict(root=(0, 0, 0, 0, 0, -18 * min(1, t * 1.5) ** 1.4), hips=(0, -80 * min(1, t * 1.5), 12 * t), chest=(0, -12 * S(t), 16 * t), legl=(0, 56 * S(t) - 6 * t, 0), legr=(0, 44 * S(t) + 12 * t, 0), arml=(-76 * t, 0, 0), armr=(66 * t, 0, 0), head=(36 * t, 0, 24 * t)))


if __name__ == "__main__":
    mp.main()
