#!/usr/bin/env python3
"""Build the game's own models into qdc/progs.

    python3 tools/make_models.py              all of them
    python3 tools/make_models.py qdc_sword    just these
    python3 tools/make_models.py -p out.png [names]   and draw a picture of them
"""
import math
import os
import sys

import numpy as np

from mdl import CELL, Model, hexc, ramp

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "progs")
MODELS = {}


def model(fn):
    MODELS[fn.__name__] = fn
    return fn


STEEL = ["#23262e", "#4b5260", "#7f8894", "#b9c2c8", "#e8eef0"]
WOOD = ["#1f120a", "#402612", "#5f3d1e", "#7f5630", "#9a7044"]
GOLD = ["#3a2008", "#7a4a10", "#b57f22", "#e2b548", "#fbe8a0"]


def metals(m):
    m.mat("steel", "metal", STEEL, 3)
    m.mat("wood", "bark", WOOD, 4)
    m.mat("gold", "metal", GOLD, 5)
    m.mat("dark", "metal", ["#0c0c10", "#1f2129", "#353843", "#555a68"], 6)


# ---------------------------------------------------------------------------
# Weapons: one model for every kind of weapon in the game (ITEM_* in
# src/ssqc/items.qc). The hand is at the origin and the weapon points forward;
# the edge faces left. Heroes hold these, and they lie on the ground as loot.
# ---------------------------------------------------------------------------
def spikes(m, c, r0, r1, n, mat, w=1.5, bone="root"):
    """Spikes all round a ball."""
    for k in range(n):
        a = k * 2.4
        z = 1 - 2 * (k + 0.5) / n
        r = math.sqrt(1 - z * z)
        d = (r * math.cos(a), r * math.sin(a), z)
        m.tube([(c[0] + d[0] * r0, c[1] + d[1] * r0, c[2] + d[2] * r0, w), (c[0] + d[0] * r1, c[1] + d[1] * r1, c[2] + d[2] * r1, 0.05)], bone, mat, 5)


def grip(m, a, b, r=1.3):
    """A handle wrapped in leather, with a knob on the end."""
    m.mat("wrap", "scales", ["#160c08", "#3a2014", "#5e3824", "#7e5238"], 8)
    m.tube([(a, 0, 0, r), (b, 0, 0, r)], "root", "wrap", 7)
    m.ball((a - 0.6, 0, 0), r * 1.5, "root", "gold", 4, 6)


@model
def qdc_cleaver(m):
    """A butcher's tool made for something bigger than pigs."""
    metals(m)
    m.mat("blood", "flesh", ["#1e0404", "#5a0c0a", "#8a1a14"], 9)
    grip(m, -6, 7)
    m.tube([(6.5, 0, 0, 2.2), (9, 0, 0, 2.2)], "root", "dark", 6)
    m.blade([(9, -2.8), (31, -3.2), (33, 0), (32, 9), (20, 10), (10.5, 8)], 1.3, "root", "steel")
    m.blade([(20, 10.2), (32.2, 9.2), (31.6, 7), (20, 7.8)], 1.5, "root", "blood")
    m.ball((28.5, 0.2, 0), (1.5, 1.5, 1.4), "root", "dark", 4, 6)


@model
def qdc_sword(m):
    metals(m)
    grip(m, -7, 4, 1.1)
    m.tube([(3, -8, 0, 0.7), (4.5, -4, 0, 1.2), (4.5, 0, 0, 1.7), (4.5, 4, 0, 1.2), (3, 8, 0, 0.7)], "root", "gold", 6)
    m.blade([(5, -2.6), (34, -2.0), (43, 0), (34, 2.0), (5, 2.6)], 1.0, "root", "steel")
    m.box((6, -0.5, -1.15), (30, 0.5, 1.15), "root", "dark")


@model
def qdc_mace(m):
    """A round iron head, all spikes: nothing like an axe."""
    metals(m)
    grip(m, -7, 5)
    m.tube([(4, 0, 0, 1.2), (21, 0, 0, 1.4)], "root", "wood", 7)
    for x in (9, 17):
        m.tube([(x, 0, 0, 1.9), (x + 1.5, 0, 0, 1.9)], "root", "dark", 7)
    m.mat("iron", "metal", ["#22242c", "#454955", "#6c7280", "#9aa2ae"], 21)
    m.ball((26, 0, 0), 6.4, "root", "iron", 6, 9)
    m.tube([(25, 0, 0, 6.9), (27, 0, 0, 6.9)], "root", "steel", 12)
    spikes(m, (26, 0, 0), 5.2, 11.5, 14, "steel", 1.9)


