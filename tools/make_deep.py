#!/usr/bin/env python3
"""The people of the mine and of the Pans, their work, and what they left about.

    python3 tools/make_deep.py              all of them, into qdc/progs
    python3 tools/make_deep.py -p out.png   and a picture

The fighters use the same frames as make_models.py; the dwarf king and the
wreck have their own (src/ssqc/mine.qc and pans.qc). All original work.
"""
import math

import numpy as np

import make_models as mm
from bodies import BONE, OLD_BONE, RAW, cloth, hand, skull, skull_paint
from make_castle import gait
from make_horrors import S, filth, spikes
from make_models import W, model, monster_anims
from mdl import hexc

if __name__ == "__main__":
    mm.MODELS.clear()
SKIN = ["#2a120c", "#5c2c1e", "#8e5238", "#b87c5a", "#d8a684"]
IRON = ["#0e0d0d", "#2a2725", "#4a4541", "#746c64", "#a39a8e"]
RUST = ["#140a06", "#3a1e10", "#64381c", "#8c5630", "#b08050"]
BRASS = ["#1a1006", "#4a3010", "#7c5820", "#ac8440", "#d2b070"]
GOLD = ["#3a2008", "#7a4a10", "#b57f22", "#e2b548", "#fbe8a0"]
HIDE = ["#120a06", "#2e1c10", "#4e341e", "#705032", "#92704c"]
SALT = ["#5c5650", "#948c82", "#c2bab0", "#e4ded6", "#fbf8f4"]
PLANK = ["#120d09", "#2e241a", "#52432f", "#786648", "#9c8a66"]
WOOD = ["#160d07", "#382414", "#5c3f24", "#7e5c38"]


def dwarf(m, seed, s=1.0, coat=HIDE, beard="#7a3414", plate=IRON, helm="lamp", trim=BRASS):
    """Two thirds as high as anybody and rather more than as wide."""
    d = hexc(beard)
    dark = lambda k: "#%02x%02x%02x" % tuple(int(max(0, min(255, c * k))) for c in d)
    m.mat("coat", "cloth", coat, seed, fine_paint=filth(seed, .5, .5)); m.mat("skin", "flesh", SKIN, seed + 1, fine_paint=filth(seed + 1, .5, .4))
    m.mat("beard", "bark", [dark(.25), dark(.6), dark(1), dark(1.5)], seed + 2); m.mat("plate", "metal", plate, seed + 3, fine_paint=filth(seed + 3, .6, .3))
    m.mat("trim", "metal", trim, seed + 4); m.mat("boot", "scales", ["#0a0605", "#22140c", "#3c2818", "#5a4028"], seed + 5); m.mat("eye", "plain", ["#fff0b0", "#ffd060"], seed + 6, glow=("#ffe090", 9))
    m.mat("lamp", "plain", ["#ffd070", "#fff6d0"], seed + 7, glow=("#fff0b0", 9)); m.mat("wood", "bark", WOOD, seed + 8)
    q = lambda x, y, z, *r: (x * s, y * s, -24 + (z + 24) * s, *[v * s for v in r])
    P = lambda x, y, z: q(x, y, z)
    m.bone("hips", "root", P(0, 0, -11)); m.bone("chest", "hips", P(0, 0, -8)); m.bone("head", "chest", P(1, 0, 4))
    m.tube([q(0, 0, -15, 7.2), q(0, 0, -10, 9.4), q(0, 0, -7, 9.2)], "hips", "coat", 13, flat=.9, up=(1, 0, 0))
    cloth(m, [P(7.6, -6.4, -10), P(9, 0, -10), P(7.6, 6.4, -10)], 9 * s, "hips", "coat", seed, 7, 4); cloth(m, [P(-7.4, 6.4, -10), P(-8.6, 0, -10), P(-7.4, -6.4, -10)], 10 * s, "hips", "coat", seed + 1, 7, 4)
    m.tube([q(0, 0, -9.6, 9.8), q(0, 0, -7.4, 9.8)], "hips", "boot", 13, flat=.9, up=(1, 0, 0), cap=(False, False)); m.box(P(8, -2.4, -10.4), P(10.2, 2.4, -6.6), "hips", "trim")
    m.tube([q(.4, 0, -8, 9.6), q(1.2, 0, -2, 11), q(.4, 0, 3, 10.6), q(0, 0, 6, 6), q(0, 0, 7, 3)], "chest", "coat", 15, flat=.84, up=(1, 0, 0))
    # a face, mostly beard
    m.ball(P(2.4, 0, 9.4), (6 * s, 5.8 * s, 6.2 * s), "head", "skin", 8, 12)
    m.ball(P(8.4, 0, 9.6), (2.3 * s, 1.9 * s, 1.9 * s), "head", "skin", 6, 8)
    for y in (2.5, -2.5):
        m.ball(P(7.4, y, 11.6), .8 * s, "head", "eye", 4, 6); m.tube([q(7, y * .4, 12.6, .9), q(7.4, y * 1.2, 13.4, 1.1), q(5.6, y * 2.1, 12.8, .7)], "head", "beard", 5)
    for i in range(11):
        a = (i - 5) * .27
        l = 13 - abs(i - 5) * 1.3
        m.tube([q(6.6 * math.cos(a) + .8, 6.4 * math.sin(a), 8 - abs(i - 5) * .1, 1.7), q(8.4 * math.cos(a) + .9, 7 * math.sin(a), 4.4, 2.1), q(10 * math.cos(a) - .4, 5.6 * math.sin(a), 5 - l * .6, 1.8), q(10 * math.cos(a) - .8, 3 * math.sin(a), 5 - l, .2)], "head", "beard", 6)
    for y in (1, -1):
        m.tube([q(9.4, y * .6, 7.8, 1.1), q(9.6, y * 3.6, 7, 1.3), q(8.6, y * 6.6, 5, .9), q(9.4, y * 8.4, 3, .1)], "head", "beard", 6)
    if helm == "lamp":                                     # a pot with a light on it
        m.tube([q(1.8, 0, 12.6, 7.6), q(1.8, 0, 13.4, 7.4), q(1.6, 0, 17.2, 6), q(1.4, 0, 19.4, 3), q(1.4, 0, 20, .3)], "head", "plate", 12)
        m.tube([q(1.8, 0, 12.2, 8.6), q(1.8, 0, 13, 8.6)], "head", "trim", 12)
        m.tube([q(7.6, 0, 15.6, 2.2), q(10, 0, 15.8, 2.6)], "head", "trim", 8); m.ball(P(10.2, 0, 15.8), 2.0 * s, "head", "lamp", 5, 8)
    elif helm == "hood":
        m.tube([q(-1, 0, 4, 7.2), q(-.6, 0, 11, 7.6), q(-.4, 0, 16.4, 6.2), q(-2, 0, 20, 3), q(-6, 0, 21, .3)], "head", "coat", 11)
        for y in (2.6, -2.6):
            m.tube([q(6.6, y, 12, 2.4), q(8.6, y, 12, 2.4)], "head", "trim", 8); m.ball(P(8.7, y, 12), 1.8 * s, "head", "lamp", 5, 7)
    elif helm == "boiler":
        m.tube([q(1, 0, 5, 8.8), q(1.4, 0, 9, 9.4), q(1, 0, 17, 8.8), q(.6, 0, 20.4, 5.4), q(.6, 0, 21, .4)], "head", "plate", 13)
        m.box(P(8.8, -5, 11.2), P(10.9, 5, 13), "head", "boot")
        for y in (2.4, -2.4):
            m.box(P(10, y - 1.3, 11.5), P(11.1, y + 1.3, 12.7), "head", "eye")
        for i in range(8):
            a = i * .785
            m.ball(P(1.2 + 9.2 * math.cos(a), 9.2 * math.sin(a), 8), 1.0 * s, "head", "trim", 4, 5)
    for sd, y in (("l", 1), ("r", -1)):
        m.bone("arm" + sd, "chest", P(0, y * 11, 3)); m.bone("fore" + sd, "arm" + sd, P(0, y * 13.6, -5)); m.bone("leg" + sd, "hips", P(0, y * 4.8, -12)); m.bone("shin" + sd, "leg" + sd, P(0, y * 5, -17))
        m.ball(P(0, y * 11.4, 3), (4.8 * s, 4.6 * s, 4.6 * s), "arm" + sd, "coat", 6, 9)
        m.tube([q(0, y * 11.6, 2, 4.4), q(0, y * 13.6, -5, 3.8)], "arm" + sd, "coat", 9)
        m.tube([q(0, y * 13.6, -4.6, 3.6), q(1.4, y * 13.8, -9, 4.1), q(2.4, y * 13.6, -12.4, 3.2)], "fore" + sd, "skin", 9)
        m.tube([q(1.6, y * 13.8, -9.4, 4.4), q(2.4, y * 13.6, -12.2, 3.8)], "fore" + sd, "boot", 9, cap=(False, False))
        m.ball(P(3, y * 13.4, -14.6), (3.4 * s, 3.2 * s, 3.4 * s), "fore" + sd, "skin", 6, 8)
        m.tube([q(0, y * 4.6, -11.4, 5), q(.6, y * 5, -17, 4.6)], "leg" + sd, "coat", 9)
        m.tube([q(.4, y * 5, -16.6, 4.6), q(0, y * 5, -20.6, 4.3)], "shin" + sd, "boot", 9)
        m.ball(P(2.6, y * 5.2, -21.6), (6.4 * s, 4.2 * s, 2.7 * s), "shin" + sd, "boot", 6, 10)
        if plate is not None and helm != "hood":
            m.tube([q(6.6, y * 5.2, -21.4, 2.6), q(8.9, y * 5.2, -21.8, 2.1)], "shin" + sd, "plate", 7)
    return P, q


