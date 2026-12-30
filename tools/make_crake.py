#!/usr/bin/env python3
"""Doctor Crake and what he made, for the roof of his tower (src/ssqc/crake.qc).

    python3 tools/make_crake.py               all of them, into qdc/progs
    python3 tools/make_crake.py -p out.png    and a picture

qdc_crake      the doctor. 0 standing, 8 running, 16 raving, 24 stunned, 32 cowering
qdc_made0-4    his masterpiece, with less and less of it left:
               whole, no left arm (it uses that as a club), no scalp or jaw, no arms, one leg
qdc_bit1-6     what came off, twitching: the arm, the scalp, the jaw, the other arm, the leg, the vore's legs
qdc_madehead   and the head, at the very end
qdc_worktable  what it was made on, with the straps
It is made of what heroes cut off named monsters and sew on (tools/make_grafts.py): a butcher's saw
for a left forearm, a hunter's eyes in the lid of its head, a shambler's right forearm, a vore's
legs on its back, and a furnace for a heart. Four parts are its own (qdc_g_fist, rod, storm, hands).
Frames of the masterpiece: 0 stand, 8 walk, 16 both fists (or the stump of it), 24 pain (4), 28 fall (10),
38 swing (8), 46 stamp (8), 54 lying (2, twitching), 56 getting up (10)
"""
import math

import numpy as np

import make_grafts
import make_models as mm
from bodies import BONE, OLD_BONE, RAW, cloth, hand
from make_folk import head, locks, person
from make_horrors import RUST, S, filth
from make_models import W, model, person_anims
from mdl import Model, hexc, rot

mm.MODELS.clear()
SCALE = 3.3
B = -24


def P(x, y, z):
    return np.array((x * SCALE, y * SCALE, B + z * SCALE))


def seam(m, pts, bone, r=.42, every=2.6, wide=1.5, mat="thread"):
    """A line of thick stitches over the skin. pts: places on it, from the floor up, unscaled."""
    p = [P(*q) for q in pts]
    m.tube([(*q, r * SCALE * .62) for q in p], bone, "scar", 5)
    for a, b in zip(p[:-1], p[1:]):
        d = b - a
        l = np.linalg.norm(d)
        n = max(1, int(l / (every * SCALE)))
        side = np.cross(d / l, (1, 0, 0) if abs(d[0]) < .8 * l else (0, 0, 1)); side /= np.linalg.norm(side)
        for i in range(n):
            c = a + d * (i + .5) / n
            tilt = d / l * (.5 if i % 2 else -.5) * SCALE * .5
            m.tube([(*(c - side * wide * SCALE * .6 + tilt), r * SCALE * .42), (*(c + (.3 * SCALE, 0, 0)), r * SCALE * .5), (*(c + side * wide * SCALE * .6 - tilt), r * SCALE * .42)], bone, mat, 4, smooth=False)


def ring(m, at, r, bone, mat, thick=1.0, flat=(1, 1), tall=0.0):
    x, y, z = at
    m.tube([(*P(x + r * flat[0] * math.cos(a), y + r * flat[1] * math.sin(a), z + tall * math.sin(a)), thick * SCALE) for a in np.linspace(0, math.tau, 15)], bone, mat, 5, smooth=False)


def tube(m, pts, bone, mat, sides=10, **k):
    m.tube([(*P(*q[:3]), q[3] * SCALE) for q in pts], bone, mat, sides, **k)


def ball(m, at, r, bone, mat, lat=8, lon=12, **k):
    m.ball(P(*at), tuple(v * SCALE for v in (r if hasattr(r, "__len__") else (r, r, r))), bone, mat, lat, lon, **k)


def face(rgb, g):
    """Skin of the head: the eyes sit in deep shadow, and one side doesn't belong to the other."""
    n = rgb.shape[0]
    v, u = np.mgrid[0:n, 0:n] / n
    half = u > .5
    rgb[half] = rgb[half] * .82 + hexc("#6a5a3c") * .18
    rgb[abs(u - .5) < .008] = hexc("#2a0a08")


def materials(m):
    m.mat("skin", "flesh", ["#12180f", "#35432c", "#5d6f49", "#84966a", "#a5b48a"], 401, fine_paint=filth(401, .35, .2))
    m.mat("skin2", "flesh", ["#1a120d", "#4c3a2c", "#7c6450", "#a08a72", "#bca890"], 402, fine_paint=filth(402, .4, .2))
    m.mat("skin3", "flesh", ["#12131a", "#34384a", "#5a6076", "#80869a", "#a0a6b4"], 403, fine_paint=filth(403, .4, .1))
    m.mat("face", "flesh", ["#141a10", "#3a4730", "#64754f", "#8c9c72", "#aebb94"], 404, fine_paint=face)
    m.mat("scar", "flesh", ["#1a0504", "#4a1410", "#7c2a22"], 405)
    m.mat("thread", "plain", ["#060505", "#14110f", "#26211c"], 406)
    m.mat("raw", "muscle", RAW, 407)
    m.mat("bone", "bone", BONE, 408)
    m.mat("iron", "worn", RUST, 409)
    m.mat("dark", "metal", ["#0b0c0f", "#23262d", "#434852", "#717885"], 410)
    m.mat("copper", "metal", ["#2a1408", "#6a3818", "#a8643a", "#dc9c68"], 411)
    m.mat("arc", "plain", ["#58b0ff", "#b8e4ff", "#f4fcff"], 412, glow=("#e0f6ff", 9))
    m.mat("rag", "cloth", ["#080706", "#1e1a16", "#38312a", "#544a3e"], 413, fine_paint=filth(413, .7, .6))
    m.mat("hide", "bark", ["#0b0705", "#2a1a10", "#4a3020", "#6a4a32"], 414, fine_paint=filth(414, .8, .2))
    m.mat("wet", "flesh", ["#2a0a10", "#74303a", "#b06a70", "#d8a0a0"], 415)
    m.mat("eye", "plain", ["#c8b040", "#f0e080", "#fff8c8"], 416, glow=("#ffee90", 9))
    m.mat("black", "plain", ["#020102", "#0a0405"], 417)
    m.mat("hair", "bark", ["#050505", "#141214", "#28242a"], 418)


