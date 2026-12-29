"""Textures of the Clints, the Priory on them and the hole under them, drawn here from nothing (see make_wad.py)."""
import math

import numpy as np


def stamp(rgb, y, x, h, w, turn, colour):
    """One pebble, petal or blade: lit from the upper left, with its shadow under it."""
    n = rgb.shape[0]
    c, s = math.cos(turn), math.sin(turn)
    k = int(max(h, w)) + 2
    for a in range(-k, k + 1):
        for b in range(-k, k + 1):
            u, v = (b * c + a * s) / w, (-b * s + a * c) / h
            d = u * u + v * v
            yy, xx = int(y + a) % n, int(x + b) % n
            if d < 1:
                rgb[yy, xx] = np.array(colour) * (.82 - .34 * (a / k) - .22 * (b / k) + .12 * (1 - d))
            elif d < 1.7 and a > 0:
                rgb[yy, xx] *= .72


def grass(what, out, w):
    """Short, sheep-bitten, and greener than anything else in this country."""
    n = 256
    fog, shade = w.fog, w.shade
    rng = np.random.default_rng(1201)
    h = fog(n, 1202, 6, 2)
    patch = fog(n, 1203, 4, 1)
    rgb = shade(.6 * h + .3 * rng.random((n, n)), (20, 27, 9), (44, 58, 19), (68, 88, 31), (90, 112, 43))
    tones = ((112, 144, 52), (92, 128, 42), (134, 154, 62), (74, 106, 38), (150, 154, 76))
    for i in range(7200):
        a, b = rng.integers(0, n, 2)
        t, l, tone = rng.normal(-1.45, .45), 3 + 6 * rng.random(), rng.uniform(.5, 1.0)
        c = np.array(tones[min(4, int(rng.random() * 3.4 + 2.2 * (patch[a, b] > .56)))]) * tone
        for k in range(int(l)):
            yy, xx = int(a + math.sin(t) * k) % n, int(b + math.cos(t) * k + .03 * k * k) % n
            rgb[yy, xx] = c * (.55 + .6 * k / l)
            rgb[(yy + 1) % n, (xx + 1) % n] *= .84
    rgb *= (.78 + .4 * patch)[..., None]
    if what == "clt_turf":                        # thin, with the stone coming through
        under = np.asarray(gravel("clt_gravel", out, w)[0]).astype(float)
        k = np.clip((fog(n, 1204, 6, 2) - .5) * 7 + .5 * (rng.random((n, n)) - .5), 0, 1)[..., None]
        rgb = rgb * (1 - k) + under * k
    if what == "clt_meadow":                      # everything that flowers up here does it at once
        where = fog(n, 1205, 5, 2)
        n_f = 0
        while n_f < 330:
            a, b = rng.integers(0, n, 2)
            if where[a, b] < .42 and rng.random() < .8:
                continue
            c = ((206, 196, 190), (204, 172, 52), (128, 96, 176), (196, 190, 182), (178, 82, 104))[int(5 * fog_pick(where, a, b, rng))]
            for q in range(4):
                stamp(rgb, a + 1.5 * math.sin(q * 1.57), b + 1.5 * math.cos(q * 1.57), 1.2, 1.2, 0, c)
            rgb[a, b] = (196, 150, 40)
            n_f += 1
    return out(rgb)


def fog_pick(where, a, b, rng):
    return min(.999, max(0, (where[a, b] - .3) * 1.6 + rng.normal(0, .16)))


def gravel(what, out, w):
    """What the hill sheds. The path is the same, only smaller, and walked on."""
    n = 256
    fog, shade = w.fog, w.shade
    path = what == "clt_path"
    rng = np.random.default_rng(1211 + path)
    h = fog(n, 1212, 6, 2)
    rgb = shade(.5 * h + .3 * rng.random((n, n)), (24, 22, 19), (52, 48, 42), (84, 78, 68), (108, 101, 90))
    for i in range(1500 if path else 1150):
        big = (rng.uniform(1.4, 3.2) if path else rng.uniform(2, 6.5)) * (1 if i % 9 else 1.4)
        g = rng.uniform(.55, 1.05)
        warm = rng.random()
        c = np.array((134, 130, 122)) * g + np.array((14, 4, -10)) * warm
        if rng.random() < .07:
            c = np.array((102, 108, 74)) * g                   # moss on it
        stamp(rgb, rng.integers(n), rng.integers(n), big * .74, big, rng.uniform(0, 3), c)
    if path:
        worn = np.clip((fog(n, 1214, 5, 3) - .36) * 2.2, 0, .6)[..., None]
        rgb = rgb * (1 - worn) + shade(fog(n, 1215, 6, 4), (66, 59, 50), (98, 90, 77), (126, 117, 102)) * worn
    return out(rgb)


