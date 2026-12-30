#!/usr/bin/env python3
"""Build the parts that can be cut off one body and sewn onto another (src/shared/grafts.qc).

    python3 tools/make_grafts.py                       all of them, into qdc/progs
    python3 tools/make_grafts.py -p out.png [names]    and a picture
    python3 tools/make_grafts.py icons                 the pictures for the screen

Where each one is fastened is at the origin, and x is forward:
  arms    the elbow, with the hand out along x
  eyes    the middle of the head
  hearts  the front of the chest
  backs   between the shoulder blades, growing out along -x
csqc/grafts.qc puts them on heroes and monsters.
"""
import math
import os
import sys

import numpy as np

import make_models as mm
import make_props as props
from make_models import W
from make_props import chain, puddle, stuff
from mdl import Model, hexc

MODELS = {}
TAU = math.tau


def model(fn):
    MODELS[fn.__name__] = fn
    return fn


def seam(m, x, r, bone="root", n=9):
    """Thick black thread round a limb, where it was sewn on."""
    m.mat("thread", "plain", ["#050304", "#1c1214"], 201)
    for i in range(n):
        a = i * TAU / n
        c, s = math.cos(a), math.sin(a)
        k = .8 if i % 2 else -.6
        m.tube([(x - 1.7, c * r, s * r, .28), (x + k, c * (r + .75), s * (r + .75), .34), (x + 1.7, c * r * 1.04, s * r * 1.04, .28)], bone, "thread", 4)


def claw(m, a, d, l, r, bone, mat="bone", hook=.55):
    a, d = np.array(a, float), np.array(d, float)
    d /= np.linalg.norm(d)
    down = np.array((0, 0, -1.0))
    p = [(*(a + d * l * t + down * l * hook * t * t), max(.06, r * (1 - t) ** .8)) for t in (0, .25, .5, .75, 1)]
    m.tube(p, bone, mat, 6)


def eyeball(m, c, r, to, bone="root", iris="iris", lid=None, slit=False):
    c, d = np.array(c, float), np.array(to, float)
    d /= np.linalg.norm(d)
    if lid:
        m.ball(tuple(c - d * r * .4), (r * 1.32,) * 3, bone, lid, 5, 9, lumps=.09)
    m.ball(tuple(c), (r,) * 3, bone, "white", 6, 10)
    m.ball(tuple(c + d * r * .48), (r * .66,) * 3, bone, iris, 5, 8)
    m.ball(tuple(c + d * r * .86), ((r * .32, r * .14, r * .4) if slit else (r * .34,) * 3), bone, "pupil", 4, 6)


def eyes(m, iris, glow):
    m.mat("white", "flesh", ["#8a6a5a", "#cdb8a0", "#f0e4d0"], 211)
    m.mat("iris", "plain", iris, 212, glow=(glow, 9))
    m.mat("pupil", "plain", ["#020102", "#080406"], 213)


# ---------------------------------------------------------------------------
# The upper arm that every borrowed forearm hangs from: from the shoulder along x
# ---------------------------------------------------------------------------
@model
def qdc_g_stump(m):
    stuff(m, "raw", "gore")
    m.mat("skin", "flesh", ["#1a0c0a", "#4a2620", "#7a4a3c", "#a87a62"], 221)
    m.ball((0, 0, .4), (4.4, 4.0, 4.2), "root", "skin", 7, 10, lumps=.10, seed=2)
    m.tube([(0, 0, 0, 3.8), (4, 0, 0, 3.4), (8, 0, 0, 3.0), (11, 0, 0, 3.1)], "root", "raw", 9)
    m.ball((11, 0, 0), 3.2, "root", "gore", 5, 8, lumps=.12)
    seam(m, 1.4, 4.0)


# ---------------------------------------------------------------------------
# Arms
# ---------------------------------------------------------------------------
@model
def qdc_g_shambler(m):
    """White fur, three hooks, and something in it that never stopped sparking."""
    m.mat("fur", "bark", ["#2c2a2c", "#6e6a68", "#a8a29a", "#dcd6ca"], 222)
    m.mat("spark", "flesh", ["#3a4c80", "#7aa4f0"], 223, glow=("#a8d0ff", .5))
    stuff(m, "bone", "raw", "gore")
    m.tube([(-1, 0, 0, 3.4), (3, 0, 0, 4.5), (9, 0, 0, 5.2), (14, 0, 0, 4.7), (17, 0, 0, 4.4)], "root", "fur", 11)
    m.ball((18.5, 0, -.3), (4.6, 5.0, 4.2), "root", "fur", 7, 11, lumps=.10, seed=3)
    for y, r in ((3.6, 1.7), (0, 1.9), (-3.6, 1.7)):
        claw(m, (21, y, .6), (1, y * .06, .28), 11, r, "root")
    claw(m, (17, 4.4, -1), (.7, .8, -.1), 7, 1.4, "root")
    rng = np.random.default_rng(4)
    for i in range(26):                                     # tufts
        a, x = rng.uniform(0, TAU), rng.uniform(1, 17)
        c, s = math.cos(a), math.sin(a)
        r = 4.2 + 1.0 * math.sin(x / 17 * math.pi)
        m.tube([(x, c * r, s * r, 1.0), (x + 2.6, c * (r + 1.1), s * (r + 1.1), .55), (x + 4.4, c * (r + 1.2), s * (r + 1.2) - .6, .05)], "root", "fur", 4)
    for k in range(3):                                      # live veins
        a = k * TAU / 3 + .5
        m.tube([(x, math.cos(a + x * .16) * (4.3 + 1.0 * math.sin(x / 17 * math.pi)), math.sin(a + x * .16) * (4.3 + 1.0 * math.sin(x / 17 * math.pi)), .55) for x in (0, 4, 8, 12, 16, 20)], "root", "spark", 5)
    seam(m, .5, 4.0)