def stump(m, at, r, bone, way, seed):
    """Where something was: meat, the end of the bone, wires, and sparks."""
    at = np.array(at, float); way = np.array(way, float); way /= np.linalg.norm(way)
    ball(m, at, (r, r, r), bone, "raw", 6, 10, lumps=.12, seed=seed)
    tube(m, [(*at, r * .42), (*(at + way * r * 1.5), r * .4)], bone, "bone", 7)
    rng = np.random.default_rng(seed)
    for i in range(6):
        d = way + rng.normal(0, .5, 3)
        e = at + d * r * rng.uniform(1.4, 2.6)
        e[2] -= r * .7
        tube(m, [(*(at + d * r * .5), .32), (*(at + d * r * 1.3), .28), (*e, .2)], bone, "copper" if i % 2 else "wet", 4)
        if i % 2:
            ball(m, e, .5, bone, "arc", 4, 5)


def borrow(m, name, at, turn, size, bone):
    """One of the parts that heroes wear, sewn on here. at: where its origin goes, unscaled."""
    g = Model(name)
    g.res, g.fine = m.res, 1
    make_grafts.MODELS[name](g)
    R = rot(*turn)
    for k in g.order:
        if name + k not in m.mats:
            m.mats[name + k] = g.mats[k]
            m.order.append(name + k)
    for bones, verts, tris, uv, mat in g.parts:
        m.parts.append(([bone] * len(verts), verts @ R.T * size + P(*at), tris, uv, name + mat))


ARM = {"l": ("arml", "forel", "handl"), "r": ("armr", "forer", "handr")}
LEG = {"l": ("legl", "shinl"), "r": ("legr", "shinr")}


def arm(m, sd, y, big, a, b):
    sh, el, wr = (0, y * 14.6, 47), (.6, y * 18.4, 34), (3.6, y * 19, 21)
    m.bone("arm" + sd, "chest", P(*sh)); m.bone("fore" + sd, "arm" + sd, P(*el)); m.bone("hand" + sd, "fore" + sd, P(*wr))
    up, fo, ha = ARM[sd]
    ball(m, sh, (5.2 * big, 5.0 * big, 5.0 * big), up, a, lumps=.03, seed=5)
    tube(m, [(*sh, 4.4 * big), (.8, y * 16.6, 40.6, 4.5 * big), (*el, 3.1 * big)], up, a, 11)
    if sd == "l":
        borrow(m, "qdc_g_saw", el, (0, 80, 0), 2.1, fo)
    else:
        borrow(m, "qdc_g_shambler", el, (0, 78, 0), 2.6, fo)
    ring(m, (.6, y * 17.7, 36.6), 3.75 * big, up, "scar", .34)
    for k in range(9):
        t = k * math.tau / 9
        c = np.array((.6 + 3.9 * big * math.cos(t), y * 17.7 + 3.9 * big * math.sin(t), 36.6))
        tube(m, [(*(c + (0, 0, 1.3)), .26), (*(c * (1, 1, 1) + (.25 * math.cos(t), .25 * math.sin(t), 0)), .3), (*(c - (0, 0, 1.3)), .26)], up, "thread", 4, smooth=False)
    return sh, el, wr


def leg(m, sd, y, a, b):
    hp, kn, an = (-.4, y * 5.6, 25), (1.4, y * 6.6, 13.4), (-.6, y * 6.8, 3.4)
    th, sn = LEG[sd]
    m.bone(th, "hips", P(*hp)); m.bone(sn, th, P(*kn))
    tube(m, [(*hp, 5.2), (.8, y * 6.2, 19, 5.0), (*kn, 3.7)], th, "rag", 11)
    tube(m, [(*kn, 3.6), (-.6, y * 6.8, 8.6, 3.9), (*an, 2.9)], sn, a if y > 0 else "rag", 11)
    if y > 0:                                              # iron holds this knee together
        ring(m, (1.2, y * 6.6, 15.6), 4.3, th, "iron", .7); ring(m, (.9, y * 6.7, 11), 4.2, sn, "iron", .7)
        for q in (1, -1):
            tube(m, [(1.2, y * 6.6 + q * 4.6, 16.4, .8), (1.4, y * 6.6 + q * 4.9, 13.4, 1.2)], th, "dark", 6)
            tube(m, [(1.4, y * 6.6 + q * 4.9, 13.4, 1.2), (.7, y * 6.7 + q * 4.5, 9.4, .8)], sn, "dark", 6)
    else:
        seam(m, [(4.6, y * 5.4, 21), (5.4, y * 6.6, 16)], th)
    tube(m, [(-3.2, y * 6.9, 2.6, 2.9), (2.0, y * 7.1, 2.8, 3.1), (7.0, y * 7.6, 2.0, 2.2), (8.8, y * 7.8, 1.6, 1.1)], sn, "hide", 10, flat=.8)
    m.box(P(-6, y * 7 - 3.3, 0), P(9.6, y * 7.2 + 3.3, 1.6), sn, "iron", taper=.92)
    ring(m, (-.6, y * 6.8, 5.2), 3.6, sn, "hide", .8)


