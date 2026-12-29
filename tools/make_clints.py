#!/usr/bin/env python3
"""What grows on the Clints, and what the brothers have put there.

    python3 tools/make_clints.py              all of it, into qdc/progs
    python3 tools/make_clints.py -p out.png   and a picture

The plants are drawn by the thousand (src/csqc/trees.qc), so they are small.
"""
import math

import numpy as np

import make_models as mm
from make_castle import gait
from make_horrors import filth
from make_models import model

if __name__ == "__main__":
    mm.MODELS.clear()
BARK = ["#120d09", "#33261a", "#5a4430", "#7e6448"]
GREEN = ["#131c0a", "#2c3f14", "#4a6420", "#6b8630", "#93a648"]
STONE = ["#3c3c3a", "#6e6d68", "#9c998e", "#c2beb0"]


def still(m):
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


def blade(m, o, a, l, h, w, mat, bend=.5):
    """One blade: a strip of three points a side, both ways round."""
    o = np.array(o, float)
    d, s = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0))
    v = [o - s * w, o + s * w, o + d * l * bend * .6 + (0, 0, h * .66) - s * w * .7, o + d * l * bend * .6 + (0, 0, h * .66) + s * w * .7, o + d * l + (0, 0, h)]
    t = [(0, 1, 2), (1, 3, 2), (2, 3, 4)]
    m.add(v, t + [(x, z, y) for x, y, z in t], [(.2, .95), (.8, .95), (.25, .4), (.75, .4), (.5, .04)], "root", mat)


def tuft(m, r, n, l, h, mat="grass", at=(0, 0), spread=5):
    for _ in range(n):
        blade(m, (at[0] + r.normal(0, spread), at[1] + r.normal(0, spread), -1), r.uniform(0, math.tau), r.uniform(.4, 1) * l, r.uniform(.6, 1.1) * h, r.uniform(.8, 1.5), mat)


def bloom(m, r, at, h, size, mat, heart="heart"):
    """A stalk and a flat face, turned up to the light (and to whoever is looking down)."""
    x, y = at
    dx, dy = r.normal(0, 2, 2)
    m.tube([(x, y, -1, .35), (x + dx, y + dy, h, .25)], "root", "grass", 3)
    c = np.array((x + dx, y + dy, h))
    v, uv, tr = [c], [(.5, .5)], []
    n = 10
    for k in range(n):
        a, q = k * math.tau / n + r.uniform(0, .2), size * (1 if k % 2 else .5)
        v.append(c + (q * math.cos(a), q * math.sin(a) , q * .32 * (1 if k % 2 else .4))); uv.append((.5 + .45 * math.cos(a), .5 + .45 * math.sin(a)))
    for k in range(n):
        e = 1 + (k + 1) % n
        tr += [(0, e, 1 + k), (0, 1 + k, e)]
    m.add(v, tr, uv, "root", mat)
    m.ball((*c[:2], c[2] + .5), size * .26, "root", heart, 3, 5)


def leaves(m, seed):
    m.mat("grass", "leaf", GREEN, seed)
    m.mat("heart", "plain", ["#8a5c10", "#d8a028", "#f0c850"], seed + 1)


@model
def qdc_tuft(m):
    r = np.random.default_rng(1301)
    leaves(m, 1301)
    tuft(m, r, 26, 9, 15)
    still(m)


@model
def qdc_tussock(m):
    """The long kind, that has gone to seed."""
    r = np.random.default_rng(1311)
    m.mat("grass", "leaf", ["#1c2410", "#48501e", "#7a7a36", "#a49c56", "#c8bc7c"], 1311)
    tuft(m, r, 40, 17, 26, spread=4)
    still(m)


def patch(m, seed, n, cols, h, size, spread=16):
    r = np.random.default_rng(seed)
    leaves(m, seed)
    for i, c in enumerate(cols):
        m.mat(f"petal{i}", "plain", c, seed + 5 + i)
    tuft(m, r, 16, 7, 9, spread=spread * .6)
    for i in range(n):
        a, d = r.uniform(0, math.tau), spread * math.sqrt(r.random())
        bloom(m, r, (d * math.cos(a), d * math.sin(a)), h * r.uniform(.7, 1.2), size * r.uniform(.8, 1.2), f"petal{i % len(cols)}")
    still(m)


