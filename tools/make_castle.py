#!/usr/bin/env python3
"""The garrison of the castle, and what sits on top of it.

    python3 tools/make_castle.py              all of them, into qdc/progs
    python3 tools/make_castle.py -p out.png   and a picture

Knights who have been dead a while and dressed for it the whole time: black
iron, old brass, bone. The small ones use the same frames as make_models.py;
the big one has its own (see qdc_dragon). All original work.
"""
import math

import numpy as np

import make_models as mm
from bodies import BONE, OLD_BONE, RAW, cloth, hand, skull, skull_paint
from make_horrors import S, filth, spikes
from make_models import W, curl, model, monster_anims, tentacle
from mdl import hexc

mm.MODELS.clear()
BLACK = ["#0a0a0b", "#201f22", "#3b3a3f", "#5e5b60", "#8a8586"]
BROWN = ["#0e0a07", "#2c2017", "#4c3a2a", "#6f5942", "#94805f"]
BRASS = ["#1a1006", "#4a3010", "#7c5820", "#ac8440", "#d2b070"]
RED = ["#120304", "#34080a", "#5a1212", "#7e2620"]


def knight(m, seed, s=1.0, plate=BLACK, trim=BRASS, tab=RED, helm="great", horns=0):
    """Fully armoured. What is inside has been bone for a long time."""
    m.mat("plate", "worn", plate, seed, fine_paint=filth(seed, .45, .25)); m.mat("trim", "worn", trim, seed + 1, fine_paint=filth(seed + 1, .4, .1)); m.mat("mail", "scales", ["#070708", "#19191c", "#313136", "#4d4c52"], seed + 2, fine_paint=filth(seed + 2, .4, .4))
    m.mat("tab", "cloth", tab, seed + 3, fine_paint=filth(seed + 3, .5, .6)); m.mat("black", "plain", ["#020102", "#0a0405"], seed + 4); m.mat("eye", "plain", ["#8a2408", "#ff9030"], seed + 5, glow=("#ffb040", 9)); m.mat("bone", "bone", OLD_BONE, seed + 6)
    q = lambda x, y, z, *r: (x * s, y * s, -24 + (z + 24) * s, *[v * s for v in r])
    P = lambda x, y, z: q(x, y, z)
    m.bone("hips", "root", P(0, 0, -1)); m.bone("chest", "hips", P(0, 0, 4)); m.bone("head", "chest", P(0, 0, 21))
    m.ball(P(0, 0, -.6), (5 * s, 6.6 * s, 4 * s), "hips", "mail", 7, 12)
    m.tube([q(0, 0, -1.4, 6.6), q(0, 0, 1.6, 6.6)], "hips", "trim", 13, flat=.78, up=(1, 0, 0), cap=(False, False))
    for i in range(7):                                      # plates hanging round the hips
        a = (i - 3) * .82
        m.box(P(5 * math.cos(a) - 1.2, 6.8 * math.sin(a) - 2.4, -8.6), P(5 * math.cos(a) + 1.2, 6.8 * math.sin(a) + 2.4, -.6), "hips", "plate", turn=(0, 0, math.degrees(a)), taper=.8)
    cloth(m, [P(6.2, -3.4, 0), P(6.8, 0, -.4), P(6.2, 3.4, 0)], 17 * s, "hips", "tab", seed, 7, 5); cloth(m, [P(-5.6, 3.6, 0), P(-6, 0, 0), P(-5.6, -3.6, 0)], 19 * s, "hips", "tab", seed + 1, 7, 5)
    m.tube([q(0, 0, 1, 5.6), q(.2, 0, 6, 6.0), q(.6, 0, 12, 8.4), q(.2, 0, 17, 8.8), q(0, 0, 20.4, 6.4), q(0, 0, 22, 3.6)], "chest", "plate", 15, flat=.8, up=(1, 0, 0))
    m.tube([q(6.6, 0, 5, .8), q(8.2, 0, 12, 1.1), q(6.6, 0, 19, .7)], "chest", "trim", 5)
    for z in (6, 9):
        m.tube([q(5.4, -5, z, .5), q(7, 0, z + .8, .6), q(5.4, 5, z, .5)], "chest", "trim", 4)
    m.tube([q(-1, 0, 20, 5.6), q(-.4, 0, 23, 5.4)], "chest", "trim", 13, cap=(False, False))
    for sd, y in (("l", 1), ("r", -1)):
        m.bone("arm" + sd, "chest", P(0, y * 9.6, 18)); m.bone("fore" + sd, "arm" + sd, P(0, y * 12, 8.4)); m.bone("leg" + sd, "hips", P(0, y * 3.8, -1)); m.bone("shin" + sd, "leg" + sd, P(0, y * 4, -12))
        for k in range(3):                                  # lames down the shoulder
            m.ball(P(0, y * (10.4 + k * 1.1), 19 - k * 2.3), ((6.2 - k * .5) * s, (5.2 - k * .4) * s, (4.0 - k * .3) * s), "arm" + sd if k else "chest", "plate", 6, 12)
            m.tube([q(5.6 - k * .5, y * (11 + k * 1.1), 17.4 - k * 2.3, .55), q(0, y * (15.4 + k * .8), 17 - k * 2.3, .55), q(-5.6 + k * .5, y * (11 + k * 1.1), 17.4 - k * 2.3, .55)], "arm" + sd if k else "chest", "trim", 4)
        m.tube([q(0, y * 10.6, 16, 3.4), q(0, y * 12, 8.4, 2.9)], "arm" + sd, "mail", 9)
        m.ball(P(-.6, y * 12, 8.4), (3.2 * s, 3.2 * s, 3.2 * s), "fore" + sd, "plate", 6, 9); m.tube([q(-3, y * 12, 8.4, 1.2), q(-7, y * 12.6, 9.6, .1)], "fore" + sd, "trim", 5)
        m.tube([q(.4, y * 12, 7.4, 2.9), q(1.4, y * 12.2, 3, 3.6), q(2, y * 12.2, -.4, 2.6)], "fore" + sd, "plate", 10)
        m.ball(P(2.4, y * 12.2, -2.4), (2.7 * s, 2.5 * s, 2.8 * s), "fore" + sd, "plate", 6, 9)
        for k in range(4):
            m.tube([q(4, y * 12.2 + (k - 1.5) * 1.2, -2.4, .8), q(5.4, y * 12.2 + (k - 1.5) * 1.2, -4.4, .7), q(3.6, y * 12.2 + (k - 1.5) * 1.1, -5.6, .5)], "fore" + sd, "plate", 5)
        m.tube([q(0, y * 3.4, 0, 4.2), q(.6, y * 4, -6, 3.9), q(.2, y * 4, -12, 3.0)], "leg" + sd, "plate", 10)
        m.ball(P(1.8, y * 4, -12), (2.4 * s, 3 * s, 2.8 * s), "shin" + sd, "trim", 6, 9)
        m.tube([q(0, y * 4, -11.6, 3.1), q(-.4, y * 4.1, -16, 3.6), q(0, y * 4.1, -22, 2.6)], "shin" + sd, "plate", 10)
        m.box(P(-2.8, y * 4.2 - 2.4, -24), P(5.6, y * 4.2 + 2.4, -20.8), "shin" + sd, "plate", taper=.8); m.tube([q(4.6, y * 4.2, -22.6, 1.6), q(8.4, y * 4.4, -23.2, .2)], "shin" + sd, "plate", 6)
    if helm == "great":                                     # a bucket, riveted, with a slot in it
        m.tube([q(.2, 0, 21, 5.0), q(.4, 0, 24, 5.3), q(.2, 0, 31, 5.0), q(0, 0, 33.4, 3.4), q(0, 0, 34, .4)], "head", "plate", 13)
        m.tube([q(5.6, 0, 22.4, .7), q(5.9, 0, 33, .7)], "head", "trim", 4); m.tube([q(4.2, -4, 28.6, .8), q(5.8, 0, 28.8, .8), q(4.2, 4, 28.6, .8)], "head", "trim", 4)
        m.box(P(4.4, -3.6, 26.6), P(5.7, 3.6, 27.8), "head", "black")
        for y in (1.7, -1.7):
            m.box(P(5.3, y - .8, 26.8), P(5.85, y + .8, 27.5), "head", "eye")
    elif helm == "skull":                                   # open: there's no longer anything to protect
        skull(m, P(1, 0, 26.4), (0, 6, 0), 1.06 * s, "head", "bone", "bone", jaw=18, eyes="eye" if False else None)
        m.tube([q(-.8, 0, 24, 5.4), q(-.4, 0, 29, 5.3), q(-.2, 0, 32.6, 3.6), q(0, 0, 34.6, .3)], "head", "plate", 13)
        m.box(P(-6, -5.4, 19), P(-.6, 5.4, 28), "head", "mail", taper=1)
        for y in (1.4, -1.4):
            m.ball(P(4.6, y, 26.8), .7 * s, "head", "eye", 4, 6)
    else:                                                   # hooded, and the hood is empty
        m.mat("hood", "cloth", tab, seed + 8, fine_paint=filth(seed + 8, .4, .3))
        m.tube([q(-2, 0, 20, 5.6), q(-1.2, 0, 26, 5.6), q(-1.4, 0, 31, 4.6), q(-3, 0, 35, 2.6), q(-6, 0, 37, .3)], "head", "hood", 12)
        m.ball(P(1.4, 0, 26.4), (3.4 * s, 3.9 * s, 4.4 * s), "head", "black", 7, 10)
        for y in (1.5, -1.5):
            m.ball(P(4.3, y, 27.2), .75 * s, "head", "eye", 4, 6)
    for y in (1, -1) if horns else ():
        m.tube([q(0, y * 4.4, 31, 1.9), q(-1, y * 8.6, 33.6, 1.6), q(1, y * 11.6, 38, 1.0), q(4, y * 12, 42 + horns, .08)], "head", "bone", 7)
    return P, q