@model
def qdc_axe(m):
    """The great axe. Two hands."""
    metals(m)
    grip(m, -14, -4, 1.4)
    m.tube([(-4, 0, 0, 1.3), (32, 0, 0, 1.4)], "root", "wood", 7)
    m.tube([(20, 0, 0, 2.4), (31, 0, 0, 2.4)], "root", "dark", 7)
    m.blade([(22, 1.5), (18, 9), (15, 13), (22, 17.5), (30, 17.5), (37, 13), (33, 9), (29, 1.5)], 1.7, "root", "steel")
    m.blade([(22, -1.5), (29, -1.5), (31, -7), (34, -10), (26, -13), (18, -10), (21, -7)], 1.7, "root", "steel")
    m.tube([(31, 0, 0, 1.8), (39, 0, 0, 0.1)], "root", "steel", 5)


@model
def qdc_hellblade(m):
    """Black iron with a fire running down the middle, taller than most men. Two hands."""
    metals(m)
    m.mat("black", "metal", ["#1c1822", "#3c3446", "#64586e", "#988aa4"], 12)
    m.mat("fire", "plain", ["#c03008", "#ff8a20", "#ffd060"], 13, glow=("#ffb040", 9))
    grip(m, -13, 4, 1.4)
    m.tube([(9, -11, 0, 0.3), (5, -6, 0, 1.6), (4, 0, 0, 2.4), (5, 6, 0, 1.6), (9, 11, 0, 0.3)], "root", "black", 6)
    m.blade([(5, -4), (14, -3.2), (17, -5.6), (21, -3.6), (40, -3.4), (43, -5.4), (46, -3), (56, 0), (46, 3), (43, 5.4), (40, 3.4), (21, 3.6), (17, 5.6), (14, 3.2), (5, 4)], 1.3, "root", "black")
    m.box((7, -0.9, -1.5), (46, 0.9, 1.5), "root", "fire")
    m.ball((4, 0, 0), (2.2, 2.2, 3.0), "root", "fire", 4, 6)


@model
def qdc_staff(m):
    """A crooked branch with a stone held in its claw."""
    metals(m)
    m.mat("rune", "plain", ["#7a30e0", "#b070ff", "#f0d8ff"], 14, glow=("#d0a0ff", 9))
    m.tube([(-24, 0, 0, 0.9), (-10, 0.6, 0, 1.2), (4, -0.4, 0, 1.3), (18, 0.5, 0, 1.4), (25, 0, 0, 2.0)], "root", "wood", 7)
    for x in (-6, 8, 15):
        m.tube([(x, 0, 0, 1.8), (x + 1.2, 0, 0, 1.8)], "root", "gold", 7)
    for i in range(4):
        a = i * math.tau / 4 + 0.4
        c, s = math.cos(a), math.sin(a)
        m.tube([(24, c * 1.2, s * 1.2, 1.1), (29, c * 5.4, s * 5.4, 0.9), (35, c * 4.6, s * 4.6, 0.6), (38, c * 1.6, s * 1.6, 0.1)], "root", "wood", 5)
    m.ball((31.5, 0, 0), 3.4, "root", "rune", 5, 7)


@model
def qdc_stormrod(m):
    """Short, metal, and humming: rings round a rod, and a fork on the end."""
    metals(m)
    m.mat("spark", "plain", ["#2080ff", "#70c8ff", "#f0ffff"], 15, glow=("#c0f0ff", 9))
    m.mat("copper", "metal", ["#2a1008", "#6a2e14", "#a85a2c", "#e09a5c"], 16)
    grip(m, -14, 4, 1.3)
    m.tube([(4, 0, 0, 1.1), (24, 0, 0, 1.1)], "root", "dark", 7)
    for k, x in enumerate((8, 12, 16, 20)):
        m.tube([(x, 0, 0, 3.4 - k * 0.4), (x + 1.6, 0, 0, 3.4 - k * 0.4)], "root", "copper", 9)
    for y in (1, -1):
        m.tube([(23, 0, 0, 1.2), (26, y * 4.4, 0, 1.0), (35, y * 4.0, 0, 0.3)], "root", "copper", 5)
    m.ball((28, 0, 0), 2.5, "root", "spark", 5, 7)
    m.tube([(28, 0, 0, 1), (37, 0, 0, 0.1)], "root", "spark", 4)


# What they forge at Skarhold: old iron with writing in it, and the writing is awake.
RUNES = ([(0, 0, 0, 6), (0, 6, 3, 4), (0, 4, 3, 2)], [(0, 0, 0, 6), (0, 3, 3, 6), (0, 1, 3, 4)], [(0, 0, 0, 6), (0, 5, 3, 3), (3, 3, 0, 1)],
         [(0, 0, 0, 6), (3, 0, 3, 6), (0, 4, 3, 2)], [(1.5, 0, 1.5, 6), (0, 4, 1.5, 6), (3, 4, 1.5, 6)], [(0, 0, 3, 3), (3, 3, 0, 6), (3, 0, 0, 3), (0, 3, 3, 6)])