@model
def qdc_oxeye(m):
    patch(m, 1321, 11, [["#b0a89c", "#e4ded2", "#fbf8f0"]], 13, 4)


@model
def qdc_cowslip(m):
    patch(m, 1331, 12, [["#a87410", "#dca824", "#f6d458"], ["#b08a20", "#e8c448", "#f8e48c"]], 11, 3.2)


@model
def qdc_cranesbill(m):
    patch(m, 1341, 12, [["#4a2c74", "#7a54b0", "#a888d4"], ["#6a2c5c", "#a8508c", "#d088b4"]], 12, 3.8)


@model
def qdc_heather(m):
    """Low and round, and purple all over the top."""
    r = np.random.default_rng(1351)
    m.mat("grass", "leaf", ["#10140a", "#28301a", "#424a28", "#5c6236"], 1351)
    m.mat("bell", "leaf", ["#3a1c38", "#6c3a68", "#985c90", "#c08cb8"], 1352)
    for _ in range(34):
        a, d = r.uniform(0, math.tau), 15 * math.sqrt(r.random())
        x, y, h = d * math.cos(a), d * math.sin(a), (17 - d * .5) * r.uniform(.8, 1.15)
        blade(m, (x * .4, y * .4, -1), a, d * .7, h * .8, 1.4, "grass")
        q = np.array((x, y, h))
        m.tube([(*(q * (.8, .8, .55)), .5), (*(q * (.95, .95, .85)), 1.7), (*(q * (1.05, 1.05, 1.1)), .2)], "root", "bell", 4)
    still(m)


@model
def qdc_fern(m):
    """The kind that lives down in the grikes, out of the wind."""
    m.mat("frond", "leaf", ["#0c1608", "#1f3a12", "#38601e", "#588434", "#7ca24c"], 1361)
    r = np.random.default_rng(1361)
    for i in range(11):
        a, l, h = i * math.tau / 11 + r.uniform(-.2, .2), r.uniform(17, 28), r.uniform(14, 24)
        d, s = np.array((math.cos(a), math.sin(a), 0)), np.array((-math.sin(a), math.cos(a), 0))
        v, uv, tr = [], [], []
        for k in range(7):
            t = k / 6
            c = d * l * t + (0, 0, h * math.sin(t * 2.4))
            w = (1 + 6.5 * t * (1 - t) * 2.4) * (1 if k % 2 else .5)
            v += [c - s * w - (0, 0, w * .3), c + (0, 0, .8), c + s * w - (0, 0, w * .3)]
            uv += [(.1, .05 + .9 * t), (.5, .05 + .9 * t), (.9, .05 + .9 * t)]
        for k in range(6):
            q = k * 3
            for a1, b1 in ((0, 1), (1, 2)):
                t1 = [(q + a1, q + b1, q + a1 + 3), (q + b1, q + b1 + 3, q + a1 + 3)]
                tr += t1 + [(x, z, y) for x, y, z in t1]
        m.add(v, tr, uv, "root", "frond")
    still(m)