def masterpiece(m, stage=0):
    """stage: how much of it is gone already."""
    materials(m)
    m.bone("hips", "root", P(-.4, 0, 26)); m.bone("chest", "hips", P(-.4, 0, 31)); m.bone("head", "chest", P(1.6, 0, 53)); m.bone("jaw", "head", P(1.4, 0, 57.4)); m.bone("scalp", "head", P(2.4, 0, 62)); m.bone("brain", "head", P(2, 0, 62))
    ball(m, (-.4, 0, 26), (6.8, 9.2, 6.0), "hips", "rag")
    # the trunk: a barrel of a chest, made of three people
    tube(m, [(-.4, 0, 25, 7.8), (0, 0, 31, 7.9), (.4, 0, 38, 10.6), (0, 0, 45, 12.4), (-.6, 0, 50, 9.4), (-.2, 0, 53, 5)], "chest", "skin", 17, flat=.72, up=(1, 0, 0))
    for y, k in ((1, "skin2"), (-1, "skin")):
        ball(m, (4.6, y * 5.2, 43.4), (4.4, 5.6, 4.6), "chest", k, lumps=.02, seed=3)
        ball(m, (-2.6, y * 8.4, 48.4), (5.8, 6.6, 4.8), "chest", "skin" if y > 0 else "skin3", lumps=.03, seed=4)
    ball(m, (3.6, 0, 33.6), (5.2, 6.8, 6.0), "chest", "skin3", lumps=.02, seed=6)
    seam(m, [(8.9, 0, 47.6), (9.0, 0, 42), (8.8, .2, 37.6), (8.9, 0, 32), (8.0, 0, 28.6)], "chest", .6, 2.4, 2.4)
    for y in (1, -1):
        seam(m, [(8.6, y * .8, 47.2), (6.6, y * 6.8, 49.6), (2.6, y * 11.4, 51.2)], "chest", .5, 2.6, 2.0)
        for k in range(4):                                 # ribs: it was hungry for years, or somebody was
            tube(m, [(-1, y * 8.6, 39 - k * 2.0, .5), (4.6, y * 8.2, 37.4 - k * 2.0, .7), (7.6, y * 4.6, 36.2 - k * 2.0, .4)], "chest", "skin", 5)
    # an apron of hide, straps, and the engine on its back that keeps it going
    cloth(m, [P(6.4, 8, 29), P(9.4, 0, 28.4), P(6.4, -8, 29)], 17 * SCALE, "hips", "hide", 7, 13, 6)
    cloth(m, [P(-6, -8, 28), P(-7.8, 0, 28), P(-6, 8, 28)], 13 * SCALE, "hips", "rag", 9, 13, 5)
    ring(m, (.2, 0, 29.4), 9.3, "chest", "hide", 1.2, (.86, 1.02))
    m.box(P(8.0, -2.2, 27.6), P(9.8, 2.2, 31.2), "chest", "iron")
    for y in (1, -1):
        tube(m, [(6.8, y * 7.6, 30, .9), (9.2, y * 8.0, 40, .9), (4.4, y * 7.6, 51.6, .9), (-6.4, y * 6, 49, .9)], "chest", "hide", 6)
    m.box(P(-13.4, -6.6, 36), P(-7.4, 6.6, 49), "chest", "dark", taper=.86)
    for y in (4.2, 0, -4.2):
        tube(m, [(-11.4, y, 48.6, 1.1), (-11.8, y * 1.15, 58, .9)], "chest", "dark", 6)
        for k in range(4):
            tube(m, [(-11.4, y * (1 + k * .03), 50 + k * 1.9, 2.1 - k * .2), (-11.4, y * (1 + k * .03), 51 + k * 1.9, 2.1 - k * .2)], "chest", "copper", 9)
        ball(m, (-11.8, y * 1.15, 59.4), 1.7, "chest", "arc", 6, 8)
    for y in (1, -1):
        tube(m, [(-9, y * 6, 45, .8), (-7, y * 11, 49, .8), (-1, y * 6, 55, .8), (1.2, y * 5, 56, .7)], "chest", "dark", 6)
    # neck and head
    tube(m, [(-.6, 0, 49.6, 5.6), (.8, 0, 53, 4.4), (1.6, 0, 57, 4.0)], "head", "skin3", 12)
    ring(m, (.9, 0, 53.6), 4.5, "head", "scar", .4)
    for y in (1, -1):                                      # the bolts
        tube(m, [(1.4, y * 3.4, 55.2, 1.0), (1.4, y * 7.0, 55.4, 1.0)], "head", "dark", 7); tube(m, [(1.4, y * 6.6, 55.4, 1.9), (1.4, y * 7.8, 55.4, 1.9)], "head", "dark", 6)
        ball(m, (1.4, y * 8.2, 55.4), .9, "head", "arc", 5, 6)
    tube(m, [(1.8, 0, 55.4, 4.5), (2.2, 0, 58.4, 5.2), (2.2, 0, 62, 5.3), (2.0, 0, 63.4, 5.2)], "head", "face", 15, flat=.96, up=(1, 0, 0), cap=(True, True))
    tube(m, [(6.6, 4.6, 61.2, 1.1), (7.8, 1.8, 61.0, 1.5), (7.8, -1.8, 61.0, 1.5), (6.6, -4.6, 61.2, 1.1)], "head", "face", 7)     # one heavy brow
    for y in (1, -1):
        ball(m, (6.5, y * 2.3, 59.3), (1.2, 1.5, 1.1), "head", "black", 5, 8)
        ball(m, (5.6, y * 3.9, 57.4), (1.9, 1.5, 1.5), "head", "face", 6, 8)
        ball(m, (1.8, y * 5.3, 59.2), (1.4, .8, 1.9), "head", "skin2" if y > 0 else "skin", 5, 7)
    tube(m, [(7.0, 0, 60.6, .8), (8.4, 0, 58.4, 1.1), (8.0, 0, 57.4, 1.0)], "head", "face", 7)
    for k in range(6):
        q = (k - 2.5) * 1.05
        tube(m, [(7.0 - abs(q) * .28, q, 56.6, .5), (7.1 - abs(q) * .28, q, 55.3, .42)], "head", "bone", 5)
    # the jaw, and the top of the head with a lid on it like a pot's: both come off
    tube(m, [(1.6, 4.4, 56.4, 1.6), (4.6, 3.6, 53.6, 1.9), (7.4, 0, 52.6, 2.1), (4.6, -3.6, 53.6, 1.9), (1.6, -4.4, 56.4, 1.6)], "jaw", "skin2", 9)
    ball(m, (4.6, 0, 53.6), (3.2, 3.4, 1.2), "jaw", "wet", 5, 9)
    for k in range(6):
        q = (k - 2.5) * 1.0
        tube(m, [(7.7 - abs(q) * .36, q, 53.6, .48), (7.5 - abs(q) * .36, q, 55.0, .36)], "jaw", "bone", 5)
    tube(m, [(2.2, 0, 62.4, 5.45), (2.0, 0, 65.4, 5.3), (1.8, 0, 66.6, 4.7), (1.8, 0, 66.9, .3)], "scalp", "face", 15, flat=.96, up=(1, 0, 0), cap=(True, False))
    tube(m, [(1.6, 0, 64.0, 5.7), (1.4, 0, 66.8, 5.4), (1.2, 0, 67.8, 3.4), (1.2, 0, 68, .3)], "scalp", "hair", 13, flat=.94, up=(1, 0, 0), cap=(False, False))
    rng = np.random.default_rng(8)
    for k in range(15):                                    # a fringe, cut with a bone saw
        t = (k / 14 - .5) * 3.6
        c, s = math.cos(t), math.sin(t)
        tube(m, [(1.6 + 5.4 * c, 5.6 * s, 66, .95), (1.8 + 5.9 * c, 5.9 * s, 63.6 - rng.uniform(0, 1.4), .3)], "scalp", "hair", 5)
    for k in range(7):                                     # clamps
        t = k * math.tau / 7 + .45
        c, s = math.cos(t), math.sin(t)
        tube(m, [(2.2 + 5.5 * c, 5.7 * s, 64.4, .5), (2.2 + 6.1 * c, 6.3 * s, 62.6, .5), (2.2 + 5.5 * c, 5.7 * s, 61, .5)], "scalp", "iron", 5, smooth=False)
    borrow(m, "qdc_g_hunter", (2.6, 0, 58.9), (0, 0, 0), 3.0, "scalp")
    m.bone("vore", "chest", P(-8, 0, 47)); borrow(m, "qdc_g_legs", (-9.5, 0, 47), (0, 0, 0), 2.7, "vore")
    borrow(m, "qdc_g_furnace", (8.4, 0, 40.4), (0, -6, 0), 2.5, "chest")
    # what is its own, and can only be had from it: under the lid, in its belly, and on its back
    borrow(m, "qdc_g_storm", (8.2, 0, 32.6), (0, 4, 0), 2.2, "chest"); borrow(m, "qdc_g_hands", (-8.4, 0, 40), (0, 0, 0), 2.6, "chest")
    if stage >= 2:
        borrow(m, "qdc_g_rod", (2, 0, 59.6), (0, 0, 0), 2.6, "brain")
        r = np.random.default_rng(4)
        ball(m, (2, 0, 63.4), (4.9, 4.9, 2.2), "brain", "bone", 6, 13, lumps=.05, seed=2)
        for y in (1, -1):
            ball(m, (2.2, y * 2.1, 65), (4.3, 2.1, 2.9), "brain", "wet", 8, 11, lumps=.09, seed=5 + y)
            for k in range(5):
                x = -1.4 + k * 1.7
                tube(m, [(x, y * .5, 67.7 - abs(x - 2) * .35, .5), (x + .8, y * 2.2, 67.6 - abs(x - 2) * .3, .55), (x - .2, y * 3.9, 65.6, .5)], "brain", "wet", 5)
        for k in range(5):
            t = r.uniform(0, math.tau)
            tube(m, [(2 + 2 * math.cos(t), 2 * math.sin(t), 66, .3), (2 + 3 * math.cos(t), 3 * math.sin(t), 69.4, .26), (2 + 4.6 * math.cos(t + .4), 4.6 * math.sin(t + .4), 70.6, .2)], "brain", "copper", 4)
            ball(m, (2 + 4.6 * math.cos(t + .4), 4.6 * math.sin(t + .4), 70.8), .75, "brain", "arc", 5, 6)
        for k in range(4):                                 # the tongue, with nothing under it
            pass
        tube(m, [(3.2, 0, 56, 1.4), (6.4, .3, 53.4, 1.3), (7.2, .6, 49.4, 1.0), (6.6, .4, 46.6, .3)], "head", "wet", 8)
    arm(m, "l", 1, 1.24, "skin3", "skin2"); arm(m, "r", -1, 1.04, "skin", "skin")
    leg(m, "l", 1, "skin2", "skin2"); leg(m, "r", -1, "skin", "skin")
    if stage == 1 or stage == 2:                           # its own arm, held by the wrist
        m.bone("club", "handr", P(5, -19, 13))
        x, y, z = 5, -19, 13
        tube(m, [(x - 5, y, z, 2.7), (x + 6, y, z + .6, 4.4), (x + 14, y, z, 3.7)], "club", "skin2", 11)
        borrow(m, "qdc_g_saw", (x + 13, y, z), (0, 0, 0), 2.1, "club")
        ball(m, (x - 6, y, z), (4.4, 5.0, 5.0), "club", "raw", 7, 11, lumps=.12, seed=9)
        tube(m, [(x - 7, y, z, 2.0), (x - 13, y, z - .6, 1.8)], "club", "bone", 8); ball(m, (x - 13.4, y, z - .6), 2.7, "club", "bone", 6, 9)
        ring(m, (x + 14, y, z), 4.0, "club", "scar", .4, (0, 1), 4.0)
    gone = [(), ("arml", "forel", "handl"), ("arml", "forel", "handl", "jaw", "scalp"), ("arml", "forel", "handl", "jaw", "scalp", "armr", "forer", "handr", "club"),
            ("arml", "forel", "handl", "jaw", "scalp", "armr", "forer", "handr", "club", "legl", "shinl", "vore")][stage]
    drop(m, lambda b: b not in gone)
    if stage >= 1:
        stump(m, (0, 13.0, 47), 4.6, "chest", (0, 1, .1), 21)
    if stage >= 3:
        stump(m, (0, -13.0, 47), 4.4, "chest", (0, -1, .1), 22)
    if stage >= 4:
        stump(m, (-.4, 5.8, 22.6), 4.4, "hips", (0, .2, -1), 23)


