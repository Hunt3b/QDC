#!/usr/bin/env python3
"""What lives in the place that isn't on the signposts, and what stands about there.

    python3 tools/make_far.py              all of them, into qdc/progs
    python3 tools/make_far.py -p out.png   and draw a picture of them

The monsters use the same frames as those in make_models.py.
"""
import math

import numpy as np

import make_flock as mf
import make_models as mm
from bodies import BONE, OLD_BONE, RAW, cloth, hand, long_bone, ribcage, skull, skull_paint, spine
from make_models import W, curl, model, monster_anims, tentacle

mm.MODELS.clear()
S = lambda t: math.sin(t * math.pi)
DROWNED = ["#0a1010", "#24322f", "#46584f", "#6f8272", "#98a88e"]
BRASS = ["#0c0a05", "#33270f", "#63501f", "#96803a", "#c4b068"]
KELP = ["#05080a", "#101c14", "#1f331f", "#34502c", "#566e38"]
SHELL = ["#15120e", "#4a4438", "#8c8470", "#beb69c", "#e0dac0"]
CANVAS = ["#0e0b07", "#30281b", "#5c4e36", "#867352", "#a89470"]
IRON = ["#0a0807", "#231c18", "#43342a", "#6b4a34", "#8a6444"]
GLOW = ["#1fb8a0", "#a0ffe8"]


def barnacles(m, bone, at, r, n, seed, mat="shell"):
    """Little cones, all over one side of something."""
    rng = np.random.default_rng(seed)
    for _ in range(n):
        v = rng.normal(0, 1, 3)
        v /= np.linalg.norm(v)
        p = np.array(at) + v * np.array(r)
        q = rng.uniform(.7, 1.6)
        m.tube([(*(p - v * q * .6), q * 1.3), (*(p + v * q * .9), q * .75), (*(p + v * q * .7), q * .3)], bone, mat, 6, smooth=False)


def weed(m, bone, at, n, long, seed, spread=4.0, mat="kelp", down=-1):
    """Strands of it, hanging, or standing if down is 1."""
    rng = np.random.default_rng(seed)
    for _ in range(n):
        o = np.array(at) + rng.normal(0, 1, 3) * (spread * .4, spread, 1)
        l = long * rng.uniform(.6, 1.15)
        k = rng.uniform(0, 6)
        m.tube([(*(o + (math.sin(k + t * 5) * 1.6 * t, math.cos(k + t * 4) * 1.6 * t, down * l * t)), 1.5 * (1 - t * .8)) for t in (0, .35, .7, 1)], bone, mat, 4, flat=.3)


def stride(f, t, k):
    for s, p in (("l", 0), ("r", .5)):
        f["leg" + s] = (0, -30 * k * W(t, 1, p), 0)
        f["shin" + s] = (0, 34 * k * max(0, W(t, 1, p + .3)), 0)
    return f


@model
def qdc_hand(m):
    """One of the crew. The coat is all that holds it together."""
    m.fine = 1.0
    m.mat("skin", "flesh", DROWNED, 701); m.mat("raw", "muscle", RAW, 702); m.mat("coat", "cloth", ["#06080c", "#141b26", "#26323f", "#3f4d58"], 703); m.mat("bone", "bone", OLD_BONE, 704)
    m.mat("skull", "bone", OLD_BONE, 705, fine_paint=skull_paint()); m.mat("ember", "plain", GLOW, 706, glow=("#a0ffe8", 9)); m.mat("shell", "bone", SHELL, 707); m.mat("kelp", "leaf", KELP, 708)
    m.mat("wood", "wood", ["#0e0906", "#2c1c10", "#4c331d", "#6b4c2c"], 709); m.mat("iron", "worn", IRON, 710)
    m.bone("hips", "root", (0, 0, -1)); m.bone("chest", "hips", (0, 0, 3)); m.bone("head", "chest", (2, 0, 22))
    m.ball((0, 0, 0), (4.2, 5, 3.6), "hips", "skin", 7, 10)
    m.tube([(0, 0, 1, 3.6), (.6, 0, 6, 3.9), (0, 0, 12, 5.6), (0, 0, 18, 4.4), (1, 0, 21, 2)], "chest", "skin", 11, flat=.68, up=(1, 0, 0))
    ribcage(m, "chest", r=1.08, n=8, thick=.55)
    m.ball((2.6, 0, 5), (2.8, 3.4, 4), "chest", "raw", 6, 9, lumps=.16, seed=3)
    skull(m, (3.2, 0, 26), (-8, 0, 0), 1.08, "head", "skull", "bone", jaw=26, eyes="ember")
    m.tube([(1.4, 0, 20, 2), (2, 0, 23, 1.8)], "chest", "raw", 7)
    weed(m, "head", (0, 0, 29), 12, 14, 4, 2.8)
    # the coat: open at the front, and most of it still buttoned to him
    cloth(m, [(4.4, -5.4, 18), (0, -7.4, 18), (-4, -5, 19), (-4.8, 0, 19.6), (-4, 5, 19), (0, 7.4, 18), (4.4, 5.4, 18)], 32, "chest", "coat", 7, 15, 6)
    cloth(m, [(4.8, 2.6, 19), (3, 6.4, 19), (-3.4, 6, 20), (-3.4, -6, 20), (3, -6.4, 19), (4.8, -2.6, 19)], 6, "chest", "coat", 8, 13, 3)
    barnacles(m, "chest", (-1, 3, 14), (4.6, 5.4, 6), 13, 5)
    barnacles(m, "head", (1.6, 1.4, 27), (4.2, 3.6, 4), 7, 6)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("leg" + s, "hips", (0, y * 3, -1)); m.bone("shin" + s, "leg" + s, (.6, y * 3.4, -12))
        m.tube([(0, y * 2.8, 0, 3), (.6, y * 3.4, -6, 2.6), (.6, y * 3.4, -12, 2)], "leg" + s, "coat", 8)
        m.tube([(.6, y * 3.4, -11.4, 2.1), (0, y * 3.6, -17, 1.8), (-.4, y * 3.6, -22, 1.4)], "shin" + s, "skin" if y > 0 else "bone", 7)
        m.tube([(-1.4, y * 3.6, -22.6, 1.4), (2, y * 3.8, -22.8, 1.5), (5.2, y * 4, -23.3, .7)], "shin" + s, "raw" if y < 0 else "iron", 6)
        m.bone("arm" + s, "chest", (0, y * 6.6, 17)); m.bone("fore" + s, "arm" + s, (0, y * 8.4, 7.4))
        m.tube([(0, y * 6.4, 17.4, 2.4), (.2, y * 7.8, 12, 2.2), (0, y * 8.4, 7, 1.8)], "arm" + s, "coat", 8)
        m.tube([(0, y * 8.4, 8, 1.7), (2, y * 8.6, 3, 1.5), (4.4, y * 8.4, -1.4, 1.1)], "fore" + s, "skin", 7)
        hand(m, (5, y * 8.4, -2), "fore" + s, "skin", y, r=.42)
    barnacles(m, "armr", (0, -8, 13), (2.4, 2.4, 5), 7, 9)
    # a boathook
    m.tube([(-9, -8.4, -8, .7), (5, -8.4, -1.6, .75), (25, -8.4, 7.6, .7)], "forer", "wood", 6)
    m.tube([(24, -8.4, 7, 1.0), (30, -8.4, 10, .8), (34, -8.4, 11.6, .12)], "forer", "iron", 5)
    m.tube([(28, -8.4, 9, .9), (31.4, -8.4, 5.6, .8), (30, -8.4, 2, .7), (26.6, -8.4, 1.6, .12)], "forer", "iron", 5)
    monster_anims(m,
        lambda t: stride(dict(hips=(0, 4 * W(t), 0), chest=(3 * W(t), 8, 0), head=(12 * W(t, 1, .2), 6, 9 * W(t, 1, .4)), arml=(0, -8 + 4 * W(t), 0), armr=(0, -10, 0)), t, .05),
        lambda t: stride(dict(hips=(5 * W(t), 0, 0, 0, 0, abs(W(t))), chest=(-6 * W(t), 18, 9 * W(t)), head=(10 * W(t, 1, .1), -14, 0), arml=(-8, -62 + 14 * W(t), 0), armr=(6, -34 - 12 * W(t), 0), forel=(0, -24, 0)), t, .9),
        lambda t: stride(dict(chest=(0, -16 * S(min(1, t * 2)) + 34 * S(max(0, t - .35) / .65), 34 * S(min(1, t * 2)) - 40 * S(max(0, t - .35) / .65)), armr=(0, -130 * min(1, t * 2.6) + 120 * min(1, max(0, t - .38) * 5), 0), arml=(-12, -50 * S(t), 0), head=(0, -10 * S(t), 0)), t, .2),
        lambda t: stride(dict(chest=(16 * S(t), -26 * S(t), 20 * S(t)), head=(34 * S(t), -20 * S(t), 0), arml=(-50 * S(t), -20, 0), armr=(30 * S(t), -20, 0)), t, .2),
        lambda t: dict(root=(0, 0, 0, 0, 0, -18 * min(1, t * 1.4) ** 1.4), hips=(0, -78 * min(1, t * 1.5), 10 * t), chest=(0, -14 * S(t), 18 * t), legl=(0, 60 * S(t) - 6 * t, 0), legr=(0, 40 * S(t) + 10 * t, 0), arml=(-80 * t, 0, 0), armr=(70 * t, 0, 0), head=(50 * t, 0, 30 * t)))


