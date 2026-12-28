#!/usr/bin/env python3
"""Three letters: the runes that are them, the stands they belong on, what people
scratch on walls and lay out in sticks, and what answers.

    python3 tools/make_wcc.py              all of them, into qdc/progs
    python3 tools/make_wcc.py -p out.png   and draw a picture of them
"""
import math

import numpy as np

import make_models as mm
from bodies import OLD_BONE, RAW, hand
from make_models import W, model

mm.MODELS.clear()
S = lambda t: math.sin(t * math.pi)
DARK = ["#030306", "#0b0a12", "#171522", "#2a2638", "#474058"]
PALE = ["#0d0c0e", "#2c282c", "#575055", "#8a8084", "#bcb0b0"]
WOOD = ["#0a0704", "#22180d", "#403020", "#624c34", "#8a7050"]
HOT = ("#ffb45a", 8)


def strokes(letter, w=1.0, h=1.0):
    """A letter as lines in a box one high, middle at 0: how anybody would scratch it."""
    if letter == "W":
        return [[(-.52 * w, .5 * h), (-.27 * w, -.5 * h)], [(-.27 * w, -.5 * h), (0, .16 * h)], [(0, .16 * h), (.27 * w, -.5 * h)], [(.27 * w, -.5 * h), (.52 * w, .5 * h)]]
    a = [(.36 * w, .34 * h), (.12 * w, .5 * h), (-.2 * w, .42 * h), (-.38 * w, .1 * h), (-.36 * w, -.2 * h), (-.16 * w, -.45 * h), (.14 * w, -.5 * h), (.38 * w, -.32 * h)]
    return [[p, q] for p, q in zip(a, a[1:])]


def still(m):
    m.anim("stand", 1, lambda t: {})
    m.show = [0]


def rune(m, letter, seed):
    """A slab the length of a forearm, and the letter goes all the way through it."""
    m.mat("stone", "stone", DARK, seed); m.mat("hot", "plain", ["#ff7a1e", "#ffe0a0"], seed + 1, glow=HOT)
    r = np.random.default_rng(seed)
    out = [(-11, -15), (-13, -4), (-11.6, 9), (-7, 16), (1, 18.4), (9, 15), (12.6, 6), (11, -6), (12, -14), (3, -18), (-5, -17)]
    out = [(x + r.normal(0, .7), y + r.normal(0, .7)) for x, y in out]
    n = len(out)
    v = [(-3.2, x, z) for x, z in out] + [(3.2, x * .92, z * .92) for x, z in out] + [(-3.6, 0, 0), (3.6, 0, 0)]
    t = []
    for i in range(n):
        j = (i + 1) % n
        t += [(i, j, n + i), (j, n + j, n + i), (2 * n, j, i), (2 * n + 1, n + i, n + j)]
    t = [(a, c, b) for a, b, c in t]
    m.add(v, t, [(.5 + y / 30, .5 - z / 40) for _, y, z in v], "root", "stone")
    for (a, b), (c, d) in strokes(letter, 17, 23):
        for x in (3.9, -3.9):
            m.tube([(x, a, b, 1.25), (x, c, d, 1.25)], "root", "hot", 5, smooth=False)
    m.anim("turn", 1, lambda t: {})
    m.show = [0]


@model
def qdc_letterw(m):
    rune(m, "W", 1201)


@model
def qdc_letterc(m):
    rune(m, "C", 1211)