def pick(m, P, q, bone="forer"):
    m.tube([q(-3, -13.4, -16, 1.1), q(4, -13.4, -13.6, 1.1), q(20, -13.6, -6, 1.1)], bone, "wood", 7)
    m.tube([q(16, -13.6, 5, .1), q(19.6, -13.6, 1.4, 1.5), q(20.4, -13.6, -6, 2.2), q(24, -13.6, -13, 1.5), q(22, -13.6, -19, .1)], bone, "plate", 6)


@model
def qdc_delver(m):
    P, q = dwarf(m, 1411)
    pick(m, P, q)
    # a coil of rope over the shoulder, and what he has found so far
    m.tube([q(5, 9, 5, 1.6), q(9.2, 2, -1, 1.6), q(8, -8, -7, 1.6)], "chest", "wood", 6); m.tube([q(-5, 9, 5, 1.6), q(-9.4, 0, 0, 1.6), q(-7, -8, -7, 1.6)], "chest", "wood", 6)
    m.ball(P(-10, 0, -4), (4.6 * 1, 6.4, 6), "chest", "boot", 7, 9, lumps=.06)
    gait(m, .8, right=(6, -60, -30), left=(-10, -26, -36))


@model
def qdc_powder(m):
    P, q = dwarf(m, 1431, .94, coat=["#0c0a0c", "#22202a", "#3a3846", "#585668"], beard="#3c3a3a", helm="hood")
    m.mat("stick", "cloth", ["#280606", "#5c1210", "#8c2018", "#b43a28"], 1440); m.mat("fuse", "plain", ["#ffb040", "#fff0a0"], 1441, glow=("#ffd060", 9))
    for i in range(6):                                     # sticks across the chest
        y = (i - 2.5) * 3
        m.tube([q(9.4 - abs(y) * .22, y, -5 + i * .9, 1.35), q(10.2 - abs(y) * .22, y, 1.6 + i * .9, 1.35)], "chest", "stick", 7)
    for x, y, z in ((-11, 0, 2), (-10.6, 5, -5), (-10.6, -5, -5)):       # and three kegs behind
        m.tube([q(x, y - 4.4, z, 3.6), q(x, y - 2, z, 4.4), q(x, y + 2, z, 4.4), q(x, y + 4.4, z, 3.6)], "chest", "wood", 9)
        for o in (-2.8, 2.8):
            m.tube([q(x, y + o - .5, z, 4.5), q(x, y + o + .5, z, 4.5)], "chest", "plate", 9, cap=(False, False))
    m.tube([q(4, -13.4, -17, 1.6), q(5, -13.4, -9, 1.6)], "forer", "stick", 7); m.tube([q(5, -13.4, -9, .5), q(6.6, -13, -6.4, .5)], "forer", "wood", 4); m.ball(P(6.8, -13, -6), 1.3, "forer", "fuse", 5, 6)
    gait(m, .8, right=(8, -80, -44), left=(-6, -40, -60))


@model
def qdc_ironclad(m):
    """Somebody riveted a boiler round him and he said it was comfortable."""
    P, q = dwarf(m, 1451, 1.42, coat=["#0c0908", "#221a16", "#3a302a", "#544840"], beard="#6a5a48", helm="boiler", plate=RUST)
    m.mat("fire", "plain", ["#c03808", "#ff9020", "#ffd870"], 1470, glow=("#ffb040", 9))
    m.tube([q(0, 0, -11, 9.4), q(.6, 0, -8, 12), q(1, 0, -1, 13), q(.4, 0, 4, 11.6), q(0, 0, 6.4, 8)], "chest", "plate", 17, flat=.92, up=(1, 0, 0))
    for z in (-7, 2):
        m.tube([q(.8, 0, z - .8, 12.9), q(.8, 0, z + .8, 12.9)], "chest", "trim", 17, flat=.92, up=(1, 0, 0), cap=(False, False))
    m.box(P(11.4, -4.6, -6), P(13.8, 4.6, .6), "chest", "boot")                                  # a grate, and it is lit
    for i in range(5):
        m.box(P(12.8, -4 + i * 2, -5.4), P(14, -3 + i * 2, 0), "chest", "fire")
    for y in (5, -5):
        m.tube([q(-9, y, 0, 2.2), q(-12, y, 8, 2.2), q(-12, y, 17, 2.8)], "chest", "plate", 8); m.tube([q(-12, y, 16, 3.3), q(-12, y, 18, 3.3)], "chest", "trim", 8)
    for sd, y in (("l", 1), ("r", -1)):
        m.ball(P(0, y * 13, 4), (6.6 * 1.42, 6 * 1.42, 5.6 * 1.42), "arm" + sd, "plate", 7, 11); m.tube([q(0, y * 14, -5.4, 5), q(2.4, y * 13.8, -12.6, 5)], "fore" + sd, "plate", 10)
    m.tube([q(-6, -13.8, -18, 1.4), q(24, -14, -4, 1.4)], "forer", "wood", 8)
    m.box(P(21, -20, -10), P(29, -8, 1), "forer", "plate", turn=(0, -24, 0)); m.box(P(20.6, -17.6, -9.4), P(29.4, -10.4, .4), "forer", "trim", turn=(0, -24, 0))
    gait(m, 1.1, right=(6, -40, -30), left=(-10, -20, -30), heavy=1.4)


