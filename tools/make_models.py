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


@model
def qdc_caster(m):
    """The bolt caster: a heavy crossbow with a coil where the string was."""
    metals(m)
    m.mat("coil", "plain", ["#1060d0", "#58b8ff", "#e8fbff"], 17, glow=("#a0e4ff", 9))
    m.box((-13, -1.4, -3.6), (-3, 1.4, 1.2), "root", "wood", taper=0.8)
    m.tube([(0, 0, 0, 1.2), (-1.5, 0, -4.5, 1.1)], "root", "wood", 6)
    m.box((-4, -1.8, -0.6), (22, 1.8, 2.6), "root", "wood")
    m.box((2, -0.9, 2.2), (27, 0.9, 3.6), "root", "dark")
    for y in (1, -1):
        m.tube([(20, y * 1.5, 1.4, 1.5), (18, y * 8, 1.4, 1.2), (12, y * 14, 1.4, 0.5)], "root", "steel", 6)
        m.tube([(12, y * 14, 1.4, 0.45), (4, y * 1.2, 3.2, 0.45)], "root", "coil", 4)
    m.ball((26.5, 0, 2.9), 2.1, "root", "coil", 5, 6)


@model
def qdc_repeater(m):
    """The repeater: three short barrels and a drum."""
    metals(m)
    m.mat("coil", "plain", ["#108050", "#50ffa8", "#e8fff4"], 18, glow=("#a0ffd0", 9))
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


def townsfolk(m, shirt, legs, hair, beard=None, apron=None, seed=1):
    m.mat("skin", "plain", SKIN, seed)
    m.mat("shirt", "cloth", shirt, seed + 1)
    m.mat("legs", "cloth", legs, seed + 2)
    m.mat("boot", "cloth", ["#150d08", "#2c1c10", "#452e1b", "#5e4328"], seed + 3)
    m.mat("belt", "cloth", ["#1a0f08", "#3a2312", "#5b3a1e", "#7a5430"], seed + 4)

    def paint(rgb, g):
        face(rgb, g, beard=beard)
        if hair:
            n = np.random.default_rng(seed).random((CELL, CELL, 1))
            h = hexc(hair) * (0.75 + 0.4 * n)
            rgb[:20] = h[:20]
            rgb[:44, :16] = h[:44, :16]; rgb[:44, 50:] = h[:44, 50:]
    m.mat("head", "plain", SKIN, seed + 5, paint=paint)


@model
def qdc_farmer(m):
    townsfolk(m, ["#2c1d10", "#5a3f22", "#8a6536", "#b08a52"], ["#1b1a1e", "#34323a", "#4d4a55", "#68646f"], "#4a2f18", "#4a2f18", seed=11)
    m.mat("straw", "bark", ["#4a3410", "#8a6a26", "#c09a44", "#e4c878"], 3)
    m.mat("wood", "bark", WOOD, 4)
    m.mat("steel", "metal", STEEL, 5)
    body(m, "shirt", "legs")
    m.tube([(0.5, 0, 30, 8.6), (0.5, 0, 31, 7.6), (0.5, 0, 31.4, 4.4), (0.5, 0, 35.5, 3.4)], "head", "straw", 12)
    # a pitchfork over the shoulder
    m.tube([(3, -9.2, -14, 0.8), (3, -9.2, 32, 0.8)], "forer", "wood", 5)
    for y in (-2.6, 0, 2.6):
        m.tube([(3, -9.2 + y, 32, 0.6), (3, -9.2 + y, 41, 0.15)], "forer", "steel", 4)
    m.tube([(3, -12.2, 32, 0.7), (3, -6.2, 32, 0.7)], "forer", "steel", 4)
    person_anims(m, 3, hold=((6, 0, 0), (0, 0, 0)))


@model
def qdc_maid(m):
    townsfolk(m, ["#241a2c", "#4a3458", "#6d5080", "#957aa8"], ["#1a1a20", "#30303a", "#484856"], "#6a3214", seed=21)
    m.mat("skirt", "cloth", ["#2a1216", "#5a2830", "#8a4048", "#b06a6c"], 22)
    m.mat("apron", "cloth", ["#6a6458", "#a39c8c", "#cfc8b6", "#ece6d6"], 23)
    m.mat("hairm", "bark", ["#2a1206", "#55290f", "#7d431c", "#a3622c"], 24)
    body(m, "shirt", "legs", bulk=0.86, robe="skirt")
    m.ball((-1.6, 0, 28), (4.6, 4.4, 4.9), "head", "hairm", 6, 8)
    m.ball((-6, 0, 27), 2.9, "head", "hairm", 5, 7)
    m.blade([(-4.3, 2), (4.3, 2), (6.3, -20), (-6.3, -20)], 0.5, "hips", "apron", axis=1)
    # turn the apron to face forward
    b, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (b, np.stack([5.0 + (2 - v[:, 2]) * 0.145 + v[:, 1], -v[:, 0], v[:, 2]], 1), t, u, mt)
    # a basket on her arm
    m.tube([(3, 9, -3, 2.6), (3, 9, -7, 3.6), (3, 9, -8, 3.4)], "forel", "hairm", 8)
    person_anims(m, 0, robe=True)


