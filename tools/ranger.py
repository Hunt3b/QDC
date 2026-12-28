"""The heroes as the original Quake ranger with things done to him.

tools/make_heroes.py calls build() to write, for each class, into qdc/heroes:

    qdc_<class>.rig     chest and arms: our gear, the bones and every frame of
    qdc_<class>_l.rig   legs            movement, with a gap where he goes
    qdc_<class>_a.rig   forearms, for first person
    <class>.tint        what has happened to his skin

plus the gear's own picture. src/csqc/ranger.qc fills the gaps on the player's
machine from the player's own copy of Quake. Nothing of id's is in the files.
"""
import json
import math
import os
import struct

import numpy as np

import mdl
import make_models as mm
from mdl import CELL, Model, hexc, noise, rot

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "qdc", "heroes")
RIG = json.load(open(os.path.join(HERE, "ranger.json")))
REST = {k: np.array(v) for k, v in RIG["rest"].items()}
BONES = [("hips", "root"), ("chest", "hips"), ("head", "chest"), ("arml", "chest"), ("forel", "arml"), ("armr", "chest"), ("forer", "armr"),
         ("legl", "hips"), ("shinl", "legl"), ("legr", "hips"), ("shinr", "legr")]
LOW = ("root", "hips", "legl", "shinl", "legr", "shinr")
SKW, SKH = RIG["check"][0], RIG["check"][1]


def skeleton(m):
    for b, up in BONES:
        m.bone(b, up, REST[b])
    m.hands = {s: REST["hand" + s] for s in "lr"}


# ---------------------------------------------------------------------------
# What they wear on top. He stands with his feet at -24, hips at 3, shoulders
# at (0, 6, 20), arms straight down (elbow 12.4, fist 1), top of the helmet 32.
# The chest is 5 deep each way and 9 wide; his own shoulder guards reach 12.
# ---------------------------------------------------------------------------
def kit(m, seed):
    from make_heroes import BONE, grime
    m.mat("steel", "worn", ["#0e0d0c", "#262420", "#403d36", "#5c574c", "#787264"], seed + 6, paint=grime(seed + 6, .3))
    m.mat("wrap", "cloth", ["#1e1810", "#463a28", "#6a5a40", "#887656"], seed + 7, paint=grime(seed + 7, 0, .25))
    m.mat("bone", "plain", BONE, seed + 8, paint=grime(seed + 8, 0, .08))
    m.mat("belt", "cloth", ["#120c07", "#2c1f12", "#46321d", "#5e4629"], seed + 5)


def guard(m, side, mat, size=1.0, rim="belt"):
    """Bent plates over the shoulder he has one on already."""
    y = 1 if side == "l" else -1
    for up, out, r in ((23.6, 7.6, 3.8), (21.0, 10.2, 4.2), (18.0, 11.4, 4.0)):
        m.tube([(-3.6 * size, y * out, up - .6, r * size * .8), (0, y * (out + .5), up, r * size), (3.8 * size, y * out, up - .6, r * size * .8)],
               "arm" + side, mat, 7, flat=.5, up=(0, y * .6, 1))
    m.tube([(5.4, y * 5.4, 20.5, .8), (3.4, y * 6.2, 25.2, .8), (-3.0, y * 6.2, 25.0, .8), (-5.0, y * 5.4, 20.5, .8)], "chest", rim, 5)


def bedroll(m):
    m.tube([(-7.4, -6.0, 21.0, 2.4), (-7.4, 6.0, 21.0, 2.4)], "chest", "wrap", 8)
    for y in (-3, 3):
        m.tube([(-7.4, y - .5, 21.0, 2.7), (-7.4, y + .5, 21.0, 2.7)], "chest", "belt", 8)
    m.box((-9.0, -4.0, 11.5), (-4.6, 4.0, 18.6), "chest", "belt", taper=.88)
    m.box((-9.5, -1.0, 13.0), (-8.6, 1.0, 16), "chest", "steel")


