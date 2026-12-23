#!/usr/bin/env python3
"""Generate the pixel art for the inventory, HUD and settings screens.

    python3 tools/make_art.py        writes qdc/gfx/qdc/*.tga

Every picture is built from simple shapes. Each shape gets a material (a ramp
of six colours, dark to light) and a bevel; the shading, dark outline and
grain are worked out from that, so everything looks lit from the top left.
Change a shape or a colour ramp, run this again and restart the game.
"""
import math
import os
import random

import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "gfx", "qdc")
C = 24          # pixels per inventory cell
SS = 6          # shapes are drawn this much larger, then reduced

RAMPS = {
    "steel": ["#1b1e27", "#363c49", "#596273", "#8590a0", "#b7c2cc", "#f0f7fa"],
    "dark": ["#0e0e13", "#1d1e27", "#30323e", "#4a4d5c", "#6d7181", "#9ea2b0"],
    "gold": ["#331a08", "#66370d", "#9f6215", "#d0932a", "#f2c653", "#fff2ac"],
    "wood": ["#1c0f08", "#38200f", "#573518", "#794e25", "#9d6d38", "#c4965a"],
    "leather": ["#1b0e09", "#381d11", "#58301b", "#7a4728", "#a0663b", "#c68f59"],
    "blood": ["#1e0306", "#44060b", "#770d11", "#ab1a19", "#dc3b2b", "#ff8c65"],
    "blue": ["#061136", "#0d2468", "#1746a5", "#2b78dc", "#5fb6fa", "#d2f4ff"],
    "violet": ["#170627", "#331058", "#5a1f94", "#8a3dc9", "#bb79ee", "#f0d1ff"],
    "green": ["#07190b", "#103716", "#1e5c26", "#378b3a", "#6cc05b", "#c8f7a4"],
    "bone": ["#2a2018", "#574632", "#887354", "#b39d78", "#d9c8a4", "#f8f0d8"],
    "hell": ["#22060a", "#4d0f12", "#842016", "#c4461a", "#f58a2b", "#ffe592"],
    "stone": ["#0f0d0d", "#1c1917", "#2a2622", "#3a352f", "#4d463e", "#686055"],
    "cloth": ["#180d16", "#2f1726", "#4c2436", "#6d384a", "#925464", "#bd8089"],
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
        for dx, dy, v in ((0, 0, 255), (1, 0, 200), (-1, 0, 200), (0, 1, 200), (0, -1, 200)):
            self.dot(x + dx, y + dy, (v, v, min(255, v + 20)))

    def image(self):
        out = np.zeros((self.h, self.w, 4), np.uint8)
        out[..., :3] = np.clip(self.rgb, 0, 255)
        out[..., 3] = self.a * 255
        return Image.fromarray(out, "RGBA")


# ---------------------------------------------------------------------------
# Items (sizes match Item_BaseSize in src/ssqc/items.qc)
# ---------------------------------------------------------------------------
def grip(a, cx, y1, y2, mat="leather"):
    a.rect(cx - 2, y1, cx + 2, y2, mat, 2)
    for y in range(int(y1) + 1, int(y2), 3):
        a.dot(cx - 2, y + 1, RAMPS[mat][0]); a.dot(cx - 1, y, RAMPS[mat][0])
        a.dot(cx, y, RAMPS[mat][1]); a.dot(cx + 1, y - 1, RAMPS[mat][1])


def cleaver():
    a = Art(C, C * 3)
    grip(a, 9, 46, 66, "wood")
    a.poly([(6, 8), (17, 5), (20, 12), (19, 42), (13, 46), (6, 46)], "steel", 3)
    a.line([(18, 13), (17.5, 40)], 1, "steel", 1, bright=0.35, outline=False)
    a.oval(8, 10, 12, 14, "dark", 1)
    a.rect(5, 45, 13, 48, "dark", 2)
    for x, y in ((17, 30), (18, 24), (16, 36), (17, 38)):
        a.dot(x, y, RAMPS["blood"][3])
    return a


def longsword():
    a = Art(C, C * 3)
    a.poly([(12, 2), (16, 9), (15.5, 50), (8.5, 50), (8, 9)], "steel", 3)
    a.line([(12, 10), (12, 44)], 1, "dark", 1, outline=False)
    a.line([(4, 50), (20, 50)], 4, "gold", 2)
    grip(a, 12, 53, 64)
    a.oval(8, 63, 16, 71, "gold", 3)
    a.oval(10.5, 65.5, 13.5, 68.5, "blood", 1, outline=False, bright=0.2)
    a.glint(10, 12)
    return a


def waraxe():
    a = Art(C * 2, C * 3)
    a.line([(24, 5), (24, 67)], 4, "wood", 2)
    for s in (-1, 1):
        a.poly([(24 + s * 2, 12), (24 + s * 10, 9), (24 + s * 20, 4), (24 + s * 22, 16), (24 + s * 20, 32),
                (24 + s * 10, 26), (24 + s * 2, 25)], "steel", 4)
        a.line([(24 + s * 20.5, 7), (24 + s * 21.5, 17), (24 + s * 20, 29)], 1, "steel", 1, bright=0.4, outline=False)
    a.rect(20, 11, 28, 27, "dark", 3)
    a.oval(21, 15, 27, 22, "blood", 3)
    a.poly([(22, 5), (24, 1), (26, 5), (26, 10), (22, 10)], "steel", 2)
    for y in (48, 52, 56, 60):
        a.line([(22, y), (26, y - 2)], 2, "leather", 1, outline=False)
    a.oval(21, 65, 27, 71, "dark", 2)
    return a


def mace():
    a = Art(C, C * 3)
    a.line([(12, 26), (12, 64)], 4, "wood", 2)
    for i in range(8):
        t = i * math.pi / 4
        x, y = 12 + math.cos(t) * 10, 14 + math.sin(t) * 10
        a.poly([(12 + math.cos(t + 0.5) * 6, 14 + math.sin(t + 0.5) * 6), (x, y),
                (12 + math.cos(t - 0.5) * 6, 14 + math.sin(t - 0.5) * 6)], "steel", 2)
    a.oval(4.5, 6.5, 19.5, 21.5, "dark", 6, bright=0.08)
    a.rect(8, 23, 16, 28, "gold", 2)
    grip(a, 12, 48, 66)
    a.oval(8.5, 64, 15.5, 71, "dark", 3)
    return a


def staff():
    a = Art(C, C * 4)
    a.line([(12, 22), (13, 46), (11, 70), (12, 93)], 4, "wood", 2)
    a.line([(12, 26), (5, 20), (4, 11), (8, 4)], 3, "wood", 2)
    a.line([(12, 26), (19, 20), (20, 11), (16, 4)], 3, "wood", 2)
    a.oval(6.5, 7.5, 17.5, 18.5, "violet", 5, bright=0.15)
    a.glint(10, 11)
    for y in (32, 52, 74):
        a.rect(8, y, 16, y + 3, "gold", 1)
    for y in (38, 44, 60, 66):
        a.dot(12, y, RAMPS["violet"][4]); a.dot(12, y + 1, RAMPS["violet"][5]); a.dot(13, y + 2, RAMPS["violet"][4])
    return a


def stormrod():
    a = Art(C, C * 3)
    a.line([(12, 22), (12, 66)], 4, "dark", 2)
    for y in (26, 32, 38):
        a.oval(6, y, 18, y + 5, "gold", 2)
    a.oval(5, 4, 19, 18, "blue", 6, bright=0.12)
    a.line([(7, 20), (4, 12)], 2, "steel", 1); a.line([(17, 20), (20, 12)], 2, "steel", 1)
    pts = [(12, 5), (9, 9), (13, 11), (10, 16)]
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        for t in np.linspace(0, 1, 6):
            a.dot(round(x1 + (x2 - x1) * t), round(y1 + (y2 - y1) * t), (240, 250, 255))
    grip(a, 12, 48, 62)
    a.poly([(9, 65), (15, 65), (12, 71)], "steel", 2)
    return a


def caster(second=False):
    a = Art(C * 2, C * 2)
    if not second:
        # The Bolt Caster: a crossbow with a glowing string, pointing left
        for s in (-1, 1):
            for k in range(20):
                y, x = 24 + s * k, 15 - 5 * (k / 20) + 14 * (k / 20) ** 2
                a.rect(x - 2, y - 1, x + 3, y + 1, "steel", 2)
            for k in range(18):
                a.rect(35 - k * 0.75, 24 + s * k, 36.5 - k * 0.75, 25 + s * k, "blue", 2, bright=0.45)
        a.poly([(8, 21), (34, 21), (46, 24), (46, 35), (39, 34), (32, 28), (8, 28)], "leather", 4)
        a.rect(6, 22, 34, 25, "dark", 2)
        a.rect(30, 28, 34, 36, "leather", 2)
        a.oval(2, 20, 9, 27, "blue", 2, bright=0.4)
        a.glint(20, 23)
        return a
    # stock and body, pointing left
    a.poly([(28, 20), (45, 24), (46, 36), (39, 38), (30, 30)], "dark" if second else "leather", 4)
    a.rect(8, 16, 33, 28, "dark", 4)
    if second:
        for y in (17, 24):
            a.rect(1, y, 12, y + 4, "steel", 2)
        a.rect(14, 10, 27, 17, "steel", 3)
        a.rect(16, 27, 23, 40, "dark", 3)
        for x in (17, 19, 21):
            a.dot(x, 30, RAMPS["blue"][4]); a.dot(x, 34, RAMPS["blue"][4])
    else:
        a.rect(1, 19, 11, 25, "steel", 3)
        a.rect(16, 11, 26, 16, "steel", 2)
    a.rect(12, 19, 26, 24, "blue", 3, bright=0.25)
    a.rect(26, 28, 31, 39, "leather", 2)
    a.oval(0, 20, 4, 24, "blue", 2, bright=0.4)
    a.glint(15, 20)
    return a


def helm():
    a = Art(C * 2, C * 2)
    a.poly([(8, 24), (10, 12), (17, 5), (24, 3), (31, 5), (38, 12), (40, 24), (40, 38), (33, 45), (27, 42), (21, 42), (15, 45), (8, 38)], "steel", 6)
    a.poly([(12, 22), (22, 25), (22, 29), (12, 27)], "dark", 1, bright=-0.3)
    a.poly([(36, 22), (26, 25), (26, 29), (36, 27)], "dark", 1, bright=-0.3)
    a.rect(22.5, 5, 25.5, 40, "gold", 2)
    for y in (32, 35, 38):
        for x in (16, 19, 29, 32):
            a.dot(x, y, RAMPS["dark"][0])
    for s in (-1, 1):
        a.poly([(24 + s * 15, 16), (24 + s * 22, 11), (24 + s * 21, 2), (24 + s * 18, 8), (24 + s * 13, 10)], "bone", 3)
    return a


def hauberk():
    a = Art(C * 2, C * 3)
    a.poly([(10, 10), (17, 5), (31, 5), (38, 10), (46, 16), (43, 32), (36, 29), (37, 66), (24, 69), (11, 66), (12, 29), (5, 32), (2, 16)], "dark", 5, bright=0.05)
    m = a.a.copy()
    for y in range(12, 66):          # chain links
        for x in range(4, 45):
            if m[y, x] and (x + (y // 2) * 2) % 4 == 0 and y % 2 == 0:
                a.dot(x, y, a.rgb[y, x] * 1.7 + 12)
    a.poly([(15, 14), (24, 18), (33, 14), (34, 34), (24, 41), (14, 34)], "steel", 5)
    a.line([(24, 19), (24, 39)], 1, "dark", 1, outline=False)
    a.oval(20, 23, 28, 31, "gold", 3); a.oval(22, 25, 26, 29, "blood", 2, bright=0.2, outline=False)
    for s in (-1, 1):
        a.oval(24 + s * 16 - 8, 7, 24 + s * 16 + 8, 20, "steel", 5)
        a.dot(24 + s * 16, 13, RAMPS["gold"][4])
    a.rect(11, 45, 37, 51, "leather", 3); a.rect(20, 44, 28, 52, "gold", 2)
    a.ring(14, 2, 34, 13, 3, "leather", 2)
    return a


def gauntlets():
    a = Art(C * 2, C * 2)
    for ox, flip in ((1, 1), (24, -1)):
        X = lambda v: ox + (v if flip == 1 else 22 - v)
        for i, (x, y) in enumerate(((5, 8), (9, 5), (13, 5), (17, 8))):
            a.line([(X(x), y), (X(x), 20)], 4, "steel", 2)
        a.line([(X(20), 22), (X(17), 28)], 4, "steel", 2)
        a.poly([(X(3), 17), (X(19), 17), (X(18), 31), (X(5), 31)], "steel", 4)
        a.poly([(X(5), 30), (X(18), 30), (X(21), 45), (X(2), 45)], "leather", 4)
        a.line([(X(4), 32), (X(19), 32)], 2, "gold", 1)
        a.line([(X(3), 43), (X(20), 43)], 2, "gold", 1)
        for x in (6, 10, 14):
            a.dot(X(x), 20, RAMPS["gold"][5])
    return a


def greaves():
    a = Art(C * 2, C * 2)
    for ox in (2, 24):
        a.poly([(ox + 5, 3), (ox + 17, 3), (ox + 16, 32), (ox + 5, 32)], "leather", 4)
        a.poly([(ox + 5, 31), (ox + 16, 31), (ox + 17, 45), (ox - 1, 45), (ox + 0, 40)], "leather", 4)
        a.poly([(ox + 6, 5), (ox + 14, 5), (ox + 13, 30), (ox + 10, 34), (ox + 6, 30)], "steel", 4)
        a.poly([(ox + 0, 40), (ox + 7, 36), (ox + 9, 42), (ox - 1, 44)], "steel", 2)
        a.line([(ox + 5, 12), (ox + 16, 12)], 2, "gold", 1)
        a.line([(ox + 5, 25), (ox + 16, 25)], 2, "gold", 1)
    return a


def ring():
    a = Art(C, C)
    a.ring(4, 7, 20, 22, 3.4, "gold", 2)
    a.poly([(12, 1), (17, 5), (12, 11), (7, 5)], "blood", 3, bright=0.15)
    a.glint(11, 4)
    return a


def amulet():
    a = Art(C, C)
    a.ring(4, -6, 20, 13, 1.6, "gold", 1)
    a.oval(5, 9, 19, 23, "gold", 4)
    a.oval(8, 12, 16, 20, "violet", 3, bright=0.2)
    a.glint(11, 14)
    return a


def hellblade():
    a = Art(C, C * 4)
    pts_l, pts_r = [], []
    for i in range(9):
        y = 6 + i * 7.5
        w = 3.2 + (i % 2) * 2 + i * 0.25
        pts_l.append((12 - w, y)); pts_r.append((12 + w, y))
    a.poly([(12, 0)] + pts_r + pts_l[::-1], "hell", 4)
    a.line([(12, 8), (12, 60)], 2, "dark", 1, outline=False)
    for y in (16, 28, 40, 52):
        a.dot(12, y, RAMPS["hell"][5]); a.dot(11, y + 1, RAMPS["hell"][4]); a.dot(12, y + 2, RAMPS["hell"][5])
    a.poly([(1, 62), (6, 67), (18, 67), (23, 62), (21, 72), (3, 72)], "dark", 3, bright=0.1)
    grip(a, 12, 73, 87, "blood")
    a.oval(7, 86, 17, 95, "bone", 4)
    a.dot(10, 90, (20, 5, 5)); a.dot(13, 90, (20, 5, 5))
    a.glint(10, 7)
    return a


def grenades():
    a = Art(C * 3, C * 2)
    a.poly([(48, 16), (68, 18), (71, 32), (62, 34), (50, 27)], "wood", 5)
    a.rect(2, 12, 26, 24, "steel", 6); a.oval(0, 11, 7, 25, "dark", 3); a.oval(1.5, 14, 5.5, 22, "dark", 1, bright=-0.5)
    a.rect(24, 10, 52, 27, "dark", 5)
    a.oval(26, 14, 46, 34, "steel", 7)
    for i in range(5):
        t = i * math.tau / 5 - 0.4
        a.oval(36 + math.cos(t) * 6 - 2, 24 + math.sin(t) * 6 - 2, 36 + math.cos(t) * 6 + 2, 24 + math.sin(t) * 6 + 2, "dark", 1, bright=-0.2)
    a.rect(48, 26, 53, 40, "wood", 3)
    a.rect(10, 24, 20, 28, "wood", 2)
    a.rect(30, 6, 42, 10, "gold", 2)
    return a


def nailgun():
    a = Art(C * 3, C * 2)
    a.poly([(50, 14), (69, 16), (71, 30), (62, 33), (52, 25)], "leather", 5)
    for y in (10, 17, 24):
        a.rect(1, y, 32, y + 5, "steel", 2)
        a.oval(0, y, 4, y + 5, "dark", 1, bright=-0.3)
    a.rect(12, 8, 17, 31, "gold", 2)
    a.rect(28, 7, 54, 29, "dark", 5, bright=0.05)
    a.rect(33, 11, 48, 17, "gold", 3)
    a.poly([(30, 28), (42, 28), (39, 45), (28, 45)], "steel", 3)
    for y in (32, 36, 40):
        a.line([(30, y), (39, y)], 1, "gold", 1, outline=False)
    a.rect(47, 28, 52, 41, "leather", 3)
    return a


def rockets():
    a = Art(C * 4, C * 2)
    a.rect(8, 12, 88, 27, "green", 6)
    a.poly([(0, 8), (10, 12), (10, 27), (0, 31)], "dark", 4); a.oval(0, 12, 5, 27, "dark", 1, bright=-0.4)
    a.poly([(86, 12), (95, 9), (95, 30), (86, 27)], "dark", 3)
    for x in (22, 62, 78):
        a.rect(x, 11, x + 4, 28, "gold", 2)
    a.rect(38, 4, 54, 11, "dark", 3); a.oval(39, 5, 43, 10, "blood", 2, bright=0.3)
    a.rect(34, 27, 40, 42, "leather", 3); a.rect(56, 27, 62, 38, "leather", 3)
    a.poly([(28, 16), (34, 19), (28, 23)], "blood", 2, bright=0.2)
    return a


ITEMS = [cleaver, longsword, waraxe, mace, staff, caster, helm, hauberk, gauntlets, greaves, ring, amulet,
         hellblade, stormrod, lambda: caster(True), grenades, nailgun, rockets]


# ---------------------------------------------------------------------------
# HUD icons
# ---------------------------------------------------------------------------
def potion():
    a = Art(C, C)
    a.rect(9, 1, 15, 5, "wood", 2)
    a.rect(10, 4, 14, 9, "steel", 2)
    a.oval(3, 7, 21, 23, "blood", 6, bright=0.1)
    a.line([(6, 12), (18, 12)], 1, "blood", 1, bright=0.4, outline=False)
    a.glint(8, 15)
    return a


def gold():
    a = Art(C, C)
    for x, y in ((8, 15), (14, 16), (3, 17), (11, 11), (6, 12), (15, 12), (10, 7)):
        a.oval(x - 2, y, x + 7, y + 6, "gold", 2)
    return a


def key(mat):
    a = Art(C, C)
    a.ring(6, 1, 18, 12, 3, mat, 2)
    a.rect(10.5, 11, 13.5, 23, mat, 2)
    a.rect(13, 16, 18, 18.5, mat, 1); a.rect(13, 20, 17, 22.5, mat, 1)
    return a


def heart():
    a = Art(C, C)
    t = np.linspace(0, math.tau, 60)
    a.poly([(12 + 0.62 * 16 * math.sin(s) ** 3, 11 - 0.62 * (13 * math.cos(s) - 5 * math.cos(2 * s) - 2 * math.cos(3 * s) - math.cos(4 * s))) for s in t], "blood", 6, bright=0.1)
    a.glint(7, 7)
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


def gem(mat, shape):
    """A cut stone: outline, lit upper facets, dark lower ones."""
    a = Art(C, C, 3)
    pts = {"round": [(8, 3), (16, 3), (21, 8), (21, 15), (16, 21), (8, 21), (3, 15), (3, 8)],
           "tall": [(12, 1), (19, 7), (19, 16), (12, 23), (5, 16), (5, 7)],
           "brilliant": [(6, 4), (18, 4), (23, 10), (12, 22), (1, 10)]}[shape]
    a.poly(pts, mat, 5, bright=0.1)
    cx, cy = 12, 11
    inner = [(cx + (x - cx) * 0.5, cy + (y - cy) * 0.5) for x, y in pts]
    a.poly(inner, mat, 2, bright=0.32, outline=False)
    for x, y in pts:
        a.line([(cx + (x - cx) * 0.5, cy + (y - cy) * 0.5), (cx + (x - cx) * 0.88, cy + (y - cy) * 0.88)], 0.7, mat, 1, bright=0.5, outline=False)
    a.glint(9, 7)
    return a


def socket():
    a = Art(C, C)
    a.oval(1, 1, 23, 23, "steel", 4)
    a.oval(5, 5, 19, 19, "dark", 1, bright=-0.35)
    return a


def parcel():
    a = Art(C, C)
    a.poly([(3, 9), (8, 6), (17, 6), (21, 10), (22, 20), (17, 23), (6, 23), (2, 19)], "cloth", 6)
    a.poly([(9, 6), (7, 1), (12, 3), (17, 1), (15, 6)], "cloth", 3, bright=0.1)
    a.line([(8, 6), (16, 6)], 1.6, "gold", 1)
    a.oval(9, 11, 15, 17, "blood", 2, bright=0.3)
    a.dot(12, 14, (10, 0, 0)); a.dot(12, 13, (10, 0, 0)); a.dot(12, 15, (10, 0, 0))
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
    else:           # Rain of Bolts
        for x, y in ((10, 12), (24, 9), (38, 12), (17, 28), (31, 28)):
            arrow(a, x, y, 0.8, 82)
        a.oval(4, 38, 44, 46, "blue", 2, bright=-0.1)
        a.oval(12, 40, 36, 44, "blue", 1, bright=0.3)
    return a


def bonus(kind):
    a = Art(48, 48, 60)
    if kind == "dmg":
        little_sword(a, 22, 27, 1.35, -45)
        a.poly(star(38, 10, 9, 3, 4), "hell", 2, bright=0.3)
    elif kind == "arm":
        a.poly([(24, 3), (43, 9), (41, 28), (24, 45), (7, 28), (5, 9)], "gold", 3)
        a.poly([(24, 8), (38, 13), (36, 27), (24, 39), (12, 27), (10, 13)], "steel", 6)
    elif kind == "hp":
        t = np.linspace(0, math.tau, 60)
        a.poly([(24 + 1.25 * 16 * math.sin(s) ** 3, 22 - 1.25 * (13 * math.cos(s) - 5 * math.cos(2 * s) - 2 * math.cos(3 * s) - math.cos(4 * s))) for s in t], "blood", 8, bright=0.1)
        a.glint(15, 14)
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
def stone_back(w, h, seed=3, tint=(1, 0.93, 0.86)):
    """Worn dark stone slabs."""
    rng = np.random.default_rng(seed)
    base = np.zeros((h, w))
    for size, amp in ((48, 9), (20, 6), (8, 4)):
        g = rng.normal(0, 1, (h // size + 2, w // size + 2))
        base += np.asarray(Image.fromarray(g).resize((w, h), Image.BICUBIC)) * amp
    base = 30 + base * 0.8 + rng.normal(0, 2.5, (h, w))
    base = np.round(base / 5) * 5              # few shades, so it stays pixel art
    y = 0
    row = 0
    while y < h:                               # mortar lines
        base[y:y + 1] -= 14
        if y + 1 < h: base[y + 1] += 7
        for x in range((row % 2) * 40, w, 80):
            base[y:y + 34, x:x + 1] -= 14
            if x + 1 < w: base[y:y + 34, x + 1] += 6
        y += 34; row += 1
    return np.clip(base[..., None] * np.array(tint), 4, 90)


def frame(a, x1, y1, x2, y2, t=6, mat="gold"):
    """A raised metal border."""
    def dr(d):
        d.rectangle([x1 * SS, y1 * SS, x2 * SS - 1, y2 * SS - 1], fill=255)
        d.rectangle([(x1 + t) * SS, (y1 + t) * SS, (x2 - t) * SS - 1, (y2 - t) * SS - 1], fill=0)
    a.paint(a.mask(dr), mat, t / 2, grain=0.07)


def well(rgb, x, y, w, h, deep=0.42):
    """A slot sunk into the stone."""
    r = rgb[y:y + h, x:x + w]
    r *= deep
    r[:2] *= 0.35; r[:, :2] *= 0.45
    r[-1:] = r[-1:] * 0.5 + np.array([92, 78, 60]) * 0.9
    r[:, -1:] = r[:, -1:] * 0.5 + np.array([92, 78, 60]) * 0.8


def ghost(rgb, art, x, y, w, h):
    """A faint picture of what belongs in a slot."""
    ox, oy = x + (w - art.w) // 2, y + (h - art.h) // 2
    m = art.a
    g = art.rgb.mean(axis=2)[..., None] * np.array([0.30, 0.27, 0.23])
    part = rgb[oy:oy + art.h, ox:ox + art.w]
    part[m] = part[m] * 0.35 + g[m] * 0.85


# Keep in step with Slot_Pos/Slot_Size in src/csqc/inventory.qc (in cells).
SLOTS = {1: (0.15, 0.1, 2, 4), 11: (2.25, 0.1, 1, 4), 2: (3.4, 0.1, 2, 2), 3: (3.4, 2.4, 2, 3), 4: (0.25, 4.5, 2, 2), 5: (7.75, 4.5, 2, 2),
         6: (7.65, 0.6, 1, 1), 7: (8.95, 0.6, 1, 1), 8: (6.25, 0.6, 1, 1), 9: (5.8, 2.2, 4, 2)}
GRID_Y = 7.1


def inventory_panel():
    W, H = 11 * C, 17 * C
    a = Art(W, H, 9)
    a.rgb[:] = stone_back(W, H)
    a.a[:] = True
    ox, oy = C // 2, int(1.35 * C)
    for s, (x, y, w, h) in SLOTS.items():
        X, Y, SW, SH = round(ox + x * C), round(oy + y * C), w * C, h * C
        frame(a, X - 3, Y - 3, X + SW + 3, Y + SH + 3, 3, "dark")
        a.rgb[Y:Y + SH, X:X + SW] = stone_back(SW, SH, s + 20)
        well(a.rgb, X, Y, SW, SH, 0.5)
        g = {1: longsword, 2: helm, 3: hauberk, 4: gauntlets, 5: greaves, 6: ring, 7: ring, 8: amulet, 9: grenades, 11: cleaver}[s]()
        ghost(a.rgb, g, X, Y, SW, SH)
    gy = round(oy + GRID_Y * C)
    frame(a, ox - 5, gy - 5, ox + 10 * C + 5, gy + 4 * C + 5, 5, "gold")
    a.rgb[gy:gy + 4 * C, ox:ox + 10 * C] = stone_back(10 * C, 4 * C, 77)
    for i in range(10):
        for j in range(4):
            well(a.rgb, ox + i * C, gy + j * C, C, C, 0.55)
    frame(a, 0, 0, W, H, 7, "gold")
    frame(a, 7, 7, W - 7, H - 7, 2, "dark")
    for x, y in ((0, 0), (W - 20, 0), (0, H - 20), (W - 20, H - 20)):     # corner studs
        a.rect(x + 1, y + 1, x + 19, y + 19, "gold", 4)
        a.oval(x + 4, y + 4, x + 16, y + 16, "blood", 5, bright=0.08)
        a.glint(x + 8, y + 8)
    # title plate
    a.poly([(W / 2 - 62, 2), (W / 2 + 62, 2), (W / 2 + 54, 22), (W / 2 - 54, 22)], "gold", 4)
    a.poly([(W / 2 - 55, 5), (W / 2 + 55, 5), (W / 2 + 49, 19), (W / 2 - 49, 19)], "dark", 2, bright=-0.12, outline=False)
    return a


def plain_panel(w, h, seed=5, mat="gold", studs=True):
    a = Art(w, h, seed)
    a.rgb[:] = stone_back(w, h, seed)
    a.a[:] = True
    frame(a, 0, 0, w, h, 6, mat)
    frame(a, 6, 6, w - 6, h - 6, 2, "dark")
    if studs:
        for x, y in ((0, 0), (w - 14, 0), (0, h - 14), (w - 14, h - 14)):
            a.rect(x + 1, y + 1, x + 13, y + 13, mat, 4)
            a.oval(x + 4, y + 4, x + 10, y + 10, "blood", 3, bright=0.1)
    return a


def slot_back():
    a = Art(C * 2, C * 2, 4)
    a.rgb[:] = stone_back(C * 2, C * 2, 8)
    a.a[:] = True
    well(a.rgb, 3, 3, C * 2 - 6, C * 2 - 6, 0.5)
    frame(a, 0, 0, C * 2, C * 2, 4, "gold")
    return a


def card(accent):
    """Class choice card."""
    a = plain_panel(224, 140, 12, "dark", False)
    a.rect(6, 6, 218, 12, accent, 3)
    return a


def orb_frame():
    a = Art(96, 96, 6)
    a.ring(3, 3, 93, 93, 9, "gold", 4)
    a.ring(10, 10, 86, 86, 3, "dark", 2)
    for i in range(8):
        t = i * math.tau / 8 + math.pi / 8
        x, y = 48 + math.cos(t) * 40.5, 48 + math.sin(t) * 40.5
        a.oval(x - 4, y - 4, x + 4, y + 4, "steel", 3)
    for s in (-1, 1):                         # claws gripping the glass
        a.poly([(48 + s * 40, 58), (48 + s * 47, 80), (48 + s * 36, 95), (48 + s * 22, 95), (48 + s * 34, 82)], "dark", 5, bright=0.1)
    return a


def orb_fill(empty=False):
    n = 72
    y, x = np.mgrid[0:n, 0:n]
    d = np.hypot(x - 35.5, y - 35.5) / 36
    rng = np.random.default_rng(2)
    swirl = np.sin(x * 0.17 + np.sin(y * 0.13) * 2.2) * 0.09 + np.sin(y * 0.21 + x * 0.08) * 0.07
    lum = 0.62 - d * 0.42 + swirl + rng.normal(0, 0.03, d.shape)
    lum += 0.55 * np.exp(-(((x - 24) / 9) ** 2 + ((y - 20) / 6) ** 2))
    lum += np.where((x + y) % 2 == 0, 0.04, -0.04)
    idx = np.clip(np.round(lum * 5), 0, 5).astype(int)
    out = np.zeros((n, n, 4), np.uint8)
    out[..., :3] = RAMPS["dark" if empty else "blood"][idx] * (0.45 if empty else 1)
    out[..., 3] = (d < 1) * (200 if empty else 255)
    return Image.fromarray(out, "RGBA")


def bar_frame():
    a = Art(320, 28, 6)
    frame(a, 8, 4, 312, 24, 5, "gold")
    for x in (0, 292):
        s = skull()
        m = s.a
        a.rgb[2:26, x + 2:x + 26][m] = s.rgb[m]
        a.a[2:26, x + 2:x + 26] |= m
    return a


CURSOR_SIZES = (24, 32, 40, 48, 64, 80, 96, 128)     # keep in step with Cursor_Update in src/csqc/main.qc


def cursor(size):
    """The mouse pointer: a little axe, drawn afresh at each size so it stays sharp.

    Laid out on a 32 x 32 grid. The spike on top of the haft is what you point
    with, at (2, 2). A black line and then a bright rim go round the whole axe,
    so it shows up against dark and light alike.
    """
    big = max(4, 512 // size) * size
    k = big / 32
    r2 = math.sqrt(0.5)

    def at(t, s):       # t = down the haft, s = out toward the blade
        return ((2 + (t + s) * r2) * k, (2 + (t - s) * r2) * k)

    edge = [(11, 10.6), (13, 12.6), (16, 13.4), (19, 13.2), (22, 12.0), (24.5, 10.2)]
    blade = [(9.5, 1), (11, 6)] + edge + [(20.5, 6), (18.5, 1)]
    inner = [(t + (17 - t) * 0.18, s - 2.6) for t, s in edge]
    haft = [(8, -1.6), (36, -1.6), (36, 1.6), (8, 1.6)]
    spike = [(0, 0), (9, -2.4), (9, 2.4)]
    collar = [(8.5, -3.2), (19, -3.2), (19, 2.2), (8.5, 2.2)]
    parts = [
        (haft, "#ff8a1c"), ([(8, 0), (36, 0), (36, 1.6), (8, 1.6)], "#ffc04a"),
        ([(27, -1.6), (29, -1.6), (29, 1.6), (27, 1.6)], "#8a2f08"),
        ([(31.5, -1.6), (33.5, -1.6), (33.5, 1.6), (31.5, 1.6)], "#8a2f08"),
        (blade, "#b9d3e6"), (edge + inner[::-1], "#ffffff"),
        (spike, "#ffffff"), ([(0, 0), (9, -2.4), (9, 0)], "#b9d3e6"),
        (collar, "#e0301c"), ([(8.5, 0), (19, 0), (19, 2.2), (8.5, 2.2)], "#ff6a3c"),
    ]
    shape = Image.new("L", (big, big), 0)
    d = ImageDraw.Draw(shape)
    for pts, _ in parts:
        d.polygon([at(*p) for p in pts], fill=255)

    def grown(px):      # the shape, fattened by px grid units
        im = shape.copy()
        dr = ImageDraw.Draw(im)
        for pts, _ in parts:
            q = [at(*p) for p in pts]
            dr.line(q + q[:2], fill=255, width=max(1, round(2 * px * k)), joint="curve")
        return im

    out = Image.new("RGBA", (big, big), (255, 226, 64, 0))
    out.paste((255, 226, 64, 255), (0, 0), grown(1.9))
    out.paste((12, 4, 2, 255), (0, 0), grown(1.0))
    d = ImageDraw.Draw(out)
    for pts, c in parts:
        d.polygon([at(*p) for p in pts], fill=c)
    out = np.asarray(out.resize((size, size), Image.BOX)).copy()
    # Hard edges only: some systems show half-transparent pointer pixels in the wrong colour.
    out[..., 3] = np.where(out[..., 3] >= 110, 255, 0)
    return Image.fromarray(out, "RGBA")


def main():
    os.makedirs(OUT, exist_ok=True)
    pics = {f"item{i + 1}": f() for i, f in enumerate(ITEMS)}
    pics.update(potion=potion(), gold=gold(), key_s=key("steel"), key_g=key("gold"), heart=heart(), rocket=rocket(),
                nails=nails(), skull=skull(), inv=inventory_panel(), panel=plain_panel(300, 260), slot=slot_back(),
                card1=card("blue"), card2=card("blood"), card3=card("violet"), card4=card("green"),
                orb_frame=orb_frame(), bar=bar_frame(), mapframe=map_frame(), socket=socket(), parcel=parcel(),
                item19=gem("blood", "round"), item20=gem("blue", "tall"), item21=gem("green", "round"),
                item22=gem("gold", "brilliant"), item23=gem("violet", "tall"), item24=gem("steel", "brilliant"))
    pics.update({f"ab{i + 1}": ability(i + 1) for i in range(12)})
    pics.update({f"ps_{k}": bonus(k) for k in ("dmg", "arm", "hp", "crit", "leech", "spd")})
    pics = {k: v.image() for k, v in pics.items()}
    pics["orb_full"], pics["orb_empty"] = orb_fill(), orb_fill(True)
    pics["dark"] = darkness()
    pics.update({f"cursor{n}": cursor(n) for n in CURSOR_SIZES})
    for k, im in pics.items():
        im.save(os.path.join(OUT, k + ".tga"))
    print(f"wrote {len(pics)} pictures to {os.path.normpath(OUT)}")
    return pics


def map_frame():
    """Thin border for the minimap; the middle stays see-through."""
    a = Art(160, 160, 7)
    frame(a, 0, 0, 160, 160, 4, "gold")
    for x, y in ((0, 0), (149, 0), (0, 149), (149, 149)):
        a.rect(x + 1, y + 1, x + 10, y + 10, "dark", 3, bright=0.1)
        a.oval(x + 3, y + 3, x + 8, y + 8, "gold", 2)
    return a


if __name__ == "__main__":
    main()
