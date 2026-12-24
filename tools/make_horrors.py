#!/usr/bin/env python3
"""What came out of the sky, and what it did to people: the husk, the crab, the
woken tree, the floater and the first marines through, along with the eyes,
mouths and arms that the random bosses (src/ssqc/horrors.qc) are made of.

    python3 tools/make_horrors.py              all of them, into qdc/progs
    python3 tools/make_horrors.py -p out.png   and a picture

They are meant to sit beside Quake's own monsters: raw meat, old bone, wet
chitin and rust, with very little that shines. Same frames as make_models.py.
"""
import math

import numpy as np

import make_models as mm
from bodies import BONE, OLD_BONE, RAW, cloth, hand, long_bone, near, ribcage, skull, skull_paint, spine
from make_models import W, curl, model, monster_anims, tentacle
from mdl import hexc

mm.MODELS.clear()
S = lambda t: math.sin(t * math.pi)
WORM = ["#0c0505", "#2e1213", "#5c2b28", "#8a5a4a", "#a98468"]        # what grows out of them
DEAD = ["#100e0a", "#33301f", "#5d573d", "#857c5a", "#a39a76"]        # skin nobody lives in
CHITIN = ["#050506", "#17151a", "#302b30", "#50463f", "#776a55"]
RUST = ["#0b0807", "#241a14", "#46362a", "#6b5644", "#8d7a64"]


def filth(seed, blood=.4, mud=.5):
    """Mud from below, old blood wherever it fell. Goes on the finished skin."""
    def paint(rgb, g):
        r = np.random.default_rng(seed)
        n = rgb.shape[0]
        y, x = np.mgrid[0:n, 0:n] / n
        rough = r.random((n, n))
        m = np.clip((y - .55) * 1.6 + .25 * np.sin(x * 19 + seed) * rough, 0, 1) * mud
        b = np.zeros((n, n))
        for _ in range(9):
            u, v, a, c = r.uniform(0, 1), r.uniform(0, .9), r.uniform(.03, .15), r.uniform(.05, .22)
            b = np.maximum(b, np.clip(1.25 - np.hypot((x - u) / a, (y - v) / c), 0, 1))
        for _ in range(14):
            u, v, l = r.uniform(0, 1), r.uniform(0, .7), r.uniform(.08, .4)
            b[(abs(x - u) < .009) & (y > v) & (y < v + l)] = .9
        b = np.clip(b * (.6 + .7 * rough), 0, 1) * blood
        for k, c in ((m, "#120d08"), (b, "#270505")):
            k = np.where(g, 0, k)[..., None]
            rgb[:] = rgb * (1 - k) + hexc(c) * k
    return paint


def eyeball(iris, pupil="slit", bloodshot=30, glow=False, size=.17):
    """Painted at full size. The front of a ball is the middle of its picture."""
    def paint(rgb, g):
        n = rgb.shape[0]
        y, x = np.mgrid[0:n, 0:n] / n - .5
        d, a = np.hypot(x * 2, y), np.arctan2(y, x * 2)
        r = np.random.default_rng(3)
        for _ in range(bloodshot):                  # veins, from the back to the edge of the iris
            b, q = r.uniform(0, math.tau), .5
            while q > size * 1.1:
                i, j = int((.5 + q * math.cos(b) / 2) * n), int((.5 + q * math.sin(b)) * n)
                if 0 <= i < n and 0 <= j < n:
                    rgb[j, i] = rgb[j, i] * .35 + hexc("#5a0c0a") * .65
                q -= .006; b += r.normal(0, .07)
        k = np.clip((d - size * 1.5) * 2.6, 0, .75)[..., None]
        rgb[:] = rgb * (1 - k) + hexc("#3c0d0a") * k              # raw round the rim
        lit = d < size
        t = np.clip(d / size, 0, 1)
        col = hexc(iris) * (.45 + .75 * t + .34 * np.sin(a * 23 + 5 * t) * t - .3 * r.random((n, n)))[..., None]
        rgb[lit] = np.clip(col, 0, 255)[lit]
        if glow:
            g[lit & (t > .55) & (t < .8) & (r.random((n, n)) < .45)] = True     # it catches the light, no more than that
        rgb[(d > size * .92) & (d < size * 1.12)] = hexc("#0c0604")
        hole = (np.abs(x * 2) < size * .24 * np.sqrt(np.clip(1 - (y / (size * .95)) ** 2, 0, 1))) if pupil == "slit" else d < size * .42
        rgb[hole] = hexc("#030202"); g[hole] = False
    return paint


def spikes(m, bone, at, r, n, seed, mat, long=4, up=.2):
    """Bristles and thorns standing out of a round body."""
    rng = np.random.default_rng(seed)
    for _ in range(n):
        a, z = rng.uniform(0, math.tau), rng.uniform(up, .95)
        d = np.array((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z))
        p = np.array(at, float) + d * r
        q = p + (d + rng.normal(0, .25, 3)) * long * rng.uniform(.6, 1.4)
        w = rng.uniform(.6, 1.2)
        m.tube([(*(p - d * 1.5), w * 1.5), (*p, w), (*q, .08)], bone, mat, 5, smooth=False)


