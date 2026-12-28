#!/usr/bin/env python3
"""Whoever is on the porch in the title screen, and what stands round it.

    python3 tools/make_title.py              into qdc/title
    python3 tools/make_title.py -p out.png   and a picture

  joss    Old Charcoal Joss in his rocking chair: one slow rock, over and over
  ranger  a soldier on the step below him with an axe across his knees. Who has the
          original Quake sees its own ranger there (original(), src/csqc/ranger.qc)
  cypress1, cypress2    swollen at the foot, hung with moss that stirs
  skiff   the boat at the end of the steps
  lantern   on the tub between the two of them

The porch is tools/porch.py, the lettering tools/make_logo.py, and
src/csqc/title.qc puts it all together.
"""
import math
import os
import sys

import numpy as np

import iqm
import make_heroes as mh
from bodies import cloth, near
from make_folk import IRON, LEATHER, belt, common, head, hood, locks, person, pouch
from make_horrors import filth
from mdl import Model, hexc, rot

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "title")
W = lambda t, k=1, p=0: math.sin((t * k + p) * math.tau)
FLOOR = -24                      # where a person's soles are


def sit(m, f, side, hip, foot, up=None):
    """Bend a leg so that its foot is on this spot (x, z), whatever the hips are doing.
    up: how far what carries the hips has tipped, in degrees."""
    a = m.bones["leg" + side][1]
    k = m.bones["shin" + side][1]
    l1, l2 = abs(k[2] - a[2]), abs(FLOOR + 3 - k[2])                 # to the knee, to the ankle
    dx, dz = foot[0] - hip[0], foot[1] + 3 - hip[1]
    far = min(math.hypot(dx, dz), l1 + l2 - .05)
    knee = math.acos(max(-1, min(1, (l1 * l1 + l2 * l2 - far * far) / (2 * l1 * l2))))
    at = math.atan2(-dx, -dz)                                            # 0 hangs straight down; forward is below 0
    lift = math.acos(max(-1, min(1, (l1 * l1 + far * far - l2 * l2) / (2 * l1 * far))))
    thigh = math.degrees(at - lift)
    out = 5 if side == "l" else -5
    f["leg" + side] = (out, thigh - (up or 0), 0)
    f["shin" + side] = (0, 180 - math.degrees(knee), 0)


def reach(m, f, chest, right, left):
    """Hands to these places, the chest being turned like this."""
    C = rot(*chest)
    piv = m.bones["chest"][1]
    f["chest"] = C
    mh.arm(m, f, "r", np.array(right, float), C, piv - C @ piv, "r")
    mh.arm(m, f, "l", np.array(left, float), C, piv - C @ piv, "l")


def hands(m, bulk=1.0):
    """Palms down: the ones they come with are for holding things up."""
    for i, (b, v, t, u, mt) in enumerate(m.parts):
        if mt == "hands" and b[0].startswith("fore") and v[:, 2].mean() < 0:
            m.parts[i] = (b, v * (-1, 1, 1) + (3.4, 0, 0), t[:, [0, 2, 1]], u, mt)
    m.hands = {"l": np.array((1.7, 9.2 * bulk, -1.6)), "r": np.array((1.7, -9.2 * bulk, -1.6))}