def fir(m, seed, tall, lean, width=1.0):
    """A pine with weather on one side of it, and a good deal more alive than the ones in the wood."""
    m.mat("bark", "bark", ["#1a100a", "#46301e", "#7a5434", "#a0764c"], seed); m.mat("needle", "leaf", ["#0a140a", "#1a2e16", "#2f4a22", "#4a6a30", "#6e8842"], seed + 1)
    r = np.random.default_rng(seed)
    at = lambda z: np.array((lean * z * z / tall, 3 * math.sin(z * .025 + seed), z))
    m.tube([(*at(z), tall * .046 * (1 - z / tall * .92)) for z in np.linspace(-6, tall, 7)], "root", "bark", 7)
    for i in range(5):
        a = i * math.tau / 5 + r.uniform(0, .5)
        m.tube([(0, 0, 8, tall * .03), (math.cos(a) * 14, math.sin(a) * 14, 2, tall * .02), (math.cos(a) * 26, math.sin(a) * 26, -4, .4)], "root", "bark", 4)
    n = int(tall / 15)
    for i in range(n):
        t = i / (n - 1)
        z, reach, k = tall * (.2 + .78 * t), tall * (.25 * (1 - t) ** .75 + .04) * width, 7 + int(5 * (1 - t))
        c = at(z)
        v, uv, tr = [c + (0, 0, reach * .4)], [(.5, .03)], []
        for j in range(k * 2):
            a = j * math.pi / k + i * 1.3 + r.uniform(-.12, .12)
            q = reach * (r.uniform(.8, 1.16) if j % 2 == 0 else r.uniform(.42, .58)) * (1 + (.3 if lean > 0 else 0) * math.cos(a))
            v.append(c + (math.cos(a) * q, math.sin(a) * q, -reach * (.3 if j % 2 == 0 else .02) + r.uniform(-3, 3)))
            uv.append((.05 + .9 * j / (k * 2), .97 if j % 2 == 0 else .5))
        for j in range(k * 2):
            e = 1 + (j + 1) % (k * 2)
            tr += [(0, e, 1 + j), (0, 1 + j, e)]
        m.add(v, tr, uv, "root", "needle")
    still(m)


@model
def qdc_fir1(m):
    fir(m, 1371, 250, .0)


@model
def qdc_fir2(m):
    fir(m, 1381, 300, .06, .85)


@model
def qdc_fir3(m):
    """A young one."""
    fir(m, 1391, 120, .04, 1.25)


@model
def qdc_cairn(m):
    """Flat stones, one on another, by somebody with a good eye."""
    r = np.random.default_rng(1401)
    m.mat("stone", "stone", STONE, 1401); m.mat("moss", "leaf", GREEN, 1402)
    z = -3
    for i, w in enumerate((20, 17, 15, 11.5, 9.5, 6.5, 4)):
        h = (8, 7, 7, 6, 6, 5, 6)[i]
        n = 8
        ring = lambda q, zz: [(x0 + q * w * k * math.cos(-a), y0 + q * w * k * .86 * math.sin(-a), zz) for a, k in zip(ang, wob)]
        ang, wob = np.arange(n) * math.tau / n + r.uniform(0, 1), r.uniform(.84, 1.12, n)
        x0, y0 = r.normal(0, 1.2, 2)
        m._grid([ring(.8, z), ring(1, z + h * .3), ring(.97, z + h * .75), ring(.7, z + h)], "root", "stone", cap=(True, True))
        z += h - .4
    still(m)


@model
def qdc_ropepost(m):
    """What the end of a bridge is tied to."""
    m.mat("wood", "bark", BARK, 1411); m.mat("rope", "bark", ["#2a2114", "#62512f", "#948058", "#b8a67c"], 1412)
    m.tube([(0, 0, -8, 7), (0, 0, 40, 6.2), (0, 0, 66, 5.6), (0, 0, 68, 3)], "root", "wood", 8)
    for z in (44, 47, 50, 53):
        m.tube([(7.4 * math.cos(a), 7.4 * math.sin(a), z, 1.7) for a in np.linspace(0, math.tau, 11)], "root", "rope", 5, smooth=False)
    m.tube([(0, 6, 48, 1.8), (-14, 8, 30, 1.6), (-26, 8, 0, 1.6)], "root", "rope", 5)
    still(m)