# ---------------------------------------------------------------------------
@model
def qdc_husk(m):
    """A villager. Something hatched out of the top of the head and kept the rest."""
    m.mat("skin", "muscle", DEAD, 61, fine_paint=filth(61, .75, .3)); m.mat("rags", "cloth", ["#0c0906", "#241b11", "#40311f", "#5c4830"], 62, fine_paint=filth(62, .7, .8))
    m.mat("legs", "cloth", ["#09090a", "#1b1a1c", "#302d2f", "#484344"], 63, fine_paint=filth(63, .5, .8)); m.mat("raw", "muscle", RAW, 64)
    m.mat("worm", "muscle", WORM, 66); m.mat("face", "muscle", ["#120303", "#43140c", "#6f4a30", "#94815c", "#b09c74"], 67, fine_paint=skull_paint(False))
    m.mat("bone", "bone", BONE, 68); m.mat("black", "plain", ["#020102", "#0a0405"], 69); m.mat("ember", "plain", ["#8a4408", "#e09020"], 70, glow=("#e09020", 9))
    m.bone("hips", "root", (0, 0, -1)); m.bone("chest", "hips", (0, 0, 4)); m.bone("head", "chest", (0, 0, 21))
    # starved down to the ribs, and open on one side
    m.ball((-.4, 0, -.4), (3.5, 4.8, 3.4), "hips", "legs", 7, 10)
    m.tube([(-.6, 0, -1, 3.6), (-1.0, 0, 5, 3.3), (-.4, 0, 10, 4.7), (-.4, 0, 16, 5.7), (-.6, 0, 19.4, 4.4), (-.4, 0, 22, 1.8)], "chest", "skin", 12, flat=.68, up=(1, 0, 0))
    ribcage(m, "chest", "bone", 1.0, lost=((0, 1), (1, 1), (0, -1), (8, 1), (8, -1)), thick=.4)
    m.ball((2.6, 1.8, 9.4), (1.9, 2.6, 3.4), "chest", "raw", 6, 9, lumps=.12)
    for i, (y, l) in enumerate(((.6, 9), (2.4, 13), (1.6, 6))):
        m.tube([(3.0, y, 8.4, .8), (4.6, y + .6, 6.4, .85), (4.2, y - .4, 8 - l * .7, .75), (4.0, y + .3, 8 - l, .3)], "chest", "raw", 6)
    spine(m, "chest", "bone", 3, 19, -3.6)
    cloth(m, [(1.6, 6.8, 19), (3.4, 4.4, 18.6), (-1, 5, 20)], 12, "chest", "rags", 3, 9, 4)
    cloth(m, [(2.6, -6.6, 18.4), (3.9, -3, 18.0), (4.3, 0, 16)], 17, "chest", "rags", 7, 9, 5)
    cloth(m, [(-1.8, 6.6, 19), (-3.6, 2, 19.6), (-3.6, -2, 19.6), (-1.8, -6.6, 19)], 21, "chest", "rags", 4, 12, 5)
    cloth(m, [(3.0, -4.6, 1.4), (3.5, 0, .8), (3.0, 4.6, 1.4)], 10, "hips", "rags", 9, 9, 3)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "chest", (0, y * 7.5, 18)); m.bone("fore" + s, "arm" + s, (0, y * 9, 9)); m.bone("leg" + s, "hips", (0, y * 3.4, -1)); m.bone("shin" + s, "leg" + s, (0, y * 3.6, -12))
        m.ball((-.1, y * 7.2, 17.8), (2.0, 2.0, 2.2), "arm" + s, "skin", 6, 8)
        m.tube([(0, y * 7.4, 18, 1.5), (.7, y * 8.5, 13.6, 1.8), (0, y * 9, 9, 1.1)], "arm" + s, "skin", 8)
        m.tube([(0, y * 9, 9.4, 1.2), (.7, y * 9.4, 6, 1.6), (1.5, y * 9.2, 0, .9)], "fore" + s, "skin", 8)
        hand(m, (1.7, y * 9.2, -1), "fore" + s, "skin", y, r=.44, curl=1.1)
        for k in range(4):                                  # the nails have not stopped growing
            q = y * 9.2 + (k - 1.5) * 1.35
            m.tube([(4.2, q, -5.0, .42), (6.0, q + (k - 1.5) * .4, -7.4, .34), (6.2, q + (k - 1.5) * .5, -10.4, .05)], "fore" + s, "bone", 4)
        m.tube([(-.2, y * 3.2, .6, 2.9), (.5, y * 3.8, -6, 2.5), (.2, y * 3.6, -12.4, 1.9)], "leg" + s, "legs", 9)
        m.tube([(.2, y * 3.6, -11.4, 2.0), (-.6, y * 3.7, -15, 2.1), (-.3, y * 3.7, -18, 2.3)], "shin" + s, "legs", 9)
        m.tube([(-.3, y * 3.7, -16, 1.5), (-.3, y * 3.7, -22.6, 1.0)], "shin" + s, "skin", 7)
        cloth(m, [(1.6, y * 3.7 - 1.8, -16.6), (2.0, y * 3.7, -16.6), (1.6, y * 3.7 + 1.8, -16.6)], 5, "shin" + s, "legs", 11, 6, 2)
        m.tube([(-1.7, y * 3.7, -22.8, 1.2), (1.4, y * 3.9, -22.6, 1.3), (4.6, y * 4.2, -23.5, .8)], "shin" + s, "skin", 7, flat=.7)
    # the face hangs where it was; the crown does not
    m.tube([(-.6, 0, 19.6, 1.6), (.3, 0, 24, 1.5)], "head", "raw", 8)
    skull(m, (1.4, 0, 25.8), (0, 12, 0), .98, "head", "face", "bone", jaw=34)
    m.ball((-.2, 0, 28.8), (3.7, 3.5, 2.2), "head", "black", 6, 10)
    for i in range(9):                                      # splinters round the hole
        a = i * math.tau / 9
        m.tube([(.2 + 3.3 * math.cos(a), 3.2 * math.sin(a), 27.8, .9), (.2 + 4.7 * math.cos(a), 4.6 * math.sin(a), 30.4 + (i % 3) * .7, .1)], "head", "bone", 4)
    m.ball((4.0, 1.4, 25.5), .55, "head", "ember", 4, 6)
    for i, (l, r) in enumerate(((19, 1.9), (13, 1.5), (17, 1.7), (11, 1.3), (20, 1.8), (14, 1.4))):
        a = i * math.tau / 6
        tentacle(m, f"t{i}_", "head", (-.2 + math.cos(a) * 1.7, math.sin(a) * 1.9, 28.6), (.35 + .8 * math.cos(a), .95 * math.sin(a), .85), l, r, "worm", 4, 7)

    def head(f, t, k=1.0):
        for i in range(6):
            curl(f, f"t{i}_", 4, 16 * k, 20 * k, t, i * 0.17)
        return f
    monster_anims(m,
        lambda t: head(dict(chest=(4 * W(t), 16 + 2 * W(t), 0), arml=(-8, -10 + 4 * W(t), 0), armr=(8, -16 - 4 * W(t), 0), forel=(0, -20, 0), forer=(0, -26, 0), head=(8 * W(t), 0, 0)), t),
        lambda t: head(dict(root=(0, 0, 0, 0, 0, abs(W(t)) * 2), chest=(6 * W(t), 26, 10 * W(t)), legl=(0, -40 * W(t), 0), legr=(0, 40 * W(t), 0),
                            shinl=(0, max(0, 50 * W(t, 1, .28)), 0), shinr=(0, max(0, 50 * W(t, 1, .78)), 0),
                            arml=(-14, -80 + 12 * W(t), 0), armr=(14, -80 - 12 * W(t), 0), forel=(0, -20, 0), forer=(0, -20, 0)), t),
        lambda t: head(dict(root=(0, 0, 0, 8 * S(t), 0, 0), chest=(0, 10 + 34 * math.sin(max(0, t - .3) * 4.4) if t > .3 else -18 * t * 3, 0),
                            arml=(-10, -150 + (130 * min(1, (t - .35) * 3.4) if t > .35 else 0), 0), armr=(10, -150 + (130 * min(1, (t - .35) * 3.4) if t > .35 else 0), 0),
                            legl=(0, -22, 0), legr=(0, 22, 0)), t, 1.7),
        lambda t: head(dict(chest=(20 * S(t), -24 * S(t), 14), arml=(-40, 10, 0), armr=(40, 10, 0)), t, 2),
        lambda t: head(dict(root=(0, -86 * min(1, t * 1.25), 0, -14 * t, 0, -19 * min(1, t * 1.25)), chest=(0, -10 * t, 12 * t), arml=(-60 * t, 0, 0), armr=(50 * t, 0, 0), legl=(-10 * t, -16 * t, 0), shinr=(0, 40 * t, 0)), t * .4, 1 - .6 * t))