def likeness(m, who, at, size, warm=(1, 1, 1), look=(0, -.05, 1)):
    """The head out of somebody's portrait (tools/make_portraits.py), as a solid thing."""
    import make_portraits as mp
    f = mp.WHO[who]
    look = np.array(look, float) / np.linalg.norm(look)

    def ways(lat, lon):
        a, b = np.meshgrid(lat, lon, indexing="ij")                          # down from the crown, and round from the front
        return np.stack([np.sin(a) * np.sin(b), np.cos(a), np.sin(a) * np.cos(b)], -1).astype(np.float32)

    def skin(d):
        """How far out his skin is this way. There is a shirt below, which isn't wanted."""
        r = np.full(d.shape[:-1], .5, np.float32)
        for k in np.linspace(.35, 1.45, 90, dtype=np.float32):
            q = d * k
            e, what = f.shape(q)
            r = np.where((e < 0) & (what != mp.CLOTH) & (q[..., 1] > -1.25), k, r)
        for _ in range(5):
            r = r - np.clip(f.shape(d * r[..., None])[0], -.02, .02) * .7
        return r
    rows, lon = 96, 144
    lat = np.pi * np.arange(rows + 1) / rows
    around = np.pi - math.tau * np.arange(lon) / lon                             # the seam is at the back
    d = ways(lat, around)
    p = d * skin(d)[..., None]

    def paint(rgb, g):
        n = rgb.shape[0]
        k = np.clip(((np.arange(n) + .5) / n * n - 1) / (n - 2), 0, 1)
        d = ways(np.pi * np.clip((k - .02) / .96, 0, 1), np.pi - math.tau * np.clip((k - .02) / .96, 0, 1))
        q = (d * skin(d)[..., None]).reshape(-1, 3)
        _, what = f.shape(q)
        e = .006
        nn = np.stack([f.shape(q + mp.V(*(e * (k == j) for j in range(3))))[0] - f.shape(q - mp.V(*(e * (k == j) for j in range(3))))[0] for k in range(3)], -1)
        nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-6
        ao = sum(np.clip(h - f.shape(q + nn * h, False)[0], 0, 1) * w for h, w in ((.04, 3.2), (.10, 2.2), (.22, 1.3)))
        c = mp.colours(f, q, what, look) * (.25 + .75 * np.exp(-ao * 1.6))[:, None]
        rgb[:] = np.where((what == mp.EYE)[:, None], c * 1.25, c * warm).reshape(n, n, 3)
    m.mat("face", "plain", ["#402010", "#604030"], 1, fine_paint=paint)
    at = np.array(at, float)
    m._grid([list(at + size * r[:, [2, 0, 1]]) for r in p], "head", "face", cap=(False, False))