@model
def qdc_g_saw(m):
    """The saw went through the wrist long ago. The bones grew round the motor."""
    stuff(m, "raw", "bone", "iron", "gore", "steel")
    m.mat("hide", "flesh", ["#1c120a", "#4c3620", "#7c5c3a", "#a88660"], 224)
    m.mat("rust", "worn", ["#160c08", "#3c2014", "#6a3a20", "#8a5a34"], 225)
    m.tube([(-1, 0, 0, 3.4), (3, 0, 0, 4.6), (8, 0, 0, 4.4), (12, 0, 0, 3.6)], "root", "hide", 10)
    m.ball((12.5, 0, 0), (3.6, 4.2, 4.2), "root", "raw", 6, 9, lumps=.14, seed=6)
    m.box((11, -3.6, -3.2), (20, 3.6, 3.8), "root", "rust")
    m.tube([(13, 2.6, 3.4, 1.0), (13.5, 2.8, 7.2, 1.0), (12, 2.8, 8.4, .8)], "root", "iron", 6)
    m.blade([(19, -3.2), (42, -2.8), (45, 0), (42, 2.8), (19, 3.2)], 1.3, "root", "steel", axis=1)
    b = m.bone("chain", "root", (31, 0, 0))
    for i in range(15):                                     # teeth, top and bottom, that jump along the bar
        x = 20 + i * 1.62
        for s in (1, -1):
            m.tube([(x, 0, s * 2.8, .85), (x + s * .6, 0, s * 4.6, .05)], b, "bone" if i % 5 == 0 else "iron", 4)
    for k in range(4):
        a = k * TAU / 4 + .4
        m.tube([(6, math.cos(a) * 4, math.sin(a) * 4, .8), (11, math.cos(a) * 4.8, math.sin(a) * 4.8, 1.0), (16, math.cos(a) * 3.8, math.sin(a) * 3.8, .4)], "root", "bone", 5)
    m.ball((38, 0, .5), (4.6, 1.5, 3.0), "root", "gore", 5, 8, lumps=.2, seed=8)
    seam(m, .5, 4.2)
    m.anim("run", 4, lambda t: dict(chain=(0, 0, 0, 1.6 * ((t * 2) % 1), .25 * math.sin(t * TAU), 0)))
    m.loop = .05


@model
def qdc_g_gun(m):
    """He would not let go of it, so it came too."""
    stuff(m, "raw", "bone", "iron", "gore", "black")
    m.mat("skin", "flesh", ["#1c120c", "#543c2c", "#8a6a50", "#b49274"], 226)
    m.mat("olive", "worn", ["#0c0e08", "#23281a", "#434a30", "#6a7050"], 227)
    m.mat("hot", "plain", ["#c04010", "#ffb040"], 228, glow=("#ff9030", 9))
    m.tube([(-1, 0, 0, 3.2), (3, 0, 0, 4.0), (8, 0, 0, 3.6), (12, 0, 0, 3.0)], "root", "skin", 9)
    m.box((6, -2.6, -2.8), (22, 2.6, 3.2), "root", "olive")
    m.box((9, -3.2, -7.5), (13.5, 3.2, -2), "root", "olive", taper=.9)
    for y in (-1.35, 1.35):
        m.tube([(20, y, .4, 1.35), (34, y, .4, 1.15), (35, y, .4, 1.5), (38, y, .4, 1.5)], "root", "iron", 8)
        m.ball((38, y, .4), (.7, .9, .9), "root", "hot", 4, 6)
    for i in range(5):                                      # fingers grown over it
        x = 8 + i * 2.3
        m.tube([(x, -3.0, -1.6, .95), (x + .4, -3.4, 1.2, .85), (x + .8, -1.6, 3.9, .75), (x + .9, 1.0, 4.0, .5)], "root", "raw" if i % 2 else "skin", 5)
    m.tube([(3, 3.0, 2, .9), (9, 4.6, 4.4, .9), (17, 3.6, 3.2, .7), (21, 2.4, 1.6, .5)], "root", "gore", 6)
    seam(m, .5, 3.7)


# ---------------------------------------------------------------------------
# Eyes
# ---------------------------------------------------------------------------
@model
def qdc_g_stitched(m):
    """A strip of somebody's face, with the eyes still in it, sewn round the brow."""
    eyes(m, ["#b8ffe8", "#f0fff8"], "#c8fff0")
    m.mat("skin", "flesh", ["#1a1210", "#54443a", "#8c7866", "#b8a68e"], 231)
    m.mat("thread", "plain", ["#050304", "#1c1214"], 201)
    n = 13
    pts = [(math.cos(a) * 5.4 + .4, math.sin(a) * 4.9, 1.6 + .5 * math.sin(a * 5), 1.5) for a in np.linspace(-2.6, 2.6, n)]
    m.tube(pts, "root", "skin", 7, flat=1.7, up=(0, 0, 1))
    for a, z, r in ((-.42, 1.7, 1.75), (.40, 1.5, 1.95), (-1.25, 2.2, 1.45), (1.2, 2.4, 1.5), (.02, 4.7, 1.5), (-2.1, 1.7, 1.25), (2.05, 1.5, 1.3)):
        c, s = math.cos(a), math.sin(a)
        eyeball(m, (c * 5.9 + .4, s * 5.4, z), r, (c, s, .08), lid="skin")
    for a in np.linspace(-2.4, 2.4, 13):
        c, s = math.cos(a), math.sin(a)
        for z in (4.3, -1.0):
            m.tube([(c * 6.2 + .4, s * 5.6, z - .9, .24), (c * 7.0 + .4, s * 6.4, z, .3), (c * 6.0 + .4, s * 5.4, z + 1.0, .24)], "root", "thread", 4)


@model
def qdc_g_hunter(m):
    """Two that shine in the dark, and the ridge of bone they looked out from under."""
    eyes(m, ["#ffb020", "#fff080"], "#ffc830")
    m.mat("skin", "scales", ["#160b06", "#3c2012", "#6a3e22", "#94623a"], 232)
    stuff(m, "bone")
    for s in (1, -1):
        eyeball(m, (4.8, s * 2.7, 1.2), 2.5, (1, s * .22, .02), slit=True)
        m.tube([(5.9, s * .5, 3.0, 1.3), (6.8, s * 2.8, 4.3, 1.5), (4.4, s * 5.4, 4.2, 1.4), (1.0, s * 6.2, 4.0, .9)], "root", "skin", 7)
        m.tube([(5.2, s * .6, -1.0, .9), (5.6, s * 3.0, -1.7, 1.1), (3.0, s * 5.2, -1.2, .8)], "root", "skin", 6)
        m.tube([(3.4, s * 4.2, 5.0, 1.5), (2.4, s * 6.4, 9.6, 1.15), (4.4, s * 8.0, 13.6, .7), (8.0, s * 8.2, 16.0, .05)], "root", "bone", 7)