@model
def qdc_monk(m):
    m.mat("skin", "plain", SKIN, 31)
    m.mat("robe", "cloth", ["#120c08", "#2c1e13", "#46311e", "#62472c"], 32)
    m.mat("boot", "cloth", ["#150d08", "#2c1c10", "#452e1b"], 33)
    m.mat("belt", "cloth", ["#6a5c3a", "#a08d5c", "#cdbb85"], 34)
    m.mat("shade", "plain", ["#050404", "#100b08"], 35, paint=lambda rgb, g: face(rgb, g, eyes="#c8b070", mouth="#100b08", glow=True))
    m.mat("gold", "metal", GOLD, 36)
    body(m, "robe", "robe", head="shade", robe="robe", bulk=1.05, nosed=False)
    # the hood: an open cone round the head
    m.ball((-1.0, 0, 27.2), (5.6, 5.2, 6.2), "head", "robe", 7, 10)
    b, v, t, u, mt = m.parts[-1]
    keep = [k for k in t if v[k].mean(0)[0] < 2.4 or v[k].mean(0)[2] > 30.5]
    m.parts[-1] = (b, v, np.array(keep), u, mt)
    m.tube([(-4, 0, 31, 3), (-8, 0, 32, 1.2), (-10, 0, 31, 0.2)], "head", "robe", 7)
    m.box((5.2, -0.7, 6), (6.0, 0.7, 13), "chest", "gold"); m.box((5.2, -2.4, 9.6), (6.0, 2.4, 11), "chest", "gold")
    person_anims(m, 6, robe=True)


@model
def qdc_guard(m):
    townsfolk(m, ["#1c2028", "#3a4350", "#5d6877", "#8793a0"], ["#2a1212", "#54201e", "#7c332c", "#9d5046"], "#2a1a10", "#3a2414", seed=41)
    m.mat("steel", "metal", STEEL, 42)
    m.mat("wood", "bark", WOOD, 43)
    m.mat("tabard", "cloth", ["#3a0a0c", "#701618", "#a02a26", "#c44a3c"], 44)
    m.mat("gold", "metal", GOLD, 45)
    body(m, "shirt", "legs", bulk=1.14)
    m.tube([(0, 0, -9, 6.2), (0, 0, 2, 6.0), (0, 0, 10, 6.8), (0, 0, 18, 7.6)], "chest", "tabard", 10, flat=0.72, up=(1, 0, 0), cap=(False, False))
    for y in (1, -1):
        m.ball((0, y * 8.8, 18.5), (4.0, 3.6, 3.2), "chest", "steel", 4, 7)
    m.tube([(0.4, 0, 28.7, 5.2), (0.4, 0, 31.6, 4.7), (0.4, 0, 34.4, 0.4)], "head", "steel", 10, cap=(False, True))
    m.tube([(0.4, 0, 28.6, 6.4), (0.4, 0, 29.8, 5.0)], "head", "steel", 10, cap=(False, False))
    m.tube([(3, -10.5, -24, 0.9), (3, -10.5, 40, 0.9)], "root", "wood", 6)
    m.blade([(3, 40), (0.6, 43), (3, 52), (5.4, 43)], 0.8, "root", "steel", axis=1)
    b, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (b, v + np.array([0, -10.5, 0]), t, u, mt)
    m.blade([(-2, 38), (-2, 44), (6, 41)], 0.6, "root", "steel", axis=1)
    b, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (b, v + np.array([0, -10.5, 0]), t, u, mt)
    # a round shield on the other arm
    m.ball((3.4, 11.5, 4), (6.6, 1.4, 6.6), "forel", "tabard", 5, 10); m.ball((3.4, 12.6, 4), 1.9, "forel", "gold", 4, 6)
    person_anims(m, 0, hold=((3, -22, 0), (0, -28, 0)))


@model
def qdc_elder(m):
    townsfolk(m, ["#1a2420", "#33483e", "#4f6a5a", "#76907c"], ["#1a1a1c", "#2e2e32", "#46464c"], "#c8c4ba", "#d8d4ca", seed=51)
    m.mat("wood", "bark", WOOD, 52)
    m.mat("hairw", "bark", ["#77736a", "#a8a49a", "#d0ccc2", "#eeeae0"], 53)
    body(m, "shirt", "legs", robe="shirt", bulk=0.9)
    m.tube([(4.2, 0, 23.5, 2.6), (4.8, 0, 19, 2.2), (4.6, 0, 13, 0.3)], "head", "hairw", 7)
    m.tube([(5, -10, -24, 0.9), (5, -9.4, 12, 1.0), (3, -9.2, 16, 1.4), (0, -9.2, 16, 1.0)], "root", "wood", 6)
    person_anims(m, 20, hold=((4, -14, 0), (0, -62, 0)), robe=True)