# ---------------------------------------------------------------------------
def joss(m):
    burnt = ["#150a07", "#3d2119", "#66402f", "#865843", "#9f7059"]
    m.fine = 1.35
    common(m, 71, ["#0a0908", "#22201d", "#3b3732", "#544f47"], ["#0d0a08", "#29211a", "#44382c", "#5c4d3d"], burnt, .03, .6)
    m.fine = 1.35
    m.mat("vest", "worn", ["#090605", "#201710", "#392a1e", "#523f2e"], 72, fine_paint=filth(72, .02, .7))
    m.mat("felt", "cloth", ["#120604", "#33120c", "#541f14", "#70301e"], 73, fine_paint=filth(73, 0, .5))
    m.mat("ember", "plain", ["#7a1c04", "#e0600c", "#ffb040"], 75, glow=("#ff9030", 9))
    m.mat("cane", "bark", ["#120b06", "#33200f", "#59391d", "#7a532e"], 76)
    m.mat("rush", "cloth", ["#1c140a", "#4a381c", "#75592f", "#947543"], 77)
    m.bone("chair", None, (2, 0, FLOOR + 62))
    m.bone("root", "chair", (0, 0, 0))
    person(m, "top", "legs", .96)
    hands(m, .96)
    likeness(m, "m7", (.5, 0, 26.9), 5.7, (.94, 1.42, 1.55))                             # it is him: the same head as in Marrowby
    # a pipe, always lit
    m.tube([(4.5, -1.0, 24.3, .28), (7.2, -1.8, 23.7, .3), (9.0, -2.3, 22.8, .36)], "head", "wood", 6)
    m.tube([(9.1, -2.35, 21.7, .5), (9.2, -2.4, 22.6, 1.05), (9.3, -2.4, 24.6, .95)], "head", "wood", 9, cap=(True, False)); m.ball((9.3, -2.4, 24.3), (.75, .75, .3), "head", "ember", 4, 8)
    # waistcoat, open, over a shirt that has holes burnt in it, and braces
    for y in (1, -1):
        m.tube([(3.1, y * 2.6, 3, 2.3), (3.5, y * 3.2, 9, 2.6), (3.4, y * 3.7, 14.4, 2.6), (1.6, y * 4.6, 19.2, 1.8)], "chest", "vest", 9, flat=.42, up=(1, 0, 0))
    m.tube([(-1.4, 0, 3, 5.0), (-1.3, 0, 9, 5.5), (-1.5, 0, 15, 6.3), (-1.2, 0, 19, 5.2)], "chest", "vest", 14, flat=.66, up=(1, 0, 0), cap=(False, False))
    belt(m, 4.8); m.tube([(2.6, 0, 21.8, 2.0), (3.0, .2, 20.4, 1.9), (3.6, .4, 18.4, .3)], "chest", "felt", 8, flat=.7, up=(1, 0, 0))
    m.box((3.0, 1.7, -8.6), (3.5, 4.6, -5.2), "legl", "vest")            # patches on his knees
    # --- the chair, built round someone sitting in it -------------------------------
    seat = FLOOR + 9.6                        # low, so that his thighs lie on it and his knees are clear of the front
    c = "chair"
    for y in (8.2, -8.2):
        arc = [(2 + 62 * math.sin(a), y, FLOOR + 62.9 - 62 * math.cos(a), .95) for a in np.radians(np.linspace(-19, 13, 11))]
        m.tube(arc, c, "cane", 7)
        m.tube([(6.6, y, FLOOR + 1.0, .9), (6.2, y, seat, 1.0), (6.0, y, seat + 9.6, .85)], c, "cane", 7)                   # front leg, up to the arm
        m.tube([(-7.0, y, FLOOR + 1.4, .9), (-7.2, y, seat, 1.0), (-10.2, y * .98, seat + 20, .95), (-13.2, y * .96, seat + 37, .85), (-13.6, y * .96, seat + 39.4, 1.2), (-13.8, y * .96, seat + 41, .3)], c, "cane", 7)
        m.tube([(-9.2, y, seat + 9.4, .8), (0, y * 1.06, seat + 10.0, 1.1), (9.4, y * 1.08, seat + 10.0, 1.35), (11.4, y * 1.08, seat + 9.2, .9)], c, "cane", 7, flat=.6)
        m.tube([(6.4, y, FLOOR + 5.4, .55), (-7.0, y, FLOOR + 5.4, .55)], c, "cane", 6)
    for x, z in ((5.6, FLOOR + 5.0), (-7.0, FLOOR + 5.0), (5.4, seat - .6), (-7.2, seat - .2)):
        m.tube([(x, -8.2, z, .7), (x, 8.2, z, .7)], c, "cane", 6)
    m.box((-7.6, -8.0, seat - 1.0), (6.2, 8.0, seat + .1), c, "rush")
    for z in (14, 20.4, 27, 33.6):                                         # slats, bent to a back
        x = -9.0 - (z - 14) * .165
        m.tube([(x, -7.8, seat + z, 1.6), (x - 1.5, 0, seat + z + .7, 1.9), (x, 7.8, seat + z, 1.6)], c, "cane", 6, flat=.3, up=(1, 0, 0))

    def frame(t):
        tip = 6.5 * W(t) - 5.5
        f = {"chair": (0, tip, 0, math.radians(tip) * 62, 0, 0)}
        low = seat + 3.5 + 1.0                                                # his hips on the rushes
        f["hips"] = (0, 0, 0, -1.2, 0, low)
        R, piv = rot(0, tip, 0), m.bones["chair"][1]
        for s, x in (("l", 13.6), ("r", 16.4)):
            a = m.bones["leg" + s][1] + np.array((-1.2, 0, low))
            hip = R @ (a - piv) + piv + np.array((math.radians(tip) * 62, 0, 0))
            sit(m, f, s, (hip[0], hip[2]), (x, FLOOR), tip)
            f["leg" + s] = (1.5 if s == "l" else -1.5, *f["leg" + s][1:])        # between the rockers
        lean = -9 + 1.4 * W(t, 1, .1)
        drop = np.array((1.2, 0, -low))                                       # (reach() doesn't know that the hips have moved)
        tap = .5 * max(0, W(t, 4)) * (t > .5)
        reach(m, f, (0, lean, 1.5 * W(t, 1, .2)), np.array((9.6, -8.8, seat + 11.9 + tap)) + drop, np.array((9.8, 8.8, seat + 11.9)) + drop)
        f["head"] = (2 * W(t, 1, .3), 9 - .7 * tip, 14 + 7 * W(t, 1, .65))      # he keeps his eyes on the water
        return f
    m.anim("rock", 40, frame)


