#!/usr/bin/env python3
"""The faces beside what people say (src/csqc/speech.qc): qdc/gfx/qdc/who_*.tga.

    python3 tools/make_portraits.py                 all of them
    python3 tools/make_portraits.py -p out.png elder maid     some, and a picture

Every head is a handful of soft shapes melted together, looked at by one ray for each
dot of the picture, and lit by a lamp from the left and the night from the right. Then it
is brought down to Quake's own colours, like everything else.
x is to the right, y up, z towards us; the middle of the head is at 0 and it is about 1 wide.
"""
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "qdc", "gfx", "qdc")
PAL = np.frombuffer(open(os.path.join(HERE, "palette.lmp"), "rb").read()[:768], np.uint8).reshape(256, 3).astype(np.float32)[:224]
SIZE = 160
V = lambda *a: np.array(a, np.float32)


def noise(p, seed=0):
    """Smooth noise in space, 0 to 1."""
    p = p + seed * 17.31
    i = np.floor(p); f = p - i; f = f * f * (3 - 2 * f)
    i = i.astype(np.int64)
    def h(dx, dy, dz):
        n = (i[..., 0] + dx) * 374761393 + (i[..., 1] + dy) * 668265263 + (i[..., 2] + dz) * 1274126177
        n = (n ^ (n >> 13)) * 1103515245
        return ((n ^ (n >> 16)) & 65535).astype(np.float32) / 65535
    x, y, z = f[..., 0], f[..., 1], f[..., 2]
    a = [[h(0, j, k) * (1 - x) + h(1, j, k) * x for j in (0, 1)] for k in (0, 1)]
    return (a[0][0] * (1 - y) + a[0][1] * y) * (1 - z) + (a[1][0] * (1 - y) + a[1][1] * y) * z


def fbm(p, seed=0, n=4):
    s, w = 0, .5
    for k in range(n):
        s = s + w * noise(p * 2 ** k, seed + k); w *= .5
    return s / (1 - .5 ** n)


def ell(p, c, r):
    q = p - V(*c); r = V(*r)
    k0 = np.linalg.norm(q / r, axis=-1); k1 = np.linalg.norm(q / (r * r), axis=-1)
    return k0 * (k0 - 1) / np.maximum(k1, 1e-5)


def cap(p, a, b, ra, rb=None):
    a, b = V(*a), V(*b); rb = ra if rb is None else rb
    d = b - a
    t = np.clip(((p - a) @ d) / (d @ d), 0, 1)
    return np.linalg.norm(p - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)


def join(a, b, k):
    h = np.clip(.5 + .5 * (b - a) / k, 0, 1)
    return b * (1 - h) + a * h - k * h * (1 - h)


def cut(a, b, k):
    return -join(-a, b, k)


# what a spot is made of
SKIN, EYE, HAIR, CLOTH, HAT, METAL, LIP, TOOTH, TRIM, GLOW = range(10)