# ---------------------------------------------------------------------------
# What came out of the sky, and what it did to people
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


@model
def qdc_husk(m):
    """A villager with something else where the head was."""
    m.mat("skin", "flesh", ["#2a2a1e", "#565a40", "#7f8660", "#a9ac84"], 61)
    m.mat("rags", "cloth", ["#17110c", "#33271b", "#54402b", "#735a3d"], 62)
    m.mat("legs", "cloth", ["#141316", "#28262c", "#3e3a42"], 63)
    m.mat("boot", "cloth", ["#0f0a07", "#241810", "#3a281a"], 64)
    m.mat("belt", "cloth", ["#1a0f08", "#3a2312", "#5b3a1e"], 65)
    m.mat("worm", "flesh", ["#2c0a1c", "#5e1a3a", "#96345a", "#cc6a86"], 66)
    m.mat("eye", "plain", ["#c86a10", "#ffb030"], 67, glow=("#ffb030", 9))
    m.mat("claw", "plain", ["#1a1614", "#4a4238", "#8a7c66"], 68)
    body(m, "rags", "legs", head="worm", hands="skin", sleeves="skin", nosed=False)
    for i in range(6):
        a = i * math.tau / 6
        tentacle(m, f"t{i}_", "head", (1.5 + math.cos(a) * 2, math.sin(a) * 2.4, 29), (0.55 + 0.7 * math.cos(a), 0.9 * math.sin(a), 0.9), 17, 1.9, "worm", 4, 5)
    m.ball((4.4, 0, 27), 2.3, "head", "eye", 5, 7)
    m.ball((3.4, 3.0, 24.6), 1.3, "head", "eye", 4, 6)
    m.ball((3.2, -2.6, 23.6), 1.0, "head", "eye", 4, 6)
    for s, y in (("l", 1), ("r", -1)):
        for k in (-1, 0, 1):
            m.tube([(2.5, y * 9.2 + k * 1.3, -3, 0.7), (6.0, y * 9.2 + k * 2.2, -9.5, 0.1)], "fore" + s, "claw", 4)

    def head(f, t, k=1.0):
        for i in range(6):
            curl(f, f"t{i}_", 4, 16 * k, 20 * k, t, i * 0.17)
        return f
    monster_anims(m,
        lambda t: head(dict(chest=(4 * W(t), 16 + 2 * W(t), 0), arml=(-8, -10 + 4 * W(t), 0), armr=(8, -16 - 4 * W(t), 0), forel=(0, -20, 0), forer=(0, -26, 0), head=(8 * W(t), 0, 0)), t),
        lambda t: head(dict(root=(0, 0, 0, 0, 0, abs(W(t)) * 2), chest=(6 * W(t), 26, 10 * W(t)), legl=(0, -40 * W(t), 0), legr=(0, 40 * W(t), 0),
                            shinl=(0, max(0, 50 * W(t, 1, .28)), 0), shinr=(0, max(0, 50 * W(t, 1, .78)), 0),
                            arml=(-14, -80 + 12 * W(t), 0), armr=(14, -80 - 12 * W(t), 0), forel=(0, -20, 0), forer=(0, -20, 0)), t),
        lambda t: head(dict(root=(0, 0, 0, 8 * math.sin(t * math.pi), 0, 0), chest=(0, 10 + 34 * math.sin(max(0, t - .3) * 4.4) if t > .3 else -18 * t * 3, 0),
                            arml=(-10, -150 + (130 * min(1, (t - .35) * 3.4) if t > .35 else 0), 0), armr=(10, -150 + (130 * min(1, (t - .35) * 3.4) if t > .35 else 0), 0),
                            legl=(0, -22, 0), legr=(0, 22, 0)), t, 1.7),
        lambda t: head(dict(chest=(20 * math.sin(t * math.pi), -24 * math.sin(t * math.pi), 14), arml=(-40, 10, 0), armr=(40, 10, 0)), t, 2),
        lambda t: head(dict(root=(0, -86 * min(1, t * 1.25), 0, -14 * t, 0, -19 * min(1, t * 1.25)), chest=(0, -10 * t, 12 * t), arml=(-60 * t, 0, 0), armr=(50 * t, 0, 0), legl=(-10 * t, -16 * t, 0), shinr=(0, 40 * t, 0)), t * .4, 1 - .6 * t))


