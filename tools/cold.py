"""Textures of the far north and of the burnt country, drawn here from nothing (see make_wad.py)."""
import math

import numpy as np
from PIL import Image


def snow_ground(what, out, w):
    """Snow that has lain, been walked on and blown off again."""
    n = 256
    fog, shade = w.fog, w.shade
    rng = np.random.default_rng(611)
    y, x = np.mgrid[0:n, 0:n]
    h = fog(n, 612, 6, 2) + .13 * np.sin((y + 22 * fog(n, 613, 3, 1)) * math.tau * 9 / n) * fog(n, 614, 3, 1)      # the wind combs it
    light = (np.roll(h, 2, 0) - h) * 2.6 + (np.roll(h, 2, 1) - h) * 1.6
    rgb = shade(.62 + .28 * (h - .5) + light + .05 * (rng.random((n, n)) - .5), (56, 56, 60), (86, 87, 91), (115, 116, 119), (150, 151, 153))
    if what == "rim_snow2":                       # thin: the rock is coming through, and something died here
        rock = np.asarray(w.fell_drawn("fel_rock", out)[0].resize((n, n))).astype(float) * .8
        k = np.clip((fog(n, 615, 6, 2) - .6) * 6 + .3 * (rng.random((n, n)) - .5), 0, 1)[..., None]
        rgb = rgb * (1 - k) + rock * k
    if what == "rim_path":                        # trodden to grey, with a cart rut or two in it
        rgb = rgb * .86 + np.array((7, 4, 1))
        for i in range(240):
            a, b, t = rng.integers(n), rng.integers(n), rng.normal(1.57, .4)
            for u in range(-6, 7):
                for v in range(-3, 4):
                    if (u / 6) ** 2 + (v / 3) ** 2 < 1:
                        yy, xx = int(a + u * math.sin(t) + v * math.cos(t)) % n, int(b + u * math.cos(t) - v * math.sin(t)) % n
                        rgb[yy, xx] *= .93
        mud = np.clip((fog(n, 617, 6, 3) - .58) * 4, 0, .5)[..., None]
        rgb = rgb * (1 - mud) + shade(fog(n, 618, 6, 3), (22, 18, 16), (52, 44, 38), (80, 70, 62)) * mud
    if what == "rim_red":                         # a lot of it, and not long ago
        d = np.hypot(x - 128, y - 128) / 128 + .8 * (fog(n, 619, 5, 2) - .5)
        k = np.clip((.92 - d) * 2.4, 0, .92)[..., None]
        rgb = rgb * (1 - k) + rgb * np.array((.6, .0, .0)) * k
    return out(rgb)