def gait(m, s, right=(0, 0, 0), left=(0, 0, 0), swing=None, heavy=1.0, extra=None):
    e = extra or (lambda f, t, k: f)

    def run(t):
        return e(dict(root=(0, 0, 0, 0, 0, 1.6 * s * abs(W(t))), hips=(3 * W(t), 0, 0), chest=(5 * W(t), 12, 8 * W(t)), head=(-4 * W(t), -6, 0), legl=(0, -34 * W(t), 0), legr=(0, 34 * W(t), 0), shinl=(0, max(0, 44 * W(t, 1, .28)), 0), shinr=(0, max(0, 44 * W(t, 1, .78)), 0),
                      arml=(left[0], left[1] + 14 * W(t), 0), armr=(right[0], right[1] - 14 * W(t), 0), forel=(0, left[2], 0), forer=(0, right[2], 0)), t, 1)

    def attack(t):
        up, dn = min(1, t * 2.4), min(1, (t - .42) * 4.4) if t > .42 else 0
        return e(dict(root=(0, 0, 0, 8 * s * S(t), 0, 0), chest=(0, -16 * up + 48 * dn, -34 * up + 58 * dn), armr=(18 * up, right[1] - 120 * up + 128 * dn, 0), forer=(0, right[2] - 26 * up + 34 * dn, 0), arml=(left[0], left[1], 0), forel=(0, left[2], 0),
                      legl=(0, -28 * S(t), 0), legr=(0, 26 * S(t), 0), shinr=(0, 16 * S(t), 0)), t, 1.7)
    monster_anims(m,
        lambda t: e(dict(chest=(1.4 * W(t), 4 + 1.6 * W(t), 0), head=(0, 3, 8 * W(t)), arml=(left[0], left[1] + 2 * W(t), 0), armr=(right[0], right[1] - 2 * W(t), 0), forel=(0, left[2], 0), forer=(0, right[2], 0)), t, .4),
        run, swing or attack,
        lambda t: e(dict(chest=(9 * S(t), -15 * S(t), 12 * S(t)), head=(12 * S(t), -14 * S(t), 0), arml=(left[0] - 20 * S(t), left[1], 0), armr=(right[0] + 20 * S(t), right[1], 0), forel=(0, left[2], 0), forer=(0, right[2], 0)), t, 1.4),
        lambda t: e(dict(root=(0, 0, 0, 0, 0, 0), hips=(0, 86 * max(0, t * 1.6 - .6) ** 1.4 if t > .37 else 0, 0, 0, 0, -13 * s * min(1, t * 2.2) - 6 * s * t), chest=(6 * t, 18 * t, 16 * t), head=(20 * t, 26 * t, 0), arml=(left[0] - 40 * t, left[1] * (1 - t) - 50 * t, 0), armr=(right[0] + 40 * t, right[1] * (1 - t) - 60 * t, 0),
                         legl=(0, -62 * min(1, t * 2.2) * (1 - t), 0), legr=(0, -30 * min(1, t * 2.2) * (1 - t), 0), shinl=(0, 118 * min(1, t * 2.2) * (1 - .6 * t), 0), shinr=(0, 100 * min(1, t * 2.2) * (1 - .6 * t), 0)), t, 1 - t))