@model
def qdc_lure(m):
    """All mouth. It lies under the sand with only its light showing."""
    m.fine = 1.1
    m.mat("hide", "flesh", ["#06080a", "#161c20", "#2c3536", "#4a5550", "#6c7668"], 721); m.mat("belly", "flesh", ["#1a1410", "#54463a", "#94806a", "#c0ac90"], 722); m.mat("maw", "muscle", RAW, 723); m.mat("fang", "bone", BONE, 724)
    m.mat("lamp", "plain", ["#58e8c8", "#e0fff4"], 725, glow=("#e0fff4", 5)); m.mat("eye", "plain", ["#d8c060", "#fff0a0"], 726, glow=("#fff0a0", 9)); m.mat("black", "plain", ["#020102", "#0a0405"], 727); m.mat("shell", "bone", SHELL, 728); m.mat("fin", "cloth", ["#0a0c0e", "#222a2a", "#404a44", "#5e6456"], 729)
    m.bone("body", "root", (0, 0, -6)); m.bone("jaw", "body", (-4, 0, -9)); m.bone("top", "body", (-6, 0, -2)); m.bone("tail", "body", (-18, 0, -8)); m.bone("tail2", "tail", (-34, 0, -10)); m.bone("rod", "top", (8, 0, 12)); m.bone("rod2", "rod", (18, 0, 30))
    m.tube([(-22, 0, -8, 5), (-12, 0, -4, 12), (-2, 0, -2, 15), (4, 0, -3, 13)], "body", "hide", 14, flat=.8, up=(0, 0, 1))
    m.tube([(-4, 0, 1, 14), (8, 0, 5, 14.6), (18, 0, 5, 11), (25, 0, 1.6, 5)], "top", "hide", 14, flat=.62, up=(0, 0, 1))
    m.tube([(-3, 0, -9, 12), (8, 0, -13.6, 14), (18, 0, -14.4, 12), (28, 0, -12, 6)], "jaw", "belly", 14, flat=.4, up=(0, 0, 1))
    m.ball((9, 0, -5), (14, 11.4, 5.4), "body", "maw", 8, 12, lumps=.08, seed=2)
    rng = np.random.default_rng(7)
    for i in range(17):                      # needles, both ways
        a = (i - 8) / 8 * 1.9
        x, y = 8 + 17 * math.cos(a), 13.4 * math.sin(a)
        l = rng.uniform(6, 13)
        m.tube([(x, y, 2.4, .95), (x + 1.4, y * 1.04, 2.4 - l * .6, .6), (x + .4, y, 2.4 - l, .08)], "top", "fang", 4)
        if i < 16:
            a += .12
            x, y = 9 + 18.4 * math.cos(a), 13.6 * math.sin(a)
            l = rng.uniform(8, 15)
            m.tube([(x, y, -10.6, 1.0), (x + 1.6, y * 1.05, -10.6 + l * .6, .65), (x + .6, y, -10.6 + l, .08)], "jaw", "fang", 4)
    for y in (1, -1):
        m.ball((13, y * 9.6, 10.6), (3.4, 3, 3), "top", "hide", 6, 9)
        m.ball((14.8, y * 10.6, 11.2), 2.1, "top", "eye", 6, 8)
        m.ball((16.6, y * 11.2, 11.4), .9, "top", "black", 4, 5)
        # it walks on what were somebody's arms
        for s, x, q in (("f", 0, 0), ("b", -14, 1)):
            n = s + ("l" if y > 0 else "r")
            m.bone("arm" + n, "body", (x, y * 12, -6)); m.bone("fore" + n, "arm" + n, (x - 1, y * 20, -4))
            m.tube([(x, y * 10, -6, 4), (x, y * 15, -3, 3.4), (x - 1, y * 20, -4, 2.4)], "arm" + n, "hide", 8)
            m.tube([(x - 1, y * 20, -3.6, 2.5), (x + 1, y * 22.4, -12, 2), (x + 2, y * 22, -20, 1.5)], "fore" + n, "belly", 7)
            for k in range(4):
                m.tube([(x + 2, y * 22 + (k - 1.5), -20.4, .8), (x + 6, y * 22 + (k - 1.5) * 2.2, -22.6, .7), (x + 9, y * 22 + (k - 1.5) * 2.8, -23.6, .1)], "fore" + n, "fang", 4)
    m.tube([(-18, 0, -7, 6), (-26, 0, -9, 4.4), (-34, 0, -10, 3)], "tail", "hide", 9)
    m.tube([(-34, 0, -10, 3.1), (-44, 0, -10, 2), (-52, 0, -9, .6)], "tail2", "hide", 8)
    for b, x, h in (("tail2", -52, 16), ("tail2", -46, 11), ("tail", -30, 10), ("body", -12, 12)):
        m.add([(x + 9, 0, -7), (x, 0, -7 + h), (x - 8, 0, -7 + h * .75), (x - 3, 0, -10)], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], [(0, 1), (.4, 0), (1, .1), (.9, 1)], b, "fin")
    m.tube([(8, 0, 12, 1.4), (11, 0, 22, 1.1), (18, 0, 30, .9)], "rod", "hide", 6)
    m.tube([(18, 0, 30, .9), (27, 0, 33, .8), (33, 0, 29, .7)], "rod2", "hide", 6)
    m.ball((34, 0, 26), (2.9, 2.9, 3.6), "rod2", "lamp", 7, 9)
    for k in range(5):
        a = k * math.tau / 5
        m.tube([(34, 0, 23, .5), (34 + 2.4 * math.cos(a), 2.4 * math.sin(a), 19, .1)], "rod2", "hide", 3)
    barnacles(m, "body", (-8, 0, 0), (9, 11, 9), 14, 4)
    barnacles(m, "top", (4, 0, 7), (8, 11, 6), 9, 8)

    def crawl(f, t, k):
        for n, p in (("fl", 0), ("fr", .5), ("bl", .55), ("br", .05)):
            f["arm" + n] = (-8 * k * max(0, W(t, 1, p + .25)) * (1 if n[1] == "l" else -1), 0, 26 * k * W(t, 1, p))
        f["tail"] = (0, 0, 14 * k * W(t, 1, .2)); f["tail2"] = (0, 0, 20 * k * W(t, 1, .4))
        return f
    bob = lambda t, k=1: dict(rod=(4 * W(t) * k, 6 * W(t, 1, .2) * k, 8 * W(t, 1, .1) * k), rod2=(0, 10 * W(t, 1, .3) * k, 0))
    monster_anims(m,
        lambda t: crawl({**bob(t), "jaw": (0, 5 + 4 * W(t), 0), "top": (0, -3 * W(t), 0)}, t, .1),
        lambda t: crawl({**bob(t, 1.6), "root": (0, 0, 0, 0, 0, 1.4 * abs(W(t))), "body": (3 * W(t), 0, 6 * W(t)), "jaw": (0, 14 + 8 * W(t, 2), 0), "top": (0, -10 - 5 * W(t, 2), 0)}, t, 1.2),
        lambda t: crawl({**bob(t, 2), "body": (0, -20 * S(min(1, t * 1.7)), 0, 7 * S(t), 0, 3 * S(t)), "jaw": (0, 42 * S(min(1, t * 1.5)) if t < .62 else 0, 0), "top": (0, -46 * S(min(1, t * 1.5)) if t < .62 else 6, 0)}, t, .3),
        lambda t: crawl({**bob(t, 3), "body": (16 * S(t), 0, 18 * S(t)), "jaw": (0, 24 * S(t), 0), "top": (0, -20 * S(t), 0)}, t, .4),
        lambda t: crawl({"root": (150 * min(1, t * 1.4) ** 1.3, 0, 0, 0, 0, 12 * S(min(1, t * 1.4)) - 5 * t), "jaw": (0, 30 * t, 0), "top": (0, -20 * t, 0), "rod": (0, 70 * t, 40 * t), "rod2": (0, 50 * t, 0)}, t, 1 - t))