@model
def qdc_crab(m):
    """Star-spawn: a shell, one great eye and too many legs."""
    m.mat("shell", "stone", ["#160c22", "#33204a", "#573a74", "#8262a0"], 71, glow=("#ff7a20", 0.05))
    m.mat("leg", "scales", ["#120c1c", "#2c2040", "#4c3a66", "#705c8c"], 72)

    def iris(rgb, g):
        y, x = np.mgrid[0:CELL, 0:CELL]
        d = np.hypot((x - 32) * 1.0, y - 32)
        rgb[d < 15] = hexc("#e88a18"); g[d < 15] = True
        rgb[d < 9] = hexc("#ffd860")
        rgb[(np.abs(x - 32) < 2) & (np.abs(y - 32) < 13)] = 0
        g[(np.abs(x - 32) < 2) & (np.abs(y - 32) < 13)] = False
    m.mat("eye", "plain", ["#a89a86", "#e4dcc8"], 73, paint=iris)
    m.mat("claw", "plain", ["#2a0e10", "#6a2420", "#a84a38", "#d88a68"], 74)
    m.bone("body", "root", (0, 0, -4))
    m.ball((-2, 0, -2), (15, 14, 9.5), "body", "shell", 7, 12, lumps=0.07, seed=4)
    for i in range(7):
        a = i * 0.8 - 2.4
        m.tube([(-6 + 8 * math.cos(a), 9 * math.sin(a), 4, 2.6), (-9 + 13 * math.cos(a), 14 * math.sin(a), 13, 0.1)], "body", "shell", 5)
    m.bone("eye", "body", (11, 0, -1))
    m.ball((11, 0, -1), 6.2, "eye", "eye", 8, 12)
    for s, y in (("l", 1), ("r", -1)):
        for k in range(4):
            a = math.radians(38 + k * 34)
            dx, dy = math.cos(a), math.sin(a) * y
            b = f"leg{s}{k}"
            m.bone(b, "body", (dx * 11, dy * 11, -4))
            m.bone(b + "b", b, (dx * 23, dy * 23, 5))
            m.tube([(dx * 10, dy * 10, -5, 2.4), (dx * 23, dy * 23, 6, 2.0)], b, "leg", 6)
            m.tube([(dx * 22, dy * 22, 6, 2.2), (dx * 28, dy * 28, -6, 1.5), (dx * 32, dy * 32, -24, 0.2)], b + "b", "leg", 6)
        m.bone("claw" + s, "body", (12, y * 8, -7))
        m.tube([(11, y * 8, -7, 2.2), (20, y * 13, -8, 2.8)], "claw" + s, "leg", 6)
        m.tube([(19, y * 13, -8, 3.4), (26, y * 12, -8, 2.8), (33, y * 7, -8, 0.2)], "claw" + s, "claw", 6)
        m.tube([(21, y * 11, -8, 2.0), (27, y * 7, -8, 1.4), (31, y * 5, -8, 0.1)], "claw" + s, "claw", 5)

    def legs(f, t, k):
        for s, y in (("l", 1), ("r", -1)):
            for i in range(4):
                p = i * 0.5 + (0.25 if y < 0 else 0)
                f[f"leg{s}{i}"] = (y * 9 * k * max(0, W(t, 1, p)), 0, 17 * k * W(t, 1, p + 0.25))
        return f
    monster_anims(m,
        lambda t: legs(dict(body=(0, 2 * W(t), 0, 0, 0, W(t)), eye=(0, 8 * W(t), 26 * W(t, 1, .2)), clawl=(0, 0, 6 * W(t)), clawr=(0, 0, -6 * W(t))), t, .15),
        lambda t: legs(dict(body=(3 * W(t, 2), 0, 0, 0, 0, 1.5 * W(t, 2)), clawl=(0, 0, 14 + 8 * W(t, 2)), clawr=(0, 0, -14 - 8 * W(t, 2))), t, 1.2),
        lambda t: legs(dict(body=(0, -16 * math.sin(t * math.pi), 0, 9 * W(t * .5), 0, 5 * math.sin(t * math.pi)), clawl=(0, -20 * W(t * .5), 40 * math.cos(t * 6.28)), clawr=(0, -20 * W(t * .5), -40 * math.cos(t * 6.28))), t, .3),
        lambda t: legs(dict(body=(14 * W(t), 12, 0), eye=(0, 30, 0)), t, .6),
        lambda t: legs(dict(body=(170 * min(1, t * 1.3), 0, 0, 0, 0, 10 * math.sin(t * math.pi) - 8 * t), eye=(0, 50 * t, 0)), t * 2, 1.5 * (1 - t) + .2))


