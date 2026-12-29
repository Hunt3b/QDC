#!/usr/bin/env python3
"""The people of the towns: farmer, maid, monk, guard and elder. Everyone here
has had a hard few years, and it shows.

    python3 tools/make_folk.py               all of them, into qdc/progs
    python3 tools/make_folk.py -p out.png    and a picture

Frames: 0-7 standing, 8-15 walking, 16-23 talking with the hands.
"""
import math

import numpy as np

import make_models as mm
from bodies import BONE, OLD_BONE, cloth, hand, long_bone, near, skull, skull_paint
from make_horrors import filth
from make_models import model, person_anims
from mdl import hexc, rot

mm.MODELS.clear()
SKIN = ["#1e120c", "#4a2f20", "#785239", "#9c7354", "#b58f6e"]
LEATHER = ["#0b0705", "#22160e", "#3d291a", "#5b412b"]
WOOL = ["#0c0a08", "#272019", "#453a2d", "#645643"]
WOOD = ["#0c0805", "#271a10", "#45301e", "#64492f"]
IRON = ["#0a0a0b", "#232326", "#414246", "#66676b", "#8a8987"]


# ---------------------------------------------------------------------------
# Heads: a ball pushed and pulled into a face, and then painted to match
# ---------------------------------------------------------------------------
def head_shape(d, gaunt):
    k = np.ones(d.shape[:-1])
    for s in (1, -1):
        k -= .17 * near(d, (.90, s * .34, .06), .17)               # sockets
        k += .06 * near(d, (.86, s * .32, .26), .17)               # brow
        k += .07 * near(d, (.74, s * .58, -.12), .2)               # cheekbones
        k -= (.05 + .13 * gaunt) * near(d, (.62, s * .60, -.46), .24)
        k += .06 * near(d, (.30, s * .74, -.62), .24)              # corners of the jaw
        k -= .07 * near(d, (.35, s * .92, .1), .3)
    k += .10 * near(d, (.96, 0, .02), .10) + .27 * near(d, (.94, 0, -.17), .11)      # nose
    k -= .05 * near(d, (.90, 0, -.40), .09)
    k += .05 * near(d, (.84, 0, -.50), .12)                        # mouth
    k += .17 * near(d, (.66, 0, -.78), .22)                        # chin
    k -= .26 * near(d, (-.4, 0, -.95), .5)
    k += .07 * near(d, (-.9, 0, .2), .7)
    return k


def face_paint(seed, gaunt, beard=0.0, hair="#241a12"):
    """Shadow, dirt, stubble and two tired eyes."""
    def paint(rgb, g):
        r = np.random.default_rng(seed)
        n = rgb.shape[0]
        v, u = (np.mgrid[0:n, 0:n] + .5) / n
        a, b = math.pi * np.clip((v - .02) / .96, 0, 1), math.pi - math.tau * np.clip((u - .02) / .96, 0, 1)
        d = np.stack([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)], -1)
        dark = np.zeros((n, n))
        for s in (1, -1):
            dark = np.maximum(dark, .82 * near(d, (.90, s * .34, .05), .17))
            dark = np.maximum(dark, (.25 + .4 * gaunt) * near(d, (.62, s * .60, -.48), .2))
            dark = np.maximum(dark, .5 * near(d, (.94, s * .13, -.25), .05))
        dark = np.maximum(dark, .55 * np.clip((-d[..., 2] - .72) / .2, 0, 1))
        lines = np.zeros((n, n))
        front = d[..., 0] > .45
        for z in (.38, .46, .55):                                  # a lined forehead
            lines[front & (abs(d[..., 2] - z - .02 * np.sin(b * 9 + z * 40)) < .011)] = .4
        for s in (1, -1):                                          # from the nose to the mouth, and under the eyes
            lines[front & (abs(d[..., 1] * s - .20 - (-.22 - d[..., 2]) * .55) < .016) & (d[..., 2] < -.2) & (d[..., 2] > -.55)] = .5
            lines[front & (abs(d[..., 2] + .11 + .5 * (abs(d[..., 1]) - .33) ** 2) < .012) & (abs(d[..., 1] * s - .33) < .14)] = .4
        rgb *= (1 - np.maximum(dark, lines))[..., None]
        lips = front & (abs(d[..., 2] + .47) < .028) & (abs(d[..., 1]) < .23)
        rgb[lips] = rgb[lips] * .5 + hexc("#3c1a14") * .4
        rgb[front & (abs(d[..., 2] + .465) < .009) & (abs(d[..., 1]) < .24)] = hexc("#120706")
        for s in (1, -1):                                          # brows
            q = front & (abs(d[..., 2] - .235 - .05 * (abs(d[..., 1]) - .3)) < .032) & (abs(d[..., 1] * s - .33) < .17) & (r.random((n, n)) < .8)
            rgb[q] = hexc(hair) * .8
        red = (.22 * near(d, (.94, 0, -.2), .14) + .12 * near(d, (.74, .58, -.2), .2) + .12 * near(d, (.74, -.58, -.2), .2))[..., None]
        rgb[:] = rgb * (1 - red) + hexc("#7a3222") * red           # the cold
        jaw = np.clip((-d[..., 2] - .30) / .2, 0, 1) * np.clip((d[..., 0] + .1) / .3, 0, 1) * (1 - lips)
        fuzz = (r.random((n, n)) < jaw * (.3 + .6 * beard if beard else 0))
        rgb[fuzz] = rgb[fuzz] * .45 + hexc(hair) * .55
        for _ in range(9):                                         # soot, mud
            c = r.normal(0, 1, 3); c[0] = abs(c[0]); c /= np.linalg.norm(c)
            rgb *= (1 - .32 * near(d, c, r.uniform(.08, .22)) * (r.random((n, n)) < .8))[..., None]
    return paint


def head(m, seed, gaunt=.6, beard=0.0, hair="#241a12", size=1.0, skin=SKIN, at=(.6, 0, 26.6)):
    m.mat("face", "flesh", skin, seed, fine_paint=face_paint(seed, gaunt, beard, hair))
    m.mat("eyes", "plain", ["#4c4438", "#8a7f6c", "#a89c86"], seed + 1, fine_paint=pupils)
    at, lat, lon = np.array(at, float), 18, 26
    rows = []
    for j in range(lat + 1):
        a = math.pi * j / lat
        b = math.pi - math.tau * np.arange(lon) / lon
        d = np.stack([math.sin(a) * np.cos(b), math.sin(a) * np.sin(b), np.full(lon, math.cos(a))], -1)
        p = d * head_shape(d, gaunt)[:, None] * np.array((4.3, 3.45, 5.0)) * size
        p[:, 1] *= 1 - .24 * np.clip(-d[:, 2] - .1, 0, 1)
        rows.append(list(at + p))
    m._grid(rows, "head", "face", cap=(False, False))
    for y in (1, -1):
        m.ball(at + np.array((3.12, y * 1.36, .28)) * size, .68 * size, "head", "eyes", 5, 8)
        m.ball(at + np.array((-.2, y * 3.4, -.1)) * size, (.95 * size, .5 * size, 1.25 * size), "head", "face", 4, 6, turn=(0, 0, y * -20), uspan=(.1, .2))
    m.tube([(-.7, 0, 19.8, 1.75), (-.2, 0, 24.6, 1.6)], "head", "face", 8, uspan=(.05, .3), vspan=(.55, .7))


def pupils(rgb, g):
    n = rgb.shape[0]
    y, x = np.mgrid[0:n, 0:n] / n - .5
    d = np.hypot(x * 2, y * 1.0)
    rgb[d < .24] = hexc("#2c2014"); rgb[d < .13] = hexc("#050303")
    rgb[y < -.16] = hexc("#3a2418")                                # a heavy lid
    rgb[y > .24] = hexc("#5c2e24")


def locks(m, n, mat, seed, long=6, back=1.7, size=1.0):
    """Hair, in the state it is in. back: how far round the head it goes."""
    m.ball((-.7, 0, 27.7), (4.55 * size, 3.75 * size, 4.75 * size), "head", mat, 9, 14, lumps=.03, seed=seed)
    b, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (b, v, np.array([k for k in t if v[k].mean(0)[0] < 1.0 + .5 * (v[k].mean(0)[2] - 28)]), u, mt)
    r = np.random.default_rng(seed)
    for _ in range(n):
        a = math.pi + r.uniform(-back, back)
        l = long * r.uniform(.5, 1.2)
        x, y = 3.9 * math.cos(a) - .4, 3.6 * math.sin(a)
        m.tube([(x * .8, y * .8, 29.6, .9), (x * 1.08, y * 1.1, 27, .8), (x * 1.15 + r.normal(0, .3), y * 1.12, 27 - l * .6, .6), (x * 1.1, y * 1.05 + r.normal(0, .5), 27 - l, .08)], "head", mat, 4)