@model
def qdc_plumb(m):
    """Went down on a line to see what was at the bottom. Came back up the only way there was."""
    m.fine = 1.1
    m.mat("canvas", "cloth", CANVAS, 741); m.mat("brass", "worn", BRASS, 742); m.mat("glass", "plain", ["#0f6050", "#68f0d0"], 743, glow=("#68f0d0", 9)); m.mat("iron", "worn", IRON, 744); m.mat("shell", "bone", SHELL, 745)
    m.mat("kelp", "leaf", KELP, 746); m.mat("raw", "muscle", RAW, 747); m.mat("hose", "plain", ["#080605", "#1e1814", "#382e26"], 748); m.mat("bone", "bone", OLD_BONE, 749); m.mat("black", "plain", ["#020102", "#0a0405"], 750)
    m.bone("hips", "root", (0, 0, 4)); m.bone("chest", "hips", (0, 0, 10)); m.bone("head", "chest", (4, 0, 42))
    m.ball((0, 0, 5), (11, 13, 9), "hips", "canvas", 8, 12, lumps=.05)
    m.tube([(0, 0, 6, 12), (1, 0, 16, 14.6), (0, 0, 28, 16.6), (0, 0, 38, 13), (1, 0, 42, 9)], "chest", "canvas", 14, flat=.84, up=(1, 0, 0))
    for z, r in ((13, 14.6), (24, 16.4)):    # straps
        m.tube([(1, 0, z - 1.4, r), (1, 0, z + 1.4, r + .2)], "chest", "hose", 14, flat=.84, up=(1, 0, 0))
    m.tube([(1, 0, 37, 15), (1, 0, 40, 14), (2, 0, 42, 11)], "chest", "brass", 14, smooth=False)       # the collar
    for k in range(8):
        a = k * math.tau / 8 + .2
        m.ball((1 + 13.4 * math.cos(a), 13.4 * math.sin(a), 40.4), 1.2, "chest", "iron", 4, 6)
    m.box((10.6, -6, 20), (15.6, 6, 30), "chest", "iron")                                                # lead on the breast
    # the helmet, and what looks out of it
    m.ball((4, 0, 51), (10.6, 10.4, 11), "head", "brass", 11, 16)
    for a, z, r, b in ((0, 51, 5.4, 9.6), (78, 51, 3.8, 9.4), (-78, 51, 3.8, 9.4), (0, 60, 3, 8)):
        c, s = math.cos(math.radians(a)), math.sin(math.radians(a))
        up = .55 if z > 55 else 0
        d = np.array((c, s, up)) / math.hypot(1, up)
        o = np.array((4, 0, 51)) + d * b * 1.0
        m.tube([(*o, r), (*(o + d * 2.4), r), (*(o + d * 2.5), r * .78)], "head", "brass", 12, smooth=False)
        m.tube([(*(o + d * .4), r * .8), (*(o + d * 1.9), r * .76), (*(o + d * 2.1), .1)], "head", "glass", 10)
    for k in (-1, 0, 1):                     # a grille over the front
        m.tube([(16, k * 2.6, 46.6, .45), (17, k * 2.6, 51, .45), (16, k * 2.6, 55.4, .45)], "head", "iron", 4)
    m.tube([(-4, 0, 58, 1.8), (-12, 0, 62, 1.8), (-20, 2, 50, 1.8), (-22, 6, 30, 1.7), (-26, 8, 8, 1.6), (-34, 10, -14, 1.5), (-46, 6, -22, 1.4)], "chest", "hose", 7)       # nothing is pumping
    weed(m, "head", (0, 0, 60), 7, 26, 3, 8)
    weed(m, "chest", (-4, 0, 38), 9, 30, 5, 13)
    barnacles(m, "head", (3, 4, 53), (10.6, 8, 9), 12, 6)
    barnacles(m, "chest", (-2, -4, 26), (14, 13, 12), 22, 7)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("leg" + s, "hips", (0, y * 7, 2)); m.bone("shin" + s, "leg" + s, (2, y * 8.6, -9))
        m.tube([(0, y * 6.6, 4, 7.4), (2, y * 8, -3, 6.8), (2, y * 8.6, -10, 5.4)], "leg" + s, "canvas", 9)
        m.tube([(2, y * 8.6, -8.6, 5.8), (0, y * 9, -15, 5.4), (0, y * 9, -19, 5.8)], "shin" + s, "canvas", 9)
        m.tube([(0, y * 9, -18.6, 6.2), (0, y * 9, -20.6, 6.2)], "shin" + s, "iron", 9, smooth=False)
        m.box((-6, y * 9 - 5, -23.8), (10, y * 9 + 5, -20), "shin" + s, "iron")
        m.bone("arm" + s, "chest", (0, y * 14, 35)); m.bone("fore" + s, "arm" + s, (2, y * 19, 19))
        m.ball((0, y * 14.6, 35), (7.4, 6.6, 7), "arm" + s, "canvas", 7, 10)
        m.tube([(0, y * 15.6, 35, 6.4), (1, y * 18, 27, 5.8), (2, y * 19, 18, 4.8)], "arm" + s, "canvas", 9)
    m.tube([(2, 19, 20, 5), (6, 20, 11, 4.6), (9, 19.6, 4, 3.6)], "forel", "canvas", 9)
    m.tube([(8, 19.6, 6, 4.4), (9, 19.6, 3.6, 4.2)], "forel", "brass", 9, smooth=False)
    m.ball((10.6, 19.6, 0), (4, 4.4, 4.6), "forel", "raw", 6, 9, lumps=.1)
    for k in range(3):
        m.tube([(12, 17.4 + k * 2.4, -1, 1.7), (15.4, 17 + k * 2.8, -6, 1.4), (15.6, 17 + k * 2.8, -11, .2)], "forel", "bone", 5)
    # the harpoon gun has grown on
    m.tube([(2, -19, 20, 5), (6, -20, 14, 5.2), (10, -20, 12, 5)], "forer", "raw", 9)
    m.tube([(6, -20, 13.4, 4.4), (30, -20, 12, 3.6)], "forer", "brass", 10, smooth=False)
    m.tube([(29, -20, 12, 4.4), (32, -20, 11.8, 4.4), (32.2, -20, 11.8, 2)], "forer", "iron", 10, smooth=False)
    m.tube([(28, -20, 12, 1), (46, -20, 11, .9)], "forer", "iron", 5)
    m.tube([(44, -20, 11, 1.4), (47, -20, 11, 2.8), (56, -20, 10.4, .1)], "forer", "iron", 4, smooth=False)
    for k in range(6):                       # line, coiled
        a = k * math.tau / 6
        m.ball((14 + 1.2 * math.cos(a), -20 + 5.4 * math.cos(a), 6 + 4 * math.sin(a)), (3, 1.6, 1.6), "forer", "hose", 4, 6)
    m.box((8, -23, 16), (18, -17, 19), "forer", "iron")
    monster_anims(m,
        lambda t: stride(dict(chest=(0, 5 + 2 * W(t), 0), head=(0, 3 * W(t), 12 * W(t, 1, .3)), armr=(0, 5 * W(t), 0), arml=(0, -5 * W(t), 0)), t, 0),
        lambda t: stride(dict(hips=(0, 0, 0, 0, 0, 1.6 * abs(W(t))), chest=(6 * W(t), 12, 8 * W(t)), head=(0, -6, -8 * W(t)), arml=(0, 26 * W(t), 0), armr=(0, -20 + 6 * W(t), 0), forel=(0, -26, 0)), t, .85),
        lambda t: stride(dict(chest=(0, -8 * S(min(1, t * 1.8)) - (12 * S(max(0, t - .5) * 2) if t > .5 else 0), 22 * S(t)), armr=(0, -64 * min(1, t * 2.6) - (18 * S((t - .5) * 2) if t > .5 else 0), 0), arml=(-14 * S(t), -60 * S(t), 0), head=(0, -6 * S(t), 0)), t, .06),
        lambda t: stride(dict(chest=(12 * S(t), -16 * S(t), 14 * S(t)), head=(16 * S(t), -10, 0)), t, .2),
        lambda t: dict(root=(0, 0, 0, 0, 0, -14 * min(1, t * 1.3)), hips=(0, 84 * max(0, min(1, (t - .25) * 1.6)), 0), chest=(0, 10 * S(t), 8 * t), legl=(0, -80 * min(1, t * 2) * (1 - t * .6), 0), legr=(0, -70 * min(1, t * 2) * (1 - t * .6), 0), shinl=(0, 90 * min(1, t * 2) * (1 - t * .7), 0), shinr=(0, 90 * min(1, t * 2) * (1 - t * .7), 0), arml=(0, -100 * t, 0), armr=(0, -60 * t, 0), head=(20 * t, 0, 0)))