@model
def qdc_treant(m):
    """One of the forest's own, woken and wrong."""
    m.mat("bark", "bark", ["#0e0b08", "#2a2118", "#48392a", "#6a5640"], 81)
    m.mat("moss", "leaf", ["#0c1408", "#22341a", "#3c5628", "#617c3c"], 82)
    m.mat("glow", "plain", ["#8a1a40", "#ff4a70"], 83, glow=("#ff5a60", 9))
    m.mat("leaf", "leaf", ["#1c0a10", "#451a24", "#74303a", "#9a4a48"], 84)
    m.bone("trunk", "root", (0, 0, 0))
    m.tube([(0, 0, -8, 11), (1, 1, 6, 9), (-1, 0, 22, 8.5), (0, -1, 38, 9.5), (-2, 0, 50, 6), (-3, 1, 60, 2.5)], "trunk", "bark", 10)
    # a face split into the trunk
    for y in (3.4, -3.4):
        m.ball((7.4, y, 33), (2.6, 1.9, 2.8), "trunk", "glow", 4, 6)
        m.tube([(8.2, y * .3, 36, 1.0), (7.4, y * 1.9, 39.5, 0.6)], "trunk", "bark", 5)
    m.ball((7.0, 0, 23), (2.8, 4.4, 5), "trunk", "glow", 5, 8)
    for k in range(5):
        y = -3.2 + k * 1.6
        m.tube([(9.4, y, 27.6, 0.8), (9.8, y * 1.05, 23 + (k % 2) * 1.8, 0.1)], "trunk", "bark", 4)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "trunk", (0, y * 8, 36))
        m.bone("fore" + s, "arm" + s, (4, y * 23, 28))
        m.tube([(0, y * 6, 37, 4.6), (2, y * 15, 34, 3.6), (4, y * 24, 28, 3.2)], "arm" + s, "bark", 7)
        m.tube([(4, y * 23, 29, 3.4), (12, y * 25, 14, 3.6), (18, y * 24, 4, 3.0)], "fore" + s, "bark", 7)
        for k in range(4):
            m.tube([(17, y * 24, 5, 1.7), (23 + (k == 0) * -4, y * (19 + k * 3.4), -3, 1.1), (28 - abs(k - 1.5) * 2, y * (18 + k * 4), -12, 0.1)], "fore" + s, "bark", 5)
        m.tube([(2, y * 15, 35, 2), (-2, y * 21, 50, 1.2), (0, y * 26, 60, 0.2)], "arm" + s, "bark", 5)
        m.ball((-1, y * 22, 52), (6, 6, 5), "arm" + s, "leaf", 5, 7, lumps=.2, seed=9)
    for k in range(5):
        a = k * math.tau / 5 + .3
        b = f"root{k}"
        m.bone(b, "root", (math.cos(a) * 6, math.sin(a) * 6, -8))
        m.tube([(math.cos(a) * 5, math.sin(a) * 5, -5, 5), (math.cos(a) * 14, math.sin(a) * 14, -14, 3.6), (math.cos(a) * 20, math.sin(a) * 20, -22, 2.2), (math.cos(a + .3) * 28, math.sin(a + .3) * 28, -23.5, .3)], b, "bark", 6)
    for i, (x, y, z, r) in enumerate(((-6, 6, 60, 9), (5, -7, 58, 8), (-9, -5, 54, 7), (2, 4, 68, 7))):
        m.ball((x, y, z), (r, r, r * .7), "trunk", "leaf", 5, 8, lumps=.2, seed=i)

    def legs(f, t, k):
        for i in range(5):
            f[f"root{i}"] = (0, 0, 14 * k * W(t, 1, i * .4), 3 * k * W(t, 1, i * .4), 0, 5 * k * max(0, W(t, 1, i * .4 + .25)))
        return f
    monster_anims(m,
        lambda t: legs(dict(trunk=(2 * W(t), 3 * W(t, 1, .2), 0), arml=(4 * W(t), 0, 0), armr=(-4 * W(t), 0, 0)), t, .1),
        lambda t: legs(dict(trunk=(8 * W(t), 8, 6 * W(t)), arml=(0, -22 * W(t), 0), armr=(0, 22 * W(t), 0), forel=(0, -14, 0), forer=(0, -14, 0)), t, 1),
        lambda t: legs(dict(trunk=(0, -14 * math.sin(min(1, t * 2) * math.pi / 2) + (44 * min(1, (t - .45) * 4) if t > .45 else 0), 0),
                            arml=(0, -130 * min(1, t * 2.4) + (120 * min(1, (t - .45) * 4) if t > .45 else 0), 0), armr=(0, -130 * min(1, t * 2.4) + (120 * min(1, (t - .45) * 4) if t > .45 else 0), 0)), t, .1),
        lambda t: legs(dict(trunk=(8 * W(t, 2), -14 * math.sin(t * math.pi), 0), arml=(20, 0, 0), armr=(-20, 0, 0)), t, .4),
        lambda t: legs(dict(root=(0, 0, 0, 0, 0, 0), trunk=(6 * t, -84 * t * t, 10 * t, 0, 0, -12 * t), arml=(-40 * t, 30 * t, 0), armr=(30 * t, -20 * t, 0)), t, .3 * (1 - t)))