@model
def qdc_g_cluster(m):
    """They were laid there. They hatched."""
    eyes(m, ["#b060ff", "#f0d0ff"], "#d090ff")
    m.mat("skin", "flesh", ["#140810", "#3c1a34", "#6a3458", "#965a80"], 233)
    m.ball((1.0, 1.6, 4.6), (5.4, 5.2, 4.0), "root", "skin", 7, 11, lumps=.13, seed=9)
    rng = np.random.default_rng(12)
    for i in range(17):
        z = 1 - 1.15 * (i + .5) / 17
        a = i * 2.4
        r = math.sqrt(max(0, 1 - z * z))
        d = np.array((r * math.cos(a), r * math.sin(a), z))
        if d[0] < -.75:
            continue
        eyeball(m, np.array((1.0, 1.6, 4.4)) + d * (5.0, 4.9, 3.7), rng.uniform(1.0, 2.1), d + np.array((.35, 0, 0)))
    for y, l in ((4, 7), (6, 9), (1, 5)):
        m.tube([(-3, y, 5, 1.0), (-6.4, y * 1.2, 3.4, .8), (-8.4, y * 1.2, 3 - l, .1)], "root", "skin", 6)


# ---------------------------------------------------------------------------
# Hearts. They sit in a hole in the chest and move by themselves.
# ---------------------------------------------------------------------------
def beating(m, n=10, size=.9):
    beat = [0, 1, .35, .7, .15, 0, 0, 0, 0, 0]
    m.anim("beat", n, lambda t: dict(h=(0, 0, 0, size * beat[int(t * n + .5) % n], 0, 0)))
    m.loop = .1


def hole(m, r=6.0, bone="bone"):
    """Ribs pulled open round it."""
    for i in range(8):
        a = i * TAU / 8 + .2
        c, s = math.cos(a), math.sin(a)
        m.tube([(-1.2, c * r * .6, s * r * .66, 1.0), (1.2, c * r * 1.02, s * r * 1.1, .85), (3.6, c * r * .92, s * r, .06)], "root", bone, 5)


@model
def qdc_g_heart(m):
    stuff(m, "gore", "bone", "gut")
    m.mat("meat", "muscle", ["#3a0406", "#98120e", "#d83420", "#ff8060"], 241, glow=("#ff4028", .06))
    m.mat("vein", "flesh", ["#1a0610", "#4a1430", "#7c2c4c"], 242)
    m.ball((-.6, 0, 0), (1.8, 6.6, 7.2), "root", "gore", 5, 12, lumps=.10)
    hole(m)
    h = m.bone("h", "root", (0, 0, 0))
    m.ball((2.2, .4, -.4), (4.2, 4.4, 5.0), h, "meat", 9, 13, lumps=.10, seed=5)
    m.ball((2.0, -2.2, 2.6), (3.0, 3.0, 3.0), h, "meat", 6, 9, lumps=.08)
    m.tube([(2, 1, 3.6, 1.6), (2.8, 2.6, 6.4, 1.5), (.6, 5.0, 8.6, 1.3), (-2.5, 6.8, 7.4, 1.1)], h, "vein", 7)
    m.tube([(2, -2, 4.6, 1.3), (1.2, -4.4, 7.4, 1.2), (-2, -6.4, 7.6, .9)], h, "vein", 6)
    for a in (3.6, 4.3, 5.3, 5.9, .1):
        c, s = math.cos(a), math.sin(a)
        m.tube([(1.5, c * 3.4, s * 4, .8), (.6, c * 6.6, s * 7.4, .75), (-1.2, c * 9.6, s * 10.4, .2)], h, "vein", 5)
    beating(m)


@model
def qdc_g_furnace(m):
    """Coals behind a grate. The grate used to be ribs."""
    stuff(m, "iron", "gore")
    m.mat("coal", "stone", ["#200804", "#802008", "#ff7a18", "#ffe070"], 243, glow=("#ffb030", .34))
    m.mat("char", "bone", ["#080605", "#1c1613", "#38302a"], 244)
    m.ball((-.6, 0, 0), (1.8, 7.0, 7.6), "root", "char", 5, 12, lumps=.12)
    h = m.bone("h", "root", (0, 0, 0))
    m.ball((1.6, 0, 0), (4.0, 5.0, 5.8), h, "coal", 9, 13, lumps=.16, seed=7)
    for y in (-3.6, -1.2, 1.2, 3.6):
        k = math.sqrt(1 - (y / 6) ** 2)
        m.tube([(-.4, y * 1.1, 7.4 * k, .75), (4.6, y, 4.6 * k, .8), (6.3, y, 0, .8), (4.6, y, -4.6 * k, .8), (-.4, y * 1.1, -7.4 * k, .75)], "root", "iron", 6)
    ring = [(.4, math.cos(a) * 6.8, math.sin(a) * 7.6, 1.0) for a in np.linspace(0, TAU, 17)]
    m.tube(ring, "root", "iron", 6)
    for i in range(6):
        a = i * TAU / 6 + .3
        m.tube([(.4, math.cos(a) * 7, math.sin(a) * 7.8, .8), (1.0, math.cos(a) * 9.8, math.sin(a) * 10.8, .05)], "root", "char", 5)
    beating(m, size=.6)