def drop(m, keep):
    m.parts = [p for p in m.parts if keep(p[0][0])]


def moves(m, stage):
    """Stiff-kneed, arms out in front: everybody knows how these walk."""
    one, bare = stage >= 4, stage >= 3
    club = stage in (1, 2)
    up = lambda t: min(1, t * 2.2) - (min(1, (t - .5) * 6) * 1.5 if t > .5 else 0)          # draw it up, and bring it down
    k = SCALE

    def hop(t, f):
        if one:
            h = abs(math.sin(t * math.tau))
            r = list(f.get("root", (0, 0, 0, 0, 0, 0))) + [0] * 6
            f["root"] = (r[0] - 5, r[1], r[2], r[3], r[4] + 5 * k, r[5] + 9 * k * h)
            f["legr"], f["shinr"] = (6, -22 * (1 - h), 0), (0, 34 * (1 - h), 0)
        return f

    def stand(t):
        f = dict(chest=(2 * W(t), 5 + 2 * W(t), 0), head=(5 * W(t, 1, .2), 4 - 2 * W(t), 9 * W(t)), jaw=(0, 8 + 6 * W(t, 2), 0), arml=(-7, -14 + 4 * W(t), 0), armr=(7, -12 - 4 * W(t), 0), forel=(0, -26, 0), forer=(0, -24, 0), legl=(-3, 0, 0), legr=(3, 0, 0))
        if club:
            f["armr"], f["forer"], f["club"] = (12, -6 - 3 * W(t), 0), (0, -30, 0), (0, 40, 0)
        if one:
            f["root"] = (-5 + 2 * W(t, 2), 0, 0, 0, 5 * k, 0)
        return f

    def walk(t):
        b = W(t)
        f = dict(root=(5 * b, 0, 0, 0, 0, 1.6 * k * abs(W(t, 1, .25))), hips=(0, 0, 9 * b), chest=(-7 * b, 10, -7 * b), head=(5 * b, -6, 0), jaw=(0, 14 + 8 * b, 0),
                 arml=(-6, -78 + 7 * b, -5), armr=(6, -78 - 7 * b, 5), forel=(0, -12, 0), forer=(0, -12, 0),
                 legl=(0, -30 * b, 0), legr=(0, 30 * b, 0), shinl=(0, max(0, 24 * W(t, 1, .28)), 0), shinr=(0, max(0, 24 * W(t, 1, .78)), 0))
        if club:
            f["armr"], f["forer"], f["club"] = (14, -30 - 12 * b, 0), (0, -46, 0), (0, 10, 0)
        if bare:
            f["chest"] = (-10 * b, 20, -12 * b)
        return hop(t, f)

    def slam(t):
        q = up(t)
        f = dict(root=(0, 0, 0, 7 * k * S(t), 0, 0), hips=(0, 8 * S(t), 0), chest=(0, -26 * q + 8, 0), head=(0, 10 - 14 * q, 0), jaw=(0, 34 * S(t), 0), arml=(-10 * q, -178 * max(0, q) - 40 * (q < 0), 0), armr=(10 * q, -178 * max(0, q) - 40 * (q < 0), 0),
                 forel=(0, -26 * max(0, q), 0), forer=(0, -26 * max(0, q), 0), legl=(0, -24 * S(t), 0), legr=(0, 20 * S(t), 0), shinl=(0, 16 * S(t), 0))
        if club:
            f["club"] = (0, -30 + 60 * (q < 0), 0)
        if bare:                                           # it throws its whole body at the floor instead
            f["chest"] = (0, -34 * q + 12, 0); f["head"] = (0, -30 * q, 0)
        return f if not one else hop(t * .5, f)

    def swing(t):
        a = -70 * min(1, t * 2.6) + (165 * min(1, (t - .38) * 3.4) if t > .38 else 0)
        f = dict(root=(0, 0, 0, 4 * k * S(t), 0, 0), hips=(0, 6, a * .22), chest=(0, 14, a * .55), head=(0, 0, -a * .4), jaw=(0, 30 * S(t), 0), arml=(-46, -50, a * .3), armr=(46, -58, a * .55), forel=(0, -20, 0), forer=(0, -16, 0), legl=(0, -16, 0), legr=(0, 14, 0))
        if club:
            f["club"] = (0, -4, 0)
        return f if not one else hop(t * .5, f)

    def stamp(t):
        q = up(t)
        f = dict(root=(-6 * max(0, q), 0, 0), hips=(0, -8 * max(0, q), 0), chest=(0, 12 * (q < 0) - 6 * max(0, q), 0), jaw=(0, 26 * S(t), 0), arml=(-50 * S(t), -20, 0), armr=(50 * S(t), -20, 0), forel=(0, -30, 0), forer=(0, -30, 0), legr=(0, -88 * max(0, q), 0), shinr=(0, 74 * max(0, q), 0))
        if one:
            h = max(0, q)
            f["root"] = (-5, 0, 0, 0, 5 * k, 26 * k * h); f["legr"], f["shinr"] = (6, -40 * h, 0), (0, 60 * h, 0)
        return f

    def flinch(t):
        f = dict(chest=(12 * S(t), -18 * S(t), 14 * S(t)), head=(18 * S(t), -20 * S(t), 0), jaw=(0, 36 * S(t), 0), arml=(-40 * S(t), -20, 0), armr=(36 * S(t), -14, 0), forel=(0, -40 * S(t), 0), forer=(0, -30 * S(t), 0), legl=(0, -10 * S(t), 0))
        if one:
            f["root"] = (-5, 0, 0, 0, 5 * k, 0)
        return f

    def fall(t):
        t = min(1, t * 10 / 9)
        q = t * t
        return dict(root=(0, -84 * q, 0, -16 * k * t, 5 * k if one else 0, -20.5 * k * q), chest=(8 * q, 0, 0), head=(16 * t, 20 * S(t), 0), jaw=(0, 34 * t, 0), arml=(-60 * t, -30 * S(t), 0), armr=(60 * t, -40 * S(t), 0), legl=(-9 * t, -24 * S(t), 0), legr=(9 * t, -14 * t, 0), shinr=(0, 26 * t, 0))

    def lying(t, sit=0.0):
        # on its back along the table, the feet towards +x. sit: 0 flat, 1 on its feet beside it
        a = max(0, min(1, sit * 2)); c = max(0, min(1, sit * 2 - 1))
        tw = 1 if t else 0
        return dict(root=(0, 0, 0, 0, 0, 0), hips=(0, -90 + 90 * c, 0, 0, 0, (-26 + 13.5) * k * (1 - c)), chest=(0, 74 * a * (1 - c) + 8 * c, 0), head=(0, 14 * a, 0), jaw=(0, 30 * a + 6 * tw, 0),
                    arml=(-4 - 3 * tw, -70 * a * S(c * .5 + .5) - 4 * tw, 0), armr=(4, -60 * a * S(c * .5 + .5), 0), forel=(0, -18 * tw - 20 * a, 0), forer=(0, -20 * a, 0),
                    legl=(-3, (-74 * a + 0) * (1 - c), 0), legr=(3, (-74 * a) * (1 - c) - 3 * tw, 0), shinl=(0, 78 * a * (1 - c), 0), shinr=(0, 78 * a * (1 - c), 0))
    m.anim("stand", 8, stand); m.anim("walk", 8, walk); m.anim("slam", 8, slam); m.anim("pain", 4, flinch); m.anim("fall", 10, fall)
    m.anim("swing", 8, swing); m.anim("stamp", 8, stamp)
    if not stage:
        m.anim("lie", 2, lambda t: lying(t)); m.anim("rise", 10, lambda t: lying(0, t * 10 / 9))
    m.show = [0, 10, 19, 36, 42, 48] + ([54, 58, 62] if not stage else [])