def saltman(m, seed, s=1.0, coat=("#0e1216", "#222c34", "#3c4a54", "#5c6c76"), bulk=1.0):
    """A sailor, pickled. The salt has grown."""
    m.mat("skin", "flesh", ["#3a2c26", "#6a5648", "#97806c", "#bfa994", "#dccab6"], seed, fine_paint=filth(seed, .4, .4)); m.mat("coat", "cloth", list(coat), seed + 1, fine_paint=filth(seed + 1, .3, .7))
    m.mat("salt", "stone", SALT, seed + 2); m.mat("rope", "bark", ["#1c140c", "#46341f", "#6e5434", "#947650"], seed + 3); m.mat("eye", "plain", ["#d8ece8", "#ffffff"], seed + 4, glow=("#e0fff8", 6)); m.mat("dark", "plain", ["#050304", "#120a0a"], seed + 5)
    m.mat("iron", "metal", RUST, seed + 6); m.mat("wood", "bark", PLANK, seed + 7)
    q = lambda x, y, z, *r: (x * s, y * s, -24 + (z + 24) * s, *[v * s for v in r])
    P = lambda x, y, z: q(x, y, z)
    rng = np.random.default_rng(seed)

    def crust(bone, c, n, r, long):
        for i in range(n):
            a, b = rng.uniform(0, math.tau), rng.uniform(-.2, 1)
            d = np.array((math.cos(a) * math.cos(b), math.sin(a) * math.cos(b), math.sin(b)))
            p = np.array(c, float) + d * r
            e = p + d * rng.uniform(.4, 1) * long
            m.tube([q(*p, rng.uniform(1, 2)), q(*e, .15)], bone, "salt", 4, smooth=False)
    m.bone("hips", "root", P(0, 0, -1)); m.bone("chest", "hips", P(0, 0, 4)); m.bone("head", "chest", P(2, 0, 19))
    m.tube([q(0, 0, -5, 5.4 * bulk), q(0, 0, 2, 5.8 * bulk), q(.6, 0, 8, 6.2 * bulk), q(.4, 0, 15, 8 * bulk), q(1, 0, 19, 5.2), q(1.6, 0, 21, 2.6)], "chest", "coat", 13, flat=.76, up=(1, 0, 0))
    cloth(m, [P(5, -5, 0), P(6, 0, 0), P(5, 5, 0)], 13 * s, "hips", "coat", seed, 7, 5); cloth(m, [P(-5, 5, 0), P(-5.6, 0, 0), P(-5, -5, 0)], 17 * s, "hips", "coat", seed + 1, 7, 5)
    m.tube([q(0, 0, 0, 6.4 * bulk), q(0, 0, 2, 6.4 * bulk)], "hips", "rope", 12, flat=.8, up=(1, 0, 0), cap=(False, False))
    m.ball(P(4, 0, 25), (4.6 * s, 4.1 * s, 5.4 * s), "head", "skin", 9, 13)
    m.ball(P(7.6, 0, 21.4), (1.7 * s, 2 * s, 2.4 * s), "head", "dark", 6, 8)                  # the mouth hasn't closed since
    for y in (1.8, -1.8):
        m.ball(P(7.6, y, 26.2), (1.2 * s, 1.4 * s, 1.3 * s), "head", "dark", 5, 7); m.ball(P(8.4, y, 26.2), .6 * s, "head", "eye", 4, 5)
    crust("head", (3.4, 0, 27), 11, 3.8, 5); crust("chest", (0, 2, 16), 14, 7, 7)
    for sd, y in (("l", 1), ("r", -1)):
        m.bone("arm" + sd, "chest", P(1, y * 8.6, 17)); m.bone("fore" + sd, "arm" + sd, P(1, y * 10.6, 7)); m.bone("leg" + sd, "hips", P(0, y * 3.6, -1)); m.bone("shin" + sd, "leg" + sd, P(0, y * 4, -12))
        m.ball(P(1, y * 8.6, 17), 3.4 * s * bulk, "arm" + sd, "coat", 6, 9); m.tube([q(1, y * 9, 16, 3 * bulk), q(1, y * 10.6, 7, 2.5 * bulk)], "arm" + sd, "coat", 9)
        m.tube([q(1, y * 10.6, 7.4, 2.3 * bulk), q(2, y * 10.8, 1, 2 * bulk), q(2.4, y * 10.8, -3, 1.6 * bulk)], "fore" + sd, "skin", 8); hand(m, P(2.6, y * 10.8, -3), "fore" + sd, "skin", y, r=.5 * s, curl=1.2)
        crust("fore" + sd, (1.6, y * 10.8, 3), 6, 2, 4)
        m.tube([q(0, y * 3.4, 0, 3.6), q(.5, y * 4, -12, 2.8)], "leg" + sd, "coat", 9); m.tube([q(.4, y * 4, -11.6, 2.8), q(0, y * 4.1, -21, 2.2)], "shin" + sd, "coat", 8)
        m.ball(P(2, y * 4.2, -22.2), (4.8 * s, 2.6 * s, 2 * s), "shin" + sd, "dark", 5, 9)
        crust("shin" + sd, (0, y * 4, -19), 6, 2.4, 4)
    return P, q, crust


@model
def qdc_cured(m):
    P, q, crust = saltman(m, 1511)
    m.tube([q(-2, 6, 18, 1.2), q(6.6, 0, 11, 1.2), q(4, -7, 3, 1.2)], "chest", "rope", 5)
    gait(m, 1, right=(8, -58, -22), left=(-8, -50, -26))


@model
def qdc_flenser(m):
    """The one who used to cut them up. The apron is somebody."""
    P, q, crust = saltman(m, 1531, 1.26, ("#171008", "#33261a", "#584430", "#7c6448"), 1.24)
    m.mat("apron", "flesh", ["#2a0a08", "#5c241c", "#8a4838", "#b07860"], 1540, fine_paint=filth(1540, .2, .7))
    cloth(m, [P(8.6, -7, 13), P(10.4, 0, 14), P(8.6, 7, 13)], 34, "chest", "apron", 9, 9, 6)
    m.tube([q(-2, 0, 30.4, 5.4), q(4, 0, 30.6, 8.2), q(4, 0, 31.4, 7.6), q(4, 0, 34, 4.6), q(4, 0, 35, .4)], "head", "wood", 11, up=(0, 0, 1))
    m.tube([q(-22, -11, -8, 1), q(6, -11, -4, 1), q(36, -11, 0, .9)], "forer", "wood", 7); m.tube([q(35, -11, 0, 1), q(46, -11, 1.4, .8)], "forer", "iron", 6)
    m.blade([(p[0], p[1]) for p in (q(44, 0, 0), q(47, 0, 4), q(58, 0, 0), q(47, 0, -4))], .7, "forer", "iron") if False else m.tube([q(45, -11, 1.4, 2.6), q(48, -11, 1.8, 2.8), q(58, -11, 3, .1)], "forer", "iron", 4, flat=.35)
    for y in (3.4, -3.4):
        m.tube([q(47, -11, 1.6, 1.1), q(42, -11 + y, 1, .1)], "forer", "iron", 4)
    for k in range(3):                                     # the line, coiled at the hip
        m.tube([(*P(1 + 6.6 * math.cos(a), 9 + 1.2 * k, -3 + 6.6 * math.sin(a)), 1.1) for a in np.linspace(0, math.tau, 13)], "hips", "rope", 5, smooth=False)
    gait(m, 1.26, right=(6, -30, -34), left=(-10, -44, -40))