@model
def qdc_macer(m):
    """A knight with a mace. One blow at a time, and each of them is meant."""
    m.fine = 1.0
    P, q = knight(m, 311, 1.12)
    m.mat("iron", "metal", ["#0c0d10", "#25272d", "#464952", "#767a84"], 320, fine_paint=filth(320, .8, 0))
    m.tube([q(1, -12.2, -9, 1.0), q(5.4, -12.4, 6, 1.0), q(9, -12.6, 19, 1.1)], "forer", "mail", 7); m.ball(P(.6, -12.2, -10), 1.7, "forer", "trim", 5, 7)
    at = np.array(P(11.4, -12.8, 27))
    m.ball(at, 5.6, "forer", "iron", 7, 10)
    d = np.array((.25, -.02, .97))
    for k in range(7):                                      # flanges
        a = k * math.tau / 7
        o = np.array((math.cos(a), math.sin(a), -.25 * math.cos(a)))
        v = [at - d * 6.5 + o * 3, at - d * 3 + o * 10.4, at + d * 3 + o * 11, at + d * 6.8 + o * 3]
        n = np.cross(o, d) * .7
        m.add([p + n for p in v] + [p - n for p in v], [(0, 1, 2), (0, 2, 3), (4, 6, 5), (4, 7, 6)] + [(i, i + 4, (i + 1) % 4) for i in range(4)] + [((i + 1) % 4, i + 4, (i + 1) % 4 + 4) for i in range(4)] + [(i, (i + 1) % 4, i + 4) for i in range(4)], [(.1, .1), (.9, .2), (.9, .8), (.1, .9)] * 2, "forer", "iron")
    m.tube([(*(at + d * 6), 1.8), (*(at + d * 11), .08)], "forer", "iron", 5)
    gait(m, 1.12, right=(6, -44, -52), left=(-8, -14, -22))


@model
def qdc_bulwark(m):
    """The one that holds the door. The shield is a door."""
    P, q = knight(m, 331, 1.2, plate=["#0b0a09", "#25211c", "#443c33", "#695e50", "#94876f"], helm="great", horns=0, tab=["#08080c", "#191a24", "#2e3040", "#484a5c"])
    m.mat("iron", "metal", ["#0c0d10", "#25272d", "#464952", "#767a84"], 340, fine_paint=filth(340, .8, 0)); m.mat("wood", "bark", ["#0c0705", "#2a1a10", "#4a3220", "#6c4e34"], 341, fine_paint=filth(341, .7, .3)); m.mat("skull", "bone", OLD_BONE, 342, fine_paint=skull_paint())
    # curved a little, taller than the shoulder, with a face nailed to it
    cols, rows = 9, 7
    v, uv = [], []
    for side in (0, 1):
        for j in range(rows):
            for i in range(cols):
                y, z = (i / (cols - 1) - .5) * 27, -21 + 46 * j / (rows - 1)
                if j == rows - 1:
                    z += 4 * (1 - abs(i / (cols - 1) - .5) * 2)
                v.append(P(13.4 - .026 * y * y - side * 1.5, 12 + y, z)); uv.append((i / (cols - 1), 1 - j / (rows - 1)))
    t = []
    for side in (0, 1):
        for j in range(rows - 1):
            for i in range(cols - 1):
                a = side * cols * rows + j * cols + i
                f = [(a, a + 1, a + cols), (a + 1, a + cols + 1, a + cols)]
                t += [(p, r, k) for p, k, r in f] if side == 0 else f
    m.bone("shield", "forel", P(2.4, 14.6, -2.4))
    m.add(v, t, uv, "shield", "wood")
    rim = [P(13.8 - .026 * y * y, 12 + y, z) for y, z in ((-13.6, -21), (-13.8, 0), (-13.6, 25), (-6, 27.6), (0, 29), (6, 27.6), (13.6, 25), (13.8, 0), (13.6, -21), (0, -21.6), (-13.6, -21))]
    m.tube([(*p, 1.3) for p in rim], "shield", "iron", 5, smooth=False)
    for z in (-10, 14):
        m.tube([(*P(13.9 - .026 * y * y, 12 + y, z), 1.1) for y in (-13, -7, 0, 7, 13)], "shield", "iron", 5)
    skull(m, P(14.4, 12, 3), (0, 0, 0), 1.7, "shield", "skull", "skull", jaw=16, lat=9, lon=12)
    for a in range(8):
        m.tube([(*P(14, 12 + 6.6 * math.cos(a * .785), 3 + 7 * math.sin(a * .785)), 1.5), (*P(18.4, 12 + 11 * math.cos(a * .785), 3 + 11.4 * math.sin(a * .785)), .08)], "shield", "iron", 5)
    m.tube([q(1, -12.2, -8, 1.0), q(6.4, -12.4, 10, 1.0)], "forer", "mail", 7)
    m.ball(P(8, -12.6, 15), 4.6, "forer", "iron", 6, 9); spikes(m, "forer", P(8, -12.6, 15), 4.2, 12, 6, "iron", 5, -.8)
    gait(m, 1.2, right=(8, -40, -46), left=(4, -30, -44))