def axe(m):
    """Across his knees, its edge to the stone."""
    m.bone("axe", "root", (0, 0, 0))
    a = "axe"
    m.tube([(0, 21, 0, 1.05), (.2, 8, 0, .85), (-.1, -6, 0, .85), (0, -19, 0, 1.0)], a, "haft", 8, flat=.8)
    m.tube([(0, 22, 0, 1.4), (0, 20.4, 0, 1.3)], a, "rust", 8)
    for k in range(6):
        m.tube([(0, 17.6 - k * 1.3, 0, 1.15), (0, 17.1 - k * 1.3, 0, 1.15)], a, "wrap", 8)
    m.tube([(0, -11.6, 0, 1.7), (0, -18.4, 0, 1.7)], a, "blade", 8)
    pts = [(.8, -12.4), (4.6, -11.0), (8.6, -7.4), (10.6, -10.4), (11.3, -15), (10.6, -19.8), (8.4, -23), (4.6, -19.2), (.8, -17.8)]
    m.blade(pts, .95, a, "blade")
    m.blade([(8.4, -7.6), (10.7, -10.4), (11.45, -15), (10.7, -19.8), (8.2, -22.8), (9.7, -19.4), (10.2, -15), (9.7, -10.8)], .42, a, "keen")
    m.blade([(-.8, -12.8), (-.8, -17.4), (-4.4, -16.4), (-7.4, -14.6), (-4.4, -13.6)], .9, a, "blade")
    # and the stone, in his right hand
    x, y, z = m.hands["r"]
    m.box((x - 2.1, y - 2.2, z - 2.8), (x + .5, y + 2.6, z - 1.2), "forer", "stone")


def honing(m, near=(0, 0, 0)):
    knees = FLOOR + 13.6
    low = FLOOR + 11.6
    place = np.array((9.8, 0, knees + 3.4))                                   # the middle of the haft
    tilt = rot(0, -24, 0)

    def frame(t):
        """Twelve seconds: long strokes in threes, then he holds it up to the light."""
        s = t * 12
        f = {"hips": (0, 0, 0, -1.6, 0, low)}
        for q, x, y in (("l", 12.2, 0), ("r", 10.2, 0)):
            p = m.bones["leg" + q][1]
            sit(m, f, q, (p[0] - 1.6, p[2] + low), (x, FLOOR))
        ease = lambda a: a * a * (3 - 2 * a)
        look = ease(min(1, max(0, (s - 9.0) / .9))) * (1 - ease(min(1, max(0, (s - 11.2) / .8))))     # looking down the edge
        beat = (s % 1.5) / 1.5
        go = ease(beat / .55) if beat < .55 else 1 - ease((beat - .55) / .45)                        # away slowly, back faster
        off = max(0, math.sin((beat - .55) / .45 * math.pi)) if beat > .55 else 0
        lift = np.array((-2.0, 1.5, 9.0)) * look
        T = tilt @ rot(0, 0, 0) @ rot(-13 * look, 0, 0)
        f["axe"] = T
        at = place + near + lift
        f["axe"] = T
        f["axe_at"] = at
        edge = at + T @ np.array((9.4 - 2.0 * abs(go - .5), -9.6 - 10.6 * go, 1.7 + 1.6 * off))
        rest = at + T @ np.array((1.0, -6.0, 2.4))
        right = edge * (1 - look) + rest * look
        left = at + T @ np.array((.4, 11.5, 1.6))
        d = np.array((1.6, 0, -low))
        bend = (0, 21 - 9 * look, -7 + 5 * go * (1 - look) + 5 * look)
        reach(m, f, bend, right + d, left + d)
        f["head"] = (3 * W(t, 2), 11 - 4 * look + 1.6 * go, -13 - 6 * look + 4 * go)
        return f

    def whole(t):
        f = frame(t)
        at = f.pop("axe_at")
        R = f["axe"]
        # angles from the matrix, because this bone moves as well as turns
        y = math.asin(max(-1, min(1, -R[2, 0])))
        f["axe"] = (math.degrees(math.atan2(R[2, 1], R[2, 2])), math.degrees(y), math.degrees(math.atan2(R[1, 0], R[0, 0])), *at)
        return f
    m.anim("hone", 180, whole)