@model
def qdc_g_hound(m):
    """It still snaps at things."""
    stuff(m, "gore", "bone", "raw")
    m.mat("fur", "bark", ["#120a06", "#33200f", "#5c3c1e", "#80592f"], 245)
    m.mat("gum", "flesh", ["#2a0606", "#7a1c1a", "#b84a40"], 246)
    m.ball((-.6, 0, 0), (1.8, 7.0, 7.2), "root", "gore", 5, 12, lumps=.12)
    m.ball((.6, 0, 1.0), (4.0, 5.6, 5.0), "root", "fur", 7, 11, lumps=.10, seed=4)
    up, lo = m.bone("h", "root", (0, 0, 0)), m.bone("j", "root", (0, 0, -1))
    m.tube([(1, 0, 2.2, 3.8), (5, 0, 2.2, 3.2), (9.4, 0, 1.7, 2.5), (11.6, 0, 1.5, 1.7)], up, "fur", 9, flat=.8)
    m.tube([(1, 0, .7, 3.2), (6, 0, .9, 2.6), (10.8, 0, .7, 1.6)], up, "gum", 8, flat=.6)
    m.tube([(1, 0, -2.4, 3.2), (5, 0, -2.6, 2.6), (10, 0, -2.4, 1.5)], lo, "raw", 8, flat=.6)
    m.ball((11.9, 0, 2.3), (1.0, 1.3, .9), up, "gore", 4, 6)
    for s in (1, -1):
        for i in range(5):
            x = 3.4 + i * 1.8
            y = s * (2.5 - i * .3)
            m.tube([(x, y, .4, .55), (x + .2, y, -2.0 - (i == 4) * 1.4, .05)], up, "bone", 4)
            m.tube([(x + .9, y * .9, -2.0, .5), (x + 1.0, y * .9, .3 + (i == 3) * 1.2, .05)], lo, "bone", 4)
    m.anim("snap", 12, lambda t: dict(j=(0, (4, 6, 16, 24, 24, 0, 2, 6, 6, 5, 4, 4)[int(t * 12 + .5) % 12], 0), h=(0, (0, 0, -6, -10, -10, 3, 0, 0, 0, 0, 0, 0)[int(t * 12 + .5) % 12], 0)))
    m.loop = .1


# ---------------------------------------------------------------------------
# Backs
# ---------------------------------------------------------------------------
def membrane(m, ribs, bone, mat, sag=1.4):
    """Skin stretched between fingers. ribs: polylines of the same length, root first. Both sides are drawn."""
    ribs = [np.array(r, float) for r in ribs]
    k = len(ribs[0])
    for a, b in zip(ribs, ribs[1:]):
        rows = 4
        v, uv, t = [], [], []
        for j in range(rows + 1):
            f = j / rows
            for i in range(k):
                q = i / (k - 1)
                p = a[i] * (1 - f) + b[i] * f
                d = (a[0] - p) / (np.linalg.norm(a[0] - p) + 1e-6)
                p = p + d * sag * 3.4 * math.sin(f * math.pi) * q ** 2 + np.array((-sag * .5 * math.sin(f * math.pi) * q, 0, 0))
                v.append(p)
                uv.append((.05 + .9 * f, .05 + .9 * q))
        for j in range(rows):
            for i in range(k - 1):
                p = j * k + i
                t += [(p, p + 1, p + k), (p + 1, p + k + 1, p + k)]
        n = len(v)
        m.add(v + v, t + [(x + n, z + n, y + n) for x, y, z in t], uv + uv, bone, mat)


@model
def qdc_g_wings(m):
    """Cut from a scrag, and still trying to get away."""
    stuff(m, "raw", "gore", "bone")
    m.mat("web", "flesh", ["#1c0c08", "#5c2c1c", "#9a5a3a", "#c89068"], 251)
    m.mat("skin", "flesh", ["#160c08", "#442a1c", "#745038", "#a07a58"], 252)
    for s, nm in ((1, "l"), (-1, "r")):
        b = m.bone(nm, "root", (-1, s * 2, 0))
        m.ball((-.5, s * 3, 0), (2.6, 3.0, 3.8), "root", "raw", 6, 9, lumps=.12)
        root, wrist = (-1, s * 2, 1), (-7, s * 15, 15)
        m.tube([(*root, 1.9), (-5, s * 8, 10, 1.6), (*wrist, 1.5)], b, "skin", 7)
        tips = [(-8, s * 31, 24), (-11, s * 38, 8), (-11, s * 33, -8), (-9, s * 21, -18), (-5, s * 7, -18)]
        ribs = []
        for i, q in enumerate(tips):
            st = np.array(wrist if i < 4 else root, float)
            q = np.array(q, float)
            mid = (st + q) / 2 + np.array((-1.5, s * 1.5, 2.6))
            line = [st * (1 - f) ** 2 + 2 * mid * f * (1 - f) + q * f * f for f in np.linspace(0, 1, 5)]
            ribs.append(line)
            m.tube([(*p, max(.12, .85 * (1 - j / 4.4))) for j, p in enumerate(line)], b, "skin", 5)
        membrane(m, ribs, b, "web")
        m.tube([(*wrist, 1.0), (wrist[0] + 2.4, wrist[1] + s, wrist[2] + 4.4, .05)], b, "bone", 5)
    m.anim("flap", 14, lambda t: dict(l=(16 * W(t), 0, -13 * W(t, 1, .15)), r=(-16 * W(t), 0, 13 * W(t, 1, .15))))
    m.loop = .06