@model
def qdc_censer(m):
    """Chaplain to the garrison. It swings the fire it used to bless them with."""
    P, q = knight(m, 351, 1.1, plate=BROWN, tab=["#0a0705", "#241a12", "#403020", "#5e4a34"], helm="hood")
    m.mat("iron", "metal", ["#0c0d10", "#25272d", "#464952", "#767a84"], 360); m.mat("fire", "plain", ["#b03008", "#ff8018", "#ffd060"], 361, glow=("#ffb040", 9))
    cloth(m, [P(6, -9, 18), P(8.6, 0, 17), P(6, 9, 18)], 24, "chest", "hood", 4, 11, 6); cloth(m, [P(-5, 10, 19), P(-7, 0, 20), P(-5, -10, 19)], 38, "chest", "hood", 5, 11, 7)
    m.tube([q(2, -12.2, -8, 1.0), q(6, -12.4, 9, 1.0), q(7, -12.5, 14, 1.4)], "forer", "mail", 7)
    top = np.array(P(7, -12.5, 14))
    for k in range(4):
        m.bone(f"c{k}", f"c{k - 1}" if k else "forer", top - (0, 0, k * 6.5))
        for j in range(2):
            z = top[2] - k * 6.5 - j * 3.2
            m.tube([(top[0], top[1], z, .5), (top[0] + (1.3 if j else 0), top[1] + (0 if j else 1.3), z - 1.6, .6), (top[0], top[1], z - 3.4, .5)], f"c{k}", "iron", 4); m.tube([(top[0], top[1], z, .5), (top[0] - (1.3 if j else 0), top[1] - (0 if j else 1.3), z - 1.6, .6), (top[0], top[1], z - 3.4, .5)], f"c{k}", "iron", 4)
    b = top - (0, 0, 31)
    m.ball(b, 5.0, "c3", "fire", 7, 10)
    for k in range(6):
        a = k * math.tau / 6
        m.tube([(b[0], b[1], b[2] + 6.6, 1.0), (b[0] + 6 * math.cos(a), b[1] + 6 * math.sin(a), b[2] + 1, 1.2), (b[0] + 3 * math.cos(a), b[1] + 3 * math.sin(a), b[2] - 5.6, 1.0), (b[0], b[1], b[2] - 7.6, .4)], "c3", "trim", 5)
    for z in (3, -2.6):
        m.tube([(b[0] + 6.2 * math.cos(a), b[1] + 6.2 * math.sin(a), b[2] + z, .8) for a in np.linspace(0, math.tau, 13)], "c3", "trim", 5, smooth=False)

    def chain(f, t, k):
        for i in range(4):
            f[f"c{i}"] = (9 * k * W(t, 1, -i * .08), (14 * W(t, 1, .2 - i * .1) - (0 if k < 1.5 else 34 * S(t))) * k, 0)
        return f
    gait(m, 1.1, right=(12, -70, -34), left=(-6, -26, -50), extra=chain)


def dragonmats(m, seed, glow=True):
    m.mat("scale", "scales", ["#0b0908", "#251e18", "#453a2c", "#6b5c44", "#948260"], seed, fine_paint=filth(seed, .35, .3)); m.mat("dark", "scales", ["#060606", "#171412", "#2c2621", "#494036"], seed + 1, fine_paint=filth(seed + 1, .3, .2))
    m.mat("belly", "flesh", ["#1c0d08", "#4c2a18", "#7e5030", "#a87a4c", "#c89c68"], seed + 2, fine_paint=filth(seed + 2, .4, .2)); m.mat("horn", "bone", ["#0d0a08", "#2e2720", "#5a4f40", "#8c7e66"], seed + 3); m.mat("tooth", "bone", BONE, seed + 4, fine_paint=filth(seed + 4, .5, 0))
    m.mat("wet", "flesh", ["#1c0302", "#5a100a", "#94281a", "#c05030"], seed + 5); m.mat("eye", "plain", ["#a03804", "#ffa020", "#ffe080"], seed + 6, glow=("#ffc040", 9)); m.mat("ember", "flesh", ["#3a0c04", "#98280a", "#e06814", "#ffb040"], seed + 7, glow=("#ff9020", .22))

    def veins(rgb, g):                                      # thin enough to see the light through, and torn
        n = rgb.shape[0]
        y, x = np.mgrid[0:n, 0:n] / n
        r = np.random.default_rng(seed)
        for i in range(34):
            a, b, t = r.uniform(0, 1), 0.0, r.normal(0, .35)
            while b < 1:
                j, k = int(b * n) % n, int(a * n) % n
                rgb[j, k] = rgb[j, k] * .3 + hexc("#2a0c08") * .7
                b += .004; a += .004 * math.sin(t); t += r.normal(0, .08)
        rgb *= (.7 + .5 * y)[..., None]
    m.mat("skin", "flesh", ["#1a0c08", "#42221a", "#6c3c2c", "#8e5a42"], seed + 8, fine_paint=veins)


def head_of(m, bone, at, k, jaw="jaw"):
    """A long skull with more teeth than it needs. k: how big."""
    x, y, z = at
    m.tube([(x - 8 * k, y, z + 2 * k, 7 * k), (x, y, z + 3 * k, 8.6 * k), (x + 9 * k, y, z + 1.4 * k, 6.4 * k), (x + 19 * k, y, z - .4 * k, 4.4 * k), (x + 26 * k, y, z + .2 * k, 4.2 * k), (x + 30 * k, y, z - .6 * k, 1.6 * k)], bone, "scale", 11, flat=.72)
    m.bone(jaw, bone, (x - 3 * k, y, z - 3 * k))
    m.tube([(x - 5 * k, y, z - 4.4 * k, 5 * k), (x + 6 * k, y, z - 6 * k, 5 * k), (x + 18 * k, y, z - 5.6 * k, 3.4 * k), (x + 27 * k, y, z - 4.6 * k, 1.4 * k)], jaw, "dark", 9, flat=.5)
    m.tube([(x - 2 * k, y, z - 1.6 * k, 4.4 * k), (x + 12 * k, y, z - 2 * k, 3.6 * k), (x + 25 * k, y, z - 2 * k, 2 * k)], bone, "wet", 8, flat=.35); m.tube([(x - 1 * k, y, z - 3.6 * k, 4.2 * k), (x + 12 * k, y, z - 4.2 * k, 3.4 * k), (x + 22 * k, y, z - 4 * k, 1.6 * k)], jaw, "wet", 8, flat=.35)
    m.tube([(x + 2 * k, y, z - 3 * k, 1.8 * k), (x + 12 * k, y, z - 2.6 * k, 1.5 * k), (x + 21 * k, y, z - 1.6 * k, .3 * k)], jaw, "ember", 6, flat=.5)
    for s in (1, -1):
        for i in range(9):
            t = i / 8
            xx, w = x + (4 + 23 * t) * k, (6.0 - 3.0 * t) * k
            l = (3.6 if i % 3 else 6.2) * k * (1 - .25 * t)
            m.tube([(xx, y + s * w * .86, z - 1.6 * k, 1.0 * k), (xx + .8 * k, y + s * w * .92, z - 1.6 * k - l, .06)], bone, "tooth", 5)
            if i < 8:
                m.tube([(xx + 1.4 * k, y + s * w * .74, z - 4.2 * k, .9 * k), (xx + 2 * k, y + s * w * .8, z - 4.2 * k + l * .8, .06)], jaw, "tooth", 5)
        m.ball((x + 5.6 * k, y + s * 5.6 * k, z + 4.6 * k), 1.9 * k, bone, "eye", 6, 8)
        m.tube([(x - 3 * k, y + s * 5 * k, z + 7 * k, 2 * k), (x + 6 * k, y + s * 6 * k, z + 7.4 * k, 2 * k), (x + 12 * k, y + s * 3.4 * k, z + 5 * k, .8 * k)], bone, "dark", 7)
        m.tube([(x - 5 * k, y + s * 4.6 * k, z + 6 * k, 2.8 * k), (x - 15 * k, y + s * 9 * k, z + 10 * k, 2.2 * k), (x - 26 * k, y + s * 10 * k, z + 9 * k, 1.4 * k), (x - 35 * k, y + s * 7 * k, z + 14 * k, .1)], bone, "horn", 8)
        m.tube([(x - 4 * k, y + s * 6.4 * k, z + 1 * k, 2 * k), (x - 12 * k, y + s * 11 * k, z + .4 * k, 1.4 * k), (x - 19 * k, y + s * 13 * k, z + 3 * k, .1)], bone, "horn", 7)
        m.ball((x + 27 * k, y + s * 2.2 * k, z + 2.6 * k), 1.4 * k, bone, "dark", 5, 7)
        for i in range(4):
            m.tube([(x - (2 + i * 2) * k, y + s * 5 * k, z - 6 * k, 1.2 * k), (x - (6 + i * 3) * k, y + s * 7 * k, z - (9 + i) * k, .08)], jaw, "horn", 5)
    for i in range(5):
        m.tube([(x + (20 - i * 5) * k, y, z + (3.4 + i * 1.1) * k, 1.5 * k), (x + (17 - i * 5.4) * k, y, z + (6.6 + i * 1.8) * k, .08)], bone, "horn", 5)