@model
def qdc_dwarfking(m):
    """Hadrak. The chains are what he is owed."""
    s = 2.35
    P, q = dwarf(m, 1601, s, coat=["#180506", "#3c0c0e", "#641a18", "#8a3426"], beard="#a08c70", helm="none", plate=["#0c0b10", "#24232c", "#43424e", "#6c6a78", "#9c9aa6"], trim=GOLD)
    m.mat("gem", "plain", ["#a01028", "#ff4058", "#ffc0c8"], 1620, glow=("#ff6070", 9)); m.mat("fire", "plain", ["#c03808", "#ff9020", "#ffd870"], 1621, glow=("#ffb040", 9))
    # plate over everything, edged in what he took for it
    m.tube([q(0, 0, -11, 9.2), q(.8, 0, -7, 11.4), q(1.4, 0, -1, 12.6), q(.4, 0, 4, 11.6), q(0, 0, 6.6, 8)], "chest", "plate", 19, flat=.9, up=(1, 0, 0))
    for z, r in ((-8, 11.4), (3.6, 12)):
        m.tube([q(.8, 0, z - .7, r), q(.8, 0, z + .7, r)], "chest", "trim", 19, flat=.9, up=(1, 0, 0), cap=(False, False))
    m.ball(P(11.6, 0, -3), (2 * s, 3.2 * s, 3.2 * s), "chest", "trim", 7, 10); m.ball(P(13, 0, -3), 1.9 * s, "chest", "gem", 6, 8)
    for y0, y1 in ((-9, 9), (-10, 5), (-5, 10)):            # chains
        for i in range(9):
            t = i / 8
            y = y0 + (y1 - y0) * t
            z = 4 - 5.4 * math.sin(math.pi * t) - abs(y0 + y1) * .3 * t
            m.ball(P(11.8 - abs(y) * .16, y, z), (.9 * s, 1.1 * s, .8 * s), "chest", "trim", 4, 6)
    # a crown that is mostly lamps, on a helmet that is mostly dents
    m.tube([q(1.8, 0, 12.4, 7.6), q(1.6, 0, 17, 6.6), q(1.4, 0, 19.6, 3.4), q(1.4, 0, 20.4, .3)], "head", "plate", 13)
    m.tube([q(1.8, 0, 12.2, 8.3), q(1.8, 0, 14, 8.3)], "head", "trim", 15)
    for i in range(9):
        a = i * math.tau / 9
        x, y = 1.8 + 8.2 * math.cos(a), 8.2 * math.sin(a)
        m.tube([q(x, y, 13.6, 1.1), q(x + .7 * math.cos(a), y + .7 * math.sin(a), 18 + 2.4 * (i % 3 == 0), .7), q(x + math.cos(a), y + math.sin(a), 20 + 4 * (i % 3 == 0), .1)], "head", "trim", 5)
        m.ball(P(x + .8 * math.cos(a), y + .8 * math.sin(a), 14.4), 1.0 * s, "head", "lamp" if i % 3 == 0 else "gem", 5, 6)
    cloth(m, [P(-7, 9, 6), P(-9, 0, 6.6), P(-7, -9, 6)], 28 * s, "chest", "coat", 5, 11, 7)
    for sd, y in (("l", 1), ("r", -1)):
        for k in range(3):
            m.ball(P(0, y * (12.6 + k * 1.2), 4.6 - k * 2.4), ((6.8 - k * .6) * s, (5.4 - k * .4) * s, 4 * s), "arm" + sd, "plate", 7, 12)
        spikes(m, "arm" + sd, P(0, y * 13, 7), 3 * s, 7, 5, "trim", 6 * s, .1)
        m.tube([q(0, y * 14, -5, 4.8), q(2.4, y * 13.8, -12.4, 5)], "fore" + sd, "plate", 11); m.tube([q(2.2, y * 13.8, -11.6, 5.4), q(2.6, y * 13.8, -13, 5.4)], "fore" + sd, "trim", 11)
        m.tube([q(0, y * 5, -15, 5.2), q(0, y * 5, -21, 5.2)], "shin" + sd, "plate", 10)
    # the hammer: a press head off one of the machines, on a prop
    m.tube([q(-8, -13.4, -20, 1.5), q(4, -13.4, -13.6, 1.5), q(27, -13.6, -1, 1.5)], "forer", "wood", 9)
    at = P(27, -13.6, -1)
    m.box((at[0] - 9 * s, at[1] - 6 * s, at[2] - 5.6 * s), (at[0] + 9 * s, at[1] + 6 * s, at[2] + 5.6 * s), "forer", "plate", turn=(0, 62, 0))
    for k in (-1, 1):
        v = np.array((math.cos(math.radians(62)), 0, -math.sin(math.radians(62)))) * k
        c = np.array(at) + v * 8 * s
        m.box(c - np.array((1.4, 6.8, 6.4)) * s, c + np.array((1.4, 6.8, 6.4)) * s, "forer", "trim", turn=(0, 62, 0))
        m.ball(c + v * 1.5 * s, (1.2 * s, 3.6 * s, 3.6 * s), "forer", "fire", 5, 8, turn=(0, 62, 0))
    base = dict(armr=(6, -40, 0), forer=(0, -34, 0), arml=(-10, -20, 0), forel=(0, -40, 0))

    def on(f, **k):
        g = dict(base); g.update(f); g.update(k)
        return g
    w = lambda t, k=1, o=0: W(t, k, o)
    m.anim("stand", 8, lambda t: on(dict(chest=(1.4 * w(t), 5 + 2 * w(t), 0), head=(0, 4, 9 * w(t)))))
    m.anim("run", 8, lambda t: on(dict(root=(0, 0, 0, 0, 0, 3 * abs(w(t))), hips=(5 * w(t), 0, 0), chest=(6 * w(t), 12, 8 * w(t)), head=(-5 * w(t), -8, 0), legl=(0, -34 * w(t), 0), legr=(0, 34 * w(t), 0), shinl=(0, max(0, 40 * w(t, 1, .28)), 0), shinr=(0, max(0, 40 * w(t, 1, .78)), 0),
                                       armr=(6, -48 - 10 * w(t), 0), arml=(-10, -20 + 22 * w(t), 0))))

    def slam(t):
        up, dn = min(1, t * 2), min(1, max(0, (t - .55) * 5))
        return on(dict(chest=(0, -26 * up + 74 * dn, -14 * up + 22 * dn), armr=(4, -40 - 118 * up + 134 * dn, 0), forer=(0, -34 + 10 * dn, 0), arml=(-14, -30 - 110 * up + 124 * dn, 0), forel=(0, -30, 0), root=(0, 0, 0, 8 * dn, 0, 4 * up - 6 * dn), legl=(0, -26 * dn, 0), legr=(0, 22 * dn, 0), shinr=(0, 20 * dn, 0)))
    m.anim("slam", 8, slam)

    def stomp(t):
        up, dn = min(1, t * 1.8), min(1, max(0, (t - .6) * 6))
        k = up * (1 - dn)
        return on(dict(root=(0, -8 * k, 0, 0, 0, 5 * k - 5 * dn), legr=(0, -88 * k, 0), shinr=(0, 74 * k, 0), chest=(0, -20 * k + 26 * dn, 0), arml=(-60 * k - 10, -40 * k, 0), armr=(60 * k + 6, -40 - 50 * k, 0), head=(0, -14 * k + 10 * dn, 0), legl=(0, 0, 0), shinl=(0, 26 * dn, 0)))
    m.anim("stomp", 8, stomp)

    def charge(t):
        a = t * 8
        if a < 2:                                          # pawing at it
            return on(dict(root=(0, 0, 0, -6, 0, 0), chest=(0, 38, 24), head=(0, -30, -16), legr=(0, 34 - 20 * (a % 2), 0), legl=(0, -24, 0), armr=(20, 10, 0), arml=(-30, 30, 0)))
        t = (a - 2) / 6
        return on(dict(root=(0, 0, 0, 0, 0, 4 * abs(w(t))), chest=(5 * w(t), 46, 26), head=(0, -36, -18), legl=(0, -46 * w(t), 0), legr=(0, 46 * w(t), 0), shinl=(0, max(0, 56 * w(t, 1, .28)), 0), shinr=(0, max(0, 56 * w(t, 1, .78)), 0), armr=(30, 26, 0), arml=(-24, -70, 0), forel=(0, -80, 0)))
    m.anim("charge", 8, charge)
    m.anim("open", 8, lambda t: on(dict(root=(0, 0, 0, 0, 0, -12), hips=(6 * w(t), 0, 0), chest=(10 * w(t), 34 + 5 * w(t, 2), 0), head=(16 * w(t, 1, .2), 22, 14 * w(t)), legl=(0, -66, 0), shinl=(0, 104, 0), legr=(0, 14, 0), shinr=(0, 70, 0), armr=(20, 14, 0), forer=(0, -14, 0), arml=(-26, -34, 0), forel=(0, -60, 0))))
    m.anim("throw", 8, lambda t: on(dict(chest=(0, -16 * S(t), 26 * S(t)), head=(0, -14 * S(t), 0), arml=(-20 - 40 * S(t), -30 - 140 * S(t), 0), forel=(0, -30, 0))))

    def die(t):
        a, b = min(1, t * 2.4), max(0, (t - .45) / .55)
        return on(dict(root=(0, 0, 0, 14 * b, 0, -12 * a - 8 * b), hips=(0, 82 * b ** 1.6, 0), chest=(8 * a, 26 * a, 20 * a), head=(0, 26 * a - 40 * b, 0), legl=(0, -66 * a * (1 - b), 0), shinl=(0, 104 * a * (1 - .8 * b), 0), legr=(0, -30 * a * (1 - b), 0), shinr=(0, 100 * a * (1 - .8 * b), 0), armr=(50 * a, -40 * (1 - a) - 50 * b, 0), arml=(-50 * a, -20 - 50 * b, 0)))
    m.anim("die", 12, die)