class Face:
    """The defaults are a plain, tired person of forty."""
    skin = (150, 104, 76)
    iris = (70, 84, 80)
    hair = (52, 36, 24)
    cloth = (62, 46, 30)
    hat_col = (88, 64, 36)
    trim = (110, 84, 44)
    jaw = 1.0            # how wide
    long = 1.0           # how long
    nose = 1.0
    hook = 0.0           # a nose with a bend in it
    brow = 1.0
    gaunt = .4
    old = .4             # lines
    dirt = .4
    lids = .5            # 0 wide open, 1 shut
    eyes = 1.0           # how big
    stubble = 0.0
    beard = None         # (length, width)
    tache = False
    locks = None         # long hair at the sides: how far down
    crop = False         # short hair
    bald = False
    hat = None           # straw, hood, kettle, coif, shawl, black, cap
    burnt = 0.0
    scar = False
    tusks = False
    goggles = False
    pale = 0.0           # drowned
    frown = 0.0          # above 0 cross, below 0 sad
    mouth = 0.0          # above 0 a smile
    turn = -.42
    tilt = .06
    extra_eyes = False
    glow = None
    glow_col = (120, 170, 90)
    blind = False
    collar = False
    view = 1.22          # how much of them is in the picture, and
    up = -.02            # how high up the middle of it is
    white = (176, 156, 116)
    seed = 1

    def __init__(self, **k):
        self.__dict__.update(k)

    def shape(self, p, fine=True):
        """How far to the nearest thing, and which it is."""
        s = self
        ax = np.abs(p[..., 0])
        m = np.stack([ax, p[..., 1], p[..., 2]], -1)          # both sides are alike
        L = s.long
        d = ell(p, (0, .28, -.12), (.76, .80, .86))
        d = join(d, ell(p, (0, -.34 * L, .10), (.55 * s.jaw, .56 * L, .60)), .28)
        d = join(d, ell(m, (.40, -.10, .46), (.21, .15, .21)), .20)                     # cheekbones
        d = join(d, ell(p, (0, -.80 * L, .44), (.20 * s.jaw, .15, .17)), .20)           # chin
        d = cut(d, ell(m, (.50 * s.jaw, -.42 * L, .62), (.17, .26, .20)), .22) if s.gaunt > .1 else d
        inner, outer = .20 - .10 * s.frown, .20 + .09 * s.frown
        d = join(d, cap(m, (.10, inner, .70), (.46, outer, .56), .085 * s.brow + .02, .07), .11)
        d = cut(d, ell(m, (.285, .045, .86), (.17, .115, .20)), .10)
        n = cap(p, (0, .14, .70), (0, -.02, .86 + .07 * s.hook), .055, .075)
        n = join(n, cap(p, (0, -.02, .86 + .07 * s.hook), (0, -.24 * s.nose, .92 * (1 + .05 * s.nose)), .07, .105 * s.nose), .06)
        n = join(n, ell(m, (.095 * s.nose, -.25 * s.nose, .82), (.065, .055, .08)), .05)
        d = join(d, n, .07)
        d = cut(d, ell(m, (.05, -.31 * s.nose, .88), (.032, .03, .05)), .03)
        my = -.50 * L
        bend = my + s.mouth * .22 * ax - .1 * max(0, -s.mouth) * ax
        q = np.stack([p[..., 0], p[..., 1] - bend + my, p[..., 2]], -1)
        d = join(d, ell(p, (0, my, .58), (.26, .17, .16)), .10)
        d = join(d, ell(m, (.82, .02, -.10), (.08, .20, .13)), .06)
        d = join(d, cap(p, (0, -.5, -.12), (0, -1.7, -.25), .40), .16)
        # lines: across the forehead, out from the eyes, down from the nose
        if fine:
            y, z = p[..., 1], p[..., 2]
            front = np.clip(z * 3 - .6, 0, 1)
            wob = noise(p * 4, s.seed) * .8
            d = d + s.old * .013 * front * np.sin(y * 46 + wob * 7 + ax * 3) * np.clip((y - .30) * 6, 0, 1) * np.clip((.85 - y) * 5, 0, 1)
            fold = np.abs(ax - .20 - (-.18 - y) * .42)
            d = d + s.old * .035 * np.exp(-(fold / .028) ** 2) * np.clip((-.18 - y) * 9, 0, 1) * np.clip((y + .62) * 8, 0, 1) * front
            bag = np.hypot((ax - .285) / 1.5, (y + .115) * 1.0)
            d = d + s.old * .016 * np.exp(-((bag - .085) / .02) ** 2) * (y < -.07) * front
            feet = np.exp(-((ax - .52) / .08) ** 2) * np.exp(-((y - .03) / .12) ** 2)
            d = d + s.old * .012 * feet * np.sin(y * 85 + ax * 20)
            d = d + (.004 + .009 * s.old) * (fbm(p * 9, s.seed) - .5) + .006 * (noise(p * 42, s.seed + 3) - .5)
            if s.burnt:
                r = fbm(p * 3.4, s.seed + 9)
                d = d - s.burnt * .14 * np.abs(r - .5) + s.burnt * .006 * np.sin(fbm(p * 3, 4) * 34)
            if s.scar:
                along = np.abs((p[..., 0] - .34) + (y - .05) * .35 + .02 * np.sin(y * 30))
                d = d + .035 * np.exp(-(along / .022) ** 2) * (y < .46) * (y > -.5) * front
        out, what = d, np.full(d.shape, SKIN)

        def put(e, k):
            nonlocal out, what
            what = np.where(e < out, k, what); out = np.minimum(out, e)

        lip = join(ell(q, (0, my + .036, .715), (.19, .036, .055)), ell(q, (0, my - .040, .705), (.155, .045, .060)), .02)
        lip = cut(lip, ell(q, (0, my, .77), (.24, .010, .07)), .012)
        put(lip, LIP)
        er = .135 * s.eyes
        ball = np.linalg.norm(m - V(.285, .035, .66), axis=-1) - er
        put(ball, EYE)
        lid = np.linalg.norm(m - V(.285, .035, .655), axis=-1) - er - .022
        top = .035 + er * (.95 - 1.25 * s.lids) + (ax - .285) * .30 * -s.frown - np.abs(ax - .285) * .25
        put(np.maximum(lid, -(p[..., 1] - top)), SKIN)
        put(np.maximum(lid, p[..., 1] - (.035 - er * .62 + np.abs(ax - .285) * .25)), SKIN)
        if s.extra_eyes:
            for x, y, z, r in ((.22, .50, .60, .07), (.44, .36, .53, .06), (.0, .38, .73, .075)):
                put(np.linalg.norm(m - V(x, y, z), axis=-1) - r, EYE)
        strand = 0
        if fine:
            strand = .03 * (noise(p * V(26, 3, 26), 5) - .5) + .05 * (noise(p * V(9, 1.2, 9), 6) - .5)
        # eyebrows
        if not s.burnt and not s.extra_eyes:
            put(cap(m, (.12, inner + .045, .80), (.48, outer + .075, .635), .040 * s.brow + .008, .024) + strand * .6, HAIR)
        if s.beard:
            bl, bw = s.beard
            b = ell(p, (0, -.72 * L - bl * .34, .42), (.50 * bw, .30 + bl * .5, .32))
            b = join(b, cap(m, (.60, -.12, .16), (.38, -.60, .40), .10, .14), .16)
            b = cut(b, ell(p, (0, my - .005, .82), (.23, .095, .34)), .05)
            put(b + strand * 1.5, HAIR)
        if s.tache or s.beard:
            put(cap(m, (.03, my + .13, .77), (.27, my - .02, .60), .055, .03) + strand, HAIR)
        if s.locks is not None:
            under = s.hat in ("shawl", "coif", "cap", "hood")           # it lies flat beneath a cloth
            hr = ell(p, (0, .30, -.16), (.78, .78, .84)) if under else ell(p, (0, .36, -.18), (.86, .84, .88))
            hr = np.maximum(hr, p[..., 2] - .32 - .5 * np.clip(p[..., 1] - .5, 0, 1) - .16 * ax)
            hr = join(hr, cap(m, (.72, .25, .02), (.74, -s.locks, .06), .15, .10), .12)
            put(hr + strand * (.5 if under else 1.4), HAIR)
        if s.crop:
            hr = np.maximum(ell(p, (0, .34, -.18), (.80, .80, .86)), p[..., 2] - .20 - .9 * np.clip(p[..., 1] - .55, 0, 1))
            put(np.maximum(hr, -(p[..., 1] + .1)) + strand, HAIR)
        # shoulders and what is on them
        c = join(ell(p, (0, -2.05, -.25), (1.65, .75, .75)), ell(p, (0, -1.38, -.12), (.62, .28, .56)), .25)
        if fine:
            c = c + .05 * (fbm(p * V(3, 1.5, 3), 12) - .5) + .018 * np.sin(p[..., 0] * 16 + 9 * noise(p * 2, 3))
        put(c, CLOTH)
        weave = 0
        if fine:
            weave = .006 * np.sin(p[..., 0] * 90) * np.sin(p[..., 1] * 90) + .045 * (fbm(p * 2.6, 21) - .5)
        h = s.hat
        if h == "straw" or h == "black":
            rim = 1.38 if h == "straw" else 1.18
            q2 = p - V(0, .60, -.10)
            rad = np.hypot(q2[..., 0], q2[..., 2])
            droop = .10 * rad ** 2 + (.05 * np.sin(np.arctan2(q2[..., 0], q2[..., 2]) * 3 + 1) if h == "straw" else 0)
            b = np.maximum(np.abs(q2[..., 1] + droop - .06) - .03, rad - rim)
            cr = ell(p, (0, .74, -.12), (.76, .62 if h == "straw" else .80, .80))
            if h == "black":
                cr = np.maximum(cr, p[..., 1] - 1.32)
            cr = np.maximum(cr, -(p[..., 1] - .52))
            if fine and h == "straw":
                ring = .012 * np.sin(rad * 60) + .008 * np.sin(np.arctan2(q2[..., 0], q2[..., 2]) * 70)
                b, cr = b + ring, cr + .014 * np.sin(p[..., 1] * 60)
            put(b * .8, HAT); put(cr, HAT)
            put(np.maximum(ell(p, (0, .74, -.12), (.79, .65 if h == "straw" else .83, .83)), np.abs(p[..., 1] - .66) - .06), TRIM)
        if h in ("hood", "shawl"):
            r = (1.02, 1.12, 1.06) if h == "hood" else (.99, 1.06, 1.04)
            o = join(ell(p, (0, .18, -.16), r), ell(p, (0, -1.05, -.10), (.98, .50, .74)), .35)
            hole = ell(p, (0, -.04, .74), (.70, .86, .78) if h == "hood" else (.66, .84, .70))
            o = cut(o, hole, .05)
            o = np.maximum(o, -ell(p, (0, .16, -.12), (.86, .96, .92)))
            if fine:
                a = np.arctan2(p[..., 0], p[..., 1] - .1)
                o = o + .022 * np.sin(a * 9 + 6 * noise(p * 1.6, 8)) + weave
            put(o * .85, HAT)
        if h == "coif":
            o = np.maximum(ell(p, (0, .34, -.16), (.92, .90, .96)), p[..., 2] - .30 - .75 * np.clip(p[..., 1] - .42, 0, 1))
            o = np.maximum(o, -(p[..., 1] + .25)) + weave
            put(o, HAT)
            put(np.abs(p[..., 2] - .30 - .75 * np.clip(p[..., 1] - .42, 0, 1)) * .8 + np.maximum(np.abs(ell(p, (0, .34, -.16), (.94, .92, .98))) - .02, 0) - .035, TRIM)
        if h == "cap":
            o = np.maximum(ell(p, (0, .44, -.14), (.93, .76, .98)), -(p[..., 1] - .40 - .12 * p[..., 2])) + weave
            put(o, HAT)
        if h == "peak":                       # a little cap with a beak, a crown jammed on it, and a feather
            q2 = p - V(.10, .70, -.12)
            o = np.maximum(ell(q2, (0, .02, 0), (.70, .62, .74)), -(q2[..., 1] + .02))
            o = join(o, cap(q2, (0, .45, -.05), (-.22, .92, -.30), .26, .05), .16)
            o = join(o, ell(q2, (0, .02, .66), (.40, .055, .52)), .06) + weave
            put(o, HAT)
            rad = np.hypot(q2[..., 0], q2[..., 2]); a = np.arctan2(q2[..., 0], q2[..., 2])
            a = (a + np.pi / 9) % (np.pi / 4.5) - np.pi / 9
            put(np.maximum(np.abs(rad - .72) - .030, np.abs(q2[..., 1] - .12) - .055), TRIM)
            put(cap(np.stack([a * rad, q2[..., 1], rad], -1), (0, .15, .72), (0, .40, .75), .075, .012), TRIM)
            put(cap(q2, (.62, .10, .20), (.95, .62, -.05), .045, .11) * .9, GLOW)
            put(cap(q2, (.95, .62, -.05), (.80, 1.0, -.45), .11, .02) * .9, GLOW)
        if s.collar:                          # lace, lying flat
            a = np.arctan2(p[..., 0], p[..., 2] + .1)
            put(np.maximum(join(ell(p, (0, -1.44, -.12), (.74, .38, .66)), ell(p, (0, -2.0, -.25), (1.30, .82, .80)), .2) - .035, -(p[..., 1] + 1.62 + .06 * np.abs(np.sin(a * 6)) - .30 * np.abs(p[..., 0]))), TOOTH)
        if h == "kettle":
            q2 = p - V(0, .50, -.10)
            rad = np.hypot(q2[..., 0], q2[..., 2])
            b = np.maximum(np.abs(q2[..., 1] + .34 * np.clip(rad - .7, 0, 1) - .02) - .025, rad - 1.22)
            cr = np.maximum(ell(p, (0, .50, -.12), (.88, .74, .94)), -(p[..., 1] - .48))
            put(b * .8, METAL); put(cr, METAL)
            a = np.arctan2(q2[..., 0], q2[..., 2]); a = (a + np.pi / 16) % (np.pi / 8) - np.pi / 16
            put(np.sqrt((a * rad) ** 2 + (q2[..., 1] - .07) ** 2 + (rad - .90) ** 2) - .045, METAL)
            put(cap(m, (.80, .40, .05), (.42, -.86, .38), .04), TRIM)
            put(np.maximum(ell(p, (0, -1.20, -.05), (.80, .46, .72)) + (.02 * np.sin(p[..., 0] * 42) * np.sin(p[..., 1] * 42) if fine else 0), -1), METAL)
        if s.tusks:
            put(cap(m, (.24, my - .06, .70), (.36, my + .30, .92), .075, .018), TOOTH)
            put(cap(m, (.09, my - .02, .74), (.10, my + .07, .80), .035, .02), TOOTH)
        if s.goggles:
            g = m - V(.29, .055, .80)
            rr = np.hypot(g[..., 0], g[..., 1])
            put(np.maximum(np.abs(rr - .19) - .035, np.abs(g[..., 2]) - .10), TRIM)
            put(np.maximum(rr - .17, np.abs(g[..., 2] - .03) - .02), GLOW)
            put(cap(m, (0, .09, .88), (.14, .07, .86), .03), TRIM)
            put(cap(m, (.46, .06, .74), (.86, .08, .0), .05), HAT)
        return out, what