def g_warden(m):
    """Heavy trooper. Carries the back plate of something enormous. It isn't quite dead."""
    from make_heroes import eye, eyes, grime
    kit(m, 201)
    m.mat("mark", "worn", ["#0e1012", "#23282c", "#3a4248", "#525c62", "#6c767a"], 202, paint=grime(202, .4, .12))
    m.mat("shell", "bark", ["#100c0a", "#2c231d", "#4a3d31", "#6c5b48", "#8a785e"], 212, paint=grime(212, 0, .10))
    m.mat("meat", "muscle", ["#180606", "#3c1210", "#5e211a", "#7c3a2a"], 213)
    m.mat("banner", "cloth", ["#0b0d12", "#1b212c", "#2c3542", "#434e5c"], 216, paint=grime(216, 0, .12))
    eyes(m, 217)
    m.tube([(5.6, 0, 30.4, .9), (1.6, 0, 33.4, 1.2), (-2.6, 0, 31.0, .9)], "head", "steel", 5)               # a ridge welded to the helmet
    for y in (1, -1):                                                                                      # and guards for the jaw
        m.tube([(1.6, y * 4.6, 28.4, 1.4), (3.4, y * 4.5, 25.2, 1.5), (5.4, y * 3.0, 22.8, .8)], "head", "mark", 6, flat=.45, up=(0, 1, 0))
    bedroll(m)
    guard(m, "r", "mark", 1.2)
    # the shield: shell, ribs and all, strapped over the other shoulder
    y0 = 13.4
    m.ball((0, y0, 19.4), (8.6, 3.2, 9.8), "chest", "shell", 8, 12, lumps=.10)
    for k in range(5):
        z = 12.4 + k * 3.5
        w = 8.2 * math.sqrt(max(.08, 1 - ((z - 19.4) / 9.6) ** 2))
        m.tube([(-w, y0 + .6, z, .5), (-w * .4, y0 + 3.0, z + .8, 1.0), (w * .4, y0 + 3.0, z + .8, 1.0), (w, y0 + .6, z, .5)], "chest", "shell", 5)
    for x, z, l in ((-6.4, 26.0, 4.4), (-1.4, 29.0, 5.4), (4.4, 27.4, 4.6), (7.6, 21.8, 3.6), (-8.0, 19.6, 3.4)):
        m.tube([(x * .85, y0 + .4, z - 1.4, 1.3), (x * 1.15, y0 + 1.6, z + l * .55, .8), (x * 1.2, y0 + 3.4, z + l, .08)], "chest", "bone", 5)
    m.ball((.4, y0 + 2.8, 20.4), (3.6, 1.6, 2.6), "chest", "meat", 5, 9)
    eye(m, (.4, y0 + 3.6, 20.4), 1.9, (.25, 1, .55), "chest")
    m.tube([(5.0, 11.4, 17.5, .9), (7.2, 5, 16, .9), (6.4, -5.6, 11, .9)], "chest", "belt", 5)
    for y, z in ((4.0, 15.4), (1.6, 14.4), (-.8, 13.4)):
        m.tube([(7.8, y, z, .8), (8.6, y, z - 3.6, .05)], "chest", "bone", 5)
    m.box((5.2, -2.6, -8), (5.8, 2.8, 5.5), "hips", "banner", taper=1.0)
    m.box((-6.6, -4.0, -10), (-6.0, 4.0, 5.5), "hips", "banner", taper=1.0)
    m.tube([(.2, -6.6, 11.0, 3.3), (.4, -6.6, 5.0, 2.9)], "forer", "mark", 7)
    m.tube([(.2, 6.6, 11.0, 3.3), (.4, 6.6, 5.0, 2.9)], "forel", "shell", 7)