# ---------------------------------------------------------------------------
# From the neck down. Same joints as make_models.body()
# ---------------------------------------------------------------------------
def person(m, top, legs, bulk=1.0, sleeve=None, bare=True, robe=None, boots=True):
    b = bulk
    sleeve = sleeve or top
    m.bone("hips", "root", (0, 0, -1)); m.bone("chest", "hips", (0, 0, 4)); m.bone("head", "chest", (0, 0, 21))
    m.ball((-.2, 0, -.6), (3.7 * b, 4.9 * b, 3.6), "hips", legs, 7, 11)
    m.tube([(0, 0, -2.4, 4.8 * b), (-.2, 0, 2, 4.5 * b), (0, 0, 7, 5.0 * b), (.2, 0, 13, 6.1 * b), (-.2, 0, 17.4, 6.1 * b), (-.4, 0, 20, 4.2 * b), (-.4, 0, 21.8, 2.3)], "chest", top, 14, flat=.7, up=(1, 0, 0), cap=(False, True))
    for s, y in (("l", 1), ("r", -1)):
        m.bone("arm" + s, "chest", (0, y * 7.5 * b, 18)); m.bone("fore" + s, "arm" + s, (0, y * 9 * b, 9)); m.bone("leg" + s, "hips", (0, y * 3.4, -1)); m.bone("shin" + s, "leg" + s, (0, y * 3.6, -12))
        m.tube([(-.2, y * 6.0 * b, 19.4, 1.8), (.1, y * 7.7 * b, 17.2, 2.7 * b), (.4, y * 8.7 * b, 13, 2.5 * b), (0, y * 9 * b, 8.4, 2.1)], "arm" + s, sleeve, 9)
        m.ball((-.1, y * 6.9 * b, 17.8), (2.6 * b, 2.5 * b, 2.7), "arm" + s, sleeve, 6, 9)
        if bare:                                    # sleeves pushed up past the elbow
            m.tube([(0, y * 9 * b, 10, 2.5), (.1, y * 9 * b, 8.6, 2.7), (.2, y * 9 * b, 7.6, 2.2)], "fore" + s, sleeve, 9)
            m.tube([(.1, y * 9 * b, 9, 1.5), (.8, y * 9.2 * b, 5.4, 1.65), (1.5, y * 9.2 * b, 0, .95)], "fore" + s, "hands", 8)
        else:
            m.tube([(0, y * 9 * b, 9.6, 2.1), (.8, y * 9.2 * b, 5, 2.3), (1.5, y * 9.2 * b, .4, 2.7)], "fore" + s, sleeve, 9)
            m.tube([(1.0, y * 9.2 * b, 3, .9), (1.6, y * 9.2 * b, -.4, .9)], "fore" + s, "hands", 6)
        hand(m, (1.7, y * 9.2 * b, -1.2), "fore" + s, "hands", y, r=.46, curl=.9)
        m.tube([(-.1, y * 2.9, .4, 3.0), (.5, y * 3.6, -5, 2.9), (.1, y * 3.6, -12.6, 2.2)], "leg" + s, legs, 9)
        m.tube([(.2, y * 3.6, -11.2, 2.3), (-.5, y * 3.7, -15.4, 2.4), (-.2, y * 3.7, -19, 2.0)], "shin" + s, legs, 9)
        if boots:
            m.tube([(-.4, y * 3.7, -15.6, 2.7), (-.4, y * 3.7, -17, 2.5), (-.2, y * 3.7, -22, 1.9)], "shin" + s, "boot", 9)
            m.tube([(-2.0, y * 3.7, -22.4, 1.7), (1.6, y * 3.8, -22.0, 2.0), (4.6, y * 4.1, -22.9, 1.4), (5.6, y * 4.2, -23.1, .6)], "shin" + s, "boot", 8, flat=.75)
            for k in range(3):
                z = -16.6 - k * 1.9
                m.tube([(-.4 + 2.7 * math.cos(a), y * 3.7 + 2.6 * math.sin(a), z + .5 * math.sin(a + k), .3) for a in np.linspace(0, math.tau, 9)], "shin" + s, "strap", 3, smooth=False)
    if robe:                                        # heavy folds, and a hem that has been dragged through everything
        n, rows = 26, []
        for z, r in ((3, 4.7), (-1, 5.4), (-7, 6.4), (-14, 7.6), (-19, 8.4), (-22.8, 9.0)):
            f = (3 - z) / 26
            rows.append([(r * b * (1 + .11 * f * math.cos(7 * a + z * .05)) * math.cos(a) * .86, r * b * (1 + .11 * f * math.cos(7 * a + z * .05)) * math.sin(a), z + (r0[i] if z < -22 else 0)) for r0 in (np.random.default_rng(5).uniform(-.6, 2.4, n),) for i, a in enumerate(np.arange(n) * -math.tau / n)])
        m._grid(rows[::-1], "hips", robe, vspan=(.98, .02), cap=(False, False))
        m._grid([row[::-1] for row in rows[::-1]], "hips", robe, vspan=(.98, .5), cap=(False, False))


def belt(m, r=4.9, mat="strap", z=1.4, buckle="iron"):
    m.tube([(r * .74 * math.cos(a), r * math.sin(a), z + .4 * math.sin(a * 2), .85) for a in np.linspace(0, math.tau, 17)], "chest", mat, 5, smooth=False)
    m.box((r * .74 + .3, -1.2, z - 1.1), (r * .74 + 1.2, 1.2, z + 1.1), "chest", buckle)


def pouch(m, y, x=2.2, z=-1):
    m.ball((x, y, z), (1.5, 1.7, 1.9), "chest", "strap", 5, 8); m.tube([(x, y, z + 1.4, .7), (x, y, z + 2.6, 1.0)], "chest", "strap", 6)


def hood(m, mat, at=(-.6, 0, 27.4), r=(5.7, 5.1, 6.2), cut=2.2, peak=True):
    m.ball(at, r, "head", mat, 11, 17, lumps=.025, seed=3)
    b, v, t, u, mt = m.parts[-1]
    keep = [k for k in t if v[k].mean(0)[0] < cut + .28 * (v[k].mean(0)[2] - at[2]) - 1.6 * (abs(v[k].mean(0)[1]) < 1)]
    m.parts[-1] = (b, v, np.array(keep + [k[::-1] for k in keep]), u, mt)
    e = [(cut + .28 * z, y, at[2] + z, .85) for y, z in ((3.6, -4), (4.7, -.6), (3.9, 3.4), (1.8, 5.2), (-1.8, 5.2), (-3.9, 3.4), (-4.7, -.6), (-3.6, -4))]
    m.tube(e, "head", mat, 5)                      # the rolled edge of it
    m.tube([(-.6, 0, 19, 7.0), (-.6, 0, 21.4, 5.0), (-.4, 0, 23.4, 4.2)], "chest", mat, 13, flat=.8, up=(1, 0, 0), cap=(False, False))
    if peak:
        m.tube([(-4, 0, 31, 3), (-7, 0, 31.4, 1.8), (-9.6, 0, 29, .8), (-10.2, 0, 25, .15)], "head", mat, 8)


def common(m, seed, top, legs, skin=SKIN, blood=.12, mud=.8):
    m.fine = 1.0
    m.mat("hands", "flesh", skin, seed, fine_paint=filth(seed, .1, .7)); m.mat("top", "cloth", top, seed + 1, fine_paint=filth(seed + 1, blood, mud)); m.mat("legs", "cloth", legs, seed + 2, fine_paint=filth(seed + 2, blood, mud))
    m.mat("boot", "worn", LEATHER, seed + 3, fine_paint=filth(seed + 3, 0, .9)); m.mat("strap", "bark", LEATHER, seed + 4); m.mat("iron", "worn", IRON, seed + 5); m.mat("wood", "bark", WOOD, seed + 6)


# ---------------------------------------------------------------------------
@model
def qdc_farmer(m):
    common(m, 11, ["#0d0906", "#2e2114", "#523d25", "#70583a"], ["#0b0a0a", "#211e1d", "#393432", "#524b46"])
    m.mat("straw", "bark", ["#0d0a07", "#2c2418", "#50442e", "#6e6046"], 8, fine_paint=filth(8, .1, .5)); m.mat("hair", "bark", ["#080504", "#1c120b", "#352315", "#4c3522"], 9); m.mat("rust", "worn", ["#0c0705", "#2c1a10", "#4e3322", "#6e5440"], 10); m.mat("vest", "worn", ["#0a0705", "#231811", "#3e2d20", "#584430"], 12, fine_paint=filth(12, .2, .6))
    person(m, "top", "legs")
    head(m, 13, .75, .9, "#22160d")
    locks(m, 10, "hair", 4, 5)
    m.tube([(3.4, 0, 22.9, 1.9), (3.7, 0, 20.6, 1.6), (3.1, .3, 17.6, .2)], "head", "hair", 7, up=(1, 0, 0), flat=.6)
    # what the weather has left of a hat
    r = np.random.default_rng(2)
    n = 20
    brim = [[(.2 + R * (1 + .07 * w[i]) * math.cos(a), R * (1 + .07 * w[i]) * math.sin(a), z + dz * w[i] - dz * abs(math.sin(a)) * 1.6) for i, a in enumerate(-np.arange(n) * math.tau / n)] for w in (r.normal(0, 1, n),) for R, z, dz in ((9.2, 29.8, .5), (6.4, 30.7, .25), (4.5, 31, 0))]
    m._grid(brim, "head", "straw", cap=(False, False)); m._grid([q[::-1] for q in brim], "head", "straw", cap=(False, False))
    m.tube([(.2, 0, 30.8, 4.6), (.1, 0, 33, 4.3), (-.4, 0, 35, 3.2), (-.9, 0, 35.7, .4)], "head", "straw", 13)
    m.tube([(.2 + 4.75 * math.cos(a), 4.75 * math.sin(a), 31.4, .5) for a in np.linspace(0, math.tau, 15)], "head", "strap", 4, smooth=False)
    # a hide waistcoat, held shut with rope, and a tunic hanging out below it
    m.tube([(0, 0, 3, 5.2), (.1, 0, 8, 5.6), (.3, 0, 13, 6.6), (-.1, 0, 17.6, 6.5), (-.4, 0, 20, 4.8)], "chest", "vest", 14, flat=.73, up=(1, 0, 0), cap=(False, False))
    for k in range(4):
        m.tube([(4.6 + k * .12, -1.2, 6 + k * 3, .25), (4.9 + k * .12, 1.2, 7 + k * 3, .25)], "chest", "straw", 3)
    belt(m); pouch(m, 5.2, .8); pouch(m, -4.2, 2.4, -.6)
    cloth(m, [(3.2, 4.6, 1), (3.9, 0, 1), (3.2, -4.6, 1)], 9, "hips", "top", 3, 11, 4); cloth(m, [(-3.2, -4.6, 1), (-3.7, 0, 1), (-3.2, 4.6, 1)], 11, "hips", "top", 5, 11, 4)
    m.box((.6, 1.6, -13), (3.4, 5.6, -9.6), "legl", "vest", taper=.9)
    # a pitchfork, and somebody has used it for more than hay
    m.mat("tines", "worn", IRON, 14, fine_paint=filth(14, .8, 0))
    m.tube([(3, -9.4, -14, .75), (3.3, -9.2, 6, .85), (3, -9.2, 32, .7)], "forer", "wood", 6)
    m.tube([(3, -12.6, 33, .55), (3, -9.2, 31.6, .75), (3, -5.8, 33, .55)], "forer", "rust", 5)
    for y, l in ((-3.4, 42), (0, 43), (3.4, 38.6)):
        m.tube([(3, -9.2 + y, 32.6, .55), (3.6, -9.2 + y, 37, .5), (3.2, -9.2 + y, l, .08)], "forer", "tines", 5)
    person_anims(m, 5, hold=((6, 0, 0), (0, 0, 0)))


