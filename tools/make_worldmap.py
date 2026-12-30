#!/usr/bin/env python3
"""Draws the map of the whole country (J in the game).

    python3 tools/make_worldmap.py            the pictures, and src/csqc/worldmapdata.qc
    python3 tools/make_worldmap.py look       only two small pictures to look at, in /tmp

Everything is drawn twice by the same hand: once in plain ink, with only what the signposts
in Hallowmere talk about, and once in color, with everything. The game lays the ink one down
and puts pieces of the color one over it, each through a soft mask, as you get about
(src/csqc/worldmap.qc). So nothing nobody has found is in the picture they start with.
(If you would rather find places yourself, don't look at the second one.)"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
W, H = 2048, 1152
S = 2                                     # drawn this much larger, then shrunk
INK = (62, 40, 26)
RED = (150, 38, 22)
FONT = os.path.join(ROOT, "tools", "fonts", "IMFe%s28P.ttf")

# color: False = plain ink. secret: also draw what isn't on the signposts
color = secret = True
img = drw = None
rng = random.Random(1)


def noise(w, h, cell, seed):
    """Smooth noise, 0 to 1."""
    r = np.random.RandomState(seed)
    a = Image.fromarray((r.rand(h // cell + 3, w // cell + 3) * 255).astype("uint8"))
    return np.asarray(a.resize((w, h), Image.BICUBIC), dtype=np.float32) / 255


def fill(pts, rgb, outline=0):
    c = tuple(rgb) if color else (255, 255, 255)
    drw.polygon([(x * S, y * S) for x, y in pts], fill=c)
    if outline:
        ink(list(pts) + [pts[0]], outline)


def smooth(pts, step=5.0):
    """A curve through all of them."""
    if len(pts) < 3:
        return list(pts)
    out = []
    p = [pts[0]] + list(pts) + [pts[-1]]
    for i in range(1, len(p) - 2):
        a, b, c, d = p[i - 1:i + 3]
        n = max(2, int(math.dist(b, c) / step))
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b[j] + (c[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * c[j] - d[j]) * t * t
                                    + (3 * b[j] - a[j] - 3 * c[j] + d[j]) * t ** 3) for j in (0, 1)))
    out.append(pts[-1])
    return out


def ink(pts, w=1.6, col=INK, shake=0.5):
    """A line by hand: it shakes a little, and is never the same width for long."""
    q = []
    for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
        n = max(1, int(math.hypot(x2 - x1, y2 - y1) / 5))
        for k in range(n):
            t = k / n
            q.append((x1 + (x2 - x1) * t, y1 + (y2 - y1) * t))
    q.append(pts[-1])
    ph = rng.random() * 9
    r = [(x + rng.gauss(0, shake * 0.5), y + rng.gauss(0, shake * 0.5)) for x, y in q]
    for i, (a, b) in enumerate(zip(r, r[1:])):
        ww = w * (0.8 + 0.35 * math.sin(i * 0.55 + ph))
        drw.line((a[0] * S, a[1] * S, b[0] * S, b[1] * S), fill=col, width=max(1, round(ww * S)))
        if w > 1.5:
            e = ww * S / 2
            drw.ellipse((b[0] * S - e, b[1] * S - e, b[0] * S + e, b[1] * S + e), fill=col)


def wash(pts, rgb, soft=16):
    """Color that ran a bit."""
    global drw
    if not color:
        return
    m = Image.new("L", (W, H), 0)
    ImageDraw.Draw(m).polygon(pts, fill=255)
    m = np.asarray(m.filter(ImageFilter.GaussianBlur(soft)), dtype=np.float32) / 255
    m = np.clip((m + (noise(W, H, 34, len(pts) + int(pts[0][0])) - 0.5) * 0.55) * 1.5 - 0.25, 0, 1) * (m > 0.02)
    edge = np.clip(1 - np.abs(m - 0.45) * 5, 0, 1) * 0.10         # where the water dried
    k = Image.fromarray((m * 255).astype("uint8")).resize(img.size, Image.BILINEAR)
    img.paste(Image.new("RGB", img.size, tuple(rgb)), (0, 0), k)
    d = Image.fromarray((edge * 255).astype("uint8")).resize(img.size, Image.BILINEAR)
    img.paste(Image.new("RGB", img.size, tuple(int(c * 0.6) for c in rgb)), (0, 0), d)
    drw = ImageDraw.Draw(img)


def blob(x, y, rx, ry, n=22, rough=0.16, seed=0):
    r = random.Random(seed + int(x * 7 + y))
    return smooth([(x + math.cos(i * 6.2832 / n) * rx * (1 + r.uniform(-rough, rough)),
                    y + math.sin(i * 6.2832 / n) * ry * (1 + r.uniform(-rough, rough))) for i in range(n + 1)], 8)


# ---- what there is to draw. x, y is where it stands ------------------------------------------------
def pine(x, y, h, rgb=(150, 172, 138)):
    w = h * 0.3
    pts = [(x, y - h)]
    for i in range(1, 4):
        k = i / 3
        pts += [(x + w * k, y - h * (1 - k * 0.86)), (x + w * k * 0.55, y - h * (1 - k * 0.86) - 1)]
    left = [(2 * x - a, b) for a, b in reversed(pts[1:])]
    fill(pts + left, rgb)
    ink(pts + left + [pts[0]], 1.1, shake=0.7)
    for i in range(3):
        yy = y - h * (0.2 + i * 0.22)
        ink([(x + 1, yy), (x + w * (0.75 - i * 0.2), yy + 2)], 0.9)
    ink([(x, y - h * 0.14), (x, y)], 1.6)


def oak(x, y, h, rgb=(158, 176, 118)):
    r = h * 0.42
    ink([(x - 1, y), (x, y - h * 0.4)], 2.2)
    cy = y - h * 0.62
    pts = []
    n = 7
    for i in range(n * 4 + 1):
        a = i * 6.2832 / (n * 4)
        k = r * (0.86 + 0.16 * abs(math.sin(a * n / 2)))
        pts.append((x + math.cos(a) * k, cy + math.sin(a) * k * 0.86))
    fill(pts, rgb)
    ink(pts, 1.2, shake=0.6)
    for i in range(4):
        a = 0.1 + i * 0.32
        ink([(x + math.cos(a) * r * 0.75, cy + math.sin(a) * r * 0.62), (x + math.cos(a + 0.22) * r * 0.5, cy + math.sin(a + 0.22) * r * 0.55)], 0.9)


def bare(x, y, h, lean=0.0, col=INK):
    top = (x + lean * h, y - h)
    ink([(x, y), (x + lean * h * 0.4, y - h * 0.5), top], 1.9, col)
    for i in range(5):
        k = 0.38 + i * 0.12
        s = 1 if i % 2 else -1
        bx, by = x + lean * h * k, y - h * k
        l = h * (0.42 - i * 0.05)
        ink([(bx, by), (bx + s * l * 0.6, by - l * 0.5), (bx + s * l * 0.75, by - l)], 1.0, col)


def mountain(x, y, w, h, rgb=(214, 220, 228), snow=0.5, lean=0.0):
    r = random.Random(int(x * 3 + y))
    top = (x + lean * w, y - h)
    def side(s):
        n = 7
        return [(top[0] + (x + s * w / 2 - top[0]) * (k / n) + r.uniform(-1, 1) * w * 0.025,
                 top[1] + (y - top[1]) * (k / n) ** 0.92 + r.uniform(-1, 1) * h * 0.03) for k in range(1, n + 1)]
    lft, rgt = side(-1), side(1)
    fill([top] + rgt + list(reversed(lft)), rgb)
    # the side away from the light, down a ridge that wanders
    ridge = [top] + [(top[0] + (x + w * 0.05 - top[0]) * k + (1 if i % 2 else -1) * w * 0.035, top[1] + h * k)
                     for i, k in enumerate((0.16, 0.32, 0.5, 0.7, 0.9))]
    shade = tuple(int(c * 0.80) for c in rgb)
    fill(ridge + list(reversed(rgt)), shade)
    if snow:
        cap = [top] + rgt[:2] + [(x + w * 0.1, y - h * (1 - snow)), (x + w * 0.02, y - h * (1.12 - snow)), (x - w * 0.08, y - h * (1 - snow))] + list(reversed(lft[:2]))
        fill(cap, (252, 252, 253))
        fill([top] + rgt[:2] + [(x + w * 0.1, y - h * (1 - snow)), ridge[2], ridge[1]], (222, 230, 240))
    ink([top] + lft, 2.0)
    ink([top] + rgt, 2.4)
    ink(ridge, 1.2)
    for i in range(int(h / 6)):                          # hatching
        k = 0.12 + 0.8 * i / (h / 6)
        yy = top[1] + h * k
        xr = top[0] + (x + w / 2 - top[0]) * k
        xm = top[0] + (x + w * 0.05 - top[0]) * k + w * 0.04
        if xr - xm < 5:
            continue
        a = xm + (xr - xm) * r.uniform(0.05, 0.35)
        ink([(a, yy), (a + (xr - a) * r.uniform(0.45, 0.8), yy + h * 0.10)], 0.9)
    for i in range(3):
        k = r.uniform(0.45, 0.85)
        a = x - w * 0.5 * k * r.uniform(0.2, 0.7)
        ink([(a, y - h * (1 - k)), (a - w * 0.04, y - h * (1 - k) + h * 0.09)], 0.8)


def house(x, y, w=18, rgb=(196, 128, 92), wall=(240, 228, 200), flip=1):
    h = w * 0.55
    f = flip
    fill([(x - w / 2, y), (x + w / 2, y), (x + w / 2, y - h), (x - w / 2, y - h)], wall)
    ink([(x - w / 2, y - h), (x - w / 2, y), (x + w / 2, y), (x + w / 2, y - h)], 1.1)
    g = x - f * w * 0.22                                 # the gable end
    fill([(x - f * w / 2, y - h), (g, y - h * 2), (x + f * w * 0.36, y - h * 2), (x + f * w * 0.56, y - h * 0.9), (x, y - h)], rgb)
    ink([(x - f * w * 0.56, y - h * 0.9), (g, y - h * 2), (x + f * w * 0.36, y - h * 2), (x + f * w * 0.58, y - h * 0.9), (x, y - h * 0.95), (g, y - h * 2)], 1.2)
    ink([(x + f * w * 0.2, y), (x + f * w * 0.2, y - h * 0.5)], 1.6)


def church(x, y, s=1.0, rgb=(170, 160, 170)):
    fill([(x, y), (x + 26 * s, y), (x + 26 * s, y - 14 * s), (x, y - 14 * s)], (236, 226, 204), 1.1)
    fill([(x, y - 14 * s), (x + 4 * s, y - 25 * s), (x + 24 * s, y - 25 * s), (x + 28 * s, y - 14 * s)], rgb, 1.2)
    fill([(x - 11 * s, y), (x, y), (x, y - 30 * s), (x - 11 * s, y - 30 * s)], (240, 230, 208), 1.2)
    fill([(x - 13 * s, y - 30 * s), (x - 5.5 * s, y - 56 * s), (x + 2 * s, y - 30 * s)], rgb, 1.3)
    ink([(x - 5.5 * s, y - 56 * s), (x - 5.5 * s, y - 64 * s)], 1.2)
    ink([(x - 8 * s, y - 61 * s), (x - 3 * s, y - 61 * s)], 1.0)
    for i in range(3):
        ink([(x + (6 + i * 7) * s, y - 4 * s), (x + (6 + i * 7) * s, y - 10 * s)], 1.4)


def turret(x, y, w, h, roof=None, wall=(224, 212, 188), broken=False):
    fill([(x - w / 2, y), (x + w / 2, y), (x + w / 2, y - h), (x - w / 2, y - h)], wall)
    fill([(x + w * 0.12, y), (x + w / 2, y), (x + w / 2, y - h), (x + w * 0.12, y - h)], tuple(int(c * 0.82) for c in wall))
    ink([(x - w / 2, y - h), (x - w / 2, y)], 1.3)
    ink([(x + w / 2, y - h), (x + w / 2, y)], 1.6)
    if roof:
        fill([(x - w * 0.66, y - h), (x, y - h - w * 1.25), (x + w * 0.66, y - h)], roof, 1.3)
    elif broken:
        fill([(x - w / 2, y - h), (x - w * 0.3, y - h - 7), (x - w * 0.1, y - h + 3), (x + w * 0.1, y - h - 11), (x + w * 0.3, y - h + 1), (x + w / 2, y - h - 5), (x + w / 2, y - h + 6), (x - w / 2, y - h + 6)], wall)
        ink([(x - w / 2, y - h), (x - w * 0.3, y - h - 7), (x - w * 0.1, y - h + 3), (x + w * 0.1, y - h - 11), (x + w * 0.3, y - h + 1), (x + w / 2, y - h - 5)], 1.6)
    else:
        q = []
        for i in range(4):
            a = x - w * 0.58 + i * w * 0.32
            q += [(a, y - h), (a, y - h - 4), (a + w * 0.18, y - h - 4), (a + w * 0.18, y - h)]
        fill(q, wall)
        ink(q, 1.2)
    ink([(x - w * 0.12, y - h * 0.55), (x - w * 0.12, y - h * 0.75)], 1.5)


def crag(x, y, w, h, rgb=(206, 204, 190), top=(196, 206, 158), seed=0):
    """A bench of bare rock with grass on it: flat above, sheer below."""
    r = random.Random(seed + int(x + y))
    n = max(5, int(w / 14))
    lip = [(x - w / 2 + w * i / n, y - h + r.uniform(-3, 3) + (8 if i in (0, n) else 0)) for i in range(n + 1)]
    back = [(x - w * 0.44 + w * 0.88 * i / 6, y - h - 13 + r.uniform(-3, 2)) for i in range(7)]
    foot = [(a + r.uniform(-3, 3), y + r.uniform(-5, 4) - (9 if i in (0, n) else 0)) for i, (a, b) in enumerate(lip)]
    fill(lip + list(reversed(back)), top)
    fill(lip + list(reversed(foot)), rgb)
    ink([lip[0]] + back + [lip[-1]], 1.0)
    ink(lip, 2.1)
    ink([lip[0], foot[0]], 1.6)
    ink([lip[-1], foot[-1]], 1.8)
    ink(foot, 1.1)
    for i in range(int(w / 6)):
        k = (i + r.random()) / (w / 6)
        a = x - w / 2 + w * k
        d = h * r.uniform(0.25, 0.8)
        ink([(a, y - h + 4), (a + r.uniform(-2, 2), y - h + 4 + d)], 0.9 if i % 3 else 1.5)
    ink([(x - w * 0.42, y - h * 0.45), (x - w * 0.1, y - h * 0.40), (x + w * 0.38, y - h * 0.5)], 0.8)


def stone(x, y, h=14, rgb=(212, 208, 200)):
    w = h * 0.45
    p = [(x - w / 2, y), (x - w * 0.42, y - h * 0.8), (x + w * 0.1, y - h), (x + w * 0.5, y - h * 0.7), (x + w * 0.5, y)]
    fill(p, rgb)
    ink(p, 1.3)
    ink([(x + w * 0.2, y - h * 0.7), (x + w * 0.22, y - 2)], 0.8)


def grave(x, y, h=9):
    p = [(x - h * 0.32, y), (x - h * 0.32, y - h * 0.7), (x, y - h), (x + h * 0.32, y - h * 0.7), (x + h * 0.32, y)]
    fill(p, (214, 210, 204))
    ink(p, 1.2)


def bird(x, y, s=7):
    ink(smooth([(x - s, y - s * 0.35), (x - s * 0.5, y - s * 0.6), (x, y), (x + s * 0.5, y - s * 0.6), (x + s, y - s * 0.3)], 2), 1.2)


def grass(x, y):
    for d in (-3, 0, 3):
        ink([(x + d * 0.4, y), (x + d, y - 6 - rng.random() * 2)], 0.8)


def waves(x, y, w=22, col=(70, 88, 104)):
    ink(smooth([(x - w / 2 + w * i / 6, y + (2.2 if i % 2 else -1.2)) for i in range(7)], 3), 1.1, col if color else INK)


def water(pts, rgb=(150, 186, 198)):
    fill(pts, rgb)
    ink(pts, 1.7)
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    ink([(cx + (x - cx) * 0.88, cy + (y - cy) * 0.86) for x, y in pts], 0.7)


def smoke(x, y, h=40, s=1.0):
    ink(smooth([(x, y), (x + 5 * s, y - h * 0.25), (x - 2 * s, y - h * 0.5), (x + 9 * s, y - h * 0.75), (x + 5 * s, y - h)], 4), 1.1, (110, 92, 80))
    ink(smooth([(x + 3, y - h * 0.2), (x + 9 * s, y - h * 0.42), (x + 4 * s, y - h * 0.62), (x + 14 * s, y - h * 0.86)], 4), 0.8, (110, 92, 80))


def flame(x, y, h=15):
    p = smooth([(x, y), (x - h * 0.32, y - h * 0.35), (x - h * 0.05, y - h * 0.6), (x, y - h), (x + h * 0.25, y - h * 0.55), (x + h * 0.32, y - h * 0.25), (x, y)], 3)
    fill(p, (226, 134, 66))
    ink(p, 1.1, (140, 52, 24) if color else INK)


def road(pts, dashed=False, w=7):
    """Two lines, with the color of dust between them."""
    q = smooth(pts, 5)
    if dashed:
        for i in range(0, len(q) - 2, 4):
            ink(q[i:i + 3], 2.0, (74, 96, 116) if color and dashed == "water" else INK)
        return
    L, R = [], []
    for i, (x, y) in enumerate(q):
        a, b = q[max(0, i - 1)], q[min(len(q) - 1, i + 1)]
        d = math.dist(a, b) or 1
        nx, ny = -(b[1] - a[1]) / d, (b[0] - a[0]) / d
        L.append((x + nx * w / 2, y + ny * w / 2))
        R.append((x - nx * w / 2, y - ny * w / 2))
    fill(L + list(reversed(R)), (240, 218, 172))
    ink(L, 1.2, shake=0.4)
    ink(R, 1.2, shake=0.4)


def halo(mask, grow, k=1.0):
    """Lets the paper through round some lettering."""
    global drw
    m = mask.filter(ImageFilter.MaxFilter(2 * int(grow * S * .6) + 1)).filter(ImageFilter.GaussianBlur(grow * S * .7)).point(lambda v: min(255, int(v * 1.25 * k)))
    img.paste(Image.new("RGB", img.size, (255, 255, 255)), (0, 0), m)
    drw = ImageDraw.Draw(img)


def words(x, y, text, size, face="sc", col=INK, arc=0.0, space=0.0, clear=5, tilt=0.0):
    """Centered on x, y. arc: how much the middle stands above the ends."""
    global drw
    f = ImageFont.truetype(FONT % {"sc": "ENsc", "it": "ENit"}[face], int(size * S))
    wide = sum(f.getlength(c) + space * S for c in text) - space * S
    m = Image.new("L", img.size, 0)
    at = x * S - wide / 2
    for c in text:
        cw = f.getlength(c)
        t = ((at + cw / 2) - x * S) / (wide / 2 or 1)
        yy = y * S + arc * S * (t * t - 0.33) + tilt * t * S * wide / S / 2
        ang = -math.degrees(math.atan2(2 * arc * S * t, wide / 2) + math.atan(tilt))
        b = int(size * S * 2.4)
        g = Image.new("L", (b, b), 0)
        ImageDraw.Draw(g).text((b / 2, b / 2), c, font=f, fill=255, anchor="ms")
        g = g.rotate(ang, Image.BICUBIC, center=(b / 2, b / 2))
        m.paste(ImageChops.lighter(g, m.crop((int(at + cw / 2 - b / 2), int(yy - b / 2), int(at + cw / 2 - b / 2) + b, int(yy - b / 2) + b))),
                (int(at + cw / 2 - b / 2), int(yy - b / 2)))
        at += cw + space * S
    if clear:
        halo(m, clear)
    img.paste(Image.new("RGB", img.size, col), (0, 0), m)
    drw = ImageDraw.Draw(img)


# ---- the country -------------------------------------------------------------------------------------
class Scene:
    """Things that stand about, drawn from the back to the front."""
    def __init__(self):
        self.things = []

    def put(self, y, fn, *a, **k):
        self.things.append((y, len(self.things), fn, a, k))

    def draw(self):
        for y, n, fn, a, k in sorted(self.things, key=lambda t: (t[0], t[1])):
            rng.seed(n * 31 + 7)
            fn(*a, **k)


def scatter(cx, cy, rx, ry, gap, seed, keep=lambda x, y: True, n=4000):
    r = random.Random(seed)
    out = []
    for _ in range(n):
        a, k = r.random() * 6.2832, math.sqrt(r.random())
        x, y = cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k
        if keep(x, y) and all((x - p) ** 2 + ((y - q) * 1.6) ** 2 > gap * gap for p, q in out):
            out.append((x, y))
    return out


def off(pts, d):
    """True where it is further than d from that line."""
    q = smooth(pts, 8)
    return lambda x, y: all((x - a) ** 2 + (y - b) ** 2 > d * d for a, b in q)


R_CLINTS = [(918, 556), (868, 520), (800, 508), (742, 470), (728, 420), (690, 384), (640, 352)]
R_RIME = [(640, 352), (596, 330), (560, 316)]
R_FELL = [(1010, 556), (1062, 520), (1112, 502), (1150, 462), (1196, 440)]
R_WOODS = [(968, 672), (978, 716), (1000, 760), (992, 812), (968, 860), (940, 900), (900, 944), (858, 974)]
R_CART = [(888, 640), (800, 668), (728, 720), (690, 800), (690, 890), (730, 966), (790, 996)]
R_ASH = [(1000, 806), (1080, 836), (1160, 868), (1236, 880), (1310, 872), (1384, 868)]
R_ASH2 = [(1384, 868), (1440, 838), (1476, 790), (1484, 742)]
R_PANS = [(1440, 846), (1540, 880), (1624, 902), (1690, 910), (1760, 906)]
R_EBB = [(900, 672), (820, 716), (740, 746), (650, 764), (560, 776), (490, 778)]


def country():
    s = Scene()
    # -- washes first
    wash(blob(480, 250, 300, 160), (222, 230, 238), 22)
    wash(blob(690, 450, 190, 108), (212, 218, 178), 18)
    wash(blob(962, 622, 178, 104), (216, 214, 146), 16)
    wash(blob(1236, 374, 210, 128), (214, 204, 172), 20)
    wash(blob(1012, 838, 226, 116), (166, 184, 132), 18)
    wash(blob(812, 1022, 196, 72), (208, 206, 146), 16)
    if secret:
        wash(blob(1478, 812, 214, 178), (206, 158, 128), 20)
        wash(blob(1832, 896, 150, 156), (250, 250, 250), 14)
        wash(blob(1832, 896, 164, 166), (222, 214, 214), 18)
        wash(blob(366, 772, 236, 150), (150, 184, 194), 20)
    # -- the brook that runs from the snow, past the town, to the mere
    beck = [(628, 366), (596, 420), (600, 482), (650, 536), (730, 556), (800, 594), (858, 640), (880, 700), (850, 770), (800, 850), (800, 930), (842, 1000)]
    b = smooth(beck, 5)
    ink(b, 4.2, (142, 180, 194) if color else (255, 255, 255))
    ink([(x - 2.6, y) for x, y in b], 0.9)
    ink([(x + 2.6, y) for x, y in b], 0.9)
    # -- roads
    for r in (R_CLINTS, R_RIME, R_FELL, R_WOODS, R_CART):
        road(r)
    if secret:
        road(R_ASH)
        road(R_ASH2)
        road(R_PANS)
        road(R_EBB, "water")

    # -- the Hoarfell: the mountain, and what stands round it
    for x, y, w, h, l in ((300, 212, 130, 92, 0), (392, 188, 150, 98, .04), (650, 206, 150, 88, 0), (562, 196, 150, 90, -.03),
                          (470, 246, 250, 172, .03), (342, 262, 150, 92, -.02), (610, 264, 140, 82, .04), (256, 278, 120, 70, 0)):
        s.put(y, mountain, x, y, w, h, lean=l)
    for x, y in scatter(400, 306, 180, 34, 17, 3, off(R_RIME, 16)):
        if not (484 < x < 600 and y > 276):
            s.put(y, pine, x, y, 21, (168, 186, 176))
    for x, y, f in ((520, 312, 1), (548, 300, -1), (572, 296, 1)):                 # Skarhold
        s.put(y, house, x, y, 21, (150, 120, 100), (222, 206, 180), f)
    s.put(301, smoke, 552, 279, 34)

    # -- the Clints: benches of rock, three gorges, the Priory
    for x, y, w, h in ((664, 412, 100, 24), (800, 430, 110, 24), (612, 462, 124, 28), (800, 482, 92, 20), (690, 520, 116, 24), (560, 526, 70, 16)):
        s.put(y, crag, x, y, w, h)
    for x, y in ((742, 520), (756, 528), (848, 452), (586, 494), (604, 500), (566, 482)):
        s.put(y, stone, x, y, 15)
    s.put(393, church, 800, 393, 0.62, (150, 146, 150))                            # on the bench by the road
    for x, y in scatter(700, 452, 170, 92, 30, 12, off(R_CLINTS, 14)):
        s.put(y - 40, grass, x, y)

    # -- Hallowmere
    r = random.Random(5)
    for x, y, w, h, c in ((842, 594, 54, 26, (224, 206, 122)), (1072, 604, 58, 28, (196, 200, 126)), (1090, 646, 60, 26, (228, 208, 130)),
                          (846, 694, 50, 22, (200, 200, 130)), (1046, 690, 62, 24, (214, 196, 118)), (1140, 610, 44, 22, (208, 198, 120))):
        def field(x=x, y=y, w=w, h=h, c=c):
            p = [(x - w / 2 + 7, y - h / 2), (x + w / 2 + 5, y - h / 2 + 2), (x + w / 2 - 6, y + h / 2), (x - w / 2 - 5, y + h / 2 - 2)]
            fill(p, c)
            ink(p + [p[0]], 1.0)
            for i in range(1, 6):
                k = i / 6
                ink([(p[0][0] + (p[1][0] - p[0][0]) * k, p[0][1]), (p[3][0] + (p[2][0] - p[3][0]) * k, p[3][1])], 0.7)
        s.put(500, field)
    def wall(back):
        n = 12
        for i in range(n + 1):
            a = math.pi * (1 + i / n) if back else math.pi * i / n
            x, y = 960 + math.cos(a) * 84, 612 + math.sin(a) * 42
            if i < n:
                a2 = a + math.pi / n
                x2, y2 = 960 + math.cos(a2) * 84, 612 + math.sin(a2) * 42
                fill([(x, y), (x2, y2), (x2, y2 - 14), (x, y - 14)], (222, 208, 180))
                ink([(x, y - 14), (x2, y2 - 14)], 1.5)
                ink([(x, y), (x2, y2)], 1.3)
                ink([(x, y - 7), (x2, y2 - 7)], 0.6)
        for i in (0, 3, 6, 9, 12) if not back else (3, 6, 9):
            a = math.pi * (1 + i / n) if back else math.pi * i / n
            turret(960 + math.cos(a) * 84, 614 + math.sin(a) * 42, 14, 24, (176, 98, 72))
    s.put(570, wall, True)
    for x, y, w, f, c in ((914, 604, 19, 1, 0), (938, 594, 18, -1, 1), (1004, 596, 19, 1, 0), (1024, 610, 18, -1, 1), (902, 622, 18, -1, 1),
                          (928, 628, 20, 1, 0), (1000, 628, 20, -1, 0), (1022, 632, 17, 1, 1), (976, 638, 18, 1, 0), (948, 642, 17, -1, 1)):
        s.put(y, house, x, y, w, ((198, 112, 82), (190, 150, 96))[c], flip=f)
    s.put(608, church, 968, 608, 0.86, (150, 120, 128))
    s.put(655, wall, False)

    # -- the Weathering: a high lawn, graves, a big house with its shutters closed, and birds
    s.put(470, crag, 1168, 470, 104, 16, (204, 190, 172), (206, 200, 160))
    s.put(462, crag, 1318, 462, 150, 24, (204, 190, 172), (206, 200, 160))
    for x, y in scatter(1130, 420, 60, 20, 17, 8, off(R_FELL, 12)):
        s.put(y, grave, x, y, 11)
    for x, y, h, l in ((1080, 390, 40, .15), (1408, 420, 44, -.18), (1180, 352, 34, .1), (1372, 344, 38, -.1), (1108, 356, 30, .2)):
        s.put(y, bare, x, y, h, l)
    def manor():
        x, y = 1276, 372
        fill([(x - 44, y), (x + 44, y), (x + 44, y - 26), (x - 44, y - 26)], (222, 208, 190), 1.5)
        fill([(x - 50, y - 26), (x - 38, y - 44), (x + 38, y - 44), (x + 50, y - 26)], (134, 118, 128), 1.6)
        turret(x - 46, y + 2, 15, 40, (120, 104, 116))
        turret(x + 46, y + 2, 15, 40, (120, 104, 116))
        for i in range(6):
            ink([(x - 32 + i * 13, y - 8), (x - 32 + i * 13, y - 17)], 2.0)
        ink([(x - 20, y - 44), (x - 20, y - 54)], 2.4)
        ink([(x + 20, y - 44), (x + 20, y - 54)], 2.4)
    s.put(372, manor)
    for x, y, z in ((1200, 286, 8), (1226, 274, 6), (1350, 284, 9), (1378, 298, 6), (1326, 270, 5)):
        s.put(900, bird, x, y, z)

    # -- the Tithewood
    mere = lambda x, y: ((x - 1120) / 50) ** 2 + ((y - 806) / 22) ** 2 > 1
    ways = off(R_WOODS, 15)
    ash = off(R_ASH, 13)
    s.put(750, lambda: water(blob(1120, 804, 38, 13, 14, .1), (128, 160, 162)))
    for x, y in scatter(1012, 846, 200, 96, 21, 21, lambda x, y: ways(x, y) and mere(x, y) and (not secret or True) and ash(x, y)):
        if random.Random(int(x * y)).random() < 0.5:
            s.put(y, pine, x, y, 34, (128, 154, 118))
        else:
            s.put(y, oak, x, y, 30, (146, 166, 108))
    for x, y in ((1016, 742), (984, 792), (1002, 840), (944, 878)):                # lamps along the road
        def lamp(x=x, y=y):
            ink([(x, y), (x, y - 17)], 1.5)
            fill(blob(x, y - 20, 3.5, 4, 8, 0), (246, 206, 96), 1.2)
        s.put(y, lamp)

    # -- Marrowby
    s.put(990, lambda: water(blob(884, 1022, 50, 17, 16, .1)))
    s.put(1024, lambda: (waves(872, 1020), waves(898, 1028)))
    for x, y, f in ((772, 1012, 1), (800, 1022, -1), (742, 1026, 1), (776, 1042, 1), (812, 1048, -1)):
        s.put(y, house, x, y, 20, (186, 158, 98), flip=f)
    s.put(1006, church, 742, 1002, 0.62, (150, 130, 120))
    s.put(1040, house, 938, 1040, 17, (150, 130, 104))                             # by the water
    s.put(1034, lambda: (ink([(930, 1030), (912, 1026)], 2.4), ink([(918, 1027), (918, 1032)], 1.2)))
    for x, y in ((700, 1040), (712, 1046), (690, 1050), (704, 1056), (722, 1036)):  # sheep, all facing the same way
        s.put(y, lambda x=x, y=y: (fill(blob(x, y - 4, 5, 3.2, 8, .1), (250, 248, 240), 1.0), ink([(x + 5, y - 5), (x + 8, y - 4)], 2), ink([(x - 2, y), (x - 2, y - 2)], 1), ink([(x + 2, y), (x + 2, y - 2)], 1)))
    for x, y in ((664, 1022), (980, 1026), (966, 1002), (652, 1042)):
        s.put(y, oak, x, y, 27)

    if secret:
        burnt(s)
        salt(s)
        ebb(s)
    s.draw()

    # -- names
    words(420, 378, "The Hoarfell", 40, arc=6, space=3)
    words(612, 594, "The Clints", 36, arc=-5, space=3)
    words(1000, 700, "Hallowmere", 42, space=2, clear=7)
    words(1310, 522, "The Weathering", 38, arc=6, space=2)
    words(1082, 968, "The Tithewood", 40, arc=8, space=3, clear=7)
    words(818, 1082, "Marrowby", 36, space=3)
    if color:
        words(500, 340, "Skarhold", 22, "it")
    words(628, 872, "the carter's road", 22, "it", clear=3, col=(96, 66, 44))
    if secret:
        words(1478, 996, "The Scorched March", 38, arc=7, space=2)
        words(1834, 1064, "The Pans", 36, arc=5, space=3)
        words(366, 912, "The Ebb", 36, arc=6, space=4)
        words(1396, 936, "Emberley", 22, "it")


def burnt(s):
    """The burnt country, and the castle at the back of it."""
    for x, y in scatter(1420, 850, 130, 80, 27, 31, lambda x, y: off(R_ASH, 14)(x, y) and off(R_ASH2, 16)(x, y) and off(R_PANS, 14)(x, y)
                        and not (1350 < x < 1450 and 876 < y < 940) and not (1410 < x < 1560 and y < 770)):
        s.put(y, bare, x, y, 20 + (x * 7) % 13, ((x * 13) % 10 - 5) / 30)
    for x, y in ((1330, 800), (1540, 830), (1590, 850), (1352, 930)):
        s.put(y, flame, x, y, 17)
    s.put(799, smoke, 1330, 782, 46)
    s.put(829, smoke, 1540, 812, 52)
    for x, y, f in ((1372, 906, 1), (1402, 896, -1), (1430, 908, 1)):
        s.put(y, house, x, y, 20, (120, 92, 84), (214, 190, 166), f)
    def castle():
        x, y = 1484, 738
        crag(x, y + 14, 190, 24, (196, 172, 152), (190, 160, 130))
        turret(x - 62, y - 10, 24, 62, (112, 84, 88))
        turret(x + 62, y - 10, 24, 58, (112, 84, 88))
        turret(x - 24, y - 12, 26, 92, None, broken=True)
        turret(x + 24, y - 12, 28, 104, None, broken=True)
        fill([(x - 62, y - 6), (x + 62, y - 6), (x + 62, y - 40), (x - 62, y - 40)], (214, 194, 172), 1.7)
        for i in range(12):
            ink([(x - 58 + i * 10.4, y - 40), (x - 58 + i * 10.4, y - 45), (x - 53 + i * 10.4, y - 45), (x - 53 + i * 10.4, y - 40)], 1.2)
        fill(smooth([(x - 9, y - 6), (x - 9, y - 22), (x, y - 30), (x + 9, y - 22), (x + 9, y - 6)], 3), (92, 62, 52), 1.6)
        for i in (-42, -26, 26, 42):
            ink([(x + i, y - 20), (x + i, y - 28)], 1.8)
    s.put(752, castle)


def salt(s):
    """Cracked white ground, and ships that never got home."""
    r = random.Random(4)
    pts = scatter(1840, 900, 140, 130, 34, 41, off(R_PANS, 8))
    def cracks():
        for x, y in pts:
            n = 5 + int(x) % 2
            a0 = r.random() * 6
            p = [(x + math.cos(a0 + i * 6.2832 / n) * 17, y + math.sin(a0 + i * 6.2832 / n) * 10) for i in range(n)]
            ink(p + [p[0]], 0.9, (150, 126, 100) if color else INK, 0.9)
    s.put(700, cracks)
    def wreck(x, y, k, f=1):
        hull = smooth([(x - 40 * k * f, y - 16 * k), (x - 26 * k * f, y - 2 * k), (x + 10 * k * f, y + 3 * k), (x + 36 * k * f, y - 4 * k), (x + 46 * k * f, y - 24 * k)], 4)
        fill(hull + [(x + 30 * k * f, y - 14 * k), (x - 10 * k * f, y - 11 * k)], (178, 144, 112))
        ink(hull, 2.2)
        ink([hull[0], (x - 10 * k * f, y - 11 * k), (x + 30 * k * f, y - 14 * k), hull[-1]], 1.5)
        for i in range(5):
            a = x + (-24 + i * 12) * k * f
            ink(smooth([(a, y), (a - 3 * k, y - 12 * k), (a + 1, y - 22 * k)], 3), 1.3)
        ink([(x - 2 * k * f, y - 10 * k), (x - 13 * k * f, y - 56 * k)], 2.0)
        ink([(x - 24 * k * f, y - 40 * k), (x + 3 * k * f, y - 46 * k)], 1.4)
    s.put(842, wreck, 1812, 842, 0.9)
    s.put(900, wreck, 1910, 896, 0.7, -1)
    s.put(1002, wreck, 1800, 1000, 0.74, -1)
    for x, y in ((1704, 896), (1716, 890), (1728, 884)):                            # what is left of a quay
        s.put(y, turret, x, y + 14, 8, 18)


def ebb(s):
    """Water, a light, and roofs that stand in it."""
    def sea():
        r = random.Random(9)
        for x, y in scatter(366, 780, 210, 116, 38, 51, off(R_EBB, 10)):
            waves(x, y, 20 + r.random() * 10)
    s.put(600, sea)
    def light():
        x, y = 330, 800
        crag(x, y + 10, 76, 16, (190, 194, 190), (176, 186, 160))
        ink([(x + 10, y - 98), (x + 150, y - 130)], 1.0, (150, 120, 60))
        ink([(x + 10, y - 90), (x + 156, y - 84)], 1.0, (150, 120, 60))
        ink([(x - 10, y - 98), (x - 130, y - 118)], 1.0, (150, 120, 60))
        ink([(x - 10, y - 90), (x - 134, y - 76)], 1.0, (150, 120, 60))
        fill([(x - 14, y - 4), (x + 14, y - 4), (x + 9, y - 82), (x - 9, y - 82)], (240, 232, 218), 1.7)
        for i in range(3):
            yy = y - 16 - i * 24
            fill([(x - 13 + i * 1.4, yy), (x + 13 - i * 1.4, yy), (x + 12 - i * 1.4, yy - 11), (x - 12 + i * 1.4, yy - 11)], (186, 92, 78), 1.0)
        fill([(x - 8, y - 84), (x + 8, y - 84), (x + 8, y - 102), (x - 8, y - 102)], (250, 220, 120), 1.4)
        fill([(x - 12, y - 102), (x, y - 114), (x + 12, y - 102)], (120, 92, 84), 1.4)
    s.put(812, light)
    for x, y, f in ((214, 806, 1), (238, 820, -1), (194, 828, 1), (452, 838, -1), (476, 830, 1)):
        s.put(y, house, x, y, 21, (130, 128, 132), (196, 206, 206), f)
        s.put(y + 1, waves, x, y - 1, 30)


# ---- round the edge -----------------------------------------------------------------------------------
def frame():
    for d, w in ((26, 3.4), (36, 1.2), (52, 1.6)):
        ink([(d, d), (W - d, d), (W - d, H - d), (d, H - d), (d, d)], w, shake=0.4)
    n = 48
    for k in range(n):
        for (x1, y1, x2, y2) in ((52, 36, W - 52, 52), (52, H - 52, W - 52, H - 36)):
            if k % 2:
                a, b = x1 + (x2 - x1) * k / n, x1 + (x2 - x1) * (k + 1) / n
                drw.rectangle([v * S for v in (a, y1, b, y2)], fill=(120, 84, 58))
    n = 28
    for k in range(n):
        for x1, x2 in ((36, 52), (W - 52, W - 36)):
            if k % 2:
                a, b = 52 + (H - 104) * k / n, 52 + (H - 104) * (k + 1) / n
                drw.rectangle([v * S for v in (x1, a, x2, b)], fill=(120, 84, 58))
    for x in (39, W - 39):
        for y in (39, H - 39):
            fill([(x - 13, y - 13), (x + 13, y - 13), (x + 13, y + 13), (x - 13, y + 13)], (196, 128, 92), 1.8)
            ink([(x - 8, y), (x, y - 8), (x + 8, y), (x, y + 8), (x - 8, y)], 1.5)


def cartouche():
    x, y, w, h = 1110, 140, 272, 40
    for f in (-1, 1):                                                              # the ends of the ribbon, behind
        p = [(x + f * (w - 26), y - 8), (x + f * (w + 62), y - 2), (x + f * (w + 38), y + 24), (x + f * (w + 62), y + 52), (x + f * (w - 26), y + h + 8)]
        fill(p, (206, 146, 112), 1.8)
        fill([(x + f * (w - 26), y + h + 8), (x + f * w, y + h - 6), (x + f * (w - 26), y + h - 6)], (134, 78, 58), 1.3)
    top = smooth([(x - w, y - h + 6), (x - w * .5, y - h - 5), (x, y - h - 9), (x + w * .5, y - h - 5), (x + w, y - h + 6)], 8)
    bot = [(a, b + 2 * h - 2) for a, b in top]
    fill(top + list(reversed(bot)), (240, 210, 168))
    ink(top, 2.4)
    ink(bot, 2.4)
    ink([top[0], bot[0]], 2.2)
    ink([top[-1], bot[-1]], 2.2)
    ink([(a, b + 6) for a, b in top], 0.9)
    ink([(a, b - 6) for a, b in bot], 0.9)
    words(x, y - 6, "The Country About Hallowmere", 34, arc=8, clear=0)
    words(x, y + 17, "as far as anybody has come back from", 19, "it", arc=8, clear=0, col=RED)


def compass(x=220, y=1000, r=74):
    ink(blob(x, y, r * .70, r * .70, 30, 0), 1.6)
    ink(blob(x, y, r * .62, r * .62, 30, 0), 0.9)
    for k in range(32):
        a = k * math.pi / 16
        ink([(x + math.cos(a) * r * .62, y + math.sin(a) * r * .62), (x + math.cos(a) * r * .70, y + math.sin(a) * r * .70)], 1.0)
    for lng, wide, first in ((0.66, 0.15, math.pi / 4), (1.0, 0.17, 0)):
        for k in range(4):
            a = first + k * math.pi / 2
            tip = (x + math.cos(a) * r * lng, y + math.sin(a) * r * lng)
            for f, c in ((-1, (176, 74, 52)), (1, (246, 232, 206))):
                b = (x + math.cos(a + f * math.pi / 4) * r * wide, y + math.sin(a + f * math.pi / 4) * r * wide)
                fill([(x, y), tip, b], c, 1.2)
                if f == -1 and not color:
                    drw.polygon([(p * S, q * S) for p, q in ((x, y), tip, b)], fill=INK)
    words(x, y - r - 5, "N", 26, clear=2)


def cloud(x, y, k=1.0):
    def puff(cx, cy, r, a1, a2):
        ink([(cx + math.cos(math.radians(a)) * r, cy + math.sin(math.radians(a)) * r * .8) for a in range(a1, a2 + 1, 10)], 1.4, (120, 92, 70))
    for cx, cy, r, a1, a2 in ((-46, -6, 17, 110, 300), (-20, -20, 24, 190, 330), (18, -18, 21, 215, 350), (44, -6, 18, 230, 430)):
        puff(x + cx * k, y + cy * k, r * k, a1, a2)
    ink(smooth([(x - 52 * k, y + 8 * k), (x - 20 * k, y + 11 * k), (x + 16 * k, y + 8 * k), (x + 50 * k, y + 9 * k)], 5), 1.3, (120, 92, 70))
    ink([(x - 30 * k, y + 18 * k), (x + 22 * k, y + 17 * k)], 1.0, (120, 92, 70))


def below():
    """Under the square: the way down, four floors of it. (Which is which shows as you get there.)"""
    for (x, y), n in zip(DOWN, ("I", "II", "III", "IV")):
        fill(blob(x, y, 46, 46, 40, 0), (222, 198, 160))
        ink(blob(x, y, 46, 46, 40, 0), 2.2)
        ink(blob(x, y, 40, 40, 40, 0), 0.9)
        words(x, y + 12, n, 34, clear=0, col=(128, 96, 70))
    for (x, y), (x2, y2) in zip(DOWN, DOWN[1:]):
        d = math.dist((x, y), (x2, y2))
        ux, uy = (x2 - x) / d, (y2 - y) / d
        for k in range(48, int(d) - 46, 7):                                        # steps
            cx, cy = x + ux * k, y + uy * k
            ink([(cx - uy * 8, cy + ux * 8), (cx + uy * 8, cy - ux * 8)], 1.6)
    words(1760, 124, "Below the Square", 30, arc=5, space=1, clear=2)


DOWN = [(1640, 206), (1842, 232), (1674, 356), (1880, 396)]


def level(n):
    """What is in the round windows."""
    x, y = DOWN[n]
    fill(blob(x, y, 45, 45, 40, 0), ((170, 164, 150), (146, 172, 150), (190, 112, 98), (92, 84, 124))[n])
    if n == 0:                                                                     # a mast, crates and a blast door
        fill([(x - 26, y + 26), (x + 14, y + 26), (x + 14, y - 6), (x - 26, y - 6)], (198, 186, 160), 1.5)
        for i in range(4):
            ink([(x - 16 + i * 7, y + 26), (x - 16 + i * 7, y + 4)], 1.4)
        ink([(x + 24, y + 27), (x + 24, y - 26)], 2.0)
        for i in range(3):
            ink([(x + 17 + i * 2, y - 12 - i * 6), (x + 31 - i * 2, y - 12 - i * 6)], 1.4)
    if n == 1:                                                                     # an arch with water in it
        fill(smooth([(x - 24, y + 24), (x - 24, y - 8), (x, y - 30), (x + 24, y - 8), (x + 24, y + 24)], 4), (70, 88, 84), 2.0)
        fill([(x - 23, y + 8), (x + 23, y + 8), (x + 23, y + 24), (x - 23, y + 24)], (134, 178, 172))
        for i in range(3):
            waves(x - 9 + i * 9, y + 11 + i * 4, 18)
        for i in range(3):
            ink([(x - 12 + i * 12, y - 24 + abs(i - 1) * 8), (x - 12 + i * 12, y + 8)], 1.6)
    if n == 2:                                                                     # an eye, shut
        ink(smooth([(x - 30, y - 2), (x - 12, y + 11), (x + 12, y + 11), (x + 30, y - 2)], 4), 2.6)
        for i in range(6):
            a = -25 + i * 10
            ink([(x + a, y + 10 - abs(a) * 0.35), (x + a * 1.2, y + 22 - abs(a) * 0.3)], 1.6)
        ink(smooth([(x - 32, y - 14), (x, y - 26), (x + 32, y - 14)], 4), 1.8)
        for i in (-14, 0, 14):
            ink([(x + i, y + 24), (x + i, y + 34)], 2.2, RED)
    if n == 3:                                                                     # a star with nothing in it
        p = []
        for i in range(16):
            a, k = i * math.pi / 8 - math.pi / 2, (33 if i % 4 == 0 else (22 if i % 2 == 0 else 11))
            p.append((x + math.cos(a) * k, y + math.sin(a) * k))
        fill(p, (240, 220, 170), 1.6)
        fill(blob(x, y, 8.5, 8.5, 14, 0), (34, 26, 40), 1.4)
    ink(blob(x, y, 45, 45, 40, 0), 2.4)
    words(x, y - 54 if n == 1 else y + 68, LEVELS[n], 24, "it", clear=3)


LEVELS = ("Outpost 9", "The Sunken Dungeon", "The Flesh Temple", "The Hollow Star")


# ---- small things that go on top, once they have been found -------------------------------------------
def mouth(x, y, name, side="below", icon="cave"):
    if icon == "cave":
        fill(smooth([(x - 15, y + 8), (x - 14, y - 6), (x - 4, y - 15), (x + 8, y - 13), (x + 15, y - 3), (x + 16, y + 8)], 3), (196, 184, 166), 1.8)
        fill(smooth([(x - 8, y + 8), (x - 7, y - 2), (x, y - 8), (x + 7, y - 2), (x + 8, y + 8)], 3), (44, 30, 26), 1.2)
    elif icon == "gate":
        ink(smooth([(x - 11, y + 9), (x - 11, y - 9), (x, y - 18), (x + 11, y - 9), (x + 11, y + 9)], 3), 3.4)
        fill(smooth([(x - 8, y + 9), (x - 8, y - 7), (x, y - 14), (x + 8, y - 7), (x + 8, y + 9)], 3), (150, 116, 196), 1.0)
    elif icon == "ring":
        for i in range(9):
            a = i * 6.2832 / 9
            stone(x + math.cos(a) * 24, y + math.sin(a) * 12 + 6, 14, (184, 176, 190))
    elif icon == "tower":
        crag(x, y + 24, 60, 26, (182, 180, 172), (176, 184, 146))
        turret(x, y - 6, 17, 62, (92, 104, 116), (206, 200, 190))
        turret(x + 10, y - 30, 8, 18, (92, 104, 116), (206, 200, 190))
        ink([(x, y - 90), (x, y - 100)], 1.6)
        ink([(x + 14, y - 122), (x + 5, y - 110), (x + 11, y - 108), (x, y - 96)], 1.8, (58, 84, 140))
    if side == "below":
        words(x, y + 30, name, 23, "it", clear=3)
    elif side == "far":
        words(x, y + 48, name, 23, "it", clear=3)
    elif side == "above":
        words(x, y - 24, name, 23, "it", clear=3)
    elif side == "right":
        words(x + 24 + len(name) * 4.9, y + 6, name, 23, "it", clear=3)


# place number: (what it draws, where a hero who is there stands on the map). The numbers are PLACE_*
# in src/shared/qdc_shared.qh, and 61 is the tower's.
SMALL = {
    1: (lambda: level(0), DOWN[0]), 2: (lambda: level(1), DOWN[1]), 3: (lambda: level(2), DOWN[2]), 4: (lambda: level(3), DOWN[3]),
    5: (lambda: mouth(862, 800, "The Bell Barrow"), (862, 800)),
    6: (lambda: mouth(1120, 790, "The Drowned Chapel", "above"), (1120, 790)),
    7: (lambda: mouth(868, 888, "The Charcoal Pits"), (868, 888)),
    12: (lambda: mouth(1092, 440, "Listening Post 4", "above"), (1092, 440)),
    13: (lambda: mouth(1352, 408, "The Mews"), (1352, 408)),
    15: (lambda: mouth(464, 150, "The Long Cold", "right"), (464, 150)),
    16: (lambda: mouth(452, 212, "The Red Larder", "right"), (452, 212)),
    22: (lambda: mouth(676, 256, "The Long Want"), (676, 256)),
    18: (lambda: mouth(1556, 772, "Below Vambrace"), (1556, 772)),
    19: (lambda: words(1384, 716, "Vambrace", 24, "it", clear=3), (1484, 716)),
    20: (lambda: words(1500, 614, "The Broken Crown", 24, "it", clear=3), (1500, 640)),
    24: (lambda: mouth(1890, 962, "The Cellarage"), (1890, 962)),
    26: (lambda: mouth(852, 408, "The Grike", "right"), (852, 408)),
    60: (lambda: mouth(1092, 566, "The Slipgate", "right", "gate"), (1092, 566)),
    21: (lambda: mouth(1232, 806, "The Asking", "far", "ring"), (1232, 812)),
    61: (lambda: mouth(606, 478, "Doctor Crake's", "far", "tower"), (606, 450)),
}
# Zones: the shapes their color comes through, and where a hero stands
ZONES = {
    0: ([(962, 626, 208, 118)], (960, 600)),
    8: ([(1012, 850, 236, 132)], (990, 812)),
    9: ([(812, 1030, 206, 82), (690, 880, 66, 150)], (796, 1000)),
    11: ([(1242, 398, 224, 146)], (1200, 420)),
    14: ([(470, 236, 316, 160)], (540, 320)),
    25: ([(690, 474, 202, 130)], (738, 452)),
    17: ([(1478, 812, 222, 210), (1270, 876, 90, 40), (1150, 862, 70, 34), (1060, 830, 74, 30), (1478, 984, 236, 50)], (1420, 850)),
    23: ([(1836, 916, 176, 178)], (1770, 900)),
    10: ([(366, 780, 256, 162), (640, 768, 90, 40), (740, 742, 80, 36), (840, 706, 74, 32)], (360, 820)),
}


def here():
    """Where you are: a red banner, 96 by 96, its foot in the middle at the bottom."""
    start(True, True)
    seen = []
    for ground in (255, 0):
        start(True, True)
        img.paste((ground,) * 3, (0, 0, W * S, H * S))
        fill([(40, 17), (82, 24), (68, 36), (82, 50), (40, 46)], (196, 40, 26), 2.6)
        ink([(41, 24), (66, 28)], 1.4, (240, 170, 120))
        ink([(40, 90), (40, 10)], 4.4)
        ink([(40, 88), (40, 12)], 1.6, (206, 170, 120))
        seen.append(np.asarray(img.resize((W, H), Image.LANCZOS), dtype=np.float32)[:96, :96] / 255)
    a = np.clip(1 - (seen[0] - seen[1]).mean(axis=2), 0, 1)
    c = np.clip(seen[1] / np.maximum(a, 1 / 255)[..., None], 0, 1)
    return (np.dstack([c, a]) * 255).astype("uint8")


HIDDEN = (17, 23, 10)


def paper():
    n = noise(W, H, 260, 1) * .5 + noise(W, H, 90, 2) * .3 + noise(W, H, 24, 3) * .13 + noise(W, H, 6, 4) * .07
    a = np.empty((H, W, 3), np.float32)
    a[:] = (226, 203, 158)
    a *= (0.84 + 0.30 * n)[..., None]
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    edge = np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy)) + (noise(W, H, 110, 5) - .5) * 60 + (noise(W, H, 22, 8) - .5) * 26
    k = np.clip(1 - edge / 130, 0, 1) ** 2
    a *= (1 - k[..., None] * np.array((.38, .48, .60), np.float32))
    for x, y, r in ((1590, 1010, 78), (330, 560, 60)):                             # somebody put a mug down on it
        d = np.abs(np.hypot(xx - x, (yy - y)) - r + (noise(W, H, 30, 6) - .5) * 6)
        a *= (1 - np.clip(1 - d / 5, 0, 1) * .16 * noise(W, H, 50, 7))[..., None]
    for c, v in ((W // 4, 1), (W // 2, 1), (3 * W // 4, 1), (H // 2, 0)):          # where it was folded
        d = (xx if v else yy) - c
        a *= (1 - np.exp(-(d / 2.0) ** 2) * .13)[..., None]
        a *= (1 + np.exp(-((d - 4) / 3.0) ** 2) * .05)[..., None]
    return a


def start(c, s):
    global img, drw, color, secret
    color, secret = c, s
    img = Image.new("RGB", (W * S, H * S), (255, 255, 255))
    drw = ImageDraw.Draw(img)
    rng.seed(3)


def finish(pap):
    a = np.asarray(img.resize((W, H), Image.LANCZOS), dtype=np.float32) / 255
    # paint isn't the same strength everywhere, and ink is
    if color:
        dark = a.min(axis=2, keepdims=True)
        k = 0.80 + 0.36 * noise(W, H, 46, 11)[..., None] + 0.1 * (noise(W, H, 5, 12)[..., None] - .5)
        a = np.where(dark > .45, 1 - (1 - a) * k, a)
    return np.clip(pap * a, 0, 255).astype("uint8")


def around():
    frame()
    cartouche()
    compass()


def soft(shapes):
    m = np.zeros((H, W), np.float32)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    for x, y, rx, ry in shapes:
        d = np.sqrt(((xx - x) / rx) ** 2 + ((yy - y) / ry) ** 2)
        m = np.maximum(m, np.clip((1.04 - d + (noise(W, H, 38, 21) - .5) * .16) * min(rx, ry) / 26, 0, 1))
    return m


def tga(path, a):
    """24 or 32 bits, packed in runs, top line first."""
    a = np.asarray(a)
    h, w, n = a.shape
    order = [2, 1, 0] + ([3] if n == 4 else [])
    out = bytearray(bytes([0, 0, 10, 0, 0, 0, 0, 0, 0, 0, 0, 0, w & 255, w >> 8, h & 255, h >> 8, n * 8, 0x20 | (8 if n == 4 else 0)]))
    for row in a[..., order]:
        same = np.all(row[1:] == row[:-1], axis=1)
        x, lit = 0, 0
        raw = row.tobytes()
        while x < w:
            e = x
            while e < w - 1 and same[e] and e - x < 127:
                e += 1
            if e - x >= 2:
                while lit < x:
                    c = min(128, x - lit)
                    out.append(c - 1)
                    out += raw[lit * n:(lit + c) * n]
                    lit += c
                out.append(128 | (e - x))
                out += raw[x * n:(x + 1) * n]
                x = lit = e + 1
            else:
                x += 1
        while lit < w:
            c = min(128, w - lit)
            out.append(c - 1)
            out += raw[lit * n:(lit + c) * n]
            lit += c
    open(path, "wb").write(out)


def main():
    look = len(sys.argv) > 1 and sys.argv[1] == "look"
    pap = paper()
    start(False, False)
    country()
    rng.seed(77)
    for x, y, k in ((1420, 800, 1.1), (1550, 890, .9), (1850, 830, 1.1), (300, 720, 1.1), (440, 800, .9), (1800, 960, .8)):
        cloud(x, y, k)
    words(1490, 960, "not surveyed", 24, "it", clear=0, col=(140, 106, 78))
    words(350, 870, "not surveyed", 24, "it", clear=0, col=(140, 106, 78))
    rng.seed(5)
    around()
    below()
    plain = finish(pap)
    # what goes round it is in color from the start
    start(True, True)
    rng.seed(5)
    around()
    below()
    ring = finish(pap)
    m = np.ones((H, W), np.float32)
    m[56:H - 56, 56:W - 56] = 0
    m[78:214, 780:1440] = 1
    m[890:1096, 124:316] = 1
    m[84:470, 1572:1960] = 1
    m = np.asarray(Image.fromarray((m * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(3)), dtype=np.float32)[..., None] / 255
    base = (plain * (1 - m) + ring * m).astype("uint8")
    start(True, False)                 # a place on a signpost mustn't show the road to one that isn't
    country()
    open_ones = finish(pap)
    start(True, True)
    country()
    full = finish(pap)
    if look:
        Image.fromarray(base).save("/tmp/wm_plain.png")
    pieces = {}
    for n, (shapes, at) in ZONES.items():
        k = (soft(shapes) * 255).astype("uint8")
        pieces[n] = (np.dstack([full if n in HIDDEN else open_ones, k]), at)
    for n, (fn, at) in SMALL.items():
        # once on white and once on black: where they differ it can be seen through
        seen = []
        for ground in (255, 0):
            start(True, True)
            img.paste((ground,) * 3, (0, 0, W * S, H * S))
            rng.seed(n)
            fn()
            seen.append(np.asarray(img.resize((W, H), Image.LANCZOS), dtype=np.float32) / 255)
        cover = np.clip(1 - (seen[0] - seen[1]).mean(axis=2), 0, 1)
        paint = np.clip(seen[1] / np.maximum(cover, 1 / 255)[..., None], 0, 1)
        pieces[n] = (np.dstack([np.clip(pap * paint, 0, 255).astype("uint8"), (cover * 255).astype("uint8")]), at)
    if look:
        im = Image.fromarray(base).convert("RGBA")
        for n in list(ZONES) + list(SMALL):
            im.alpha_composite(Image.fromarray(pieces[n][0], "RGBA"))
        im.convert("RGB").save("/tmp/wm_full.png")
        return
    out = os.path.join(ROOT, "qdc", "gfx", "qdc", "world")
    os.makedirs(out, exist_ok=True)
    tga(os.path.join(out, "base.tga"), base)
    tga(os.path.join(out, "here.tga"), here())
    q = ["// worldmapdata.qc", "// Written by tools/make_worldmap.py. Don't change it by hand.", "",
         "#define WM_W %d" % W, "#define WM_H %d" % H, "#define WM_N %d" % len(pieces),
         "// place, where its picture goes, how big that is, and where on the map a hero who is there stands",
         "float wm_place[WM_N] = {%s};" % ", ".join(str(n) for n in pieces)]
    box = {}
    for n, (a, at) in pieces.items():
        ys, xs = np.where(a[..., 3] > 2)
        x1, x2, y1, y2 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
        c = a[y1:y2, x1:x2].copy()
        c[c[..., 3] <= 2] = 0
        tga(os.path.join(out, "p%d.tga" % n), c)
        box[n] = (x1, y1, x2 - x1, y2 - y1)
    for i, name in enumerate(("wm_x", "wm_y", "wm_w", "wm_h")):
        q.append("float %s[WM_N] = {%s};" % (name, ", ".join(str(box[n][i]) for n in pieces)))
    for i, name in enumerate(("wm_atx", "wm_aty")):
        q.append("float %s[WM_N] = {%s};" % (name, ", ".join(str(pieces[n][1][i]) for n in pieces)))
    open(os.path.join(ROOT, "src", "csqc", "worldmapdata.qc"), "w").write("\n".join(q) + "\n")


if __name__ == "__main__":
    main()
