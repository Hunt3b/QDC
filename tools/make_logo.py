#!/usr/bin/env python3
"""Draw the title screen's pictures: the lettering and the night sky.

    python3 tools/make_logo.py       writes qdc/title/logo.tga, logo_glow.tga, night.tga, halo.tga

The letters are shapes with a height, worked out as distances to their edges,
hammered, rusted and lit. The Q is our own: an iron ring, forged shut and
riveted, with a spike driven through it at a slant.
"""
import math
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from iqm import tga
from mdl import noise as grain
from mdl import ramp

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "title")
WIDE, HIGH = 1536, 768
S = 2                                # worked on at twice the size


def noise(seed, octaves, h, w):
    n = grain(np.random.default_rng(seed), 512, octaves)
    im = Image.fromarray(n.astype(np.float32)).resize((max(h, w), max(h, w)), Image.BICUBIC)
    return np.asarray(im)[:h, :w]


def poly(p, x, y):
    """Distance to the edge of a polygon, more than 0 inside it."""
    p = np.array(p, float)
    d, inside = np.full(x.shape, 1e9), np.zeros(x.shape, bool)
    for (ax, ay), (bx, by) in zip(p, np.roll(p, -1, 0)):
        ex, ey = bx - ax, by - ay
        t = np.clip(((x - ax) * ex + (y - ay) * ey) / (ex * ex + ey * ey), 0, 1)
        d = np.minimum(d, np.hypot(x - ax - ex * t, y - ay - ey * t))
        c = ((ay > y) != (by > y)) & (x < ex * (y - ay) / (ey if ey else 1e-9) + ax)
        inside ^= c
    return np.where(inside, d, -d)


def segment(x, y, a, b):
    """How far along a line, 0 to 1, and how far to its side."""
    ex, ey = b[0] - a[0], b[1] - a[1]
    l = math.hypot(ex, ey)
    return ((x - a[0]) * ex + (y - a[1]) * ey) / (l * l), ((x - a[0]) * -ey + (y - a[1]) * ex) / l