# --- things -------------------------------------------------------------------
@model
def qdc_keg(m):
    m.mat("wood", "bark", WOOD, 1701); m.mat("iron", "metal", IRON, 1702); m.mat("fuse", "plain", ["#ffb040", "#fff0a0"], 1703, glow=("#ffd060", 9))
    m.tube([(0, -7, 0, 4.4), (0, -3, 0, 5.8), (0, 3, 0, 5.8), (0, 7, 0, 4.4)], "root", "wood", 10)
    for y in (-4.4, 0, 4.4):
        m.tube([(0, y - .7, 0, 5.8), (0, y + .7, 0, 5.8)], "root", "iron", 10, cap=(False, False))
    m.tube([(0, 0, 5, .6), (1.6, .6, 8.6, .5), (3.4, 0, 10, .4)], "root", "wood", 4); m.ball((3.8, 0, 10.4), 1.6, "root", "fuse", 5, 6)


def rocks(m, seed, n, spread, big, mat="rock", top=1.0):
    rng = np.random.default_rng(seed)
    for i in range(n):
        a = rng.uniform(0, math.tau)
        r = spread * math.sqrt(rng.uniform(0, 1))
        k = big * rng.uniform(.5, 1) * (1.1 - r / spread * .5)
        m.ball((r * math.cos(a) * .7, r * math.sin(a), k * .5), (k, k * rng.uniform(.8, 1.2), k * top * rng.uniform(.7, 1.2)), "root", mat, 5, 7, lumps=.14, seed=seed + i, turn=(rng.uniform(0, 50), rng.uniform(0, 50), rng.uniform(0, 360)))


ROCK = ["#0d0c0f", "#26242a", "#434049", "#66626c"]


@model
def qdc_vein(m):
    m.mat("rock", "stone", ROCK, 1711); m.mat("gem", "metal", ["#8a8a92", "#c0c0c8", "#ececf2", "#ffffff"], 1712)
    rocks(m, 5, 9, 17, 12, top=1.3)
    rng = np.random.default_rng(8)
    for i in range(11):
        a, y = rng.uniform(-.7, .9), rng.uniform(-15, 15)
        z = rng.uniform(8, 26) - abs(y) * .6
        d = np.array((math.cos(a), y * .03 + rng.uniform(-.3, .3), .5 + math.sin(a) * .6)); d /= np.linalg.norm(d)
        l, r = rng.uniform(9, 19), rng.uniform(1.8, 3.4)
        c = np.array((2, y, z))
        m.tube([(*c, r * .8), (*(c + d * l * .72), r), (*(c + d * l), .1)], "root", "gem", 6, smooth=False)


@model
def qdc_vein0(m):
    m.mat("rock", "stone", ROCK, 1711)
    rocks(m, 5, 8, 18, 8, top=.8)


@model
def qdc_mineprop(m):
    """Four trunks and an iron collar; and then not."""
    m.mat("wood", "bark", WOOD, 1721); m.mat("iron", "metal", RUST, 1722); m.mat("rock", "stone", ROCK, 1723); m.mat("lamp", "plain", ["#ffd070", "#fff6d0"], 1724, glow=("#fff0b0", 9))
    m.bone("low", "root", (0, 0, 20)); m.bone("mid", "root", (0, 0, 60)); m.bone("top", "root", (0, 0, 110)); m.bone("heap", "root", (0, 0, 0))
    for i in range(4):
        x, y = (1 if i & 1 else -1) * 14, (1 if i & 2 else -1) * 14
        for b, z0, z1 in (("low", 0, 44), ("mid", 44, 96), ("top", 96, 150)):
            m.tube([(x, y, z0, 10), (x, y, z1, 9.4)], b, "wood", 9)
    for b, z in (("low", 14), ("mid", 56), ("mid", 84), ("top", 128)):
        m.box((-27, -27, z), (27, 27, z + 8), b, "iron", taper=1)
    m.box((-34, -34, 0), (34, 34, 9), "low", "rock", taper=.94); m.box((-36, -36, 138), (36, 36, 152), "top", "wood", taper=1)
    m.box((26, -5, 60), (33, 5, 74), "mid", "lamp")
    rng = np.random.default_rng(3)
    for i in range(13):
        a, r = rng.uniform(0, math.tau), rng.uniform(4, 44)
        k = rng.uniform(8, 16)
        m.ball((r * math.cos(a), r * math.sin(a), k * .4), (k, k * 1.1, k * .8), "heap", "rock", 5, 7, lumps=.14, seed=40 + i)

    def fall(t):
        k = min(1, t * 8 / 7)
        return dict(heap=(0, 0, 0, 0, 0, -40 * (1 - k)), low=(6 * k, 8 * k, 0), mid=(70 * k ** 1.5, 20 * k, 40 * k, 20 * k, 30 * k, -46 * k ** 2), top=(-60 * k ** 1.5, 74 * k ** 1.5, 0, -30 * k, -40 * k, -100 * k ** 2))
    m.anim("fall", 8, fall)


@model
def qdc_orecart(m):
    m.mat("iron", "metal", RUST, 1731, fine_paint=filth(1731, .5, .4)); m.mat("rock", "stone", ROCK, 1732); m.mat("wood", "bark", WOOD, 1733); m.mat("gem", "metal", GOLD, 1734)
    v = lambda k: [(-13 * k, -24 * k), (13 * k, -24 * k), (13 * k, 24 * k), (-13 * k, 24 * k)]
    m.box((-15, -26, 9), (15, 26, 34), "root", "iron", taper=1.16)
    m.box((-19, -31, 32), (19, 31, 36), "root", "iron", taper=1); m.box((-14, -27, 33), (14, 27, 37.5), "root", "rock", taper=.9)
    for x in (-15, 15):
        for y in (-17, 17):
            m.tube([(x - 2, y, 7, 7), (x + 2, y, 7, 7)], "root", "iron", 10)
    for x in (-15, 15):
        m.box((x - 1.6, -40, 0), (x + 1.6, 40, 2.4), "root", "iron", taper=1)
    for y in range(-34, 35, 17):
        m.box((-22, y - 3, 0), (22, y + 3, 1.6), "root", "wood", taper=1)
    rng = np.random.default_rng(4)
    for i in range(14):
        k = rng.uniform(4, 7.4)
        m.ball((rng.uniform(-10, 10), rng.uniform(-20, 20), 37 + rng.uniform(0, 5)), (k, k, k * .8), "root", "gem" if i % 4 == 0 else "rock", 4, 6, lumps=.16, seed=i)


@model
def qdc_pitprop(m):
    m.mat("wood", "bark", WOOD, 1741); m.mat("rope", "bark", ["#1c140c", "#46341f", "#6e5434", "#947650"], 1742); m.mat("lamp", "plain", ["#ffd070", "#fff6d0"], 1743, glow=("#fff0b0", 9)); m.mat("iron", "metal", IRON, 1744)
    m.tube([(0, 0, 0, 8), (.6, 0, 60, 7), (0, 0, 118, 7.6)], "root", "wood", 9); m.box((-9, -26, 112), (9, 26, 124), "root", "wood", taper=1)
    for y in (1, -1):
        m.tube([(0, y * 4, 88, 4), (0, y * 22, 114, 4)], "root", "wood", 7)
    m.tube([(0, 0, 58, 8.6), (0, 0, 66, 8.4)], "root", "rope", 9)
    m.tube([(7, 0, 74, 1), (14, 0, 76, 1), (14, 0, 72, .8)], "root", "iron", 5); m.ball((14, 0, 65), (4, 4, 5.4), "root", "lamp", 6, 8); m.tube([(14, 0, 70, 4), (14, 0, 73, 1.4)], "root", "iron", 8)


@model
def qdc_anvil(m):
    m.mat("iron", "metal", IRON, 1751); m.mat("wood", "bark", WOOD, 1752); m.mat("hot", "plain", ["#c03808", "#ff9020", "#ffd870"], 1753, glow=("#ffb040", 9))
    m.tube([(0, 0, 0, 14), (0, 0, 18, 12.6)], "root", "wood", 11)
    m.box((-7, -10, 18), (7, 10, 22), "root", "iron", taper=.8); m.box((-4, -6, 22), (4, 6, 27), "root", "iron", taper=1); m.box((-7, -14, 27), (7, 13, 36), "root", "iron", taper=1.06)
    m.tube([(0, 12, 32, 5), (0, 20, 33, 3.4), (0, 27, 34, .4)], "root", "iron", 8); m.box((-2, -9, 36), (2, 8, 38.6), "root", "hot", taper=.9)
    m.tube([(3, -4, 38, 1), (16, -16, 40, 1)], "root", "wood", 6); m.box((-3, -7, 36), (5, 0, 42), "root", "iron", turn=(0, 0, 45), taper=1)