def carved(m, x, y, z, k, size=.6, mat="awake", along=True):
    """One rune, on both faces, reading along the weapon."""
    for x1, y1, x2, y2 in RUNES[k % len(RUNES)]:
        a, b = ((y1 * size, (x1 - 1.5) * size), (y2 * size, (x2 - 1.5) * size)) if along else (((x1 - 1.5) * size, y1 * size), ((x2 - 1.5) * size, y2 * size))
        for s in (1, -1):
            m.tube([(x + a[0], y + a[1], s * z, .34), (x + b[0], y + b[1], s * z, .34)], "root", mat, 4)


def northern(m):
    metals(m)
    m.mat("awake", "plain", ["#1868c8", "#58b8ff", "#e0f8ff"], 31, glow=("#a0e0ff", 9))
    m.mat("old", "metal", ["#14161a", "#34383f", "#5c636c", "#8c949c"], 32)
    m.mat("hide", "bark", ["#1a130d", "#4a3a2a", "#80705c", "#b0a28c"], 33)
    m.mat("bone", "bone", ["#2a2018", "#6e5c44", "#a8967a", "#cfc2a6"], 34)


@model
def qdc_runeaxe(m):
    """A bearded axe. Two hands, and a word in it."""
    northern(m)
    grip(m, -16, -5, 1.3)
    m.tube([(-5, 0, 0, 1.2), (34, 0, 0, 1.35)], "root", "wood", 7)
    for x in (2, 12):
        m.tube([(x, 0, 0, 1.8), (x + 3, 0, 0, 1.8)], "root", "hide", 7)
    m.tube([(22, 0, 0, 2.3), (32, 0, 0, 2.3)], "root", "old", 7)
    m.blade([(23, 1.4), (22, 6), (16, 9), (10, 15), (18, 18.5), (28, 19), (38, 16), (34.5, 9), (31.5, 1.4)], 1.6, "root", "old")
    m.blade([(24, -1.4), (31, -1.4), (30, -6), (25, -6)], 2.2, "root", "old")
    for k, (x, y) in enumerate(((17.2, 12.6), (23.0, 13.0), (28.6, 12.4))):
        carved(m, x, y, 1.15, k, .72)


@model
def qdc_runesword(m):
    """Broad, straight and grey, and taller than who made it."""
    northern(m)
    grip(m, -11, 4, 1.2)
    m.tube([(3.5, -7, 0, 1.4), (4.5, 0, 0, 1.9), (3.5, 7, 0, 1.4)], "root", "gold", 6)
    m.ball((-12.4, 0, 0), (2.0, 3.2, 1.9), "root", "gold", 5, 8)
    m.blade([(5, -3.8), (42, -2.9), (50, 0), (42, 2.9), (5, 3.8)], 1.1, "root", "old")
    m.box((6, -1.3, -.95), (40, 1.3, .95), "root", "dark")
    for k in range(6):
        carved(m, 9 + k * 5.2, 0, 1.15, k, .56)


@model
def qdc_runestaff(m):
    """A whale's rib with ice growing out of the end of it."""
    northern(m)
    m.mat("ice", "plain", ["#2858a8", "#78b8f0", "#e8faff"], 35, glow=("#b0e0ff", 4))
    m.tube([(-24, -2, 0, .9), (-10, .2, 0, 1.3), (6, 1.4, 0, 1.6), (18, .8, 0, 1.8), (27, -1.6, 0, 1.4)], "root", "bone", 8)
    for x, y in ((-7, .5), (4, 1.2), (14, 1.1)):
        m.tube([(x, y, 0, 2.0), (x + 2, y, 0, 2.0)], "root", "hide", 7)
    for i in range(5):
        a = i * math.tau / 5
        c, s = math.cos(a), math.sin(a)
        m.tube([(24, -.8 + c * .8, s * .8, 1.5), (30 + (i % 2) * 2, -1 + c * 4.0, s * 4.0, 1.1), (36 + (i * 7 % 4) * 1.6, -1 + c * 5.2, s * 5.2, .05)], "root", "ice", 4, smooth=False)
    m.tube([(25, -1, 0, 2.2), (33, -1, 0, 1.7), (43, -1, 0, .05)], "root", "ice", 5, smooth=False)
    for k in range(3):
        carved(m, -2 + k * 9.6, .9 + (k == 1) * .5, 1.75, k + 2, .42)


