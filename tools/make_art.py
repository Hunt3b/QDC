#!/usr/bin/env python3
"""Generate the pixel art for the inventory, HUD and settings screens.

    python3 tools/make_art.py        writes qdc/gfx/qdc/*.tga

Every picture is built from simple shapes. Each shape gets a material (a ramp
of six colours, dark to light) and a bevel; the shading, dark outline and
grain are worked out from that, so everything looks lit from the top left.
Weapons, armour and the faces on the status bar are pictures of the game's own
models (render_mdl.py). The look is Quake's: rust, iron, bone and blood.
Change a shape or a colour ramp, run this again and restart the game.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

import render_mdl

PROGS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "progs")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "gfx", "qdc")
C = 24          # pixels per inventory cell
SS = 6          # shapes are drawn this much larger, then reduced

RAMPS = {
    "steel": ["#14130f", "#2c2a25", "#48453d", "#68645a", "#8c877a", "#b8b2a2"],
    "dark": ["#0a0908", "#171512", "#26231e", "#38342d", "#4f4a40", "#6e675a"],
    "gold": ["#160d06", "#33200f", "#573a1b", "#7c562a", "#a07a42", "#c8a870"],
    "wood": ["#140c07", "#2a190e", "#432a17", "#5e3d22", "#7a5432", "#967049"],
    "leather": ["#140c08", "#2a1a11", "#43291b", "#5d3b27", "#785038", "#946a4c"],
    "blood": ["#170304", "#340607", "#590b0a", "#821410", "#a92a1c", "#d0593c"],
    "blue": ["#0a0f1a", "#18243c", "#2a3c60", "#446088", "#6c8cb0", "#a8c4d4"],
    "violet": ["#120a16", "#28162f", "#43264c", "#61396a", "#855a8a", "#b48eb0"],
    "green": ["#0b100a", "#1a2415", "#2d3a20", "#45552e", "#637443", "#8e9c68"],
    "bone": ["#1c150e", "#3f3223", "#66523a", "#8b7454", "#ae9775", "#cfbd9c"],
    "hell": ["#1c0705", "#42100a", "#701f0d", "#a33f14", "#cc7024", "#ecb060"],
    "stone": ["#0d0b09", "#1b1814", "#2a261f", "#3b352b", "#50483a", "#6a604e"],
    "cloth": ["#130d0a", "#271b14", "#3e2c20", "#56402e", "#705741", "#8e735a"],
    "rust": ["#120b07", "#26170e", "#3d2616", "#553821", "#6f4d30", "#8f6c48"],
    "iron": ["#0e0d0b", "#1f1c18", "#332e27", "#494238", "#625a4c", "#837966"],
}
RAMPS = {k: np.array([[int(h[i:i + 2], 16) for i in (1, 3, 5)] for h in v], float) for k, v in RAMPS.items()}


class Art:
    """A picture assembled from shaded shapes. Coordinates are in pixels."""

    def __init__(self, w, h, seed=1):
        self.w, self.h = w, h
        self.rgb = np.zeros((h, w, 3))
        self.a = np.zeros((h, w), bool)
        self.rng = np.random.default_rng(seed)

    def mask(self, draw):
        im = Image.new("L", (self.w * SS, self.h * SS), 0)
        draw(ImageDraw.Draw(im))
        m = np.asarray(im, float).reshape(self.h, SS, self.w, SS).mean(axis=(1, 3))
        return m > 110

    def paint(self, m, mat, bevel=3.0, bright=0.0, grain=0.05, flat=False, outline=True):
        if not m.any():
            return
        # distance to the edge of the shape, up to the bevel width
        pad = np.pad(m, 1)
        dist = np.zeros(pad.shape)
        cur = pad.copy()
        for i in range(int(math.ceil(bevel))):
            dist[cur] = i + 1
            nxt = cur.copy()
            nxt[1:] &= cur[:-1]; nxt[:-1] &= cur[1:]; nxt[:, 1:] &= cur[:, :-1]; nxt[:, :-1] &= cur[:, 1:]
            cur = nxt
        ht = np.sin(np.clip(dist / bevel, 0, 1) * math.pi / 2) * bevel * 0.8
        gy, gx = np.gradient(ht)
        n = np.stack([-gx, -gy, np.ones_like(gx)], -1)
        n /= np.linalg.norm(n, axis=2, keepdims=True)
        light = np.array([-0.5, -0.65, 0.57])
        lum = (n @ light)[1:-1, 1:-1]
        lum = np.full(m.shape, 0.55) if flat else lum
        lum = 0.14 + 0.86 * np.clip(lum, 0, 1) + bright + self.rng.normal(0, grain, m.shape)
        # ordered dither between neighbouring shades: the classic pixel look
        dither = np.where((np.indices(m.shape).sum(0) % 2) == 0, 0.22, -0.22)
        idx = np.clip(np.round(lum * 5 + dither), 0, 5).astype(int)
        col = RAMPS[mat][idx]
        if outline:
            grow = m.copy()
            grow[1:] |= m[:-1]; grow[:-1] |= m[1:]; grow[:, 1:] |= m[:, :-1]; grow[:, :-1] |= m[:, 1:]
            edge = grow & ~m
            self.rgb[edge] = RAMPS[mat][0] * 0.45
            self.a |= edge
        self.rgb[m] = col[m]
        self.a |= m

    # shapes ---------------------------------------------------------------
    def poly(self, pts, mat, bevel=3, **k):
        self.paint(self.mask(lambda d: d.polygon([(x * SS, y * SS) for x, y in pts], fill=255)), mat, bevel, **k)

    def oval(self, x1, y1, x2, y2, mat, bevel=4, **k):
        self.paint(self.mask(lambda d: d.ellipse([v * SS for v in (x1, y1, x2, y2)], fill=255)), mat, bevel, **k)

    def ring(self, x1, y1, x2, y2, t, mat, bevel=2, **k):
        def dr(d):
            d.ellipse([v * SS for v in (x1, y1, x2, y2)], fill=255)
            d.ellipse([v * SS for v in (x1 + t, y1 + t, x2 - t, y2 - t)], fill=0)
        self.paint(self.mask(dr), mat, bevel, **k)

    def rect(self, x1, y1, x2, y2, mat, bevel=2, **k):
        self.paint(self.mask(lambda d: d.rectangle([x1 * SS, y1 * SS, x2 * SS - 1, y2 * SS - 1], fill=255)), mat, bevel, **k)

    def line(self, pts, width, mat, bevel=2, **k):
        def dr(d):
            p = [(x * SS, y * SS) for x, y in pts]
            d.line(p, fill=255, width=int(width * SS), joint="curve")
            r = width * SS / 2
            for x, y in (p[0], p[-1]):
                d.ellipse([x - r, y - r, x + r, y + r], fill=255)
        self.paint(self.mask(dr), mat, bevel, **k)

    def dot(self, x, y, color):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.rgb[int(y), int(x)] = color
            self.a[int(y), int(x)] = True

    def glint(self, x, y):
        self.dot(x, y, (214, 204, 176))

    def image(self):
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = np.clip(self.rgb, 0, 255)
        out[..., 3] = self.a * 255
        return Image.fromarray(out, "RGBA")


# ---------------------------------------------------------------------------
# Items (sizes match Item_BaseSize in src/ssqc/items.qc)
# ---------------------------------------------------------------------------
def model(name, cw, ch, blood=0, seed=1, **view):
    """A picture of one of the game's models, cw x ch cells, at twice the detail of the drawn ones."""
    a = Art(cw * C * 2, ch * C * 2, seed)
    im = render_mdl.render(os.path.join(PROGS, f"qdc_{name}.mdl"), a.w, a.h, margin=4, **view)
    a.rgb, a.a = im[..., :3], im[..., 3] > 0
    grime(a, blood)
    return a