def ice(what, out, w):
    fog, shade, cells = w.fog, w.shade, w.cells
    n = 128
    rng = np.random.default_rng(631)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    if what in ("ice_floor", "ice_red"):                       # black ice, cracked right down
        n = 256
        y, x = np.mgrid[0:n, 0:n].astype(float)
        deep = fog(n, 632, 6, 1)
        rgb = shade(.15 + .75 * deep, (10, 16, 26), (24, 38, 56), (48, 70, 92), (88, 112, 132))
        for k, (count, seed, wide) in enumerate(((9, 633, 1.0), (22, 634, 1.2))):
            gap, slab, _ = cells(n, count, seed, wide)
            line = np.clip(1 - gap / (2.4 - k), 0, 1)
            rgb += (line * (130 - 60 * k))[..., None] * np.array((.8, .92, 1))
            rgb += (np.clip(1 - gap / 14, 0, 1) * (26 - 12 * k))[..., None] * np.array((.6, .85, 1))
        frost = np.clip((fog(n, 635, 6, 3) - .62) * 4, 0, .7)[..., None]
        rgb = rgb * (1 - frost) + np.array((150, 160, 176)) * frost * (.6 + .4 * rng.random((n, n)))[..., None]
        if what == "ice_red":                     # what is under it can be seen, and what is on it has been trodden about
            pool = fog(n, 653, 4, 1) + .16 * (fog(n, 654, 7, 2) - .5)
            k = np.clip((pool - .555) * 9, 0, .94)[..., None]
            smear = (np.clip((fog(n, 655, 5, 1) - .56) * 4, 0, .55) * (.5 + .5 * np.sin(x * math.tau * 9 / n + 5 * fog(n, 656, 3, 1))))[..., None]
            k = np.maximum(k, smear)
            wet = np.clip((np.roll(pool, 2, 0) - pool) * 22, 0, .5)[..., None]
            rgb = rgb * (1 - k) + (np.minimum(rgb, 110) * np.array((.42, .02, .02)) + np.array((38, 2, 2))) * k + np.array((96, 10, 8)) * wet * (k > .5)
        return out(rgb)
    if what == "ice_floor2":                      # flags somebody laid, long before the ice
        gap, slab, _ = cells(n, 9, 641, .8)
        tone = np.random.default_rng(642).random(20)[slab]
        rgb = shade(.22 + .3 * tone + .55 * (fog(n, 643, 6, 2) - .4), (16, 17, 21), (44, 46, 54), (76, 78, 88), (110, 112, 120))
        rgb *= (.4 + .6 * np.clip((gap - 2) / 4, 0, 1))[..., None]
        rime = np.clip((fog(n, 644, 6, 3) - .55) * 4 + np.clip(1 - gap / 5, 0, 1) * .5, 0, .8)[..., None]
        rgb = rgb * (1 - rime) + np.array((128, 140, 160)) * rime * (.55 + .45 * rng.random((n, n)))[..., None]
        red = np.clip((fog(n, 645, 5, 1) - .66) * 5, 0, .85)[..., None]
        return out(rgb * (1 - red) + rgb * np.array((.7, .0, .0)) * red)
    if what == "ice_wall":           # it came down as water, and stopped
        sway = x + 5 * np.sin(y * math.tau / n) + 7 * (fog(n, 651, 4, 1) - .5)
        col = .5 + .3 * np.sin(sway * math.tau * 7 / n) + .2 * np.sin(sway * math.tau * 15 / n + 1.7)
        h = .6 * col + .4 * fog(n, 652, 6, 2)
        rgb = shade(.1 + .85 * h, (12, 20, 34), (34, 56, 82), (78, 108, 136), (152, 176, 194))
        edge = np.clip(np.roll(col, 1, 1) - col, 0, 1)
        rgb += (edge * 420)[..., None] * np.array((.3, .36, .4))
        return out(rgb)
    if what in ("ice_wall2", "ice_crack"):        # the rock behind, where the ice hasn't got to yet
        gap, slab, _ = cells(n, 14, 661, .5)
        tone = np.random.default_rng(662).random(20)[slab]
        h = fog(n, 663, 6, 2)
        rgb = shade(.18 + .3 * tone + .6 * (h - .4) + (np.roll(h, 1, 0) - h) * 3, (12, 13, 17), (38, 40, 48), (70, 72, 82), (104, 106, 114))
        rgb *= (.35 + .65 * np.clip(gap / 4, 0, 1))[..., None]
        vein = np.clip(1 - gap / 3.4, 0, 1)[..., None] * np.clip((fog(n, 664, 4, 1) - .4) * 4, 0, 1)[..., None]
        rgb = rgb * (1 - vein) + np.array((104, 142, 168)) * vein
        top = np.clip((np.roll(h, 2, 0) - h) * 14, 0, .8)[..., None]
        rgb = rgb * (1 - top) + np.array((150, 158, 172)) * top
        if what == "ice_crack":
            return w.add_cracks(out(rgb)[0], 12), False
        return out(rgb)
    if what == "ice_melt":                        # water that would be ice if it kept still
        n = 64
        a, b = fog(n, 671, 4, 1), fog(n, 672, 5, 2)
        rgb = shade(.7 * a + .3 * b, (10, 22, 34), (24, 52, 72), (54, 96, 118), (120, 160, 176))
        return out(rgb)