# ---------------------------------------------------------------------------
@model
def qdc_crab(m):
    """Star-spawn: a wet black shell, one great eye and too many legs."""
    m.mat("shell", "stone", CHITIN, 71, fine_paint=filth(71, .25, .3)); m.mat("leg", "scales", ["#060506", "#1a1617", "#352c29", "#57493c"], 72, fine_paint=filth(72, .3, .4))
    m.mat("belly", "muscle", WORM, 73); m.mat("bone", "bone", OLD_BONE, 74); m.mat("eye", "plain", ["#4c4030", "#8f8064", "#b3a583"], 75, fine_paint=eyeball("#8c5414", glow=True, size=.2))
    m.mat("claw", "bone", ["#0c0605", "#2e1712", "#5c3a28", "#927454"], 76, fine_paint=filth(76, .6, 0)); m.mat("black", "plain", ["#020102", "#0a0405"], 77)
    m.bone("body", "root", (0, 0, -4))
    m.ball((-2, 0, -5), (12.5, 11.5, 7), "body", "belly", 8, 14, lumps=.06, seed=2)
    # plates laid over one another from the back to the front
    for k, (x, z, rx, ry, rz, p) in enumerate(((-10, -2.5, 8, 10, 7.5, 14), (-5, -.6, 9.5, 13, 8.6, 8), (1, .2, 9.5, 13.4, 8.6, -2), (6.4, .2, 6.6, 10.6, 7.6, -12))):
        m.ball((x, 0, z), (rx, ry, rz), "body", "shell", 7, 15, lumps=.045, seed=4 + k, turn=(0, p, 0))
        for i in range(7):                                  # a broken edge to each
            a = (i - 3) * .42
            m.tube([(x - rx * .45, math.sin(a) * ry * .92, z + math.cos(a) * rz * .86, 1.6), (x - rx * .9, math.sin(a) * ry * 1.04, z + math.cos(a) * rz * 1.12, .15)], "body", "shell", 4, smooth=False)
    spikes(m, "body", (-3, 0, 0), 9.6, 13, 5, "bone", 6, .45)
    m.bone("eye", "body", (11, 0, -1))
    m.ball((11, 0, -1), 5.6, "eye", "eye", 9, 14)
    for a0, a1, z, r in ((-1.5, 1.5, 3.6, 1.7), (-1.4, 1.4, -5.4, 1.5)):       # lids of meat over and under it
        m.tube([(9.4 + 6.6 * math.cos(a), 6.6 * math.sin(a), z + (1.6 if z > 0 else -.6) * math.cos(a * 1.1), r * (.55 + .45 * math.cos(a))) for a in np.linspace(a0, a1, 7)], "body", "belly", 7)
    for y in (-4.4, -2.2, 0, 2.2, 4.4):                     # what it eats with
        m.tube([(11, y, -8, 1.1), (15.6, y * .9, -9.4, .9), (16.4, y * .5, -13, .1)], "body", "claw", 5)
    m.ball((12, 0, -8.6), (2.4, 4.6, 1.8), "body", "black", 5, 9)
    for s, y in (("l", 1), ("r", -1)):
        for k in range(4):
            a = math.radians(38 + k * 34)
            dx, dy = math.cos(a), math.sin(a) * y
            b = f"leg{s}{k}"
            m.bone(b, "body", (dx * 11, dy * 11, -4)); m.bone(b + "b", b, (dx * 23, dy * 23, 5))
            m.tube([(dx * 9, dy * 9, -5, 2.0), (dx * 14, dy * 14, .4, 2.7), (dx * 20, dy * 20, 5.4, 1.5), (dx * 23.4, dy * 23.4, 6.2, 2.2)], b, "leg", 7)
            m.tube([(dx * 22, dy * 22, 6, 1.7), (dx * 26.6, dy * 26.6, 0, 2.2), (dx * 29, dy * 29, -9, 1.1), (dx * 32, dy * 32, -24, .12)], b + "b", "leg", 7)
            for j in range(3):                              # hooks down the shin
                f = (j + 1) / 4
                p = np.array((dx * (25 + 6 * f), dy * (25 + 6 * f), 2 - 18 * f))
                m.tube([(*p, .8), (*(p + (dx * 3.4, dy * 3.4, .6)), .06)], b + "b", "bone", 4)
        m.bone("claw" + s, "body", (12, y * 8, -7))
        m.tube([(10, y * 7, -7, 2.0), (15, y * 11.4, -6.4, 2.9), (20, y * 13, -8, 2.0)], "claw" + s, "leg", 8)
        m.ball((21.4, y * 12.8, -8), (4.8, 3.4, 3.4), "claw" + s, "shell", 6, 9, lumps=.06, seed=8)
        m.tube([(22, y * 14, -8, 2.8), (29, y * 13.4, -8, 2.3), (35, y * 7, -8.6, .15)], "claw" + s, "claw", 7)
        m.tube([(22, y * 11, -8, 1.8), (28, y * 7.4, -8, 1.4), (33, y * 5, -8.6, .1)], "claw" + s, "claw", 6)
        for j in range(4):
            m.tube([(26 + j * 2, y * (11.4 - j * .9), -8, .7), (25.6 + j * 2, y * (9 - j * .9), -8, .06)], "claw" + s, "bone", 4)

    def legs(f, t, k):
        for s, y in (("l", 1), ("r", -1)):
            for i in range(4):
                p = i * 0.5 + (0.25 if y < 0 else 0)
                f[f"leg{s}{i}"] = (y * 9 * k * max(0, W(t, 1, p)), 0, 17 * k * W(t, 1, p + 0.25))
        return f
    monster_anims(m,
        lambda t: legs(dict(body=(0, 2 * W(t), 0, 0, 0, W(t)), eye=(0, 8 * W(t), 26 * W(t, 1, .2)), clawl=(0, 0, 6 * W(t)), clawr=(0, 0, -6 * W(t))), t, .15),
        lambda t: legs(dict(body=(3 * W(t, 2), 0, 0, 0, 0, 1.5 * W(t, 2)), clawl=(0, 0, 14 + 8 * W(t, 2)), clawr=(0, 0, -14 - 8 * W(t, 2))), t, 1.2),
        lambda t: legs(dict(body=(0, -16 * S(t), 0, 9 * W(t * .5), 0, 5 * S(t)), clawl=(0, -20 * W(t * .5), 40 * math.cos(t * 6.28)), clawr=(0, -20 * W(t * .5), -40 * math.cos(t * 6.28))), t, .3),
        lambda t: legs(dict(body=(14 * W(t), 12, 0), eye=(0, 30, 0)), t, .6),
        lambda t: legs(dict(body=(170 * min(1, t * 1.3), 0, 0, 0, 0, 10 * S(t) - 8 * t), eye=(0, 50 * t, 0)), t * 2, 1.5 * (1 - t) + .2))