@model
def qdc_whalebow(m):
    """Made to put a spear in a whale, and cut down until one man could lift it."""
    northern(m)
    m.mat("coil", "bark", ["#1c1008", "#5c4028", "#a08460"], 37)
    m.box((-12, -1.5, -3.8), (-3, 1.5, 1.2), "root", "wood", taper=.8); m.tube([(0, 0, 0, 1.2), (-1.5, 0, -4.5, 1.1)], "root", "hide", 6)
    m.box((-4, -2.0, -.8), (22, 2.0, 2.6), "root", "wood")
    for y in (1, -1):
        m.tube([(21, y * 1.4, 1.4, 1.8), (22.5, y * 7, 1.4, 1.5), (18, y * 13.5, 1.4, 1.1), (13, y * 16.5, 1.4, .3)], "root", "bone", 7)
        m.tube([(14, y * 15.8, 1.4, .4), (3, y * 1.2, 3.2, .4)], "root", "coil", 4)
        carved(m, 6, y * 0.0, 2.9, 2 if y > 0 else 4, .5)
    m.tube([(3, 0, 4.4, .9), (32, 0, 4.4, .8)], "root", "old", 5)
    m.blade([(30, -.9), (41, 0), (30, .9), (26, 3.2), (28, .8), (28, -.8), (26, -3.2)], .8, "root", "old")
    b, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (b, v + np.array([0, 0, 4.4]), t, u, mt)
    for x in (4, 13):
        m.tube([(x, 0, .9, 2.7), (x + 1.8, 0, .9, 2.7)], "root", "gold", 8)


@model
def qdc_caster(m):
    """The bolt caster: a heavy crossbow, strung with sinew, with a quarrel in it."""
    metals(m)
    m.mat("coil", "bark", ["#1c1008", "#5c4028", "#a08460"], 17)
    m.box((-13, -1.4, -3.6), (-3, 1.4, 1.2), "root", "wood", taper=0.8)
    m.tube([(0, 0, 0, 1.2), (-1.5, 0, -4.5, 1.1)], "root", "wood", 6)
    m.box((-4, -1.8, -0.6), (22, 1.8, 2.6), "root", "wood")
    m.box((2, -0.9, 2.2), (27, 0.9, 3.6), "root", "dark")
    for y in (1, -1):
        m.tube([(20, y * 1.5, 1.4, 1.5), (18, y * 8, 1.4, 1.2), (12, y * 14, 1.4, 0.5)], "root", "steel", 6)
        m.tube([(12, y * 14, 1.4, 0.45), (4, y * 1.2, 3.2, 0.45)], "root", "coil", 4)
    m.tube([(6, 0, 4.4, .7), (25, 0, 4.4, .7)], "root", "wood", 5)
    m.tube([(24, 0, 4.4, 2.0), (28, 0, 4.4, 1.5), (33, 0, 4.4, .1)], "root", "steel", 4)


@model
def qdc_repeater(m):
    """The repeater: three short barrels and a drum."""
    metals(m)
    m.mat("coil", "plain", ["#401004", "#a83c0c", "#e08028"], 18, glow=("#e07020", .12))
    m.box((-10, -1.3, -2.6), (-2, 1.3, 1.8), "root", "dark", taper=0.8)
    m.tube([(0, 0, 0, 1.2), (-1.2, 0, -4.5, 1.1)], "root", "wood", 6)
    m.box((-3, -2.6, -0.8), (11, 2.6, 4.2), "root", "steel")
    m.ball((5, 0, -4), (4.4, 2.6, 4.4), "root", "dark", 5, 9)
    for i in range(3):
        a = i * math.tau / 3 + 0.5
        y, z = math.cos(a) * 1.9, 1.8 + math.sin(a) * 1.9
        m.tube([(10, y, z, 1.2), (23, y, z, 1.2)], "root", "dark", 6)
        m.ball((23, y, z), 1.0, "root", "coil", 4, 5)
    m.tube([(17, 0, 1.8, 3.6), (18.6, 0, 1.8, 3.6)], "root", "gold", 9)


@model
def qdc_glauncher(m):
    """Grenades: a fat short barrel with a drum."""
    metals(m)
    m.mat("olive", "metal", ["#22242c", "#454955", "#6c7280", "#9aa2ae"], 19)
    m.box((-11, -1.5, -2.6), (-2, 1.5, 2), "root", "wood", taper=0.8)
    m.tube([(0, 0, 0, 1.2), (-1.2, 0, -4.8, 1.1)], "root", "wood", 6)
    m.ball((3.5, 0, 1.5), (5.4, 5.2, 5.2), "root", "olive", 6, 9)
    m.tube([(7, 0, 2, 3.3), (19, 0, 2, 3.3), (20, 0, 2, 4.1), (22, 0, 2, 4.1)], "root", "olive", 9)
    m.tube([(21.5, 0, 2, 2.9), (22.4, 0, 2, 2.9)], "root", "dark", 9)