@model
def qdc_floater(m):
    """It hangs in the air and hums."""
    m.mat("bell", "flesh", ["#0a2030", "#164a5c", "#2a8090", "#6cc4c0"], 91, glow=("#ffe080", 0.035))
    m.mat("arm", "flesh", ["#0c1a2c", "#1c3c58", "#38708a", "#74aab4"], 92)
    m.mat("eye", "plain", ["#c8a020", "#fff0a0"], 93, glow=("#fff0a0", 9))
    m.bone("bell", "root", (0, 0, 14))
    m.tube([(0, 0, 4, 11.5), (0, 0, 8, 13.5), (0, 0, 15, 13), (0, 0, 23, 9), (0, 0, 27, 4), (0, 0, 28.5, .3)], "bell", "bell", 12)
    for k in range(9):
        a = k * math.tau / 9
        m.ball((math.cos(a) * 12.2, math.sin(a) * 12.2, 10), 2.0, "bell", "eye", 4, 6)
    for k in range(8):
        a = k * math.tau / 8
        tentacle(m, f"a{k}_", "bell", (math.cos(a) * 8, math.sin(a) * 8, 5), (math.cos(a) * .35, math.sin(a) * .35, -1), 30 - 5 * (k % 2), 2.6, "arm", 5, 5)

    def arms(f, t, k, spread=0):
        for i in range(8):
            a = i * math.tau / 8
            for j in range(5):
                q = (7 + j * 5) * k * W(t, 1, i * .13 - j * .16) + spread * (1 - j * .12)
                f[f"a{i}_{j}"] = (q * math.sin(a), -q * math.cos(a), 0)
        return f
    monster_anims(m,
        lambda t: arms(dict(bell=(3 * W(t), 3 * W(t, 1, .25), 0, 0, 0, 3 * W(t))), t, 1),
        lambda t: arms(dict(bell=(0, 14 + 4 * W(t), 0, 0, 0, 4 * W(t))), t, 1.4, -6),
        lambda t: arms(dict(bell=(0, -20 * math.sin(t * math.pi), 0, 0, 0, 6 * math.sin(t * math.pi))), t, .7, 26 * math.sin(t * math.pi)),
        lambda t: arms(dict(bell=(24 * W(t), 0, 20 * W(t))), t, 2, 10),
        lambda t: arms(dict(bell=(70 * t, 20 * t, 0, 0, 0, -34 * t)), t, 1 - t, 24 * t))


@model
def qdc_marine(m):
    """The first ones through. Whoever they were, they aren't now."""
    m.mat("plate", "metal", ["#12160f", "#2c3626", "#4a5a3e", "#738660"], 101)
    m.mat("under", "cloth", ["#0c0c0e", "#1c1c20", "#2e2e34", "#44444c"], 102)
    m.mat("boot", "metal", ["#0c0c0e", "#1e1e22", "#34343a", "#505058"], 103)
    m.mat("belt", "cloth", ["#1a1610", "#3a3222", "#5a4e36"], 104)
    m.mat("visor", "metal", ["#12160f", "#2c3626", "#4a5a3e", "#738660"], 105, paint=lambda rgb, g: (rgb.__setitem__((slice(24, 36), slice(19, 46)), hexc("#ff8a20")), g.__setitem__((slice(24, 36), slice(19, 46)), True)))
    m.mat("worm", "flesh", ["#2c0a1c", "#5e1a3a", "#96345a", "#cc6a86"], 106)
    m.mat("gun", "metal", ["#0c0c10", "#202228", "#3a3e48", "#626874"], 107)
    m.mat("glow", "plain", ["#30c0ff", "#b0f0ff"], 108, glow=("#90d8ff", 9))
    body(m, "plate", "under", head="visor", hands="boot", sleeves="under", bulk=1.2, nosed=False)
    for s, y in (("l", 1), ("r", -1)):
        m.ball((0, y * 10, 19), (5.2, 4.6, 4.4), "chest", "plate", 5, 8)
        m.tube([(1, y * 11, 7, 3.6), (1.5, y * 11, 1, 3.2)], "fore" + s, "plate", 7)
        m.tube([(.6, y * 3.6, -12, 3.7), (.6, y * 3.7, -20, 3.5)], "shin" + s, "plate", 7)
        m.tube([(.4, y * 3.4, -1, 4.0), (.4, y * 3.6, -9, 3.6)], "leg" + s, "plate", 7)
    m.box((-10, -5.5, 6), (-4, 5.5, 20), "chest", "gun", taper=.85)
    m.ball((-7.5, 3, 21), 1.6, "chest", "glow", 4, 5)
    m.tube([(-1, 0, 30, 2.4), (-1, 0, 32.4, 1.2)], "head", "plate", 7)
    # it got in through the neck
    for i, (a, l) in enumerate(((.8, 13), (2.4, 16), (3.9, 12), (5.4, 15))):
        tentacle(m, f"t{i}_", "chest", (math.cos(a) * 3, math.sin(a) * 4, 21), (math.cos(a), math.sin(a), .9), l, 1.6, "worm", 4, 5)
    m.box((0, -13.2, -3.4), (17, -9.4, 1.4), "forer", "gun"); m.tube([(17, -11.3, -1, 1.2), (24, -11.3, -1, 1.0)], "forer", "gun", 6)
    m.ball((24.4, -11.3, -1), 1.3, "forer", "glow", 4, 5)

    def worms(f, t, k=1.0):
        for i in range(4):
            curl(f, f"t{i}_", 4, 20 * k, 20 * k, t, i * .23)
        return f
    aim = dict(armr=(6, -62, 8), forer=(0, -28 + 0, 0), arml=(-6, -66, -30), forel=(0, -22, 0))
    gun = lambda **k: {**aim, **k}
    monster_anims(m,
        lambda t: worms(gun(chest=(2 * W(t), 8, 0), head=(12 * W(t), 0, 0), armr=(6, -20, 8), arml=(-6, -24, -14), forer=(0, -30, 0)), t),
        lambda t: worms(gun(root=(0, 0, 0, 0, 0, abs(W(t)) * 1.4), chest=(4 * W(t), 14, 0), legl=(0, -32 * W(t), 0), legr=(0, 32 * W(t), 0),
                            shinl=(0, max(0, 42 * W(t, 1, .28)), 0), shinr=(0, max(0, 42 * W(t, 1, .78)), 0), armr=(6, -34, 8), arml=(-6, -40, -22)), t),
        lambda t: worms(gun(chest=(0, 4 - (10 if .4 < t < .7 else 0), 0), legl=(0, -16, 0), legr=(0, 16, 0)), t, 1.5),
        lambda t: worms(dict(chest=(-22 * math.sin(t * math.pi), -18 * math.sin(t * math.pi), 0), armr=(30, 0, 0), arml=(-50, -30, 0)), t, 2),
        lambda t: worms(dict(root=(0, 84 * min(1, t * 1.2), 0, 8 * t, 0, -19 * min(1, t * 1.2)), arml=(-50 * t, -60 * t, 0), armr=(30 * t, -40 * t, 0), legl=(0, 20 * t, 0), shinl=(0, 40 * math.sin(t * 3), 0)), t, 1 + t))