# ---------------------------------------------------------------------------
def ranger(m):
    tan = ["#1a0f0a", "#48301f", "#785439", "#a07656", "#ba9070"]
    m.fine = 1.35
    common(m, 81, ["#110b07", "#2f2015", "#4f3825", "#6d5139"], ["#120d08", "#30261a", "#4f402d", "#6b583f"], tan, .10, .8)
    m.fine = 1.35
    m.mat("plate", "worn", ["#0d0b09", "#2b241d", "#4c4236", "#6e6250", "#8f826b"], 82, fine_paint=filth(82, .10, .5))
    m.mat("rust", "worn", ["#0d0705", "#2f1a0f", "#54331f", "#77513a"], 83)
    m.mat("blade", "worn", ["#15161a", "#3a3d43", "#686c72", "#989ca0", "#cfd3d4"], 84)
    m.mat("keen", "plain", ["#8f959c", "#c6ccd0", "#f0f4f4"], 85)
    m.mat("haft", "bark", ["#120a05", "#33200f", "#5b3b1f", "#7d5633"], 86)
    m.mat("stone", "stone", ["#1a1a1c", "#3b3c3e", "#5c5d5c"], 87)
    m.mat("wrap", "cloth", ["#1a130c", "#40321f", "#66523a", "#857052"], 88, fine_paint=filth(88, .3, .6))
    m.mat("mark", "plain", ["#4a1206", "#8c2a0c", "#b8481a"], 89)
    person(m, "top", "legs", 1.06)
    hands(m, 1.06)
    head(m, 83, .55, .35, "#2a1b10", 1.0, tan)
    # the helmet
    m.ball((-.2, 0, 28.2), (5.5, 4.9, 5.7), "head", "plate", 12, 20)
    b, v, t, u, mt = m.parts[-1]
    m.parts[-1] = (b, v, np.array([k for k in t if v[k].mean(0)[0] < 1.4 or v[k].mean(0)[2] > 30.2]), u, mt)
    m.tube([(.1 + 5.6 * math.cos(a), 5.05 * math.sin(a), 30.1 - .5 * math.cos(a), .6) for a in np.radians(np.linspace(-100, 100, 15))], "head", "rust", 6, smooth=False)
    m.tube([(5.0, 0, 30.6, .6), (3.2, 0, 32.9, .7), (-.4, 0, 34.1, .75), (-4.0, 0, 32.4, .6), (-5.6, 0, 29.4, .4)], "head", "rust", 6)
    for y in (1, -1):
        m.tube([(1.4, y * 4.7, 28.6, 1.6), (2.0, y * 4.4, 25.2, 1.6), (2.8, y * 3.4, 22.6, .8)], "head", "plate", 8, flat=.45, up=(0, 1, 0))
        m.ball((1.2, y * 5.0, 28.6), (.8, .5, .8), "head", "rust", 5, 7)
    # the vest: plates front and back on a harness
    m.tube([(0, 0, 3, 5.3), (.2, 0, 8, 5.9), (.5, 0, 13.4, 7.2), (.1, 0, 17.8, 7.2), (-.4, 0, 20, 5.0)], "chest", "plate", 18, flat=.76, up=(1, 0, 0), cap=(False, False))
    for z, r in ((5.6, 5.7), (10.4, 6.6)):
        m.tube([(r * .77 * math.cos(a) + .25, r * math.sin(a), z + .3 * math.cos(a), .42) for a in np.linspace(0, math.tau, 23)], "chest", "rust", 5, smooth=False)
    for y in (1, -1):
        m.tube([(4.6, y * 3.6, 12, .8), (4.2, y * 4.2, 18, .9), (0, y * 4.6, 21.2, .9), (-4.4, y * 4.0, 18, .8)], "chest", "strap", 6)
        for k, (up, out, q) in enumerate(((19.8, 8.4, 3.9), (17.7, 9.9, 4.0), (15.3, 10.6, 3.6))):
            m.ball((0, y * out, up), (q, 2.6, 2.0), "arm" + ("l" if y > 0 else "r"), "plate" if k != 1 else "rust", 7, 12, turn=(y * -22, 0, 0))
        m.ball((1.7, y * 3.7, -12.4), (2.0, 2.4, 2.6), "shin" + ("l" if y > 0 else "r"), "plate", 7, 10)
    m.tube([(5.6, 0, 15.6, 1.5), (5.95, 0, 15.6, 1.2)], "chest", "mark", 9)                       # something he used to belong to
    belt(m, 5.4, "strap", 1.4, "rust"); pouch(m, 5.6, .6); pouch(m, -5.4, .8); pouch(m, 3.0, 3.6, -.8)
    for s, y in (("l", 1), ("r", -1)):
        m.tube([(.6, y * 9.6, 6.4, 1.9), (1.2, y * 9.75, 1.8, 1.5)], "fore" + s, "wrap", 9)
        for k in range(4):
            z = 6 - k * 1.2
            m.tube([(.7 + k * .15 + 1.9 * math.cos(a), y * 9.7 + 1.9 * math.sin(a), z + .4 * math.sin(a), .28) for a in np.linspace(0, math.tau, 9)], "fore" + s, "wrap", 4, smooth=False)
    axe(m)
    honing(m)