@model
def qdc_nailgun(m):
    """Nails: four thin barrels in a square."""
    metals(m)
    m.box((-10, -1.4, -2.4), (-2, 1.4, 2), "root", "dark", taper=0.8)
    m.tube([(0, 0, 0, 1.2), (-1.2, 0, -4.8, 1.1)], "root", "wood", 6)
    m.box((-3, -3.4, -1), (10, 3.4, 5), "root", "gold", taper=0.85)
    for y in (-1.8, 1.8):
        for z in (0.4, 3.8):
            m.tube([(9, y, z, 0.95), (26, y, z, 0.8)], "root", "steel", 6)
    m.box((15, -3.4, -1), (17, 3.4, 5.4), "root", "dark")


@model
def qdc_rlauncher(m):
    """Rockets: a pipe on the shoulder, open at both ends."""
    metals(m)
    m.mat("red", "metal", ["#260806", "#5c1410", "#96281c", "#c8523a"], 20)
    m.mat("green", "metal", ["#0c2410", "#1c5024", "#34803a", "#66b45e"], 22)
    m.tube([(0, 0, 0, 1.2), (-1.2, 0, -5, 1.1)], "root", "wood", 6)
    m.tube([(-17, 0, 3, 4.9), (-14, 0, 3, 3.5), (20, 0, 3, 3.5), (21, 0, 3, 4.6), (25, 0, 3, 4.8)], "root", "green", 10)
    m.tube([(1, 0, 3, 3.9), (4, 0, 3, 3.9)], "root", "red", 10)
    m.tube([(14, 0, 3, 3.9), (16, 0, 3, 3.9)], "root", "red", 10)
    m.tube([(23, 0, 3, 2.6), (29, 0, 3, 0.2)], "root", "red", 7)
    m.tube([(9, 0, 0, 1.1), (9, 0, -4, 1.0)], "root", "wood", 5)


@model
def qdc_shotgun(m):
    """The old shotgun everybody has: two barrels side by side, sawn short."""
    metals(m)
    m.box((-15, -1.4, -4.4), (-3, 1.4, 1.6), "root", "wood", taper=0.7)
    m.tube([(-1, 0, 0, 1.2), (-2.6, 0, -4.6, 1.1)], "root", "wood", 6)
    m.box((-4, -1.9, -1), (5, 1.9, 3), "root", "steel")
    m.box((6, -1.9, -1.4), (15, 1.9, 1), "root", "wood", taper=0.8)
    for y in (-1.25, 1.25):
        m.tube([(4, y, 2, 1.25), (24, y, 2, 1.2)], "root", "dark", 7)
        m.tube([(23.4, y, 2, 1.45), (24.6, y, 2, 1.45)], "root", "steel", 7)


# ---------------------------------------------------------------------------
# What you can use up, as it lies on the floor. Drawn a little larger than life and
# in plain colours, because it has to be found in the middle of a fight.
# ---------------------------------------------------------------------------
@model
def qdc_medkit(m):
    """A white case with a red cross on every side."""
    m.mat("white", "plain", ["#b8b4ac", "#e6e2da", "#ffffff"], 31, glow=("#f4f0e8", .5))
    m.mat("red", "plain", ["#c00808", "#ff1810"], 32, glow=("#ff1810", 1))
    m.mat("grey", "metal", ["#3a3c40", "#6a6e74", "#a0a4aa"], 33)
    m.box((-7, -10, 0), (7, 10, 11), "root", "white")
    m.box((-7.3, -10.3, 6.6), (7.3, 10.3, 7.6), "root", "grey")
    m.tube([(0, -4, 11, .8), (0, -3.4, 13.6, .8), (0, 3.4, 13.6, .8), (0, 4, 11, .8)], "root", "grey", 6)
    for x in (-1, 1):
        a, b = sorted((x * 7.4, x * 7.9))
        m.box((a, -1.5, 1.4), (b, 1.5, 9.6), "root", "red")
        m.box((a, -4.6, 4), (b, 4.6, 7), "root", "red")
    m.box((-5, -1.5, 11), (5, 1.5, 11.5), "root", "red")
    m.box((-1.5, -5, 11), (1.5, 5, 11.5), "root", "red")