def made(stage):
    def build(m):
        m.fine = 1.0
        masterpiece(m, stage)
        moves(m, stage)
    build.__name__ = f"qdc_made{stage}"
    model(build)


for _s in range(5):
    made(_s)


# ---------------------------------------------------------------------------
# What comes off. Each lies on its side with its middle at the origin, and hasn't given up.
# ---------------------------------------------------------------------------
def bit(name, bones, pivot, turn, live, up=0.0):
    def build(m):
        masterpiece(m, 0)
        drop(m, lambda b: b in bones)
        n = P(*pivot)
        m.bones["root"] = (None, n)
        x, y, z = -n
        for i in range(8):
            t = i / 8
            f = live(t)
            f["root"] = (*turn, x, y, z + up * SCALE + .6 * abs(W(t)))
            m.frames.append((f"bit{i + 1}", f))
        # what it was torn from is wet at that end
        m.loop = .11
        m.show = [0]
    build.__name__ = name
    model(build)


bit("qdc_bit1", ARM["l"], (1, 17, 34), (0, 84, 0), lambda t: dict(forel=(0, -26 - 20 * abs(W(t)), 0), handl=(0, 30 * W(t, 2), 0)), 4)
bit("qdc_bit2", ("scalp",), (2, 0, 64), (150, 0, 0), lambda t: dict(), 3)
bit("qdc_bit3", ("jaw",), (4, 0, 54), (0, 0, 0), lambda t: dict(jaw=(0, 16 * abs(W(t, 2)), 0)), 2)
bit("qdc_bit4", ARM["r"], (1, -17, 34), (0, 84, 30), lambda t: dict(forer=(0, -30 - 16 * abs(W(t, 2)), 0), handr=(0, 26 * W(t), 0)), 4)
bit("qdc_bit6", ("vore",), (-8, 0, 50), (0, 60, 0), lambda t: dict(vore=(9 * W(t), 6 * W(t, 2), 0)), 5)
bit("qdc_bit5", LEG["l"], (0, 6.6, 13), (0, 86, 0), lambda t: dict(shinl=(0, 26 + 22 * W(t), 0)), 5)