@model
def qdc_keeper(m):
    """Somebody has to keep the light."""
    m.fine = 1.3
    m.mat("skin", "flesh", DROWNED, 761); m.mat("raw", "muscle", RAW, 762); m.mat("oil", "cloth", ["#070603", "#1e1a0c", "#3c3418", "#5e5228"], 763); m.mat("bone", "bone", OLD_BONE, 764); m.mat("skull", "bone", OLD_BONE, 765, fine_paint=skull_paint())
    m.mat("brass", "worn", BRASS, 766); m.mat("light", "plain", ["#c8fff0", "#ffffff"], 767, glow=("#ffffff", 3)); m.mat("iron", "worn", IRON, 768); m.mat("shell", "bone", SHELL, 769); m.mat("kelp", "leaf", KELP, 770); m.mat("net", "cloth", ["#0c0a07", "#2a2418", "#4c4230"], 771)
    m.mat("ember", "plain", GLOW, 772, glow=("#a0ffe8", 9))
    m.bone("hips", "root", (0, 0, 46)); m.bone("chest", "hips", (0, 0, 56)); m.bone("neck", "chest", (6, 0, 100)); m.bone("head", "neck", (16, 0, 116))
    m.tube([(0, 0, 40, 9), (0, 0, 50, 11), (1, 0, 62, 8)], "hips", "raw", 12)
    m.tube([(1, 0, 58, 8), (2, 0, 70, 9), (0, 0, 84, 16), (0, 0, 96, 13), (5, 0, 102, 7)], "chest", "skin", 14, flat=.72, up=(1, 0, 0))
    for k in range(8):                       # open ribs, with a second light in them
        for y in (1, -1):
            z = 97 - k * 4.4
            m.tube([(-6, y * 3, z, 1.2), (0, y * 14.6, z - 2, 1.3), (9, y * 12, z - 6, 1.2), (12.6, y * 3.4, z - 8, .3)], "chest", "bone", 5)
    m.ball((3, 0, 82), (5, 5, 7), "chest", "ember", 7, 10)
    for k in range(9):
        z = 46 + k * 6.2
        m.tube([(-9, 0, z, 2.2), (-15, 0, z + 3, .2)], "hips" if k < 2 else "chest", "bone", 5)
    m.tube([(5, 0, 99, 6), (11, 0, 108, 4.4), (16, 0, 115, 4)], "neck", "raw", 10)
    # the lantern room, where a head would be
    c = np.array((19, 0, 128.0))
    m.tube([(*(c - (0, 0, 14)), 8), (*(c - (0, 0, 12)), 11), (*(c - (0, 0, 9.6)), 11)], "head", "brass", 12, smooth=False)
    m.tube([(*(c + (0, 0, 9)), 11), (*(c + (0, 0, 11)), 12.4), (*(c + (0, 0, 18)), 6), (*(c + (0, 0, 21)), 2), (*(c + (0, 0, 28)), .4)], "head", "brass", 12, smooth=False)
    for k in range(8):
        a = k * math.tau / 8 + .39
        p = np.array((math.cos(a) * 9.8, math.sin(a) * 9.8, 0))
        m.tube([(*(c + p - (0, 0, 10)), .8), (*(c + p + (0, 0, 10)), .8)], "head", "brass", 4)
    m.ball(tuple(c), (6.4, 6.4, 8.4), "head", "light", 9, 12)
    skull(m, tuple(c + (2.6, 0, -1)), (0, 0, 0), 1.25, "head", "skull", "bone", jaw=30, eyes="light", lat=8, lon=12)
    # oilskins, down to the ground, and a net with the ones he didn't guide in
    cloth(m, [(9, -13, 99), (0, -18, 98), (-11, -12, 100), (-14, 0, 102), (-11, 12, 100), (0, 18, 98), (9, 13, 99)], 112, "chest", "oil", 5, 21, 9)
    cloth(m, [(10, -10, 102), (0, -19, 101), (-13, -11, 103), (-15, 0, 104), (-13, 11, 103), (0, 19, 101), (10, 10, 102)], 28, "chest", "oil", 6, 19, 4)
    for i, (x, y, z, q) in enumerate(((-13, 7, 84, 150), (-14, -6, 74, 200), (-13, 3, 62, 180), (-10, -12, 90, 240), (-10, 13, 70, 110))):
        skull(m, (x, y, z), (0, 0, q), 1.15, "chest", "skull", "bone", jaw=26, eyes="ember" if i % 2 else None, lat=7, lon=10)
    for k in range(9):
        y = -15 + k * 3.8
        m.tube([(-12, y, 100, .5), (-19, y * 1.1, 78, .5), (-15, y * .8, 52, .5)], "chest", "net", 3)
        m.tube([(-17, -14 + k * .4, 96 - k * 5, .5), (-20, 0, 93 - k * 5, .5), (-17, 14 - k * .4, 96 - k * 5, .5)], "chest", "net", 3)
    weed(m, "chest", (0, 0, 100), 16, 40, 3, 17)
    weed(m, "hips", (0, 0, 48), 10, 30, 4, 9)
    barnacles(m, "chest", (0, 8, 88), (13, 11, 14), 20, 5)
    barnacles(m, "head", (17, -2, 128), (11, 11, 14), 14, 8)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("leg" + s, "hips", (0, y * 7, 44)); m.bone("shin" + s, "leg" + s, (6, y * 9, 10))
        m.tube([(0, y * 6, 46, 7), (4, y * 8, 28, 5.4), (6, y * 9, 10, 3.6)], "leg" + s, "raw", 9)
        m.tube([(6, y * 9, 12, 4), (1, y * 10, -6, 3.2), (-2, y * 10, -20, 2.6)], "shin" + s, "skin", 8)
        m.tube([(-4, y * 10, -21.6, 3), (6, y * 10.6, -22, 3.2), (14, y * 11, -23, 1.2)], "shin" + s, "iron", 7)
        barnacles(m, "shin" + s, (2, y * 10, 0), (4, 4, 12), 8, 11 + y)
        m.bone("arm" + s, "chest", (0, y * 17, 94)); m.bone("fore" + s, "arm" + s, (4, y * 25, 62))
        m.ball((0, y * 17, 95), (8, 7, 7), "arm" + s, "oil", 7, 10)
        m.tube([(0, y * 18, 94, 6), (3, y * 23, 78, 4.6), (4, y * 25, 62, 3.4)], "arm" + s, "skin", 9)
        m.tube([(4, y * 25, 63, 3.8), (10, y * 26, 46, 3.2), (17, y * 25.4, 30, 2.4)], "fore" + s, "raw", 8)
        long_bone(m, (3, y * 26.4, 62), (16, y * 27, 31), 1.0, "fore" + s, "bone")
        for k in range(4):
            q = (k - 1.5) * 1.9
            m.tube([(17.4, y * 25.4 + q, 30, 1.3), (22, y * 25.4 + q * 1.5, 25, 1.2), (22, y * 25.4 + q * 1.6, 17, .2)], "fore" + s, "bone", 5)
    # the right hand has an anchor in it
    m.bone("anchor", "forer", (19, -25.4, 28))
    for k in range(7):
        z = 28 - k * 4.4
        m.tube([(19, -25.4 - (1.4 if k % 2 else 0), z, .9), (19 + (1.4 if k % 2 == 0 else 0), -25.4, z - 2.4, .9), (19, -25.4 + (1.4 if k % 2 else 0), z - 4.4, .9)], "anchor", "iron", 5)
    m.tube([(19, -25.4, -2, 1.8), (19, -25.4, -20, 2.2)], "anchor", "iron", 6)
    m.tube([(19, -35, -4, 1.3), (19, -16, -4, 1.3)], "anchor", "iron", 6)
    m.tube([(19, -40, -9, .3), (19, -37, -15, 2), (19, -30, -20, 2.6), (19, -25.4, -21.6, 2.8), (19, -21, -20, 2.6), (19, -14, -15, 2), (19, -11, -9, .3)], "anchor", "iron", 6)
    barnacles(m, "anchor", (19, -25.4, -14), (3, 8, 7), 9, 3)

    def go(f, t, k):
        for s, p in (("l", 0), ("r", .5)):
            f["leg" + s] = (0, -24 * k * W(t, 1, p), 0); f["shin" + s] = (0, 28 * k * max(0, W(t, 1, p + .3)), 0)
        return f
    monster_anims(m,
        lambda t: go(dict(chest=(0, 4 + 2 * W(t), 0), neck=(0, 4 * W(t), 0), head=(0, 6 * W(t), 24 * W(t, 1, .2)), arml=(0, -10, 0), armr=(0, -6 + 3 * W(t), 0), anchor=(6 * W(t), 0, 0)), t, .02),
        lambda t: go(dict(root=(0, 0, 0, 0, 0, 2 * abs(W(t))), chest=(5 * W(t), 10, 8 * W(t)), head=(0, -4, -10 * W(t)), arml=(-6, -24 + 20 * W(t), 0), armr=(6, -18 * W(t), 0), anchor=(0, 24 * W(t, 1, .2), 0)), t, .9),
        # up with the anchor, and round
        lambda t: go(dict(chest=(0, -16 * S(min(1, t * 1.6)) + 30 * min(1, max(0, t - .45) * 5), 40 * S(min(1, t * 1.8)) - 60 * min(1, max(0, t - .45) * 4)), armr=(0, -150 * min(1, t * 2.4) + 130 * min(1, max(0, t - .45) * 5), 0), forer=(0, -20 * S(t), 0), anchor=(0, -70 * S(t), 0), arml=(-30 * S(t), -90 * S(t), 0), neck=(0, -14 * S(t), 0), head=(0, -20 * S(t), 0)), t, .1),
        lambda t: go(dict(chest=(10 * S(t), -20 * S(t), 16 * S(t)), neck=(20 * S(t), -30 * S(t), 0), head=(40 * S(t), 0, 60 * S(t)), arml=(-60 * S(t), -60 * S(t), 0), armr=(20 * S(t), 0, 0)), t, .1),
        lambda t: dict(root=(0, 0, 0, 0, 0, -46 * min(1, t * 1.3) ** 1.6), hips=(0, 20 * t, 0), chest=(10 * t, 34 * t, 20 * t), neck=(0, 40 * t, 0), head=(30 * t, 30 * t, 0), legl=(0, -84 * min(1, t * 1.6), 0), legr=(0, -70 * min(1, t * 1.6), 0), shinl=(0, 120 * min(1, t * 1.6), 0), shinr=(0, 110 * min(1, t * 1.6), 0), arml=(-50 * t, -40 * t, 0), armr=(60 * t, -20 * t, 0), anchor=(-50 * t, 0, 0)))