def rock(what, out, w):
    """Limestone: laid down flat, a bed at a time, and split straight down since."""
    fog, shade, cells = w.fog, w.shade, w.cells
    n = 256
    rng = np.random.default_rng(1221)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    if what == "clt_slab":                        # the pavement: clints, and between them the grikes
        gap, slab, _ = cells(n, 17, 1222, .8)
        tone = np.random.default_rng(1223).random(40)[slab]
        h = fog(n, 1224, 6, 2)
        light = (np.roll(h, 2, 0) - h) * 4 + (np.roll(h, 2, 1) - h) * 2
        rgb = shade(.36 + .2 * tone + .5 * (h - .45) + light, (44, 44, 43), (92, 91, 86), (134, 131, 122), (168, 164, 152))
        runnel = np.clip((np.sin((x + 9 * fog(n, 1225, 4, 1)) * math.tau * 14 / n) - .86) * 5, 0, .22) * (tone > .4)
        rgb *= (1 - runnel)[..., None]
        deep = np.clip(1 - (gap - 1) / 4, 0, 1)[..., None]
        fern = shade(fog(n, 1226, 5, 5) + .3 * rng.random((n, n)), (8, 12, 6), (26, 38, 14), (62, 84, 30))
        rgb = rgb * (1 - deep) + fern * deep
        moss = np.clip((fog(n, 1227, 6, 3) - .62) * 6, 0, .8)[..., None]
        return out(rgb * (1 - moss) + fern * 1.25 * moss)
    dark = what in ("grk_wall", "grk_wall2", "grk_crack")
    # beds of uneven depth, with a shadow under each and light on its lip
    edges, at = [], 0
    step = np.random.default_rng(1231 + 7 * (what == "grk_wall2"))
    while at < n - 14:
        edges.append(at)
        at += int(step.integers(15, 44))
    edges.append(n)
    warp = (y + 5 * (fog(n, 1232, 4, 1) - .5) * 2 + 1.5 * np.sin(x * math.tau * 3 / n)) % n
    bed = np.zeros((n, n)); into = np.zeros((n, n)); left = np.zeros((n, n))
    for i in range(len(edges) - 1):
        on = (warp >= edges[i]) & (warp < edges[i + 1])
        bed[on] = i; into[on] = (warp - edges[i])[on]; left[on] = (edges[i + 1] - warp)[on]
    h = fog(n, 1233, 6, 2)
    tone = step.random(40)[bed.astype(int)]
    # upright joints, each bed with its own
    joint = np.full((n, n), 99.0)
    for i in range(len(edges) - 1):
        on = bed == i
        for c in step.integers(0, n, 3 + i % 3):
            d = np.abs((x - c - 4 * (fog(n, 1240 + i, 5, 2) - .5) + n / 2) % n - n / 2)
            joint[on] = np.minimum(joint, d)[on]
    v = .36 + .22 * tone + .55 * (h - .45) + (np.roll(h, 2, 0) - h) * 3.4 + .07 * (rng.random((n, n)) - .5) + .24 * np.clip(1 - into / 3, 0, 1)
    rgb = shade(v, *(((14, 15, 17), (44, 46, 49), (80, 81, 82), (116, 115, 110)) if dark else ((40, 40, 40), (88, 87, 83), (132, 129, 120), (172, 168, 156))))
    rgb *= (.3 + .7 * np.clip(left / 5, 0, 1))[..., None] * (.45 + .55 * np.clip(joint / 2.6, 0, 1))[..., None]
    if dark:                                      # wet, and lime run down over it
        run = np.clip((fog(n, 1251, 4, 1) + .2 * np.sin((x + 5 * h) * math.tau * 11 / n) - .72) * 5, 0, .62)[..., None]
        if what == "grk_wall2":
            rgb = rgb * (1 - run) + shade(h, (70, 62, 48), (128, 116, 92), (172, 160, 132)) * run
        else:
            rgb += (np.clip((np.roll(h, 3, 0) - h) * 10, 0, 1) * 34)[..., None] * np.array((.7, .9, 1))
    else:
        green = np.clip((fog(n, 1252, 6, 2) - .5) * 5, 0, 1) * np.clip(1 - into / 7, 0, 1)        # grass on the ledges
        g = shade(fog(n, 1253, 6, 5) + .2 * rng.random((n, n)), (22, 28, 10), (56, 72, 26), (96, 112, 46))
        rgb = rgb * (1 - green[..., None]) + g * green[..., None]
        rust = np.clip((fog(n, 1254, 6, 3) - .66) * 6, 0, .6)[..., None]
        rgb = rgb * (1 - rust) + np.array((140, 104, 54)) * rust * (.5 + .5 * rng.random((n, n)))[..., None]
    if what == "grk_crack":
        return w.add_cracks(out(rgb)[0], 14), False
    return out(rgb)