# ---------------------------------------------------------------------------
# Pieces the random bosses are put together from (src/ssqc/horrors.qc)
# ---------------------------------------------------------------------------
@model
def qdc_eye(m):
    """An eye the size of a cart. Frames 0-7 look about, 8-15 the lids close and open."""
    def iris(rgb, g):
        y, x = np.mgrid[0:CELL, 0:CELL]
        a, d = np.arctan2(y - 32, x - 32), np.hypot(x - 32, y - 32)
        rng = np.random.default_rng(3)
        for k in range(26):         # veins
            b = rng.uniform(0, math.tau); r = 31.0
            for _ in range(20):
                i, j = int(32 + r * math.cos(b)), int(32 + r * math.sin(b))
                if 0 <= i < CELL and 0 <= j < CELL:
                    rgb[j, i] = hexc("#9c1c1c")
                r -= 0.8; b += rng.normal(0, .06)
        lit = d < 15
        rgb[lit] = ramp(["#5a1004", "#d85a08", "#ffd040"], 0.5 + 0.35 * np.sin(a * 17) + 0.02 * d)[lit]
        g[lit] = True
        slit = (np.abs(x - 32) < 3.4 * np.sqrt(np.clip(1 - ((y - 32) / 13.5) ** 2, 0, 1)))
        rgb[slit] = 0; g[slit] = False
    m.mat("white", "plain", ["#8c7c6a", "#d8ccb4", "#efe6d2"], 1, paint=iris)
    m.mat("lid", "flesh", ["#200a10", "#4a1a24", "#7a3038", "#a8565a"], 2)
    m.bone("ball", "root", (0, 0, 0)); m.bone("up", "root", (0, 0, 0)); m.bone("low", "root", (0, 0, 0))
    m.ball((0, 0, 0), 20, "ball", "white", 12, 18)
    for b, k in (("up", 1), ("low", -1)):
        rows = []
        for a in (0, 12, 26, 44, 64, 86):
            r = math.radians(a)
            rows.append([(22 * math.cos(t) * math.cos(r) if True else 0, 22 * math.sin(t) * (1 if a else 1), 22 * math.sin(r) * k) for t in np.linspace(-1.9, 1.9, 13)])
        vs = [(22.4 * math.cos(math.radians(a)) * math.cos(t), 22.4 * math.cos(math.radians(a)) * math.sin(t), 22.4 * math.sin(math.radians(a)) * k) for a in (0, 14, 30, 48, 68, 88) for t in np.linspace(-1.75, 1.75, 14)]
        tr, uv = [], []
        for i in range(6):
            for j in range(14):
                uv.append((j / 13, i / 5))
        for i in range(5):
            for j in range(13):
                q = i * 14 + j
                t2 = [(q, q + 14, q + 1), (q + 1, q + 14, q + 15)]
                tr += t2 if k > 0 else [(x, z, y) for x, y, z in t2]
        m.add(vs, tr, uv, b, "lid")
    for i in range(7):               # roots at the back
        a = i * math.tau / 7
        m.tube([(-15, 9 * math.cos(a), 9 * math.sin(a), 5), (-25, 13 * math.cos(a), 13 * math.sin(a), 3), (-38, 9 * math.cos(a + .6), 9 * math.sin(a + .6), .4)], "root", "lid", 6)
    m.anim("look", 8, lambda t: dict(ball=(0, 9 * W(t, 2), 22 * W(t)), up=(0, -52 - 4 * W(t), 0), low=(0, 46, 0)))
    m.anim("blink", 8, lambda t: dict(ball=(0, 0, 0), up=(0, -52 + 52 * math.sin(t * math.pi), 0), low=(0, 46 - 46 * math.sin(t * math.pi), 0)))
    m.show = [0, 11]