@model
def qdc_stand(m):
    """Something grew this, or something talked a stone into it. The top has been cut out to take a thing about so big."""
    m.fine = 1.2
    m.mat("stone", "stone", DARK, 1221); m.mat("pale", "bone", PALE, 1222)
    for k in range(3):
        a0 = k * math.tau / 3
        pts = []
        for i in range(8):
            t = i / 7; a = a0 + t * 2.3; r = 17 - 9 * math.sin(t * math.pi) + 1.5 * t
            pts.append((math.cos(a) * r, math.sin(a) * r, t * 47, 7.4 - 3 * math.sin(t * math.pi)))
        m.tube(pts, "root", "stone", 7)
        a = a0 + 2.3
        m.tube([(math.cos(a) * 17, math.sin(a) * 17, 45, 4.4), (math.cos(a) * 19, math.sin(a) * 19, 54, 3), (math.cos(a + .2) * 13, math.sin(a + .2) * 13, 62, .6)], "root", "pale", 6)
    m.tube([(0, 0, 0, 27), (0, 0, 5, 25), (0, 0, 8, 17)], "root", "stone", 9, smooth=False)
    m.tube([(0, 0, 43, 13), (0, 0, 48, 19), (0, 0, 51, 18), (0, 0, 49, 9)], "root", "stone", 9, smooth=False)
    still(m)


def scrawl(m, seed, plan, col, wide=46):
    """plan: letters with where and how big, and how much of each is left. Flat against a wall, facing +x."""
    m.mat("mark", "plain", col, seed)
    r = np.random.default_rng(seed)
    for letter, cy, cz, size, left, turn in plan:
        ca, sa = math.cos(turn), math.sin(turn)
        for go in range(2):
            for (a, b), (c, d) in strokes(letter, size, size * 1.15):
                if r.random() > left:
                    continue
                e = [r.normal(0, size * .035) for _ in range(4)]
                a2, b2, c2, d2 = a + e[0], b + e[1], c + e[2], d + e[3]
                p = [(-cy + a2 * ca - b2 * sa, cz + a2 * sa + b2 * ca), (-cy + c2 * ca - d2 * sa, cz + c2 * sa + d2 * ca)]
                w = r.uniform(.5, 1.0) * size / 20
                u = np.array(p[1]) - np.array(p[0]); nn = np.array((-u[1], u[0])) / (np.linalg.norm(u) + 1e-6) * w
                q = [np.array(p[0]) + nn * .4, np.array(p[0]) - nn * .4, np.array(p[1]) - nn, np.array(p[1]) + nn]
                x = .6 + go * .15
                m.add([(x, y, z) for y, z in q], [(0, 1, 2), (0, 2, 3), (0, 2, 1), (0, 3, 2)], [(.1, .1), (.9, .1), (.9, .9), (.1, .9)], "root", "mark")
                if r.random() < .3:                       # it ran, or somebody's hand slipped
                    y, z = p[1]
                    m.add([(x, y - .5, z), (x, y + .5, z), (x, y + .1, z - r.uniform(5, 16))], [(0, 1, 2), (0, 2, 1)], [(.1, .1), (.9, .1), (.5, .9)], "root", "mark")
    still(m)


BLOOD = ["#1c0203", "#4a0507", "#6e0a0b"]
SOOT = ["#050404", "#12100e", "#1e1a17"]
CHALK = ["#5c5a52", "#8c897e", "#a8a498"]


@model
def qdc_scrawl1(m):
    scrawl(m, 1231, (("W", 25, 4, 25, .96, .05), ("C", -3, 2, 22, .9, -.1), ("C", -27, 5, 21, .62, .12)), BLOOD)