@model
def qdc_madehead(m):
    masterpiece(m, 4)
    drop(m, lambda b: b in ("head", "brain"))
    n = P(2, 0, 60)
    m.bones["root"] = (None, n)
    x, y, z = -n
    m.anim("roll", 8, lambda t: dict(root=(0, 360 * t, 0, x, y, z + 5 * SCALE)))
    m.anim("rest", 2, lambda t: dict(root=(64, 0, 10 * t, x, y, z + 5 * SCALE)))
    m.show = [0, 8]


@model
def qdc_worktable(m):
    """Along y... no: along x, the way it lies. Straps for a big man, all of them burst in frame 1."""
    materials(m)
    m.mat("plate", "worn", ["#0d0b0a", "#2c2a2a", "#54524f", "#7d7a74", "#a19c92"], 431, fine_paint=filth(431, .8, .1))
    top = 13.5 * SCALE - 6 * SCALE - 24                    # under its back
    hx, hy = 40 * SCALE, 14 * SCALE
    m.box((-hx, -hy, top - 7), (hx, hy, top), "root", "plate")
    for y in (1, -1):
        m.box((-hx, y * hy - 3, top - 2), (hx, y * hy + 3, top + 5), "root", "iron")
    for x in (-.8, 0, .8):
        for y in (1, -1):
            m.box((x * hx - 6, y * hy * .72 - 6, -24), (x * hx + 6, y * hy * .72 + 6, top - 7), "root", "dark")
        m.box((x * hx - 4, -hy * .7, -10), (x * hx + 4, hy * .7, -4), "root", "iron")
    for i, x in enumerate((-22, -6, 12, 28)):
        m.bone(f"s{i}", "root", (x * SCALE, hy, top)); m.bone(f"q{i}", "root", (x * SCALE, -hy, top))
        for y, b in ((1, f"s{i}"), (-1, f"q{i}")):
            m.tube([(x * SCALE, y * hy, top + 2, 4), (x * SCALE, y * hy * .8, top + 34, 4), (x * SCALE, 0, top + 46, 4)], b, "hide", 6, flat=.35, up=(0, 1, 0))
    for y in (1, -1):                                      # leads, down to the floor
        m.tube([(-hx, y * 20, top, 2.4), (-hx - 16, y * 26, top - 4, 2.4), (-hx - 24, y * 36, -20, 2.4), (-hx - 50, y * 50, -22, 2.4)], "root", "dark", 7)
        m.tube([(-hx + 6, y * 30, top, 3), (-hx + 6, y * 30, top + 44, 3)], "root", "iron", 7); m.ball((-hx + 6, y * 30, top + 48), 7, "root", "arc", 6, 9)
        for k in range(4):
            m.tube([(-hx + 6, y * 30, top + 8 + k * 9, 6.4 - k * .6), (-hx + 6, y * 30, top + 12 + k * 9, 6.4 - k * .6)], "root", "copper", 9)
    m.anim("held", 1, lambda t: {})
    m.anim("burst", 1, lambda t: {**{f"s{i}": (-150, 0, 14 * i - 20) for i in range(4)}, **{f"q{i}": (150, 0, 20 - 12 * i) for i in range(4)}})