@model
def qdc_angler(m):
    common(m, 61, ["#0a0c0b", "#232d2a", "#3e4d47", "#596a61"], ["#0b0a0a", "#211e1d", "#393432", "#524b46"])
    m.mat("straw", "bark", ["#0d0a07", "#2c2418", "#50442e", "#6e6046"], 8, fine_paint=filth(8, .1, .5)); m.mat("hair", "bark", ["#080504", "#1c120b", "#352315", "#4c3522"], 9); m.mat("rust", "worn", ["#0c0705", "#2c1a10", "#4e3322", "#6e5440"], 10); m.mat("vest", "worn", ["#0a0705", "#231811", "#3e2d20", "#584430"], 12, fine_paint=filth(12, .2, .6))
    person(m, "top", "legs")
    head(m, 13, .75, .9, "#22160d")
    locks(m, 10, "hair", 4, 5)
    m.tube([(3.4, 0, 22.9, 1.9), (3.7, 0, 20.6, 1.6), (3.1, .3, 17.6, .2)], "head", "hair", 7, up=(1, 0, 0), flat=.6)
    # what the weather has left of a hat
    r = np.random.default_rng(2)
    n = 20
    brim = [[(.2 + R * (1 + .07 * w[i]) * math.cos(a), R * (1 + .07 * w[i]) * math.sin(a), z + dz * w[i] - dz * abs(math.sin(a)) * 1.6) for i, a in enumerate(-np.arange(n) * math.tau / n)] for w in (r.normal(0, 1, n),) for R, z, dz in ((9.2, 29.8, .5), (6.4, 30.7, .25), (4.5, 31, 0))]
    m._grid(brim, "head", "straw", cap=(False, False)); m._grid([q[::-1] for q in brim], "head", "straw", cap=(False, False))
    m.tube([(.2, 0, 30.8, 4.6), (.1, 0, 33, 4.3), (-.4, 0, 35, 3.2), (-.9, 0, 35.7, .4)], "head", "straw", 13)
    m.tube([(.2 + 4.75 * math.cos(a), 4.75 * math.sin(a), 31.4, .5) for a in np.linspace(0, math.tau, 15)], "head", "strap", 4, smooth=False)
    # a hide waistcoat, held shut with rope, and a tunic hanging out below it
    m.tube([(0, 0, 3, 5.2), (.1, 0, 8, 5.6), (.3, 0, 13, 6.6), (-.1, 0, 17.6, 6.5), (-.4, 0, 20, 4.8)], "chest", "vest", 14, flat=.73, up=(1, 0, 0), cap=(False, False))
    for k in range(4):
        m.tube([(4.6 + k * .12, -1.2, 6 + k * 3, .25), (4.9 + k * .12, 1.2, 7 + k * 3, .25)], "chest", "straw", 3)
    belt(m); pouch(m, 5.2, .8); pouch(m, -4.2, 2.4, -.6)
    cloth(m, [(3.2, 4.6, 1), (3.9, 0, 1), (3.2, -4.6, 1)], 9, "hips", "top", 3, 11, 4); cloth(m, [(-3.2, -4.6, 1), (-3.7, 0, 1), (-3.2, 4.6, 1)], 11, "hips", "top", 5, 11, 4)
    m.box((.6, 1.6, -13), (3.4, 5.6, -9.6), "legl", "vest", taper=.9)
    # a rod, held out over the water. It doesn't move: that is the whole of the skill
    m.tube([(-3, -9.2, -9, .8), (10, -8, -3, .8), (40, -5, 12, .6), (66, -3, 30, .3)], "root", "wood", 6)
    m.mat("line", "plain", ["#8a8c88", "#b8bab4"], 62)
    m.tube([(66, -3, 30, .22), (68, -3, -28, .22)], "root", "line", 3)
    m.mat("float", "plain", ["#7a1008", "#c02414", "#e04a30"], 63)
    m.ball((68, -3, -29.5), (3.4, 3.4, 4.4), "root", "float", 5, 7)
    person_anims(m, 9, hold=((8, -34, 0), (0, -46, 0)))


@model
def qdc_maid(m):
    common(m, 21, ["#0b0a0c", "#262227", "#433c41", "#5e5558"], ["#0c0a0a", "#221d1c", "#393130"])
    m.mat("skirt", "cloth", ["#0e0707", "#2f1b18", "#50332b", "#6b4b3e"], 22, fine_paint=filth(22, .15, .95)); m.mat("apron", "cloth", ["#1c1711", "#4b4233", "#776b55", "#968a72"], 23, fine_paint=filth(29, .75, .7)); m.mat("hair", "bark", ["#0a0503", "#28150b", "#482a17", "#644026"], 24); m.mat("scarf", "cloth", ["#100d0a", "#352d23", "#5b503f", "#776b57"], 26, fine_paint=filth(26, .1, .5)); m.mat("basket", "bark", ["#0d0905", "#33240f", "#5a4322", "#775c35"], 27)
    person(m, "top", "legs", .86, robe="skirt")
    head(m, 23, .55, 0, "#2a1a10", .93)
    locks(m, 7, "hair", 6, 8, 1.2, .96)
    # a kerchief, tied at the back of the neck
    m.ball((-.5, 0, 28.0), (4.9, 4.2, 4.9), "head", "scarf", 9, 15, lumps=.02, seed=5)
    b, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (b, v, np.array([k for k in t if v[k].mean(0)[2] > 27.4 + .55 * v[k].mean(0)[0]]), u, mt)
    m.tube([(-4.6, 0, 26, 1.3), (-6.4, .6, 23, 1.0), (-6, 1, 19.6, .15)], "head", "scarf", 6); m.tube([(-4.6, 0, 26, 1.2), (-6.2, -1.4, 23.8, .8), (-6.2, -1.6, 21, .1)], "head", "scarf", 6)
    # a shawl crossed over and tucked in, and an apron that will not wash clean
    for y in (1, -1):
        m.tube([(-2.6, y * 1.6, 20.4, 1.6), (-.4, y * 5.0, 19.6, 1.7), (2.6, y * 3.8, 15.6, 1.6), (4.2, y * -.6, 10, 1.1), (3.4, y * -3.2, 4, .6)], "chest", "scarf", 7, up=(1, 0, 0), flat=.7)
    cloth(m, [(-1.4, 5.6, 19), (-4.4, 2, 19.6), (-4.4, -2, 19.6), (-1.4, -5.6, 19)], 11, "chest", "scarf", 7, 11, 4)
    belt(m, 4.4, "scarf", 1.6, "hair")
    base = len(m.parts)
    m.tube([(4.3, 0, 1.5, 3.6), (5.4, 0, -8, 4.3), (7.2, 0, -19.4, 4.6)], "hips", "apron", 10, up=(1, 0, 0), flat=.22)
    cloth(m, [(7.6, -4.4, -18.4), (8.4, 0, -18.6), (7.6, 4.4, -18.4)], 3.4, "hips", "apron", 4, 9, 2)
    # a basket on her arm, with a cloth over whatever it is
    m.tube([(3, 9, -3.4, 3.6), (3, 9, -6, 3.9), (3, 9, -9.4, 2.8)], "forel", "basket", 11, cap=(False, True)); m.tube([(3 + 3.4 * math.cos(a), 9, -3.4 + 5 * math.sin(a), .4) for a in np.linspace(0, math.pi, 7)], "forel", "basket", 4)
    m.ball((3, 9, -3.4), (3.3, 3.3, 1.5), "forel", "apron", 6, 10, lumps=.1)
    person_anims(m, 4, robe=True)


@model
def qdc_monk(m):
    pale = ["#17110d", "#3f3128", "#69564a", "#8c7867", "#a59380"]
    common(m, 31, ["#080605", "#1e1610", "#35281d", "#4d3c2c"], ["#080605", "#1e1610", "#35281d"], pale, .08, .9)
    m.mat("rope", "bark", ["#15100a", "#40331f", "#6a583a", "#857252"], 34); m.mat("bone", "bone", OLD_BONE, 36); m.mat("skull", "bone", OLD_BONE, 37, fine_paint=skull_paint()); m.mat("book", "worn", LEATHER, 38); m.mat("page", "plain", ["#3a3020", "#6f6146", "#8c7d5e"], 39)
    person(m, "top", "top", 1.05, bare=False, robe="top", boots=False)
    for y in (1, -1):
        m.tube([(-1, y * 3.7, -22.6, 1.4), (3, y * 3.9, -22.8, 1.5), (7.6, y * 4.4, -23.4, .8)], "shin" + ("l" if y > 0 else "r"), "hands", 7, flat=.7)
        m.tube([(-1.8, y * 2.4, 20, 2.0), (-.6, y * 6.4, 19, 2.6), (.2, y * 8.4, 15.4, 2.6)], "chest", "top", 9)
    head(m, 33, 1.0, .25, "#2c241c", .95, pale, at=(.2, 0, 26.2))
    hood(m, "top", cut=2.6)
    cloth(m, [(-2, 7.4, 20), (-4.8, 3, 20.6), (-4.8, -3, 20.6), (-2, -7.4, 20)], 24, "chest", "top", 6, 13, 6)
    m.tube([(5.1 * .78 * math.cos(a) + .1, 5.1 * math.sin(a), 1.4 + .5 * math.sin(a * 2), .7) for a in np.linspace(0, math.tau, 17)], "chest", "rope", 5, smooth=False)
    m.tube([(4.2, -1.4, 1.2, .6), (5.4, -1.8, -6, .6), (6.4, -1.4, -13, .7), (6.6, -1.4, -15, .9)], "hips", "rope", 5); m.tube([(4.2, -.4, 1.2, .55), (5.4, .2, -5, .55), (6, .6, -10, .7)], "hips", "rope", 5)
    # an icon of nailed wood round the neck, and beads that used to be fingers
    m.box((5.0, -.75, 4), (6.1, .75, 13.4), "chest", "wood"); m.box((5.1, -3.0, 6.0), (6.2, 3.0, 7.4), "chest", "wood")
    for y, z in ((-2.4, 6.7), (2.4, 6.7), (0, 12), (0, 6.7)):
        m.tube([(6.0, y, z, .4), (6.9, y, z, .3)], "chest", "iron", 5)
    for y in (1, -1):
        m.tube([(5.0, y * .5, 13, .3), (4.4, y * 2.6, 17, .3), (.6, y * 4.8, 20.6, .3)], "chest", "rope", 4)
    for k in range(6):
        long_bone(m, (4.7 - k * .25, 1.4 + k * .8, 1.0 - abs(k - 2.5) * .1), (4.9 - k * .25, 1.6 + k * .8, -2.0 + (k % 2) * .6), .32, "hips", "bone", sides=4)
    skull(m, (3.0, -6.2, -3), (0, 10, -50), .55, "hips", "skull", "bone", jaw=None, lat=8, lon=11)
    m.box((1.6, 7.6, -3), (3.6, 12.2, 3.4), "forel", "book"); m.box((1.9, 7.9, -2.7), (3.9, 11.9, 3.1), "forel", "page")
    person_anims(m, 9, robe=True)


def brother(m, seed, wool, old, stout=1.0):
    """One of the ones on the Clints: washed, for a start."""
    pale = ["#2a1a13", "#5c4033", "#8c6a56", "#b08d76", "#caa990"]
    common(m, seed, wool, wool[:3], pale, .0, .25)
    m.mat("rope", "bark", ["#2a2114", "#62512f", "#948058", "#b8a67c"], seed + 3); m.mat("wood", "wood", ["#160d07", "#382414", "#5c3f24", "#7e5c38"], seed + 4)
    person(m, "top", "top", 1.05 * stout, bare=False, robe="top", boots=False)
    for y in (1, -1):
        m.tube([(-1, y * 3.7, -22.6, 1.4), (3, y * 3.9, -22.8, 1.5), (7.6, y * 4.4, -23.4, .8)], "shin" + ("l" if y > 0 else "r"), "hands", 7, flat=.7)
        m.tube([(-1.8, y * 2.4, 20, 2.0), (-.6, y * 6.4, 19, 2.6), (.2, y * 8.4, 15.4, 2.6)], "chest", "top", 9)
    head(m, seed + 2, .3, old, "#8c8478" if old > .6 else "#4a3422", .97, pale, at=(.2, 0, 26.2))
    if old < .9:
        hood(m, "top", cut=2.6)
    cloth(m, [(-2, 7.4, 20), (-4.8, 3, 20.6), (-4.8, -3, 20.6), (-2, -7.4, 20)], 13, "chest", "top", 6, 13, 6)
    m.tube([(5.1 * .78 * stout * math.cos(a) + .1, 5.1 * stout * math.sin(a), 1.4 + .5 * math.sin(a * 2), .7) for a in np.linspace(0, math.tau, 17)], "chest", "rope", 5, smooth=False)
    m.tube([(4.2, -1.4, 1.2, .6), (5.4, -1.8, -6, .6), (6.4, -1.4, -13, .7), (6.6, -1.4, -15, .9)], "hips", "rope", 5)
    for y in (1, -1):
        m.tube([(5.0, y * .5, 10, .3), (4.4, y * 2.6, 17, .3), (.6, y * 4.8, 20.6, .3)], "chest", "rope", 4)
    m.box((4.8, -1.3, 6.6), (6.1, 1.3, 10.4), "chest", "wood")          # a wooden clapper: they don't use bells
    person_anims(m, 9, robe=True)