@model
def qdc_nailbox(m):
    """An open box of nails."""
    metals(m)
    m.mat("blue", "plain", ["#1c3c60", "#3c74a8", "#70a8d8"], 34)
    m.box((-6, -8, 0), (6, 8, 8), "root", "blue")
    m.box((-6.4, -8.4, 6.8), (6.4, 8.4, 8.2), "root", "steel")
    for i in range(9):
        x, y = (i % 3 - 1) * 3.4, (i // 3 - 1) * 4.4
        m.tube([(x, y, 6, .75), (x + (i % 2 - .5) * 1.4, y, 14, .75)], "root", "steel", 5)
        m.tube([(x + (i % 2 - .5) * 1.4, y, 14, 1.5), (x + (i % 2 - .5) * 1.5, y, 14.7, 1.5)], "root", "steel", 6)


@model
def qdc_rocketbox(m):
    """Three rockets in a crate, noses up."""
    metals(m)
    m.mat("red", "plain", ["#8c1808", "#d83818", "#ff7040"], 35, glow=("#ff6030", .4))
    m.box((-5, -10, 0), (5, 10, 7), "root", "wood")
    m.box((-5.4, -10.4, 5.4), (5.4, 10.4, 7), "root", "dark")
    for y in (-6, 0, 6):
        m.tube([(0, y, 5, 2.2), (0, y, 12, 2.2)], "root", "steel", 8)
        m.tube([(0, y, 12, 2.4), (0, y, 15, 1.8), (0, y, 18.5, .1)], "root", "red", 8)


@model
def qdc_ring(m):
    """A flat ring that abilities send rolling outwards (white: the game tints it)."""
    m.mat("glow", "plain", ["#d8d8d8", "#ffffff"], 1)
    n = 40
    rows = [[(r * math.cos(i * math.tau / n), r * math.sin(i * math.tau / n), z) for i in range(n)] for r, z in ((13.5, 0), (15, 1.6), (16, 0))]
    m._grid(rows, "root", "glow", cap=(False, False))
    m._grid(rows[::-1], "root", "glow", cap=(False, False))


# ---------------------------------------------------------------------------
# People. Everyone shares one skeleton; clothes make the difference.
# ---------------------------------------------------------------------------
SKIN = ["#5a3424", "#8d5a3e", "#b98058", "#d6a47a", "#ecc79c"]


def face(rgb, g, eyes="#1a1210", glow=False, beard=None, mouth="#5a2a22", white="#c8bca8"):
    """Paint a face on the front of a head skin. The middle of the face is between columns 31 and 32."""
    for ex in (24, 35):                                     # five wide, either side of the nose
        rgb[27:31, ex:ex + 5] *= 0.62
        rgb[28:30, ex:ex + 5] = hexc(eyes) if glow else hexc(white)
        rgb[28:30, ex + 1 + (ex < 31):ex + 3 + (ex < 31)] = hexc(eyes)
        if glow:
            g[28:30, ex:ex + 5] = True
        rgb[24:26, ex - 1:ex + 6] *= 0.5
    rgb[33:37, 22:26] *= 0.86                               # hollow cheeks
    rgb[33:37, 38:42] *= 0.86
    rgb[36:37, 29:35] *= 0.7
    rgb[39:41, 27:37] = hexc(mouth)
    rgb[41:42, 28:36] *= 1.12
    if beard:
        rgb[37:60, 20:44] = np.where(np.random.default_rng(5).random((23, 24, 1)) < 0.75, hexc(beard), hexc(beard) * 0.7)
        rgb[39:41, 28:36] = hexc(mouth) * 0.6


def nose(m, x, z, mat, k=1.0):
    """Set into the front of a face, with the bridge between the eyes. x, z: the skin at the height of its tip."""
    m.tube([(x - 1.1 * k, 0, z + 2.5 * k, 0.35 * k), (x - 0.25 * k, 0, z + 1.0 * k, 0.6 * k), (x + 0.2 * k, 0, z, 0.85 * k)], "head", mat, 6)


def body(m, shirt, legs, head="head", hands="skin", bulk=1.0, robe=None, sleeves=None, tall=1.0, nosed=True):
    """A person, feet at -24. Bones: hips, chest, head, arm/fore l+r, leg/shin l+r."""
    sleeves = sleeves or shirt
    m.bone("hips", "root", (0, 0, -1))
    m.bone("chest", "hips", (0, 0, 4))
    m.bone("head", "chest", (0, 0, 21))
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "chest", (0, y * 7.5 * bulk, 18))
        m.bone("fore" + s, "arm" + s, (0, y * 9 * bulk, 9))
        m.bone("leg" + s, "hips", (0, y * 3.4, -1))
        m.bone("shin" + s, "leg" + s, (0, y * 3.6, -12))
        m.tube([(0, y * 7.0 * bulk, 19, 2.4), (0, y * 8.4 * bulk, 14, 2.9 * bulk), (0, y * 9 * bulk, 8, 2.3)], "arm" + s, sleeves, 7)
        m.tube([(0, y * 9 * bulk, 9.5, 2.5), (1, y * 9.2 * bulk, 3, 2.1), (1.5, y * 9.2 * bulk, 0, 1.6)], "fore" + s, sleeves, 7)
        m.ball((2, y * 9.2 * bulk, -1.6), (2.1, 1.6, 2.4), "fore" + s, hands, 4, 6)
        m.tube([(0, y * 3.2, 1, 3.3), (0, y * 3.6, -7, 3.0), (0, y * 3.6, -13, 2.5)], "leg" + s, legs, 7)
        m.tube([(0, y * 3.6, -11, 2.7), (0, y * 3.7, -18, 2.4), (0, y * 3.7, -23, 2.2)], "shin" + s, legs, 7)
        m.box((-2.4, y * 3.7 - 2.1, -24), (5.4, y * 3.7 + 2.1, -20.6), "shin" + s, "boot", taper=0.75)
    b = bulk
    m.tube([(0, 0, -3, 4.6 * b), (0, 0, 2, 4.8 * b), (0, 0, 8, 5.4 * b), (0, 0, 15, 6.6 * b), (0, 0, 19, 5.6 * b), (0, 0, 21, 2.4)], "chest", shirt, 10, flat=0.72, up=(1, 0, 0))
    m.tube([(0, 0, -1, 5.1 * b), (0, 0, 2, 5.2 * b)], "hips", "belt", 10, flat=0.76, up=(1, 0, 0), cap=(False, False))
    m.tube([(0, 0, 20, 2.0), (0.4, 0, 23, 2.0)], "head", hands, 6)
    m.ball((0.8, 0, 26.4), (4.2, 3.7, 4.9), "head", head, 7, 10)
    if nosed:
        nose(m, 4.95, 25.4, hands)
    if robe:
        m.tube([(0, 0, 4, 5.4 * b), (0, 0, -6, 6.6 * b), (0, 0, -16, 8.0 * b), (0, 0, -22.5, 8.8 * b)], "hips", robe, 12, flat=0.85, up=(1, 0, 0), cap=(False, False))


