#!/usr/bin/env python3
"""What stands about in the far north and in the burnt country.

    python3 tools/make_scene.py                 all of them, into qdc/progs
    python3 tools/make_scene.py -p out.png qdc_throne     some, and a picture

They stand on the floor at z = 0 and face +x, like those of make_props.py.
"""
import math

import numpy as np

import make_props as mp
from bodies import OLD_BONE, RAW, cloth, flayed, lay, long_bone, skeleton, skull
from make_flock import pine
from make_horrors import RUST, filth
from make_models import W
from make_props import around, candle, candles, chain, drips, main, model, puddle, skulls, stuff
from mdl import hexc

mp.MODELS.clear()
ICE = ["#1c3448", "#41677f", "#7ba3b8", "#b9d6e0", "#eef8fa"]
RIME = ["#5a5c68", "#8c909c", "#b8bcc6", "#dcdfe4", "#f4f5f6"]


def spire(m, x, y, l, r, seed=1, mat="ice", lean=.2, z=0, bone="root", down=False):
    """One long splinter, broken into facets."""
    rng = np.random.default_rng(seed)
    a, k = rng.uniform(0, math.tau), -1 if down else 1
    dx, dy = math.cos(a) * lean * l, math.sin(a) * lean * l
    m.tube([(x, y, z, r), (x + dx * .3, y + dy * .3, z + k * l * .35, r * .82), (x + dx * .7, y + dy * .7, z + k * l * .72, r * .5), (x + dx, y + dy, z + k * l, .1)], bone, mat, 6, smooth=False)


@model
def qdc_icicle(m):
    """From the roof, and waiting."""
    m.mat("ice", "metal", ICE, 501)
    rng = np.random.default_rng(5)
    for i in range(11):
        a, d = i * 2.4, 3.2 * math.sqrt(i) * 1.6
        spire(m, d * math.cos(a), d * math.sin(a), rng.uniform(44, 96) * (1.25 - d / 20), 5.2 - d * .16, i, z=191, lean=.03, down=True)
    m.ball((0, 0, 190), (17, 17, 5), "root", "ice", 5, 12, lumps=.12)


def pane(m, r, hole=False):
    """A pool with a lid on it. Then without."""
    rng = np.random.default_rng(77)
    m.mat("lid", "metal", ["#5c86a0", "#9cc4d8", "#d4ecf6", "#f4fcff"], 505); m.mat("line", "plain", ["#1c3c52", "#2c5870"], 506); m.mat("deep", "plain", ["#04121c", "#0a2636", "#123a50"], 507)
    edge = [(r * (1 + .14 * math.sin(3 * a + 1) + .07 * math.sin(7 * a)) * math.cos(a), r * (1 + .14 * math.sin(3 * a + 1) + .07 * math.sin(7 * a)) * math.sin(a)) for a in np.linspace(0, math.tau, 33)[:-1]]
    def disc(pts, z, mat):
        v = [(0, 0, z)] + [(x, y, z) for x, y in pts]
        m.add(v, [(0, 1 + (i + 1) % len(pts), 1 + i) for i in range(len(pts))], [(.5 + x / r * .4, .5 + y / r * .4) for x, y, _ in v], "root", mat)
        m.add(v, [(0, 1 + i, 1 + (i + 1) % len(pts)) for i in range(len(pts))], [(.5 + x / r * .4, .5 + y / r * .4) for x, y, _ in v], "root", mat)
    disc(edge, .5, "deep" if hole else "lid")
    if hole:
        for i in range(17):                                                        # what is left of it, on end round the edge
            a, k = i * math.tau / 17 + rng.uniform(-.1, .1), rng.uniform(.72, 1.02)
            x, y, w = r * k * math.cos(a), r * k * math.sin(a), rng.uniform(5, 10)
            m.box((x, y, 1.6 + rng.uniform(0, 3)), (w, w * .7, 1.1), "root", "lid", ry=rng.uniform(-24, 24), rz=math.degrees(a)) if "ry" in m.box.__code__.co_varnames else m.ball((x, y, 1.4), (w, w * .7, 1.5), "root", "lid", 4, 6)
        return
    for i in range(6):                                                             # it has carried somebody before
        a, x, y = i * 1.047 + rng.uniform(-.3, .3), 0.0, 0.0
        pts = [(0, 0, .9)]
        for _ in range(5):
            a += rng.uniform(-.5, .5); x += r * .16 * math.cos(a); y += r * .16 * math.sin(a); pts.append((x, y, .9))
        for p, q in zip(pts, pts[1:]):
            d = math.hypot(q[0] - p[0], q[1] - p[1]); nx, ny = -(q[1] - p[1]) / d * .55, (q[0] - p[0]) / d * .55
            m.add([(p[0] + nx, p[1] + ny, .9), (q[0] + nx, q[1] + ny, .9), (q[0] - nx, q[1] - ny, .9), (p[0] - nx, p[1] - ny, .9)], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], [(.1, .1), (.9, .1), (.9, .9), (.1, .9)], "root", "line")


@model
def qdc_thinice(m):
    """Somebody has already cracked it."""
    pane(m, 58)


@model
def qdc_icehole(m):
    pane(m, 58, True)


@model
def qdc_page(m):
    """Written with whatever there was. Weighted down with whatever there was."""
    def hand(rgb, g):
        n = rgb.shape[0]
        y, x = np.mgrid[0:n, 0:n] / n
        for i in range(9):
            line = abs(y - .12 - i * .085 - .006 * np.sin(x * 60 + i)) < .012
            rgb[line & (x > .1) & (x < (.9 if i < 8 else .45)) & (np.sin(x * 47 + i * 5) > -.75)] = hexc("#2a1c18")
        rgb[((x - .74) / .2) ** 2 + ((y - .78) / .15) ** 2 < 1 + .3 * np.sin(np.arctan2(y - .78, x - .74) * 7)] = hexc("#5c1008")
    m.mat("paper", "cloth", ["#8a7a58", "#c8b88c", "#e8dcb4", "#f8f0d4"], 508, fine_paint=hand); stuff(m, "iron")
    for dx, z, a in ((0, 1.1, 0), (3, .6, .3)):
        c, q = math.cos(a), math.sin(a)
        p = [(dx + x * c - y * q, x * q + y * c, z + k) for x, y, k in ((-10, -13, 0), (10, -13, 1.2), (10, 13, 0), (-10, 13, 1.6))]
        m.add(p, [(0, 2, 1), (0, 3, 2), (0, 1, 2), (0, 2, 3)], [(1, 1), (1, 0), (0, 0), (0, 1)], "root", "paper")
    m.tube([(-9, 8, 2, 1.1), (-1, 12, 2.2, 1.1)], "root", "iron", 6)