def g_hexblade(m):
    """Shock trooper. The right arm has been touched by something, and it is spreading."""
    from make_heroes import eye, eyes, feeler, grime
    kit(m, 221)
    m.mat("meat", "muscle", ["#160606", "#38120e", "#58241a", "#7a4030"], 234)
    m.mat("hide", "flesh", ["#1a0a0a", "#40201c", "#643a30", "#80564a"], 235, paint=grime(235, 0, .2))
    m.mat("rag", "cloth", ["#120706", "#281210", "#3e1e18", "#543026"], 236, paint=grime(236))
    m.mat("chain", "worn", ["#0e0d0c", "#2a2825", "#48443e", "#66605a"], 237)
    m.mat("scar", "plain", ["#7a1804", "#c03c0c", "#ff8030"], 238, glow=("#ff7020", 9))
    eyes(m, 239, ("#6a2008", "#b8480c", "#f08020"))
    # it has reached the helmet
    m.ball((-1.2, -2.6, 28.6), (3.7, 2.7, 3.9), "head", "hide", 6, 9, lumps=.14)
    m.tube([(-2.0, -3.6, 28, 2.0), (-2.6, -5.6, 24.4, 2.4)], "head", "meat", 6)
    for p, q in (((.4, -3.4, 31.4), (-1.0, -6.0, 36.0)), ((-2.6, -2.4, 31.0), (-6.2, -4.4, 34.4))):
        m.tube([(*p, 1.1), ((p[0] + q[0]) / 2, (p[1] + q[1]) / 2 - .6, (p[2] + q[2]) / 2, .7), (*q, .05)], "head", "bone", 5)
    m.tube([(-2.6, .6, 23.6, 1.6), (-6.4, 2.4, 20.6, 1.3), (-8.6, 2.0, 14.8, .3)], "chest", "rag", 5, flat=.4, up=(1, 0, 0))
    # the arm: skin gone, half again as big, with a row of spines and an eye that opened in it
    m.ball((.2, -9.4, 19.8), (5.4, 4.6, 5.2), "armr", "meat", 7, 10, lumps=.12)
    m.tube([(.2, -7.6, 19, 4.4), (.2, -6.4, 11.4, 3.7)], "armr", "meat", 8)
    m.tube([(.2, -6.4, 13.2, 3.6), (.2, -6.6, 9.0, 4.3), (.4, -6.4, 2.6, 3.0)], "forer", "meat", 8)
    for z, l in ((11.6, 4.6), (8.8, 5.2), (6.0, 3.8)):
        m.tube([(-2.2, -8.8, z, 1.1), (-5.0, -11.0, z + l * .4, .6), (-6.0, -11.4, z + l, .05)], "forer", "bone", 5)
    for x, y, z, l in ((-3.0, -11.0, 22.4, 4.6), (.4, -12.2, 23.4, 6.4), (3.2, -11.0, 22.2, 4.0)):
        m.tube([(x, y, z, 1.2), (x * 1.5, y - 2.8, z + l * .55, .8), (x * 1.7, y - 2.6, z + l, .05)], "armr", "bone", 5)
    eye(m, (4.0, -10.6, 20.8), 1.6, (1, -.4, .5), "armr", "hide")
    for pts in (((2, -6.4, 23.6), (5.6, -4.4, 21.4), (7.0, -1.2, 18.6), (7.2, 2.0, 15.0)), ((4, -7.4, 19), (6.8, -5.0, 15.6), (6.8, -3.0, 11.6)),
                ((-3, -6.6, 23.4), (-5.6, -4.0, 21), (-6.6, .8, 16.6))):
        feeler(m, pts, 1.2, "chest", "meat", 5)              # roots of it, across the vest
    for z in (10.4, 7.4):
        m.tube([(3.9, -7.6, z + 1, .35), (4.7, -6.6, z - .4, .45), (4.0, -5.0, z - 1.6, .3)], "forer", "scar", 4)
    m.tube([(5.4, 6.6, 22.0, .75), (7.6, 1.6, 15.6, .75), (6.2, -4.6, 9.6, .75)], "chest", "chain", 5)
    m.tube([(.2, 6.5, 10.0, 3.0), (.2, 6.5, 8.6, 3.0)], "forel", "chain", 7)
    for y in (-3, 3):                                        # what is left of a coat
        m.tube([(-4.6, y, 5.4, 3.0), (-6.4, y * 1.3, -3, 3.0), (-7.0, y * 1.4, -9.5, 1.6)], "hips", "rag", 6, flat=.3, up=(1, 0, 0))
    m.ball((5.4, 5.0, 2.0), (1.9, 1.7, 2.2), "hips", "bone", 5, 7)