@model
def qdc_goldpile(m):
    m.mat("gold", "metal", GOLD, 1761); m.mat("wood", "bark", WOOD, 1762); m.mat("gem", "plain", ["#1040a0", "#4090ff", "#c0e0ff"], 1763, glow=("#80c0ff", 7))
    m.ball((0, 0, 0), (24, 30, 13), "root", "gold", 8, 15, lumps=.05)
    rng = np.random.default_rng(6)
    for i in range(46):
        a, r = rng.uniform(0, math.tau), math.sqrt(rng.uniform(0, 1.5))
        x, y = 22 * r * math.cos(a), 28 * r * math.sin(a)
        z = max(.6, 13 * math.sqrt(max(0, 1 - min(1, r * r))))
        m.tube([(x, y, z, 2.6), (x + rng.uniform(-.5, .5), y + rng.uniform(-.5, .5), z + .9, 2.6)], "root", "gold", 7)
    for x, y, z in ((8, 6, 11), (-6, -12, 11), (14, -10, 6)):
        m.ball((x, y, z), 2.8, "root", "gem", 4, 6)


@model
def qdc_saltspire(m):
    m.mat("salt", "stone", SALT, 1771); m.mat("pink", "stone", ["#6a4a48", "#a07a76", "#ccaaa4", "#ecd6d0"], 1772)
    rng = np.random.default_rng(12)
    for i in range(13):
        a, r = rng.uniform(0, math.tau), rng.uniform(0, 15)
        x, y, h, w = r * math.cos(a), r * math.sin(a), rng.uniform(16, 66) * (1.2 - r / 22), rng.uniform(3.4, 8)
        lx, ly = x * .5 + rng.uniform(-4, 4), y * .5 + rng.uniform(-4, 4)
        m.tube([(x, y, 0, w), (x + lx * .6, y + ly * .6, h * .6, w * .8), (x + lx, y + ly, h, .2)], "root", "salt" if i % 3 else "pink", 5, smooth=False)


@model
def qdc_fishrack(m):
    m.mat("wood", "bark", PLANK, 1781); m.mat("fish", "scales", ["#3a3834", "#7a746a", "#b4ac9e", "#ddd6ca"], 1782); m.mat("salt", "stone", SALT, 1783)
    for y in (-34, 34):
        for x in (-11, 11):
            m.tube([(x, y, 0, 2.4), (-x * .3, y, 62, 2)], "root", "wood", 6)
    for z in (36, 58):
        m.tube([(0, -40, z, 1.8), (0, 40, z, 1.8)], "root", "wood", 6)
    rng = np.random.default_rng(2)
    for z in (36, 58):
        for i in range(7):
            y = -30 + i * 10 + rng.uniform(-2, 2)
            l = rng.uniform(12, 18)
            m.tube([(1, y, z - 1, .6), (1.4, y, z - l * .3, 2.8), (1, y, z - l * .75, 1.6), (1, y, z - l, .6), (1, y, z - l - 4, 2.6)], "root", "fish", 7, flat=.4, up=(1, 0, 0))
    m.ball((0, 0, 0), (13, 30, 5), "root", "salt", 6, 12, lumps=.06)


@model
def qdc_delve1(m):
    """A stair going down between two stones, and a third across the top."""
    m.mat("stone", "stone", ["#17171b", "#34343c", "#56565f", "#7c7c85"], 1791); m.mat("black", "plain", ["#010102", "#040308"], 1792); m.mat("moss", "scales", ["#0c1408", "#22321a", "#3c5230", "#5c7448"], 1793)
    m.mat("flame", "plain", ["#c03808", "#ff9020", "#ffd870"], 1794, glow=("#ffb040", 9)); m.mat("wood", "bark", WOOD, 1795); m.mat("skull", "bone", OLD_BONE, 1796, fine_paint=skull_paint()); m.mat("bone", "bone", OLD_BONE, 1797)
    m.box((-34, -30, .3), (40, 30, 1.2), "root", "black", taper=1)
    for i in range(5):
        k = 1 - i * .16
        m.box((14 - i * 12, -27, .6), (26 - i * 12, 27, 2.4 + 4 * k), "root", "stone", taper=1)
    for y in (1, -1):
        m.box((-40, y * 38 - 11, 0), (-14, y * 38 + 11, 84), "root", "stone", taper=.84, turn=(0, 0, y * 5)); m.box((-40, y * 36 - 7, 0), (36, y * 36 + 7, 13), "root", "stone", taper=.9)
        m.ball((-26, y * 47, 0), (15, 9, 12), "root", "moss", 6, 9, lumps=.08); m.tube([(-6, y * 38, 0, 2), (-4, y * 38, 48, 1.6)], "root", "wood", 6); m.ball((-4, y * 38, 53), (3.4, 3.4, 6.4), "root", "flame", 6, 8)
    m.box((-44, -54, 82), (-8, 54, 100), "root", "stone", taper=.94, turn=(3, 0, 2)); m.box((-40, -30, 0), (-34, 30, 84), "root", "black", taper=1)
    skull(m, (-10, 0, 91), (0, 14, 0), 1.7, "root", "skull", "bone", jaw=22, lat=9, lon=12)


@model
def qdc_delve2(m):
    """A shaft with a frame over it, a wheel on top, and a lamp left lit."""
    m.mat("wood", "bark", WOOD, 1801); m.mat("black", "plain", ["#010102", "#040308"], 1802); m.mat("iron", "metal", RUST, 1803); m.mat("rock", "stone", ROCK, 1804); m.mat("lamp", "plain", ["#ffd070", "#fff6d0"], 1805, glow=("#fff0b0", 9)); m.mat("rope", "bark", ["#1c140c", "#46341f", "#6e5434", "#947650"], 1806)
    m.box((-32, -32, .3), (32, 32, 1.4), "root", "black", taper=1)
    for a, b in (((-40, -40), (40, -30)), ((-40, 30), (40, 40)), ((-40, -30), (-30, 30)), ((30, -30), (40, 30))):
        m.box((*a, 0), (*b, 10), "root", "wood", taper=1)
    for x in (1, -1):
        for y in (1, -1):
            m.tube([(x * 36, y * 36, 0, 5), (x * 14, y * 8, 112, 4)], "root", "wood", 8)
    m.box((-20, -14, 108), (20, 14, 116), "root", "wood", taper=1)
    m.tube([(17 * math.cos(a), 0, 128 + 17 * math.sin(a), 2) for a in np.linspace(0, math.tau, 17)], "root", "iron", 6, smooth=False)
    for i in range(6):
        a = i * math.pi / 6 * 2
        m.tube([(0, 0, 128, 1.4), (17 * math.cos(a), 0, 128 + 17 * math.sin(a), 1.2)], "root", "iron", 5)
    m.tube([(0, 0, 112, 1), (0, 0, 2, 1)], "root", "rope", 5); m.tube([(0, -5, 128, 2.4), (0, 5, 128, 2.4)], "root", "iron", 7)
    for y in (-30, 30):
        m.tube([(-27, y * .72, 40, 1), (-27, y * .72, 34, 1)], "root", "iron", 5); m.ball((-28, y * .72, 30), (4.6, 4.6, 6), "root", "lamp", 6, 8)
    rng = np.random.default_rng(9)
    for i in range(16):
        a = rng.uniform(0, math.tau); k = rng.uniform(6, 13)
        m.ball((50 * math.cos(a), 50 * math.sin(a), 2), (k, k, k * .8), "root", "rock", 5, 7, lumps=.14, seed=i)
        if abs(a - math.pi * 1.5) < .5:
            m.parts.pop()