# ---------------------------------------------------------------------------
# What stands about
# ---------------------------------------------------------------------------
def still(m):
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


def glasslamp(m, lit):
    m.mat("glass", "plain", ["#30d090", "#b0ffd8"] if lit else ["#0a1a14", "#1c3a2c"], 801, **(dict(glow=("#b0ffd8", 5)) if lit else {})); m.mat("iron", "worn", IRON, 802); m.mat("shell", "bone", SHELL, 803); m.mat("stone", "bone", ["#0e1010", "#2a2e2c", "#4a504a", "#6c7268"], 804); m.mat("kelp", "leaf", KELP, 805)
    m.tube([(0, 0, -2, 12), (0, 0, 6, 11), (0, 0, 9, 8), (0, 0, 40, 5.6), (0, 0, 44, 8.6), (0, 0, 47, 8.6)], "root", "stone", 8, smooth=False)
    m.tube([(0, 0, 47, 7), (0, 0, 49, 7.6), (0, 0, 49.6, 5)], "root", "iron", 8, smooth=False)
    m.tube([(0, 0, 49, 4.6), (0, 0, 55, 6), (0, 0, 62, 5), (0, 0, 66, 2.6)], "root", "glass", 9)
    m.tube([(0, 0, 65, 7), (0, 0, 68, 5), (0, 0, 74, .6)], "root", "iron", 8, smooth=False)
    for k in range(4):
        a = k * math.tau / 4 + .4
        m.tube([(math.cos(a) * 6.8, math.sin(a) * 6.8, 48, .6), (math.cos(a) * 7, math.sin(a) * 7, 57, .6), (math.cos(a) * 6, math.sin(a) * 6, 66, .6)], "root", "iron", 4)
    barnacles(m, "root", (0, 0, 14), (8, 8, 14), 20, 3)
    weed(m, "root", (0, 0, 46), 8, 26, 5, 7)
    still(m)