def under(what, out, w):
    """The floor of the crack, worn by water, and the top of the rock, which is only dark."""
    n = 128
    h, rng = w.fog(n, 1295, 6, 2), np.random.default_rng(1296)
    if what == "grk_top":
        return out(w.shade(.25 + .5 * (h - .5) + .1 * rng.random((n, n)), (4, 5, 6), (13, 14, 16), (26, 28, 30)))
    light = (np.roll(h, 2, 0) - h) * 5 + (np.roll(h, 1, 1) - h) * 3
    rgb = w.shade(.42 + .5 * (h - .5) + light + .06 * (rng.random((n, n)) - .5), (22, 24, 26), (56, 58, 58), (92, 92, 88), (126, 124, 114))
    for i in range(60):
        k = rng.uniform(1.5, 4)
        stamp(rgb, rng.integers(n), rng.integers(n), k * .7, k, rng.uniform(0, 3), np.array((112, 110, 102)) * rng.uniform(.5, 1))
    return out(rgb)


def bank(what, out, w):
    """Turf over broken stone: the side of every rise."""
    n = 128
    fog, shade = w.fog, w.shade
    rng = np.random.default_rng(1261)
    rgb = shade(fog(n, 1262, 6, 2), (20, 17, 12), (46, 40, 30), (74, 66, 52), (98, 90, 74))
    for i in range(230):
        big = rng.uniform(3, 9)
        stamp(rgb, rng.integers(n), rng.integers(n), big * .7, big, rng.uniform(-.4, .4), np.array((128, 125, 116)) * rng.uniform(.5, 1))
    y = np.mgrid[0:n, 0:n][0]
    k = np.clip((22 + 26 * fog(n, 1263, 5, 3) - y) / 9, 0, 1)[..., None]
    turf = shade(fog(n, 1264, 6, 5) + .2 * rng.random((n, n)), (22, 28, 10), (54, 70, 26), (88, 106, 42))
    return out(rgb * (1 - k) + turf * k)