def g_voidcaller(m):
    """Signals officer. Answered something on the set. The set is gone; the answer stayed."""
    from make_heroes import cut, eye, eyes, feeler, grime
    kit(m, 241)
    m.mat("robe", "cloth", ["#08060c", "#181222", "#2a2038", "#40324f", "#584868"], 252, paint=grime(252, 0, .05))
    m.mat("feeler", "flesh", ["#120c16", "#2e2234", "#4c3a50", "#6a566a", "#86727e"], 253)
    m.mat("rune", "plain", ["#4a1c80", "#7a40c0", "#b080f0"], 255, glow=("#a060f0", 9))
    m.mat("paper", "plain", ["#3e341f", "#6c5c3a", "#94825a", "#b0a078"], 256, paint=grime(256, 0, .12))
    eyes(m, 258, ("#5a2a90", "#9050d8", "#d0a0ff"), glow=("#b070ff", 9))
    # his own face, but the eyes aren't his any more, and what hangs under them isn't a beard
    for y in (1.35, -1.35):
        m.ball((5.9, y, 27.5), (.5, .7, .5), "head", "rune", 4, 6)
    for i, (y, l) in enumerate(((-2.6, 6), (-1.3, 9), (0, 7.5), (1.3, 10), (2.6, 6.5))):
        feeler(m, [(4.6, y * .8, 24.6), (6.8, y, 23.6), (7.6 + .5 * (i % 2), y * 1.3, 23 - l * .5), (7.2 + 1.2 * (i % 2), y * 1.6, 23 - l)], 1.05, "head")
    m.ball((.4, 0, 28.0), (6.4, 5.8, 6.6), "head", "robe", 8, 12)
    cut(m, lambda x, y, z: x < 3.0 or z > 31.8)
    m.tube([(-4.0, 0, 30.8, 3.6), (-7.8, 0, 29.0, 2.0), (-10.4, 0, 25.0, .3)], "head", "robe", 7)
    # it came up through the back
    m.ball((-6.0, 0, 18.2), (3.8, 5.0, 5.0), "chest", "feeler", 6, 10, lumps=.16)
    for y, h, s in ((-4.4, 32, -1), (3.2, 37, 1), (5.6, 28, 1), (-1.6, 27, -1)):
        feeler(m, [(-6.4, y * .7, 18.6), (-10.6, y * 1.3, 21.2), (-12.4, y * 1.9, h * .5 + 13), (-11.0, y * 2.5, h - 1.5), (-8.0, y * 2.7, h + .6), (-6.6, y * 2.3 - s, h - 1.4)], 1.9, "chest", n=7)
    eye(m, (-9.4, -1.6, 19.6), 1.8, (-1, -.3, .7), "chest", "feeler")
    m.tube([(.4, 0, 21.2, 7.4), (.6, 0, 25.0, 5.2)], "chest", "robe", 11, flat=.86, up=(1, 0, 0), cap=(False, False))
    for s, y in (("l", 1), ("r", -1)):                       # torn sleeves
        m.tube([(.2, y * 6.4, 10.6, 3.2), (.3, y * 6.5, 6.4, 3.9), (.2, y * 6.5, 4.2, 4.2)], "fore" + s, "robe", 8, cap=(False, False))
    feeler(m, [(1.6, 6.8, 6), (3.8, 8.6, 3.0), (1.4, 9.6, -.6), (3.2, 8.8, -4)], 1.0, "forel")
    # the coat: open down the front, so the legs are still a soldier's
    for a0, a1 in ((62, 298),):
        rows = []
        for z, r in ((6.4, 6.2), (-2, 7.4), (-10, 8.6), (-16.5, 9.4)):
            ring = [(r * .9 * math.cos(math.radians(a)), r * math.sin(math.radians(a)), z + (1.6 * ((k * 7) % 3) if z < -12 else 0))
                    for k, a in enumerate(np.linspace(a0, a1, 13))]
            back = [(p[0] * .93, p[1] * .93, p[2]) for p in ring[::-1]]
            rows.append((ring + back)[::-1])
        m._grid(rows, "hips", "robe", cap=(False, False))
    m.box((-3, 5.4, -1), (2.4, 7.8, 6), "hips", "belt")
    m.box((-2.7, 5.9, -.8), (2.7, 7.4, 5.8), "hips", "paper")
    m.box((5.9, 1.4, 14), (7.4, 3.2, 18.4), "chest", "paper")