def wing(m, side, y, shoulder, k, joints, trail):
    """joints: elbow, wrist, then the tips of four fingers. trail: where it joins the body, front to back.
    The skin between them bends with the bones it hangs from."""
    a, w, f = f"wing{side}", f"wrist{side}", f"tip{side}"
    mir = lambda p: np.array((p[0], y * p[1], p[2])) * k + (0, 0, 0)
    sh = np.array((shoulder[0], y * shoulder[1], shoulder[2])) * k
    el, wr, *tips = [mir(p) for p in joints]
    m.bone(a, "chest", sh); m.bone(w, a, el); m.bone(f, w, wr)
    m.tube([(*sh, 7 * k), (*((sh + el) / 2 + (0, 0, 2 * k)), 5.4 * k), (*el, 4.2 * k)], a, "scale", 9)
    m.tube([(*el, 4.4 * k), (*((el + wr) / 2), 3.4 * k), (*wr, 3.2 * k)], w, "scale", 9)
    m.tube([(*wr, 2.4 * k), (*(wr + mir((9, 1, 4))), 1.8 * k), (*(wr + mir((14, 1, -3))), .1)], w, "horn", 6)
    for t in tips:
        m.tube([(*wr, 2.4 * k), (*(wr * .5 + t * .5 + (0, 0, 2.4 * k)), 1.7 * k), (*t, .3)], f, "scale", 6)
    m.tube([(*tips[0], 1.4 * k), (*(tips[0] + mir((5, 5, -2))), .1)], f, "horn", 5)
    back = [mir(p) for p in trail]
    # strips: between fingers, then wrist to elbow to body
    def sheet(p0, p1, q0, q1, b, sag, edge):
        n, r = 7, 5
        vs, uv, bn = [], [], []
        for j in range(r + 1):
            for i in range(n + 1):
                u, v = i / n, j / r
                top, bot = p0 + (p1 - p0) * u, q0 + (q1 - q0) * u
                c = p0 * 0 + top * (1 - v) + bot * v
                scal = math.sin(v * math.pi) * math.sin(u * math.pi)
                c = c + (0, 0, -sag * k * scal)
                if edge:
                    c = c + (np.array(p0) - p1) * 0 + (top - bot) * (edge * u ** 3 * math.sin(v * math.pi))
                vs.append(c); uv.append((.03 + .94 * v, .03 + .94 * u)); bn.append(b(u, v))
        tr = []
        for j in range(r):
            for i in range(n):
                q = j * (n + 1) + i
                tr += [(q, q + 1, q + n + 1), (q + 1, q + n + 2, q + n + 1)]
        tr += [(a_, c, b_) for a_, b_, c in tr]
        m.add(vs, tr, uv, bn, "skin")

    def fan(p, q, inner, b, sag=5, bite=.16):
        """Skin between two spars that start at the same place."""
        n, r = 8, 6
        vs, uv, bn = [], [], []
        for i in range(n + 1):
            for j in range(r + 1):
                u, v = i / n, j / r
                e = u * (1 - bite * math.sin(v * math.pi) * u * u)
                c = inner + (p * (1 - v) + q * v - inner) * e
                vs.append(c - (0, 0, sag * k * math.sin(v * math.pi) * u)); uv.append((.03 + .94 * v, .03 + .94 * u)); bn.append(b(u, v))
        tr = []
        for i in range(n):
            for j in range(r):
                o = i * (r + 1) + j
                tr += [(o, o + 1, o + r + 1), (o + 1, o + r + 2, o + r + 1)]
        tr += [(a_, c, b_) for a_, b_, c in tr]
        m.add(vs, tr, uv, bn, "skin")
    for p, q in zip(tips, tips[1:]):
        fan(p, q, wr, lambda u, v: f)
    fan(tips[-1], back[1], wr, lambda u, v: f if v < .34 and u > .1 else (w if v < .7 else (a if v < .95 else "chest")), 7, .2)
    fan(back[1], back[0], el, lambda u, v: w if u < .12 else (a if u < .66 else "chest"), 4, .1)
    m.add([wr, el, back[1], (wr + el) / 2 + (0, 0, -1)], [(0, 1, 2), (0, 2, 1)], [(0, 0), (1, 0), (.5, 1), (.5, .1)], [w, w, "chest", w], "skin")