def grime(a, blood=0):
    """Take the shine off, add some old blood, and put a dark edge round it."""
    grey = a.rgb @ np.array([0.3, 0.59, 0.11])
    a.rgb = (a.rgb * 0.72 + grey[..., None] * np.array([1.06, 0.98, 0.86]) * 0.28) * 1.12
    if blood:
        # blotches with runs under them
        n = blotches(a.rng, a.h, a.w, 9) + blotches(a.rng, a.h, a.w, 4) * 0.5
        cut = np.quantile(n[a.a], 1 - blood) if a.a.any() else 9
        m = n > cut
        for k in range(1, 9):
            m[k:] |= (n[:-k] > cut + 0.35) & (a.rng.random((1, a.w)) < 0.35)
        m &= a.a
        a.rgb[m] = grey[m][:, None] * np.array([0.62, 0.07, 0.05]) + np.array([44, 3, 2])
    a.rgb = np.round((a.rgb + a.rng.normal(0, 3.5, a.a.shape)[..., None]) / 9) * 9
    m = a.a
    for _ in range(2):
        grow = m.copy()
        grow[1:] |= m[:-1]; grow[:-1] |= m[1:]; grow[:, 1:] |= m[:, :-1]; grow[:, :-1] |= m[:, 1:]
        a.rgb[grow & ~a.a] = (9, 7, 5)
        m = grow
    a.a = m