def person_anims(m, stoop=0, hold=None, robe=False):
    """0-7 standing, 8-15 walking, 16-23 talking with the hands. hold keeps the right arm still."""
    w = lambda t, k=1, p=0: math.sin((t * k + p) * math.tau)
    amp = 0.45 if robe else 1

    def fix(f):
        if hold:
            f["armr"], f["forer"] = hold
        return f
    m.anim("stand", 8, lambda t: fix(dict(chest=(0, stoop + w(t), 0), head=(0, -stoop * 0.7, 14 * w(t)), arml=(-4, 3 * w(t), 0), armr=(4, -3 * w(t), 0),
                                         forel=(0, -12, 0), forer=(0, -12, 0))))
    m.anim("walk", 8, lambda t: fix(dict(
        root=(0, 0, 0, 0, 0, abs(w(t)) * 0.9), hips=(0, 0, 5 * w(t)), chest=(0, stoop + 3, -8 * w(t)), head=(0, -stoop * 0.7, 3 * w(t)),
        legl=(0, -30 * amp * w(t), 0), legr=(0, 30 * amp * w(t), 0), shinl=(0, max(0, 38 * amp * w(t, 1, 0.28)), 0), shinr=(0, max(0, 38 * amp * w(t, 1, 0.78)), 0),
        arml=(-4, 26 * w(t), 0), armr=(4, -26 * w(t), 0), forel=(0, -18, 0), forer=(0, -18, 0))))
    m.anim("talk", 8, lambda t: fix(dict(
        chest=(0, stoop + 2 * w(t), 6 * w(t)), head=(4 * w(t, 2), -stoop * 0.7 + 4 * w(t, 2), 8 * w(t)),
        arml=(-14, -48 - 22 * w(t), 0), forel=(0, -50 - 20 * w(t, 2), 0), armr=(10, -30 + 26 * w(t, 1, 0.3), 0), forer=(0, -55 + 20 * w(t, 2, 0.2), 0))))
    m.show = [0, 10, 18]


# ---------------------------------------------------------------------------
# What every monster needs. The monsters themselves are in make_horrors.py,
# make_flock.py and make_cult.py, and the people of the towns in make_folk.py
# ---------------------------------------------------------------------------
def monster_anims(m, stand, run, attack, pain, die):
    """8 frames each: 0 standing, 8 running, 16 attack, 24 pain (4), 28 dying (10)."""
    m.anim("stand", 8, stand); m.anim("run", 8, run); m.anim("attack", 8, attack); m.anim("pain", 4, pain); m.anim("death", 10, lambda t: die(min(1, t * 10 / 9)))
    m.show = [0, 10, 20, 36]


W = lambda t, k=1, p=0: math.sin((t * k + p) * math.tau)