@model
def qdc_brother(m):
    brother(m, 231, ["#1c1710", "#4c4130", "#7c6d53", "#a49474"], .3)


@model
def qdc_prior(m):
    brother(m, 241, ["#2c2820", "#6e6552", "#a29880", "#c8bfa6"], .95, .97)


@model
def qdc_guard(m):
    common(m, 41, ["#090909", "#1f1e1f", "#393738", "#565252"], ["#0c0706", "#2a1713", "#472a22", "#5f3e32"], blood=.3)
    m.mat("mail", "scales", ["#070708", "#1d1d20", "#3a3a3e", "#5e5d5e"], 42, fine_paint=filth(42, .2, .5)); m.mat("tabard", "cloth", ["#0c0504", "#2a0f0c", "#481c16", "#613026"], 44, fine_paint=filth(44, .5, .9)); m.mat("hair", "bark", ["#080504", "#1c120b", "#352315"], 45); m.mat("rust", "worn", ["#0c0705", "#2c1a10", "#4e3322", "#6e5440"], 46); m.mat("board", "bark", ["#0c0705", "#2b1812", "#4b2c22", "#664636"], 47, fine_paint=filth(47, .5, .5))
    person(m, "mail", "legs", 1.1, sleeve="mail", bare=False)
    head(m, 43, .65, .8, "#1c120b")
    # a kettle hat with a dent in it, and mail under that
    m.ball((-.4, 0, 27), (5.0, 4.5, 5.4), "head", "mail", 9, 15)
    b, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (b, v, np.array([k for k in t if v[k].mean(0)[0] < 1.6]), u, mt)
    m.tube([(-.5, 0, 18.6, 7.4), (-.5, 0, 21, 5.6), (-.4, 0, 24, 4.4)], "chest", "mail", 14, flat=.82, up=(1, 0, 0), cap=(False, False))
    m.tube([(.2, 0, 29.4, 5.2), (.1, 0, 32, 4.9), (-.2, 0, 34.4, 3.4), (-.4, 0, 35.8, .3)], "head", "iron", 15, cap=(False, False))
    n = 22
    brim = [[(.2 + R * math.cos(a), R * .95 * math.sin(a), z + (.8 if i == 4 else 0)) for i, a in enumerate(-np.arange(n) * math.tau / n)] for R, z in ((7.9, 28.2), (6.6, 29.2), (5.1, 29.9))]
    m._grid(brim, "head", "iron", cap=(False, False)); m._grid([q[::-1] for q in brim], "head", "rust", cap=(False, False))
    m.tube([(-5.2, 0, 30.2, .35), (0, 0, 36.2, .55), (5.4, 0, 30.2, .35)], "head", "rust", 5)
    for i in range(9):
        a = i * math.tau / 9
        m.ball((.2 + 5.3 * math.cos(a), 5.2 * math.sin(a), 30.6), .42, "head", "rust", 3, 5)
    # the town's colours, or what the damp has left of them
    m.tube([(0, 0, 1, 5.7), (.1, 0, 7, 6.0), (.3, 0, 13, 7.1), (0, 0, 17.4, 6.9), (-.4, 0, 19.6, 5.2)], "chest", "tabard", 15, flat=.74, up=(1, 0, 0), cap=(False, False))
    cloth(m, [(3.6, 4.8, 1.6), (4.4, 0, 1.6), (3.6, -4.8, 1.6)], 15, "hips", "tabard", 8, 13, 5); cloth(m, [(-3.6, -4.8, 1.6), (-4.2, 0, 1.6), (-3.6, 4.8, 1.6)], 17, "hips", "tabard", 9, 13, 5)
    m.tube([(5.0, 5.6, 15, .7), (5.6, 0, 9, .7), (4.2, -4.4, 3, .7)], "chest", "strap", 5); m.tube([(-4.4, 5.4, 16, .7), (-5.0, 0, 10, .7), (-4.0, -4.4, 3, .7)], "chest", "strap", 5)
    belt(m, 5.6); pouch(m, 5.6, 1)
    for s, y in (("l", 1), ("r", -1)):
        for k in range(3):                                 # plates on the shoulder, one over the next
            m.ball((0, y * (8.6 + k * .9), 18.6 - k * 1.9), (4.0 - k * .3, 3.1, 2.5), "arm" + s, "iron" if k != 1 else "rust", 6, 10, turn=(y * -18, 0, 0), lumps=.02, seed=k)
        m.tube([(.6, y * 10.1, 6.8, 2.9), (1.4, y * 10.1, 1.4, 2.4)], "fore" + s, "iron", 9, cap=(False, False))
        m.tube([(1.6, y * 3.7, -12.6, 2.3), (1.0, y * 3.7, -16, 2.7), (1.0, y * 3.7, -21, 1.9)], "shin" + s, "iron", 8); m.ball((2.0, y * 3.6, -11.8), (1.6, 2.2, 2.2), "shin" + s, "rust", 5, 8)
    m.mat("tip", "worn", IRON, 48, fine_paint=filth(48, .7, 0))
    m.tube([(3, -10.5, -24, .8), (3.4, -10.5, 8, .9), (3, -10.5, 40, .75)], "root", "wood", 6)
    m.tube([(3, -10.5, 36.6, 1.2), (3, -10.5, 40.6, 1.3)], "root", "rust", 7)
    for o in ([(3, 40), (.9, 43.4), (3, 54), (5.1, 43.4)], [(3.6, 37.4), (3.6, 41.4), (8.6, 42.6), (7.4, 39.4), (9, 36)], [(2.4, 38), (2.4, 40.6), (-2.6, 38.4)]):
        m.blade(o, .7, "root", "tip", axis=1)
        b, v, t, u, mt = m.parts[-1]
        m.parts[-1] = (b, v + np.array([0, -10.5, 0]), t, u, mt)
    # a round shield of planks that has stopped several things
    m.ball((3.4, 12.6, 4), (7.4, 1.2, 7.4), "forel", "board", 7, 15); m.tube([(3.4 + 7.3 * math.cos(a), 12.6, 4 + 7.3 * math.sin(a), .75) for a in np.linspace(0, math.tau, 19)], "forel", "rust", 5, smooth=False); m.ball((3.4, 13.6, 4), (2.3, 1.7, 2.3), "forel", "iron", 6, 9)
    for a, l in ((.6, 5), (2.4, 4.4), (4.2, 5.6)):
        m.tube([(3.4 + 1.5 * math.cos(a), 13.8, 4 + 1.5 * math.sin(a), .35), (3.4 + l * math.cos(a + .3), 13.4, 4 + l * math.sin(a + .3), .15)], "forel", "legs", 4)
    m.tube([(6.8, 13.4, 7, .3), (9.6, 18.4, 9.6, .3)], "forel", "wood", 5)                   # an arrow, not worth pulling out
    person_anims(m, 0, hold=((3, -22, 0), (0, -28, 0)))


@model
def qdc_elder(m):
    old = ["#1c140f", "#46362a", "#735d4b", "#957d68", "#ad9884"]
    common(m, 51, ["#080a09", "#1f2420", "#383e36", "#51564a"], ["#0b0a0a", "#211e1d", "#393432"], old, .08, .9)
    m.mat("hair", "bark", ["#24211d", "#5a554b", "#8a8475", "#aaa493"], 53, fine_paint=filth(53, 0, .3)); m.mat("fur", "bark", ["#080606", "#1f1915", "#393029", "#544a3e"], 54); m.mat("bone", "bone", OLD_BONE, 55); m.mat("skull", "bone", OLD_BONE, 56, fine_paint=skull_paint()); m.mat("rope", "cloth", ["#120d08", "#33281a", "#574630"], 57); m.mat("sash", "cloth", ["#120706", "#371814", "#5a2f27"], 58, fine_paint=filth(58, 0, .6))
    person(m, "top", "legs", .92, bare=False, robe="top")
    head(m, 53, .95, .3, "#837c6e", .96, old)
    locks(m, 15, "hair", 8, 11, 1.5)
    b, v, t, u, mt = next(p for p in m.parts if p[4] == "hair")                             # none left on top
    i = next(i for i, p in enumerate(m.parts) if p[4] == "hair")
    m.parts[i] = (b, v, np.array([k for k in t if v[k].mean(0)[2] < 30.4]), u, mt)
    r = np.random.default_rng(12)
    for k in range(13):                                     # a beard in ropes, down to the belt
        y = (k - 6) * .52
        l = 13 - abs(k - 6) * 1.1 + r.uniform(-1.5, 1.5)
        m.tube([(3.4 - abs(y) * .5, y, 23.6 + abs(y) * .5, .95), (4.9 - abs(y) * .4, y * 1.0, 20.4, 1.0), (5.0, y * .9 + r.normal(0, .3), 20 - l * .5, .8), (4.6, y * .6 + r.normal(0, .4), 21 - l, .1)], "head", "hair", 5)
    for y in (1, -1):
        m.tube([(4.4, y * .3, 24.6, .5), (4.4, y * 1.6, 24.0, .6), (3.8, y * 2.4, 21.6, .1)], "head", "hair", 5)
    # a wolf's hide across the shoulders
    m.tube([(-.6, 0, 15.4, 8.0), (-.8, 0, 18.4, 7.8), (-.8, 0, 21, 5.4), (-.9, 0, 22.4, 3.8)], "chest", "fur", 14, flat=.76, up=(1, 0, 0), cap=(False, False))
    for i in range(34):
        a, z = r.uniform(0, math.tau), r.uniform(15.4, 21)
        R = 7.9 if z < 19 else 6.2
        p = np.array((R * .78 * math.cos(a) - .8, R * math.sin(a), z))
        m.tube([(*p, .8), (*(p + (.9 * math.cos(a), .9 * math.sin(a), -2.6)), .08)], "chest", "fur", 3, smooth=False)
    cloth(m, [(-2, 7, 18), (-6.4, 3, 18.6), (-6.4, -3, 18.6), (-2, -7, 18)], 27, "chest", "fur", 6, 13, 6)
    m.tube([(4.6 * .78 * math.cos(a), 4.6 * math.sin(a), 1.6 + .4 * math.sin(a * 2), 1.1) for a in np.linspace(0, math.tau, 17)], "chest", "sash", 6, smooth=False)
    cloth(m, [(4.2, 1.0, 1.6), (4.4, 2.6, 1.6), (3.8, 4.0, 1.6)], 15, "hips", "sash", 5, 6, 5); pouch(m, -4.6, 1.4, -1.6)
    # a staff grown crooked, with a skull tied on and things that click
    m.tube([(5, -10, -24, .85), (5.6, -9.6, -6, 1.0), (4.6, -9.4, 12, .95), (5.6, -9.2, 24, 1.2), (3.6, -9.2, 31, 1.5), (6.4, -8.6, 36, 1.0), (4.6, -8.2, 41, .15)], "root", "wood", 7)
    for a, l in ((.4, 7), (2.3, 6), (4.4, 8)):
        m.tube([(4, -9.2, 30, 1.0), (4 + 3 * math.cos(a), -9.2 + 3 * math.sin(a), 33, .7), (4 + 4 * math.cos(a), -9.2 + 4 * math.sin(a), 30 + l, .08)], "root", "wood", 5)
    skull(m, (8.0, -9.2, 27.6), (0, 8, 0), .62, "root", "skull", "bone", jaw=None, lat=8, lon=12); m.tube([(5.8, -9.2, 26, .5), (7.4, -9.2, 25.6, .4)], "root", "rope", 4)
    for k, (y, l) in enumerate(((-12, 6), (-6.8, 8), (-10.4, 9))):
        m.tube([(4.6, (y - 9.2) / 2, 30, .3), (5, y, 29 - l * .5, .3)], "root", "rope", 3); long_bone(m, (5, y, 29 - l * .5), (5.2, y, 26 - l), .36, "root", "bone", sides=4)
    person_anims(m, 20, hold=((4, -14, 0), (0, -62, 0)), robe=True)