def north(what, out, w):
    """What people built out of what was there."""
    fog, shade = w.fog, w.shade
    n = 128
    rng = np.random.default_rng(681)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    if what == "rim_rock":                        # cliffs, with the snow lying on every ledge
        n = 256
        rock = np.tile(np.asarray(ice("ice_wall2", out, w)[0]).astype(float), (2, 2, 1)) * np.array((1.02, .98, .92))
        h = fog(n, 682, 6, 2)
        ledge = np.clip((np.roll(h, 3, 0) - h) * 26 + (fog(n, 683, 5, 3) - .55) * 2, 0, .92)[..., None]
        return out(rock * (1 - ledge) + np.array((164, 170, 186)) * ledge * (.8 + .2 * rng.random((n, n)))[..., None])
    if what == "rim_log":                         # a wall of whole trees, chinked with moss
        v = (y % 32) / 32
        round_ = np.sqrt(np.clip(1 - ((v - .5) * 2.05) ** 2, 0, 1))
        grain = fog(n, 684, 6, 2) * .5 + .5 * np.sin((y + 3 * fog(n, 685, 5, 2)) * 1.9) * .3
        rgb = shade(.15 + .5 * round_ * (1.15 - v) + .4 * (grain - .2), (12, 9, 8), (44, 32, 25), (84, 62, 46), (124, 98, 74))
        rgb[v < .07] = rgb[v < .07] * .3 + np.array((30, 34, 20))
        rime = np.clip((.3 - v) * 3, 0, .6) * np.clip((fog(n, 686, 5, 2) - .4) * 4, 0, 1)
        rgb = rgb * (1 - rime[..., None]) + np.array((168, 174, 186)) * rime[..., None]
        return out(rgb)
    if what == "rim_roof":                        # turf, and what fell on it
        base = shade(fog(n, 687, 6, 3), (24, 24, 16), (50, 48, 30), (80, 76, 50))
        k = np.clip((fog(n, 688, 5, 1) - .22) * 5, 0, 1)[..., None]
        snow = np.asarray(snow_ground("rim_snow", out, w)[0].resize((n, n))).astype(float)
        return out(base * (1 - k) + snow * k)
    if what == "rim_carve":                       # a standing stone, with writing on it
        rgb = shade(.25 + .5 * fog(n, 691, 6, 2) + .1 * (rng.random((n, n)) - .5), (22, 23, 27), (56, 58, 64), (90, 92, 98), (126, 128, 132))
        cut = np.zeros((n, n), bool)
        glyphs = (((0, 0, 0, 14), (0, 0, 7, 4), (0, 5, 7, 9)), ((0, 0, 0, 14), (0, 3, 6, 7), (6, 7, 0, 11)), ((3, 0, 3, 14), (3, 0, 7, 4), (3, 0, -1, 4)),
                  ((0, 0, 0, 14), (7, 0, 7, 14), (0, 4, 7, 9)), ((0, 0, 7, 14), (7, 0, 0, 14)), ((0, 0, 0, 14), (0, 7, 7, 1), (0, 7, 7, 13)), ((4, 0, 0, 7), (0, 7, 4, 14)), ((0, 0, 0, 14), (0, 0, 6, 5)))
        for row in range(2):
            for i in range(10):
                gx, gy = 8 + i * 12, 22 + row * 58
                for a, b, c, d in glyphs[(i * 5 + row * 3) % 8]:
                    for t in np.linspace(0, 1, 40):
                        for o in (0, 1):
                            cut[int(gy + (b + (d - b) * t) * 1.5) % n, int(gx + a + (c - a) * t + o) % n] = True
        rgb[np.roll(cut, 1, 0)] *= 1.5
        rgb[cut] = (118, 26, 20)                  # somebody keeps them red
        return out(rgb)