@model
def qdc_sawdisc(m):
    """What the butcher's saw throws, on edge along x."""
    m.mat("steel", "metal", ["#1c2026", "#59616c", "#9aa4b0", "#e0e8f0"], 461); m.mat("gore", "flesh", ["#1a0504", "#5a1410", "#8c2a22"], 462)
    n = 18
    pts = []
    for i in range(n):
        a = i * math.tau / n
        pts += [(18 * math.cos(a), 18 * math.sin(a)), (25 * math.cos(a + .06), 25 * math.sin(a + .06))]
    m.blade(pts, 2.4, "root", "steel", axis=1)
    m.ball((0, 0, 0), (7, 2.4, 7), "root", "gore", 5, 12, lumps=.15)


# ---------------------------------------------------------------------------
@model
def qdc_crake(m):
    """Doctor Crake. He hasn't slept since the storms began, and he cut his own hair."""
    m.mat("skinp", "flesh", ["#2a1712", "#66463a", "#9a7664", "#c09c88", "#d8baa6"], 441)
    m.mat("hands", "worn", ["#0a0808", "#1c1716", "#302826", "#463c38"], 442)          # rubber gloves, to the elbow
    m.mat("coat", "cloth", ["#3a3832", "#7c786c", "#aaa698", "#cfcbbd", "#e6e2d4"], 443, fine_paint=filth(443, .55, .35))
    m.mat("legs", "cloth", ["#0b0a0c", "#201e24", "#38343c", "#524c56"], 444); m.mat("boot", "worn", ["#070505", "#1c1410", "#33261e", "#4c3a2e"], 445)
    m.mat("hair", "bark", ["#6c6860", "#a8a498", "#d8d4c8", "#f4f0e6"], 446); m.mat("brass", "metal", ["#3a2408", "#7a5418", "#b98a34", "#e6c068"], 447)
    m.mat("glass", "plain", ["#1c5a3a", "#58c890", "#d0ffe4"], 448, glow=("#90ffc0", .3)); m.mat("apron", "bark", ["#0b0705", "#2a1a10", "#4a3020", "#6a4a32"], 449, fine_paint=filth(449, .9, 0))
    m.mat("iron", "metal", ["#0b0c0f", "#23262d", "#434852", "#717885"], 450); m.mat("strap", "worn", ["#0a0705", "#2b1b11", "#4a3222"], 451)
    person(m, "coat", "legs", .92, bare=False)
    head(m, 453, .95, 0, "#d8d4c8", .98, ["#2a1712", "#6c4c40", "#a07c6a", "#c6a28e", "#dec0ac"])
    rng = np.random.default_rng(7)
    for i in range(46):                                    # it stands straight out, and it smokes
        a = rng.uniform(.75, math.tau - .75)
        z = rng.uniform(-.1, .8)
        d = np.array((math.cos(a) * math.sqrt(1 - z * z), math.sin(a) * math.sqrt(1 - z * z), z))
        o = np.array((0, 0, 27.6)) + d * (3.8, 3.4, 4.2)
        l = rng.uniform(4, 7.4)
        m.tube([(*o, 1.1), (*(o + d * l * .5 + rng.normal(0, .5, 3)), .85), (*(o + d * l + rng.normal(0, 1.2, 3)), .08)], "head", "hair", 4)
    for y in (1, -1):                                      # goggles
        m.tube([(4.0, y * 1.75, 27.0, 1.65), (5.7, y * 1.95, 27.0, 1.5)], "head", "brass", 10); m.ball((5.6, y * 1.95, 27.0), (.55, 1.3, 1.3), "head", "glass", 5, 9)
        m.tube([(4.0, y * 3.2, 27, .5), (.5, y * 4.1, 27.4, .5), (-3.6, y * 2, 27.4, .5)], "head", "strap", 5)
    # the coat, open, and longer at the back
    for y in (1, -1):
        cloth(m, [(3.2, y * 1.4, 2), (2.8, y * 4.4, 2), (-.6, y * 5, 2)][::y], 18, "hips", "coat", 11 + y, 9, 6)
        m.tube([(4.6, y * 1.2, 5, .7), (4.8, y * 2.2, 13, .8), (2.6, y * 2.8, 20.4, .9), (-1.6, y * 1.8, 21.8, .8)], "chest", "coat", 6)
        m.tube([(1.0, y * 8.3, 6, 2.6), (1.5, y * 8.4, 1, 2.5)], "forel" if y > 0 else "forer", "hands", 9)
    cloth(m, [(-1, 5, 2), (-4, 0, 2), (-1, -5, 2)], 20, "hips", "coat", 15, 13, 7)
    cloth(m, [(4.1, 3.4, 14), (4.7, 0, 14.4), (4.1, -3.4, 14)], 12, "chest", "apron", 6, 9, 4); cloth(m, [(4.0, 3.8, 1.6), (4.4, 0, 1.6), (4.0, -3.8, 1.6)], 11, "hips", "apron", 8, 9, 4)
    m.tube([(3.8 * math.cos(a) + .1, 4.9 * math.sin(a), 1.8, .6) for a in np.linspace(0, math.tau, 15)], "chest", "strap", 5, smooth=False)
    for k in range(3):                                     # tools, and one of them isn't for joints
        m.tube([(4.6, -3 + k * 2.4, 2.6, .45), (5.0, -3 + k * 2.4, -2.2, .4)], "hips", "iron", 5)
    # a big spanner in the right hand
    m.tube([(1.8, -8.6, -9, .8), (2.2, -8.6, 8, .8)], "forer", "iron", 6)
    for a in (.7, -.7):
        m.tube([(2.2, -8.6, 7.4, 1.1), (2.2 + 2.6 * math.sin(a) * 1.1, -8.6, 10.4, 1.1), (2.2 + 1.6 * math.sin(a), -8.6, 13, .9)], "forer", "iron", 6, smooth=False)
    w = W
    m.anim("stand", 8, lambda t: dict(root=(0, 0, 0, 0, 0, .5 * abs(w(t, 2))), chest=(0, 12 + 3 * w(t, 2), 8 * w(t)), head=(8 * w(t, 3), -6, 30 * w(t)), arml=(-8, -36 + 10 * w(t, 2), 0), forel=(0, -96 + 12 * w(t, 4), 0), armr=(8, -34 + 10 * w(t, 2, .3), 0), forer=(0, -92 + 12 * w(t, 4, .5), 0)))
    m.anim("run", 8, lambda t: dict(root=(0, 0, 0, 0, 0, 2.2 * abs(w(t))), hips=(0, 0, 8 * w(t)), chest=(6 * w(t), 20, -10 * w(t)), head=(10 * w(t, 2), -16, 14 * w(t)), legl=(0, -56 * w(t), 0), legr=(0, 56 * w(t), 0), shinl=(0, max(0, 80 * w(t, 1, .28)), 0), shinr=(0, max(0, 80 * w(t, 1, .78)), 0),
                                    arml=(-30, -150 + 26 * w(t, 2), 0), armr=(30, -150 - 26 * w(t, 2), 0), forel=(0, -20, 20 * w(t, 2)), forer=(0, -20, 20 * w(t, 2))))
    m.anim("rave", 8, lambda t: dict(root=(0, 0, 0, 0, 0, 1.4 * abs(w(t, 2))), chest=(0, -16 + 5 * w(t, 2), 6 * w(t)), head=(0, -24 + 6 * w(t, 3), 8 * w(t)), arml=(-34, -164 + 10 * w(t, 2), 0), armr=(34, -164 - 10 * w(t, 2), 0), forel=(-10, -16 * abs(w(t, 2)), 0), forer=(10, -16 * abs(w(t, 2)), 0), legl=(-6, 0, 0), legr=(6, 0, 0)))
    m.anim("stun", 8, lambda t: dict(root=(9 * w(t), 5 * w(t, 1, .25), 0), chest=(8 * w(t, 1, .1), 16, 0), head=(26 * w(t, 1, .3), 10 + 14 * w(t, 1, .55), 0), arml=(-10 - 10 * w(t), 8, 0), armr=(10 - 10 * w(t), 8, 0), legl=(-9, 0, 0), legr=(9, 0, 0), shinl=(0, 8, 0), shinr=(0, 8, 0)))
    m.anim("cower", 8, lambda t: dict(root=(0, 0, 0, 0, 0, -7.5), hips=(0, 10, 0), chest=(2 * w(t, 4), 38, 0), head=(3 * w(t, 4), 14, 0), arml=(-24, -150, 30), armr=(24, -150, -30), forel=(0, -70, 40), forer=(0, -70, -40), legl=(-4, -84, 0), legr=(4, -70, 0), shinl=(0, 104, 0), shinr=(0, 100, 0)))
    m.show = [0, 10, 18, 26, 34]


if __name__ == "__main__":
    mm.main()