# ---------------------------------------------------------------------------
@model
def qdc_treant(m):
    """One of the forest's own, woken and wrong. It keeps what it catches."""
    m.fine = 1.1
    m.mat("bark", "bark", ["#070504", "#1c1610", "#362b20", "#574735", "#75644c"], 81, fine_paint=filth(81, .3, .3)); m.mat("raw", "muscle", RAW, 82)
    m.mat("black", "plain", ["#020102", "#0a0405"], 83); m.mat("ember", "plain", ["#7a1a08", "#e05018"], 84, glow=("#e05018", 9)); m.mat("bone", "bone", OLD_BONE, 85)
    m.mat("skull", "bone", OLD_BONE, 86, fine_paint=skull_paint()); m.mat("rag", "cloth", ["#0a0807", "#1c1712", "#322a20", "#4a4032"], 87, fine_paint=filth(87, .6, .6)); m.mat("rope", "cloth", ["#120d08", "#33281a", "#574630"], 88)
    m.bone("trunk", "root", (0, 0, 0))
    m.tube([(0, 0, -8, 11), (1, 1, 6, 8.6), (-1, 0, 22, 8.4), (0, -1, 38, 9.2), (-2, 0, 50, 6), (-3, 1, 60, 2.8)], "trunk", "bark", 11)
    rng = np.random.default_rng(8)
    for i in range(13):                                     # cords of root wound up the trunk
        a = i * math.tau / 13
        m.tube([(9.6 * math.cos(a), 9.6 * math.sin(a), -9, 2.4), (8.8 * math.cos(a + .3), 8.8 * math.sin(a + .3), 8, 1.5), (7.8 * math.cos(a + .1), 7.8 * math.sin(a + .1), 24, 1.9), (8.4 * math.cos(a + .4), 8.4 * math.sin(a + .4), 38, 1.4), (4.6 * math.cos(a + .2) - 2, 4.6 * math.sin(a + .2), 51, .5)], "trunk", "bark", 5)
    # split down the front, with the ribs of somebody grown into the split
    m.ball((6.8, 0, 13), (3.2, 4.4, 9), "trunk", "raw", 9, 12, lumps=.08)
    for k in range(6):
        z = 7 + k * 2.5
        for y in (1, -1):
            m.tube([(6.6, y * 5.6, z + 1, .6), (10.2, y * 4.4, z, .62), (11.2, y * 1.2, z - 1, .3)], "trunk", "bone", 5)
    # a face: hollows under a heavy brow, and a mouth torn open
    for y in (1, -1):
        m.ball((7.2, y * 3.6, 36), (2.6, 2.3, 2.6), "trunk", "black", 6, 9)
        m.ball((8.7, y * 3.5, 35.8), .85, "trunk", "ember", 5, 7)
        m.tube([(9.6, y * .6, 37.0, 1.3), (9.8, y * 3.6, 39.4, 1.7), (6.0, y * 7.4, 39.6, .8)], "trunk", "bark", 7)
        m.tube([(8.8, y * 1.4, 34, 1.0), (9.6, y * 5.0, 31.6, 1.3), (8.8, y * 5.2, 26, 1.1), (9.0, y * 2.8, 22.6, .8)], "trunk", "bark", 6)
    m.ball((7.8, 0, 28.4), (2.4, 4.0, 5.2), "trunk", "black", 7, 10)
    for k in range(6):
        y = -3.4 + k * 1.36
        m.tube([(9.6, y, 32.6, .95), (10.2, y * 1.05, 29.4 + (k % 2) * 1.5, .08)], "trunk", "bark", 5)
        m.tube([(9.6, y * .9, 23.6, .95), (10.2, y * .95, 26.4 - (k % 2) * 1.2, .08)], "trunk", "bark", 5)

    def limb(o, d, l, r, depth, bone):
        o, d = np.array(o, float), np.array(d, float) / np.linalg.norm(d)
        pts = [(*o, r)]
        for i in range(4):
            d = d + rng.normal(0, .22, 3); d /= np.linalg.norm(d)
            o = o + d * l / 4
            pts.append((*o, r * (1 - .23 * (i + 1))))
            if depth and i:
                limb(o, d + rng.normal(0, .75, 3) + (0, 0, .2), l * rng.uniform(.4, .65), r * (.8 - .18 * i), depth - 1, bone)
        m.tube(pts, bone, "bark", 6 if depth else 4, smooth=False)
    for d in ((.3, .9, 1.1), (.4, -.9, 1.0), (-.9, .2, 1.1), (.5, .1, 1.5)):
        limb((-2, 0, 52), d, 25, 2.6, 2, "trunk")
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "trunk", (0, y * 8, 36)); m.bone("fore" + s, "arm" + s, (4, y * 23, 28))
        m.tube([(0, y * 5, 37, 4.8), (1, y * 11, 37, 3.2), (3, y * 17, 33, 4.0), (4, y * 24, 28, 2.7)], "arm" + s, "bark", 9)
        m.tube([(4, y * 23, 29, 3.2), (9, y * 25.4, 20, 3.9), (15, y * 25, 9, 2.4), (18, y * 24, 4, 3.0)], "fore" + s, "bark", 9)
        for k in range(3):
            a = k * 2.1
            m.tube([(math.cos(a) * 3, y * 8 + math.sin(a) * 2, 38, 1.5), (3 + math.cos(a + 1) * 3.4, y * 17, 33 + math.sin(a + 1) * 3.4, 1.2), (4 + math.cos(a) * 2, y * 24, 28 + math.sin(a) * 2, .5)], "arm" + s, "bark", 4)
        for k in range(4):
            m.tube([(17, y * 24, 5, 1.8), (22 + (k == 0) * -4, y * (19 + k * 3.4), 0, 1.0), (24 + (k == 0) * -4, y * (18.6 + k * 3.7), -5, 1.4), (28 - abs(k - 1.5) * 2, y * (18 + k * 4), -14, .08)], "fore" + s, "bark", 6)
        limb((1, y * 13, 37), (-.5, y * .6, 1.1), 24, 2.2, 1, "arm" + s)
    # trophies
    for y, z, x in ((17, 24, 4), (-14, 21, 3)):
        m.tube([(x - 1, y, 35, .4), (x, y, z + 4, .4)], "arml" if y > 0 else "armr", "rope", 4)
        skull(m, (x, y, z), (0, 14, 20 if y > 0 else -30), .85, "arml" if y > 0 else "armr", "skull", "bone", jaw=26 if y > 0 else None, lat=8, lon=11)
    cloth(m, [(6, 7, 44), (8, 0, 42), (6, -7, 45)], 9, "trunk", "rag", 6, 9, 4)
    cloth(m, [(-6, 6, 43), (-9, 0, 42), (-6, -7, 44)], 26, "trunk", "rag", 8, 11, 6)
    for k in range(5):
        a = k * math.tau / 5 + .3
        b = f"root{k}"
        m.bone(b, "root", (math.cos(a) * 6, math.sin(a) * 6, -8))
        m.tube([(math.cos(a) * 5, math.sin(a) * 5, -5, 5), (math.cos(a) * 14, math.sin(a) * 14, -14, 3.6), (math.cos(a) * 20, math.sin(a) * 20, -22, 2.2), (math.cos(a + .3) * 28, math.sin(a + .3) * 28, -23.5, .3)], b, "bark", 8)
        for q in (-.35, .4):
            m.tube([(math.cos(a) * 11, math.sin(a) * 11, -12, 2.2), (math.cos(a + q) * 19, math.sin(a + q) * 19, -21, 1.4), (math.cos(a + q * 1.6) * 25, math.sin(a + q * 1.6) * 25, -23.6, .12)], b, "bark", 5)

    def legs(f, t, k):
        for i in range(5):
            f[f"root{i}"] = (0, 0, 14 * k * W(t, 1, i * .4), 3 * k * W(t, 1, i * .4), 0, 5 * k * max(0, W(t, 1, i * .4 + .25)))
        return f
    monster_anims(m,
        lambda t: legs(dict(trunk=(2 * W(t), 3 * W(t, 1, .2), 0), arml=(4 * W(t), 0, 0), armr=(-4 * W(t), 0, 0)), t, .1),
        lambda t: legs(dict(trunk=(8 * W(t), 8, 6 * W(t)), arml=(0, -22 * W(t), 0), armr=(0, 22 * W(t), 0), forel=(0, -14, 0), forer=(0, -14, 0)), t, 1),
        lambda t: legs(dict(trunk=(0, -14 * math.sin(min(1, t * 2) * math.pi / 2) + (44 * min(1, (t - .45) * 4) if t > .45 else 0), 0),
                            arml=(0, -130 * min(1, t * 2.4) + (120 * min(1, (t - .45) * 4) if t > .45 else 0), 0), armr=(0, -130 * min(1, t * 2.4) + (120 * min(1, (t - .45) * 4) if t > .45 else 0), 0)), t, .1),
        lambda t: legs(dict(trunk=(8 * W(t, 2), -14 * S(t), 0), arml=(20, 0, 0), armr=(-20, 0, 0)), t, .4),
        lambda t: legs(dict(root=(0, 0, 0, 0, 0, 0), trunk=(6 * t, -84 * t * t, 10 * t, 0, 0, -12 * t), arml=(-40 * t, 30 * t, 0), armr=(30 * t, -20 * t, 0)), t, .3 * (1 - t)))