@model
def qdc_lampdead(m):
    glasslamp(m, False)


@model
def qdc_lamplit(m):
    glasslamp(m, True)


@model
def qdc_whorl(m):
    """Water going down a hole."""
    m.mat("water", "flesh", ["#020608", "#06191c", "#0c3436", "#1a5e58", "#58b8a0"], 811); m.mat("rim", "plain", ["#1c5a52", "#4c9a8a"], 812); m.mat("black", "plain", ["#000101", "#020606"], 813)
    v, tr, uv, n, rings = [], [], [], 30, 9
    for j in range(rings):
        q = j / (rings - 1)
        r, z = 12 + 76 * q, -7 * (1 - q) ** 1.7 - 5 * max(0, q - .8) / .2
        for i in range(n):
            a = i * math.tau / n + (1 - q) * 2.6
            v.append((r * math.cos(a), r * math.sin(a), z + .7 * math.sin(i * 3 * math.tau / n + q * 5)))
            uv.append((.5 + .48 * q * math.cos(a), .5 + .48 * q * math.sin(a)))
    for j in range(rings - 1):
        for i in range(n):
            a, b, c, d = j * n + i, j * n + (i + 1) % n, (j + 1) * n + i, (j + 1) * n + (i + 1) % n
            tr += [(a, b, d), (a, d, c)]
    m.add(v, [t[::-1] for t in tr], uv, "root", "water")
    m.add(v, tr, uv, "root", "water")
    m.tube([(0, 0, -7.4, 13), (0, 0, -6.4, 13)], "root", "black", 16)
    for arm in range(5):
        pts = []
        for k in range(12):
            q = k / 11
            a = arm * math.tau / 5 + (1 - q) * 3.4
            r = 14 + 72 * q
            pts.append((r * math.cos(a), r * math.sin(a), -7 * (1 - q) ** 1.7 + .9 - 4 * max(0, q - .8) / .2, .5 + 1.5 * math.sin(q * math.pi)))
        m.tube(pts, "root", "rim", 4, flat=.35, up=(0, 0, 1))
    still(m)