def g_stalker(m):
    """Recon. Wears the head of the last thing that hunted him."""
    from make_heroes import cut, eyes, grime
    kit(m, 261)
    m.mat("pelt", "bark", ["#0e0d08", "#262416", "#403e26", "#5c5838", "#746e4c"], 272, paint=grime(272, 0, .06))
    m.mat("hide", "flesh", ["#0e0c08", "#231f15", "#3a3426", "#504836", "#665c44"], 273, paint=grime(273, 0, .08))
    m.mat("green", "cloth", ["#0a0d07", "#1e2613", "#343f20", "#4c5a30"], 274, paint=grime(274))
    m.mat("glow", "plain", ["#2c8098", "#70c0d0"], 275, glow=("#70b8d0", 9))
    eyes(m, 276, ("#1c5030", "#3c9858", "#90e0a0"), glow=("#60d080", 9))
    m.tube([(5.2, -1.6, 27.4, 1.4), (7.4, -1.6, 27.4, 1.3)], "head", "steel", 7)                               # one good lens
    m.tube([(7.2, -1.6, 27.4, .95), (7.7, -1.6, 27.4, .85)], "head", "eye", 7)
    m.tube([(1.4, 0, 22.6, 5.0), (1.8, 0, 24.6, 4.8)], "head", "green", 10, flat=.95, up=(0, 1, 0), cap=(False, False))
    # the hood: a skull and hide, upper jaw over the brow, teeth still in
    m.ball((.2, 0, 29.0), (6.2, 5.8, 5.8), "head", "hide", 8, 12, lumps=.05)
    cut(m, lambda x, y, z: x < 1.6 or z > 31.4)
    m.tube([(2.2, 0, 33.2, 4.2), (6.2, 0, 33.2, 3.6), (9.8, 0, 32.4, 2.4)], "head", "hide", 8, flat=.55, up=(0, 0, 1))
    for i in range(9):
        a = math.radians(-72 + 18 * i)
        x, y = 3.4 + 6.0 * math.cos(a), 4.2 * math.sin(a)
        m.tube([(x, y, 32.2, .7), (x + .4, y * 1.05, 29.6 + .6 * (i % 2), .05)], "head", "bone", 4)
    for y in (1, -1):
        m.ball((5.4, y * 2.9, 34.4), (1.0, 1.0, .9), "head", "pupil", 4, 6)
        m.tube([(-.4, y * 4.0, 32.8, 1.5), (-3.8, y * 6.8, 35.2, 1.1), (-7.8, y * 7.0, 34.8, .6), (-10.4, y * 5.6, 33.2, .05)], "head", "bone", 6)
    m.tube([(-3.2, 0, 29.4, 4.4), (-5.2, 0, 25.6, 5.0), (-6.6, 0, 18, 5.2), (-7.6, 0, 9.6, 1.2)], "chest", "hide", 9, flat=.36, up=(1, 0, 0))
    for k in range(6):
        z = 28 - k * 3.2
        m.tube([(-6.4 - k * .4, 0, z, 1.0), (-9.8 - k * .2, 0, z + 1.2 - k * .3, .06)], "chest", "bone", 5)
    rng = np.random.default_rng(9)
    for i in range(16):                                      # strips of cloth and hair round the shoulders, not over the vest
        a = rng.uniform(1.0, math.tau - 1.0)
        x, y, z = math.cos(a) * 5.6, math.sin(a) * 9.4, rng.uniform(19, 24)
        k = 1.0 + (25 - z) * .03
        m.tube([(x * .7, y * .7, z + 1.4, 1.2), (x * k, y * k, z - 1.5, 1.1), (x * k * 1.06, y * k * 1.06, z - rng.uniform(4, 8), .2)], "chest", ("pelt", "green", "hide")[i % 3], 4)
    m.tube([(5.4, 6.4, 22.6, .95), (7.6, 0, 15.6, .95), (6.0, -5.0, 9.4, .95)], "chest", "belt", 5)
    for k in range(5):
        t = (k + .5) / 5
        x, y, z = 7.0 + 1.1 * math.sin(t * math.pi), 5.6 - 10.0 * t, 21.8 - 11.8 * t
        m.tube([(x, y, z - 1.5, .5), (x + .3, y, z + 1.6, .5)], "chest", "steel", 5)
        m.ball((x + .3, y, z + 1.9), .55, "chest", "glow", 4, 5)
    m.box((-2, -7.6, -6), (2.4, -5.2, 2), "legr", "belt")
    m.tube([(.2, 6.5, 11.0, 3.1), (.3, 6.5, 6.4, 2.9)], "forel", "hide", 7)
    for z in (9.8, 7.4):
        m.tube([(-1.2, 8.8, z, .8), (-3.8, 10.4, z + 1.6, .05)], "forel", "bone", 5)
    m.tube([(.2, -3.6, -11.0, 3.6), (.2, -3.6, -16.0, 3.2)], "shinr", "hide", 7)


def g_wanderer(m):
    """Before the shrines: only himself, and what he could carry."""
    kit(m, 281)
    bedroll(m)
    m.tube([(5.4, 6.4, 22.6, .85), (7.4, 0, 15.6, .85), (6.0, -5.0, 9.4, .85)], "chest", "belt", 5)
    m.tube([(.2, 6.5, 9.6, 2.9), (.2, 6.5, 6.6, 2.8)], "forel", "wrap", 7)


GEAR = {"warden": g_warden, "hexblade": g_hexblade, "voidcaller": g_voidcaller, "stalker": g_stalker, "wanderer": g_wanderer}