def original():
    """The same soldier with the original Quake ranger inside, for whoever has the
    original game: only what he wears and how he moves (see tools/ranger.py)."""
    import ranger as rg
    m = Model("qdc_porch")
    rg.skeleton(m)
    rg.kit(m, 311)
    m.mat("rust", "worn", ["#0d0705", "#2f1a0f", "#54331f", "#77513a"], 83)
    m.mat("blade", "worn", ["#15161a", "#3a3d43", "#686c72", "#989ca0", "#cfd3d4"], 84)
    m.mat("keen", "plain", ["#8f959c", "#c6ccd0", "#f0f4f4"], 85)
    m.mat("haft", "bark", ["#120a05", "#33200f", "#5b3b1f", "#7d5633"], 86)
    m.mat("stone", "stone", ["#1a1a1c", "#3b3c3e", "#5c5d5c"], 87)
    # Not much: a strap with charms on it, rags round his arms and a knee, and somebody's teeth
    m.tube([(-4.6, -5.6, 21.6, .8), (.6, -6.0, 23.6, .85), (5.6, -4.2, 20.0, .85), (6.6, .4, 13.6, .85), (5.2, 5.4, 7.0, .85), (0, 6.6, 5.0, .8), (-5.2, 3.0, 8.4, .8), (-6.0, -2.0, 15.6, .8), (-4.6, -5.6, 21.6, .8)], "chest", "belt", 6, flat=.6)
    for k, (y, z) in enumerate(((-2.6, 18.2), (-.6, 15.2), (1.6, 12.0))):
        m.tube([(6.7 - abs(k - 1) * .3, y, z, .5), (7.2 - abs(k - 1) * .3, y + .2, z - 1.6, .42), (7.0 - abs(k - 1) * .3, y + .3, z - 3.0, .08)], "chest", "bone", 5)
    for s, y in (("l", 1), ("r", -1)):
        for k in range(5 if s == "l" else 3):
            z = 11.2 - k * 1.5
            m.tube([(.2 + 2.7 * math.cos(a), y * 6.4 + 2.7 * math.sin(a), z + .5 * math.sin(a + k), .55) for a in np.linspace(0, math.tau, 10)], "fore" + s, "wrap", 5, smooth=False)
    for k in range(3):
        m.tube([(.2 + 3.5 * math.cos(a), -3.5 + 3.4 * math.sin(a), -8.0 - k * 1.5 + .4 * math.sin(a + k), .6) for a in np.linspace(0, math.tau, 10)], "shinr", "wrap", 5, smooth=False)
    m.tube([(0, 6.9, 4.4, 1.3), (.4, 7.2, -.6, 1.1), (.8, 7.3, -4.6, .5)], "hips", "belt", 6, flat=.6)
    m.tube([(-.1, 6.9, 4.2, .6), (-.4, 6.8, 7.4, .7)], "hips", "bone", 6)
    axe(m)
    honing(m, (-1.6, 3.0, 0))                                                 # (his arms are shorter)
    size = rg.atlas(m, "porch")
    frames = [f for _, f in m.frames]
    for h, tail in ((mh.half(m, False), ""), (mh.half(m, True), "_l")):
        h.order = m.order
        print(f"qdc_porch{tail}.rig:", "%d points, %d triangles, %d bytes" % rg.write("porch", tail, h, frames, size))
    rg.tint("porch").tofile(os.path.join(rg.OUT, "porch.tint"))
    return m