def coral(m, seed, tall, cols):
    m.mat("coral", "bark", cols, seed); m.mat("shell", "bone", SHELL, seed + 1)
    r = np.random.default_rng(seed)

    def limb(o, d, l, w, depth):
        d = d / np.linalg.norm(d)
        q = o + d * l
        m.tube([(*o, w), (*((o + q) / 2 + r.normal(0, l * .06, 3)), w * .85), (*q, w * .7)], "root", "coral", 6 if depth < 2 else 5)
        if depth >= 4:
            m.ball(tuple(q), w * 1.15, "root", "coral", 4, 6)
            return
        for _ in range(2 if depth else 4):
            limb(q, d + r.normal(0, .55, 3) * (1, 1, .5) + (0, 0, .25), l * r.uniform(.62, .85), w * .72, depth + 1)
    limb(np.array((0, 0, -4.0)), np.array((0, 0, 1.0)), tall * .22, tall * .075, 0)
    barnacles(m, "root", (0, 0, 2), (tall * .12, tall * .12, 4), 10, seed)
    still(m)


@model
def qdc_coral1(m):
    coral(m, 821, 78, ["#170c0c", "#43201e", "#7a3c34", "#a86a58", "#cc9c84"])


@model
def qdc_coral2(m):
    coral(m, 831, 104, ["#0e1012", "#2c3236", "#565e5e", "#868c84", "#b4b8a8"])


def kelpstand(m, seed, tall, n):
    """It still stands as if there were water to hold it up."""
    m.mat("kelp", "leaf", KELP, seed); m.mat("bulb", "leaf", ["#0c1008", "#2c3a18", "#56682c", "#82903e"], seed + 1)
    r = np.random.default_rng(seed)
    for i in range(n):
        o = np.array((*r.normal(0, 9, 2), -4.0))
        h, k = tall * r.uniform(.6, 1.05), r.uniform(0, 6)
        at = lambda t: o + (math.sin(k + t * 4.2) * 9 * t, math.cos(k * 1.7 + t * 3.6) * 9 * t, h * t)
        m.tube([(*at(t), 1.4 * (1 - .6 * t)) for t in np.linspace(0, 1, 7)], "root", "kelp", 4)
        for j in range(int(h / 13)):
            t = (j + 1) / (h / 13 + 1)
            p = at(t)
            a = k + j * 2.3
            l = 24 * (1 - .4 * t) * r.uniform(.7, 1.2)
            d = np.array((math.cos(a), math.sin(a), .75))
            e = np.array((-math.sin(a), math.cos(a), 0)) * 3.0
            q = p + d * l
            mid = p + d * l * .5 + (0, 0, 3)
            m.add([p, mid + e, q, mid - e], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], [(0, .5), (.5, 0), (1, .5), (.5, 1)], "root", "kelp")
            if j % 2 == 0:
                m.ball(tuple(p + d * 2), 1.9, "root", "bulb", 4, 5)
    still(m)


@model
def qdc_kelp1(m):
    kelpstand(m, 841, 150, 5)


@model
def qdc_kelp2(m):
    kelpstand(m, 851, 92, 6)


@model
def qdc_whale(m):
    """One pair of ribs, and the bone they hang from. You walk through."""
    m.mat("bone", "bone", ["#1a1712", "#4e4636", "#8a7e64", "#b8ac8c", "#d6ccae"], 911); m.mat("shell", "bone", SHELL, 912); m.mat("kelp", "leaf", KELP, 913)
    for y in (1, -1):
        m.tube([(0, y * 12, 148, 7), (3, y * 50, 146, 9), (6, y * 88, 116, 9.5), (4, y * 104, 66, 8.5), (0, y * 100, 20, 7), (-4, y * 88, -8, 5)], "root", "bone", 9)
        barnacles(m, "root", (3, y * 101, 40), (9, 9, 40), 18, 4 + y)
        weed(m, "root", (5, y * 70, 130), 5, 44, 7 + y, 16)
    m.ball((0, 0, 150), (16, 17, 14), "root", "bone", 8, 12, lumps=.12, seed=2)
    m.tube([(-4, 0, 158, 7), (-14, 0, 184, 2)], "root", "bone", 6)
    m.tube([(-22, 0, 150, 11), (22, 0, 150, 11)], "root", "bone", 10)
    still(m)