@model
def qdc_g_legs(m):
    """Four of them, folded over the shoulders, feeling at the air."""
    stuff(m, "raw", "gore", "bone")
    m.mat("shell", "scales", ["#0c0a08", "#2e2618", "#5a4a30", "#8a7450"], 253)
    m.mat("tip", "metal", ["#040404", "#1a1614", "#4a4038"], 254)
    m.ball((-1.5, 0, 0), (3.2, 6.0, 6.0), "root", "raw", 7, 11, lumps=.14, seed=3)
    m.ball((-3, 0, 1), (2.6, 3.4, 4.0), "root", "shell", 6, 9, lumps=.08)
    for i, (y, up, out, reach, down) in enumerate(((1, 19, 14, 14, -1), (1, 9, 23, 7, -18))):
        for s in (1, -1):
            b = m.bone(f"k{i}{s}", "root", (-2, s * 3, 1))
            a, k, e, t = (-2, s * 3, 1 + up * .05), (-8, s * out * .72, up), (reach * .55 - 2, s * out * 1.25, up + 5 - i * 5), (reach + 7, s * out * 1.02, down)
            m.tube([(*a, 2.0), (*(np.array(a) * .5 + np.array(k) * .5 + (0, 0, 1)), 1.7), (*k, 1.9)], b, "shell", 7)
            m.ball(k, 2.2, b, "raw", 5, 7)
            m.tube([(*k, 1.5), (*(np.array(k) * .5 + np.array(e) * .5 + (0, 0, 1.4)), 1.7), (*e, 1.3)], b, "shell", 7)
            m.tube([(*e, 1.35), (*(np.array(e) * .5 + np.array(t) * .5 + (1, s, 0)), .95), (*t, .05)], b, "tip", 6)
    m.anim("feel", 16, lambda t: {f"k{i}{s}": (s * 7 * W(t, 1, i * .3 + .2 * s), 5 * W(t, 2 if i else 1, .25 * s), 6 * W(t, 1, .4 * i)) for i in range(2) for s in (1, -1)})
    m.loop = .08


@model
def qdc_g_spines(m):
    """Grown straight through the shirt."""
    stuff(m, "raw", "gore")
    m.mat("spike", "bone", ["#1c0e08", "#5a3a22", "#a88c62", "#e8dcb8"], 255)
    m.ball((-1, 0, -1), (2.4, 5.4, 9), "root", "raw", 8, 11, lumps=.12, seed=2)
    rng = np.random.default_rng(31)
    for row, z in enumerate((9, 5, 1, -3.5, -8)):
        for y in (-7, -3.6, 0, 3.6, 7):
            l = (25 - abs(y) * 1.1 - row * 2.3) * rng.uniform(.82, 1.1)
            d = np.array((-1.0, y * .085, .62 - row * .16 + rng.uniform(-.06, .06)))
            d /= np.linalg.norm(d)
            a = np.array((-.5, y * .8, z))
            w = 1.5 - abs(y) * .05
            m.ball(tuple(a + d * .6), w * 1.45, "root", "raw", 4, 7)
            m.tube([(*a, w), (*(a + d * l * .5 + (0, 0, -.8)), w * .68), (*(a + d * l), .05)], "root", "spike", 6)


# ---------------------------------------------------------------------------
# The fourth of each kind
# ---------------------------------------------------------------------------
@model
def qdc_g_tentacle(m):
    """Something that lived at the bottom of a well, and still curls toward the wet."""
    stuff(m, "raw", "gore", "bone")
    m.mat("hide", "scales", ["#070b0c", "#182c2c", "#35564e", "#6d8c74"], 271)
    m.mat("under", "flesh", ["#3a1a20", "#83505a", "#c89a94", "#e8ccba"], 272)
    m.ball((-.5, 0, 0), (3.6, 4.4, 4.4), "root", "raw", 6, 10, lumps=.13, seed=3)
    n = 5
    bones, par = [], "root"
    for i in range(n):
        par = m.bone(f"t{i}", par, (i * 7.0, 0, 0))
        bones.append(par)
        a, b = 4.3 - i * .78, 4.3 - (i + 1) * .78
        m.tube([(i * 7.0 - .8, 0, 0, a), (i * 7.0 + 3.5, 0, 0, (a + b) / 2 + .15), (i * 7.0 + 7.4, 0, 0, max(.25, b))], par, "hide", 10)
        for k in range(3):                                  # suckers
            x, r = i * 7.0 + 1 + k * 2.3, (a - k * .26)
            for s in (1, -1):
                m.ball((x, s * r * .42, -r * .84), (r * .27, r * .27, r * .22), par, "under", 4, 7)
        if i < 3:
            claw(m, (i * 7.0 + 3, 0, a * .8), (-.35, 0, 1), 4.4 - i, .9, par, hook=.2)
    x = n * 7.0
    for s in (1, -1):                                       # it ends in a small beak
        claw(m, (x - .4, 0, s * .3), (1, 0, s * .5), 4.6, .8, par, hook=s * .7)
    seam(m, .6, 4.2)
    m.anim("curl", 20, lambda t: {f"t{i}": (0, 9 * W(t, 1, -.13 * i) + 3 + i * 2.0, 13 * W(t, 1, -.17 * i + .3)) for i in range(n)})
    m.loop = .08


@model
def qdc_g_widow(m):
    """Eight, black, and set in a plate that clamps on."""
    eyes(m, ["#7a0808", "#ff4a28"], "#ff3018")
    m.mat("plate", "scales", ["#050406", "#16121a", "#332a38", "#5c5064"], 273)
    m.mat("orb", "plain", ["#120206", "#48060c", "#c81c14"], 274, glow=("#ff2818", .22))
    m.tube([(math.cos(a) * 5.6 + .3, math.sin(a) * 5.1, 1.8, 1.6 + .5 * math.cos(a)) for a in np.linspace(-2.1, 2.1, 13)], "root", "plate", 8, flat=1.9, up=(0, 0, 1))
    m.ball((3.4, 0, 5.0), (3.4, 4.2, 2.6), "root", "plate", 6, 10, lumps=.06)
    for y, z, x, r in ((1.45, .9, 6.5, 1.55), (3.9, 1.4, 5.2, 1.2), (1.3, 3.9, 6.0, .95), (3.3, 4.2, 4.6, .8)):
        for s in (1, -1):
            m.ball((x - .5, s * y, z), (r * 1.25,) * 3, "root", "plate", 5, 8)
            m.ball((x, s * y, z), (r, r, r), "root", "orb", 6, 9)
            m.ball((x + r * .72, s * y + .3, z + r * .42), (r * .24,) * 3, "root", "white", 4, 6)
    for s in (1, -1):                                       # feelers and fangs
        b = m.bone("f%d" % s, "root", (5.5, s * 1.4, -1.5))
        m.tube([(5.6, s * 1.6, -1.2, 1.1), (8.0, s * 2.6, -2.4, .95), (8.6, s * 1.7, -5.2, .5), (7.8, s * .9, -7.0, .04)], b, "plate", 6)
        m.tube([(3.2, s * 3.4, 6.2, .5), (5.0, s * 6.2, 11.0, .4), (9.5, s * 7.8, 13.0, .22), (13, s * 8.0, 11.4, .03)], b, "plate", 5)
    m.anim("chew", 14, lambda t: {"f1": (0, 6 * W(t, 2), 7 * W(t, 2)), "f-1": (0, 6 * W(t, 2, .3), -7 * W(t, 2, .3))})
    m.loop = .08