# ---------------------------------------------------------------------------
def cypress(m, seed, tall):
    rng = np.random.default_rng(seed)
    m.mat("bark", "bark", ["#0b0a08", "#24211b", "#413c31", "#5d5645"], seed)
    m.mat("moss", "bark", ["#0c100c", "#232c22", "#3e4a39", "#5b6852"], seed + 1)
    # a foot like a skirt, and knees standing up out of the water round it
    n, rows = 20, []
    folds = rng.uniform(.75, 1.25, n)
    for z, r, k in ((-26, 33, 1), (-4, 29, 1), (12, 21, .8), (30, 15, .5), (56, 11.4, .25), (tall * .5, 9, .1), (tall * .74, 7, .1)):
        rows.append([(r * (1 + (folds[i] - 1) * k + .16 * k * math.cos(i * math.tau * 5 / n)) * math.cos(a) + 5 * math.sin(z / tall * 2.4), r * (1 + (folds[i] - 1) * k + .16 * k * math.cos(i * math.tau * 5 / n)) * math.sin(a), z) for i, a in enumerate(-np.arange(n) * math.tau / n)])
    m._grid(rows, "root", "bark")
    for _ in range(6):
        a, d, h = rng.uniform(0, math.tau), rng.uniform(38, 62), rng.uniform(6, 20)
        x, y = d * math.cos(a), d * math.sin(a)
        m.tube([(x, y, -20, 5), (x, y, h * .5, 3.6), (x + 1, y, h, 1.2)], "root", "bark", 7)
    ends = []

    def limb(p, d, l, r, depth):
        pts, p = [(*p, r)], np.array(p, float)
        for i in range(4):
            d = d + rng.normal(0, .15, 3) + np.array((0, 0, -.03 if depth else .02)); d /= np.linalg.norm(d)
            p = p + d * l / 4
            pts.append((*p, r * (1 - .78 * (i + 1) / 4)))
            ends.append(p.copy())
            if depth < 2 and i:
                a = rng.uniform(0, math.tau)
                e = d * .6 + np.array((math.cos(a), math.sin(a), rng.uniform(-.1, .35))) * .8
                limb(p, e / np.linalg.norm(e), l * rng.uniform(.45, .65), r * (1 - .78 * (i + 1) / 4), depth + 1)
        m.tube(pts, "root", "bark", (8, 6, 4)[depth])
    top = 5 * math.sin(.74 * 2.4)
    for k in range(9):
        a = k * 2.4 + rng.uniform(-.4, .4)
        z = tall * (.5 + .28 * k / 9)
        limb((5 * math.sin(z / tall * 2.4), 0, z), np.array((math.cos(a), math.sin(a), .22 + .5 * k / 9)), tall * rng.uniform(.34, .5), 6.4 - k * .3, 0)
    limb((top, 0, tall * .73), np.array((.1, .05, 1.0)), tall * .3, 6.8, 0)
    # moss, in rags, each lot on a bone of its own
    for k in range(10):
        m.bone(f"m{k}", "root", (0, 0, tall * .8))
    for i, p in enumerate(ends):
        if p[2] < tall * .42 or rng.random() < .12:
            continue
        for _ in range(2 if rng.random() < .7 else 3):
            q = p + rng.normal(0, 3, 3) * (1, 1, .1)
            l, w, a = rng.uniform(22, 66) * tall / 330, rng.uniform(1.6, 4.0), rng.uniform(0, math.pi)
            c, s = math.cos(a) * w, math.sin(a) * w
            V, U, T = [], [], []
            for j in range(5):
                z, k = -l * j / 4, (1.0, 1.15, .9, .6, .06)[j]
                o = q + np.array((rng.normal(0, .8), rng.normal(0, .8), z))
                V += [o - (c * k, s * k, 0), o + (c * k, s * k, 0)]; U += [(.1, j / 4), (.9, j / 4)]
            for j in range(4):
                b = j * 2
                T += [(b, b + 1, b + 2), (b + 1, b + 3, b + 2), (b, b + 2, b + 1), (b + 1, b + 2, b + 3)]
            m.add(V, T, U, f"m{i % 10}", "moss")
    # (a turn about a point high up: what hangs lower swings further)
    m.anim("stir", 48, lambda t: {f"m{k}": (1.1 * W(t, 1, k * .21) + .4 * W(t, 2, k * .37), .9 * W(t, 1, k * .13 + .2) + .3 * W(t, 3, k * .3), 0) for k in range(10)})


def cypress1(m):
    cypress(m, 5, 330)


def cypress2(m):
    cypress(m, 23, 420)