# ---------------------------------------------------------------------------
# What has happened to his skin. Where things are on it, front half and back
# half alike: helmet above 25, face in the middle of it, vest 27-80, belt 80-88,
# trousers to 140, boots below; arms and gloves out at the sides.
# A dot says: this much grey (alpha), times this colour (128 = as it was).
# ---------------------------------------------------------------------------
#            vest                helmet, guards, boots   trousers             skin           grey for each         blood
WEAR = {"warden": ((.80, .84, .88), (.80, .86, .94), (.74, .74, .80), (.86, .82, .78), (.38, .25, .35, .15), .08),
        "hexblade": ((.98, .66, .50), (.88, .72, .64), (.84, .66, .60), (.90, .76, .70), (.25, .20, .10, .10), .16),
        "voidcaller": ((.76, .68, .88), (.76, .70, .90), (.66, .58, .80), (.86, .88, .98), (.40, .30, .45, .50), .06),
        "stalker": ((.74, .84, .60), (.78, .80, .68), (.68, .78, .54), (.84, .82, .70), (.22, .20, .35, .12), .07),
        "wanderer": ((.92, .90, .84), (.9, .88, .84), (.92, .88, .82), (.92, .88, .84), (.10, .05, .05, .05), .05),
        "porch": ((.90, .84, .76), (.88, .82, .76), (.86, .80, .72), (.94, .88, .82), (.14, .10, .10, .05), .06)}         # the title screen (make_title.py)


def tint(name):
    vest, metal, cloth, flesh, grey, blood = WEAR[name]
    half = SKW // 2
    seed = sum(map(ord, name))
    out = np.zeros((SKH, SKW, 4), np.uint8)
    for back in (0, 1):
        y, x = np.mgrid[0:SKH, 0:half]
        rgb, g = np.zeros((SKH, half, 3)), np.zeros((SKH, half))

        def put(where, col, gr):
            rgb[where] = col; g[where] = gr
        arm = (x < 60) | (x > 113)
        put(y >= 0, metal, grey[1])
        put((y >= 27) & (y < 80) & ~arm, vest, grey[0])
        put((y >= 80) & (y < 140) & ~arm, cloth, grey[2])
        for a, b in ((63, 83), (92, 112)):                   # the plates on his thighs go with the vest
            if not back:
                put((y >= 101) & (y < 131) & (x >= a) & (x < b), vest, grey[0])
        put((y >= 53) & (y < 90) & arm, flesh, grey[3])
        if not back:
            put((y >= 14) & (y < 31) & (x >= 78) & (x < 97), flesh, grey[3])
        rng = np.random.default_rng(seed + back)
        big = lambda k, o: noise(np.random.default_rng(seed + back * 7 + k), 256, o)[:SKH, :half]
        n = big(1, (6, 12, 24, 48))
        rgb *= (.86 + .20 * n - .12 * (np.abs(big(2, (8, 16))) < .05))[..., None]                       # dirt and scratches
        low = np.clip((y - 150) / 45, 0, 1)                                                          # mud up the boots
        rgb = rgb * (1 - .35 * low)[..., None]
        b = big(3, (5, 9, 20))
        face = (y < 31) & (x >= 78) & (x < 97)
        wet = (b > np.quantile(b, 1 - blood)) & ~(face & (name != "hexblade"))
        rgb[wet] = np.array([.95, .16, .10]) * (.7 + .4 * rng.random((wet.sum(), 1))); g[wet] = .75
        if name == "hexblade":                               # it is under the skin on that side
            v = (np.abs(big(4, (6, 12, 24))) < .10) & (x < 80) & (y > 14) & (y < 84)
            rgb[v] = (.55, .12, .10); g[v] = .3
        if name == "voidcaller" and not back:
            v = (np.abs(big(4, (8, 16, 32))) < .09) & face
            rgb[v] = (.35, .22, .55); g[v] = .8
        s = slice(back * half, (back + 1) * half)
        out[:, s, :3] = np.clip(rgb * 128, 0, 255)
        out[:, s, 3] = np.clip(g * 255, 0, 255)
    return out


# ---------------------------------------------------------------------------
# Writing. An .iqm holds bones and frames; the engine moves the points itself.
# ---------------------------------------------------------------------------
def quat(R):
    """Rotation matrix to x y z w."""
    q = np.empty(4)
    t = np.trace(R)
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q[:] = (R[2, 1] - R[1, 2]) / s, (R[0, 2] - R[2, 0]) / s, (R[1, 0] - R[0, 1]) / s, s / 4
    else:
        i = int(np.argmax(np.diag(R))); j, k = (i + 1) % 3, (i + 2) % 3
        s = math.sqrt(max(1e-12, 1 + R[i, i] - R[j, j] - R[k, k])) * 2
        q[i], q[j], q[k], q[3] = s / 4, (R[j, i] + R[i, j]) / s, (R[k, i] + R[i, k]) / s, (R[k, j] - R[j, k]) / s
    return q / np.linalg.norm(q)