@model
def qdc_g_cell(m):
    """A power cell out of an Enforcer's chestplate. The clamps are his."""
    stuff(m, "iron", "gore", "steel", "black")
    m.mat("glass", "plain", ["#0a3050", "#2a90d8", "#c8f4ff"], 275, glow=("#60c8ff", .5))
    m.mat("arc", "plain", ["#a0e0ff", "#ffffff"], 276, glow=("#e0f8ff", 9))
    m.mat("plate", "worn", ["#0a0c10", "#20262c", "#434c54", "#78828a"], 277)
    m.ball((-.8, 0, 0), (1.6, 6.8, 7.2), "root", "gore", 5, 12, lumps=.12)
    ring = lambda r, x, t: [(x, math.cos(a) * r, math.sin(a) * r, t) for a in np.linspace(0, TAU, 17)]
    m.tube(ring(6.6, .6, 1.3), "root", "plate", 7)
    m.tube(ring(4.4, 3.0, .7), "root", "steel", 6)
    h = m.bone("h", "root", (0, 0, 0))
    m.tube([(0, 0, 0, 3.4), (4.4, 0, 0, 3.4), (5.8, 0, 0, 2.2)], h, "glass", 12)
    m.ball((5.4, 0, 0), (1.3, 2.0, 2.0), h, "arc", 5, 9)
    for i in range(4):
        a = i * TAU / 4 + TAU / 8
        c, s = math.cos(a), math.sin(a)
        m.box((.2, c * 6.2 - 1.3, s * 6.2 - 1.3), (3.6, c * 6.2 + 1.3, s * 6.2 + 1.3), "root", "plate")
        m.tube([(3.2, c * 6.0, s * 6.0, .7), (5.6, c * 4.6, s * 4.6, .6), (6.0, c * 2.8, s * 2.8, .3)], "root", "iron", 6)
        m.tube([(1, c * 7, s * 7, .8), (-.4, c * 9.4, s * 9.8, .75), (-3, c * 10.6, s * 11, .7)], "root", "black", 6)
    beating(m, size=.35)


@model
def qdc_g_shell(m):
    """Three plates off a thing with too many legs. They have taken root."""
    stuff(m, "raw", "gore")
    m.mat("shell", "scales", ["#120a08", "#41231a", "#7a4630", "#b07a50"], 278)
    m.mat("rim", "bone", ["#2a1810", "#6a4a30", "#b89868", "#e0cca0"], 279)
    m.ball((-1, 0, -1), (2.6, 7.0, 10), "root", "raw", 7, 11, lumps=.12, seed=4)
    for i, (z, w, d, h) in enumerate(((8.5, 12.5, 6.6, 7.0), (.5, 11.4, 7.4, 6.6), (-7.2, 9.0, 6.4, 5.8))):
        m.ball((-3.2, 0, z), (d, w, h), "root", "shell", 9, 15, lumps=.045, seed=i + 7)
        rim = [(-3.0 - math.cos(a) * (d + .1), math.sin(a) * (w + .1), z - h * .42 - 1.2 * math.cos(a), .85) for a in np.linspace(-1.75, 1.75, 13)]
        m.tube(rim, "root", "rim", 6)
        for y in (-.62, 0, .62):                            # a row of blunt horns
            m.tube([(-3.0 - d * math.cos(y) * .92, y * w, z + 1.4, 1.7), (-3.0 - d * math.cos(y) * 1.25, y * w * 1.12, z + 3.8, 1.1), (-3.0 - d * math.cos(y) * 1.38, y * w * 1.2, z + 6.6, .1)], "root", "rim", 6)
    for s in (1, -1):                                       # small legs that never learned to stop
        for k in range(3):
            b = m.bone(f"l{s}{k}", "root", (-1, s * 7, 5 - k * 6))
            z = 5 - k * 6
            m.tube([(-1, s * 7, z, .9), (0, s * 13, z + 3, .8), (3.4, s * 15.5, z - 1, .5), (5.0, s * 14.4, z - 4.6, .04)], b, "shell", 5)
    m.anim("scuttle", 12, lambda t: {f"l{s}{k}": (s * 9 * W(t, 1, k * .33), 0, 8 * W(t, 1, k * .33 + .25)) for s in (1, -1) for k in range(3)})
    m.loop = .08


# ---------------------------------------------------------------------------
# The Masterpiece's own (from 17 on): nobody else has them
# ---------------------------------------------------------------------------
@model
def qdc_g_fist(m):
    """A dead man's fist, twice too big, with an iron knuckle and a coil wound round the wrist."""
    stuff(m, "raw", "gore", "iron", "steel")
    m.mat("skin", "flesh", ["#12180f", "#35432c", "#5d6f49", "#8ca070"], 281)
    m.mat("coil", "metal", ["#2a1408", "#6a3818", "#a8643a", "#dc9c68"], 282)
    m.mat("arc", "plain", ["#58b0ff", "#d8f0ff"], 283, glow=("#c8ecff", 9))
    m.tube([(-1, 0, 0, 3.4), (3, 0, 0, 4.6), (8, 0, 0, 5.0), (13, 0, 0, 4.6)], "root", "skin", 11)
    m.ball((19, 0, 0), (6.6, 7.4, 6.4), "root", "skin", 8, 12, lumps=.05, seed=2)
    for i in range(4):                                      # knuckles, each in its ring
        y = (i - 1.5) * 3.5
        m.tube([(22, y, 3.6, 2.0), (26.2, y, 1.6, 2.1), (26.0, y, -2.6, 1.9), (21.5, y, -4.4, 1.7)], "root", "skin", 8)
        m.ball((26.4, y, 1.8), (2.3, 1.9, 2.3), "root", "steel", 5, 8)
        m.tube([(27.8, y, 2.2, 1.1), (30.6, y, 2.8, .1)], "root", "steel", 6)
    m.tube([(17, 6.4, 1, 2.2), (22, 7.6, -1.6, 2.1), (25.4, 4.4, -4.6, 1.8)], "root", "skin", 8)
    for k in range(5):
        x = 4.2 + k * 2.1
        m.tube([(x, math.cos(a) * 5.6, math.sin(a) * 5.6, .85) for a in np.linspace(0, TAU, 15)], "root", "coil", 6)
    b = m.bone("s", "root", (9, 0, 5))
    for s in (1, -1):
        m.tube([(5, s * 4.4, 4, .9), (6, s * 6.4, 8, .8)], "root", "iron", 6)
        m.ball((6, s * 6.6, 9), 1.5, b, "arc", 5, 8)
    m.tube([(6, -6.6, 9, .5), (7.4, -2.4, 12, .4), (5, 1.6, 10.6, .4), (6, 6.6, 9, .5)], b, "arc", 4)
    seam(m, .5, 4.2)
    m.anim("spark", 8, lambda t: dict(s=(16 * W(t, 3), 0, 9 * W(t, 2), 0, 0, .7 * abs(W(t, 3)))))
    m.loop = .06