def skiff(m):
    m.mat("plank", "bark", ["#0d0906", "#2a1f15", "#473627", "#614c38"], 91, fine_paint=filth(91, 0, .8))
    m.mat("rope", "cloth", ["#1a140c", "#44361f", "#6c5a3a"], 92)
    m.mat("iron", "worn", IRON, 93)
    rows, inner = [], []
    for x, w, up in ((-46, 11, 2), (-34, 15, .8), (-14, 18, 0), (10, 17, .2), (32, 11.5, 2.4), (47, 1.2, 6.5)):
        out = [(x, w, 11 + up), (x, w * .93, 4 + up * .6), (x, w * .72, -2.6 + up * .3), (x, 0, -3.8 + up * .3), (x, -w * .72, -2.6 + up * .3), (x, -w * .93, 4 + up * .6), (x, -w, 11 + up)]
        k = .9 if w > 2 else .3
        ins = [(x * .985, y * k, z + (0 if abs(y) == w else 1.5)) for x, y, z in out]
        rows.append(out + ins[::-1])
    m._grid([r[::-1] for r in rows], "root", "plank")
    m.box((-47.6, -11.4, .6), (-45.6, 11.4, 13.4), "root", "plank")
    for x, w in ((-26, 14.4), (2, 16), (27, 11)):
        m.box((x - 3.6, -w, 6.4), (x + 3.6, w, 7.8), "root", "plank")
    m.tube([(-40, 6, 9.4, .9), (10, 3, 9.6, .8), (34, 1, 10.2, .8)], "root", "plank", 6); m.tube([(34, 1, 10.2, 1.0), (40, .6, 10.6, 2.9), (49, .2, 11, 2.7)], "root", "plank", 7, flat=.3)
    m.tube([(45, 0, 17.4, .7), (45, 0, 13, .7)], "root", "iron", 6)
    m.anim("still", 1, lambda t: {})


def lantern(m):
    m.mat("iron", "worn", ["#0b0a09", "#25211d", "#443d35", "#686055"], 95)
    m.mat("glass", "plain", ["#ff9a30", "#ffc868", "#fff0c0"], 96, glow=("#ffe0a0", 40))
    m.tube([(0, 0, 0, 4.4), (0, 0, 1.4, 4.4), (0, 0, 2.4, 3.2)], "root", "iron", 14, smooth=False)
    m.tube([(0, 0, 2.4, 2.5), (0, 0, 5, 3.1), (0, 0, 8.4, 2.9), (0, 0, 10.6, 2.0)], "root", "glass", 12, cap=(False, False))
    m.tube([(0, 0, 10.4, 3.6), (0, 0, 11.4, 3.6), (0, 0, 13.4, 1.7), (0, 0, 14.6, 1.9), (0, 0, 15.2, .5)], "root", "iron", 14, smooth=False)
    for k in range(4):
        a = k * math.tau / 4 + .6
        m.tube([(3.7 * math.cos(a), 3.7 * math.sin(a), 1.2, .35), (3.7 * math.cos(a), 3.7 * math.sin(a), 10.8, .35)], "root", "iron", 5)
    m.tube([(0, 3.5 * math.cos(a), 11.2 + 9 * math.sin(a), .28) for a in np.linspace(-.1, math.pi + .1, 11)], "root", "iron", 5)
    m.anim("still", 1, lambda t: {})


PEOPLE = dict(lantern=lantern, joss=joss, ranger=ranger, cypress1=cypress1, cypress2=cypress2, skiff=skiff)


def main():
    args, pic, shots = sys.argv[1:], None, []
    if args[:1] == ["-p"]:
        pic, args = args[1], args[2:]
    os.makedirs(OUT, exist_ok=True)
    if not args or "ranger" in args:
        original()
    for name in args or PEOPLE:
        m = Model(name)
        m.res = 256 if name == "joss" else 128
        PEOPLE[name](m)
        iqm.write(m, OUT, name, f"title/{name}")
        if pic:
            n = len(m.frames)
            shots += [m.preview(i, 420, v) for i, v in ((0, (78, 60)), (n // 4, (78, 20)), (n * 5 // 6, (70, 100)))]
    if pic:
        from PIL import Image
        im = Image.new("RGB", (3 * 424, len(shots) // 3 * 424))
        for i, s in enumerate(shots):
            im.paste(s, (i % 3 * 424, i // 3 * 424))
        im.save(pic)
    if mh.worst:
        print("  out of reach:", mh.worst)


if __name__ == "__main__":
    main()