@model
def qdc_shard(m):
    """One of them, on its way to somebody. It points along x."""
    m.mat("ice", "metal", ICE, 504)
    m.tube([(-20, 0, 0, .8), (-13, .6, .4, 3.4), (0, 0, 0, 2.9), (13, -.5, -.3, 1.7), (25, 0, 0, .25)], "root", "ice", 6)
    m.tube([(-17, 1, 1, .5), (-9, 4, 2.6, 1.9), (3, 5.4, 3.4, .25)], "root", "ice", 5)
    m.tube([(-16, -1, -1, .5), (-8, -4, 1.6, 1.7), (1, -5.6, 2.2, .25)], "root", "ice", 5)


@model
def qdc_icespire(m):
    """It grew up to meet them."""
    m.mat("ice", "metal", ICE, 502); m.mat("rime", "stone", RIME, 503)
    rng = np.random.default_rng(8)
    for i in range(9):
        a, d = i * 2.4, 4.2 * math.sqrt(i)
        spire(m, d * math.cos(a), d * math.sin(a), rng.uniform(26, 62) * (1.2 - d / 26), 6.4 - d * .2, i + 20, lean=.28)
    m.ball((0, 0, 0), (17, 18, 7), "root", "rime", 6, 14, lumps=.12)


@model
def qdc_icebody(m):
    """Still looking at whatever it was."""
    m.mat("ice", "metal", ICE, 504); m.mat("rime", "stone", RIME, 505)
    lay(m, skeleton, dict(hips=(0, 0, 0, 0, 0, 24), chest=(4, -10, 14), head=(10, -26, 20), arml=(70, -70, 0), armr=(-30, -120, 0), forel=(0, -50, 0), forer=(0, -40, 0), legl=(8, -14, 0), legr=(-8, 14, 0), shinr=(0, 20, 0)), (0, 0, 2), 0)
    rng = np.random.default_rng(11)
    for i in range(16):                                     # a cage of it, and gaps to see in by
        a = i * math.tau / 16 + rng.uniform(-.1, .1)
        if i in (15, 0, 1):
            continue
        d = rng.uniform(12, 17)
        spire(m, d * math.cos(a), d * math.sin(a), rng.uniform(36, 78), rng.uniform(4, 6.4), i + 40, lean=.06)
    for i in range(4):
        spire(m, 15, (i - 1.5) * 6, rng.uniform(12, 26), 3.6, i + 60, lean=.1)
    m.ball((0, 0, 0), (21, 21, 7), "root", "rime", 6, 14, lumps=.1)


@model
def qdc_runestone(m):
    """Older than anybody who can read it. They keep the letters red."""
    glyphs = (((0, 0, 0, 14), (0, 0, 7, 4), (0, 5, 7, 9)), ((0, 0, 0, 14), (0, 3, 6, 7), (6, 7, 0, 11)), ((3, 0, 3, 14), (3, 0, 7, 4), (3, 0, -1, 4)), ((0, 0, 0, 14), (7, 0, 7, 14), (0, 4, 7, 9)), ((0, 0, 7, 14), (7, 0, 0, 14)), ((0, 0, 0, 14), (0, 7, 7, 1), (0, 7, 7, 13)))

    def carve(rgb, g):
        n = rgb.shape[0]
        for row in range(5):
            for i in range(3):
                gx, gy = n * .27 + i * n * .17, n * .1 + row * n * .17
                for a, b, c, d in glyphs[(i * 5 + row * 7) % 6]:
                    for t in np.linspace(0, 1, 70):
                        x, y = int(gx + (a + (c - a) * t) * n / 90), int(gy + (b + (d - b) * t) * n / 110)
                        rgb[y:y + 2, x:x + 2] = hexc("#d83018"); g[y:y + 1, x:x + 1] = True
                        rgb[y + 2:y + 3, x:x + 2] *= .4
    m.mat("face", "stone", ["#1c1d22", "#3a3c42", "#5e6066", "#86888c"], 506, fine_paint=carve); m.mat("stone", "stone", ["#1c1d22", "#3a3c42", "#5e6066", "#86888c"], 507); m.mat("rime", "stone", RIME, 508)
    out = [(-15, 0), (-17, 30), (-14, 62), (-7, 82), (3, 86), (11, 76), (16, 48), (15, 0)]
    vs = [(6, y, z) for y, z in out] + [(-5, y, z * .97) for y, z in out]
    n = len(out)
    uv = [(.5 + y / 36, 1 - z / 88) for y, z in out] * 2
    m.add(vs[:n], [(0, i, i + 1) for i in range(1, n - 1)], uv[:n], "root", "face")
    m.add(vs, [(n, n + i + 1, n + i) for i in range(1, n - 1)] + [t for i in range(n) for t in ((i, (i + 1) % n, n + i), ((i + 1) % n, n + (i + 1) % n, n + i))] + [t for i in range(n) for t in ((i, n + i, (i + 1) % n), ((i + 1) % n, n + i, n + (i + 1) % n))], uv, "root", "stone")
    m.ball((0, 0, 0), (16, 23, 6), "root", "rime", 5, 13, lumps=.1); m.tube([(0, -7, 82, 3), (0, 2, 86, 4), (0, 10, 77, 3)], "root", "rime", 7)