def turned(a, b):
    ca, sa, cb, sb = np.cos(a), np.sin(a), np.cos(b), np.sin(b)
    return np.array([[ca, 0, sa], [0, 1, 0], [-sa, 0, ca]], np.float32) @ np.array([[1, 0, 0], [0, cb, -sb], [0, sb, cb]], np.float32)


def colours(f, p, what, look):
    """What colour everything is at these places. look: which way the eyes are turned."""
    ax, y, z = np.abs(p[:, 0]), p[:, 1], p[:, 2]
    rgb = np.zeros((len(p), 3), np.float32)
    grime = fbm(p * 2.6, f.seed + 40)
    fleck = noise(p * 30, f.seed + 41)
    sk = np.tile(V(*f.skin), (len(p), 1))
    flush = np.exp(-((ax / .24) ** 2 + ((y + .20) / .16) ** 2)) + .8 * np.exp(-(((ax - .44) / .2) ** 2 + ((y + .18) / .15) ** 2))
    sk *= 1 + flush[:, None] * V(.20, -.10, -.14) * (1 - f.pale)
    socket = np.exp(-(((ax - .29) / .19) ** 2 + ((y - .02) / .15) ** 2))
    sk *= 1 - socket[:, None] * V(.34, .40, .34) * (.5 + .6 * f.old)
    if f.stubble:
        jawl = np.clip((-.24 - y) * 5 + (ax - .3) * 1.4, 0, 1) * (z > -.1)
        sk *= 1 - (jawl * f.stubble * (.40 + .30 * (fleck > .55)))[:, None] * V(1, .92, .85)
    sk = sk * (1 - f.pale * .4) + V(96, 112, 108) * f.pale * .4 * (sk.mean(1, keepdims=True) / 95)
    sk *= (.86 + .3 * fbm(p * 7, 31))[:, None]
    sk *= 1 - (np.clip((grime - .46) * 5, 0, 1) * f.dirt * .62)[:, None] * V(.85, .95, 1)
    if f.old > .6:
        sk *= 1 - (np.clip((noise(p * 8, 77) - .72) * 8, 0, 1) * .30)[:, None]
    if f.burnt:
        r = fbm(p * 3.4, f.seed + 9)
        k = np.clip((r - .38) * 6, 0, 1)[:, None] * f.burnt
        sk = sk * (1 - k) + (V(118, 44, 30) * (.55 + .8 * fbm(p * 9, 5)[:, None])) * k
    if f.scar:
        along = np.abs((p[:, 0] - .34) + (y - .05) * .35 + .02 * np.sin(y * 30))
        k = (np.exp(-(along / .03) ** 2) * (y < .46) * (y > -.5) * (z > .2))[:, None]
        sk = sk * (1 - .7 * k) + V(172, 104, 86) * .7 * k
    hair = V(*f.hair) * (.55 + .95 * noise(p * V(30, 3, 30), 5))[:, None]
    # eyes: looking at us
    er = .135 * f.eyes
    c = np.stack([np.sign(p[:, 0]) * .285, np.full(len(p), .035), np.full(len(p), .66)], -1)
    n0 = (p - c) / er
    off = np.arccos(np.clip(n0 @ look, -1, 1))
    eyec = np.where((off < .24)[:, None], V(6, 5, 5), np.where((off < .56)[:, None], V(*f.iris) * (.65 + 1.0 * np.clip(off / .56, 0, 1))[:, None], V(132, 112, 92) * (1 - .35 * np.clip(off - .7, 0, 1))[:, None]))
    eyec = np.where(((off > .50) & (off < .60))[:, None], V(22, 18, 16), eyec)
    if f.blind:
        eyec = V(128, 124, 116) * (.75 + .3 * noise(p * 14, 4))[:, None] * np.where((off < .56)[:, None], V(.86, .92, .95), 1)
    if f.extra_eyes:
        eyec = np.where((np.linalg.norm(n0, axis=1) > 1.3)[:, None], V(24, 10, 34) + 130 * np.clip(noise(p * 26, 2) - .55, 0, 1)[:, None] * V(1, .5, 1.3), eyec)
    if f.glow:
        eyec = np.where((off < .56)[:, None] | (np.linalg.norm(n0, axis=1) > 1.3)[:, None], V(*f.glow), eyec)
    thread = (.80 + .28 * noise(p * V(60, 8, 60), 9) + .25 * (grime - .5))[:, None]
    for k, col in ((SKIN, sk), (EYE, eyec), (HAIR, hair), (CLOTH, V(*f.cloth) * thread), (HAT, V(*f.hat_col) * thread),
                   (METAL, V(86, 84, 84) * (.65 + .7 * fbm(p * 5, 14))[:, None] * np.where((fbm(p * 4, 15) > .56)[:, None], V(1.05, .72, .5), 1)),
                   (LIP, sk * V(.92, .66, .62)), (TOOTH, V(*f.white) * (.6 + .6 * noise(p * 14, 3))[:, None]),
                   (TRIM, V(*f.trim) * thread), (GLOW, V(*(f.glow or f.glow_col)) * 1.0)):
        rgb = np.where((what == k)[:, None], col, rgb)
    return rgb