# --- the Meridian ------------------------------------------------------------------
def hullshape(m, bone, z=0.0, k=1.0, holes=True):
    """A ship, no longer at sea. Bow behind, stern in front; the middle of the keel is at (0, 0, z)."""
    m.mat("plank", "bark", PLANK, 1901, fine_paint=filth(1901, .5, .3)); m.mat("beam", "bark", WOOD, 1902, fine_paint=filth(1902, .3, .5)); m.mat("crust", "stone", SALT, 1903); m.mat("black", "plain", ["#020102", "#080404"], 1904)
    m.mat("iron", "metal", RUST, 1905); m.mat("sail", "cloth", ["#3a332c", "#6c6254", "#988c78", "#beb29a"], 1906); m.mat("lamp", "plain", ["#ff9050", "#ffe0a0"], 1907, glow=("#ffc070", 9))
    stations = ((-178, 4, 40), (-150, 30, 30), (-105, 56, 20), (-50, 70, 12), (10, 74, 8), (70, 70, 8), (118, 60, 14), (134, 52, 20))
    across = 9
    rows = []
    for x, half, low in stations:                             # one skin, from rail to rail under the keel
        top = 84 + (26 if x > 90 else 0) + (18 if x < -120 else 0)
        row = []
        for i in range(across * 2 + 1):
            t = i / across - 1
            row.append((x * k, math.copysign(half * abs(math.sin(t * math.pi / 2)) ** .8, t) * k, z + (low + (top - low) * abs(t) ** 2.2) * k))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):                           # strakes, so that it has edges to catch the light
        for i in range(across * 2):
            p, q, u, v = (np.array(w) for w in (a[i], a[i + 1], b[i], b[i + 1]))
            m.tube([(*((p + q) / 2), np.linalg.norm(p - q) * .56), (*((u + v) / 2), np.linalg.norm(u - v) * .56)], bone, "plank", 6, flat=.34, up=tuple(np.cross(u - p, q - p) / (np.linalg.norm(np.cross(u - p, q - p)) + 1e-6)), cap=(False, False), smooth=False)
    for x, half, low in stations[1:-1]:                          # ribs outside, a wale along each side
        top = 84
        for y in (-1, 1):
            m.tube([(x * k, y * half * .5 * k, z + (low - 2) * k, 4 * k), (x * k, y * (half + 2) * k, z + 44 * k, 4.4 * k), (x * k, y * (half + 3) * k, z + (top + 10) * k, 4 * k)], bone, "beam", 6)
    for y in (-1, 1):
        for h, r in ((52, 4), (86, 5)):
            m.tube([(x * k, y * (half + 2) * k, z + (h + (24 if x > 90 and h > 60 else 0)) * k, r * k) for x, half, _ in stations], bone, "beam", 6)
        for x in (-70, -30, 10, 50, 90):                       # ports, open, and what is in them
            m.box((x * k - 9 * k, y * 71 * k - 6 * k, z + 58 * k), (x * k + 9 * k, y * 71 * k + 6 * k, z + 76 * k), bone, "black", taper=1)
            m.tube([(x * k, y * 66 * k, z + 67 * k, 5 * k), (x * k, y * 92 * k, z + 67 * k, 5.4 * k), (x * k, y * 94 * k, z + 67 * k, 6.4 * k)], bone, "iron", 8)
    m.box((-140 * k, -52 * k, z + 74 * k), (112 * k, 52 * k, z + 80 * k), bone, "plank", taper=1)
    m.box((92 * k, -56 * k, z + 80 * k), (134 * k, 56 * k, z + 108 * k), bone, "plank", taper=1)
    for y in (-26, 0, 26):                                      # the cabin windows, lit
        m.box((131 * k, (y - 9) * k, z + 84 * k), (137 * k, (y + 9) * k, z + 100 * k), bone, "lamp", taper=1)
    m.box((-20 * k, -16 * k, z + 79 * k), (20 * k, 16 * k, z + 82 * k), bone, "black", taper=1)
    m.tube([(40 * k, 0, z + 76 * k, 8 * k), (30 * k, 4 * k, z + 196 * k, 6 * k), (26 * k, 8 * k, z + 232 * k, 3 * k)], bone, "beam", 8)
    m.tube([(-86 * k, 0, z + 76 * k, 7 * k), (-96 * k, -4 * k, z + 140 * k, 6 * k), (-92 * k, -4 * k, z + 150 * k, 1 * k)], bone, "beam", 8)
    m.tube([(34 * k, -62 * k, z + 172 * k, 4 * k), (32 * k, 66 * k, z + 158 * k, 4 * k)], bone, "beam", 6)
    cloth(m, [(32 * k, -56 * k, z + 170 * k), (30 * k, 0, z + 162 * k), (30 * k, 60 * k, z + 156 * k)], 74 * k, bone, "sail", 7, 11, 6)
    rng = np.random.default_rng(12)
    for i in range(26):                                        # what grows on it
        x = rng.uniform(-130, 110); y = rng.choice((-1, 1)); a = rng.uniform(.2, .9)
        r = rng.uniform(4, 11)
        m.ball((x * k, y * 70 * a ** .4 * k, z + (14 + 60 * a ** 2) * k), (r * k, r * .6 * k, r * k), bone, "crust", 5, 7, lumps=.2, seed=60 + i)
    if holes:
        m.box((-84 * k, 69 * k, z + 22 * k), (-52 * k, 76 * k, z + 48 * k), bone, "black", taper=.8)


@model
def qdc_hulk(m):
    """A spare. frames: 0 whole, 1-8 not."""
    m.bone("fore", "root", (-60, 0, 0))
    hullshape(m, "root", -24)
    m.anim("fall", 9, lambda t: dict(root=(0 if t == 0 else 24 * min(1, t * 9 / 8), 0, 0, 0, 0, -78 * min(1, t * 9 / 8) ** 1.6)))