@model
def qdc_campfire(m):
    """Out. Somebody scratched a circle round it first."""
    stuff(m, "plank", "iron", "stone")
    m.mat("ash", "stone", ["#141414", "#34312e", "#5c5854", "#86827c"], 509); m.mat("ember", "plain", ["#7a1c04", "#e06010"], 510, glow=("#ff8020", .3))
    m.ball((0, 0, 0), (13, 13, 2.6), "root", "ash", 5, 12, lumps=.1); m.ball((1, 0, 1.4), (6, 5, 2.4), "root", "ember", 5, 9, lumps=.15)
    for i, (x, y, _) in enumerate(around(9, 15)):
        m.ball((x, y, 1.6), (4.2, 3.8, 3.2), "root", "stone", 5, 7, lumps=.12, seed=i)
    for a in (.3, 1.5, 2.6, 3.9, 5.2):
        m.tube([(11 * math.cos(a), 11 * math.sin(a), 1, 1.6), (0, 0, 7, 1.2)], "root", "plank", 6)
    for y in (-20, 20):
        m.tube([(0, y, 0, 1.2), (0, y * .96, 30, 1.0)], "root", "iron", 5)
    m.tube([(0, -21, 30, 1), (0, 21, 30, 1)], "root", "iron", 5)
    chain(m, (0, 0, 21), (0, 0, 30)); m.ball((0, 0, 15), (7, 7, 6), "root", "iron", 6, 11)


@model
def qdc_antlers(m):
    """The people of the outpost put these up so that it will know they were here first."""
    stuff(m, "plank", "iron")
    skulls(m)
    m.mat("horn", "bone", ["#1c140c", "#4a3a28", "#7c6648", "#a89272"], 511); m.mat("rag", "cloth", ["#160606", "#3c0e0c", "#661a16", "#8a3028"], 512)
    m.tube([(0, 0, 0, 4), (0, 0, 60, 3.2), (0, 0, 92, 2.6)], "root", "plank", 8)
    for z, k, t in ((50, 1.0, 40), (68, 1.2, -30), (86, 1.5, 0)):
        a = math.radians(t)
        skull(m, (5 * math.cos(a), 5 * math.sin(a), z), (0, 10, t), k, lat=9, lon=12)
        for s in (1, -1):
            p = lambda u, v, w: (u * math.cos(a) - s * v * math.sin(a), u * math.sin(a) + s * v * math.cos(a), z + w)
            m.tube([(*p(4, 3 * k, 5 * k), 1.6), (*p(2, 11 * k, 11 * k), 1.4), (*p(6, 17 * k, 20 * k), 1.0), (*p(11, 16 * k, 28 * k), .1)], "root", "horn", 6)
            m.tube([(*p(2, 11 * k, 11 * k), 1.1), (*p(8, 14 * k, 13 * k), .1)], "root", "horn", 5); m.tube([(*p(5, 16 * k, 18 * k), 1.0), (*p(2, 22 * k, 22 * k), .1)], "root", "horn", 5)
    cloth(m, [(3.6, -6, 46), (5, 0, 46), (3.6, 6, 46)], 26, "root", "rag", 3); cloth(m, [(-3.6, 6, 62), (-5, 0, 62), (-3.6, -6, 62)], 34, "root", "rag", 6)
    for i, (x, y, _) in enumerate(around(5, 8)):
        m.ball((x, y, 1), (5, 5, 4), "root", "bone", 5, 7, lumps=.14, seed=i)


@model
def qdc_prow(m):
    """The front of a ship, a week's walk from any water."""
    stuff(m, "plank", "iron")
    m.mat("carved", "bark", ["#1a0e06", "#4a2e18", "#7c5430", "#a67c4c"], 513); m.mat("shield", "worn", ["#200806", "#5c1812", "#8c3424", "#b86c48"], 514); m.mat("rime", "stone", RIME, 515); m.mat("eye", "plain", ["#c08018", "#ffd060"], 516, glow=("#ffd060", 9))
    m.tube([(-20, 0, 6, 9), (2, 0, 14, 8), (18, 0, 36, 6.4), (22, 0, 64, 5), (16, 0, 86, 4.6), (22, 0, 100, 5.6), (36, 0, 101, 3.6), (46, 0, 96, 2)], "root", "carved", 11)
    m.tube([(26, 0, 95, 3), (40, 0, 90, 1.6)], "root", "carved", 7)
    for y in (1, -1):
        m.ball((27, y * 4.4, 104), 1.8, "root", "eye", 5, 7); m.tube([(18, y * 3, 104, 2), (10, y * 7, 112, 1.4), (6, y * 6, 120, .1)], "root", "carved", 6)
        for k in range(5):
            z = 8 + k * 8
            m.tube([(-54, y * (24 + k * 1.6), z + 4, 1.9), (-26, y * (22 + k * 1.4), z, 1.9), (-2, y * (13 + k * .6), z + 3, 1.8), (15 + k * 1.6, y * 2, z + 16, 1.6)], "root", "plank", 6, flat=1.6)
        for k in range(3):
            c = np.array((-46 + k * 17, y * (31 - k * 2.6), 40))
            m.tube([(*c, 9.4), (*(c + (0, y * 1.6, 0)), 9.0)], "root", "shield", 13); m.ball(c + (0, y * 1.6, 0), 2.8, "root", "iron", 5, 8)
    for x in (-50, -32, -14):
        m.tube([(x, -26, 42, 1.8), (x, -20, 10, 2.2), (x, 0, 2, 2.4), (x, 20, 10, 2.2), (x, 26, 42, 1.8)], "root", "plank", 6)
    m.ball((-28, 0, 4), (32, 25, 8), "root", "rime", 6, 14, lumps=.07)