@model
def qdc_g_rod(m):
    """A crown of copper with the rod still in it. It hums before the weather does."""
    eyes(m, ["#184a80", "#a0e0ff"], "#80d0ff")
    stuff(m, "iron", "gore")
    m.mat("coil", "metal", ["#2a1408", "#6a3818", "#a8643a", "#dc9c68"], 282)
    m.mat("arc", "plain", ["#58b0ff", "#d8f0ff"], 283, glow=("#c8ecff", 9))
    for z, r in ((3.6, 5.9), (5.4, 5.6)):
        m.tube([(math.cos(a) * r + .2, math.sin(a) * r * .92, z, .75) for a in np.linspace(0, TAU, 17)], "root", "iron", 6)
    for i in range(6):
        a = i * TAU / 6 + .3
        m.tube([(math.cos(a) * 5.7, math.sin(a) * 5.2, 5, .7), (math.cos(a) * 4.0, math.sin(a) * 3.8, 8.6, .6), (0, 0, 10, .6)], "root", "iron", 5)
    m.tube([(0, 0, 9, 1.3), (0, 0, 17, .9), (0, 0, 25, .35)], "root", "coil", 8)
    for k in range(4):
        m.tube([(math.cos(a) * (2.7 - k * .4), math.sin(a) * (2.7 - k * .4), 11 + k * 2.1, .6) for a in np.linspace(0, TAU, 11)], "root", "coil", 5)
    b = m.bone("s", "root", (0, 0, 20))
    m.ball((0, 0, 25.4), 1.7, b, "arc", 6, 9)
    for a in (0, 2.1, 4.2):
        c, s = math.cos(a), math.sin(a)
        m.tube([(0, 0, 25, .5), (c * 3.4, s * 3.4, 22, .4), (c * 2, s * 2, 18.6, .3), (c * 4, s * 4, 15, .1)], b, "arc", 4)
    for s in (1, -1):                                       # and what it sees by
        eyeball(m, (5.0, s * 2.1, .7), 1.6, (1, s * .1, 0), lid="iron")
    m.anim("spark", 9, lambda t: dict(s=(0, 0, 120 * t + 40 * W(t, 2))))
    m.loop = .07


@model
def qdc_g_storm(m):
    """A heart in a glass bell. It is always raining in there."""
    stuff(m, "raw", "gore", "iron", "bone")
    m.mat("coil", "metal", ["#2a1408", "#6a3818", "#a8643a", "#dc9c68"], 282)
    m.mat("meat", "muscle", ["#120a1c", "#34204c", "#604080", "#9a78b8"], 284)
    m.mat("arc", "plain", ["#58b0ff", "#d8f0ff"], 283, glow=("#c8ecff", 9))
    m.ball((-.8, 0, 0), (1.6, 7.2, 7.6), "root", "gore", 5, 12, lumps=.12)
    hole(m, 6.6)
    h = m.bone("h", "root", (1, 0, 0))
    m.ball((2.6, 0, -.4), (4.2, 4.4, 5.4), h, "meat", 8, 12, lumps=.10, seed=5)
    for y, z in ((1.8, 4.6), (-1.6, 5.0), (.4, 5.4)):
        m.tube([(2, y, z - 1, 1.3), (1.6, y * 1.8, z + 2.4, 1.0), (-.5, y * 2.6, z + 4, .9)], h, "coil", 6)
    b = m.bone("s", "root", (3, 0, 0))
    rng = np.random.default_rng(12)
    for i in range(6):                                      # it creeps about over it
        a = i * TAU / 6
        p, q = [], a
        for k in range(5):
            q += rng.uniform(-.5, .7)
            r = 5.6 - k * 1.0
            p.append((3.4 + k * .95, math.cos(q) * r, math.sin(q) * r * 1.12, .5 - k * .07))
        m.tube(p, b, "arc", 4)
    m.anim("beat", 10, lambda t: dict(h=(0, 0, 0, [0, 1, .3, .7, .1, 0, 0, 0, 0, 0][int(t * 10 + .5) % 10], 0, 0), s=(50 * W(t, 2), 0, 0)))
    m.loop = .08