# ---------------------------------------------------------------------------
# Skarhold: people who get their coats from things that were wearing them
# ---------------------------------------------------------------------------
def furs(m, r, seed, z=15.4):
    """A hide round the shoulders, with the hair still on."""
    m.tube([(-.6, 0, z, 8.4), (-.8, 0, z + 3, 8.3), (-.8, 0, z + 5.8, 5.9), (-.9, 0, z + 7.2, 4.0)], "chest", "fur", 14, flat=.78, up=(1, 0, 0), cap=(False, False))
    for i in range(46):
        a, h = r.uniform(0, math.tau), r.uniform(z, z + 6)
        R = 8.3 if h < z + 3.6 else 6.6
        q = np.array((R * .78 * math.cos(a) - .8, R * math.sin(a), h))
        m.tube([(*q, .95), (*(q + (1.1 * math.cos(a), 1.1 * math.sin(a), -3.0)), .08)], "chest", "fur", 3, smooth=False)


def braid(m, pts, w=1.0, bone="head", mat="hair", ring="gold"):
    """A plait: beads of hair, and a metal ring at the end of it."""
    pts = np.array(pts, float)
    n = 7
    for k in range(n):
        t = k / (n - 1) * (len(pts) - 1)
        i = min(int(t), len(pts) - 2)
        q = pts[i] + (pts[i + 1] - pts[i]) * (t - i)
        m.ball(q + np.array((0, .3 * (-1) ** k * w, 0)), (1.0 * w, 1.05 * w, 1.35 * w), "head" if bone == "head" else bone, mat, 5, 7)
    m.ball(pts[-1] - np.array((0, 0, .9)), (.8 * w, .8 * w, .7 * w), bone, ring, 4, 7)
    m.tube([(*(pts[-1] - (0, 0, 1.4)), .6 * w), (*(pts[-1] - (0, 0, 3.4)), .1)], bone, mat, 5)


def northern(m, seed, top, legs, hair, blood=.2):
    common(m, seed, top, legs, blood=blood, mud=.6)
    m.mat("hair", "bark", hair, seed + 7); m.mat("fur", "bark", ["#0e0c0b", "#312a25", "#5c5148", "#8b8074"], seed + 8, fine_paint=filth(seed + 8, .1, .4))
    m.mat("gold", "worn", ["#150d05", "#4a2f10", "#8a6124", "#c39a4c"], seed + 9); m.mat("bone", "bone", OLD_BONE, seed + 10); m.mat("mail", "scales", ["#070708", "#1d1d20", "#3a3a3e", "#5e5d5e"], seed + 11, fine_paint=filth(seed + 11, .2, .4))


def bearded_axe(m, at, bone, long=30, turn=0):
    """A long handle, and a blade that hangs down from it like a beard."""
    x, y, z = at
    m.tube([(x, y, z, .75), (x + .3, y, z + long * .5, .8), (x, y, z + long, .75)], bone, "wood", 6)
    for o in ([(x - 1.4, z + long - 4.6), (x - 1.4, z + long - .6), (x + 5.6, z + long + 2.4), (x + 7.0, z + long - 3.4), (x + 5.8, z + long - 9.6), (x + 3.4, z + long - 4.8)],):
        m.blade(o, 1.0, bone, "edge", axis=1)
        b, v, t, u, mt = m.parts[-1]
        m.parts[-1] = (b, v + np.array([0, y, 0]), t, u, mt)


@model
def qdc_viking(m):
    northern(m, 61, ["#0b0b0c", "#23262a", "#414850", "#5f6870"], ["#0c0906", "#2a2015", "#4a3a28", "#655139"], ["#120806", "#3e1c0e", "#6e3617", "#8f5526"])
    m.mat("edge", "worn", IRON, 74, fine_paint=filth(74, .4, 0)); m.mat("board", "bark", ["#0b0708", "#2c1514", "#54221e", "#743a30"], 75, fine_paint=filth(75, .2, .4))
    r = np.random.default_rng(61)
    person(m, "top", "legs", 1.12)
    head(m, 63, .5, 1, "#6e3617")
    locks(m, 9, "hair", 7, 7)
    for k in range(9):                                      # the beard, and two plaits in it
        y = (k - 4) * .62
        m.tube([(3.3 - abs(y) * .4, y, 23.8 + abs(y) * .5, 1.1), (4.9 - abs(y) * .4, y * 1.05, 20.6, 1.1), (4.7, y * .9, 16.6 + abs(y) * .8, .1)], "head", "hair", 5)
    for s in (1, -1):
        braid(m, [(4.6, s * 1.5, 20.4), (5.6, s * 1.8, 16.6), (5.4, s * 1.8, 13.0)], .75)
    # an iron cap with a nose-piece, riveted by somebody in a hurry
    m.tube([(.1, 0, 28.6, 4.9), (0, 0, 31.6, 4.5), (-.3, 0, 34, 2.7), (-.4, 0, 35.2, .4)], "head", "iron", 14, cap=(False, True))
    m.tube([(.1 + 4.95 * math.cos(a), 4.9 * math.sin(a), 28.8, .6) for a in np.linspace(0, math.tau, 17)], "head", "gold", 5, smooth=False)
    m.box((4.6, -.55, 25.4), (5.5, .55, 30), "head", "iron"); m.tube([(4.9, 0, 29, .5), (0, 0, 35, .55), (-5, 0, 29, .5)], "head", "gold", 5)
    furs(m, r, 62)
    m.tube([(0, 0, 1.6, 5.8), (.2, 0, 7, 5.9), (.4, 0, 12, 6.9), (0, 0, 16.4, 6.8)], "chest", "mail", 15, flat=.74, up=(1, 0, 0), cap=(False, False))
    cloth(m, [(3.6, 4.8, 1.8), (4.4, 0, 1.8), (3.6, -4.8, 1.8)], 11, "hips", "mail", 8, 13, 4); cloth(m, [(-3.6, -4.8, 1.8), (-4.2, 0, 1.8), (-3.6, 4.8, 1.8)], 12, "hips", "mail", 9, 13, 4)
    belt(m, 5.8, buckle="gold"); pouch(m, 5.6, 1)
    for s, y in (("l", 1), ("r", -1)):                       # wrapped from the knee down, and an arm ring each
        for k in range(5):
            z = -12.6 - k * 1.8
            m.tube([(-.1 + 2.7 * math.cos(a), y * 3.65 + 2.6 * math.sin(a), z + .7 * math.sin(a + k), .42) for a in np.linspace(0, math.tau, 9)], "shin" + s, "fur", 4, smooth=False)
        m.tube([(.4 + 1.9 * math.cos(a), y * 10.3 + 1.9 * math.sin(a), 5.4, .42) for a in np.linspace(0, math.tau, 11)], "fore" + s, "gold", 5, smooth=False)
    bearded_axe(m, (3.2, -10.6, -22), "root", 48)
    m.ball((3.6, 13.0, 3), (8.6, 1.1, 8.6), "forel", "board", 7, 17); m.tube([(3.6 + 8.5 * math.cos(a), 13.0, 3 + 8.5 * math.sin(a), .7) for a in np.linspace(0, math.tau, 21)], "forel", "iron", 5, smooth=False); m.ball((3.6, 14.0, 3), (2.6, 1.9, 2.6), "forel", "gold", 6, 10)
    for k in range(8):
        a = k * math.tau / 8
        m.tube([(3.6 + 2.8 * math.cos(a), 14.0, 3 + 2.8 * math.sin(a), .4), (3.6 + 7.6 * math.cos(a + .5), 13.7, 3 + 7.6 * math.sin(a + .5), .3)], "forel", "gold", 4)
    person_anims(m, 3, hold=((3, -22, 0), (0, -28, 0)))


@model
def qdc_jarl(m):
    northern(m, 81, ["#0a0b10", "#1c2434", "#34425c", "#50617c"], ["#0b0a0a", "#241f1b", "#403731"], ["#1c1812", "#5c4e38", "#94815c", "#bfac82"])
    m.mat("edge", "worn", IRON, 94, fine_paint=filth(94, .2, 0)); m.mat("hem", "cloth", ["#120b05", "#4a3012", "#80591f", "#a77b35"], 95)
    r = np.random.default_rng(81)
    person(m, "top", "legs", .96, robe="top")
    head(m, 83, .55, 0, "#94815c", .96)
    locks(m, 12, "hair", 5, 9, 1.6, .98)
    for s in (1, -1):                                       # two plaits, down to the belt
        braid(m, [(1.6, s * 4.0, 25.6), (4.6, s * 4.8, 19.6), (5.8, s * 4.0, 12.4), (5.6, s * 3.6, 6.4)], .95)
    m.tube([(.2 + 4.75 * math.cos(a), 4.2 * math.sin(a), 29.6 + .5 * math.cos(a), .55) for a in np.linspace(0, math.tau, 17)], "head", "gold", 5, smooth=False)
    m.ball((4.95, 0, 30.2), (.6, .8, .9), "head", "bone", 5, 7)
    for s in (1, -1):                                       # the ring in front: two beasts, biting each other's tails
        m.tube([(.6, s * 5.2, 20.8, .7), (4.6, s * 3.8, 18.6, .8), (6.0, s * .8, 17.6, .95)], "chest", "gold", 6)
        m.ball((-.2, s * 7.4, 19.0), (1.5, 1.7, 1.5), "chest", "gold", 5, 9)
    furs(m, r, 82, 14.8)
    cloth(m, [(-2.6, 8.4, 19), (-7.0, 3.4, 19.6), (-7.0, -3.4, 19.6), (-2.6, -8.4, 19)], 40, "chest", "fur", 6, 15, 7)
    belt(m, 4.8, buckle="gold")
    m.tube([(6.2, 0, 1, 2.0), (7.4, 0, -8, 2.3), (8.6, 0, -20, 2.6)], "hips", "hem", 8, up=(1, 0, 0), flat=.2)
    m.tube([(9.2 * .9 * math.cos(a), 9.2 * math.sin(a), -21.4, .7) for a in np.linspace(0, math.tau, 27)], "hips", "hem", 4, smooth=False)
    skull(m, (4.2, -5.4, -3), (0, 10, -40), .5, "hips", "bone", "bone", jaw=None, lat=8, lon=11)
    for s, y in (("l", 1), ("r", -1)):
        for k in range(2):
            m.tube([(.6 + 2.2 * math.cos(a), y * 8.8 + 2.2 * math.sin(a), 5.6 - k * 1.5, .45) for a in np.linspace(0, math.tau, 11)], "fore" + s, "gold", 5, smooth=False)
    bearded_axe(m, (3.6, -9.6, -22), "root", 52)
    person_anims(m, 12, hold=((3, -16, 0), (0, -34, 0)), robe=True)