# ---------------------------------------------------------------------------
@model
def qdc_floater(m):
    """A stomach that learned to hang in the air. It hums."""
    m.mat("bell", "flesh", ["#0b0d0c", "#262b27", "#4a4f43", "#747460", "#98927a"], 91, fine_paint=filth(91, .75, .55)); m.mat("under", "muscle", ["#0a0505", "#29110f", "#51261f", "#7e5240"], 92)
    m.mat("arm", "muscle", ["#0a0909", "#262120", "#4a3a34", "#776050"], 93); m.mat("eye", "plain", ["#5a4a30", "#a08a58", "#c4b080"], 94, fine_paint=eyeball("#8e6a1c", "round", 12, True, .24))
    m.mat("bone", "bone", OLD_BONE, 95); m.mat("skull", "bone", OLD_BONE, 96, fine_paint=skull_paint()); m.mat("black", "plain", ["#020102", "#0a0405"], 97); m.mat("skirt", "flesh", ["#0d0908", "#33221c", "#5a4436", "#7d6852"], 98, fine_paint=filth(98, .6, .4))
    m.bone("bell", "root", (0, 0, 14))
    n = 22
    rows = []                                               # pinched between ribs, and heavier on one side
    for z, r in ((3, 10.4), (6, 12.6), (10, 13.8), (15, 13.2), (20, 10.8), (24.4, 7.0), (27.4, 3.4), (28.6, .3)):
        rows.append([(r * (1 + .075 * math.cos(9 * a) + .06 * math.sin(2 * a + z * .2)) * math.cos(a), r * (1 + .075 * math.cos(9 * a) + .05 * math.cos(a)) * math.sin(a), z + .5 * math.sin(3 * a)) for a in np.arange(n * 2) * math.tau / (n * 2)])
    m._grid(rows, "bell", "bell", cap=(False, False))
    m._grid([[(x * k, y * k, z0) for x, y, _ in rows[0]] for k, z0 in ((1.0, 3), (.72, 5.4), (.02, 6.4))][::-1], "bell", "under", cap=(False, False))
    for k in range(9):                                      # cartilage standing out through it
        a = (k + .5) * math.tau / 9
        m.tube([(math.cos(a) * r, math.sin(a) * r, z, w) for r, z, w in ((10.4, 2.4, .9), (13.2, 9, .7), (12.4, 16, .65), (7.6, 23.6, .55), (2.0, 28.2, .3))], "bell", "bone", 5)
    for a, z, r in ((0, 11, 3.0), (.62, 14.6, 1.7), (-.7, 8.6, 1.9), (1.7, 11, 1.5), (2.9, 12, 2.0), (-1.9, 14, 1.8), (-2.6, 8, 1.3), (.25, 17.4, 1.2)):
        d = np.array((math.cos(a), math.sin(a), 0))
        at = d * (12.4 - max(0, z - 13) * .55) + (0, 0, z)
        m.ball(at, r * 1.18, "bell", "under", 6, 9, lumps=.06)
        m.ball(at + d * r * .5, r, "bell", "eye", 6, 9, turn=(0, 0, math.degrees(a)))
    skull(m, (-1.4, 11.2, 17.6), (20, 10, 84), .8, "bell", "skull", "bone", jaw=30, lat=9, lon=12)              # not digested yet
    for a in np.arange(6) * math.tau / 6:                   # a skirt of torn membrane
        pts = [(math.cos(a + q) * 11.4, math.sin(a + q) * 11.4, 4) for q in (0, .55, 1.1)]
        base = len(m.parts)
        cloth(m, pts, 13, "bell", "skirt", int(a * 10) + 2, 8, 4)
    m.ball((0, 0, 3), (5.5, 5.5, 4.4), "bell", "black", 7, 11)
    for i in range(11):                                     # teeth round the hole underneath
        a = i * math.tau / 11
        m.tube([(math.cos(a) * 6, math.sin(a) * 6, 4, 1.1), (math.cos(a) * 4.2, math.sin(a) * 4.2, -2.4, .08)], "bell", "bone", 4)
    for k in range(8):
        a = k * math.tau / 8
        tentacle(m, f"a{k}_", "bell", (math.cos(a) * 8, math.sin(a) * 8, 5), (math.cos(a) * .35, math.sin(a) * .35, -1), (31, 22, 27, 18, 33, 24, 29, 20)[k], 2.2, "arm", 5, 6)
        if k % 2:                                           # a hook on the end of every other one
            p = np.array((math.cos(a) * .35, math.sin(a) * .35, -1)); p /= np.linalg.norm(p)
            e = np.array((math.cos(a) * 8, math.sin(a) * 8, 5)) + p * (0, 22, 0, 18, 0, 24, 0, 20)[k]
            m.tube([(*(e - p * 2), .7), (*(e + p * 2), .8), (*(e + p * 3 - (math.cos(a) * 3, math.sin(a) * 3, 0)), .06)], f"a{k}_4", "bone", 5)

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
        lambda t: arms(dict(bell=(0, -20 * S(t), 0, 0, 0, 6 * S(t))), t, .7, 26 * S(t)),
        lambda t: arms(dict(bell=(24 * W(t), 0, 20 * W(t))), t, 2, 10),
        lambda t: arms(dict(bell=(70 * t, 20 * t, 0, 0, 0, -34 * t)), t, 1 - t, 24 * t))