def priory(what, out, w):
    fog, shade = w.fog, w.shade
    n = 128
    rng = np.random.default_rng(1271)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    h = fog(n, 1272, 6, 2)
    if what in ("pri_wall", "pri_wall2"):         # coursed, and dressed by people with nothing but time
        rows = 4 if what == "pri_wall" else 6
        rh = n / rows if n % rows == 0 else 128 / rows
        r = np.floor(y / rh).astype(int) % rows
        gap = np.minimum(y % rh, rh - y % rh)
        tone = np.zeros((n, n))
        for i in range(rows):
            cuts = np.sort((np.array((0, 41, 79)) if what == "pri_wall" else np.array((0, 24, 55, 88))) + 17 * i + rng.integers(-4, 5, 3 if what == "pri_wall" else 4)) % n
            on = r == i
            d = np.full((n, n), 99.0); who = np.zeros((n, n), int); best = np.full((n, n), 999.0)
            for j, c in enumerate(cuts):
                q = (x - c) % n
                d = np.minimum(d, np.minimum(q, n - q))
                who = np.where(q < best, j, who); best = np.minimum(best, q)
            gap[on] = np.minimum(gap, d)[on]
            tone[on] = rng.random(8)[who][on]
        rgb = shade(.42 + .24 * tone + .4 * (h - .45) + (np.roll(h, 1, 0) - h) * 2.4 + .05 * (rng.random((n, n)) - .5), (50, 46, 40), (98, 91, 78), (140, 131, 113), (176, 166, 146))
        rgb *= (.42 + .58 * np.clip((gap - .3) / 1.8, 0, 1))[..., None]
        damp = np.clip((fog(n, 1273, 4, 1) - .5) * 3, 0, .5)[..., None]
        return out(rgb * (1 - damp) + rgb * np.array((.6, .68, .5)) * damp)
    if what == "pri_floor":                       # flags, dished by three hundred years of the same walk
        row = np.floor(y / 32).astype(int)
        xx = (x + 23 * (row % 4)) % n
        col = np.floor(xx / 42.67).astype(int)
        gap = np.minimum(np.minimum(y % 32, 32 - y % 32), np.minimum(xx % 42.67, 42.67 - xx % 42.67))
        tone = rng.random((4, 4))[row % 4, col % 4]
        rgb = shade(.34 + .26 * tone + .5 * (h - .45), (40, 37, 33), (82, 76, 67), (118, 110, 97), (150, 141, 124))
        rgb *= (.4 + .6 * np.clip(gap / 2, 0, 1))[..., None]
        return out(rgb)
    if what == "pri_roof":                        # stone slates, and what grows on them
        rh = 16
        r = np.floor(y / rh).astype(int)
        xx = (x + 11 * (r % 2) + 3 * (r % 3)) % n
        c = np.floor(xx / 21.34).astype(int)
        gap = np.minimum(xx % 21.34, 21.34 - xx % 21.34)
        tone = rng.random((8, 6))[r % 8, c % 6]
        rgb = shade(.28 + .3 * tone + .5 * (h - .45) + .2 * (y % rh) / rh, (24, 24, 24), (58, 57, 54), (92, 89, 82), (124, 119, 108))
        rgb *= (.35 + .65 * np.clip((y % rh) / 3, 0, 1))[..., None] * (.5 + .5 * np.clip(gap / 1.5, 0, 1))[..., None]
        moss = np.clip((fog(n, 1274, 6, 2) - .54) * 6, 0, .8)[..., None]
        return out(rgb * (1 - moss) + np.array((78, 88, 38)) * (.6 + .5 * rng.random((n, n)))[..., None] * moss)
    if what == "pri_glass":                       # they put colours in the windows, and no pictures
        cx, cy = np.floor(x / 16).astype(int), np.floor(y / 16).astype(int)
        lead = np.minimum(np.minimum(x % 16, 15 - x % 16), np.minimum(y % 16, 15 - y % 16)) < 1
        pick = rng.integers(0, 6, (8, 8))[cy, cx]
        cols = np.array(((226, 176, 78), (190, 82, 44), (82, 128, 176), (214, 204, 164), (92, 146, 92), (150, 60, 78)), float)
        rgb = cols[pick] * (.72 + .5 * (h - .3))[..., None]
        rgb[lead] = (12, 11, 12)
        return out(rgb), True
    if what == "pri_cloth":                       # undyed
        weave = .12 * np.sin(x * math.pi) * np.sin(y * math.pi)
        return out(shade(.5 + .5 * (h - .5) + weave, (52, 44, 34), (92, 81, 64), (128, 115, 92), (152, 138, 112)))


def rope(what, out, w):
    n = 64
    y, x = np.mgrid[0:n, 0:n].astype(float)
    lay = .5 + .5 * np.sin((x + y) * math.tau * 4 / n)
    return out(w.shade(.15 + .7 * lay + .2 * (w.fog(n, 1291, 5, 5) - .5), (40, 30, 18), (92, 74, 46), (142, 120, 82), (184, 164, 122)))


def water(what, out, w):
    n = 128
    fog, shade = w.fog, w.shade
    a, b = fog(n, 1281, 4, 1), fog(n, 1282, 5, 2)
    if what == "water_fall":                      # drawn down: long threads of it, and gaps
        y, x = np.mgrid[0:n, 0:n].astype(float)
        t = fog(n, 1283, 5, 1)
        col = .5 + .5 * np.sin((x + 9 * (a - .5)) * math.tau * 9 / n + 5 * t)
        streak = np.zeros((n, n))
        rng = np.random.default_rng(1284)
        for i in range(260):
            c, r0, l = rng.integers(n), rng.integers(n), rng.integers(20, 90)
            for k in range(l):
                streak[(r0 + k) % n, c] = max(streak[(r0 + k) % n, c], math.sin(k / l * math.pi))
        return out(shade(.24 + .4 * col * b + .55 * streak * (.5 + .5 * a), (48, 78, 88), (96, 132, 140), (162, 190, 194), (232, 240, 240)))
    return out(shade(.65 * a + .35 * b, (10, 30, 34), (22, 58, 60), (44, 92, 90), (104, 150, 144)))


def stone_drawn(what, out, w):
    if what in ("clt_grass", "clt_turf", "clt_meadow"):
        return grass(what, out, w)
    if what in ("clt_gravel", "clt_path"):
        return gravel(what, out, w)
    if what in ("grk_floor", "grk_top"):
        return under(what, out, w)
    if what == "clt_rope":
        return rope(what, out, w)
    if what == "clt_bank":
        return bank(what, out, w)
    if what.startswith("pri_"):
        got = priory(what, out, w)
        return got if not isinstance(got[0], tuple) else (got[0][0], True)
    if what in ("water_fall", "clt_water"):
        return water(what, out, w)
    return rock(what, out, w)