@model
def qdc_saint(m):
    """Nobody remembers which. Hands folded, mouth shut."""
    m.mat("stone", "stone", STONE, 1421); m.mat("moss", "leaf", GREEN, 1422)
    m.box((-15, -15, -4), (15, 15, 14), "root", "stone"); m.box((-12, -12, 14), (12, 12, 20), "root", "stone")
    m.tube([(0, 0, 20, 11), (0, 0, 40, 8.6), (0, 0, 58, 9), (0, 0, 72, 10.4), (-.6, 0, 80, 7), (0, 0, 84, 4.4)], "root", "stone", 12, flat=.8, up=(1, 0, 0))
    m.ball((.6, 0, 91), (6, 5.4, 7.2), "root", "stone", 9, 12)
    m.tube([(-3, 0, 101, 1), (-4.6, 0, 96, 6.2), (-4.8, 0, 88, 7.4), (-3, 0, 80, 8.6)], "root", "stone", 10)
    for y in (1, -1):
        m.tube([(0, y * 9, 77, 3.4), (3, y * 11, 66, 3.6), (8, y * 6, 60, 3), (10, y * 1.2, 66, 1.8)], "root", "stone", 7)
    for i, (x, y, z) in enumerate(((-9, 7, 22), (9, -9, 21), (-6, -9, 74), (12, 10, 13))):
        m.ball((x, y, z), (5, 5, 2.4), "root", "moss", 4, 8)
    still(m)


@model
def qdc_creel(m):
    """The brothers' basket: a rope goes up out of it, and over the gorge."""
    m.mat("wicker", "bark", ["#1c130a", "#4e3a20", "#806238", "#a88a58"], 1431); m.mat("rope", "bark", ["#2a2114", "#62512f", "#948058", "#b8a67c"], 1432); m.mat("in", "plain", ["#080604", "#1a130b"], 1433)
    m.tube([(0, 0, 0, 20), (0, 0, 10, 26), (0, 0, 24, 28)], "root", "wicker", 14, cap=(True, False))
    m.tube([(0, 0, 24, 25.5), (0, 0, 8, 22), (0, 0, 7, 1)], "root", "in", 14, cap=(False, False))
    for z, k in ((6, 24.5), (14, 27.6), (24, 28.6)):
        m.tube([(k * math.cos(a), k * math.sin(a), z, 1.5) for a in np.linspace(0, math.tau, 19)], "root", "wicker", 5, smooth=False)
    for i in range(4):
        a = i * math.tau / 4 + .78
        m.tube([(27 * math.cos(a), 27 * math.sin(a), 23, 1), (0, 0, 92, 1)], "root", "rope", 4)
    m.tube([(0, 0, 90, 2.6), (0, 0, 96, 2.6)], "root", "rope", 6); m.tube([(0, 0, 92, 1.4), (0, 0, 220, 1.4)], "root", "rope", 5)
    still(m)


@model
def qdc_swingrope(m):
    """The knot at the end of it, which is what you hold on to. The rest of the rope is the client's (src/csqc/rope.qc)."""
    m.mat("rope", "bark", ["#2a2114", "#62512f", "#948058", "#c8b68c"], 1441)
    m.tube([(0, 0, 14, 1.4), (0, 0, 5, 1.6), (0, 0, 3, 4), (0, 0, -1, 5), (0, 0, -5, 3.6), (0, 0, -7, 1.6), (0, 0, -9, 2.4), (0, 0, -16, 3.4)], "root", "rope", 8)
    still(m)


def rock(m, c, r, bone, mat, seed, rough=.16, rows=9, cols=14, flat=2.6):
    """A lump with corners on it: a ball, cut by a few planes and pushed about."""
    rng = np.random.default_rng(seed)
    cuts = [(d / np.linalg.norm(d), rng.uniform(.74, .92)) for d in rng.normal(0, 1, (int(flat * 5), 3))]
    c, r = np.array(c, float), np.array(r, float)
    v, uv, tr = [], [], []
    for i in range(rows + 1):
        for j in range(cols + 1):
            a, b = (j % cols) * math.tau / cols, math.pi * i / rows
            d = np.array((math.sin(b) * math.cos(a), math.sin(b) * math.sin(a), math.cos(b)))
            k = min([1.0] + [w / max(.01, d @ n) for n, w in cuts if d @ n > .01])
            k *= 1 + rough * .35 * math.sin(a * 3 + b * 5 + seed) * math.sin(b)
            v.append(c + d * r * k); uv.append((j / cols * .96 + .02, i / rows * .96 + .02))
    w = cols + 1
    for i in range(rows):
        for j in range(cols):
            q = i * w + j
            tr += [(q, q + w, q + 1), (q + 1, q + w, q + w + 1)]
    m.add(v, tr, uv, bone, mat)