# ---------------------------------------------------------------------------
@model
def qdc_marine(m):
    """The first ones through. Whoever they were, they aren't now."""
    OD = ["#080906", "#1d2016", "#353828", "#525340", "#74715a"]
    m.mat("plate", "worn", OD, 101, fine_paint=filth(101, .6, .5)); m.mat("under", "cloth", ["#070707", "#171514", "#2a2624", "#3f3935"], 102, fine_paint=filth(102, .5, .6)); m.mat("boot", "worn", ["#060505", "#171413", "#2b2624", "#453d38"], 103, fine_paint=filth(103, .2, .9))
    m.mat("belt", "cloth", ["#0e0a06", "#2a2115", "#483925"], 104); m.mat("raw", "muscle", RAW, 105); m.mat("worm", "muscle", WORM, 106); m.mat("gun", "worn", ["#060607", "#17181b", "#2d2e32", "#4b4b4e"], 107); m.mat("rust", "worn", RUST, 108)
    m.mat("bone", "bone", BONE, 109); m.mat("face", "muscle", ["#120303", "#3c130c", "#644432", "#8b785c", "#a8967a"], 110, fine_paint=skull_paint(False)); m.mat("black", "plain", ["#020102", "#0a0405"], 111); m.mat("glow", "plain", ["#803008", "#f08028"], 112, glow=("#f08028", 9))
    m.bone("hips", "root", (0, 0, -1)); m.bone("chest", "hips", (0, 0, 4)); m.bone("head", "chest", (0, 0, 21))
    m.ball((0, 0, -.6), (4.4, 6, 3.6), "hips", "under", 7, 11)
    m.tube([(0, 0, -.6, 5.7), (0, 0, 2, 5.9)], "hips", "belt", 12, flat=.76, up=(1, 0, 0), cap=(False, False))
    for y in (-4.6, -1.6, 2.4, 5.0):
        m.box((3.6 - abs(y) * .3, y - 1.2, -2), (5.8 - abs(y) * .3, y + 1.2, 1.8), "hips", "belt", taper=.9)
    m.tube([(0, 0, 1, 5.2), (0, 0, 6, 5.5), (0, 0, 9, 6.0)], "chest", "under", 12, flat=.74, up=(1, 0, 0))
    m.tube([(0, 0, 7, 6.2), (.4, 0, 11, 7.2), (.2, 0, 16, 7.8), (0, 0, 19.6, 6.4), (0, 0, 21.4, 3.4)], "chest", "plate", 14, flat=.76, up=(1, 0, 0))
    m.box((5.0, -3.8, 10), (6.6, 3.8, 17), "chest", "plate", taper=.86); m.tube([(5.8, 5.6, 9, .5), (6.8, 1, 13, .5), (5.4, -4.8, 19, .5)], "chest", "belt", 4)
    m.ball((5.2, 2.6, 9.6), (1.8, 2.6, 2.8), "chest", "raw", 6, 9, lumps=.14)                               # it went in here
    for k in range(5):
        a = k * math.tau / 5
        m.tube([(5.8, 2.6 + 2.6 * math.cos(a), 9.6 + 2.8 * math.sin(a), .8), (8.0, 2.6 + 3.6 * math.cos(a), 9.6 + 3.8 * math.sin(a), .08)], "chest", "plate", 4)
    m.box((-10, -5.5, 6), (-4, 5.5, 20), "chest", "gun", taper=.85)
    for y in (-3, 3):
        m.tube([(-10.4, y, 7, 1.9), (-10.8, y, 18, 1.9), (-10.4, y, 20.4, .8)], "chest", "rust", 8)
        m.tube([(-10, y, 20, .6), (-6, y * 1.6, 24, .6), (-1.6, y * .8, 23, .6)], "chest", "belt", 5)
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "chest", (0, y * 9, 18)); m.bone("fore" + s, "arm" + s, (0, y * 10.8, 9)); m.bone("leg" + s, "hips", (0, y * 3.4, -1)); m.bone("shin" + s, "leg" + s, (0, y * 3.6, -12))
        m.tube([(0, y * 8.6, 19, 2.8), (.3, y * 10.2, 14, 3.2), (0, y * 10.8, 8.6, 2.4)], "arm" + s, "under", 9)
        m.ball((0, y * 10, 18.6), (4.9, 4.2, 4.2), "chest", "plate", 7, 11, lumps=.03, seed=3); m.tube([(4.4, y * 11, 15.8, .7), (0, y * 14, 15.6, .8), (-4.4, y * 11, 15.8, .7)], "chest", "rust", 5)
        m.tube([(0, y * 10.8, 9.4, 2.4), (1, y * 11, 4, 2.4), (1.6, y * 11, 0, 1.6)], "fore" + s, "under", 8)
        m.tube([(.6, y * 11, 7.6, 3.4), (1.2, y * 11, 4, 3.5), (1.6, y * 11, 1, 2.7)], "fore" + s, "plate", 9)
        hand(m, (2.0, y * 11, -1.4), "fore" + s, "boot", y, r=.6, curl=.9)
        m.tube([(0, y * 3.2, 0, 3.6), (.5, y * 3.8, -6, 3.3), (0, y * 3.6, -13, 2.5)], "leg" + s, "under", 9)
        m.tube([(.8, y * 3.8, -1.6, 3.9), (1.1, y * 4.0, -5, 4.0), (.8, y * 3.8, -9, 3.2)], "leg" + s, "plate", 9)
        m.ball((2.2, y * 3.6, -12), (1.7, 2.4, 2.3), "shin" + s, "rust", 6, 9)
        m.tube([(0, y * 3.6, -11, 2.7), (-.5, y * 3.7, -16, 2.9), (0, y * 3.7, -22, 2.2)], "shin" + s, "boot", 9)
        m.tube([(1.0, y * 3.7, -13.6, 2.7), (.8, y * 3.7, -17, 3.0), (.7, y * 3.7, -20.4, 2.5)], "shin" + s, "plate", 9)
        m.tube([(-2.2, y * 3.7, -22.4, 2.0), (1.6, y * 3.8, -22, 2.3), (5.4, y * 4.1, -23, 1.5)], "shin" + s, "boot", 9, flat=.7)
    cloth(m, [(-4.6, 5, 1), (-5.4, 0, 1), (-4.6, -5, 1)], 13, "hips", "under", 5, 9, 4)
    # half a helmet, and what is left of the face under it
    m.tube([(0, 0, 20.6, 2.2), (.4, 0, 23.6, 2.0)], "head", "raw", 8)
    skull(m, (1.0, 0, 26), (0, 6, 6), .96, "head", "face", "bone", jaw=28)
    m.ball((4.0, -1.3, 25.7), .6, "head", "glow", 4, 6)
    m.ball((-.1, 0, 27.4), (5.2, 4.7, 5.0), "head", "plate", 10, 15)
    b, v, t, u, mt = m.parts[-1]
    keep = [k for k in t if v[k].mean(0)[2] > 28.6 + .4 * v[k].mean(0)[1] or (v[k].mean(0)[0] < .6 and v[k].mean(0)[1] < 2.6)]
    m.parts[-1] = (b, v, np.array(keep + [k[::-1] for k in keep]), u, mt)
    m.tube([(5.0, -3.4, 27.6, .6), (5.6, 0, 28.8, .7), (4.2, 3.4, 30.2, .6)], "head", "rust", 5)
    m.ball((-.2, -4.6, 26), (1.7, 1.0, 1.9), "head", "rust", 5, 8)
    for i, (a, l) in enumerate(((.8, 13), (2.4, 16), (3.9, 12), (5.4, 15))):             # in through the neck
        tentacle(m, f"t{i}_", "chest", (math.cos(a) * 3, math.sin(a) * 4, 21), (math.cos(a), math.sin(a), .9), l, 1.5, "worm", 4, 6)
    # a gun it no longer needs both hands for
    m.box((-3, -13, -3.4), (12, -9.6, 1.4), "forer", "gun"); m.box((3, -12.6, -7), (7, -10, -3.2), "forer", "rust", taper=1.1)
    m.tube([(11, -11.3, -.4, 1.5), (18, -11.3, -.4, 1.4)], "forer", "rust", 8); m.tube([(17, -11.3, -.4, 1.0), (24, -11.3, -.4, .9), (25, -11.3, -.4, 1.5)], "forer", "gun", 8)
    m.tube([(-2, -11.3, 2, .5), (8, -11.3, 3, .5), (15, -11.3, 1.6, .5)], "forer", "belt", 5); m.ball((25.6, -11.3, -.4), .75, "forer", "glow", 4, 6)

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
        lambda t: worms(dict(chest=(-22 * S(t), -18 * S(t), 0), armr=(30, 0, 0), arml=(-50, -30, 0)), t, 2),
        lambda t: worms(dict(root=(0, 84 * min(1, t * 1.2), 0, 8 * t, 0, -19 * min(1, t * 1.2)), arml=(-50 * t, -60 * t, 0), armr=(30 * t, -40 * t, 0), legl=(0, 20 * t, 0), shinl=(0, 40 * math.sin(t * 3), 0)), t, 1 + t))