@model
def qdc_tentacle(m):
    """Grows up out of the floor. 0-15 swaying, 16-23 a lash forwards."""
    m.mat("arm", "flesh", ["#1a0a1c", "#42203f", "#744066", "#ab7090"], 5)
    m.mat("cup", "plain", ["#8a5a68", "#d8a8a8"], 6)
    tentacle(m, "a", "root", (0, 0, 0), (0, 0, 1), 90, 10, "arm", 9, 9)
    for i in range(8):
        r = 10 * (1 - .88 * i / 9)
        for y in (-.45, .45):
            m.ball((r * .86, y * r, 90 * (i + .35) / 9), (r * .22, r * .3, r * .3), f"a{i}", "cup", 3, 6)
    def sway(t):
        return {f"a{i}": (7 * W(t, 1, -i * .09), 9 * W(t, 1, .25 - i * .11) + (5 if i > 4 else 0), 0) for i in range(9)}
    m.anim("sway", 16, sway)
    m.anim("lash", 8, lambda t: {f"a{i}": (0, (-16 if t < .4 else 22) * math.sin(t * math.pi) * (1 if t < .4 else 1.0), 0) for i in range(9)})
    m.show = [0, 6, 20]


@model
def qdc_maw(m):
    """A round mouth with too many teeth. 0-7 breathing, 8-15 a bite."""
    m.mat("gum", "flesh", ["#26060a", "#5a1218", "#8e2a2c", "#c05a50"], 7)
    m.mat("tooth", "plain", ["#8c7a58", "#cfc096", "#f2ead0"], 8)
    m.mat("throat", "plain", ["#100204", "#4a0408"], 9, glow=("#c02008", .05))
    n = 14
    rows = [[(x, r * math.cos(i * math.tau / n), r * math.sin(i * math.tau / n)) for i in range(n)] for x, r in ((-14, 14), (-8, 21), (1, 24), (6, 21), (6, 17))]
    m._grid(rows, "root", "gum", cap=(True, False))
    m._grid([[(x, r * math.cos(i * math.tau / n), r * math.sin(i * math.tau / n)) for i in range(n)] for x, r in ((6, 17), (0, 14), (-8, 7), (-12, .2))], "root", "throat", cap=(False, False))
    for ring_, (r, c, l) in enumerate(((17.5, 13, 13), (13.5, 10, 9))):
        for i in range(c):
            a = i * math.tau / c + ring_ * .3
            y, z = math.cos(a), math.sin(a)
            b = m.bone(f"t{ring_}_{i}", "root", (5 - ring_ * 5, y * r, z * r))
            m.tube([(5 - ring_ * 5, y * r, z * r, 2.4), (5 - ring_ * 5 + l * .8, y * r * .62, z * r * .62, .1)], b, "tooth", 5)
    def bite(k):
        f = {}
        for ring_, c in enumerate((13, 10)):
            for i in range(c):
                a = i * math.tau / c + ring_ * .3
                f[f"t{ring_}_{i}"] = (0, 38 * k * math.sin(a), -38 * k * math.cos(a) * -1 * -1)
        return f
    m.anim("breathe", 8, lambda t: bite(.2 * W(t)))
    m.anim("bite", 8, lambda t: bite(-.5 * math.sin(t * math.pi * 2)))
    m.show = [0, 10]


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
            m.ball(tuple(o), (rng.uniform(9, 14), rng.uniform(9, 14), 6), "root", "leaf", 4, 7)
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
    dead_tree(m, 58, 95, ["#240a10", "#5a1a22", "#8a2c2c", "#b05038"])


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