def drake(m, k, wyrm=False):
    """k: how big. The floor is at -24."""
    F = -24 / k
    Q = lambda *p: tuple(v * k for v in p)
    T = lambda x, y, z, r: (x * k, y * k, (z + F) * k, r * k)
    N = lambda x, y, z: np.array((x * k, y * k, (z + F) * k))
    m.bone("hips", "root", N(-20, 0, 46)); m.bone("chest", "hips", N(-6, 0, 48))
    m.tube([T(-40, 0, 44, 11), T(-24, 0, 46, 17), T(-6, 0, 47, 17), T(12, 0, 50, 19.5), T(28, 0, 55, 14), T(38, 0, 61, 9)], "chest", "scale", 15, flat=1.06)
    m.tube([T(-30, 0, 34, 9), T(-8, 0, 32, 12), T(12, 0, 33, 13.6), T(28, 0, 41, 10.4), T(38, 0, 51, 6.6)], "chest", "belly", 12, flat=.7)
    for i in range(5):                                      # what is burning in there shows between the plates
        m.tube([T(8 + i * 5, -11, 36 + i * 2.4, .6), T(10 + i * 5, 0, 24.4 + i * 3.4, 1.0), T(8 + i * 5, 11, 36 + i * 2.4, .6)], "chest", "ember", 5)
    seg = 5
    nk = [N(34, 0, 59), N(46, 0, 72), N(56, 0, 87), N(68, 0, 98), N(82, 0, 102), N(94, 0, 100)]
    for i in range(seg):
        m.bone(f"neck{i}", f"neck{i - 1}" if i else "chest", nk[i])
        r0, r1 = (10.6 - i * 1.0) * k, (10.6 - (i + 1) * 1.0) * k
        d = nk[i + 1] - nk[i]
        m.tube([(*(nk[i] - d * .12), r0), (*((nk[i] + nk[i + 1]) / 2), (r0 + r1) / 2 * 1.03), (*(nk[i + 1] + d * .05), r1)], f"neck{i}", "scale", 12)
        m.tube([(*(nk[i] + np.array((r0, 0, -r0)) * .45), r0 * .62), (*(nk[i + 1] + np.array((r1, 0, -r1)) * .45), r1 * .62)], f"neck{i}", "belly", 9)
        for j in range(2):
            c = nk[i] + d * (.25 + .5 * j) + np.array((-.62, 0, .78)) * r0 * .9
            m.tube([(*c, 1.9 * k), (*(c + np.array((-6, 0, 7 - i * .4)) * k), .08)], f"neck{i}", "horn", 5, flat=.5)
    m.bone("head", f"neck{seg - 1}", nk[-1])
    head_of(m, "head", nk[-1] + np.array((6, 0, 0)) * k, 1.12 * k)
    tl = 7
    tp = [N(-36, 0, 44), N(-56, 0, 38), N(-76, 0, 31), N(-96, 0, 24), N(-116, 0, 18), N(-136, 0, 15), N(-154, 0, 14), N(-172, 0, 14)]
    for i in range(tl):
        m.bone(f"tail{i}", f"tail{i - 1}" if i else "hips", tp[i])
        r0, r1 = (12 - i * 1.55) * k, (12 - (i + 1) * 1.55) * k
        m.tube([(*(tp[i] + (tp[i] - tp[i + 1]) * .14), r0), (*tp[i + 1], r1)], f"tail{i}", "scale", 11)
        for j in range(2):
            c = tp[i] + (tp[i + 1] - tp[i]) * (.25 + .5 * j) + (0, 0, r0 * .88)
            m.tube([(*c, 1.7 * k), (*(c + np.array((-6, 0, 6 - i * .5)) * k), .08)], f"tail{i}", "horn", 5, flat=.5)
    e = tp[-1]
    for s in (1, -1):
        m.tube([(*e, 2.4 * k), (*(e + np.array((-10, s * 9, 3)) * k), 1.6 * k), (*(e + np.array((-22, s * 12, 2)) * k), .1)], f"tail{tl - 1}", "horn", 6)
    m.tube([(*e, 2.6 * k), (*(e + np.array((-26, 0, 1)) * k), .1)], f"tail{tl - 1}", "horn", 6)
    for i in range(8):
        x = 26 - i * 8.4
        m.tube([T(x, 0, 66 - abs(i - 2) * 1.6, 2.6), T(x - 8, 0, 78 - abs(i - 2) * 1.8, .08)], "chest", "horn", 5, flat=.5)
    for sd, y in (("l", 1), ("r", -1)):
        hp, kn, an, ft = N(-24, y * 14, 44), N(-14, y * 21, 26), N(-30, y * 22, 12), N(-22, y * 22, 2)
        m.bone("leg" + sd, "hips", hp); m.bone("shin" + sd, "leg" + sd, kn); m.bone("foot" + sd, "shin" + sd, an)
        m.tube([(*hp, 12 * k), (*((hp + kn) / 2), 10 * k), (*kn, 6 * k)], "leg" + sd, "scale", 11); m.tube([(*kn, 6 * k), (*((kn + an) / 2), 5 * k), (*an, 3.8 * k)], "shin" + sd, "scale", 9); m.tube([(*an, 4 * k), (*ft, 4.4 * k)], "foot" + sd, "dark", 8)
        fs, fe, fw = N(20, y * 12, 44), N(18, y * 20, 26), N(28, y * 20, 6)
        m.bone("arm" + sd, "chest", fs); m.bone("fore" + sd, "arm" + sd, fe)
        m.tube([(*fs, 8 * k), (*((fs + fe) / 2), 6.6 * k), (*fe, 4.6 * k)], "arm" + sd, "scale", 10); m.tube([(*fe, 4.8 * k), (*((fe + fw) / 2), 4.2 * k), (*fw, 3.4 * k)], "fore" + sd, "scale", 9)
        for b, c, l in (("foot" + sd, ft, 1.0), ("fore" + sd, fw - (0, 0, 3 * k), .82)):
            for j in range(4):
                a = (j - 1.5) * .5 if j < 3 else math.pi
                dx, dy = math.cos(a), math.sin(a)
                m.tube([(*c, 2.6 * k * l), (*(c + np.array((9 * dx, 9 * dy, .6)) * k * l), 2.2 * k * l), (*(c + np.array((13 * dx, 13 * dy, 0)) * k * l), 1.6 * k * l)], b, "dark", 6)
                m.tube([(*(c + np.array((12 * dx, 12 * dy, 1)) * k * l), 1.7 * k * l), (*(c + np.array((20 * dx, 20 * dy, -1.6)) * k * l), .08)], b, "horn", 5)
        zz = lambda p: (p[0], p[1], p[2] + F)
        wing(m, sd, y, (10, 11, 64 + F), k, [zz(p) for p in ((-4, 44, 84), (22, 84, 82), (2, 168, 70), (-34, 156, 60), (-62, 128, 52), (-76, 92, 48))], [zz(p) for p in ((0, 12, 60), (-34, 12, 50))])