def blotches(rng, h, w, size):
    g = rng.normal(0, 1, (h // size + 2, w // size + 2))
    return np.asarray(Image.fromarray(g).resize((w, h), Image.BICUBIC))


# How each weapon lies in the pack: blades point up, guns point left.
UP = dict(yaw=0, pitch=89.9, roll=180)
WEAPONS = {
    "cleaver": lambda: model("cleaver", 1, 3, 0.10, **UP),
    "longsword": lambda: model("sword", 1, 3, 0.07, **UP),
    "waraxe": lambda: model("axe", 2, 3, 0.08, **UP),
    "mace": lambda: model("mace", 1, 3, 0.10, **UP),
    "staff": lambda: model("staff", 1, 4, **UP),
    "caster": lambda: model("caster", 2, 2, yaw=62, pitch=38, roll=24),
    "hellblade": lambda: model("hellblade", 1, 4, 0.06, **UP),
    "stormrod": lambda: model("stormrod", 1, 3, **UP),
    "repeater": lambda: model("repeater", 2, 2, yaw=72, pitch=14, roll=24),
    "grenades": lambda: model("glauncher", 3, 2, yaw=68, pitch=16, roll=10),
    "runeaxe": lambda: model("runeaxe", 2, 3, 0.05, **UP),
    "runesword": lambda: model("runesword", 1, 4, 0.05, **UP),
    "runestaff": lambda: model("runestaff", 1, 4, **UP),
    "whalebow": lambda: model("whalebow", 2, 2, 0.04, yaw=62, pitch=38, roll=24),
    "shotgun": lambda: model("shotgun", 3, 2, yaw=68, pitch=16, roll=10),
    "nailgun": lambda: model("nailgun", 3, 2, yaw=68, pitch=16, roll=10),
    "rockets": lambda: model("rlauncher", 4, 2, yaw=72, pitch=14, roll=6),
}


# What the marines wear
def helm():
    return model("warden", 2, 2, 0.05, yaw=28, pitch=6, keep=lambda p: (p[:, 2] > 20.5) & (abs(p[:, 1]) < 7) & (p[:, 0] > -7))


def hauberk():
    return model("wanderer", 2, 3, 0.07, yaw=0, pitch=0, keep=lambda p: (p[:, 2] > 2) & (p[:, 2] < 20.2) & (abs(p[:, 1]) < 7.2))


def ring():
    a = Art(C, C)
    a.ring(3, 4, 21, 22, 4.6, "iron", 3, bright=0.12)
    for t in range(6):
        x, y = 12 + math.cos(t * math.pi / 3) * 6.7, 13 + math.sin(t * math.pi / 3) * 6.7
        a.dot(x, y, RAMPS["blood"][4])
    a.poly([(9, 1), (15, 1), (16, 7), (8, 7)], "iron", 2, bright=0.1)
    a.rect(11, 3, 13, 6, "blood", 1, bright=0.2, outline=False)
    return a


def amulet():
    """An iron disc on a chain, with an eye in it."""
    a = Art(C, C)
    for i in range(13):
        t = math.pi * (1 + i / 12)
        a.oval(12 + math.cos(t) * 8.5 - 1, 9 + math.sin(t) * 8 - 1, 12 + math.cos(t) * 8.5 + 1, 9 + math.sin(t) * 8 + 1, "iron", 1, bright=0.15)
    a.oval(4, 8, 20, 23.5, "rust", 4)
    a.poly([(6, 16), (12, 12), (18, 16), (12, 20)], "bone", 2, outline=False)
    a.oval(10, 13.5, 14, 18.5, "blood", 1, bright=0.15, outline=False)
    a.rect(11.5, 14, 12.5, 18, "dark", 1, bright=-0.4, outline=False)
    return a


def gauntlets():
    a = Art(C * 2, C * 2)
    for ox, flip in ((1, 1), (24, -1)):
        X = lambda v: ox + (v if flip == 1 else 22 - v)
        for x, y in ((5, 9), (9, 6), (13, 6), (17, 9)):
            a.line([(X(x), y), (X(x), 20)], 4, "dark", 2, bright=0.08)
        a.line([(X(20), 23), (X(17), 28)], 4, "dark", 2, bright=0.08)
        a.poly([(X(3), 17), (X(19), 17), (X(18), 31), (X(5), 31)], "leather", 4)
        a.poly([(X(5), 17), (X(17), 17), (X(16), 22), (X(6), 22)], "iron", 3, bright=0.1)
        a.poly([(X(4), 30), (X(18), 30), (X(20), 45), (X(3), 45)], "iron", 4)
        for y in (35, 41):
            a.line([(X(4), y), (X(19), y)], 2, "leather", 1)
    return a


def greaves():
    a = Art(C * 2, C * 2)
    for ox in (2, 24):
        a.poly([(ox + 5, 4), (ox + 17, 4), (ox + 16, 32), (ox + 5, 32)], "leather", 4)
        a.poly([(ox + 5, 31), (ox + 16, 31), (ox + 17, 42), (ox - 1, 42), (ox + 0, 38)], "leather", 4)
        a.rect(ox - 1, 41, ox + 18, 45, "dark", 2)
        a.poly([(ox + 6, 6), (ox + 14, 6), (ox + 13, 24), (ox + 6, 24)], "iron", 4, bright=0.05)
        a.poly([(ox + 0, 38), (ox + 7, 35), (ox + 8, 41), (ox - 1, 41)], "iron", 2, bright=0.05)
        for y in (27, 31, 35):
            a.line([(ox + 7, y), (ox + 14, y)], 1.4, "bone", 1, bright=-0.1)
    return a


def belt():
    """Marine webbing: a broad strap, an iron buckle, three pouches."""
    a = Art(C * 2, C)
    a.poly([(0, 9), (48, 9), (48, 17), (0, 17)], "leather", 2, bright=-0.04)
    a.line([(1, 10.5), (47, 10.5)], 1, "bone", 1, bright=-0.3)
    a.line([(1, 15.5), (47, 15.5)], 1, "bone", 1, bright=-0.3)
    for x in (3, 34, 41.5):
        w = 9 if x == 3 else 6
        a.poly([(x, 8), (x + w, 8), (x + w, 21), (x, 21)], "leather", 3, bright=0.08)
        a.poly([(x - 0.5, 7), (x + w + 0.5, 7), (x + w, 13), (x, 13)], "leather", 2, bright=0.16)
        a.dot(x + w / 2, 12, RAMPS["rust"][4])
    a.rect(17, 6, 30, 20, "iron", 3, bright=0.12)
    a.rect(20, 9, 27, 17, "dark", 1, outline=False)
    a.rect(22.5, 8, 24.5, 18, "rust", 1, bright=0.15, outline=False)
    return a


def talisman():
    """A disc of whalebone on a cord, with one rune in it."""
    a = Art(C, C)
    for i in range(13):
        t = math.pi * (1 + i / 12)
        a.oval(12 + math.cos(t) * 8 - 1, 9 + math.sin(t) * 8 - 1, 12 + math.cos(t) * 8 + 1, 9 + math.sin(t) * 8 + 1, "leather", 1, bright=0.1)
    a.oval(3.5, 7, 20.5, 23.5, "bone", 4)
    a.line([(12, 10), (12, 21)], 1.8, "blue", 1, bright=.3, outline=False)
    a.line([(12, 10.5), (16, 14)], 1.8, "blue", 1, bright=.3, outline=False)
    a.line([(12, 15), (16, 18)], 1.8, "blue", 1, bright=.3, outline=False)
    return a


def pelt():
    """A white hide with the paws still on, and a silver clasp."""
    a = Art(C * 2, C * 3)
    a.poly([(12, 5), (36, 5), (46, 16), (44, 30), (40, 34), (43, 58), (37, 68), (32, 60), (24, 69), (16, 60), (11, 68), (5, 58), (8, 34), (4, 30), (2, 16)], "bone", 5, bright=.12, grain=.13)
    for x, y, l in [(int(a.rng.integers(7, 41)), int(a.rng.integers(12, 58)), int(a.rng.integers(4, 9))) for _ in range(90)]:
        a.line([(x, y), (x + a.rng.uniform(-1.5, 1.5), y + l)], .9, "bone", 1, bright=float(a.rng.uniform(-.35, .3)), outline=False)
    a.poly([(16, 4), (32, 4), (28, 13), (24, 24), (20, 13)], "dark", 3)
    a.oval(20, 18, 28, 26, "iron", 3, bright=.25)
    a.oval(22.5, 20.5, 25.5, 23.5, "blue", 1, bright=.4, outline=False)
    for x in (11, 37):
        a.oval(x - 4, 60, x + 4, 69, "bone", 3, bright=-.05)
        for k in (-2.4, 0, 2.4):
            a.line([(x + k, 67), (x + k, 70.5)], 1.2, "dark", 1)
    return a


ITEMS = [WEAPONS["cleaver"], WEAPONS["longsword"], WEAPONS["waraxe"], WEAPONS["mace"], WEAPONS["staff"], WEAPONS["caster"],
         helm, hauberk, gauntlets, greaves, ring, amulet,
         WEAPONS["hellblade"], WEAPONS["stormrod"], WEAPONS["repeater"], WEAPONS["grenades"], WEAPONS["nailgun"], WEAPONS["rockets"]]


# ---------------------------------------------------------------------------
# HUD icons
# ---------------------------------------------------------------------------
def potion():
    """A field medkit."""
    a = Art(C * 2, C * 2)
    a.rect(16, 5, 32, 12, "iron", 3); a.rect(19, 8, 29, 12, "dark", 1, bright=-0.3)
    a.rect(3, 11, 45, 43, "bone", 5, bright=-0.12, grain=0.1)
    a.rect(3, 22, 45, 25, "iron", 1)
    for x in (8, 36):
        a.rect(x, 20, x + 5, 28, "iron", 2, bright=0.1)
    a.rect(20, 14, 28, 40, "blood", 2, bright=0.1); a.rect(11, 23, 37, 31, "blood", 2, bright=0.1)
    a.rect(20.5, 23, 27.5, 31, "blood", 1, bright=0.05, outline=False, flat=True)
    grime(a, 0.05)
    return a


def gold():
    """Tarnished coins."""
    a = Art(C, C)
    for x, y in ((8, 15), (14, 16), (3, 17), (11, 11), (6, 12), (15, 12), (10, 7)):
        a.oval(x - 2, y, x + 7, y + 6, "gold", 2, bright=0.12)
    return a


def key(mat):
    a = Art(C, C)
    a.ring(6, 1, 18, 12, 3, mat, 2)
    a.rect(10.5, 11, 13.5, 23, mat, 2)
    a.rect(13, 16, 18, 18.5, mat, 1); a.rect(13, 20, 17, 22.5, mat, 1)
    return a


def heart():
    """A life: a dead marine's tags."""
    a = Art(C, C)
    a.line([(6, 9), (9, 2), (15, 2), (18, 10)], 1.2, "steel", 1)
    a.poly([(12, 8), (18, 6), (22, 17), (19, 21), (14, 21)], "iron", 2, bright=0.08)
    a.poly([(3, 9), (11, 8), (13, 10), (13, 20), (11, 22), (5, 22), (3, 20)], "steel", 2, bright=0.08)
    a.oval(6.5, 9.5, 9, 12, "dark", 1, bright=-0.4, outline=False)
    for y in (14, 16, 18):
        a.line([(5.5, y), (10.5, y)], 0.8, "dark", 1, outline=False)
    a.poly([(9, 17), (13, 15), (13, 20), (11, 22), (8, 22)], "blood", 1, outline=False)
    return a


def rocket():
    a = Art(C, C)
    a.poly([(8, 9), (12, 1), (16, 9)], "blood", 3)
    a.rect(8, 9, 16, 19, "steel", 4)
    a.poly([(8, 14), (3, 22), (8, 20)], "dark", 2); a.poly([(16, 14), (21, 22), (16, 20)], "dark", 2)
    a.rect(8, 12, 16, 14, "gold", 1)
    return a


def nails():
    a = Art(C, C)
    for x, y in ((6, 3), (12, 1), (18, 3)):
        a.rect(x - 3, y, x + 3, y + 3, "steel", 1)
        a.poly([(x - 1.6, y + 3), (x + 1.6, y + 3), (x, 22)], "steel", 2)
    return a


def skull():
    a = Art(C, C)
    a.oval(3, 1, 21, 17, "bone", 6)
    a.rect(7, 14, 17, 22, "bone", 3)
    a.oval(5.5, 7, 11, 13, "dark", 1, bright=-0.4); a.oval(13, 7, 18.5, 13, "dark", 1, bright=-0.4)
    a.poly([(12, 12), (13.5, 15.5), (10.5, 15.5)], "dark", 1, bright=-0.4)
    for x in (9, 12, 15):
        a.dot(x, 20, (30, 20, 15)); a.dot(x, 21, (30, 20, 15)); a.dot(x, 19, (60, 45, 35))
    return a


GLYPHS = [      # one sign for each rune, on a 10 x 12 grid
    [[(5, 0), (1, 6), (5, 12), (9, 6), (5, 0)], [(5, 4), (5, 9)]],
    [[(5, 0), (5, 12)], [(1, 2), (9, 10)], [(9, 2), (1, 10)]],
    [[(1, 0), (5, 5), (9, 0)], [(5, 5), (5, 12)], [(1, 9), (9, 9)]],
    [[(7, 0), (2, 6), (8, 6), (3, 12)]],
    [[(1, 1), (9, 1), (5, 12), (1, 1)], [(5, 1), (5, 6)]],
    [[(1, 0), (1, 12)], [(9, 0), (9, 12)], [(1, 6), (9, 6)]],
]


def rune(n, mat):
    """A broken piece of slab with a sign that still glows."""
    a = Art(C * 2, C * 2, 30 + n)
    r = random.Random(n)
    pts = [(x + r.uniform(-3, 3), y + r.uniform(-3, 3)) for x, y in ((10, 5), (25, 3), (39, 6), (44, 20), (42, 36), (34, 44), (18, 45), (6, 38), (4, 20))]
    a.poly(pts, "stone", 6, bright=0.16, grain=0.09)
    for w, b, o in ((6.4, -0.55, False), (3.6, 0.22, False), (1.4, 0.6, False)):
        for stroke in GLYPHS[n]:
            a.line([(13 + x * 2.2, 11 + y * 2.2) for x, y in stroke], w, mat, 1, bright=b, outline=o, grain=0.03)
    return a


def socket():
    a = Art(C, C)
    a.rect(2, 2, 22, 22, "iron", 3, bright=0.1)
    a.rect(6, 6, 18, 18, "dark", 1, bright=-0.35)
    return a


def parcel():
    """A crate, nailed shut."""
    a = Art(C, C)
    a.rect(2, 4, 22, 22, "wood", 3)
    for y in (9, 13, 17):
        a.line([(4, y), (20, y)], 0.8, "dark", 1, outline=False)
    a.line([(5, 20), (19, 6)], 3, "wood", 1, bright=0.08)
    a.rect(1, 3, 6, 8, "iron", 2); a.rect(18, 3, 23, 8, "iron", 2); a.rect(1, 18, 6, 23, "iron", 2); a.rect(18, 18, 23, 23, "iron", 2)
    return a


# ---------------------------------------------------------------------------
# Skills: one picture for each ability, and a few shared ones for bonuses
# ---------------------------------------------------------------------------
def star(cx, cy, r1, r2, n, turn=0):
    return [(cx + (r1 if i % 2 == 0 else r2) * math.cos(turn + i * math.pi / n), cy + (r1 if i % 2 == 0 else r2) * math.sin(turn + i * math.pi / n)) for i in range(n * 2)]


def arc(cx, cy, r, a1, a2, n=14, squash=1.0):
    return [(cx + r * math.cos(math.radians(a1 + (a2 - a1) * i / n)), cy + squash * r * math.sin(math.radians(a1 + (a2 - a1) * i / n))) for i in range(n + 1)]


def bolt(a, x, y, k, mat="blue"):
    a.poly([(x + px * k, y + py * k) for px, py in ((2, -14), (-7, 2), (-1, 2), (-4, 14), (8, -3), (2, -3), (6, -14))], mat, 2, bright=0.25)


def arrow(a, x, y, k, ang, mat="blue"):
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    a.poly([(x + (px * c - py * s) * k, y + (px * s + py * c) * k) for px, py in ((12, 0), (3, -5), (4, -1.7), (-10, -1.7), (-10, 1.7), (4, 1.7), (3, 5))], mat, 2, bright=0.2)


def little_sword(a, x, y, k, ang, mat="steel"):
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang))
    T = lambda pts: [(x + (px * c - py * s) * k, y + (px * s + py * c) * k) for px, py in pts]
    a.poly(T([(18, 0), (13, -2.6), (-5, -2.6), (-5, 2.6), (13, 2.6)]), mat, 2, bright=0.1)
    a.poly(T([(-4, -6.5), (-7, -6.5), (-7, 6.5), (-4, 6.5)]), "gold", 2)
    a.poly(T([(-7, -1.7), (-14, -1.7), (-14, 1.7), (-7, 1.7)]), "leather", 1)