@model
def qdc_scrawl2(m):
    """Over and over, smaller and smaller, until there was no more wall."""
    scrawl(m, 1232, tuple((c, 30 - k * 9.6 - (k // 3) * 2 + 24 * (row % 2) * .2, 18 - row * 13, 9.5 - row, .8, .1 * math.sin(k * 3 + row)) for row in range(4) for k, c in enumerate("WCCWCC"[:6 - row])), SOOT)


@model
def qdc_scrawl3(m):
    scrawl(m, 1233, (("W", 22, 10, 22, .55, -.2), ("C", -2, -4, 27, .55, .3), ("C", -27, 6, 15, .4, 0)), CHALK)


@model
def qdc_scrawl4(m):
    """Somebody got as far as the second one."""
    scrawl(m, 1234, (("W", 17, 3, 30, 1, .1), ("C", -14, 1, 25, .7, -.15)), BLOOD)


def sticks(m, seed, plan, spare):
    """Branches lying on the ground. It is only wind that does that."""
    m.fine = 1
    m.mat("bark", "cloth", WOOD, seed)
    r = np.random.default_rng(seed)

    def branch(a, b, w):
        a, b = np.array(a, float), np.array(b, float)
        d = b - a; L = np.linalg.norm(d); n = np.array((-d[1], d[0])) / L
        mid = (a + b) / 2 + n * r.normal(0, L * .05)
        e = d / L * r.uniform(1, 6)
        a, b = a - e, b + e * .6
        z = w * .7 + r.uniform(0, 1.6)
        m.tube([(*a, z, w), (*mid, z + r.uniform(.2, 1.2), w * .85), (*b, z, w * .4)], "root", "bark", 5)
        for _ in range(r.integers(0, 3)):
            t = r.uniform(.25, .8); p = a + (b - a) * t; s = r.choice((-1, 1))
            q = p + (d / L * .7 + n * s * .8) * r.uniform(4, 10)
            m.tube([(*p, z, w * .5), (*q, z + r.uniform(0, 3), .2)], "root", "bark", 4)
    for letter, cx, cy, size, turn in plan:                   # x is up the page, y is to the left of it
        ca, sa = math.cos(turn), math.sin(turn)
        st = strokes(letter, size, size * 1.1)
        if letter == "C":                                       # fewer, longer
            st = [[st[0][1], st[1][1]], [st[1][1], st[3][1]], [st[3][1], st[4][1]], [st[4][1], st[6][1]]]
        for (a, b), (c, d) in st:
            p, q = (a * ca - b * sa, a * sa + b * ca), (c * ca - d * sa, c * sa + d * ca)
            branch((cx + p[1], cy - p[0]), (cx + q[1], cy - q[0]), size * r.uniform(.03, .045))
    for _ in range(spare):
        a = r.uniform(0, math.tau); k = r.uniform(30, 74); p = np.array((math.cos(a) * k * .7, math.sin(a) * k)); a = r.uniform(0, math.tau)
        branch(p, p + np.array((math.cos(a), math.sin(a))) * r.uniform(12, 24), r.uniform(.6, 1.2))
    still(m)


@model
def qdc_sticks1(m):
    sticks(m, 1241, (("W", 0, 46, 40, .06), ("C", 3, 2, 36, -.12), ("C", -2, -38, 36, .1)), 7)


@model
def qdc_sticks2(m):
    """You would have to be standing in the right place, and be the wrong sort of person."""
    sticks(m, 1242, (("W", 12, 34, 44, .5), ("C", -14, -4, 34, -.5), ("C", 10, -44, 30, .9)), 14)


# ---------------------------------------------------------------------------
# What answers
# ---------------------------------------------------------------------------
def dome(m, c, r, bone, mat, a0, a1, n=12, rings=5, squash=1.0):
    """Part of a shell round the x axis' eye: from angle a0 to a1 over the top (degrees, 0 = straight ahead)."""
    v, uv, t = [], [], []
    for i in range(rings + 1):
        th = math.radians(a0 + (a1 - a0) * i / rings)
        for j in range(n + 1):
            ph = math.radians(-90 + 180 * j / n)
            p = np.array((math.cos(th) * math.cos(ph), math.sin(ph), math.sin(th) * math.cos(ph))) * r
            v.append(np.array(c) + p * (1, 1, squash)); uv.append((.05 + .9 * j / n, .05 + .9 * i / rings))
    for i in range(rings):
        for j in range(n):
            a = i * (n + 1) + j
            t += [(a, a + 1, a + n + 1), (a + 1, a + n + 2, a + n + 1), (a, a + n + 1, a + 1), (a + 1, a + n + 1, a + n + 2)]
    m.add(v, t, uv, bone, mat)


EYES = (("w", "W", -40, 172, 25), ("c", "C", 42, 164, 24), ("d", "C", -2, 214, 28))


@model
def qdc_answer(m):
    """It was a question for a very long time."""
    m.fine = 1.15
    m.mat("hide", "flesh", ["#060509", "#15111c", "#2b2434", "#4b4052", "#786878"], 1251); m.mat("raw", "muscle", RAW, 1252); m.mat("pale", "flesh", PALE, 1253)
    m.mat("tooth", "bone", OLD_BONE, 1254); m.mat("eye", "plain", ["#c9b98f", "#efe6c4", "#fff8de"], 1255, glow=("#fff0c0", 2)); m.mat("hot", "plain", ["#ff7a1e", "#ffe0a0"], 1256, glow=HOT)
    m.mat("deep", "plain", ["#020104", "#060309"], 1257)
    m.bone("trunk", "root", (0, 0, 10)); m.bone("chest", "trunk", (0, 0, 78)); m.bone("jawl", "chest", (30, 14, 92)); m.bone("jawr", "chest", (30, -14, 92))
    m.tube([(-10, 0, -40, 66), (-6, 0, -8, 60), (0, 0, 24, 47), (2, 0, 52, 42), (2, 0, 80, 44)], "trunk", "hide", 16, flat=.9, up=(1, 0, 0))
    m.tube([(2, 0, 74, 45), (3, 0, 100, 48), (0, 0, 124, 42), (-6, 0, 146, 30), (-10, 0, 156, 12)], "chest", "hide", 16, flat=.86, up=(1, 0, 0))
    r = np.random.default_rng(12)
    # it is standing in something, and that is standing in it
    for k in range(18):
        a = k * math.tau / 18 + r.normal(0, .1); l = r.uniform(34, 70)
        m.bone(f"root{k}", "root", (math.cos(a) * 46, math.sin(a) * 46, 8))
        m.tube([(math.cos(a) * 42, math.sin(a) * 42, 26, 13), (math.cos(a) * 62, math.sin(a) * 62, 6, 10), (math.cos(a + .16) * (62 + l * .3), math.sin(a + .16) * (62 + l * .3), -4, 7), (math.cos(a + .4) * (60 + l * .6), math.sin(a + .4) * (60 + l * .6), -12, 2)], f"root{k}", "hide" if k % 3 else "raw", 7)
    # a mouth that goes the other way up from yours
    m.ball((34, 0, 92), (17, 13, 40), "chest", "deep", 9, 12)
    for s, y in (("l", 1), ("r", -1)):
        m.tube([(42, y * 5, 132, 3), (50, y * 14, 116, 6), (52, y * 17, 92, 7), (48, y * 13, 66, 6), (39, y * 5, 50, 3)], "jaw" + s, "raw", 8)
        for k in range(10):
            z = 124 - k * 7.4; q = 1 - abs(k - 4.5) / 7
            m.tube([(50, y * (7 + 8 * q), z, 1.9), (57, y * (3 + 6 * q), z - 1, 1.3), (60, y * (-3 - 1 * (k % 2)), z - 2, .15)], "jaw" + s, "tooth", 5)
    # ribs, on the outside, folded like hands in church
    for y in (1, -1):
        for k in range(6):
            z = 112 - k * 13
            m.tube([(-26, y * 36, z + 8, 4), (4, y * 54, z + 2, 4.4), (32, y * 45, z - 5, 3.4), (47, y * 27, z - 9, .8)], "chest" if k < 3 else "trunk", "pale", 7)
    # arms it is not using
    for k in range(10):
        y = 1 if k % 2 else -1; z = 126 - (k // 2) * 15; a = r.uniform(-.3, .3)
        b = m.bone(f"idle{k}", "chest" if k < 6 else "trunk", (-8, y * 40, z))
        m.tube([(-8, y * 38, z, 6), (-16 + 30 * a, y * 62, z - 16, 4.4), (0 + 40 * a, y * 74, z - 44, 3.4), (10 + 40 * a, y * 72, z - 58, 2.6)], b, "pale" if k % 3 else "hide", 7)
        for j in range(4):
            q = (j - 1.5) * 2.4
            m.tube([(10 + 40 * a, y * 72 + q, z - 57, 1.7), (15 + 40 * a, y * 71 + q * 1.8, z - 69, 1.3), (12 + 40 * a, y * 69 + q * 2, z - 82, .2)], b, "pale", 5)
    # three eyes on three necks, and each of them is reading
    for name, letter, y, z, rad in EYES:
        bx = 6
        m.bone("neck" + name, "chest", (0, y * .45, 138)); m.bone("eye" + name, "neck" + name, (bx, y, z)); m.bone("up" + name, "eye" + name, (bx, y, z)); m.bone("lo" + name, "eye" + name, (bx, y, z))
        m.tube([(0, y * .4, 128, 17), (-10, y * .75, 146, 13), (-10, y, z - 14, 12), (bx - 8, y, z, rad * .84)], "neck" + name, "hide", 10)
        c = (bx, y, z)
        m.ball(c, rad * .93, "eye" + name, "eye", 12, 16)
        m.ball((bx - 3, y, z), (rad * .95, rad * 1.03, rad * 1.03), "neck" + name, "raw", 10, 14)
        f = lambda u, w: (bx + math.sqrt(max(0, (rad * .955) ** 2 - u * u - w * w)), y + u, z + w)
        for (a, b), (c1, d) in strokes(letter, rad * 1.02, rad * 1.02):
            mid = ((a + c1) / 2, (b + d) / 2)
            m.tube([(*f(a, b), 2.1), (*f(*mid), 2.3), (*f(c1, d), 2.1)], "eye" + name, "deep", 5, smooth=False)
        dome(m, (bx, y, z), rad * 1.05, "up" + name, "hide", 0, 118)
        dome(m, (bx, y, z), rad * 1.05, "lo" + name, "hide", -118, 0)
        for k in range(9):                                       # lashes. You wish they were lashes
            ph = math.radians(-64 + 16 * k)
            p = np.array((math.cos(ph), math.sin(ph), 0)) * rad * 1.04
            m.tube([(bx + p[0], y + p[1], z, 1.5), (bx + p[0] * 1.24, y + p[1] * 1.24, z - 5, 1), (bx + p[0] * 1.32, y + p[1] * 1.32, z - 13, .1)], "up" + name, "tooth", 4)

    def body(t, wide, sway=1.0, gape=0.0):
        """wide: how far each eye is open, 0 to 1, for w, c and d"""
        f = dict(trunk=(2 * sway * W(t), 2 * sway * W(t, 1, .25), 0), chest=(0, 3 * sway * W(t, 1, .1), 4 * sway * W(t, 1, .4)), jawl=(0, 0, 8 + 4 * W(t, 2) + 26 * gape), jawr=(0, 0, -8 - 4 * W(t, 2) - 26 * gape))
        for k in range(18):
            f[f"root{k}"] = (0, 0, 9 * W(t, 1, k * .37))
        for k in range(10):
            f[f"idle{k}"] = (7 * W(t, 1, k * .31), 9 * W(t, 1, k * .47), 0)
        for i, (n, *_) in enumerate(EYES):
            o = wide[i] if hasattr(wide, "__len__") else wide
            f["neck" + n] = (4 * W(t, 1, i * .33), 5 * W(t, 1, i * .41 + .2), 0)
            f["eye" + n] = (0, 10 - 48 * o + 6 * W(t, 1, i * .27), 9 * W(t, 1, i * .6) * o)      # it has to look up at you
            f["up" + n] = (0, -92 * o, 0); f["lo" + n] = (0, 70 * o, 0)
        return f
    m.anim("shut", 16, lambda t: body(t, 0))
    m.anim("open", 16, lambda t: body(t, .93 + .07 * W(t, 2), 1.4, .4))
    m.anim("cast", 12, lambda t: body(t, .34, 2.4, S(t)))
    m.anim("wake", 8, lambda t: body(t, t, 1, t * .8))

    def die(t):
        f = body(t * 2, max(0, 1 - t * 1.6), 3 * (1 - t), 1 - t * .5)
        f["root"] = (0, 0, 0, 0, 0, -200 * max(0, t - .3) ** 1.6 * 1.7)
        f["trunk"] = (0, 26 * t, 0); f["chest"] = (14 * W(t, 2) * (1 - t), 40 * t, 30 * t)
        return f
    m.anim("die", 24, die)
    m.show = [2, 20]


@model
def qdc_answerarm(m):
    """One of the arms that it is using."""
    m.fine = 1.2
    m.mat("hide", "flesh", PALE, 1261); m.mat("raw", "muscle", RAW, 1262); m.mat("nail", "bone", OLD_BONE, 1263); m.mat("deep", "plain", ["#020104", "#060309"], 1264)
    m.bone("a", "root", (0, 0, -6)); m.bone("b", "a", (4, 0, 62)); m.bone("c", "b", (0, 0, 122)); m.bone("h", "c", (4, 0, 168))
    m.tube([(0, 0, .4, 30), (0, 0, .8, 24), (0, 0, 1, 4)], "root", "deep", 14, smooth=False)
    m.tube([(0, 0, -40, 15), (0, 0, 4, 13), (6, 0, 36, 10.5), (4, 0, 64, 9)], "a", "hide", 10)
    m.tube([(4, 0, 60, 10), (-2, 0, 90, 8.4), (0, 0, 124, 7)], "b", "hide", 10)
    m.tube([(0, 0, 120, 8), (6, 0, 146, 6.4), (4, 0, 170, 6)], "c", "hide", 9)
    for z, b in ((62, "b"), (122, "c")):
        m.ball((2, 0, z), (11, 11, 9), b, "raw", 7, 10)
    m.ball((6, 0, 176), (8, 17, 13), "h", "hide", 7, 10)
    for k in range(6):                                            # one too many
        y = (k - 2.5) * 6; b = m.bone(f"f{k}", "h", (6, y, 184)); c = m.bone(f"g{k}", b, (8, y * 1.35, 206))
        m.tube([(6, y, 182, 4), (9, y * 1.2, 195, 3.2), (8, y * 1.35, 207, 3)], b, "hide", 7)
        m.tube([(8, y * 1.35, 205, 3.2), (13, y * 1.45, 220, 2.4), (18, y * 1.45, 230, 1.7)], c, "hide", 6)
        m.tube([(17, y * 1.45, 228, 1.8), (23, y * 1.45, 236, 1.2), (27, y * 1.45, 238, .1)], c, "nail", 5)

    def arm(up, fall, curl, t=0):
        f = dict(a=(0, 78 * fall, 5 * W(t), 0, 0, -262 * (1 - up)), b=(0, -20 + 24 * fall + 4 * W(t), 0), c=(0, -26 + 20 * fall, 0), h=(0, -18 + 16 * fall, 0))
        for k in range(6):
            f[f"f{k}"] = (0, 30 * curl, 0); f[f"g{k}"] = (0, 44 * curl, 0)
        return f
    m.anim("rise", 8, lambda t: arm(min(1, .1 + t * 1.05) ** .7, 0, 1 - t))
    m.anim("hang", 6, lambda t: arm(1, -.14 * t, .1, t))
    m.anim("slam", 4, lambda t: arm(1, (.1, .55, 1.0, .97)[min(3, int(t * 4 + .01))], .0))
    m.anim("sink", 8, lambda t: arm(1 - t ** 1.4, .97 - .3 * t, t))
    m.show = [12, 16]


if __name__ == "__main__":
    mm.main()