FOLD = dict(l=((-52, 0, 62), (0, 0, -128), (0, 0, 112)), r=((52, 0, -62), (0, 0, 128), (0, 0, -112)))


def wings(f, up=0.0, fold=0.0, sweep=0.0, wrist=0.0):
    """up: degrees raised. fold: 0 spread, 1 put away."""
    for sd, y in (("l", 1), ("r", -1)):
        a, w, t = FOLD[sd]
        f["wing" + sd] = (y * up * (1 - fold) + a[0] * fold, a[1] * fold, a[2] * fold - y * sweep * (1 - fold))
        f["wrist" + sd] = (y * wrist * (1 - fold), 0, w[2] * fold)
        f["tip" + sd] = (y * wrist * .7 * (1 - fold), 0, t[2] * fold)
    return f


def necks(f, pitch=0.0, yaw=0.0, wave=0.0, t=0.0, head=0.0, jaw=0.0):
    for i in range(5):
        f[f"neck{i}"] = (0, pitch / 5 + wave * W(t, 1, -i * .12), yaw / 5)
    f["head"] = (0, head, yaw * .15); f["jaw"] = (0, jaw, 0)
    return f


def tails(f, yaw=0.0, t=0.0, lift=0.0, sway=5.0):
    for i in range(7):
        f[f"tail{i}"] = (0, lift / 7 + 1.5 * W(t, 1, -i * .1), yaw / 7 + sway * W(t, 1, .2 - i * .12))
    return f


def steps(f, t, k):
    f.update(legl=(0, -22 * k * W(t), 0), legr=(0, 22 * k * W(t), 0), shinl=(0, 14 * k * max(0, W(t, 1, .25)), 0), shinr=(0, 14 * k * max(0, W(t, 1, .75)), 0), footl=(0, 8 * k * W(t), 0), footr=(0, -8 * k * W(t), 0),
             arml=(0, 22 * k * W(t), 0), armr=(0, -22 * k * W(t), 0), forel=(0, -20 * k * max(0, W(t, 1, .75)), 0), forer=(0, -20 * k * max(0, W(t, 1, .25)), 0))
    return f


TUCK = dict(legl=(0, 62, 0), legr=(0, 62, 0), shinl=(0, 30, 0), shinr=(0, 30, 0), footl=(0, 40, 0), footr=(0, 40, 0), arml=(0, 58, 0), armr=(0, 58, 0), forel=(0, -70, 0), forer=(0, -70, 0))