def atlas(m, name):
    """The gear's picture, and which parts of it glow."""
    cols, rows = 4, (len(m.order) + 3) // 4
    rows = 1 << math.ceil(math.log2(max(1, rows)))
    img, luma = (np.zeros((rows * CELL, cols * CELL, 3), np.uint8) for _ in range(2))
    for i, n in enumerate(m.order):
        r, c = divmod(i, cols)
        rgb, g = m.mats[n]
        q = mdl.PAL[mdl.quant(rgb, g)]                       # Quake's own colours
        at = (slice(r * CELL, (r + 1) * CELL), slice(c * CELL, (c + 1) * CELL))
        img[at], luma[at] = q, np.where(g[..., None], q, 0)
    for a, tail in ((img, ""), (luma, "_luma")):
        if tail and not a.any():
            continue
        with open(os.path.join(OUT, f"{name}_gear{tail}.tga"), "wb") as f:
            f.write(struct.pack("<3B5x4H2B", 0, 0, 2, 0, 0, a.shape[1], a.shape[0], 24, 0x20) + a[..., ::-1].tobytes())
    return cols, rows


def write(name, tail, m, frames, size):
    """frames: what Model.pose() takes. m has only this part's gear in it."""
    bones = [b for b in ["root"] + [b for b, _ in BONES] if tail == "_l" and b in LOW or tail != "_l" and not (b in LOW and b not in ("root", "hips"))]
    bones += [b for b in m.bones if b not in dict(BONES) and b != "root" and tail == ""]           # something he holds
    ix = {b: i for i, b in enumerate(bones)}
    cols, rows = size
    pos, uv, nor, bi, bw, tri = [], [], [], [], [], []
    base = 0
    for bn, v, t, u, mat in m.parts:
        r, c = divmod(m.order.index(mat), cols)
        n = np.zeros_like(v)
        fn = np.cross(v[t[:, 2]] - v[t[:, 0]], v[t[:, 1]] - v[t[:, 0]])
        for k in range(3):
            np.add.at(n, t[:, k], fn)
        key = {}
        for i, p in enumerate(v):                            # smooth over the seams
            key.setdefault(tuple(np.round(p, 3)), []).append(i)
        for g in key.values():
            n[g] = n[g].sum(0)
        nor.append(n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9))
        pos.append(v)
        uv.append(np.stack([(c + .01 + np.clip(u[:, 0], 0, 1) * .98) / cols, (r + .01 + np.clip(u[:, 1], 0, 1) * .98) / rows], 1))
        bi.append([[ix[b], 0, 0, 0] for b in bn]); bw.append([[255, 0, 0, 0]] * len(v))
        tri.append(t + base); base += len(v)
    ng, ngt = base, sum(map(len, tri))
    # his part: bones and shares now, places later
    points, his = RIG["points"][tail], RIG["parts"][tail]
    to = {"hand": "fore", "foot": "shin"}

    def bone(seg):
        b = to.get(seg[:4], seg[:4]) + seg[4] if seg[:4] in ("hand", "foot", "fore", "shin") else seg
        if tail == "_l" and b not in LOW:
            b = "hips"
        if tail != "_l" and b in LOW:
            b = "hips"
        if tail == "_a" and not b.startswith("fore"):
            b = "fore" + b[-1]
        return b
    plist = []
    for v, back in points:
        a, b, w = RIG["share"][str(v)]
        ba, bb = bone(RIG["segs"][a]), bone(RIG["segs"][b])
        if ba == bb:
            bi.append([[ix[ba], 0, 0, 0]]); bw.append([[255, 0, 0, 0]])
        else:
            bi.append([[ix[ba], ix[bb], 0, 0]]); bw.append([[round(w * 255), 255 - round(w * 255), 0, 0]])
        plist += [v | back << 12 | a << 16 | b << 20 | round(w * 4) << 24]
    nv, nt = ng + len(points), ngt + len(his)
    pos.append(np.zeros((len(points), 3))); uv.append(np.zeros((len(points), 2))); nor.append(np.zeros((len(points), 3)))
    tri.append(np.zeros((len(his), 3), int))
    F = lambda x, t: np.vstack(x).astype(t).tobytes()

    # every bone in every frame: where it is, and how it is turned
    chan = np.zeros((len(frames), len(bones), 10))
    for f, fr in enumerate(frames):
        for b in bones:
            up, piv = m.bones[b]
            v = fr.get(b, (0, 0, 0))
            if isinstance(v, np.ndarray):
                R, T = v, np.zeros(3)
            else:
                v = tuple(v) + (0, 0, 0)
                R, T = rot(*v[:3]), np.array(v[3:6], float)
            q = quat(R)
            c = chan[f, ix[b]]
            c[:3] = piv - (m.bones[up][1] if up else 0) + T
            c[3:7] = q if not f or q @ chan[f - 1, ix[b], 3:7] >= 0 else -q
            c[7:] = 1
    lo, hi = chan.min(0), chan.max(0)
    step = (hi - lo) / 65535
    moves = hi - lo > 1e-5
    data = np.round((chan - lo) / np.where(moves, step, 1)).astype("<u2")[:, moves].tobytes()

    text = bytearray(b"\0")

    def word(s):
        text.extend(s.encode() + b"\0")
        return len(text) - len(s) - 1
    names = [word(b) for b in bones]
    fn = word("f")
    meshes = struct.pack("<6I", word("gear"), word(f"heroes/{name}_gear"), 0, ng, 0, ngt) + struct.pack("<6I", word("ranger"), word(f"data/qdc_{name}"), ng, len(points), ngt, len(his))
    while len(text) % 4:
        text.append(0)
    arrays = [(0, 7, 3, F(pos, "<f4")), (1, 7, 2, F(uv, "<f4")), (2, 7, 3, F(nor, "<f4")), (4, 1, 4, F(bi, "u1")), (5, 1, 4, F(bw, "u1"))]
    at = 124
    blob = b""

    def add(b):
        nonlocal blob
        b += b"\0" * (-len(b) % 4)
        o = 124 + len(blob)
        blob += b
        return o
    o_text = add(bytes(text)); o_mesh = add(meshes)
    va = [(t, 0, f, s, add(b)) for t, f, s, b in arrays]
    o_va = add(b"".join(struct.pack("<5I", *x) for x in va))
    o_tri = add(F(tri, "<u4"))
    par = [bones.index(m.bones[b][0]) if m.bones[b][0] else -1 for b in bones]
    o_joint = add(b"".join(struct.pack("<Ii10f", names[i], par[i], *(m.bones[b][1] - (m.bones[m.bones[b][0]][1] if m.bones[b][0] else 0)), 0, 0, 0, 1, 1, 1, 1) for i, b in enumerate(bones)))
    o_pose = add(b"".join(struct.pack("<iI20f", par[i], sum(1 << k for k in range(10) if moves[i, k]), *lo[i], *np.where(moves[i], step[i], 0)) for i in range(len(bones))))
    o_anim = add(b"".join(struct.pack("<3IfI", fn, i, 1, 10, 1) for i in range(len(frames))))
    o_frame = add(data)
    total = 124 + len(blob)
    head = b"INTERQUAKEMODEL\0" + struct.pack("<27I", 2, total, 0, len(text), o_text, 2, o_mesh, len(va), nv, o_va, nt, o_tri, 0, len(bones), o_joint, len(bones), o_pose,
                                              len(frames), o_anim, len(frames), int(moves.sum()), o_frame, 0, 0, 0, 0, 0)
    assert len(head) == 124
    # What src/csqc/ranger.qc needs to know: all numbers of four bytes
    gap = [va[0][4] + ng * 12, va[1][4] + ng * 8, va[2][4] + ng * 12, o_tri + ngt * 12, ng, len(points), len(his)]
    note = struct.pack(f"<{len(gap) + len(plist) + len(his)}i", *gap, *plist, *his)
    with open(os.path.join(OUT, f"qdc_{name}{tail}.rig"), "wb") as f:
        f.write(struct.pack("<i", total) + head + blob + note)
    return nv, nt, total


def write_qc(path):
    c = RIG["check"]
    L = ["// rangerfit.qc", "// Written by tools/make_heroes.py: don't edit by hand.", "// How to stand the original player model up straight (tools/fit_ranger.py).", "",
         f"#define RG_W {c[0]}", f"#define RG_H {c[1]}", f"#define RG_POINTS {c[2]}", f"#define RG_TRIS {c[3]}", f"#define RG_FRAMES {c[4]}",
         f"#define RG_ST {RIG['st_at'] // 4}      // where things are in the file, counted in fours", f"#define RG_TRI {RIG['tri_at'] // 4}", f"#define RG_FRAME {RIG['frame_at'] // 4}", "",
         "// one row of three for x, y and z of every limb, and then how far to move it", f"vector rg_turn[{len(RIG['segs']) * 4}] = {{"]
    for k in RIG["mats"]:
        M = np.array(k).reshape(3, 4)
        L.append("\t" + ", ".join("'" + " ".join(f"{x:.5g}" for x in r) + "'" for r in (M[0, :3], M[1, :3], M[2, :3], M[:, 3])) + ",")
    L[-1] = L[-1][:-1]
    L += ["};"]
    open(path, "w").write("\n".join(L) + "\n")