# ---------------------------------------------------------------------------
# Pieces the random bosses are put together from (src/ssqc/horrors.qc)
# ---------------------------------------------------------------------------
@model
def qdc_eye(m):
    """An eye the size of a cart. Frames 0-7 look about, 8-15 the lids close and open."""
    m.mat("white", "flesh", ["#4a3a2c", "#8e7e62", "#b8a988", "#cdc0a0"], 1, fine_paint=eyeball("#8e4e12", bloodshot=70, glow=True, size=.21))
    m.mat("lid", "muscle", ["#080303", "#260d0c", "#4c211c", "#784a3a"], 2); m.mat("bone", "bone", OLD_BONE, 3)
    m.bone("ball", "root", (0, 0, 0)); m.bone("up", "root", (0, 0, 0)); m.bone("low", "root", (0, 0, 0))
    m.ball((0, 0, 0), 20, "ball", "white", 18, 26)
    rng = np.random.default_rng(6)
    for b, k in (("up", 1), ("low", -1)):
        H, N = (0, 6, 14, 30, 48, 68, 88), 22
        vs, tr, uv = [], [], []
        for i, a in enumerate(H):
            for j, t in enumerate(np.linspace(-1.75, 1.75, N)):
                r = 22.6 + (2.2 if i < 2 else 0) + 1.1 * math.sin(j * 2.3 + i * 1.9) + rng.normal(0, .25)      # a thick rim, and folds behind it
                e = math.radians(a)
                vs.append((r * math.cos(e) * math.cos(t), r * math.cos(e) * math.sin(t), r * math.sin(e) * k))
                uv.append((j / (N - 1), .02 + .96 * i / (len(H) - 1)))
        for i in range(len(H) - 1):
            for j in range(N - 1):
                q = i * N + j
                t2 = [(q, q + N, q + 1), (q + 1, q + N, q + N + 1)]
                tr += t2 if k > 0 else [(x, z, y) for x, y, z in t2]
        m.add(vs, tr, uv, b, "lid")
        for j in range(13):                                 # lashes, or teeth
            t = -1.2 + j * .2
            c, s = math.cos(t), math.sin(t)
            m.tube([(23 * c, 23 * s, k * 1.2, 1.1), (28 * c, 27 * s, k * -2.6, .08)], b, "bone", 4)
    for i in range(9):                                      # roots at the back
        a, w = i * math.tau / 9, 1 + .3 * math.sin(i * 2.4)
        m.tube([(-13, 11 * math.cos(a), 11 * math.sin(a), 5), (-25, 13 * math.cos(a), 13 * math.sin(a), 2.6), (-31 * w, 10 * math.cos(a + .3), 10 * math.sin(a + .3), 2.9), (-41 * w, 10 * math.cos(a + .7), 10 * math.sin(a + .7), .2)], "root", "lid", 8)
    m.anim("look", 8, lambda t: dict(ball=(0, 9 * W(t, 2), 22 * W(t)), up=(0, -52 - 4 * W(t), 0), low=(0, 46, 0)))
    m.anim("blink", 8, lambda t: dict(ball=(0, 0, 0), up=(0, -52 + 52 * S(t), 0), low=(0, 46 - 46 * S(t), 0)))
    m.show = [0, 11]