def ability(n):
    a = Art(48, 48, 40 + n)
    a.rgb[:] = metal_back(48, 48, 40 + n) * 0.8      # stamped on a plate
    a.a[:] = True
    if n == 1:      # Whirlwind
        for i, m in enumerate(("steel", "dark", "steel")):
            a.line(arc(24, 24, 19 - i * 5, 20 + i * 100, 230 + i * 100), 4.5 - i * 0.6, m, 2, bright=0.12)
        a.poly([(40, 14), (47, 25), (34, 26)], "steel", 2)
        a.oval(20, 20, 28, 28, "blood", 3, bright=0.15)
    elif n == 2:    # Ground Slam
        a.poly(star(24, 33, 21, 9, 7, -math.pi / 2), "hell", 3, bright=0.1)
        a.poly([(12, 8), (36, 8), (38, 20), (34, 30), (14, 30), (10, 20)], "leather", 5, bright=0.1)
        for x in (12, 18, 24, 30):
            a.rect(x, 21, x + 5.5, 31, "leather", 3, bright=0.2)
        for p in ([(24, 34), (20, 40), (25, 47)], [(33, 34), (39, 39), (42, 46)], [(14, 34), (8, 39), (5, 46)]):
            a.line(p, 1.6, "dark", 1)
    elif n == 3:    # War Cry
        a.poly([(5, 17), (14, 12), (18, 6), (22, 7), (25, 20), (26, 38), (16, 43), (6, 34)], "bone", 5)
        a.oval(11, 15, 17, 21, "dark", 1, bright=-0.3)
        a.poly([(17, 27), (27, 23), (27, 37), (18, 36)], "blood", 2, bright=-0.2)
        for r in (8, 15, 22):
            a.line(arc(24, 30, r, -48, 48), 2.6, "gold", 1, bright=0.15)
    elif n == 4:    # Blood Dash
        for y, x in ((14, 3), (24, 0), (34, 5)):
            a.poly([(x, y), (30, y - 3), (30, y + 3)], "blood", 2, bright=0.1)
        little_sword(a, 27, 24, 1.15, 0)
    elif n == 5:    # Hell Blades
        for i in range(4):
            t = i * 90 + 45
            little_sword(a, 24 + 13 * math.cos(math.radians(t)), 24 + 13 * math.sin(math.radians(t)), 0.72, t + 75, "hell")
        a.oval(19, 19, 29, 29, "hell", 4, bright=0.3)
    elif n == 6:    # Blood Nova
        a.poly(star(24, 24, 23, 13, 9), "blood", 4)
        a.oval(12, 12, 36, 36, "blood", 6, bright=0.25)
        a.oval(18, 18, 30, 30, "hell", 5, bright=0.35)
        a.glint(20, 19)
    elif n == 7:    # Frost Nova
        for i in range(6):
            t = math.radians(i * 60 + 30)
            x, y = math.cos(t), math.sin(t)
            a.line([(24, 24), (24 + x * 21, 24 + y * 21)], 3, "blue", 1, bright=0.3)
            for s in (-1, 1):
                u = t + s * 0.85
                a.line([(24 + x * 12, 24 + y * 12), (24 + x * 12 + math.cos(u) * 7, 24 + y * 12 + math.sin(u) * 7)], 2.2, "blue", 1, bright=0.35)
        a.oval(19, 19, 29, 29, "steel", 3, bright=0.3)
    elif n == 8:    # Blink
        a.ring(3, 6, 27, 42, 4, "violet", 2, bright=0.15)
        a.oval(8, 11, 22, 37, "violet", 2, bright=-0.35)
        arrow(a, 31, 24, 1.3, 0, "violet")
    elif n == 9:    # Storm Call
        for x, y, r in ((13, 14, 9), (24, 11, 10), (35, 14, 9)):
            a.oval(x - r, y - r * 0.8, x + r, y + r * 0.8, "dark", 5, bright=0.12)
        bolt(a, 15, 32, 0.95); bolt(a, 32, 33, 0.95)
    elif n == 10:   # Volley
        for i in range(5):
            t = -90 + (i - 2) * 24
            arrow(a, 24 + 17 * math.cos(math.radians(t)), 40 + 24 * math.sin(math.radians(t)), 1.0, t)
    elif n == 11:   # Shadow Roll
        for k, (x, m) in enumerate(((13, "stone"), (21, "stone"), (31, "green"))):
            a.oval(x - 12, 14, x + 12, 38, m, 5, bright=(-0.1 + k * 0.08))
        a.line(arc(31, 26, 7, -150, 110), 2.6, "green", 1, bright=0.4)
        a.poly([(27, 36), (34, 30), (35, 38)], "green", 1, bright=0.4)
    elif n == 13:   # Circle of Mending
        a.ring(4, 26, 44, 45, 3.5, "green", 2, bright=0.3)
        for x, y, r in ((12, 24, 2), (37, 20, 2.4), (33, 30, 1.7)):
            a.oval(x - r, y - r, x + r, y + r, "green", 1, bright=0.5)
        a.poly([(20, 4), (28, 4), (28, 13), (37, 13), (37, 21), (28, 21), (28, 35), (20, 35), (20, 21), (11, 21), (11, 13), (20, 13)], "bone", 3, bright=0.25)
    elif n == 14:   # Iron Oath
        a.poly([(24, 3), (42, 8), (40, 27), (24, 45), (8, 27), (6, 8)], "rust", 3, bright=0.05)
        a.poly([(24, 8), (37, 12), (35, 25), (24, 39), (13, 25), (11, 12)], "steel", 4, bright=-0.05)
        a.rect(21, 13, 27, 33, "gold", 2, bright=0.1)
        a.rect(15, 18, 33, 23, "gold", 2, bright=0.1)
    elif n == 15:   # Blood Price
        a.poly([(24, 2), (33, 17), (35, 24), (31, 31), (24, 34), (17, 31), (13, 24), (15, 17)], "blood", 6, bright=0.2)
        a.glint(20, 22)
        a.poly([(5, 33), (43, 33), (38, 44), (10, 44)], "gold", 3)
        a.oval(9, 30, 39, 37, "blood", 1, bright=-0.2)
    elif n == 16:   # Grave Shroud
        a.poly([(24, 3), (35, 9), (39, 24), (43, 45), (32, 41), (24, 46), (16, 41), (5, 45), (9, 24), (13, 9)], "stone", 6, bright=-0.12)
        a.oval(15, 11, 33, 31, "dark", 2, bright=-0.35)
        a.oval(18, 18, 22, 22, "green", 1, bright=0.5)
        a.oval(26, 18, 30, 22, "green", 1, bright=0.5)
    else:           # Rain of Bolts
        for x, y in ((10, 12), (24, 9), (38, 12), (17, 28), (31, 28)):
            arrow(a, x, y, 0.8, 82)
        a.oval(4, 38, 44, 46, "blue", 2, bright=-0.1)
        a.oval(12, 40, 36, 44, "blue", 1, bright=0.3)
    return a