@model
def qdc_dragon(m):
    """It came from somewhere else, and it was somebody's. Frames: 0-7 standing, 8-15 walking, 16-27 fire
    (drawing breath to 20), 28-35 a bite, 36-45 roaring, 46-55 the tail, 56-67 flying, 68-79 flying and
    burning, 80-85 coming down, 86-89 hurt, 90-103 dying, 104-109 taking off, 110-117 stamping."""
    k = 1.6
    dragonmats(m, 371)
    drake(m, k)
    # A collar, and what is left of the straps. It outgrew them, and nobody came to let them out.
    m.mat("iron", "worn", ["#0b0807", "#241a14", "#46362a", "#6b5644", "#8d7a64"], 390); m.mat("strap", "cloth", ["#0d0705", "#2c1a10", "#4c3220"], 391); m.mat("gold", "metal", ["#3a2008", "#7a4a10", "#b57f22", "#e2b548", "#fbe8a0"], 392)
    c = np.array((39 * k, 0, (65 - 15) * k))
    for z, r in ((-3, 2.4), (0, 3.2), (3, 2.4)):
        m.tube([(c[0] + (z * .7 + 9 * math.cos(a) * .7) * k, 12 * math.sin(a) * k, c[2] + (z * .8 - 9.4 * math.cos(a) * .72) * k, r * k * .6) for a in np.linspace(0, math.tau, 17)], "neck0", "iron", 5, smooth=False)
    for sd, y in (("l", 1), ("r", -1)):
        m.tube([(-31 * k, y * 22 * k, (13 - 15) * k, 5.8 * k), (-28 * k, y * 22 * k, (8 - 15) * k, 6.0 * k)], "foot" + sd, "iron", 10)
        for j in range(5):
            m.tube([(-36 * k - j * 9, y * 22 * k, (9 - 15) * k - j * 3.4, 1.3), (-42 * k - j * 9, y * 22 * k + (2 if j % 2 else -2), (8 - 15) * k - j * 3.6, 1.6)], "foot" + sd, "strap", 5)
        m.ball((-68 * k, y * 22 * k, -22), (4, 4, 1.4), "foot" + sd, "gold", 5, 9)
    fold = lambda t: .9 + .03 * W(t)
    m.anim("stand", 8, lambda t: steps(tails(necks(wings(dict(chest=(0, 1.4 * W(t), 0), hips=(0, 0, 0, 0, 0, 1.5 * W(t))), 14, fold(t)), 12, 8 * W(t), 2, t, 12 + 4 * W(t, 1, .2), 8 + 5 * W(t)), 0, t, 0, 4), t, 0))
    m.anim("walk", 8, lambda t: steps(tails(necks(wings(dict(chest=(2 * W(t), 2, 4 * W(t)), hips=(0, 0, 0, 0, 0, 3 * abs(W(t)))), 10, .86), 22, 6 * W(t), 3, t, 10, 14), 0, t, 0, 7), t, 1))

    def fire(t):
        d = min(1, t / .36); b = min(1, max(0, t - .36) * 6)
        sweep = 34 * math.cos(max(0, t - .36) / .64 * math.pi)
        return steps(tails(necks(wings(dict(chest=(0, -16 * d + 20 * b, 0)), 30 * d, .8 - .5 * d), -44 * d + (92 * b), sweep * b, 0, t, -16 * d + 12 * b, 8 + 40 * b), 0, t, 10, 5), 0, 0)
    m.anim("fire", 12, fire)
    m.anim("bite", 8, lambda t: steps(tails(necks(wings(dict(root=(0, 0, 0, 16 * k * S(t), 0, 0), chest=(0, 12 * S(t), 0)), 16, .8), (-40 * min(1, t * 3) if t < .4 else -40 + 120 * min(1, (t - .4) * 5)) * (1 if t < .75 else (1 - t) * 4), 0, 0, t, 6, 44 if t < .55 else 4), 0, t), 0, 0))
    m.anim("roar", 10, lambda t: steps(tails(necks(wings(dict(chest=(0, -26 * S(t), 0), hips=(0, -8 * S(t), 0)), 30 * S(t) + 5 * W(t, 4), .9 - .9 * min(1, 3 * S(t))), -30 * S(t), 14 * W(t, 2) * S(t), 0, t, -22 * S(t), 48 * S(t)), 0, t, 24 * S(t)), 0, 0))
    m.anim("tail", 10, lambda t: steps(tails(necks(wings(dict(hips=(0, 0, 70 * math.sin(min(1, t * 1.25) * math.tau)), chest=(0, 4, 0)), 20, .7), 20, -50 * W(t), 0, t, 6, 20), 110 * math.sin(min(1, t * 1.25) * math.tau - .5), t, 0, 0), t, .6))
    beat = lambda t: 34 * W(t) + 8
    def fly(t, burn):
        f = dict(TUCK, root=(0, 0, 0, 0, 0, -13 * k * W(t, 1, .02)), chest=(0, -4 + 5 * W(t, 1, .3), 0))
        return tails(necks(wings(f, beat(t), 0, 10 * W(t, 1, .25), 22 * W(t, 1, -.17)), 58 if burn else 40, 0, 2, t, 24 if burn else 12, 46 if burn else 10), 0, t, 16, 4)
    m.anim("fly", 12, lambda t: fly(t, False)); m.anim("flame", 12, lambda t: fly(t, True))

    def land(t, k2):                                        # t: 0 up there, 1 down here
        f = {b: tuple(v * (1 - t) for v in a) for b, a in TUCK.items()}
        f.update(chest=(0, -30 * S(t), 0), root=(0, -10 * S(t), 0))
        return tails(necks(wings(f, 40 * (1 - t) + 26 * W(t * 1.5), max(0, t - .5) * 1.8, 0, 14), 30 * (1 - t) + 12 * t, 0, 0, t, 10, 30 * S(t)), 0, t, 14 * (1 - t))
    m.anim("land", 6, lambda t: land(t, 1))
    m.anim("pain", 4, lambda t: steps(tails(necks(wings(dict(chest=(14 * S(t), -10 * S(t), 10 * S(t))), 40 * S(t), .85 - .4 * S(t)), -20 * S(t), 60 * S(t), 0, t, -30 * S(t), 44 * S(t)), 30 * S(t), t), 0, 0))

    def die(t):
        t = min(1, t * 14 / 13)
        d = min(1, max(0, t - .3) / .7); up = S(min(1, t / .5))
        f = dict(root=(0, 0, 0, 0, 0, 0), hips=(16 * d, -14 * up, 0, 0, 0, -30 * k * d * d), chest=(12 * d, -26 * up + 6 * d, 8 * d), legl=(60 * d, -24 * d, 0), legr=(-34 * d, 40 * d, 0), shinl=(0, 44 * d, 0), shinr=(0, 30 * d, 0), arml=(56 * d, -20 * d, 0), armr=(-40 * d, 40 * d, 0), forel=(0, -30 * d, 0), forer=(0, 40 * d, 0))
        return tails(necks(wings(f, 40 * up - 14 * d, .9 * (1 - up) * (1 - d), 10 * d, -14 * d), -60 * up + 88 * d, 40 * d, 0, t, -30 * up + 10 * d, 50 * up + 26 * d), 40 * d, t, -6 * d, 6 * (1 - d))
    m.anim("death", 14, die)
    m.anim("rise", 6, lambda t: land(1 - t, 1))
    m.anim("stamp", 8, lambda t: steps(tails(necks(wings(dict(chest=(0, -30 * min(1, t * 2.4) + (34 * min(1, (t - .55) * 7) if t > .55 else 0), 0), hips=(0, -10 * S(t), 0)), 34 * S(t), .8 - .6 * S(t)), 10, 0, 0, t, 10, 24), 0, t), 0, 0) | dict(arml=(0, -50 * S(t), 0), armr=(0, -50 * S(t), 0)))


@model
def qdc_wyrmling(m):
    """Hatched up there this autumn. It can't fly yet. It can do the other thing."""
    k = .44
    m.fine = .8
    dragonmats(m, 401)
    drake(m, k)
    hop = lambda t: max(0, W(t))
    monster_anims(m,
        lambda t: steps(tails(necks(wings({}, 10 + 6 * W(t), .8), 6, 16 * W(t), 3, t, 8, 10 + 6 * W(t)), 0, t, 6, 8), t, 0),
        lambda t: steps(tails(necks(wings(dict(root=(0, 0, 0, 0, 0, 5 * hop(t)), chest=(4 * W(t), 0, 5 * W(t))), 30 + 26 * W(t, 2), .35), 18, 0, 3, t, 6, 20), 0, t, 10, 9), t, 1.4),
        lambda t: steps(tails(necks(wings(dict(chest=(0, -14 * S(t), 0)), 40 * S(t), .7 - .6 * S(t)), -50 * min(1, t * 2.6) + (90 * min(1, (t - .4) * 6) if t > .4 else 0), 0, 0, t, 4, 10 + 36 * min(1, t * 2)), 0, t, 10), 0, 0),
        lambda t: steps(tails(necks(wings(dict(chest=(16 * S(t), -12 * S(t), 0)), 40 * S(t), .7), -20 * S(t), 50 * S(t), 0, t, -20, 40), 20, t), 0, 0),
        lambda t: steps(tails(necks(wings(dict(root=(150 * min(1, t * 1.4), 0, 0, 0, 0, 16 * S(t) - 6 * t)), 30 * (1 - t) + 10, .3), 20 * t, 40 * t, 0, t, 0, 30 * t), 30 * t, t, 0, 4 * (1 - t)), t, 1 - t))


if __name__ == "__main__":
    mm.main()