def logo():
    h, w = HIGH * S, WIDE * S
    y, x = np.mgrid[0:h, 0:w] / S
    rough = noise(3, (6, 12, 24, 48), h, w)
    wob = 2.2 * noise(4, (10, 20, 40), h, w)              # nothing here was made with a ruler
    x, y = x + wob, y + 2.0 * noise(5, (10, 20, 40), h, w)
    top, bot, mid = 150, 590, 370

    # Q: the ring ------------------------------------------------------------
    cx, cy = 330, mid
    r = np.hypot(x - cx, y - cy)
    ang = np.degrees(np.arctan2(y - cy, x - cx))
    ring = np.minimum(222 - r, np.hypot(x - cx - 2, (y - cy + 15) * 1.0) - 141)
    seam = np.abs(((ang + 128 + 180) % 360) - 180) * math.pi / 180 * r - 2.6     # where it was welded
    ring = np.minimum(ring, np.where(np.abs(((ang + 128 + 180) % 360) - 180) < 60, seam, 99))
    # the spike, from inside the ring down and out at the right
    a, b = (cx - 22, cy - 82), (cx + 128, cy + 352)
    t, s = segment(x, y, a, b)
    long = math.hypot(b[0] - a[0], b[1] - a[1])
    wide = np.where(t < .14, 37 + 40 * (.14 - t), 37 * np.clip((1 - t) / .86, 0, 1) ** .82)
    spike = np.minimum(np.minimum(wide - abs(s), t * long), (1 - t) * long * .3)
    t2, s2 = segment(x, y, (a[0] - 12, a[1] - 38), a)                            # its head, beaten flat
    head = np.minimum(np.minimum(72 + 6 * np.sin(s * .07) - abs(s2), (t2 + .12) * 40), (1.18 - t2) * 40)
    nail = np.maximum(spike, head)

    # D and C -----------------------------------------------------------------
    d0 = 632
    outer = np.where(x < d0 + 150, np.minimum(np.minimum(x - d0, y - top), bot - y), 1 - np.hypot((x - d0 - 150) / 212, (y - mid) / 220))
    outer = np.where(x < d0 + 150, outer, outer * 205)
    inner = np.where(x < d0 + 140, np.minimum(np.minimum(x - d0 - 92, y - top - 84), bot - 84 - y), (1 - np.hypot((x - d0 - 140) / 122, (y - mid) / 136)) * 122)
    dee = np.minimum(outer, -inner)
    for z, k in ((top, 1), (bot, -1)):                           # spurs on its back, where the serifs would be
        dee = np.maximum(dee, poly([(d0 + 60, z), (d0 - 50, z - 9 * k), (d0 - 10, z + 24 * k), (d0 + 4, z + 74 * k), (d0 + 60, z + 74 * k)], x, y))
    c0 = 1240
    cee = np.minimum((1 - np.hypot((x - c0) / 214, (y - mid) / 224)) * 214, (np.hypot((x - c0 - 6) / 126, (y - mid) / 138) - 1) * 126)
    gap = poly([(c0 + 16, mid), (c0 + 260, mid - 236), (c0 + 260, mid + 236)], x, y)
    cee = np.minimum(cee, -gap)
    for k in (1, -1):                                             # two hooks, not quite the same
        cee = np.maximum(cee, poly([(c0 + 66, mid - 186 * k), (c0 + 142, mid - 196 * k), (c0 + 206, mid - 206 * k), (c0 + 212, mid - (44 if k > 0 else 62) * k), (c0 + 168, mid - 96 * k), (c0 + 112, mid - 118 * k)], x, y))

    # height -------------------------------------------------------------------
    def swell(d, bevel, flat=1.0):
        k = np.clip(d / bevel, 0, 1)
        return np.sin(k * math.pi / 2) * bevel * flat
    fine = noise(41, (64, 128, 256), h, w)
    scab = noise(42, (16, 32, 64, 128), h, w)
    body = np.maximum(np.maximum(ring, dee), cee)
    chips = np.clip(noise(8, (24, 48, 96), h, w) - 1.35, 0, 1) * 14        # bites out of the edges
    body = body - chips * (body < 16)
    H = swell(body, 26, .92)
    H += np.where(body > 0, 1.1 * fine + 2.4 * np.clip(scab, -.4, 1.2) + 1.7 * rough + 1.2 * noise(9, (40, 80), h, w), 0)
    pits = np.clip(noise(10, (14, 28, 56), h, w) - 1.0, 0, 1)
    H -= np.where(body > 0, 7 * pits, 0)
    N = np.where(nail > 0, 26 + swell(nail, 26, 1.15) + .8 * fine + 1.2 * scab + .7 * rough + 1.6 * np.sin(t * long * .10) * (t > .1), -1)
    shade = np.clip(np.asarray(Image.fromarray((nail > 0).astype(np.uint8) * 255).transform((w, h), Image.AFFINE, (1, 0, -10 * S, 0, 1, -12 * S)).filter(ImageFilter.GaussianBlur(9 * S))) / 255.0, 0, 1)
    over = (nail > 0) & (N > H)
    H = np.where(over, N, H)

    # rivets
    riv = np.zeros((h, w), bool)
    spots = [(cx + 181 * math.cos(math.radians(q)), cy + 5 + 182 * math.sin(math.radians(q))) for q in (-90, -148, 180, 148, 0, -32, 112)]
    spots += [(d0 + 46, top + 44), (d0 + 46, bot - 44), (d0 + 46, mid), (d0 + 305, mid), (c0 - 168, mid), (c0 + 40, top + 40), (c0 + 40, bot - 40)]
    for px, py in spots:
        q = np.hypot(x - px, y - py)
        on = (q < 13) & ~over
        H = np.where(on, 27 + np.sqrt(np.maximum(0, 13.2 ** 2 - q * q)) * .7 + .9 * fine, H)
        H = np.where((q >= 13) & (q < 17) & ~over, H - 5, H)
        riv |= on

    # runes cut into the ring, and cracks in the others with something behind them
    cut = Image.new("L", (w, h), 0)
    dr = ImageDraw.Draw(cut)
    marks = (((0, -1, 0, 1), (0, -.9, .6, -.3), (.6, -.3, 0, .1)), ((-.4, 1, -.4, -1), (-.4, -1, .5, 0), (.5, 0, .5, 1)), ((0, -1, 0, 1), (-.6, -.2, .6, -.7)), ((-.5, -1, .5, 1), (.5, -1, -.5, 1)),
             ((0, 1, 0, -1), (0, -1, -.6, -.35), (0, -1, .6, -.35)), ((.4, -1, -.4, 0), (-.4, 0, .4, 1)), ((-.45, -1, -.45, 1), (.45, -1, .45, 1), (-.45, -.4, .45, .3)))
    for q, mk in zip((-119, -61, -164 - 0, 164, 130, 16, -16), marks):
        A = math.radians(q)
        ox, oy, k = cx + 181 * math.cos(A), cy + 5 + 182 * math.sin(A), 23
        ca, sa = math.cos(A + math.pi / 2), math.sin(A + math.pi / 2)
        for x1, y1, x2, y2 in mk:
            P = [((ox + (u * ca - v * sa) * k) * S, (oy + (u * sa + v * ca) * k) * S) for u, v in ((x1, y1), (x2, y2))]
            dr.line([*P[0], *P[1]], fill=255, width=int(5.4 * S))
    rng = np.random.default_rng(12)
    for px, py, dx, dy in ((d0 + 10, mid + 70, 1, -.35), (d0 + 250, top + 26, .5, 1), (d0 + 300, bot - 90, -.8, .8), (c0 - 200, mid + 60, 1, .25), (c0 - 90, top + 38, .6, 1), (c0 + 70, bot - 4, -.3, -1)):
        p = np.array((px, py), float); v = np.array((dx, dy)) / math.hypot(dx, dy)
        for i in range(9):
            q = p + (v + rng.normal(0, .55, 2)) * rng.uniform(8, 15)
            dr.line([*(p * S), *(q * S)], fill=255, width=max(1, int((5.2 - .5 * i) * S)))
            if i in (2, 4):
                e = p + np.array((-v[1], v[0])) * rng.uniform(14, 26) * rng.choice((-1, 1)) + v * 10
                dr.line([*(p * S), *(e * S)], fill=255, width=int(2.4 * S))
            p = q
    cut = np.asarray(cut.filter(ImageFilter.GaussianBlur(.8 * S))) / 255.0 * (body > 5) * ~over * ~riv
    H = H - 11 * cut

    # light ----------------------------------------------------------------------
    solid = (body > 0) | (nail > 0)
    gy, gx = np.gradient(H * S)
    n = np.stack([-gx, -gy, np.full(H.shape, 1.05)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)

    def lit(l, p=1.0):
        l = np.array(l, float) / np.linalg.norm(l)
        return np.clip(n @ l, 0, 1) ** p
    k = .34 + .07 * rough + .10 * fine + .12 * scab
    rust = ramp(["#0d0705", "#28130b", "#4e2615", "#7c4122", "#a9683a", "#d29a62"], np.clip(k + .10 * noise(21, (4, 8, 16), h, w), 0, .999))
    iron = ramp(["#0b0a0a", "#242120", "#45403c", "#6e675f", "#9d958a", "#cfc6b6"], np.clip(k + .08, 0, .999))
    worn = np.clip(.50 + .55 * noise(22, (3, 6, 12, 24), h, w) + .5 * np.clip(1 - body / 13, 0, 1) - .3, 0, 1)[..., None]       # rubbed bright along the edges
    base = rust * (1 - worn) + iron * worn
    base = np.where((over | riv)[..., None], iron * .95 + rust * .25, base)
    key, moon, low = lit((-.55, -.75, .55)), lit((.8, -.5, .35), 1.6), lit((-.1, .9, .35), 1.4)
    sheen = lit((-.35, -.55, .9), 26)
    rgb = base * (.14 + 1.0 * key)[..., None] + base * np.array((.55, .78, 1.25)) * (.75 * moon)[..., None] + base * np.array((1.7, .72, .25)) * (.75 * low)[..., None]
    rgb += np.array((255, 226, 186)) * (.17 * sheen * (1 - .8 * pits) * (.6 + .6 * worn[..., 0]))[..., None]
    rgb *= (1 - .62 * shade * ~over)[..., None]
    rgb *= (1 - .55 * np.clip(pits, 0, 1))[..., None]
    # what ran out from under the spike
    run = np.zeros((h, w))
    for px, ln, wd in ((cx + 18, 92, 6), (cx + 34, 176, 5.4), (cx + 50, 70, 5), (cx + 92, 58, 5.4), (cx - 26, 54, 4), (cx - 48, 30, 3.6)):
        y0 = cy + 150 - .0016 * (px - cx) ** 2
        q = np.clip((y - y0) / ln, 0, 1)
        side = wd * (1.7 - 1.15 * np.minimum(1, q * 2.4)) + 2.6 * np.exp(-((q - .93) / .07) ** 2)
        run = np.maximum(run, np.clip((side - abs(x - px - 2.5 * np.sin(y * .05 + px))) / 2.2, 0, 1) * np.clip((y0 + ln - y) / 4, 0, 1) * (y > y0 - 8))
    spill = np.clip(1.5 - np.hypot((x - cx - 30) / 84, (y - cy - 160) / 24) + .35 * rough + .15 * scab, 0, 1)
    wet = np.maximum(run, np.clip(spill * 1.6, 0, 1)) * (solid & ~over)
    rgb = rgb * (1 - .86 * wet[..., None]) + (np.array((92, 9, 6)) * (.35 + .9 * key)[..., None] + np.array((255, 190, 170)) * (.55 * sheen)[..., None]) * (wet * .92)[..., None]
    rgb *= (1 - .75 * cut)[..., None]
    a = np.clip(np.maximum(body, nail) / 1.1 + .5, 0, 1)
    halo = np.asarray(Image.fromarray((a * 255).astype(np.uint8)).resize((w // 8, h // 8)).filter(ImageFilter.GaussianBlur(26 * S / 8)).resize((w, h), Image.BICUBIC)) / 255.0
    halo = np.clip(halo * 1.25, 0, 1) * .62
    A = a + (1 - a) * halo
    out = np.dstack([np.clip(rgb, 0, 255) * (a / np.maximum(A, 1e-3))[..., None], A * 255])
    im = Image.fromarray(out.astype(np.uint8), "RGBA").resize((WIDE, HIGH), Image.BOX)
    tga(os.path.join(OUT, "logo.tga"), np.asarray(im))
    # the fire in the cuts, laid over it and breathing (it adds light, so black is nothing)
    soft = lambda r: np.asarray(Image.fromarray((cut * 255).astype(np.uint8)).resize((w // 4, h // 4)).filter(ImageFilter.GaussianBlur(r * S / 4)).resize((w, h), Image.BICUBIC)) / 255.0
    g = np.dstack([255 * np.clip(cut * 1.6 + soft(7) * 1.5 + soft(26) * .8, 0, 1), 255 * np.clip(cut * .62 + soft(7) * .30 + soft(26) * .12, 0, 1), 255 * np.clip(cut * .14, 0, 1)])
    tga(os.path.join(OUT, "logo_glow.tga"), np.asarray(Image.fromarray(g.astype(np.uint8)).resize((WIDE // 2, HIGH // 2), Image.BOX)))
    return im


# ---------------------------------------------------------------------------
def night():
    """What is behind everything: 2800 wide and 800 high in the world's measure."""
    w, h = 2048, 585
    k = w / 2800
    y, x = np.mgrid[0:h, 0:w].astype(float)
    up = (h - y) / k                                           # how high above the water
    ramp_ = lambda a, b, t: np.array(a) * (1 - t[..., None]) + np.array(b) * t[..., None]
    t = np.clip(up / 560, 0, 1) ** .62
    rgb = ramp_((36, 62, 78), (7, 11, 24), t)
    n = noise(31, (2, 4, 8, 16), h * 4, w)[::4][:h]                      # flat clouds
    mx, my = 1976 * k, h - 222 * k
    d = np.hypot(x - mx, y - my) / k
    cloud = np.clip(n * .55 + .25, 0, 1) * np.clip((up - 60) / 160, 0, 1)
    glow = np.exp(-d / 150) * .55 + np.exp(-d / 420) * .32
    rgb += np.array((120, 150, 175)) * (glow * (.75 + .5 * cloud))[..., None]
    rng = np.random.default_rng(4)
    for _ in range(620):                                               # stars
        i, j = int(rng.integers(0, w)), int(rng.integers(0, h * .72))
        rgb[j, i] += np.array((190, 205, 235)) * rng.uniform(.1, .95) ** 2 * (1 - cloud[j, i]) * (d[j, i] > 90)
    # the moon
    disc = np.clip((58 - d) * k + .5, 0, 1)
    mare = noise(33, (3, 6, 12), h * 2, w)[:h, :]
    seas = np.clip(.5 + .5 * np.asarray(Image.fromarray(grain(np.random.default_rng(8), 64, (2, 4, 8)).astype(np.float32)).resize((int(122 * k) + 2,) * 2, Image.BICUBIC)), 0, 1)
    face = np.ones((h, w))
    s0 = seas.shape[0]
    face[int(my) - s0 // 2:int(my) - s0 // 2 + s0, int(mx) - s0 // 2:int(mx) - s0 // 2 + s0] = .72 + .34 * seas
    rgb = rgb * (1 - disc[..., None]) + np.array((236, 240, 226)) * (face * disc * (1 - .25 * np.clip(d / 58, 0, 1) ** 3))[..., None]
    band = np.clip(1.3 * np.exp(-((up - 206 - 9 * np.sin(x * .012)) / 7.5) ** 2) + .8 * np.exp(-((up - 242 - 7 * np.sin(x * .01 + 2)) / 4.5) ** 2), 0, 1) * np.clip(1 - np.abs(x - mx) / (330 * k), 0, 1)
    rgb = rgb * (1 - .72 * band[..., None]) + np.array((38, 54, 74)) * (.72 * band)[..., None]                   # a rag of cloud across it
    # three rows of trees, each further off and paler
    for row, (lo, hi, col, seed) in enumerate(((92, 176, (30, 50, 63), 5), (64, 132, (19, 33, 44), 6), (34, 92, (10, 18, 25), 7))):
        im = Image.new("L", (w * 2, h * 2), 0)
        dr = ImageDraw.Draw(im)
        r = np.random.default_rng(seed)
        K = k * 2
        Y = lambda z: h * 2 - z * K
        dr.rectangle([0, Y(lo * .32), w * 2, h * 2], fill=255)
        X = -40.0
        while X < 2840:
            tall, wd = r.uniform(lo, hi) * (1.35 if r.random() < .12 else 1), r.uniform(28, 62) * (1 - .15 * row)
            dr.polygon([((X - 4) * K, Y(0)), ((X - 1.4) * K, Y(tall * .8)), ((X + 1.4) * K, Y(tall * .8)), ((X + 4) * K, Y(0))], fill=255)
            for _ in range(15):                                       # flat crowns, and what hangs off them
                u, v, a = X + r.normal(0, wd * .42), tall * r.uniform(.58, 1.0), r.uniform(5, 15)
                dr.ellipse([(u - a) * K, Y(v + a * .34), (u + a) * K, Y(v - a * .3)], fill=255)
                for _ in range(4):
                    q, l = u + r.uniform(-a, a) * .85, r.uniform(6, 30)
                    dr.polygon([((q - 1.5) * K, Y(v)), ((q + 1.5) * K, Y(v)), (q * K, Y(v - l))], fill=255)
            X += r.uniform(12, 40)
        m = (np.asarray(im.resize((w, h), Image.BOX)) / 255.0)[..., None]
        mist = np.clip(1 - up / 70, 0, 1)[..., None] * (.75 - .2 * row)
        rgb = rgb * (1 - m) + (np.array(col) * (1 - mist) + np.array((44, 70, 84)) * mist) * m
    tga(os.path.join(OUT, "night.tga"), np.clip(rgb + rng.normal(0, .8, rgb.shape), 0, 255))
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))


def halo():
    y, x = (np.mgrid[0:128, 0:128] - 63.5) / 62
    d = np.clip(np.hypot(x, y), 0, 1)
    v = 255 * ((1 - d) ** 2 * .45 + (1 - d) ** 6 * .55)
    tga(os.path.join(OUT, "halo.tga"), np.dstack([v, v, v]))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    logo()
    night()
    halo()