def bonus(kind):
    a = Art(48, 48, 60)
    a.rgb[:] = metal_back(48, 48, 60) * 0.8
    a.a[:] = True
    if kind == "dmg":
        little_sword(a, 22, 27, 1.35, -45)
        a.poly(star(38, 10, 9, 3, 4), "hell", 2, bright=0.3)
    elif kind == "arm":
        a.poly([(24, 3), (43, 9), (41, 28), (24, 45), (7, 28), (5, 9)], "gold", 3)
        a.poly([(24, 8), (38, 13), (36, 27), (24, 39), (12, 27), (10, 13)], "steel", 6)
    elif kind == "hp":
        a.rect(17, 6, 31, 42, "blood", 4, bright=0.1); a.rect(6, 17, 42, 31, "blood", 4, bright=0.1)
        a.rect(18, 18, 30, 30, "blood", 1, bright=0.1, flat=True, outline=False)
    elif kind == "crit":
        a.poly(star(24, 24, 23, 9, 8, math.pi / 8), "hell", 3)
        a.oval(8, 14, 40, 34, "bone", 5, bright=0.15)
        a.oval(16, 14, 32, 34, "blood", 4)
        a.poly([(24, 16), (27, 24), (24, 32), (21, 24)], "dark", 1, bright=-0.4)
    elif kind == "leech":
        a.poly([(24, 3), (36, 24), (37, 33), (31, 42), (24, 45), (17, 42), (11, 33), (12, 24)], "blood", 7, bright=0.1)
        a.glint(18, 29)
    else:
        for i in range(3):
            a.poly([(6 + i * 13, 8), (18 + i * 13, 24), (6 + i * 13, 40), (2 + i * 13, 40), (10 + i * 13, 24), (2 + i * 13, 8)], "gold", 3, bright=0.05 + i * 0.08)
    return a


def darkness(n=256):
    """Black with a soft clear hole in the middle, laid over the whole view."""
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    ang = np.arctan2(y, x)
    r = np.hypot(x, y * 1.12) * (1 + 0.03 * np.sin(ang * 5 + 1) + 0.025 * np.sin(ang * 9))
    t = np.clip((r - 0.10) / (0.62 - 0.10), 0, 1)
    out = np.zeros((n, n, 4), np.uint8)
    out[..., 3] = np.clip((t * t * (3 - 2 * t)) * 255 + np.random.default_rng(1).normal(0, 1.5, r.shape), 0, 255)
    return Image.fromarray(out, "RGBA")