@model
def qdc_g_hands(m):
    """Two arms, from two people, neither of whom was asked. They fidget."""
    stuff(m, "raw", "gore", "iron", "bone")
    m.mat("skina", "flesh", ["#1a120d", "#4c3a2c", "#7c6450", "#b89c82"], 285)
    m.mat("skinb", "flesh", ["#12131a", "#34384a", "#5a6076", "#9096ac"], 286)
    m.box((-3.4, -5, -4), (-.4, 5, 6), "root", "iron", taper=.9)
    m.ball((-.6, 0, 0), (2.2, 6.4, 6.6), "root", "raw", 6, 10, lumps=.13, seed=6)
    for s, skin in ((1, "skina"), (-1, "skinb")):
        u = m.bone(f"u{s}", "root", (-2, s * 4, 4)); f = m.bone(f"f{s}", u, (-6, s * 17, 13)); h = m.bone(f"h{s}", f, (7, s * 21, 21))
        m.ball((-2, s * 4.6, 4), 3.2, u, skin, 6, 9)
        m.tube([(-2, s * 4, 4, 2.9), (-5, s * 11, 9, 2.9), (-6, s * 17, 13, 2.3)], u, skin, 9)
        m.ball((-6, s * 17, 13), 2.4, f, skin, 6, 8)
        m.tube([(-6, s * 17, 13, 2.2), (0, s * 19.4, 17.4, 2.5), (7, s * 21, 21, 1.7)], f, skin, 9)
        m.tube([(-4.6 + math.cos(a) * .4, s * 8.4 + math.cos(a) * 3.0 * -.5 * s, 7.2 + math.sin(a) * 3.4, .4) for a in np.linspace(0, TAU, 11)], u, "gore", 4)
        m.ball((9.4, s * 21.4, 22), (3.0, 2.4, 1.6), h, skin, 6, 9)
        for k in range(4):
            y = s * 21.4 + (k - 1.5) * 1.35
            m.tube([(11.4, y, 22.4, .75), (14.6, y + (k - 1.5) * .5, 22.4 - .3 * k, .65), (16.6, y + (k - 1.5) * .6, 20.2 - .3 * k, .4)], h, skin, 5)
        m.tube([(9, s * 19.4, 21.6, .85), (11.8, s * 17.4, 20.6, .7), (13.8, s * 17.2, 19.2, .4)], h, skin, 5)
    m.anim("fidget", 16, lambda t: {**{f"u{s}": (s * 6 * W(t, 1, .2 * s), 6 * W(t, 1, .3), 5 * W(t)) for s in (1, -1)},
                                    **{f"f{s}": (0, 9 * W(t, 1, .4 * s), s * 7 * W(t, 2, .1)) for s in (1, -1)},
                                    **{f"h{s}": (20 * W(t, 2, .25 * s), 24 * W(t, 2, .5 * s), 0) for s in (1, -1)}})
    m.loop = .07


# ---------------------------------------------------------------------------
# What is left of whoever it was, opened up and waiting
# ---------------------------------------------------------------------------
@model
def qdc_carcass(m):
    from bodies import ribcage, spine
    stuff(m, "raw", "bone", "gore", "gut", "iron")
    m.bone("lie", "root", (0, 0, 0))
    puddle(m, 32, seed=261)
    # On its back, split from the throat down: ribcage() stands up, so lie it down
    m.ball((0, 0, 3.4), (17, 9.5, 4.0), "root", "raw", 8, 14, lumps=.10, seed=3)
    m.ball((2, 0, 5.4), (12, 5.0, 2.8), "root", "gore", 6, 12, lumps=.08)
    for i in range(8):
        x = 12 - i * 3.0
        for s in (1, -1):
            w = 8.2 + 1.6 * math.sin((i + 1) / 9 * math.pi)
            m.tube([(x, s * 5.6, 3.4, .95), (x + .4, s * (w + 1.0), 7.8, .85), (x + .8, s * (w - 1.2), 12.4, .6), (x + 1, s * (w - 3.6), 14.6 - (i % 3), .06)], "root", "bone", 5)
    rng = np.random.default_rng(5)
    p = np.array((-6.0, 3.0, 6.4))
    pts = []
    for i in range(16):
        pts.append((*p, 1.7 + .25 * math.sin(i * 1.8)))
        p = p + np.array((rng.uniform(-3.4, 2.4), rng.uniform(1.0, 2.6) if i < 9 else rng.uniform(-3, 1), -.62 if p[2] > 1.8 else 0))
    m.tube(pts, "root", "gut", 8)
    for x, y, a in ((18, 4, .5), (17, -6, -.6), (-15, 8, 2.4), (-17, -5, 3.4)):
        c, s = math.cos(a), math.sin(a)
        m.tube([(x * .7, y * .8, 3, 3.0), (x + c * 5, y + s * 5, 2.6, 2.4), (x + c * 11, y + s * 11, 1.8, 1.8)], "root", "raw", 8)
        m.ball((x + c * 12, y + s * 12, 1.8), 2.0, "root", "bone", 5, 7)


def icons():
    """The pictures of the parts: qdc/gfx/qdc/part1.tga and so on."""
    from PIL import Image
    names = "shambler saw gun stitched hunter cluster heart furnace hound wings legs spines tentacle widow cell shell fist rod storm hands".split()
    view = {"stitched": (12, 62), "hunter": (12, 62), "cluster": (12, 62), "heart": (12, 62), "furnace": (12, 62), "hound": (12, 62), "wings": (14, 150), "legs": (14, 140), "spines": (14, 130), "widow": (12, 62), "cell": (12, 62), "shell": (14, 130), "rod": (12, 62), "storm": (12, 62), "hands": (14, 140)}
    only = sys.argv[2:]                                     # (icons fist rod: just those)
    for i, n in enumerate(names):
        if only and n not in only:
            continue
        m = Model("qdc_g_" + n)
        m.res, m.fine = 128, 1.5
        MODELS["qdc_g_" + n](m)
        m.write(os.path.join(mm.OUT, "qdc_g_" + n + ".mdl"))
        im = np.asarray(m.preview(0, 400, view.get(n, (35, 60))).convert("RGB")).astype(np.uint8)
        seen = (im != 40).any(axis=2)
        lit = np.clip(im.astype(np.int16) * 1.35 + 8, 0, 255).astype(np.uint8)
        rgba = np.dstack([lit * seen[..., None], (seen * 255).astype(np.uint8)])
        Image.fromarray(rgba, "RGBA").resize((96, 96), Image.LANCZOS).save(
            os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "gfx", "qdc", "part%d.tga" % (i + 1)))


if __name__ == "__main__":
    props.MODELS = MODELS
    props.FINE = {}
    if sys.argv[1:2] == ["icons"]:
        icons()
    else:
        props.main()