@model
def qdc_joan(m):
    """The smith of Emberley. She has been hitting the same thing for a fortnight."""
    common(m, 101, ["#0c0a08", "#2b241d", "#4c4136", "#6a5d4e"], ["#0a0a0a", "#201e1d", "#37332f"], blood=0, mud=1)
    m.mat("hair", "bark", ["#070504", "#1b130d", "#33241a"], 108); m.mat("hide", "worn", ["#0a0605", "#28170e", "#4a2e1c", "#694630"], 109, fine_paint=filth(109, .1, .9)); m.mat("hot", "plain", ["#7a2408", "#d8601a", "#ffc060"], 110)
    person(m, "top", "legs", 1.0)
    head(m, 103, .45, 0, "#1b130d", .95)
    locks(m, 6, "hair", 9, 3, 1.4, .97)
    m.ball((-4.6, 0, 29), (2.2, 2.2, 2.2), "head", "hair", 7, 9, lumps=.1); m.tube([(.0 + 4.6 * math.cos(a), 4.0 * math.sin(a), 29.6, .7) for a in np.linspace(0, math.tau, 15)], "head", "strap", 5, smooth=False)
    m.tube([(4.6, 0, 16.4, 4.2), (5.2, 0, 8, 4.4), (4.9, 0, 1, 4.6)], "chest", "hide", 11, up=(1, 0, 0), flat=.24)      # an apron that would stop an arrow
    cloth(m, [(4.6, 4.6, 1.6), (5.4, 0, 1.6), (4.6, -4.6, 1.6)], 17, "hips", "hide", 8, 11, 3)
    for y in (1, -1):
        m.tube([(4.6, y * 3.4, 16, .7), (.4, y * 4.6, 20.8, .7), (-4.4, y * 1.6, 16, .7)], "chest", "strap", 5)
        m.tube([(.9, y * 9.0, 5.6, 2.3), (1.4, y * 9.2, 1.2, 2.7)], "fore" + ("l" if y > 0 else "r"), "hide", 9, cap=(False, False))
    belt(m, 5.2); pouch(m, 4.8, 1.4)
    m.tube([(2.4, -9.6, -3, .7), (3.6, -9.6, 12, .75)], "forer", "wood", 6)
    b = len(m.parts)
    m.box((.6, -11.6, 10.6), (6.8, -7.6, 14.6), "forer", "iron")
    m.tube([(1.6, 8.6, -1, .6), (7.6, 8.2, -2.4, .6)], "forel", "iron", 5); m.tube([(1.6, 9.8, -1, .6), (7.6, 9.4, -2.4, .6)], "forel", "iron", 5)
    m.box((7.0, 7.6, -3.4), (13.6, 10.0, -1.4), "forel", "hot", taper=.8)
    person_anims(m, 7, hold=((6, 0, 0), (-20, 0, 0)))


# Where an archer's hands are, worked out backwards from where they ought to be
def reach(side, to, grip=None, pole=(0, 0, -1), bulk=1.0):
    """Turns for one arm (upper, fore), so that the hand is at `to`, in the chest's own space.
    grip: which way the fore arm's front should face, for what is held in the hand. bulk: person()'s."""
    a, e, h = (np.array(v, float) for v in ((0, side * 7.5 * bulk, 18), (0, side * 9 * bulk, 9), (1.7, side * 9.2 * bulk, -1.2)))
    to = np.array(to, float)
    l1, l2 = np.linalg.norm(e - a), np.linalg.norm(h - e)
    d = to - a
    n = min(np.linalg.norm(d), (l1 + l2) * .995)
    d = d / np.linalg.norm(d)
    out = np.array(pole, float) - d * np.dot(pole, d)
    out /= np.linalg.norm(out)
    k = (l1 * l1 - l2 * l2 + n * n) / (2 * n)
    bend = a + d * k + out * math.sqrt(max(0, l1 * l1 - k * k))

    def frame(x, y):
        x = x / np.linalg.norm(x)
        y = y - x * np.dot(x, y)
        y = y / np.linalg.norm(y)
        return np.stack([x, y, np.cross(x, y)], 1)
    front = np.array((1.0, 0, 0))
    up = frame(bend - a, np.array(grip if grip else out)) @ frame(e - a, front).T
    fore = frame(a + d * n - bend, np.array(grip if grip else out)) @ frame(h - e, front).T
    return up, up.T @ fore


@model
def qdc_archer(m):
    """Alatreon. The only person in the realm who is enjoying himself.

    Frames: 0-7 standing with an arrow on the string, 8-15 walking, 16-23 talking, 24-44 an
    arrow out of the quiver, onto the string, and drawn; 45-47 the string let go."""
    common(m, 121, ["#0a0d07", "#1e2a14", "#38491f", "#52652e"], ["#0c0906", "#2a1e13", "#4a3622", "#654c32"], blood=0, mud=.35)
    m.mat("cloak", "cloth", ["#071006", "#153016", "#245226", "#3a7436"], 122, fine_paint=filth(122, 0, .35)); m.mat("hair", "bark", ["#120a05", "#3a2412", "#64401f", "#855a30"], 128)
    m.mat("yew", "bark", ["#160c05", "#4a2c12", "#80521f", "#ab7a38"], 129); m.mat("gold", "worn", ["#150d05", "#4a2f10", "#8a6124", "#c39a4c"], 130); m.mat("line", "plain", ["#8a8068", "#c8bd9c"], 131)
    m.mat("feather", "plain", ["#8c8a78", "#d8d4bc", "#f0ecd8"], 132); m.mat("tip", "worn", ["#2a2a2c", "#77787c", "#b8babd"], 133)
    person(m, "top", "legs", .95)
    head(m, 123, .3, .35, "#64401f", .95)
    locks(m, 7, "hair", 8, 4, 1.4, .95)
    hood(m, "cloak", cut=2.4)
    # the cloak, open in front, and a leaf to hold it shut
    for y in (1, -1):
        m.tube([(-1.6, y * 2.4, 20.6, 2.1), (-.6, y * 6.2, 19.4, 2.7), (.2, y * 8.0, 16.2, 2.6)], "chest", "cloak", 9)
    cloth(m, [(-1.6, 8.0, 19), (-5.0, 3.6, 20), (-5.0, -3.6, 20), (-1.6, -8.0, 19)], 37, "chest", "cloak", 6, 15, 7)
    m.ball((4.4, 0, 19.0), (.7, 1.5, 1.2), "chest", "gold", 5, 8)
    m.tube([(0, 0, 2, 4.9), (.1, 0, 7, 5.3), (.3, 0, 13, 6.1), (0, 0, 16.6, 6.0)], "chest", "strap", 14, flat=.73, up=(1, 0, 0), cap=(False, False))
    cloth(m, [(3.2, 4.4, 1.6), (3.9, 0, 1.6), (3.2, -4.4, 1.6)], 10, "hips", "top", 8, 13, 4); cloth(m, [(-3.2, -4.4, 1.6), (-3.8, 0, 1.6), (-3.2, 4.4, 1.6)], 10, "hips", "top", 9, 13, 4)
    belt(m, 5.3, buckle="gold"); pouch(m, 5.0, 1.2)
    m.tube([(4.6, 4.8, 5, .6), (5.0, 0, 11, .6), (2.6, -5.0, 18.6, .6), (-3.6, -5.2, 19, .6)], "chest", "strap", 5)
    for s, y in (("l", 1), ("r", -1)):
        m.tube([(.4, y * 8.7, 7.4, 2.1), (1.4, y * 8.8, 1.2, 1.7)], "fore" + s, "strap", 9, cap=(False, False))
    # a quiver over the right shoulder
    lo, hi = np.array((-6.4, -2.2, 6.0)), np.array((-7.4, -7.2, 23.0))
    m.tube([(*lo, 1.7), (*(lo * .5 + hi * .5), 2.0), (*hi, 2.3)], "chest", "strap", 9); m.tube([(*(hi - (hi - lo) * .06), 2.5), (*hi, 2.5)], "chest", "gold", 9)
    for i in range(5):
        o = np.array((math.cos(i * 1.257), math.sin(i * 1.257), 0)) * 1.1
        e = hi + o + (hi - lo) / 17.7 * (4.6 + i % 3)
        m.tube([(*(hi + o), .22), (*e, .22)], "chest", "yew", 4)
        for k in range(2):
            q = np.array((.9 * math.cos(k * 1.57 + i), .9 * math.sin(k * 1.57 + i), 0))
            m.tube([(*(e - (hi - lo) / 17.7 * 3.4), .2), (*(e - (hi - lo) / 17.7 * 1.8 + q * .3), .75), (*e, .2)], "chest", "feather", 4, flat=.4)
    # the bow, held in the left hand, across it
    c = np.array((1.9, 8.8, -2.0))
    limb = lambda s: [(c[0] + s * x, c[1], c[2] + z, r) for x, z, r in ((0, 0, .95), (3, -.3, .9), (8, .8, .8), (13, 3.4, .62), (16.6, 6.4, .5), (18.6, 6.6, .3))]
    for s in (1, -1):
        m.tube(limb(s), "forel", "yew", 6)
        m.tube([(c[0] + s * 16.0, c[1], c[2] + 5.8, .75), (c[0] + s * 17.0, c[1], c[2] + 6.6, .75)], "forel", "gold", 6)
        b = m.bone("cord" + ("u" if s > 0 else "d"), "forel", (c[0] + s * 17, c[1], c[2] + 6.5))
        m.tube([(c[0] + s * 17, c[1], c[2] + 6.5, .16), (c[0] - s * 1.5, c[1], c[2] + 6.5, .16)], b, "line", 3)
    m.tube([(c[0] - 2.2, c[1], c[2], 1.15), (c[0] + 2.2, c[1], c[2], 1.15)], "forel", "strap", 7)
    # one arrow, with its nock where its bone is
    m.bone("arrow", "chest", (0, 0, 0))
    m.tube([(0, 0, 0, .3), (20, 0, 0, .3)], "arrow", "yew", 5); m.tube([(19.6, 0, 0, .75), (20.4, 0, 0, .7), (23, 0, 0, .05)], "arrow", "tip", 4, flat=.4)
    for k in range(3):
        y, z = math.cos(k * 2.094), math.sin(k * 2.094)
        m.tube([(1, y * .3, z * .3, .2), (2.4, y * .95, z * .95, .55), (5, y * .3, z * .3, .15)], "arrow", "feather", 4)

    side = 48
    w = lambda t, k=1, p=0: math.sin((t * k + p) * math.tau)
    mix = lambda a, b, k: np.array(a, float) * (1 - k) + np.array(b, float) * k
    soft = lambda k: k * k * (3 - 2 * k)

    def bow(f, drop, pull, held=1.0, hand_at=None, face=side):
        """drop: how far the bow points at the ground; pull: how far back the string hand is;
        held: 0 the arrow is still in the quiver, 1 it is on the string."""
        a = math.radians(face)
        u = np.array((math.cos(a) * math.cos(drop), math.sin(a) * math.cos(drop), -math.sin(drop)))
        up = np.array((math.cos(a) * math.sin(drop), math.sin(a) * math.sin(drop), math.cos(drop)))
        left = np.array((14.9, 15.9, 21.4)) if face == side else np.array((17.0, 6.0, 20.0))
        left = left + np.array((-1.5, -1.5, -12)) * math.sin(drop) * 1.3
        nock = left - u * pull
        f["arml"], f["forel"] = reach(1, left, tuple(up), (0, .5, -1))
        q = np.array((-7.6, -7.6, 26.4))
        r = nock if hand_at is None else hand_at
        f["armr"], f["forer"] = reach(-1, r - u * .4, None, (-.6, -1, .1) if held > .5 else (.3, -1, .5))
        k = math.degrees(math.atan2(pull - 6.5, 17))
        f["cordu"], f["cordd"] = (0, -k, 0), (0, k, 0)
        n = mix(q, nock, held)
        f["arrow"] = (0, (1 - held) * 73 + held * math.degrees(drop), held * face + (1 - held) * 78, *n)
        return f

    def legs(f, t):
        f.update(legl=(0, -28 * w(t), 0), legr=(0, 28 * w(t), 0), shinl=(0, max(0, 36 * w(t, 1, .28)), 0), shinr=(0, max(0, 36 * w(t, 1, .78)), 0), root=(0, 0, 0, 0, 0, abs(w(t)) * .9))
        return f
    stance = dict(legl=(0, -12, 14), legr=(0, 12, -20), shinr=(0, 8, 0))
    m.anim("stand", 8, lambda t: bow(dict(stance, chest=(0, 1 + w(t), -side + 6), head=(0, 0, side - 6 + 12 * w(t))), .75 + .03 * w(t), 9))
    m.anim("walk", 8, lambda t: legs(bow(dict(chest=(0, 4, -side + 10 + 4 * w(t)), head=(0, -3, side - 10)), .8, 9), t))

    def talk(t):
        f = bow(dict(chest=(0, 1.5 * w(t), 5 * w(t)), head=(4 * w(t, 2), 4 * w(t, 2), 8 * w(t))), .9, 6.5, 0, np.array((9 + 3 * w(t, 2), -9 - 4 * w(t), 16 + 4 * w(t, 1, .3))), 0)
        f["arml"], f["forel"] = reach(1, (7, 13, 3), (.25, 0, 1), (-1, .3, 0))
        return f
    m.anim("talk", 8, talk)

    def draw(t):
        i = t * 21
        f = dict(stance, chest=(0, 1, -side), head=(0, 0, side))
        q = np.array((-7.6, -8.0, 27.0))
        a = math.radians(side)
        nock = np.array((14.9, 15.9, 21.4)) - np.array((math.cos(a), math.sin(a), 0)) * 7
        if i < 5:
            return bow(f, 0, 6.5, 0, mix(nock, q, soft(i / 4)))
        if i < 11:
            k = soft((i - 4) / 6)
            return bow(f, 0, 6.5 + .5 * k, k, mix(q, nock, k) + np.array((3, -5, 4)) * math.sin(math.pi * k))
        k = soft(min(1, (i - 10) / 6))
        return bow(f, 0, 7 + 13 * k + (.15 * w(i, .5) if i > 16 else 0))
    m.anim("draw", 21, draw)

    def loose(t):
        i = round(t * 3)
        f = dict(stance, chest=(0, 1 - i, -side - 3 + i), head=(0, 0, side + 2))
        a = math.radians(side)
        return bow(f, 0, 6.5 + (1.5, -.8, 0)[i], 0, np.array((14.9, 15.9, 21.4)) - np.array((math.cos(a), math.sin(a), 0)) * (22 + i))
    m.anim("loose", 3, loose)
    m.show = [0, 10, 18, 28, 31, 34, 42, 46]


