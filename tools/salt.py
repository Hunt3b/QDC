"""Textures of the Pans and of the mine, drawn here from nothing (see make_wad.py)."""
import math

import numpy as np


def pans(what, out, w):
    fog, shade, cells = w.fog, w.shade, w.cells
    n = 256
    rng = np.random.default_rng(811)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    if what in ("sal_crust", "sal_wet", "sal_path"):          # dried into plates, and the plates have pushed each other up
        gap, slab, _ = cells(n, 17, 812)
        tone = np.random.default_rng(813).random(40)[slab]
        h = fog(n, 814, 6, 2)
        light = (np.roll(h, 2, 0) - h) * 3 + (np.roll(h, 2, 1) - h) * 1.6
        ridge = np.clip(1 - np.abs(gap - 3) / 3.4, 0, 1)
        rgb = shade(.36 + .16 * tone + .3 * (h - .4) + light + .05 * (rng.random((n, n)) - .5), (52, 46, 44), (88, 80, 75), (124, 115, 108), (164, 156, 148))
        rgb += (ridge * 44 * (.6 + .8 * fog(n, 815, 6, 3)))[..., None] * np.array((1, .98, .95))
        rgb *= (.55 + .45 * np.clip(gap / 1.6, 0, 1))[..., None]
        rosy = np.clip((fog(n, 816, 5, 1) - .5) * 3, 0, .5)[..., None]
        rgb = (rgb * (1 - rosy) + rgb * np.array((1.06, .84, .82)) * rosy) * np.array((.66, .73, .8))        # (the hero's torch is orange, and salt shows it)
        if what == "sal_wet":                                 # the brine is just under it
            k = np.clip((fog(n, 817, 5, 1) - .36) * 4, 0, .9)[..., None]
            shine = np.clip((np.roll(h, 2, 0) - h) * 16, 0, 1) * 60
            rgb = rgb * (1 - k) + rgb * np.array((.62, .3, .3)) * k + shine[..., None] * np.array((1, .7, .68)) * k
        if what == "sal_path":                                # sledges and feet
            rgb = rgb * .74 + np.array((6, 3, 0))
            for c in (86, 170):
                rgb *= (1 - .3 * np.exp(-((x - c - 5 * np.sin(y * math.tau / n)) / 5) ** 2))[..., None]
            mud = np.clip((fog(n, 818, 6, 2) - .5) * 4, 0, .6)[..., None]
            rgb = rgb * (1 - mud) + shade(fog(n, 819, 6, 3), (36, 30, 27), (70, 60, 54), (102, 92, 84)) * mud
        return out(rgb)
    if what in ("sal_bank", "sal_rock"):                      # the old shore: beds of clay, and a white line for every summer
        h = fog(n, 821, 6, 2)
        z = y + 10 * (fog(n, 822, 4, 1) - .5) + 3 * np.sin(x * math.tau * 3 / n)
        bed = np.random.default_rng(823).random(40)[(z // 13).astype(int) % 20]
        rgb = shade(.12 + .45 * bed + .5 * (h - .35) + (np.roll(h, 2, 0) - h) * 5, (26, 20, 17), (62, 49, 41), (102, 84, 70), (144, 124, 106))
        line = (np.exp(-(((z % 26) - 13) / 2.0) ** 2) * np.clip((fog(n, 824, 5, 2) - .3) * 4, 0, 1))[..., None] * .8
        rgb = rgb * (1 - line) + np.array((178, 168, 158)) * line
        if what == "sal_rock":
            gap, _, _ = cells(n, 22, 825, .7)
            rgb *= (.35 + .65 * np.clip(gap / 5, 0, 1))[..., None]
        return out(rgb)
    n = 128
    y, x = np.mgrid[0:n, 0:n].astype(float)
    if what in ("sal_wall", "sal_crack"):                     # sawn out in blocks, and wept over since
        row = y // 32
        bx, by = (x + 32 * (row % 2)) % 64, y % 32
        edge = np.minimum(np.minimum(bx, 64 - bx), np.minimum(by, 32 - by))
        tone = np.random.default_rng(831).random(16)[(row * 2 + (x + 32 * (row % 2)) // 64 % 2).astype(int) % 16]
        h = fog(n, 832, 6, 2)
        rgb = shade(.25 + .25 * tone + .5 * (h - .35) + (np.roll(h, 1, 0) - h) * 3, (54, 42, 42), (98, 80, 78), (142, 122, 116), (190, 176, 168))
        rgb *= (.4 + .6 * np.clip(edge / 3, 0, 1))[..., None]
        run = (np.clip((fog(n, 833, 5, 1) - .52) * 5, 0, .8) * (.5 + .5 * np.sin(x * math.tau * 11 / n + 4 * fog(n, 834, 3, 1))))[..., None]
        rgb = rgb * (1 - run) + np.array((186, 178, 172)) * run
        if what == "sal_crack":
            return w.add_cracks(out(rgb)[0], 14), False
        return out(rgb)
    if what == "sal_wall2":                                   # as it grew
        gap, slab, _ = cells(n, 30, 841, .4)
        tone = np.random.default_rng(842).random(40)[slab]
        rgb = shade(.1 + .7 * tone + .4 * (fog(n, 843, 6, 2) - .4), (60, 40, 42), (112, 84, 84), (160, 134, 130), (208, 194, 188))
        return out(rgb * (.5 + .5 * np.clip(gap / 2, 0, 1))[..., None])
    if what == "sal_brine":
        return out(shade(.65 * fog(64, 851, 4, 1) + .35 * fog(64, 852, 5, 2), (44, 12, 16), (92, 30, 34), (142, 62, 62), (204, 142, 134)))


def mine(what, out, w):
    fog, shade, cells = w.fog, w.shade, w.cells
    n = 128
    rng = np.random.default_rng(861)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    if what in ("min_wall", "min_crack"):                     # hacked out by hand: every stroke of the pick is still there
        gap, slab, _ = cells(n, 20, 862, .7)
        tone = np.random.default_rng(863).random(40)[slab]
        h = fog(n, 864, 6, 2)
        rgb = shade(.14 + .32 * tone + .55 * (h - .35) + (np.roll(h, 1, 0) - h) * 4, (15, 12, 13), (42, 35, 34), (76, 64, 58), (116, 100, 88))
        for _ in range(150):
            a, b, l = rng.integers(n), rng.integers(n), rng.integers(5, 12)
            for k in range(l):
                rgb[(a + k) % n, (b + k // 3) % n] *= .45
                rgb[(a + k) % n, (b + k // 3 + 1) % n] *= 1.35
        ore = (np.exp(-((y - 64 - 22 * np.sin(x * math.tau / n) - 26 * (fog(n, 865, 5, 1) - .5)) / 3.4) ** 2) * (fog(n, 866, 6, 3) > .47))[..., None] * .85
        rgb = rgb * (1 - ore) + np.array((168, 118, 42)) * ore
        for a, b in rng.integers(0, n, (26, 2)):
            rgb[a, b] = (230, 190, 110)
        rgb *= (.42 + .58 * np.clip(gap / 4, 0, 1))[..., None]
        if what == "min_crack":
            return w.add_cracks(out(rgb)[0], 16), False
        return out(rgb)
    if what == "min_wall2":                                   # shored up, where somebody was made to
        px = x % 21.34
        g, g2 = fog(n, 871, 6, 2), fog(n, 873, 6, 2)
        rgb = shade(.2 + .22 * np.random.default_rng(872).random(8)[(x // 21.34).astype(int)] + .4 * (g - .3) + .1 * np.sin((x + 5 * g) * 2.4), (16, 11, 8), (46, 32, 21), (80, 58, 38), (114, 88, 60))
        rgb[px < 2] *= .25
        beam = (y > 50) & (y < 72)
        rgb[beam] = shade(.35 + .4 * (g2 - .3) + .1 * np.sin((y + 4 * g2) * 1.9), (20, 14, 9), (58, 40, 26), (96, 70, 45), (130, 100, 68))[beam]
        rgb[(np.abs(y - 50) < 1.5) | (np.abs(y - 73) < 2)] *= .35
        d = np.hypot(px - 10.6, y - 61)
        rgb[d < 2.6] = (112, 88, 60)
        rgb[d < 1.6] = (40, 28, 20)
        return out(rgb)
    if what == "min_floor":                                   # spoil
        n = 256
        gap, slab, _ = cells(n, 260, 881)
        tone = np.random.default_rng(882).random(400)[slab]
        rgb = shade(.1 + .35 * tone + .5 * (fog(n, 883, 6, 2) - .35), (13, 11, 11), (38, 33, 31), (66, 57, 51), (98, 86, 76))
        rgb *= (.45 + .55 * np.clip(gap / 2.4, 0, 1))[..., None]
        for a, b in rng.integers(0, n, (60, 2)):
            rgb[a, b] = (206, 160, 74)
            rgb[a, (b + 1) % n] = (120, 88, 38)
        return out(rgb)
    if what == "min_floor2":                                  # rails, and planks between
        g = fog(n, 891, 6, 2)
        rgb = np.array(mine("min_floor", out, w)[0].resize((n, n))).astype(float)
        board = y % 32 < 20
        rgb[board] = shade(.3 + .4 * (g - .3) + .1 * np.sin((y + 4 * g) * 1.7), (20, 14, 9), (52, 37, 24), (86, 63, 41), (116, 90, 61))[board]
        rgb[np.abs(y % 32 - 20) < 1.4] *= .4
        for c in (32, 96):
            d = np.abs(x - c)
            rgb[d < 7] *= .55
            rgb[d < 4] = shade(.6 - d / 9 + .3 * (fog(n, 892, 5, 2) - .5), (24, 20, 18), (70, 60, 54), (124, 112, 102), (176, 166, 154))[d < 4]
        return out(rgb)
    if what == "min_trim":                                    # iron, bolted
        rgb = shade(.3 + .5 * (fog(n, 895, 6, 2) - .3), (18, 14, 12), (52, 40, 32), (88, 68, 52), (126, 102, 80))
        u, v = x % 64, y % 64
        e = np.minimum(np.minimum(u, 64 - u), np.minimum(v, 64 - v))
        rgb[e < 2] *= .35
        rgb[(e > 3) & (e < 5)] *= 1.3
        for cx in (10, 54):
            for cy in (10, 54):
                d = np.hypot(u - cx, v - cy)
                rgb[d < 4] = (150, 126, 98)
                rgb[(d < 5) & (d >= 4)] *= .4
        return out(rgb)


def salt_drawn(what, out, w):
    return (mine if what[:4] == "min_" else pans)(what, out, w)