def tentacle(m, name, parent, base, direction, length, r, mat, segs=4, sides=6):
    """A chain of bones name0, name1... to be curled by an animation."""
    d = np.array(direction, float); d /= np.linalg.norm(d)
    base = np.array(base, float)
    for i in range(segs):
        a, b = base + d * length * i / segs, base + d * length * (i + 1) / segs
        m.bone(f"{name}{i}", f"{name}{i - 1}" if i else parent, a)
        r1, r2 = r * (1 - 0.88 * i / segs), r * (1 - 0.88 * (i + 1) / segs)
        m.tube([(*(a - d * r1 * 0.35), r1), (*((a + b) / 2), (r1 + r2) / 2), (*b, r2)], f"{name}{i}", mat, sides)


def curl(f, name, segs, ax, ay, t, phase=0, az=0):
    for i in range(segs):
        f[f"{name}{i}"] = (ax * W(t, 1, phase - i * 0.14), ay * W(t, 1, phase + 0.25 - i * 0.14), az * W(t, 1, phase - i * 0.1))


def dead_tree(m, seed, tall, leaf=None):
    m.mat("bark", "wood", ["#0e0a08", "#2a2018", "#4a3a2c", "#6a5644"], seed)
    if leaf:
        m.mat("leaf", "flesh", leaf, seed + 1)
    rng = np.random.default_rng(seed)

    def limb(o, d, l, r, depth):
        pts, o, d = [(*o, r)], np.array(o, float), np.array(d, float)
        n = 4 if depth == 0 else 3
        for i in range(n):
            d = d + rng.normal(0, .16 + depth * .06, 3) + np.array((0, 0, .05))
            d /= np.linalg.norm(d)
            o = o + d * l / n
            pts.append((*o, r * (1 - .72 * (i + 1) / n)))
            if depth < 3 and (i > 0 or depth):
                for _ in range(2 if depth == 0 else 1):
                    a = rng.uniform(0, math.tau)
                    e = d * .45 + np.array((math.cos(a), math.sin(a), rng.uniform(0, .35))) * .9
                    limb(o, e / np.linalg.norm(e), l * rng.uniform(.5, .66), r * (1 - .72 * (i + 1) / n) * .8, depth + 1)
        if leaf and depth == 2:
            for _ in range(7):              # dead leaves, hanging on
                q = o + rng.normal(0, 6, 3) * (1, 1, .5)
                a, l, w = rng.uniform(0, math.tau), rng.uniform(5, 9), rng.uniform(1.6, 2.8)
                c, e = math.cos(a), math.sin(a)
                v = [q, q + (c * l * .5 - e * w, e * l * .5 + c * w, -l * .4), q + (c * l, e * l, -l), q + (c * l * .5 + e * w, e * l * .5 - c * w, -l * .4)]
                m.add(v, [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], [(.5, 0), (0, .5), (.5, 1), (1, .5)], "root", "leaf")
        m.tube(pts, "root", "bark", 7 if depth == 0 else (5 if depth == 1 else 3))
    limb((0, 0, -4), (0, 0, 1), tall, tall * .085, 0)
    for i in range(5):
        a = i * math.tau / 5 + rng.uniform(0, .6)
        m.tube([(0, 0, 10, 5), (math.cos(a) * 12, math.sin(a) * 12, 3, 4), (math.cos(a) * 24, math.sin(a) * 24, -3, .5)], "root", "bark", 4)
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


@model
def qdc_tree1(m):
    """Bare trees, so the camera overhead can still see who's under them."""
    dead_tree(m, 31, 105)


@model
def qdc_tree2(m):
    dead_tree(m, 45, 130)


@model
def qdc_tree3(m):
    """A few leaves left, the wrong colour."""
    dead_tree(m, 58, 95, ["#120706", "#331410", "#562219", "#743626"])


# ---------------------------------------------------------------------------
def main():
    args = sys.argv[1:]
    pic = None
    if args[:1] == ["-p"]:
        pic, args = args[1], args[2:]
    shots = []
    for name in args or MODELS:
        m = Model(name)
        m.res = 128
        MODELS[name](m)
        v, t, f, size = m.write(os.path.join(OUT, name + ".mdl"))
        print(f"{name}: {v} points, {t} triangles, {f} frames, {size // 1024} KB")
        if pic:
            for i, fr in enumerate(getattr(m, "show", [0])):
                shots.append((name, m.preview(fr, view=(50, 205 if i else 30))))
    if pic:
        from PIL import Image, ImageDraw
        cols = min(6, len(shots))
        im = Image.new("RGB", (cols * 224, ((len(shots) + cols - 1) // cols) * 224))
        for i, (n, s) in enumerate(shots):
            im.paste(s, (i % cols * 224, i // cols * 224))
            ImageDraw.Draw(im).text((i % cols * 224 + 4, i // cols * 224 + 4), n, fill=(255, 255, 255))
        im.save(pic)


if __name__ == "__main__":
    main()