@model
def qdc_anchor(m):
    m.mat("iron", "worn", IRON, 861); m.mat("shell", "bone", SHELL, 862); m.mat("kelp", "leaf", KELP, 863); m.mat("wood", "wood", ["#0e0906", "#2c1c10", "#4c331d", "#6b4c2c"], 864)
    lean = lambda x, y, z: (x + z * .34, y, z)
    m.tube([(*lean(0, 0, 4), 4.4), (*lean(0, 0, 60), 3.2), (*lean(0, 0, 92), 2.8)], "root", "iron", 8)
    m.tube([(*lean(0, -34, 80), 2.6), (*lean(0, 0, 80), 4), (*lean(0, 34, 80), 2.6)], "root", "wood", 7)
    m.tube([(*lean(0, -40, 32), .6), (*lean(0, -36, 14), 3.4), (*lean(0, -20, 0), 4.6), (*lean(0, 0, -4), 5), (*lean(0, 20, 0), 4.6), (*lean(0, 36, 14), 3.4), (*lean(0, 40, 32), .6)], "root", "iron", 7)
    for y in (-1, 1):
        m.add([lean(0, y * 30, 26), lean(0, y * 46, 18), lean(0, y * 38, 40)], [(0, 1, 2), (0, 2, 1)], [(0, 0), (1, 0), (.5, 1)], "root", "iron")
    m.tube([(*lean(0, 5, 98), 1.4), (*lean(0, 0, 104), 1.4), (*lean(0, -5, 98), 1.4), (*lean(0, 0, 92), 1.4), (*lean(0, 5, 98), 1.4)], "root", "iron", 5)
    p = np.array(lean(0, 0, 104))
    for k in range(9):                       # chain, going off into the sand
        q = p + (9, 3 * math.sin(k), -11.6)
        m.tube([(*p, 1.8), (*((p + q) / 2 + (0, 2 if k % 2 else -2, 1)), 1.6), (*q, 1.8)], "root", "iron", 5)
        p = q
    barnacles(m, "root", (12, 0, 34), (8, 10, 34), 34, 3)
    weed(m, "root", lean(0, 0, 80), 12, 40, 5, 26)
    still(m)

@model
def qdc_lurelight(m):
    """What you see of it."""
    m.mat("hide", "flesh", ["#06080a", "#161c20", "#2c3536", "#4a5550", "#6c7668"], 871); m.mat("lamp", "plain", ["#58e8c8", "#e0fff4"], 872, glow=("#e0fff4", 5)); m.mat("sand", "bone", ["#1c1a14", "#4a4434", "#7a7058", "#a0957a"], 873)
    m.bone("rod", "root", (0, 0, -24)); m.bone("rod2", "rod", (8, 0, 2))
    m.ball((-10, 0, -26), (30, 24, 7), "root", "sand", 6, 14, lumps=.12, seed=4)
    m.tube([(0, 0, -24, 1.5), (2, 0, -10, 1.2), (8, 0, 2, 1)], "rod", "hide", 6)
    m.tube([(8, 0, 2, 1), (17, 0, 5, .9), (23, 0, 1, .7)], "rod2", "hide", 6)
    m.ball((24, 0, -2), (2.9, 2.9, 3.6), "rod2", "lamp", 7, 9)
    sway = lambda t: dict(rod=(6 * W(t), 8 * W(t, 1, .2), 12 * W(t, 1, .1)), rod2=(0, 12 * W(t, 1, .3), 0))
    m.anim("stand", 8, sway)
    for name, n in (("run", 8), ("attack", 8), ("pain", 4), ("die", 10)):
        m.anim(name, n, sway)
    m.show = [0]


@model
def qdc_harpoon(m):
    m.mat("iron", "worn", IRON, 881); m.mat("hose", "plain", ["#080605", "#1e1814", "#382e26"], 882)
    m.tube([(-26, 0, 0, 1), (16, 0, 0, 1)], "root", "iron", 6)
    m.tube([(14, 0, 0, 1.4), (17, 0, 0, 3.6), (30, 0, 0, .1)], "root", "iron", 4, smooth=False)
    m.tube([(-26, 0, 0, .7), (-40, 2, 2, .7), (-56, -2, -1, .6), (-74, 1, 2, .5)], "root", "hose", 4)
    still(m)


@model
def qdc_beam(m):
    """One seventh of a beam of light: from 40 to 60, and the next is this again, half as big again."""
    m.mat("light", "plain", ["#3a8a7c", "#8ae8d0"], 891, glow=("#8ae8d0", 1))
    for w, z in ((.05, 1.0), (.085, 0), (.05, -1.0)):
        v = [(40, -40 * w, z), (60, -60 * w, z * 1.5), (60, 60 * w, z * 1.5), (40, 40 * w, z)]
        m.add(v, [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], [(0, 0), (1, 0), (1, 1), (0, 1)], "root", "light")
    still(m)


@model
def qdc_over(m):
    """Too big to look at all of."""
    m.fine = .8
    m.mat("hide", "flesh", ["#04080a", "#0e1a1e", "#1c2e32", "#2e4648", "#4a6462"], 901); m.mat("shell", "bone", SHELL, 902)
    m.bone("b2", "root", (-60, 0, 0)); m.bone("b3", "b2", (-110, 0, 0)); m.bone("fluke", "b3", (-160, 0, 0))
    m.tube([(120, 0, 2, 8), (100, 0, 2, 24), (60, 0, 0, 36), (10, 0, 0, 40), (-60, 0, 0, 31)], "root", "hide", 14, flat=.62, up=(0, 0, 1))
    m.tube([(-56, 0, 0, 31.4), (-110, 0, 0, 19)], "b2", "hide", 12, flat=.62, up=(0, 0, 1))
    m.tube([(-106, 0, 0, 19.6), (-160, 0, 0, 8)], "b3", "hide", 10, flat=.62, up=(0, 0, 1))
    for y in (1, -1):
        m.add([(-156, 0, 0), (-176, y * 48, 0), (-196, y * 56, 0), (-178, y * 8, 0)], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], [(0, 0), (.4, 1), (1, 1), (.8, 0)], "fluke", "hide")
        m.bone("fin" + ("l" if y > 0 else "r"), "root", (56, y * 32, -4))
        m.add([(70, y * 28, -4), (38, y * 104, -4), (14, y * 112, -4), (34, y * 30, -4)], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], [(0, 0), (.4, 1), (1, 1), (.8, 0)], "fin" + ("l" if y > 0 else "r"), "hide")
        for k in range(5):                   # arms it should not have
            m.tube([(104 - k * 5, y * (10 + k * 4), -6, 3.4), (130 - k * 9, y * (24 + k * 9), -12, 2.6), (118 - k * 22, y * (44 + k * 10), -16, 1.8), (90 - k * 26, y * (48 + k * 12), -18, .4)], "root", "hide", 6)
    barnacles(m, "root", (30, 0, 6), (70, 30, 22), 60, 5)
    m.anim("stand", 16, lambda t: dict(b2=(0, 0, 9 * W(t)), b3=(0, 0, 13 * W(t, 1, .2)), fluke=(0, 0, 18 * W(t, 1, .35)), finl=(12 * W(t, 1, .1), 0, 0), finr=(-12 * W(t, 1, .1), 0, 0)))
    m.show = [0]


if __name__ == "__main__":
    mm.main()