# ---------------------------------------------------------------------------
# Panels
# ---------------------------------------------------------------------------
def metal_back(w, h, seed=3, plate=0):
    """Old brown iron: stained, pitted, with rust running down it. plate = the size of its riveted plates."""
    rng = np.random.default_rng(seed)
    big, small = blotches(rng, h, w, 40), blotches(rng, h, w, 9)
    lum = 38 + big * 5 + small * 3 + rng.normal(0, 3.2, (h, w))
    lum += rng.normal(0, 2.0, (h, 1))                                    # brushed
    rust = np.clip(blotches(rng, h, w, 26) * 0.6 + blotches(rng, h, w, 7) * 0.45 - 0.35, 0, 1)
    runs = np.zeros((h, w))
    flow = np.zeros(w)
    start = (rng.random((h, w)) < 0.0016) * rng.uniform(0.4, 1, (h, w))
    for y in range(h):
        flow = np.maximum(flow * 0.965, start[y])
        runs[y] = flow
    rust = np.clip(rust + runs * 0.8, 0, 1)
    bolts = []
    if plate:
        for y in range(0, h, plate):
            lum[y:y + 1] -= 24; lum[y + 1:y + 2] += 12
            off = 0 if (y // plate) % 2 == 0 else plate // 2
            for x in range(off, w + plate, plate):
                if 0 < x < w:
                    lum[y:y + plate, x:x + 1] -= 22; lum[y:y + plate, x + 1:x + 2] += 10
                for bx, by in ((x + 6, y + 6), (x + plate - 7, y + 6), (x + 6, y + plate - 7), (x + plate - 7, y + plate - 7)):
                    bolts.append((bx, by))
    col = lum[..., None] * (np.array([1.06, 0.93, 0.76]) * (1 - rust[..., None]) + np.array([1.5, 0.8, 0.42]) * rust[..., None])
    for bx, by in bolts:
        if 2 <= bx < w - 2 and 2 <= by < h - 2:
            col[by - 1:by + 3, bx - 1:bx + 3] *= 0.45
            col[by - 1:by + 1, bx - 1:bx + 1] = (96, 80, 58)
            col[by - 1, bx - 1] = (132, 114, 84)
    return np.clip(np.round(col / 6) * 6, 5, 140)


def bolt_head(a, x, y, r, mat="iron"):
    a.oval(x - r, y - r, x + r, y + r, mat, r, bright=0.12)
    a.line([(x - r * 0.45, y + r * 0.45), (x + r * 0.45, y - r * 0.45)], max(1, r * 0.32), "dark", 1, bright=-0.35, outline=False)


def frame(a, x1, y1, x2, y2, t=6, mat="rust"):
    """A raised metal border."""
    def dr(d):
        d.rectangle([x1 * SS, y1 * SS, x2 * SS - 1, y2 * SS - 1], fill=255)
        d.rectangle([(x1 + t) * SS, (y1 + t) * SS, (x2 - t) * SS - 1, (y2 - t) * SS - 1], fill=0)
    a.paint(a.mask(dr), mat, t / 2, grain=0.07)


def well(rgb, x, y, w, h, deep=0.42):
    """A slot sunk into the metal."""
    r = rgb[y:y + h, x:x + w]
    r *= deep
    r[:2] *= 0.35; r[:, :2] *= 0.45
    r[-1:] = r[-1:] * 0.5 + np.array([86, 66, 44]) * 0.9
    r[:, -1:] = r[:, -1:] * 0.5 + np.array([86, 66, 44]) * 0.8


def ghost(rgb, art, x, y, w, h):
    """A faint picture of what belongs in a slot."""
    ox, oy = x + (w - art.w) // 2, y + (h - art.h) // 2
    m = art.a
    g = art.rgb.mean(axis=2)[..., None] * np.array([0.30, 0.27, 0.23])
    part = rgb[oy:oy + art.h, ox:ox + art.w]
    part[m] = part[m] * 0.5 + g[m] * 0.42


# Keep in step with Slot_Pos/Slot_Size in src/csqc/inventory.qc (in cells).
SLOTS = {1: (0.15, 0.1, 2, 4), 11: (2.25, 0.1, 1, 4), 2: (3.4, 0.1, 2, 2), 3: (3.4, 2.4, 2, 3), 4: (0.25, 4.5, 2, 2), 5: (7.75, 4.5, 2, 2),
         6: (7.65, 0.6, 1, 1), 7: (8.95, 0.6, 1, 1), 8: (6.25, 0.6, 1, 1), 9: (5.8, 2.2, 4, 2), 12: (3.4, 5.6, 2, 1)}
GRID_Y = 7.1


def edge(a, w, h, t=7, k=18):
    """The rim of a screen: a heavy iron band, bolted at the corners."""
    frame(a, 0, 0, w, h, t, "rust")
    frame(a, t, t, w - t, h - t, 2, "dark")
    for x, y in ((0, 0), (w - k, 0), (0, h - k), (w - k, h - k)):
        a.rect(x + 1, y + 1, x + k - 1, y + k - 1, "iron", 3, grain=0.09)
        bolt_head(a, x + k / 2, y + k / 2, k * 0.26)


def inventory_panel():
    W, H = 11 * C, 17 * C
    a = Art(W, H, 9)
    a.rgb[:] = metal_back(W, H, 9, 66)
    a.a[:] = True
    ox, oy = C // 2, int(1.35 * C)
    for s, (x, y, w, h) in SLOTS.items():
        X, Y, SW, SH = round(ox + x * C), round(oy + y * C), w * C, h * C
        frame(a, X - 3, Y - 3, X + SW + 3, Y + SH + 3, 3, "iron")
        a.rgb[Y:Y + SH, X:X + SW] = metal_back(SW, SH, s + 20)
        well(a.rgb, X, Y, SW, SH, 0.42)
        g = {1: WEAPONS["longsword"], 2: helm, 3: hauberk, 4: gauntlets, 5: greaves, 6: ring, 7: ring, 8: amulet,
             9: WEAPONS["grenades"], 11: WEAPONS["cleaver"], 12: belt}[s]()
        if g.w > SW:                                     # models are drawn at twice the size
            g.rgb, g.a, g.w, g.h = g.rgb[::2, ::2], g.a[::2, ::2], g.w // 2, g.h // 2
        ghost(a.rgb, g, X, Y, SW, SH)
    gy = round(oy + GRID_Y * C)
    frame(a, ox - 5, gy - 5, ox + 10 * C + 5, gy + 4 * C + 5, 5, "rust")
    a.rgb[gy:gy + 4 * C, ox:ox + 10 * C] = metal_back(10 * C, 4 * C, 77)
    for i in range(10):
        for j in range(4):
            well(a.rgb, ox + i * C, gy + j * C, C, C, 0.45)
    edge(a, W, H)
    # title plate
    a.poly([(W / 2 - 62, 2), (W / 2 + 62, 2), (W / 2 + 62, 22), (W / 2 - 62, 22)], "iron", 3)
    a.rect(W / 2 - 53, 5, W / 2 + 53, 19, "dark", 2, bright=-0.12, outline=False)
    bolt_head(a, W / 2 - 57.5, 12, 2.6); bolt_head(a, W / 2 + 57.5, 12, 2.6)
    return a


def plain_panel(w, h, seed=5, thin=False):
    a = Art(w, h, seed)
    a.rgb[:] = metal_back(w, h, seed, 74)
    a.a[:] = True
    if thin:
        frame(a, 0, 0, w, h, 5, "iron")
    else:
        edge(a, w, h, 5, 10)
    return a


def slot_back():
    a = Art(C * 2, C * 2, 4)
    a.rgb[:] = metal_back(C * 2, C * 2, 8)
    a.a[:] = True
    well(a.rgb, 3, 3, C * 2 - 6, C * 2 - 6, 0.42)
    frame(a, 0, 0, C * 2, C * 2, 4, "rust")
    return a


def card(accent):
    """Class choice card."""
    a = plain_panel(224, 140, 12, True)
    a.rect(6, 6, 218, 12, accent, 3)
    return a


# ---------------------------------------------------------------------------
# The status bar
# ---------------------------------------------------------------------------
# Wells in the bar: x, y, w, h. Two pixels here are one unit in Hud_Bar
# (src/csqc/hud.qc), which must agree.
BAR_W, BAR_H = 852, 88
BAR = {"face": (10, 8, 68, 68), "health": (84, 8, 130, 68), "lives": (220, 8, 44, 68), "kit": (270, 8, 68, 68), "gun": (344, 8, 108, 68),
       "ab1": (458, 8, 68, 68), "ab2": (532, 8, 68, 68), "ab3": (606, 8, 68, 68), "level": (680, 8, 80, 68), "keys": (766, 8, 76, 68)}


def status_bar():
    a = Art(BAR_W, BAR_H, 21)
    a.rgb[:] = metal_back(BAR_W, BAR_H, 21) * 1.15
    a.a[:] = True
    frame(a, 0, 0, BAR_W, BAR_H, 4, "rust")
    for name, (x, y, w, h) in BAR.items():
        frame(a, x - 3, y - 3, x + w + 3, y + h + 3, 3, "iron")
        a.rgb[y:y + h, x:x + w] = metal_back(w, h, len(name) + x) * 0.9
        well(a.rgb, x, y, w, h, 0.36)
    well(a.rgb, 10, 79, BAR_W - 20, 5, 0.25)               # experience
    return a


LIFE_W, LIFE_H = 130, 68          # LIFE_W and LIFE_H in src/csqc/hud.qc, two pixels to a unit


def life_back():
    """The empty jaw: gum and dark."""
    a = Art(LIFE_W, LIFE_H, 61)
    y, x = np.mgrid[0:LIFE_H, 0:LIFE_W]
    n = a.rng.random((LIFE_H, LIFE_W))
    v = 0.5 + 0.25 * np.sin(x * .21 + 2 * np.sin(y * .3)) + .25 * n
    a.rgb[:] = np.array([26, 7, 6]) + v[..., None] * np.array([22, 7, 6]) * (1 - np.abs(y - 34)[..., None] / 60)
    a.a[:] = True
    well(a.rgb, 0, 0, LIFE_W, LIFE_H, 0.3)
    return a


def life_blood():
    """What fills it: thick, darker towards the bottom, clots in it."""
    a = Art(128, 40, 62)
    y, x = np.mgrid[0:40, 0:128]
    v = np.sin(x * .11 + 1.7 * np.sin(y * .16 + x * .03)) * .5 + np.sin(x * .29 - y * .21) * .3 + a.rng.random((40, 128)) * .35
    k = np.clip(.62 - y / 40 * .42 + v * .13, .08, 1)[..., None]
    a.rgb[:] = k * np.array([214, 26, 16]) + (1 - k) * np.array([44, 2, 3])
    a.rgb[1:4] += np.array([70, 34, 26]) * (a.rng.random((3, 128, 1)) * .5 + .5)
    a.a[:] = True
    return a


def life_jaw():
    """Two rows of teeth in rotten gums, bolted to the bar."""
    a = Art(LIFE_W, LIFE_H, 63)
    r = random.Random(12)
    for up in (1, 0):
        x = 5.0
        i = 0
        while x < LIFE_W - 9:                               # teeth first, gums over their roots
            w = r.uniform(7.5, 11)
            big = i % 5 == (1 if up else 3)
            tip = (29 if big else r.uniform(17, 22)) if up else (LIFE_H - (29 if big else r.uniform(17, 22)))
            root = 6 if up else LIFE_H - 6
            lean = r.uniform(-2, 2)
            if not (up and i == 8) and not (not up and i == 4):      # two are missing
                a.poly([(x, root), (x + w * .92, root), (x + w * .74 + lean, (root + tip) / 2), (x + w / 2 + lean, tip), (x + w * .16 + lean, (root + tip) / 2)], "bone", 2.6, bright=.02)
            x += w
            i += 1
        pts = []
        for q in range(0, 14):
            gx = q * LIFE_W / 13
            d = 9.5 + r.uniform(-2.0, 2.2)
            pts.append((gx, d if up else LIFE_H - d))
        base = 0 if up else LIFE_H
        a.poly([(0, base)] + pts + [(LIFE_W, base)], "blood", 4.2, bright=-.42)
    for x1 in (0, LIFE_W - 8):                              # iron at both ends
        a.rect(x1, 0, x1 + 8, LIFE_H, "iron", 2.6)
        for by in (9, 34, 59):
            bolt_head(a, x1 + 4, by, 2.3)
    return a


STROKES = {     # the numerals, as thick bars on a 10 x 14 grid
    "0": [(0, 0, 10, 3), (0, 11, 10, 14), (0, 0, 3.4, 14), (6.6, 0, 10, 14)], "1": [(3.3, 0, 6.7, 14), (1, 0, 5, 3), (1, 11, 9, 14)],
    "2": [(0, 0, 10, 3), (6.6, 0, 10, 8), (0, 5.5, 10, 8.5), (0, 6, 3.4, 14), (0, 11, 10, 14)], "3": [(0, 0, 10, 3), (6.6, 0, 10, 14), (2.5, 5.5, 10, 8.5), (0, 11, 10, 14)],
    "4": [(0, 0, 3.4, 8.5), (0, 5.5, 10, 8.5), (6.6, 0, 10, 14)], "5": [(0, 0, 10, 3), (0, 0, 3.4, 8), (0, 5.5, 10, 8.5), (6.6, 6, 10, 14), (0, 11, 10, 14)],
    "6": [(0, 0, 10, 3), (0, 0, 3.4, 14), (0, 5.5, 10, 8.5), (6.6, 6, 10, 14), (0, 11, 10, 14)], "7": [(0, 0, 10, 3), (6.6, 0, 10, 14)],
    "8": [(0, 0, 10, 3), (0, 0, 3.4, 14), (6.6, 0, 10, 14), (0, 5.5, 10, 8.5), (0, 11, 10, 14)], "9": [(0, 0, 10, 3), (0, 0, 3.4, 8), (6.6, 0, 10, 14), (0, 5.5, 10, 8.5), (0, 11, 10, 14)],
}


def numeral(ch, mat):
    """Cut out of plate, with chipped corners."""
    a = Art(32, 44, 50 + ord(ch))
    def dr(d):
        for x1, y1, x2, y2 in STROKES[ch]:
            d.rectangle([(3 + x1 * 2.6) * SS, (3 + y1 * 2.7) * SS, (3 + x2 * 2.6) * SS, (3 + y2 * 2.7) * SS], fill=255)
        for x, y in ((3, 3), (29, 3), (3, 40.8), (29, 40.8)):
            d.regular_polygon((x * SS, y * SS, 3.6 * SS), 4, rotation=45, fill=0)
    a.paint(a.mask(dr), mat, 3.4, bright=0.16, grain=0.09)
    return a


FACES = ("warden", "hexblade", "voidcaller", "stalker")      # in the order of the classes


def faces(name, hurt):
    """A marine's head, looking left, ahead and right. hurt = 0 to 4; 4 is dead."""
    n = 68
    sheet = Image.new("RGBA", (n * 3, n))
    zoom = {"stalker": (0, 28.5), "warden": (0, 26.5), "hexblade": (0, 27), "voidcaller": (0, 28)}[name]
    for i, yaw in enumerate((-32, 0, 32)):
        a = Art(n, n, 70)
        k = 8.6 if name == "voidcaller" else 7.8
        roll = 9 if hurt == 4 else (0, 0, -2, 4)[hurt]
        im = render_mdl.render(os.path.join(PROGS, f"qdc_{name}.mdl"), n, n, yaw=yaw, pitch=0, roll=roll, ss=3,
                               box=(zoom[0] - k, zoom[1] - k, zoom[0] + k, zoom[1] + k), keep=lambda p: p[:, 2] > 12)
        a.rgb, a.a = im[..., :3] * (1.1 - hurt * 0.09), im[..., 3] > 0
        grime(a, (0, 0.07, 0.16, 0.28, 0.42)[hurt])
        sheet.paste(a.image(), (i * n, 0))
    return sheet


def hurt(level):
    """What happens to the face on the bar as it goes badly: runs of blood from
    the hairline, then dirt and more of it. Laid over the hero's own head."""
    n = 68
    r = random.Random(40)
    a = Art(n, n, 71)
    for i in range((0, 3, 7, 13, 18)[level]):
        x, y = r.uniform(17, 51), r.uniform(12, 30)
        w, l = r.uniform(1.4, 3.0), r.uniform(6, 16) * (0.7 + level * 0.2)
        a.poly([(x - w, y), (x + w, y), (x + w * .5, y + l * .6), (x + r.uniform(-1, 1), y + l), (x - w * .5, y + l * .6)], "blood", 1.6, bright=-0.12)
        if i % 3 == 0:
            a.oval(x - w * 2, y - w * 1.6, x + w * 2, y + w * 1.6, "blood", 2, bright=-0.18)
    return a


def eyes():
    """Two of them, side by side, out in the dark."""
    a = Art(64, 32, 72)
    for x in (4, 36):
        a.oval(x, 9, x + 24, 23, "bone", 2, bright=-0.1)
        a.oval(x + 7, 9, x + 17, 23, "blood", 1.5)
        a.oval(x + 10, 9, x + 14, 23, "blood", 1, bright=-0.6)
    return a


def bar_frame():
    a = Art(320, 28, 6)
    frame(a, 8, 4, 312, 24, 5, "rust")
    for x in (0, 292):
        s = skull()
        m = s.a
        a.rgb[2:26, x + 2:x + 26][m] = s.rgb[m]
        a.a[2:26, x + 2:x + 26] |= m
    return a


CURSOR_SIZES = (24, 32, 40, 48, 64, 80, 96, 128)     # keep in step with Cursor_Update in src/csqc/main.qc


def cursor(size):
    """The mouse pointer: an old fire axe like the one the game starts with, drawn
    afresh at each size so it stays sharp. Forged iron, a ground edge, blood, a
    wooden haft with the grain showing.

    Laid out on a 32 x 32 grid. The point of the iron cap is what you point with,
    at (2, 2). A black line and then a thin pale rim go round the whole axe, so it
    shows up against dark and light alike.
    """
    big = max(4, 512 // size) * size
    k = big / 32
    r2 = math.sqrt(0.5)
    rng = np.random.default_rng(3)

    def at(t, s):       # t = down the haft, s = out toward the blade
        return ((2 + (t + s) * r2) * k, (2 + (t - s) * r2) * k)

    def curve(a, b, c, n=14):
        return [tuple((1 - u) ** 2 * p + 2 * u * (1 - u) * q + u * u * w for p, q, w in zip(a, b, c)) for u in np.linspace(0, 1, n)]
    edge = curve((9.9, 9.4), (17.6, 17.0), (26.0, 10.6), 24)                       # toe, belly, heel
    blade = curve((7.2, 1), (8.8, 5.6), (9.9, 9.4)) + edge + curve((26.0, 10.6), (17.8, 8.0), (16.4, 1))
    haft = [(4, -1.35)] + curve((12, -1.35), (24, -.7), (37, -2.1)) + [(37.4, 1.5)] + curve((37, 1.6), (25, 2.0), (12, 1.35)) + [(4, 1.35)]
    eye = [(5.4, -2.3), (17.6, -2.3), (18.2, 2.3), (4.9, 2.3)]
    poll = [(7.6, -4.0), (15.6, -3.8), (16.8, -1.5), (6.2, -1.5)]
    cap = [(0, 0), (5.6, -1.9), (5.6, 1.9)]

    def fill(pts):
        im = Image.new("L", (big, big), 0)
        ImageDraw.Draw(im).polygon([at(*p) for p in pts], fill=255)
        return np.asarray(im) > 0
    yy, xx = np.mgrid[0:big, 0:big] / k - 2
    T, S = (xx + yy) * r2, (xx - yy) * r2
    ex, ey = zip(*edge)
    out_to = np.interp(T, ex, ey) - S                       # how far in from the cutting edge
    cloud = lambda n: blotches(rng, big, big, max(2, round(n * k)))
    pits, stain, fine = cloud(1.1), cloud(3.2), cloud(.35)
    rgb, shape = np.zeros((big, big, 3)), np.zeros((big, big), bool)
    hue = lambda c: np.array([int(c[i:i + 2], 16) for i in (1, 3, 5)], float)

    def put(m, colour, light):
        rgb[m] = (hue(colour) * np.clip(light, 0, 2.2)[..., None])[m]
        shape[m] = True
    wood = np.sin(S * 9 + 1.6 * np.sin(T * .5) + 1.2 * stain) * .16 + fine * .06
    m = fill(haft)
    put(m, "#7a4e2a", 1.12 - .34 * (S / 1.4) ** 2 - .16 * S + wood)               # round, lit from the left
    rgb[m & (T > 27) & (np.sin(T * 5.2 + S * 1.4) > .1)] *= .52                   # cord round the grip
    iron = .92 + .16 * pits + .12 * stain + .10 * fine
    put(fill(poll), "#54504a", iron * .86)
    m = fill(blade)
    put(m, "#6e6a64", iron * (.62 + .05 * np.clip(S, 0, 12)))
    rgb[m & (pits > 1.05)] = rgb[m & (pits > 1.05)] * .55 + hue("#5a2c12") * .4   # rust in the pits
    ground = m & (out_to < 3.1 + .25 * fine)
    put(ground, "#bdbab2", .78 + .10 * fine + .32 * np.clip(1 - out_to / 1.3, 0, 1))
    rgb[m & (np.abs(out_to - 3.2) < .22)] *= .5                                   # where the grinding stopped
    for t, s, l in ((13, 11.4, 3), (17, 12.4, 3.6), (21, 11.2, 2.4)):            # notches and scratches
        rgb[m & (np.abs((T - t) - .35 * (S - s)) < .13) & (S < s) & (S > s - l)] *= .45
    put(fill(eye), "#4b4741", iron * (1.12 - .30 * (S / 2.3) ** 2 - .10 * S))
    for t in (7.2, 15.6):
        rivet = (T - t) ** 2 + S ** 2 < .75
        rgb[rivet] = hue("#8a837a") * .9
    put(fill(cap), "#a8a49b", 1.05 - .32 * S)
    # blood: thick along the edge, thrown back across the iron, a little on the wood
    wet = m & (out_to < 1.3 + 2.2 * stain + 2.2 * np.sin(T * 1.1 + 1) ** 4) & (T > 13)
    wet |= m & (stain + .5 * pits > 1.55)
    wet |= fill(haft) & (T > 17) & (T < 24) & (stain + .6 * pits > .7)
    lum = rgb @ np.array([.3, .59, .11]) / 255
    rgb[wet] = (hue("#780b07") * (.34 + 1.15 * lum[..., None]))[wet]

    def grown(px):
        im = Image.fromarray((shape * 255).astype(np.uint8))
        dr = ImageDraw.Draw(im)
        for pts in (blade, haft, eye, poll, cap):
            q = [at(*p) for p in pts]
            dr.line(q + q[:2], fill=255, width=max(1, round(2 * px * k)), joint="curve")
        return np.asarray(im) > 0
    full = np.zeros((big, big, 4))
    rim, line = grown(1.55), grown(.85)
    full[rim] = (232, 214, 176, 255)
    full[line] = (6, 4, 3, 255)
    full[shape, :3] = rgb[shape]
    full[..., :3] = np.where(rim[..., None], full[..., :3], (232, 214, 176))
    out = np.asarray(Image.fromarray(np.clip(full, 0, 255).astype(np.uint8), "RGBA").resize((size, size), Image.BOX)).copy()
    # Hard edges only: some systems show half-transparent pointer pixels in the wrong colour.
    out[..., 3] = np.where(out[..., 3] >= 110, 255, 0)
    return Image.fromarray(out, "RGBA")


def mist(n=256):
    """Ground mist for csqc/fog.qc: soft banks with gaps between them. Repeats."""
    rng = np.random.default_rng(8)
    a = np.zeros((n, n))
    f = np.fft.fftfreq(n) * n
    fx, fy = np.meshgrid(f, f)
    r = np.hypot(fx * .7, fy * 1.3)
    for lo, hi, g in ((1, 4, 1), (4, 10, .55), (10, 28, .22)):
        k = np.fft.fft2(rng.normal(0, 1, (n, n))) * ((r >= lo) & (r < hi))
        v = np.fft.ifft2(k).real
        a += g * v / v.std()
    a = np.clip((a - a.mean()) / a.std() * .24 + .46, 0, 1)
    a = a * a * (3 - 2 * a)
    im = np.full((n, n, 4), 255, np.uint8)
    im[..., 3] = (a * 255).astype(np.uint8)
    return Image.fromarray(im, "RGBA")


def spray():
    """Four drops of anything, for qdc/particles/qdc.cfg: eight dots across, no soft
    edges, and not one of them round."""
    rows = ("..xx......xxx....xxxxx..xxxxxx..xxxxxxx..xxxxxx...xx.xx....x....", "........xx....xxxxxx.xxx.xxxxxx..xxxxxx.xxxxxxx.x..xxx......x...",
            "...x......xxx.....xxxx..xxxxxxxxxxxxxxx...xxxxx.x..xxxx.....xx..", "..........xxxx...xxxxxx..xxxxxxx.xxxxxx...xxxx.....xx....x......")
    rng = np.random.default_rng(12)
    im = np.zeros((8, 32, 4), np.uint8)
    for k, r in enumerate(rows):
        on = np.array([c == "x" for c in r]).reshape(8, 8)
        im[:, k * 8:k * 8 + 8, :3] = (rng.uniform(.55, 1, (8, 8)) * 255).astype(np.uint8)[..., None]
        im[:, k * 8:k * 8 + 8, 3] = on * 255
    return Image.fromarray(im, "RGBA").resize((256, 64), Image.NEAREST)


def main():
    os.makedirs(OUT, exist_ok=True)
    pics = {f"item{i + 1}": f() for i, f in enumerate(ITEMS)}
    pics.update(potion=potion(), gold=gold(), key_s=key("steel"), key_g=key("gold"), heart=heart(), rocket=rocket(),
                nails=nails(), skull=skull(), inv=inventory_panel(), panel=plain_panel(300, 260), slot=slot_back(),
                card1=card("blue"), card2=card("blood"), card3=card("violet"), card4=card("green"),
                sbar=status_bar(), lifeback=life_back(), lifeblood=life_blood(), lifejaw=life_jaw(), bar=bar_frame(), mapframe=map_frame(), socket=socket(), parcel=parcel())
    pics.update({f"item{19 + i}": rune(i, m) for i, m in enumerate(("blood", "blue", "green", "gold", "violet", "steel"))})
    pics["item25"] = belt()
    pics["item26"] = WEAPONS["shotgun"]()        # not a thing to pick up: everybody has it
    pics.update(item40=WEAPONS["runeaxe"](), item41=WEAPONS["runesword"](), item42=WEAPONS["runestaff"](), item43=WEAPONS["whalebow"](), item44=talisman(), item45=pelt())
    pics.update({f"num{c}": numeral(c, "bone") for c in STROKES})
    pics.update({f"numr{c}": numeral(c, "blood") for c in STROKES})
    pics.update({f"ab{i + 1}": ability(i + 1) for i in range(16)})
    pics.update({f"hurt{i}": hurt(i) for i in range(1, 5)})
    pics["eyes"] = eyes()
    pics.update({f"ps_{k}": bonus(k) for k in ("dmg", "arm", "hp", "crit", "leech", "spd")})
    pics = {k: v.image() for k, v in pics.items()}
    pics.update({f"face{c + 1}_{h}": faces(n, h) for c, n in enumerate(FACES) for h in range(5)})
    pics["dark"] = darkness()
    pics["mist"] = mist()
    pics["spray"] = spray()
    pics.update({f"cursor{n}": cursor(n) for n in CURSOR_SIZES})
    for k, im in pics.items():
        im.save(os.path.join(OUT, k + ".tga"))
    print(f"wrote {len(pics)} pictures to {os.path.normpath(OUT)}")
    return pics


def map_frame():
    """Thin border for the minimap; the middle stays see-through."""
    a = Art(160, 160, 7)
    frame(a, 0, 0, 160, 160, 4, "rust")
    for x, y in ((0, 0), (149, 0), (0, 149), (149, 149)):
        a.rect(x + 1, y + 1, x + 10, y + 10, "iron", 3, bright=0.05)
        bolt_head(a, x + 5.5, y + 5.5, 2.6)
    return a


if __name__ == "__main__":
    main()