@model
def qdc_beacon(m):
    """Third Survey, north line, marker nine. The light still turns."""
    m.mat("case", "worn", ["#10120c", "#2c3022", "#4c523c", "#72785a"], 517, fine_paint=filth(517, .2, .3)); stuff(m, "steel", "black"); m.mat("rime", "stone", RIME, 518)
    m.mat("lamp", "plain", ["#a01008", "#ff4020", "#ffc0a0"], 519, glow=("#ff5030", 9)); m.mat("mark", "plain", ["#8c7010", "#d8b828"], 520, paint=lambda rgb, g: rgb.__setitem__(np.add.outer(np.arange(64), np.arange(64)) % 16 < 8, hexc("#141210")))
    for x, y, _ in around(4, 15, 0, .7):
        m.tube([(0, 0, 20, 1.6), (x, y, 0, 1.4)], "root", "steel", 6); m.box((x - 3, y - 3, 0), (x + 3, y + 3, 1.6), "root", "steel")
    m.box((-8, -8, 14), (8, 8, 34), "root", "case", taper=.9); m.box((-8.4, -8.4, 22), (8.4, 8.4, 25), "root", "mark"); m.box((8, -5, 26), (8.8, 5, 32), "root", "black")
    m.tube([(0, 0, 34, 2), (0, 0, 84, 1.3)], "root", "steel", 7)
    for z in (46, 58, 70):
        m.tube([(-9 + (z - 46) * .2, 0, z, .7), (9 - (z - 46) * .2, 0, z, .7)], "root", "steel", 4); m.tube([(0, -9 + (z - 46) * .2, z, .7), (0, 9 - (z - 46) * .2, z, .7)], "root", "steel", 4)
    m.ball((0, 0, 86), 4, "root", "lamp", 6, 9); m.ball((0, 0, 1), (16, 16, 4), "root", "rime", 5, 12, lumps=.12)
    m.tube([(8, -3, 28, 1), (22, -9, 4, 1), (40, -6, 1, 1), (52, 4, 1, 1)], "root", "black", 5)


@model
def qdc_ringgate(m):
    """They carried it up here in pieces to have a way home. It was nearly finished."""
    stuff(m, "steel", "iron", "black"); m.mat("rime", "stone", RIME, 521); m.mat("glow", "plain", ["#4838a0", "#9070ff", "#e0d0ff"], 522, glow=("#b090ff", .35))
    n = 15
    for i in range(n):
        if i in (3, 4, 9):
            continue
        a, b = (i + .06) * math.tau / n - 1.4, (i + .94) * math.tau / n - 1.4
        p = [(0, 38 * math.cos(q), 40 + 38 * math.sin(q), 5.4) for q in np.linspace(a, b, 4)]
        m.tube(p, "root", "steel" if i % 2 else "iron", 8, smooth=False)
        q = (a + b) / 2
        m.box((-6.4, 38 * math.cos(q) - 3, 40 + 38 * math.sin(q) - 3), (6.4, 38 * math.cos(q) + 3, 40 + 38 * math.sin(q) + 3), "root", "glow" if i % 4 == 0 else "black", turn=(math.degrees(q), 0, 0))
    for x, y, t in ((24, 30, 20), (30, 12, 70)):            # the pieces that weren't up yet
        m.tube([(x - 8 * math.cos(t), y - 8 * math.sin(t), 5, 5.4), (x, y, 6.6, 5.4), (x + 8 * math.cos(t), y + 8 * math.sin(t), 5, 5.4)], "root", "steel", 8, smooth=False)
    m.box((-14, -20, 0), (14, 20, 5), "root", "iron", taper=.9); m.ball((0, 0, 1), (24, 40, 4), "root", "rime", 5, 15, lumps=.1)
    for y in (-26, 26):
        m.tube([(10, y, 2, 1.4), (30, y * 1.4, 1, 1.4), (44, y, 1, 1.4)], "root", "black", 5)


@model
def qdc_nest(m):
    """Fur, ribs, a boot. It is still warm in the middle."""
    stuff(m, "bone", "gore", "hide", "gut", "boot"); skulls(m)
    m.mat("fur", "bark", ["#2c2c34", "#5e5e68", "#93939c", "#c0bfc0"], 523, fine_paint=filth(523, .8, .2))
    m.ball((0, 0, 1), (28, 28, 6), "root", "fur", 6, 18, lumps=.1); m.ball((0, 0, 5), (13, 13, 3), "root", "gore", 5, 12, lumps=.14)
    rng = np.random.default_rng(9)
    for i in range(26):
        a = i * math.tau / 26
        r = rng.uniform(20, 27); b = a + rng.uniform(.4, .9)
        long_bone(m, (r * math.cos(a), r * math.sin(a), rng.uniform(4, 11)), (r * 1.04 * math.cos(b), r * 1.04 * math.sin(b), rng.uniform(4, 14)), rng.uniform(.7, 1.3), "root")
    for i, (x, y, _) in enumerate(around(4, 17, 0, .5)):
        skull(m, (x, y, 10), (20 * i, 0, 70 * i), 1.0, jaw=None, lat=8, lon=11)
    m.tube([(4, -4, 6, 2.4), (10, -9, 8, 2.2), (14, -8, 12, 2.0)], "root", "gut", 7)


@model
def qdc_icehung(m):
    """It keeps them up out of the way until it wants them."""
    stuff(m, "iron"); m.mat("ice", "metal", ICE, 524); m.mat("rime", "stone", RIME, 525)
    m.bone("swing", "root", (0, 0, 190))
    m.tube([(0, 0, 98, 1.6), (1, 0, 140, 2.2), (0, 0, 191, 4)], "swing", "ice", 6)
    flayed(m, spill=1)
    m.bones["hips"] = ("swing", np.array((0, 0, -1.0)))
    for i, (x, y, z, l) in enumerate(((3, 6, 42, 20), (-2, -7, 40, 26), (2, -2, 30, 14), (1, 9, 52, 12), (3, -9, 56, 15), (0, 2, 82, 12))):
        spire(m, x, y, l, 1.8, i + 70, z=z, lean=.04, bone="swing", down=True)
    m.ball((0, 0, 92), (5.4, 6, 9), "swing", "rime", 6, 10, lumps=.12)
    puddle(m, 24, seed=41)
    m.anim("sway", 12, lambda t: dict(swing=(1.6 * W(t), 1.2 * W(t, 1, .25), 8 * W(t)), hips=(180, 0, 0, 0, 0, 72), legl=(-3, 4, 0), legr=(5, 2, 0), chest=(0, 4, 0), head=(6, -24, 0), arml=(24, -150, 0), armr=(-20, -160, 0), forel=(0, -14, 0), forer=(0, -10, 0)))
    m.loop = .22