def lichen(seed):
    """Grey, and what has settled on it in ten thousand years of not being disturbed."""
    return filth(seed, .35, .3)


def wether_mats(m):
    m.mat("rock", "stone", ["#26282a", "#55585a", "#83857f", "#aeaea2", "#cfcdbd"], 1451, fine_paint=lichen(1451)); m.mat("moss", "flesh", ["#1a2409", "#34481a", "#54702a", "#7c9440"], 1452)
    m.mat("eye", "plain", ["#c8e8ff", "#ffffff"], 1453, glow=("#d8f0ff", 8)); m.mat("dark", "plain", ["#070809", "#121416"], 1454)


@model
def qdc_wether(m):
    """A grey wether: a stone that lies in a field looking like a sheep. This is one that got up."""
    wether_mats(m)
    m.bone("hips", "root", (0, 0, 2)); m.bone("chest", "hips", (0, 0, 10)); m.bone("head", "chest", (14, 0, 30))
    rock(m, (0, 0, 4), (17, 19, 14), "hips", "rock", 3)
    rock(m, (0, 0, 30), (25, 31, 25), "chest", "rock", 4, rows=11, cols=18)
    rock(m, (-8, 9, 48), (13, 14, 10), "chest", "rock", 5); rock(m, (-10, -12, 46), (11, 11, 9), "chest", "rock", 6)
    for x, y, z, r in ((-6, 2, 57.4, 8), (4, 17, 49, 7), (-8, -14, 54, 6.4), (2, -20, 45, 5)):
        m.ball((x, y, z), (r, r * 1.1, 2.2), "chest", "moss", 4, 9)
    rock(m, (20, 0, 32), (12, 13, 11), "head", "rock", 7)                     # it hasn't much of a head. It hasn't needed one
    for y in (5, -5):
        m.ball((29.4, y, 34), (3, 3.4, 2.6), "head", "dark", 5, 8); m.ball((31.4, y, 34), 1.7, "head", "eye", 5, 7)
    m.ball((22, 0, 42), (8, 8, 2), "head", "moss", 4, 8)
    for sd, y in (("l", 1), ("r", -1)):
        m.bone("arm" + sd, "chest", (2, y * 28, 38)); m.bone("fore" + sd, "arm" + sd, (4, y * 34, 17)); m.bone("leg" + sd, "hips", (0, y * 11, 0)); m.bone("shin" + sd, "leg" + sd, (0, y * 12, -10))
        rock(m, (2, y * 31, 37), (13, 11, 13), "arm" + sd, "rock", 8 + y); rock(m, (3, y * 34, 24), (9, 8.6, 12), "arm" + sd, "rock", 12 + y)
        rock(m, (6, y * 35, 6), (13, 11.6, 15), "fore" + sd, "rock", 16 + y); m.ball((0, y * 33, 49), (7, 6, 2), "arm" + sd, "moss", 4, 8)
        rock(m, (0, y * 12, -4), (10, 9.6, 11), "leg" + sd, "rock", 20 + y); rock(m, (3, y * 12.4, -16), (13, 10.6, 8.6), "shin" + sd, "rock", 24 + y)
    gait(m, .8, right=(0, -16, -20), left=(0, -16, -20), heavy=1.5)


@model
def qdc_wetherlie(m):
    """And one that hasn't yet."""
    wether_mats(m)
    rock(m, (0, 0, -8), (33, 38, 26), "root", "rock", 4, rows=11, cols=18); rock(m, (-14, 20, -12), (17, 15, 15), "root", "rock", 5); rock(m, (18, -22, -16), (15, 14, 12), "root", "rock", 7)
    for x, y, z, r in ((-6, 4, 14.4, 11), (10, 14, 9, 8), (-10, -14, 9, 8)):
        m.ball((x, y, z), (r, r * 1.1, 2.4), "root", "moss", 4, 9)
    still(m)


if __name__ == "__main__":
    mm.main()