def crab(m, dressed):
    m.mat("shell", "stone", ["#1c0608", "#4c1614", "#7c3024", "#a8523a", "#cc8a66"], 1911, fine_paint=filth(1911, .35, .3)); m.mat("leg", "scales", ["#200a08", "#54201a", "#8a4230", "#b87050"], 1912, fine_paint=filth(1912, .3, .4))
    m.mat("flesh", "muscle", ["#3a1218", "#7c3a40", "#b8706c", "#e0a698"], 1913); m.mat("eye", "plain", ["#201008", "#c8a040", "#ffe890"], 1914, glow=("#ffd860", 7)); m.mat("claw", "bone", ["#2c1410", "#6c3c2c", "#b07c5c", "#e0c0a0"], 1915, fine_paint=filth(1915, .5, 0)); m.mat("salt", "stone", SALT, 1916)
    m.bone("body", "root", (0, 0, 46)); m.bone("hull", "body", (-30, 0, 60))
    # the front of her: broad plates, one over another
    for x, z, rx, ry, rz, p in ((20, 40, 58, 74, 34, 6), (52, 42, 46, 66, 30, -4), (82, 38, 32, 50, 24, -16)):
        m.ball((x, 0, z), (rx, ry, rz), "body", "shell", 9, 18, lumps=.05, seed=int(x), turn=(0, p, 0))
    m.ball((60, 0, 24), (50, 52, 22), "body", "flesh", 7, 14, lumps=.06, seed=3)
    spikes(m, "body", (56, 0, 50), 36, 15, 14, "claw", 21, .5)
    for i in range(9):
        a = (i - 4) * .3
        m.tube([(96 + 8 * math.cos(a), 44 * math.sin(a), 46, 6), (114 + 6 * math.cos(a), 54 * math.sin(a), 54, .5)], "body", "claw", 5)
    for i, y in enumerate((-16, -8, 0, 8, 16)):                 # her mouth is mostly hands
        m.tube([(100, y, 24, 5), (116, y * 1.2, 16, 4), (118, y * .6, 0, .6)], "body", "flesh", 6)
    for sd, y in (("l", 1), ("r", -1)):
        m.bone("eye" + sd, "body", (98, y * 18, 50))
        m.tube([(94, y * 16, 46, 6), (110, y * 22, 72, 4.4), (114, y * 24, 84, 4)], "eye" + sd, "leg", 8); m.ball((116, y * 24, 90), (10, 9, 10), "eye" + sd, "eye", 8, 12)
        m.tube([(104, y * 8, 46, 2.4), (150, y * 30, 84, 1.6), (196, y * 64, 70, .3)], "eye" + sd, "leg", 5)
        for i in range(3):
            a = math.radians(42 + i * 40)
            dx, dy = math.cos(a), math.sin(a) * y
            b = f"leg{sd}{i}"
            m.bone(b, "body", (30 + dx * 46, dy * 60, 34)); m.bone(b + "b", b, (30 + dx * 118, dy * 132, 84))
            m.tube([(26 + dx * 40, dy * 52, 32, 15), (30 + dx * 78, dy * 92, 62, 17), (30 + dx * 118, dy * 132, 86, 11), (30 + dx * 124, dy * 138, 88, 15)], b, "leg", 10)
            m.tube([(30 + dx * 118, dy * 132, 88, 12), (30 + dx * 142, dy * 158, 50, 15), (30 + dx * 156, dy * 172, 8, 8), (30 + dx * 166, dy * 184, -24, .8)], b + "b", "leg", 10)
            for j in range(4):
                f = (j + .6) / 4.6
                p = np.array((30 + dx * (124 + 34 * f), dy * (140 + 34 * f), 80 - 78 * f))
                m.tube([(*p, 5), (*(p + np.array((dx * 16, dy * 16, 8))), .4)], b + "b", "claw", 5)
        g = 1.32 if y < 0 else 1.0                              # one of them is the big one
        m.bone("claw" + sd, "body", (84, y * 56, 34)); m.bone("grip" + sd, "claw" + sd, (150, y * 88, 34)); m.bone("pinc" + sd, "grip" + sd, (182, y * 92, 40))
        m.tube([(76, y * 46, 34, 14), (108, y * 76, 48, 18 * g), (146, y * 88, 38, 14 * g)], "claw" + sd, "leg", 10)
        m.ball((172, y * 88, 34), (38 * g, 25 * g, 28 * g), "grip" + sd, "shell", 9, 14, lumps=.07, seed=31)
        m.tube([(188, y * 84, 24, 19 * g), (224, y * 78, 16, 14 * g), (258 + 16 * (g - 1) * 3, y * 60, 20, 1)], "grip" + sd, "claw", 9)
        m.tube([(186, y * 94, 48, 14 * g), (222, y * 92, 54, 11 * g), (256 + 16 * (g - 1) * 3, y * 66, 30, 1)], "pinc" + sd, "claw", 9)
        for j in range(5):
            m.tube([(204 + j * 10, y * (84 - j * 3), 28, 4 * g), (204 + j * 10, y * (84 - j * 3), 40, .4)], "grip" + sd, "claw", 5)
        spikes(m, "grip" + sd, (166, y * 88, 48), 20 * g, 9, 8, "claw", 15 * g, .4)
    rng = np.random.default_rng(5)
    for i in range(18):
        a = rng.uniform(0, math.tau); r = rng.uniform(4, 9)
        m.ball((44 + 44 * math.cos(a), 54 * math.sin(a), 58 + rng.uniform(-6, 6)), (r, r, r), "body", "salt", 5, 7, lumps=.2, seed=80 + i)
    if dressed:
        n = len(m.parts)
        hullshape(m, "hull", 52, .98, False)
        for p in m.parts[n:]:                                   # it sits well back on her
            p[1][:, 0] -= 74
    else:
        for i in range(8):                                      # the rest of her, which nobody was meant to see
            t = i / 7
            m.ball((-4 - 108 * math.sin(t * 2.3), 34 * math.sin(t * 3.4), 44 + 26 * math.sin(t * 2)), (34 * (1 - .74 * t), 32 * (1 - .74 * t), 30 * (1 - .72 * t)), "hull", "flesh", 8, 12, lumps=.08, seed=90 + i)

    def legs(f, t, k, lift=0.0):
        for sd, y in (("l", 1), ("r", -1)):
            for i in range(3):
                p = i * .33 + (.5 if y < 0 else 0)
                f["leg" + sd + str(i)] = (y * (14 * k * max(0, W(t, 1, p)) + lift), 0, 15 * k * W(t, 1, p + .25))
        return f

    def arms(f, l, r, out=0.0, up=0.0, bite=0.0):
        f.update(clawl=(0, -up, 10 + out + l), clawr=(0, -up, -10 - out - r), pincl=(0, -34 * bite, 0), pincr=(0, -40 * bite, 0))
        return f
    def fold(k, f):                                            # everything drawn in, under the boat
        f = dict(f)
        for sd, y in (("l", 1), ("r", -1)):
            for i in range(3):
                f["leg" + sd + str(i)] = (-y * 26 * k, 0, y * (58 - i * 40) * k); f["leg" + sd + str(i) + "b"] = (-y * 74 * k, 0, 0)
            f["claw" + sd] = (0, 30 * k, y * 78 * k); f["grip" + sd] = (0, 0, y * 60 * k); f["eye" + sd] = (0, -70 * k, 0)
        f["root"] = (0, 0, 0, 0, 0, -76 * k)
        f["body"] = (0, 0, 0, -56 * k, 0, 0)
        return f
    m.anim("hid", 1, lambda t: fold(1, {}))
    m.anim("rise", 8, lambda t: fold(1 - min(1, t * 1.15) ** 1.5, {}))
    m.anim("stand", 8, lambda t: legs(arms(dict(body=(0, 1.6 * W(t), 0, 0, 0, 3 * W(t)), hull=(2 * W(t, 1, .2), 0, 0), eyel=(0, 8 * W(t), 0), eyer=(0, 8 * W(t, 1, .4), 0)), 5 * W(t), 5 * W(t, 1, .3), 0, 4, .4 + .3 * W(t)), t, .12))
    m.anim("walk", 8, lambda t: legs(arms(dict(body=(3 * W(t, 2), 0, 0, 0, 0, 5 * W(t, 2)), hull=(-4 * W(t, 2, .15), 2 * W(t, 2), 0)), 8 * W(t), 8 * W(t, 1, .5), 12, 10, .5), t, 1.3))

    def snap(t):
        up, dn = min(1, t * 2), min(1, max(0, (t - .5) * 6))
        return legs(arms(dict(body=(0, -14 * up + 26 * dn, 16 * up - 30 * dn, -14 * up + 44 * dn, 0, 12 * up - 14 * dn), hull=(0, 6 * up - 10 * dn, 0)), 20 * up - 26 * dn, 46 * up - 74 * dn, 0, 46 * up - 50 * dn, up * (1 - dn)), 0, 0)
    m.anim("snap", 8, snap)

    def stomp(t):
        up, dn = min(1, t * 1.8), min(1, max(0, (t - .6) * 7))
        k = up * (1 - dn)
        f = arms(dict(body=(0, -24 * k + 6 * dn, 0, -10 * k, 0, 40 * k - 16 * dn), hull=(0, 12 * k - 12 * dn, 0)), 0, 0, 34 * k, 60 * k, k)
        for sd, y in (("l", 1), ("r", -1)):
            f["leg" + sd + "0"] = (y * 52 * k, 0, y * -10 * k); f["leg" + sd + "0b"] = (y * 30 * k, 0, 0)
        return f
    m.anim("stomp", 8, stomp)
    m.anim("broad", 8, lambda t: legs(arms(dict(body=(-9 * S(t), 0, 0, 0, 0, -14 * S(t)), hull=(14 * S(t) * (1 if t < .6 else -.8), 0, 0)), 0, 0, 20 * S(t), 0, .2), 0, 0, 6 * S(t)))
    m.anim("burrow", 8, lambda t: dict(fold(min(1, t * 1.6), {}), root=(0, -16 * S(t), 0, 0, 0, -76 * min(1, t * 1.6))))

    def die(t):
        a, b = min(1, t * 2.2), max(0, (t - .4) / .6)
        f = legs(arms(dict(body=(24 * W(a * .5) - 14 * b, -20 * S(a) + 10 * b, 0, 0, 0, 24 * S(a) - 52 * b), hull=(50 * b, 16 * b, 0, 0, 0, -20 * b), eyel=(0, 80 * b, 0), eyer=(0, 60 * b, 0)), 30 * S(a), 30 * S(a), 40 * b, 60 * S(a) - 24 * b, 1 - b), 0, 0)
        for sd, y in (("l", 1), ("r", -1)):
            for i in range(3):
                f["leg" + sd + str(i)] = (y * (30 * S(a) - 6 * b), 0, y * 14 * b * (i - 1)); f["leg" + sd + str(i) + "b"] = (-y * 66 * b, 0, 0)
        return f
    m.anim("die", 12, die)


@model
def qdc_meridian(m):
    crab(m, True)


@model
def qdc_meridian0(m):
    crab(m, False)


if __name__ == "__main__":
    mm.main()