@model
def qdc_prince(m):
    """The Brave Prince of Mirkwood, by his own account. A prince out of a picture book, if
    the artist had met him: everything is very clean and a little too small, except the nose,
    the ears, the feather and the chin. A small bird has taken to him. Nobody knows why.

    Frames: 0-7 standing, singing to somebody; 8-15 skipping along; 16-23 talking; 24-31 running for it."""
    clean = lambda seed: filth(seed, 0, .06)
    m.fine, m.bright = 1.0, True
    m.mat("hands", "flesh", ["#4a2618", "#9c6246", "#d69a74", "#f2c4a0"], 201)
    m.mat("top", "cloth", ["#0a3a10", "#168a24", "#2cc43c", "#74ee6c"], 202, fine_paint=clean(202))
    m.mat("hose", "cloth", ["#8c8068", "#d0c4a4", "#f0e6c8", "#fffaea"], 203, fine_paint=clean(203))
    m.mat("trunks", "cloth", ["#063010", "#0e6424", "#1c8e38", "#46b860"], 204, fine_paint=clean(204))
    m.mat("cape", "cloth", ["#5a0812", "#b01626", "#dc2c38", "#f46a62"], 205, fine_paint=clean(205))
    m.mat("bird", "plain", ["#1c60c8", "#3c94f0", "#8cc8ff"], 219); m.mat("breast", "plain", ["#e08030", "#ffb060"], 220)
    m.mat("cap", "cloth", ["#5a0a10", "#c01c24", "#f43c34", "#ff8064"], 206, fine_paint=clean(206))
    m.mat("white", "cloth", ["#7c7c80", "#c8c8c4", "#f0f0e8", "#ffffff"], 207)
    m.mat("gold", "metal", ["#5a3a08", "#b07c18", "#ecb834", "#fff0a0"], 208)
    m.mat("hair", "bark", ["#6a3c0c", "#b87420", "#eca83c", "#ffd878"], 209)
    m.mat("feather", "plain", ["#1c78c0", "#48b4f0", "#a8e4ff"], 210)
    m.mat("boot", "worn", ["#1c0f06", "#5a3414", "#8c5624", "#b47c3c"], 211)
    m.mat("strap", "bark", ["#1c0f06", "#4a2c12", "#7a4c20", "#a06c34"], 212)
    m.mat("lute", "bark", ["#3a1c08", "#8c4c16", "#cc7e2c", "#f0b058"], 213)
    m.mat("dark", "plain", ["#120a06", "#2a180e"], 214)
    m.mat("mouth", "plain", ["#3a0808", "#6a1414"], 215)

    # A thin man with a small round belly
    person(m, "top", "hose", .86, bare=False, boots=False)
    m.ball((1.5, 0, 5.2), (4.0, 4.1, 3.9), "chest", "top", 8, 12)
    m.ball((-.2, 0, -.6), (3.9, 4.8, 3.8), "hips", "trunks", 7, 11)
    for y, s in ((1, "l"), (-1, "r")):
        # short breeches, and good tall boots that have never been in a puddle: the toes turn up a little
        m.tube([(-.1, y * 2.9, 1.0, 3.5), (.2, y * 3.4, -2.6, 4.1), (.3, y * 3.5, -5.6, 3.9), (.3, y * 3.5, -7.2, 3.3)], "leg" + s, "trunks", 12)
        m.tube([(.3, y * 3.5, -6.8, 3.55), (.3, y * 3.5, -7.8, 3.45)], "leg" + s, "gold", 11)
        m.tube([(-2.2, y * 3.7, -22.2, 1.8), (1.4, y * 3.8, -22.0, 2.1), (4.6, y * 4.1, -22.4, 1.6), (6.6, y * 4.3, -21.6, .9), (7.4, y * 4.4, -20.6, .25)], "shin" + s, "boot", 8)
        m.tube([(-.3, y * 3.7, -13.4, 2.75), (-.4, y * 3.7, -17, 2.5), (-.2, y * 3.7, -21.4, 2.0)], "shin" + s, "boot", 10)
        m.tube([(-.3, y * 3.7, -12.6, 3.3), (-.3, y * 3.7, -14.8, 3.1)], "shin" + s, "strap", 11)
        # a little fullness at the shoulder, and lace at the wrist
        m.ball((0, y * 6.7, 16.8), (3.0, 2.8, 3.0), "arm" + s, "top", 7, 11, lumps=.02, seed=6)
        m.tube([(.2, y * 8.0, 14.0, 2.5), (.2, y * 8.1, 13.3, 2.5)], "arm" + s, "gold", 9)
        m.ball((1.3, y * 7.9, .9), (2.1, 2.1, 1.1), "fore" + s, "white", 5, 10)

    # The head: large, pink, very pleased with itself
    def bright(rgb, g):
        n = rgb.shape[0]
        v, u = (np.mgrid[0:n, 0:n] + .5) / n
        a, b = math.pi * np.clip((v - .02) / .96, 0, 1), math.pi - math.tau * np.clip((u - .02) / .96, 0, 1)
        d = np.stack([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)], -1)
        for s in (1, -1):
            k = near(d, (.80, s * .56, -.24), .2)[..., None]
            rgb[:] = rgb * (1 - .55 * k) + np.array(hexc("#f06a5a"), float) * .55 * k          # cheeks
        k = (near(d, (.92, 0, -.42), .13) * 1.6).clip(0, 1)[..., None]
        rgb[:] = rgb * (1 - k) + np.array(hexc("#7a1c1c"), float) * k
    m.mat("face", "flesh", ["#8a5038", "#cc8e6c", "#f0bc98", "#ffdcc0"], 216, fine_paint=bright)
    c, lat, lon, rows = np.array((.6, 0, 27.0)), 18, 26, []
    for j in range(lat + 1):
        a = math.pi * j / lat
        b = math.pi - math.tau * np.arange(lon) / lon
        d = np.stack([math.sin(a) * np.cos(b), math.sin(a) * np.sin(b), np.full(lon, math.cos(a))], -1)
        k = 1 + .08 * sum(near(d, (.74, s * .60, -.2), .22) for s in (1, -1)) + .40 * near(d, (.66, 0, -.80), .2) - .06 * near(d, (.92, 0, -.42), .1)
        rows.append(list(c + d * k[:, None] * np.array((4.5, 3.7, 5.6))))
    m._grid(rows, "head", "face", cap=(False, False))
    m.tube([(-.7, 0, 19.6, 1.4), (-.2, 0, 24.0, 1.3)], "head", "hands", 8)
    m.mat("nose", "flesh", ["#b0503c", "#e07c60", "#f8a486", "#ffc8b0"], 217)
    m.tube([(4.3, 0, 28.8, .8), (6.2, 0, 27.6, 1.0), (7.9, 0, 26.6, 1.35), (8.6, 0, 26.4, .5)], "head", "nose", 8)
    m.mat("eyes", "plain", ["#f0f0e8", "#ffffff"], 218)
    for y in (1, -1):
        m.ball((4.3, y * 1.65, 29.2), (1.15, 1.35, 1.6), "head", "eyes", 7, 10)
        m.ball((5.25, y * 1.35, 29.1), (.4, .55, .7), "head", "dark", 5, 7)          # they don't quite agree
        m.tube([(4.7, y * .7, 31.6, .3), (4.7, y * 1.8, 32.3, .42), (3.9, y * 3.1, 31.5, .2)], "head", "hair", 5)
        m.ball((-.2, y * 4.6, 27.6), (1.0, 1.7, 1.9), "head", "nose", 6, 8)         # ears to hang a cloak on
    # a very thin moustache he is proud of, and a tuft on the chin
        m.tube([(5.1, y * .3, 25.5, .32), (4.9, y * 1.9, 25.3, .34), (4.1, y * 3.3, 26.2, .24), (3.9, y * 3.5, 27.0, .08)], "head", "hair", 5)
    m.tube([(4.3, 0, 21.9, .8), (5.0, 0, 20.6, .5), (5.8, 0, 19.9, .06)], "head", "hair", 6)
    # a pageboy cut
    for k in range(13):
        a = math.pi + (k - 6) * .30
        x, y = 4.3 * math.cos(a) - .1, 3.9 * math.sin(a)
        m.tube([(x * .9, y * .9, 31.2, 1.3), (x * 1.08, y * 1.10, 27.6, 1.35), (x * 1.18, y * 1.2, 24.6, 1.3), (x * 1.32, y * 1.34, 23.5, .35)], "head", "hair", 6)
    m.tube([(3.6, y, 32.0 - .05 * y * y, .8) for y in np.linspace(-3.0, 3.0, 7)], "head", "hair", 5)
    # The little peaked cap: turned up behind, a beak in front, too small for him, over one ear
    def tilt(p):
        q = np.array(p[:3], float) - (0, 0, 32.2)
        r = math.radians(-13)
        return (q[0], q[1] * math.cos(r) - q[2] * math.sin(r), q[1] * math.sin(r) + q[2] * math.cos(r) + 32.2) + tuple(p[3:])
    m.tube([tilt(p) for p in ((-.3, 0, 32.0, 4.5), (-.4, 0, 33.6, 4.3), (-.9, 0, 35.6, 3.2), (-1.9, 0, 37.6, 1.9), (-3.4, 0, 39.2, .8), (-4.6, 0, 39.7, .15))], "head", "cap", 13)
    m.tube([tilt((-.3 + 4.75 * math.cos(a), 4.6 * math.sin(a), 32.4 + 1.1 * max(0, -math.cos(a)), .85)) for a in np.linspace(0, math.tau, 19)], "head", "cap", 6, smooth=False)
    m.blade([(3.2, -3.4), (3.2, 3.4), (6.8, 2.2), (9.4, 0), (6.8, -2.2)], .7, "head", "cap")
    b, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (b, np.array([tilt((p[0], p[1], p[2] + 32.6 - .10 * (p[0] - 3))) for p in v]), t, u, mt)
    m.tube([tilt(p) for p in ((-.6, 4.4, 33.2, .3), (-2.6, 5.4, 37.0, 1.0), (-5.6, 5.8, 41.6, 1.5), (-10.0, 5.4, 44.0, 1.2), (-13.6, 4.8, 43.4, .7), (-15.4, 4.4, 41.4, .1))], "head", "feather", 6, flat=.35)
    m.ball(tilt((-.2, 4.9, 33.0)), (1.0, .6, 1.0), "head", "gold", 5, 7)
    # and round it a very small crown, in case anybody was wondering
    for k in range(7):
        a = k * math.tau / 7
        m.tube([tilt((-.6 + 3.7 * math.cos(a), 3.6 * math.sin(a), 34.0, .75)), tilt((-.7 + 3.9 * math.cos(a), 3.8 * math.sin(a), 36.2, .08))], "head", "gold", 4)
    m.tube([tilt((-.5 + 3.95 * math.cos(a), 3.85 * math.sin(a), 34.0, .5)) for a in np.linspace(0, math.tau, 17)], "head", "gold", 5, smooth=False)

    # a wide lace collar lying on his shoulders, and on a chain a gold medal with his own face on it
    n = 30
    ring = lambda r, z, w: [(-.1 + r * (.86 + w * abs(math.cos(a * 7.5))) * math.cos(a), r * (1 + w * abs(math.cos(a * 7.5))) * math.sin(a), z) for a in -np.arange(n) * math.tau / n]
    top = [ring(2.0, 22.4, 0), ring(3.6, 21.4, 0), ring(6.3, 19.5, .10)]
    m._grid(top, "chest", "white", cap=(False, False)); m._grid([q[::-1] for q in top], "chest", "white", cap=(False, False))
    m.tube([(3.6, 3.4, 18.8, .3), (5.2, 1.8, 15.6, .3), (5.5, 0, 14.4, .3), (5.2, -1.8, 15.6, .3), (3.6, -3.4, 18.8, .3)], "chest", "gold", 4)
    m.ball((5.6, 0, 13.4), (.5, 1.4, 1.5), "chest", "gold", 5, 10)
    # buttons, a belt, a skirt to the tunic, and a cape he keeps treading on
    for z in (8, 10.4):
        m.ball((4.9 - .03 * (z - 10) ** 2, 0, z), .65, "chest", "gold", 4, 6)
    belt(m, 4.9, z=1.2, buckle="gold")
    cloth(m, [(3.4, 4.0, 1.4), (4.6, 0, 1.4), (3.4, -4.0, 1.4)], 4, "hips", "top", 8, 13, 3); cloth(m, [(-3.0, -4.2, 1.4), (-3.6, 0, 1.4), (-3.0, 4.2, 1.4)], 4, "hips", "top", 9, 13, 3)
    cloth(m, [(-1.6, 6.6, 19.4), (-4.4, 3.2, 20.2), (-4.4, -3.2, 20.2), (-1.6, -6.6, 19.4)], 36, "chest", "cape", 6, 15, 7)
    q = np.array((.4, -6.4, 21.6))
    m.ball(q, (1.9, 1.35, 1.45), "chest", "bird", 7, 10); m.ball(q + (1.5, 0, 1.5), 1.15, "chest", "bird", 6, 9); m.ball(q + (.9, 0, -.25), (1.2, 1.1, 1.1), "chest", "breast", 6, 8)
    m.tube([(*(q + (2.4, 0, 1.5)), .35), (*(q + (3.5, 0, 1.3)), .05)], "chest", "gold", 4)
    m.tube([(*(q + (-1.4, 0, .3)), .7), (*(q + (-4.4, 0, 1.3)), .35)], "chest", "bird", 5, flat=.4)
    for y in (1, -1):
        m.ball(q + (2.2, y * .75, 1.8), .28, "chest", "dark", 4, 5)
    # the lute hangs in front of him, and both hands go to it. Its bone turns with his chest.
    lute = m.bone("lute", "chest", (6.6, 0, 6))
    L = lambda x, y, z: (6.6 + x, y, 6 + z)
    d = np.array((0, .88, .47))                                   # which way the neck points
    at = lambda s, x=0.0, side=0.0: L(x, *(d[1:] * s + np.array((-.47, .88)) * side))
    m.tube([(*at(-7.6), .4), (*at(-6.4), 2.9), (*at(-3.2), 4.5), (*at(0), 3.7), (*at(3.0), 1.7), (*at(4.4), .9)], lute, "lute", 11, flat=.55, up=(1, 0, 0))
    m.ball(at(-2.4, 2.2), (.5, 1.5, 1.5), lute, "dark", 5, 9)
    m.tube([(*at(3, .9), .95), (*at(15, .9), .75)], lute, "strap", 6)
    m.tube([(*at(15, .9), .9), (*at(17.4, -1.8), .7)], lute, "lute", 6)
    for k in (-.55, 0, .55):
        m.tube([(*at(-5.4, 2.6, k), .1), (*at(15, 1.8, k * .6), .1)], lute, "white", 3)

    w = lambda t, k=1, p=0: math.sin((t * k + p) * math.tau)

    def ARMS(t, k=1):
        """One hand up the neck, and the other going across the strings"""
        f = {}
        f["arml"], f["forel"] = reach(1, (9.6, 11.2 + 1.0 * w(t), 12.6), (-.3, .5, -.8), (0, 1, -.6), .86)
        f["armr"], f["forer"] = reach(-1, (10.2, -2.6, 5.4 + 1.9 * w(t, k)), (.3, .8, -.5), (0, -1, -.4), .86)
        return f
    HOLD = ARMS(0)
    sway = lambda t: dict(ARMS(t, 2), root=(0, 0, 0, 0, 0, .5 * abs(w(t))), hips=(3 * w(t), 0, 6 * w(t)), chest=(-4 * w(t), -5 + 2 * w(t, 2), 8 * w(t)),
                          head=(9 * w(t), -13 + 5 * w(t, 2), 10 * w(t, 1, .1)), legl=(0, -6, 10), legr=(0, 6 - 8 * abs(w(t)), -10), shinr=(0, 14 * abs(w(t)), 0))
    m.anim("stand", 8, sway)
    skip = lambda t: dict(ARMS(t, 2), root=(0, 0, 0, 0, 0, 3.4 * abs(w(t))), hips=(0, 0, 10 * w(t)), chest=(0, -4, -9 * w(t)), head=(7 * w(t), -10 + 4 * w(t, 2), 0),
                          legl=(0, -46 * w(t), 0), legr=(0, 46 * w(t), 0), shinl=(0, max(6, 74 * w(t, 1, .1)), 0), shinr=(0, max(6, 74 * w(t, 1, .6)), 0))
    m.anim("skip", 8, skip)
    m.anim("talk", 8, lambda t: dict(chest=(0, -6 + 2 * w(t), 6 * w(t)), head=(6 * w(t), -8 + 5 * w(t, 2), 10 * w(t)), arml=HOLD["arml"], forel=HOLD["forel"],
                                     armr=(34 + 10 * w(t), -58 + 22 * w(t), 0), forer=(0, -34 + 24 * w(t, 2, .2), 0), legl=(0, -8, 12), legr=(0, 8, -14)))
    m.anim("flee", 8, lambda t: dict(root=(0, 0, 0, 0, 0, 1.6 * abs(w(t))), hips=(0, 0, 8 * w(t)), chest=(0, 12, -8 * w(t)), head=(0, -18, 24 * w(t, .5)),
                                     arml=(-28, -150 + 22 * w(t, 2), 0), forel=(0, -20 + 30 * w(t, 2), 0), armr=(28, -150 - 22 * w(t, 2), 0), forer=(0, -20 - 30 * w(t, 2), 0),
                                     legl=(0, -58 * w(t), 0), legr=(0, 58 * w(t), 0), shinl=(0, max(4, 84 * w(t, 1, .2)), 0), shinr=(0, max(4, 84 * w(t, 1, .7)), 0)))
    m.show = [0, 10, 18, 26]


if __name__ == "__main__":
    mm.main()