def draw(f, n=SIZE, ss=2):
    n2 = n * ss
    R = turned(f.turn, f.tilt).T                      # the world, as the head sees it
    X, Y = np.meshgrid((np.arange(n2) + .5) / n2 * 2 - 1, 1 - (np.arange(n2) + .5) / n2 * 2)
    view = f.view
    eye = V(0, f.up, 7.0)
    rd = np.stack([X * view / 6.2, Y * view / 6.2, -np.ones_like(X)], -1).astype(np.float32).reshape(-1, 3)
    rd /= np.linalg.norm(rd, axis=1, keepdims=True)
    ro, rd = eye @ R.T, rd @ R.T
    t = np.full(len(rd), 5.0, np.float32)
    live, hit = np.arange(len(rd)), np.zeros(len(rd), bool)
    for i in range(80):
        d, _ = f.shape(ro + rd[live] * t[live, None], i > 8)
        t[live] += d * .75
        done = np.abs(d) < .0025
        hit[live[done]] = True
        live = live[~done & (t[live] < 9)]
        if not len(live):
            break
    hit[live[t[live] < 8.5]] = True
    I = np.where(hit)[0]
    p = ro + rd[I] * t[I, None]
    _, what = f.shape(p)
    e = .006
    g = np.stack([f.shape(p + V(*(e * (k == j) for j in range(3))))[0] - f.shape(p - V(*(e * (k == j) for j in range(3))))[0] for k in range(3)], -1)
    nn = g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-6)
    ao = np.zeros(len(I), np.float32)
    for k, h in enumerate((.04, .10, .22, .42)):
        ao += np.clip(h - f.shape(p + nn * h, False)[0], 0, 1) * (3.2, 2.2, 1.3, .7)[k]
    ao = np.exp(-ao * 1.25)
    key, rim = V(-.62, .62, .62), V(.86, .22, -.38)
    key, rim = key / np.linalg.norm(key) @ R.T, rim / np.linalg.norm(rim) @ R.T
    sh, st = np.ones(len(I), np.float32), .05
    for _ in range(14):
        d = f.shape(p + nn * .02 + key * st, False)[0]
        sh = np.minimum(sh, np.clip(.5 + 7 * d / st, 0, 1)); st *= 1.32

    rgb = colours(f, p, what, (eye @ R.T) / 7.0)

    # and the light on it
    face_us = np.clip(-(nn * rd[I]).sum(1), 0, 1)
    lam = np.clip(nn @ key, 0, 1) * sh
    wrap = np.clip((nn @ key + .35) / 1.35, 0, 1) * (what == SKIN) * .22
    rl = np.clip(nn @ rim, 0, 1) * (1 - face_us) ** 1.0
    hv = key - rd[I]; hv /= np.linalg.norm(hv, axis=1, keepdims=True)
    sp = np.clip((nn * hv).sum(1), 0, 1)
    shine = np.select([what == EYE, what == METAL, what == GLOW, what == LIP, what == SKIN], [2.4 * sp ** 120, .9 * sp ** 26, 1.1 * sp ** 90, .16 * sp ** 20, .13 * sp ** 14], .04 * sp ** 10) * np.maximum(sh, .35)
    light = lam[:, None] * V(1.42, 1.18, .94) + wrap[:, None] * V(1.1, .72, .55) + (.17 * ao)[:, None] * V(.85, .95, 1.15) + (rl * 1.0)[:, None] * V(.45, .62, .86)
    col = rgb * light * (.45 + .55 * ao)[:, None] + 255 * shine[:, None] * V(1, .86, .66)
    if f.glow:
        c = np.stack([np.sign(p[:, 0]) * .285, np.full(len(I), .035), np.full(len(I), .66)], -1)
        n0 = (p - c) / (.135 * f.eyes)
        off = np.arccos(np.clip(n0 @ (eye @ R.T) / 7.0, -1, 1))
        lit = ((what == GLOW) | ((what == EYE) & ((off < .56) | (np.linalg.norm(n0, axis=1) > 1.3))))[:, None]
        col = np.where(lit, np.maximum(col, V(*f.glow) * .95), col)
    img = np.zeros((n2 * n2, 3), np.float32)
    yy = Y.reshape(-1)
    xx = X.reshape(-1)
    smoke = fbm(np.stack([xx * 2.4, yy * 2.4, xx * 0], -1).astype(np.float32), 60 + f.seed)
    img[:] = (V(46, 32, 22) * (np.clip(1.25 - np.hypot(xx + .45, yy - .3) * .85, .12, 1) * (.5 + .8 * smoke))[:, None])
    img[I] = col
    img = img.reshape(n, ss, n, ss, 3).mean((1, 3))
    # darker towards the corners, then Quake's colours, with just a little dither
    gy, gx = np.mgrid[0:n, 0:n] / (n / 2) - 1
    img *= (1 - .42 * np.clip(gx ** 2 + gy ** 2 - .45, 0, 1.3))[..., None]
    img = 255 * np.clip(img / 255, 0, 1) ** .88
    bayer = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], np.float32)
    img += (np.tile(bayer, (n // 4 + 1, n // 4 + 1))[:n, :n, None] / 16 - .47) * 9
    w = V(.9, 1.1, .8)
    flat = img.reshape(-1, 3) * w
    best = (((flat[:, None] - PAL[None] * w) ** 2).sum(-1)).argmin(1)
    return Image.fromarray(PAL[best].reshape(n, n, 3).astype(np.uint8))


# The names are who_<place><kind>: h Hallowmere, m Marrowby (FOLK_* in defs.qc), v the vendors, f the high ground,
# n Skarhold, a Emberley, p Lastwater
WHO = dict(
    h1=Face(hat="straw", hat_col=(134, 102, 56), trim=(70, 40, 26), stubble=.8, old=.6, dirt=.6, nose=1.15, skin=(158, 106, 74), jaw=1.08, seed=3),
    h2=Face(hat="coif", hat_col=(142, 128, 108), trim=(96, 74, 56), locks=.7, hair=(96, 46, 22), jaw=.90, brow=.55, nose=.84, old=.22, gaunt=0, lids=.35, eyes=1.1, frown=-.4, skin=(172, 122, 94), cloth=(56, 62, 74), iris=(64, 92, 70), seed=5, turn=.38),
    h3=Face(hat="hood", hat_col=(70, 50, 32), gaunt=1, old=.75, skin=(140, 108, 86), long=1.08, lids=.6, frown=-.3, cloth=(54, 38, 24), nose=1.0, dirt=.3, bald=True, seed=7, turn=-.30, tilt=.14),
    h4=Face(hat="kettle", trim=(64, 42, 24), stubble=.5, tache=True, hair=(70, 44, 24), scar=True, frown=.7, jaw=1.12, brow=1.2, old=.5, cloth=(96, 34, 22), seed=9, turn=.40),
    h5=Face(bald=True, locks=.95, beard=(1.6, 1.0), hair=(112, 108, 102), old=1, gaunt=1, skin=(148, 112, 88), brow=1.35, hook=1, nose=1.12, lids=.55, cloth=(40, 58, 52), iris=(110, 130, 140), dirt=.2, seed=11),
    m1=Face(hat="straw", hat_col=(58, 66, 58), trim=(36, 34, 30), stubble=.6, old=.75, pale=.5, gaunt=.9, nose=1.2, hook=.6, skin=(140, 108, 84), cloth=(46, 54, 48), lids=.45, dirt=.8, frown=.3, seed=13, turn=.44),
    m2=Face(hat="shawl", hat_col=(66, 78, 78), locks=.5, hair=(46, 34, 26), jaw=.9, nose=.9, brow=.6, old=.45, pale=.6, eyes=1.12, lids=.3, frown=-.6, skin=(160, 124, 102), cloth=(60, 60, 60), seed=15),
    m3=Face(hat="hood", hat_col=(38, 38, 44), gaunt=1, old=.9, pale=.7, eyes=1.18, lids=.12, long=1.12, jaw=.86, skin=(150, 126, 104), cloth=(34, 32, 36), iris=(120, 120, 110), dirt=.15, mouth=.35, seed=17, turn=.22),
    m4=Face(hat="kettle", trim=(40, 40, 36), beard=(.35, 1.0), hair=(48, 40, 32), old=.6, pale=.45, frown=.5, brow=1.25, jaw=1.1, dirt=.7, cloth=(38, 48, 50), seed=19, turn=-.5),
    m5=Face(old=.95, pale=.4, gaunt=.7, crop=True, hair=(120, 116, 108), jaw=.95, brow=.8, hook=.5, lids=.5, frown=.35, skin=(156, 120, 98), cloth=(50, 26, 28), trim=(130, 104, 50), seed=21, turn=-.34, tilt=0.0, locks=.35),
    m6=Face(hat="black", hat_col=(30, 27, 27), trim=(52, 44, 34), gaunt=1, long=1.15, old=.85, pale=.5, lids=.7, skin=(142, 116, 94), cloth=(32, 30, 28), nose=1.15, dirt=.7, frown=-.5, stubble=.4, seed=23, turn=.35),
    m7=Face(bald=True, burnt=1, old=.7, lids=.35, skin=(134, 76, 54), cloth=(28, 24, 22), iris=(150, 160, 160), dirt=1, gaunt=.8, jaw=1.05, seed=25, turn=-.46, mouth=.3),
    m8=Face(hat="shawl", hat_col=(26, 26, 32), pale=.9, old=.8, gaunt=1, lids=.4, eyes=1.1, frown=-1, skin=(158, 134, 116), cloth=(28, 28, 36), iris=(96, 118, 128), jaw=.86, dirt=.1, locks=.4, hair=(130, 128, 126), seed=27, turn=.30),
    f10=Face(hat="hood", hat_col=(52, 58, 38), crop=True, hair=(92, 88, 80), old=.6, pale=.35, gaunt=.95, scar=True, brow=.95, jaw=1.0, nose=1.05, hook=.3, lids=.2, eyes=1.05, frown=.6, dirt=.95, skin=(150, 112, 86), cloth=(58, 64, 40), trim=(70, 70, 60), iris=(96, 110, 92), seed=41, turn=-.38),
    f11=Face(hat="cap", hat_col=(74, 66, 56), locks=.5, hair=(168, 142, 96), old=0, pale=.75, gaunt=.35, jaw=.80, brow=.4, nose=.68, lids=.1, eyes=1.28, frown=-.7, mouth=.1, skin=(176, 138, 112), cloth=(70, 62, 52), iris=(150, 160, 164), dirt=.6, seed=43, turn=.26),
    v1=Face(bald=True, tusks=True, jaw=1.30, brow=2.1, frown=1, eyes=.74, lids=.45, nose=1.3, old=.7, gaunt=0, dirt=.9, skin=(104, 84, 66), cloth=(56, 36, 22), iris=(150, 90, 30), stubble=.3, scar=True, seed=29, turn=-.36),
    v2=Face(hat="hood", hat_col=(62, 34, 74), extra_eyes=True, pale=.8, gaunt=1, long=1.14, jaw=.82, nose=.70, brow=.5, eyes=1.1, lids=.2, skin=(140, 112, 130), cloth=(42, 26, 54), glow=(214, 122, 235), old=.3, dirt=0, seed=31, turn=.32),
    v3=Face(goggles=True, crop=True, hair=(150, 144, 130), tache=True, old=.9, gaunt=.8, skin=(150, 116, 84), cloth=(46, 56, 34), hat_col=(64, 42, 26), trim=(150, 112, 50), glow=(120, 200, 80), nose=1.2, mouth=.3, seed=33, turn=-.32),
    v4=Face(hat="straw", hat_col=(84, 62, 38), trim=(40, 28, 20), beard=(.8, .9), hair=(88, 54, 30), old=.6, dirt=.9, nose=1.1, skin=(150, 100, 70), cloth=(74, 48, 28), mouth=.4, seed=35, turn=.42),
    v5=Face(hat="shawl", hat_col=(40, 34, 48), locks=.6, hair=(140, 136, 130), old=1, gaunt=1, hook=1, nose=1.25, lids=.55, mouth=.5, skin=(144, 116, 96), cloth=(48, 36, 50), jaw=.92, dirt=.5, seed=37, turn=-.4),
    v6=Face(hat="cap", hat_col=(52, 72, 74), locks=.75, hair=(58, 46, 38), pale=.5, old=.55, skin=(160, 122, 98), cloth=(40, 62, 64), frown=.3, lids=.45, jaw=1.02, stubble=0, dirt=.7, seed=39, turn=.36),
    m24=Face(hat="straw", hat_col=(96, 104, 84), trim=(50, 66, 60), beard=(.9, 1.2), hair=(150, 148, 140), old=.9, gaunt=.35, nose=1.3, brow=1.05, lids=.72, mouth=.6, frown=-.2, skin=(160, 104, 78), cloth=(52, 68, 62), iris=(96, 130, 136), dirt=.6, seed=119, turn=.34),
    # Skarhold, on the mountain
    n12=Face(locks=1.0, hair=(150, 126, 84), jaw=1.02, brow=1.0, nose=.95, old=.6, gaunt=.35, scar=True, frown=.55, lids=.35, skin=(168, 118, 90), cloth=(44, 60, 86), iris=(120, 150, 170), trim=(170, 126, 60), dirt=.25, seed=51, turn=-.34, tilt=.02),
    n13=Face(blind=True, bald=True, beard=(1.7, .85), hair=(150, 146, 138), old=1, gaunt=1, lids=.25, eyes=1.05, iris=(168, 172, 172), brow=1.3, hook=.7, nose=1.1, skin=(146, 110, 88), cloth=(52, 48, 46), dirt=.3, long=1.08, scar=True, seed=53, turn=.36, tilt=.10),
    n14=Face(hat="shawl", hat_col=(86, 40, 34), locks=.8, hair=(112, 52, 24), jaw=.86, brow=.6, nose=.88, old=.3, lids=.3, eyes=1.12, mouth=.5, skin=(172, 124, 98), cloth=(60, 52, 40), iris=(76, 110, 84), dirt=.2, seed=55, turn=.30),
    n15=Face(hat="cap", hat_col=(82, 72, 60), beard=(.7, 1.1), hair=(72, 54, 38), old=.8, scar=True, frown=.4, brow=1.3, nose=1.15, jaw=1.1, gaunt=.7, skin=(150, 100, 74), cloth=(74, 60, 46), iris=(90, 110, 120), dirt=.8, seed=57, turn=-.44),
    n16=Face(hat="hood", hat_col=(60, 66, 46), stubble=.7, crop=True, hair=(60, 42, 28), old=.25, pale=.6, gaunt=.8, lids=.08, eyes=1.16, frown=-.8, brow=.7, skin=(162, 120, 96), cloth=(56, 62, 40), iris=(100, 120, 110), dirt=.8, seed=59, turn=.24),
    n1=Face(hat="kettle", trim=(120, 88, 40), beard=(1.0, 1.05), hair=(120, 60, 28), old=.45, brow=1.2, frown=.35, jaw=1.12, nose=1.1, skin=(166, 112, 82), cloth=(56, 62, 70), dirt=.5, seed=61, turn=-.40),
    n2=Face(hat="coif", hat_col=(112, 104, 92), trim=(120, 88, 44), locks=.9, hair=(156, 128, 80), jaw=.94, brow=.7, nose=.9, old=.35, lids=.4, frown=.1, skin=(172, 124, 98), cloth=(62, 70, 84), seed=63, turn=.40),
    # Emberley, under the dragon
    a17=Face(hat="coif", hat_col=(88, 80, 72), trim=(120, 92, 50), locks=.4, hair=(120, 112, 104), old=.85, gaunt=.7, hook=.4, brow=.9, lids=.4, frown=.5, jaw=.92, skin=(156, 114, 90), cloth=(74, 34, 28), iris=(80, 90, 80), dirt=.6, seed=65, turn=-.32),
    a18=Face(hat="straw", hat_col=(70, 54, 38), trim=(40, 26, 18), stubble=.9, old=.7, frown=-.6, lids=.45, nose=1.15, gaunt=.8, skin=(150, 100, 74), cloth=(80, 72, 60), dirt=1, seed=67, turn=.42),
    a19=Face(crop=True, hair=(60, 50, 42), old=.6, gaunt=.95, eyes=1.12, lids=.12, long=1.1, jaw=.88, frown=-.3, mouth=.2, skin=(156, 120, 98), cloth=(26, 24, 26), iris=(130, 140, 120), dirt=.4, burnt=.25, seed=69, turn=-.26, tilt=.0),
    a20=Face(locks=.2, hair=(38, 26, 18), jaw=1.0, brow=.95, nose=1.0, old=.3, gaunt=.25, frown=.6, lids=.4, skin=(150, 98, 72), cloth=(80, 50, 32), iris=(70, 60, 44), dirt=1, seed=71, turn=.34),
    a21=Face(crop=True, hair=(120, 84, 48), old=.05, gaunt=.4, jaw=.86, brow=.6, nose=.85, eyes=1.2, lids=.15, frown=-.5, skin=(172, 128, 102), cloth=(62, 64, 74), iris=(90, 120, 150), dirt=.5, seed=73, turn=-.42),
    # Lastwater, where the sea was
    p32=Face(hat="black", hat_col=(38, 44, 56), trim=(150, 112, 50), locks=.45, hair=(134, 126, 114), old=.75, gaunt=.4, hook=.5, brow=.9, lids=.45, frown=.6, jaw=.98, skin=(164, 116, 90), cloth=(34, 44, 62), iris=(96, 120, 130), dirt=.3, seed=87, turn=-.36),
    p33=Face(hat="cap", hat_col=(70, 58, 46), beard=(.8, 1.1), hair=(140, 132, 118), old=.85, gaunt=.4, nose=1.25, brow=1.15, lids=.5, mouth=.4, skin=(156, 98, 72), cloth=(66, 60, 50), dirt=1, seed=89, turn=.40),
    p34=Face(hat="shawl", hat_col=(58, 46, 58), locks=.5, hair=(150, 146, 140), old=1, gaunt=.8, hook=.8, nose=1.15, lids=.5, eyes=1.05, frown=-.4, mouth=.4, jaw=.9, skin=(158, 118, 94), cloth=(52, 40, 48), iris=(110, 124, 110), dirt=.35, seed=91, turn=.30),
    p35=Face(bald=True, locks=.8, beard=(1.5, .8), hair=(158, 154, 146), old=1, gaunt=1, eyes=1.22, lids=.08, long=1.1, hook=.4, frown=-.6, mouth=.3, skin=(166, 122, 100), cloth=(70, 74, 72), iris=(150, 170, 176), dirt=.6, seed=93, turn=-.28, tilt=.12),
    v12=Face(hat="coif", hat_col=(140, 130, 112), trim=(90, 100, 104), locks=.6, hair=(120, 78, 42), old=.45, gaunt=0, jaw=1.08, brow=.7, nose=.95, lids=.4, mouth=.5, skin=(176, 120, 92), cloth=(76, 60, 48), dirt=.3, seed=95, turn=.36),
    v13=Face(crop=True, hair=(70, 60, 48), tache=True, stubble=.9, old=.6, scar=True, gaunt=.6, hook=.5, nose=1.15, lids=.55, mouth=.7, skin=(152, 98, 72), cloth=(48, 56, 60), iris=(90, 110, 100), dirt=.9, seed=97, turn=-.40),
    v14=Face(hat="hood", hat_col=(30, 22, 36), extra_eyes=True, pale=1, gaunt=1, long=1.16, jaw=.84, nose=.8, brow=.6, eyes=1.1, lids=.1, mouth=1, skin=(150, 126, 118), cloth=(26, 20, 30), trim=(110, 90, 50), glow=(222, 176, 70), old=.6, dirt=.1, seed=99, turn=.30),
    v15=Face(hat="straw", hat_col=(120, 94, 56), trim=(96, 40, 26), stubble=.6, locks=.3, hair=(120, 66, 30), old=.35, gaunt=.2, eyes=1.14, lids=.1, frown=-.7, mouth=.6, nose=1.05, skin=(176, 118, 86), cloth=(76, 66, 40), dirt=.7, seed=101, turn=-.36),
    # The Goose & Gallows (src/ssqc/tavern.qc)
    t50=Face(crop=True, hair=(60, 44, 32), beard=(.7, 1.3), old=.5, gaunt=0, jaw=1.28, brow=1.35, nose=1.4, hook=.4, scar=True, lids=.62, frown=.45, skin=(164, 104, 78), cloth=(56, 44, 34), dirt=.7, seed=103, turn=-.34),
    t51=Face(hat="cap", hat_col=(112, 44, 40), trim=(150, 116, 52), locks=.7, hair=(150, 92, 44), tache=True, stubble=.3, old=.3, gaunt=.6, jaw=.9, brow=.7, nose=1.1, lids=.4, frown=-.3, mouth=.7, skin=(174, 124, 96), cloth=(92, 38, 44), iris=(96, 130, 110), dirt=.3, seed=105, turn=.36),
    t52=Face(hat="coif", hat_col=(126, 112, 92), trim=(96, 76, 50), locks=.6, hair=(110, 66, 40), old=.6, gaunt=.75, brow=.75, nose=.95, lids=.72, eyes=1.02, frown=-.45, jaw=.94, skin=(158, 114, 92), cloth=(80, 54, 40), dirt=.5, seed=107, turn=-.38),
    t53=Face(locks=.9, hair=(120, 116, 118), old=.7, gaunt=.45, hook=.55, brow=.85, nose=1.0, lids=.5, frown=.25, mouth=.55, jaw=.94, skin=(170, 124, 100), cloth=(86, 20, 34), trim=(170, 130, 60), iris=(120, 146, 120), dirt=.05, seed=109, turn=.34),
    t54=Face(hat="hood", hat_col=(66, 56, 40), old=.55, gaunt=.2, nose=1.2, stubble=.9, lids=.35, eyes=1.08, mouth=.95, frown=-.5, jaw=1.04, skin=(170, 112, 84), cloth=(58, 48, 34), dirt=.6, seed=111, turn=-.30),
    t55=Face(crop=True, hair=(70, 52, 36), stubble=1, old=.6, gaunt=.4, nose=1.25, brow=1.1, lids=.65, frown=.6, scar=True, skin=(158, 98, 72), cloth=(60, 52, 40), dirt=1, seed=113, turn=.40),
    # Alatreon, who is wherever he likes
    x22=Face(hat="hood", hat_col=(38, 74, 34), locks=.55, hair=(96, 62, 32), stubble=.55, old=.22, gaunt=.35, jaw=.98, brow=.85, nose=.95, eyes=1.05, lids=.3, frown=-.15, mouth=.75, skin=(172, 122, 92), cloth=(56, 66, 36), trim=(120, 92, 48), iris=(84, 140, 84), dirt=.25, seed=85, turn=.36),
    # The Prince of Mirkwood, who is wherever there is an audience
    x23=Face(hat="peak", view=1.42, up=.22, hat_col=(222, 40, 34), trim=(226, 172, 52), glow_col=(70, 170, 235), collar=True, white=(236, 232, 220), locks=.45, hair=(222, 162, 70), tache=True, old=0, gaunt=0, dirt=0, long=1.14, jaw=.92, brow=.55, nose=1.5, eyes=1.32, lids=-.05, frown=-.55, mouth=1.1, skin=(214, 152, 120), cloth=(36, 150, 56), iris=(70, 130, 190), seed=131, turn=.36, tilt=-.06),
    # The Priory of Saint Hush, on the Clints
    c25=Face(bald=True, locks=.35, hair=(196, 190, 176), old=1, gaunt=.7, hook=.5, nose=1.1, brow=1.1, lids=.55, frown=-.25, mouth=.25, long=1.06, skin=(164, 122, 98), cloth=(150, 142, 122), iris=(110, 134, 146), dirt=.05, seed=141, turn=-.34, tilt=.06),
    c26=Face(hat="hood", hat_col=(94, 84, 68), beard=(.6, 1.15), hair=(110, 96, 78), old=.8, gaunt=.3, nose=1.3, brow=1.2, lids=.5, frown=.35, mouth=.3, jaw=1.14, scar=True, skin=(158, 104, 76), cloth=(98, 88, 72), iris=(94, 116, 110), dirt=.6, seed=143, turn=.38),
    c27=Face(bald=True, locks=.25, hair=(120, 72, 36), old=.45, gaunt=0, nose=1.2, brow=.8, lids=.42, frown=-.7, mouth=.95, jaw=1.22, eyes=.96, skin=(186, 116, 88), cloth=(128, 104, 78), iris=(100, 86, 50), dirt=.3, seed=145, turn=-.36),
    c28=Face(hat="hood", hat_col=(92, 104, 84), old=.6, gaunt=.9, pale=.4, long=1.12, jaw=.88, nose=.95, hook=.3, lids=.65, frown=-.3, mouth=.2, skin=(158, 120, 98), cloth=(96, 110, 88), iris=(96, 130, 104), dirt=.15, seed=147, turn=.30, tilt=.10),
    c29=Face(crop=True, hair=(150, 88, 40), old=0, gaunt=.15, jaw=.84, brow=.45, nose=.76, eyes=1.26, lids=.1, frown=-.6, mouth=.8, skin=(184, 134, 106), cloth=(156, 148, 128), iris=(90, 130, 90), dirt=.3, seed=149, turn=-.40),
    c30=Face(hat="hood", hat_col=(140, 128, 104), old=.7, gaunt=.6, lids=.8, brow=.9, nose=1.05, frown=0, mouth=.05, skin=(156, 116, 92), cloth=(140, 128, 104), dirt=.2, seed=151, turn=.32, tilt=.08),
    v16=Face(hat="hood", hat_col=(134, 122, 98), beard=(.4, 1.1), hair=(140, 96, 52), old=.5, gaunt=0, jaw=1.25, nose=1.35, brow=.9, lids=.4, frown=-.5, mouth=.8, skin=(186, 118, 90), cloth=(130, 116, 92), dirt=.2, seed=153, turn=-.36),
    v17=Face(hat="hood", hat_col=(84, 92, 74), old=.85, gaunt=1, long=1.1, jaw=.88, nose=1.2, hook=.8, brow=1, lids=.15, eyes=1.16, frown=-.2, mouth=.3, stubble=.4, skin=(152, 112, 88), cloth=(84, 92, 74), dirt=.6, seed=155, turn=.36),
    v7=Face(locks=.6, hair=(28, 24, 24), old=.55, gaunt=.6, burnt=.35, lids=.4, frown=.5, brow=1.0, jaw=.96, skin=(158, 108, 82), cloth=(70, 44, 28), iris=(96, 160, 190), dirt=.8, seed=75, turn=.34),
    v9=Face(hat="cap", hat_col=(110, 104, 94), beard=(1.3, 1.25), hair=(84, 70, 54), old=.55, gaunt=0, jaw=1.2, brow=1.2, nose=1.25, mouth=.6, lids=.5, skin=(170, 108, 80), cloth=(78, 66, 54), dirt=.6, seed=77, turn=-.38),
    v10=Face(hat="shawl", hat_col=(48, 34, 30), locks=.4, hair=(90, 70, 50), old=.7, gaunt=.5, frown=-.2, lids=.5, mouth=.2, jaw=.95, skin=(154, 106, 80), cloth=(66, 40, 34), dirt=1, seed=79, turn=.38),
    v11=Face(hat="black", hat_col=(44, 36, 30), trim=(110, 60, 30), tache=True, stubble=.8, hair=(48, 36, 26), old=.6, gaunt=.8, nose=1.2, hook=.6, mouth=.7, lids=.3, eyes=1.08, skin=(152, 104, 76), cloth=(48, 44, 40), dirt=.9, seed=81, turn=-.36),
)


def main():
    args, pic = sys.argv[1:], None
    if args[:1] == ["-p"]:
        pic, args = args[1], args[2:]
    shots = []
    for k in args or WHO:
        im = draw(WHO[k])
        im.save(os.path.join(OUT, f"who_{k}.tga"))
        shots.append(im)
        print("who_" + k)
    if pic:
        cols = min(5, len(shots))
        sh = Image.new("RGB", (cols * 324, (len(shots) + cols - 1) // cols * 324))
        for i, s in enumerate(shots):
            sh.paste(s.resize((320, 320), 0), (i % cols * 324, i // cols * 324))
        sh.save(pic)


if __name__ == "__main__":
    main()