def burnt(what, out, w):
    """Fields that were somebody's living until this autumn."""
    fog, shade = w.fog, w.shade
    n = 256
    rng = np.random.default_rng(711)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    h = fog(n, 712, 6, 2)
    if what in ("ash_floor", "ash_field", "ash_road"):        # ash on earth, embers still in it; the field has its rows left
        light = (np.roll(h, 2, 0) - h) * 4 + (np.roll(h, 2, 1) - h) * 2
        rgb = shade(.5 * h + light + .1 * rng.random((n, n)), (8, 7, 7), (26, 23, 21), (50, 45, 41), (84, 78, 72))
        pale = np.clip((fog(n, 713, 6, 3) - .55) * 4, 0, .75)[..., None]
        rgb = rgb * (1 - pale) + np.array((98, 92, 86)) * pale * (.6 + .4 * rng.random((n, n)))[..., None]
        if what == "ash_road":                    # trodden, and carted over, and lately run along
            rgb = rgb * 1.1 + np.array((6, 4, 2)) + (rng.random((n, n))[..., None] - .5) * 9
        if what == "ash_field":
            row = (x + 3 * np.sin(y * math.tau / n)) % 32
            rgb *= (.65 + .5 * np.clip(np.sin(row * math.tau / 32), -.6, 1))[..., None]
            for i in range(900):
                a, b, l = rng.integers(n), int(rng.integers(8)) * 32 + rng.integers(4, 14), rng.integers(3, 9)
                c = np.array((118, 92, 50) if rng.random() < .3 else (16, 12, 10)) * rng.uniform(.5, 1)
                for k in range(l):
                    rgb[(a - k) % n, (b + int(k * .2)) % n] = c
        for i in range(90):
            a, b = rng.integers(0, n, 2)
            rgb[a, b] = (200, 84, 24); rgb[a, (b + 1) % n] = (120, 36, 12)
        return out(rgb)
    if what == "ash_grass":                       # what it hasn't got to yet
        rgb = np.asarray(w.fell_drawn("fel_grass", out)[0]).astype(float) * np.array((.9, 1, .72))
        k = np.clip((fog(n, 714, 6, 2) - .55) * 5, 0, .92)[..., None]
        return out(rgb * (1 - k) + np.asarray(burnt("ash_floor", out, w)[0]).astype(float) * k)
    if what == "ash_glass":                       # earth, melted
        gap, slab, _ = w.cells(n, 26, 715)
        rgb = shade(.2 + .5 * h + (np.roll(h, 3, 0) - h) * 6, (5, 5, 6), (22, 20, 24), (54, 50, 56), (128, 122, 130))
        hot = np.clip(1 - gap / 3, 0, 1) * np.clip((fog(n, 716, 4, 1) - .45) * 4, 0, 1)
        return out(rgb + (hot * 230)[..., None] * np.array((1, .36, .08)))


def castle(what, out, w):
    fog, shade = w.fog, w.shade
    n = 128
    rng = np.random.default_rng(731)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    if what == "kep_carpet":                      # red once. Red again since
        weave = .12 * np.sin(x * math.pi) * np.sin(y * math.pi) + .12 * (rng.random((n, n)) - .5)
        rgb = shade(.45 + .5 * (fog(n, 732, 6, 2) - .5) + weave, (26, 4, 6), (66, 10, 12), (110, 22, 20), (142, 44, 32))
        edge = np.minimum(x % 64, 63 - x % 64)
        gold = (edge > 5) & (edge < 9) | (np.abs((x % 64 - 31.5)) + np.abs((y % 32 - 15.5)) < 6) & ((x + y) % 2 < 1)
        rgb[gold] = shade(fog(n, 733, 5, 3), (54, 36, 12), (128, 94, 38), (176, 138, 66))[gold]
        worn = np.clip((fog(n, 734, 5, 1) - .6) * 5, 0, .85)[..., None]
        return out(rgb * (1 - worn) + np.array((20, 15, 13)) * (.6 + .8 * fog(n, 735, 5, 3))[..., None] * worn)
    if what == "kep_oil":                         # on the boil
        n = 64
        a, b = fog(n, 741, 4, 1), fog(n, 742, 5, 2)
        rgb = shade(.6 * a + .4 * b, (12, 7, 3), (40, 24, 8), (88, 56, 16), (190, 132, 44))
        return out(rgb)


def cold_drawn(what, out, w):
    if what in ("rim_snow", "rim_snow2", "rim_path", "rim_red"):
        return snow_ground(what, out, w)
    for start, make in (("ice_", ice), ("rim_", north), ("ash_", burnt), ("kep_", castle)):
        if what.startswith(start):
            return make(what, out, w)