@model
def qdc_tentacle(m):
    """Grows up out of the floor. 0-15 swaying, 16-23 a lash forwards."""
    m.mat("arm", "muscle", ["#080606", "#241817", "#483230", "#735646", "#94785e"], 5, fine_paint=filth(5, .4, .2)); m.mat("cup", "flesh", ["#1c0a09", "#4c2620", "#805846", "#a88a6c"], 6); m.mat("bone", "bone", OLD_BONE, 7)
    tentacle(m, "a", "root", (0, 0, 0), (0, 0, 1), 90, 10, "arm", 9, 13)
    for i in range(8):
        r, z = 10 * (1 - .88 * i / 9), 90 * (i + .35) / 9
        for y in (-.45, .45):                               # a cup with a hook in it
            c = np.array((r * .86, y * r, z))
            m.tube([(*c, r * .3), (*(c + (r * .16, 0, 0)), r * .32), (*(c + (r * .12, 0, 0)), r * .16)], f"a{i}", "cup", 8, smooth=False)
            m.tube([(*c, r * .13), (*(c + (r * .5, 0, r * .16)), .06)], f"a{i}", "bone", 4)
        for a in (2.2, 3.1, 4.1):                           # ridges up the back
            m.tube([(r * .92 * math.cos(a), r * .92 * math.sin(a), z + 1, r * .2), (r * 1.34 * math.cos(a), r * 1.34 * math.sin(a), z + 5, .08)], f"a{i}", "arm", 4)

    def sway(t):
        return {f"a{i}": (7 * W(t, 1, -i * .09), 9 * W(t, 1, .25 - i * .11) + (5 if i > 4 else 0), 0) for i in range(9)}
    m.anim("sway", 16, sway)
    m.anim("lash", 8, lambda t: {f"a{i}": (0, (-16 if t < .4 else 22) * S(t), 0) for i in range(9)})
    m.show = [0, 20]


@model
def qdc_maw(m):
    """A round mouth with too many teeth. 0-7 breathing, 8-15 a bite."""
    m.mat("gum", "muscle", ["#090303", "#2a0c0a", "#521f19", "#80503e"], 7); m.mat("lip", "flesh", ["#100404", "#380f0c", "#66261e", "#8e5240"], 10); m.mat("tooth", "bone", BONE, 8); m.mat("throat", "muscle", ["#030101", "#170303", "#350806"], 9)
    n = 28
    ring = lambda x, r, w=.0, q=5: [(x + r * w * .5 * math.sin(q * i * math.tau / n + r), r * (1 + w * math.sin(q * i * math.tau / n + x)) * math.cos(i * math.tau / n), r * (1 + w * math.sin(q * i * math.tau / n + x)) * math.sin(i * math.tau / n)) for i in range(n)]
    m._grid([ring(-15, 12, .08), ring(-10, 19, .07), ring(-4, 21.5, .06), ring(0, 24, .05), ring(4, 23, .05)], "root", "gum", cap=(True, False))
    m._grid([ring(2, 23.6, .05), ring(6.4, 23, .05, 7), ring(8, 20.4, .05, 7), ring(6, 17, .04, 7)], "root", "lip", cap=(False, False))
    m._grid([ring(6, 17, .04, 7), ring(1, 14.6), ring(-3, 13), ring(-8, 7), ring(-12, .2)], "root", "throat", cap=(False, False))
    for i in range(16):                                     # cords pulling the lip back
        a = i * math.tau / 16
        c, s = math.cos(a), math.sin(a)
        m.tube([(-12, 17 * c, 17 * s, 1.0), (-3, 23 * c, 23 * s, 1.7), (4, 24 * c, 24 * s, 1.1), (8, 20.6 * c, 20.6 * s, .4)], "root", "gum", 5)
    r0 = np.random.default_rng(4)
    for ring_, (r, c, l) in enumerate(((17.5, 13, 13), (13.5, 10, 9))):
        for i in range(c):
            a = i * math.tau / c + ring_ * .3
            y, z = math.cos(a), math.sin(a)
            b = m.bone(f"t{ring_}_{i}", "root", (5 - ring_ * 5, y * r, z * r))
            k = l * r0.uniform(.65, 1.25)
            m.tube([(4 - ring_ * 5, y * r, z * r, 1.9), (5 - ring_ * 5 + k * .5, y * r * .96, z * r * .96, 1.5), (5 - ring_ * 5 + k * .85, y * r * .62, z * r * .62, .08)], b, "tooth", 6)

    def bite(k):
        f = {}
        for ring_, c in enumerate((13, 10)):
            for i in range(c):
                a = i * math.tau / c + ring_ * .3
                f[f"t{ring_}_{i}"] = (0, 38 * k * math.sin(a), -38 * k * math.cos(a))
        return f
    m.anim("breathe", 8, lambda t: bite(.2 * W(t)))
    m.anim("bite", 8, lambda t: bite(-.5 * math.sin(t * math.pi * 2)))
    m.show = [0, 10]


if __name__ == "__main__":
    mm.main()