@model
def qdc_snowpine1(m):
    snowed(m, 71, 150)


@model
def qdc_snowpine2(m):
    snowed(m, 77, 118, .3)


def snowed(m, seed, tall, bare=0.0):
    """A pine, with as much on it as it will hold."""
    m.mat("bark", "bark", ["#0c0806", "#261a12", "#443022", "#624a36"], seed); m.mat("green", "leaf", ["#0a100c", "#1c2a20", "#324634", "#4a6048"], seed + 1); m.mat("snow", "stone", RIME, seed + 2)
    rng = np.random.default_rng(seed)
    m.tube([(0, 0, -4, 6), (0, 0, tall * .4, 4.2), (1, 0, tall, .3)], "root", "bark", 8)
    n = 9
    for k in range(n):
        z = tall * (.16 + .8 * k / n); r = tall * .33 * (1 - k / n) + 4
        for i in range(9 - k // 2):
            if rng.random() < bare:
                continue
            a = i * math.tau / (9 - k // 2) + rng.uniform(-.2, .2) + k
            c, s = math.cos(a), math.sin(a); l = r * rng.uniform(.8, 1.15); w = l * .3
            tip = (c * l, s * l, z - l * .34)
            for mat, up in (("green", 0), ("snow", 2.2)):
                f = 1 if mat == "green" else .84
                v = [(c * 2, s * 2, z + up), (c * l * .55 - s * w * f, s * l * .55 + c * w * f, z - l * .12 + up * .6), (tip[0] * f, tip[1] * f, tip[2] + up + (1 - f) * l * .3), (c * l * .55 + s * w * f, s * l * .55 - c * w * f, z - l * .12 + up * .6), (c * l * .5, s * l * .5, z - l * .02 + up * 1.4)]
                t = [(0, 4, 1), (1, 4, 2), (2, 4, 3), (3, 4, 0)]
                m.add(v, t + [(a_, c_, b_) for a_, b_, c_ in t], [(.5, 0), (0, .5), (.5, 1), (1, .5), (.5, .5)], "root", mat)


# ---------------------------------------------------------------------------
# The burnt country, and the castle
# ---------------------------------------------------------------------------
@model
def qdc_burnttree(m):
    """It is still on fire on the inside."""
    m.mat("bark", "bark", ["#040404", "#100e0d", "#221e1c", "#3a3430"], 531); m.mat("ember", "plain", ["#6a1804", "#e06010", "#ffb040"], 532, glow=("#ff8020", .4))
    rng = np.random.default_rng(14)

    def limb(o, d, l, r, depth):
        o, d = np.array(o, float), np.array(d, float) / np.linalg.norm(d)
        pts = [(*o, r)]
        for i in range(4):
            d = d + rng.normal(0, .17, 3); d /= np.linalg.norm(d)
            o = o + d * l / 4
            pts.append((*o, r * (1 - .2 * (i + 1))))
            if depth and i > 0:
                limb(o, d + rng.normal(0, .7, 3) + (0, 0, .2), l * rng.uniform(.35, .6), r * .56, depth - 1)
        m.tube(pts, "root", "bark", 7 if r > 3 else 5, smooth=False)
        if r > 3:
            q = [np.array(p[:3]) for p in pts]
            m.tube([(*(p + (r * .7, 0, 0)), .9) for p in q[:4]], "root", "ember", 5)
    limb((0, 0, -4), (0, 0, 1), 86, 7, 2)


@model
def qdc_burntframe(m):
    """The corner of a house. The rest of it went up."""
    m.mat("coal", "bark", ["#040404", "#12100f", "#262220", "#403a36"], 533); m.mat("ember", "plain", ["#6a1804", "#e06010", "#ffb040"], 534, glow=("#ff8020", .3)); m.mat("ash", "stone", ["#141414", "#34312e", "#5c5854", "#86827c"], 535)
    for x, y, h, t in ((-34, -34, 92, 3), (-34, 34, 70, -6), (34, -34, 46, 5), (0, -34, 80, -2)):
        m.box((x - 4, y - 4, 0), (x + 4, y + 4, h), "root", "coal", turn=(t, t * .6, 0))
    m.box((-38, -36, 82), (6, -30, 89), "root", "coal", turn=(0, 7, 0)); m.box((-37, -34, 60), (-31, 36, 67), "root", "coal", turn=(-8, 0, 0)); m.box((-30, -30, 0), (36, -24, 7), "root", "coal", turn=(0, -14, 24)); m.box((-20, 4, 2), (30, 10, 8), "root", "coal", turn=(0, 9, -40))
    m.ball((-4, 0, 0), (34, 32, 6), "root", "ash", 6, 16, lumps=.13); m.ball((-14, -16, 3), (11, 9, 4), "root", "ember", 5, 10, lumps=.2); m.ball((14, 8, 2), (8, 6, 3.4), "root", "ember", 5, 9, lumps=.2)


def beast_of_the_field(m, k, wool):
    """Lying on its side with its legs out, and black down one half."""
    m.mat("coat", "stone" if wool else "flesh", ["#1a1614", "#4a443c", "#8a8274", "#b8b0a0"] if wool else ["#120a06", "#3a2214", "#5e3c24", "#84603e"], 536 + wool, fine_paint=filth(536 + wool, .9, .7)); m.mat("burnt", "bark", ["#040404", "#141110", "#2a2422", "#443a36"], 538); stuff(m, "gore", "gut", "bone")
    m.tube([(-20 * k, 0, 7 * k, 6 * k), (-10 * k, 0, 9 * k, 9 * k), (6 * k, 0, 9 * k, 9 * k), (16 * k, 0, 8 * k, 6.4 * k)], "root", "coat", 11)
    m.tube([(-19 * k, 1, 9 * k, 5.6 * k), (-6 * k, 2, 12 * k, 8 * k), (4 * k, 2, 12 * k, 7.6 * k)], "root", "burnt", 10)
    m.tube([(15 * k, 0, 8 * k, 4 * k), (23 * k, -4 * k, 5 * k, 3.4 * k), (30 * k, -7 * k, 3 * k, 2.2 * k)], "root", "burnt", 8)
    for x, y, a in ((-16, -8, -12), (-11, -8, 8), (8, -8, -9), (13, -8, 12)):
        m.tube([(x * k, y * k * .6, 7 * k, 2 * k), ((x + a * .5) * k, (y - 8) * k, 6 * k, 1.4 * k), ((x + a) * k, (y - 16) * k, 3 * k, 1.1 * k)], "root", "burnt", 6)
    m.ball((0, -7 * k, 6 * k), (7 * k, 3 * k, 4 * k), "root", "gore", 5, 9, lumps=.16)
    for i in range(6):
        m.tube([((-5 + i * 2) * k, -4 * k, 13 * k, .6 * k), ((-5 + i * 2) * k, -10 * k, 9 * k, .7 * k), ((-5 + i * 2) * k, -10 * k, 4 * k, .1)], "root", "bone", 5)
    m.tube([(2 * k, -8 * k, 3, 1.5 * k), (6 * k, -15 * k, 1.6, 1.5 * k), (0, -19 * k, 1.4, 1.3 * k), (-7 * k, -16 * k, 1.4, 1.2 * k)], "root", "gut", 7)
    puddle(m, 26 * k, seed=51 + wool, at=(0, -8 * k))


@model
def qdc_deadsheep(m):
    beast_of_the_field(m, .8, 1)


@model
def qdc_deadcow(m):
    beast_of_the_field(m, 1.5, 0)


@model
def qdc_throne(m):
    """Built for somebody a good deal larger, by somebody who was told to."""
    stuff(m, "stone", "iron", "gore"); skulls(m)
    m.mat("gilt", "worn", ["#1a1006", "#4a3010", "#7c5820", "#ac8440", "#d2b070"], 541); m.mat("cushion", "cloth", ["#160204", "#40080a", "#701414", "#94302a"], 542)
    m.box((-26, -40, 0), (30, 40, 6), "root", "stone", taper=.96); m.box((-20, -32, 6), (22, 32, 12), "root", "stone", taper=.95)
    m.box((-14, -20, 12), (14, 20, 32), "root", "stone"); m.box((-11, -16, 32), (13, 16, 35.4), "root", "cushion"); m.box((-18, -22, 12), (-10, 22, 92), "root", "stone", taper=.94); m.box((-10.6, -15, 38), (-8.6, 15, 82), "root", "cushion")
    for y in (1, -1):
        m.box((-14, y * 20 - 4, 30), (15, y * 20 + 4, 48), "root", "stone"); m.ball((14, y * 20, 49), (6, 5, 4.4), "root", "gilt", 6, 10)
        for k in range(3):
            m.tube([(18, y * 20 + (k - 1) * 3, 49, 1.5), (21, y * 20 + (k - 1) * 3.6, 46, 1.2), (20, y * 20 + (k - 1) * 3.4, 41, .1)], "root", "gilt", 5)
        m.tube([(-14, y * 20, 90, 3.6), (-14, y * 25, 104, 2.8), (-10, y * 22, 122, .1)], "root", "gilt", 7); m.tube([(-14, y * 9, 92, 2.8), (-14, y * 11, 108, 2.0), (-12, y * 8, 116, .1)], "root", "gilt", 6)
        skull(m, (15, y * 12, 22), (0, 0, 0), 1.4, jaw=14)
    # over the back of it, a hand: closed
    m.ball((-12, 0, 100), (5, 8, 8), "root", "gilt", 7, 11)
    for k in range(4):
        m.tube([(-10, -6 + k * 4, 107, 2.2), (-4, -6 + k * 4, 104, 2.2), (-5, -6 + k * 4, 97, 1.8)], "root", "gilt", 6)
    m.tube([(-9, 9, 98, 2.4), (-3, 4, 95, 2.2), (-3, -2, 96, 1.6)], "root", "gilt", 6)
    m.ball((3, 0, 36), (8, 10, 1.4), "root", "gore", 4, 10, lumps=.1); drips(m, [(14.4, 4, 35, 22), (14.4, -5, 35, 14), (14.4, 9, 34, 9)])


@model
def qdc_maiden(m):
    """Standing open. It has a face, and the face is quite pleasant."""
    stuff(m, "iron", "gore", "black", "steel"); m.mat("case", "worn", RUST, 543, fine_paint=filth(543, .5, .3))
    half = [(0, 14, 0), (0, 15, 20), (0, 13, 40), (0, 15.5, 56), (0, 11, 70), (0, 7, 78), (0, 6.6, 88)]
    rows = [[(-10 + 12 * math.cos(a), r * math.sin(a), z) for a in np.linspace(math.pi * .5, math.pi * 1.5, 9)] for _, r, z in half]
    m._grid([r + [(p[0] + 1.6, p[1] * .88, p[2]) for p in r[::-1]] for r in rows], "root", "case")
    for y in (1, -1):                                       # two doors, and what is on the inside of them
        c = np.array((-10, y * 15, 0)); t = math.radians(y * 104)
        turn = lambda p: (c[0] + (p[0] - c[0]) * math.cos(t) - (p[1] - c[1]) * math.sin(t), c[1] + (p[0] - c[0]) * math.sin(t) + (p[1] - c[1]) * math.cos(t), p[2])
        rows = [[turn((-10 + 12 * math.sin(a), y * r * math.cos(a), z)) for a in np.linspace(0, math.pi * .5, 6)] for _, r, z in half[:6]]
        m._grid([r + [(p[0] * 1.0 + .8, p[1] * 1.03, p[2]) for p in r[::-1]] for r in rows], "root", "case")
        for z in (22, 32, 42, 52, 62):
            for a in (.35, .8, 1.2):
                p, q = turn((-10 + 11 * math.sin(a), y * 13 * math.cos(a), z)), turn((-10 + 2 * math.sin(a), y * 5 * math.cos(a), z))
                m.tube([(*p, 1.1), (*q, .06)], "root", "iron", 5)
    m.ball((-12, 0, 86), (8, 7.4, 9), "root", "case", 8, 12)
    m.tube([(-4.4, 0, 89, 1.2), (-3.2, 0, 85, 1.5)], "root", "case", 5); m.tube([(-4.6, -2.4, 81.6, .5), (-3.8, 0, 81, .7), (-4.6, 2.4, 81.6, .5)], "root", "case", 5)
    for y in (2.6, -2.6):
        m.ball((-5.4, y, 87.6), (.9, 1.4, .7), "root", "black", 4, 7)
    puddle(m, 27, seed=61); drips(m, [(-9, 3, 40, 26), (-9, -5, 56, 30), (-9, 0, 30, 20)])


@model
def qdc_wheel(m):
    """It turns, a little, on its own."""
    stuff(m, "plank", "iron", "gore"); flayed(m)
    m.bone("hub", "root", (0, 0, 52)); m.bones["hips"] = ("hub", np.array((0, 0, -1.0)))
    for y in (-1, 1):
        m.tube([(-10, y * 38, 0, 3), (-4, 0, 56, 3)], "root", "plank", 6)
    m.tube([(-14, 0, 52, 3), (4, 0, 52, 3.4)], "root", "iron", 8)
    m.tube([(-2, 42 * math.cos(a), 52 + 42 * math.sin(a), 3) for a in np.linspace(0, math.tau, 25)], "hub", "plank", 6)
    for i in range(8):
        a = i * math.tau / 8
        m.tube([(-2, 0, 52, 2), (-2, 41 * math.cos(a), 52 + 41 * math.sin(a), 1.6)], "hub", "plank", 5)
    puddle(m, 32, seed=66)
    m.anim("turn", 12, lambda t: dict(hub=(9 * W(t), 0, 0), hips=(0, 0, 0, 4, 0, 47), chest=(0, 4, 0), head=(16 * W(t, 1, .1), 30, 0), arml=(118, 0, 0), armr=(-118, 0, 0), legl=(34, 0, 0), legr=(-34, 0, 0), shinl=(20, 0, 0), shinr=(-24, 0, 0)))
    m.loop = .2


@model
def qdc_racked(m):
    """The rollers at each end are worn smooth."""
    stuff(m, "plank", "iron", "gore")
    m.box((-52, -17, 14), (52, 17, 18), "root", "plank")
    for x in (-46, 46):
        for y in (-14, 14):
            m.box((x - 3, y - 3, 0), (x + 3, y + 3, 14), "root", "plank")
        m.tube([(x * 1.12, -20, 21, 3.4), (x * 1.12, 20, 21, 3.4)], "root", "plank", 8)
        for a in (0, 1.57):
            m.tube([(x * 1.12 - 9 * math.cos(a), 21, 21 - 9 * math.sin(a), 1), (x * 1.12 + 9 * math.cos(a), 21, 21 + 9 * math.sin(a), 1)], "root", "iron", 5)
    lay(m, flayed, dict(hips=(0, -88, 0, 0, 0, 21), chest=(0, 0, 0), head=(0, -6, 26), arml=(168, 0, 0), armr=(-168, 0, 0), legl=(8, 0, 0), legr=(-8, 0, 0)), (0, 0, 0), 0)
    for y in (1, -1):
        chain(m, (-40, y * 6, 22), (-50, y * 7, 23)); chain(m, (32, y * 5, 22), (50, y * 6, 23))
    puddle(m, 34, seed=71); drips(m, [(0, 17.2, 17, 13), (-12, -17.2, 17, 11), (10, 17.2, 17, 9)])


@model
def qdc_armour(m):
    """A suit of it on a stand. Empty. Probably."""
    import make_castle as mc
    mc.knight(m, 545, 1.05, helm="great")
    for b, (p, v) in list(m.bones.items()):
        if b == "hips":
            m.bones[b] = ("root", np.array((0, 0, -1.0)))
    stuff(m, "plank", "steel")
    m.box((-13, -13, -29), (13, 13, -23.6), "root", "plank", taper=.9)
    m.tube([(11, 0, -24, .8), (11.6, 0, 12, 2.2), (11.2, 0, 16, 1.2)], "root", "steel", 6); m.box((10, -6, 10), (12.6, 6, 12), "root", "steel")
    m.parts = [(b, v + (0, 0, 28.8), t, u, k) for b, v, t, u, k in m.parts]
    m.bones = {b: (p, v + (0, 0, 28.8) if b != "root" else v) for b, (p, v) in m.bones.items()}
    m.anim("still", 1, lambda t: dict(arml=(-6, -36, 0), armr=(6, -36, 0), forel=(-14, -44, 0), forer=(14, -44, 0), head=(0, 8, 0)))


@model
def qdc_firebowl(m):
    """An iron basket on three legs, as high as your chest."""
    stuff(m, "iron", "plank"); m.mat("fire", "plain", ["#b03008", "#ff8018", "#ffd060"], 546, glow=("#ffb040", 9)); m.mat("ember", "plain", ["#5a1404", "#c04c0c", "#ff9830"], 547, glow=("#ff8020", .4))
    for x, y, _ in around(3, 1):
        m.tube([(x * 6, y * 6, 40, 1.3), (x * 3, y * 3, 24, 1.3), (x * 14, y * 14, 0, 1.5)], "root", "iron", 6)
    for z, r in ((34, 7), (42, 12), (50, 14)):
        m.tube([(r * math.cos(a), r * math.sin(a), z, 1.0) for a in np.linspace(0, math.tau, 15)], "root", "iron", 5)
    for i in range(10):
        a = i * math.tau / 10
        m.tube([(5 * math.cos(a), 5 * math.sin(a), 32, 1), (12 * math.cos(a), 12 * math.sin(a), 42, 1), (15 * math.cos(a), 15 * math.sin(a), 53, .6)], "root", "iron", 5)
    m.ball((0, 0, 42), (11, 11, 6), "root", "ember", 6, 12, lumps=.12)
    rng = np.random.default_rng(3)
    for i in range(9):
        a, d = i * 2.4, 2.6 * math.sqrt(i)
        m.bone(f"f{i}", "root", (d * math.cos(a), d * math.sin(a), 45)); l = rng.uniform(14, 28) * (1.2 - d / 12)
        m.tube([(d * math.cos(a), d * math.sin(a), 43, 3.4), (d * math.cos(a) * 1.1, d * math.sin(a) * 1.1, 45 + l * .5, 2.6), (d * math.cos(a) * .7, d * math.sin(a) * .7, 45 + l, .1)], f"f{i}", "fire", 5)
    m.anim("burn", 8, lambda t: {f"f{i}": (14 * W(t, 1, i * .37), 14 * W(t, 1, i * .23), 30 * W(t, 1, i * .11), 0, 0, 2 * W(t, 2, i * .3)) for i in range(9)})
    m.loop = .09


@model
def qdc_oilpot(m):
    """Hung over the way in. Somebody up there still keeps it hot."""
    stuff(m, "iron", "plank"); m.mat("oil", "plain", ["#140a02", "#3c2408", "#8a5a14", "#d89a34"], 548, glow=("#e0a040", .12))
    m.bone("pot", "root", (0, 0, 176))
    for y in (-1, 1):
        chain(m, (0, y * 21, 176), (0, y * 21, 192))
    m.tube([(0, -24, 176, 1.8), (0, 24, 176, 1.8)], "root", "iron", 6)
    m.tube([(0, 0, 154, 6), (0, 0, 157, 14), (0, 0, 166, 19), (0, 0, 176, 18), (0, 0, 180, 19.4), (0, 0, 181, 17.4)], "pot", "iron", 15, cap=(True, False)); m.tube([(0, 0, 177, 17.4), (0, 0, 177.6, 17.2)], "pot", "oil", 15)
    m.anim("hang", 1, lambda t: {}); m.anim("tip", 9, lambda t: dict(pot=(0, 118 * min(1, t * 1.2), 0)))
    m.show = [0, 8]


@model
def qdc_eggs(m):
    """Three of them. One has already been opened from the inside."""
    m.mat("shell", "stone", ["#120e0c", "#3a2c24", "#6a5040", "#9a7a5c"], 549, fine_paint=filth(549, .3, .2)); m.mat("crack", "plain", ["#8a2404", "#ff8018", "#ffd060"], 550, glow=("#ffa030", 9)); stuff(m, "bone", "gore", "black"); m.mat("ash", "stone", ["#141414", "#34312e", "#5c5854", "#86827c"], 551)
    m.ball((0, 0, 0), (32, 32, 6), "root", "ash", 6, 16, lumps=.12)
    for x, y, r, t in ((-6, -9, 11, 10), (9, 5, 12.4, -14)):
        m.ball((x, y, r * 1.1), (r, r, r * 1.4), "root", "shell", 11, 14, lumps=.012, turn=(t, t * .6, 0))
        for i in range(4):
            a = i * 1.7 + t
            m.tube([(x + r * 1.0 * math.cos(a), y + r * 1.0 * math.sin(a), r * .7, .5), (x + r * 1.03 * math.cos(a + .3), y + r * 1.03 * math.sin(a + .3), r * 1.2, .6), (x + r * .86 * math.cos(a), y + r * .86 * math.sin(a), r * 1.8, .3)], "root", "crack", 4, smooth=False)
    n = 13
    rows = [[(-12 + r * math.cos(i * math.tau / n), 14 + r * math.sin(i * math.tau / n), z + (3.4 * (i % 3) if j == 3 else 0)) for i in range(n)] for j, (z, r) in enumerate(((2, 4), (4, 10), (9, 12), (14, 11)))]
    m._grid(rows, "root", "shell", cap=(True, False)); m._grid([[(x, y, z) for x, y, z in r[::-1]] for r in rows], "root", "gore", cap=(False, False))
    for i in range(9):
        a = i * .7
        long_bone(m, (24 * math.cos(a), 24 * math.sin(a), 3), (28 * math.cos(a + .6), 28 * math.sin(a + .6), 5), 1.2, "root")


@model
def qdc_tapestry(m):
    """A hunt. What is being hunted has been cut out of it."""
    def picture(rgb, g):
        n = rgb.shape[0]
        y, x = np.mgrid[0:n, 0:n] / n
        rgb[(y > .7)] = rgb[(y > .7)] * .5 + hexc("#1c2410") * .5
        for cx, k in ((.16, 1), (.34, .9), (.52, 1.05)):                       # riders, with something on each wrist
            for u, v, a, b, c in ((0, .62, .07, .045, "#4a3020"), (.05, .56, .02, .05, "#4a3020"), (0, .52, .025, .06, "#6a5a30"), (0, .44, .018, .022, "#a08860"), (.045, .5, .02, .012, "#6a5a30"), (.075, .47, .016, .022, "#c8b070")):
                rgb[((x - cx - u * k) / a) ** 2 + ((y - v) / b) ** 2 < 1] = hexc(c)
            for q in (-.04, .04):
                rgb[(abs(x - cx - q) < .008) & (y > .64) & (y < .74)] = hexc("#4a3020")
        hole = ((x - .8) / .13) ** 2 + ((y - .4) / .2) ** 2 < 1 + .3 * np.sin(np.arctan2(y - .4, x - .8) * 9)
        rgb[hole] = hexc("#080606")
        rgb[(x < .04) | (x > .96) | (y < .04) | (y > .95)] = hexc("#8a6a28")
    m.mat("weave", "cloth", ["#141008", "#2c2414", "#4a3c22", "#665434"], 552, fine_paint=picture); stuff(m, "iron", "black")
    m.tube([(3, -42, 116, 1.6), (3, 42, 116, 1.6)], "root", "iron", 6)
    v = [(2.4 + 1.2 * math.sin(i * 1.3), -40 + i * 8, z) for z in (116, 88, 60, 34) for i in range(11)]
    t = [q for j in range(3) for i in range(10) for q in (((j * 11 + i), (j + 1) * 11 + i, j * 11 + i + 1), (j * 11 + i + 1, (j + 1) * 11 + i, (j + 1) * 11 + i + 1))]
    m.add(v, t + [(a, c, b) for a, b, c in t], [(.02 + .96 * i / 10, .02 + .96 * j / 3) for j in range(4) for i in range(11)], "root", "weave")


if __name__ == "__main__":
    main()
