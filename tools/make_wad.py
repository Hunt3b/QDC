#!/usr/bin/env python3
"""Build maps/qdc.wad, the texture file the maps are compiled with.

The textures come from LibreQuake (BSD licence), so nothing from id's Quake
data ends up in this repository. They are converted to the Quake palette.

Usage:
    python tools/make_wad.py <LibreQuake folder> <output.wad>

You only need this if you change which textures the maps use. The ready-made
maps in qdc/maps already have their textures inside them.
"""
import math
import random
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

# name in the wad -> file inside LibreQuake/texture-wads
# Names starting with * are liquids, +0/+a are the two states of a switch.
TEXTURES = {
    # used everywhere
    "qdc_grate": "lq_medieval/med_rmet_slat.png",
    "qdc_metal": "lq_medieval/med_rmet.png",
    "qdc_blade": "lq_tech/aqpipe13.png",
    "qdc_boom": "lq_health_ammo/boom.png",
    "qdc_boomtop": "lq_health_ammo/boomammotop.png",
    "qdc_urn": "lq_medieval/med_tmpl_trim1.png",
    "qdc_lock_s": "lq_medieval/med_met_key2a.png",
    "qdc_lock_g": "lq_medieval/med_met_key1a.png",
    "qdc_pylon": "lq_metal/met_blu_hrune1.png",
    "+0qdc_sw": "lq_medieval/+0med_but1.png",
    "+aqdc_sw": "lq_medieval/+amed_but1.png",
    "*qdc_gate": "lq_liquidsky/star_tele1_fbr.png",
    "*lava_qdc": "lq_liquidsky/star_lava1_fbr.png",
    "*slime_qdc": "lq_liquidsky/star_slime1.png",
    "*slime_blood": "lq_liquidsky/star_blood1.png",
    "*water_qdc": "lq_liquidsky/star_water1.png",
    "skyqdc": "lq_liquidsky/sky5_blu.png",
    "crate_a": "lq_wood/crate4.png",
    "crate_b": "lq_wood/crate4b.png",
    "crate_c": "lq_wood/may_crate3.png",
    # village
    "vil_grass": "lq_terra/badlawn.png",
    "vil_moss": "lq_terra/mossygrass.png",
    "vil_path": "lq_terra/med_cobstn1_2.png",
    "vil_rock": "lq_terra/med_rock9.png",
    "vil_rock2": "lq_terra/rocks07.png",
    "vil_wall": "lq_medieval/med_tanwall1.png",
    "vil_beam": "lq_wood/med_wood6.png",
    "vil_door": "lq_medieval/med_dr1a.png",
    "vil_roof": "lq_medieval/med_roof4.png",
    "vil_roof2": "lq_medieval/med_roof2.png",
    "vil_glass": "lq_medieval/med_glass1.png",
    "vil_castle": "lq_medieval/med_csl_brk15.png",
    "vil_block": ("drawn", "ashlar"),
    "*vil_marsh": ("drawn", "marsh"),
    "vil_dirt": "lq_terra/med_bigdirt3.png",
    "vil_timber": ("drawn", "timber"),
    "vil_thatch": ("drawn", "thatch"),
    "vil_wheat": ("drawn", "wheat"),
    "vil_soil": ("drawn", "soil"),
    "vil_blight": ("drawn", "blight"),
    "vil_slab": ("drawn", "slab"),
    "vil_banner": ("drawn", "banner"),
    "vil_star": ("drawn", "star"),
    "vil_window": ("drawn", "window"),
    # level 1: the base
    "cav_wall": "lq_terra/med_rock10a.png",
    "cav_floor": "lq_terra/rock1_1.png",
    "cav_crack": ("lq_terra/med_rock10a.png", "cracks"),
    "tec_floor": "lq_tech/floor5_3.png",
    "tec_floor2": "lq_tech/plat_top2.png",
    "tec_wall": "lq_tech/t_blok04.png",
    "tec_wall2": "lq_tech/t_blok06.png",
    "tec_trim": "lq_tech/t_blok01.png",
    "tec_pillar": "lq_tech/t_blok02.png",
    "tec_metal": "lq_tech/aqpanl09.png",
    "tec_door": "lq_tech/fddoor01.png",
    "tec_doorx": "lq_tech/edoor01_1.png",
    "tec_lamp": "lq_tech/spotlight_fbr.png",
    "tec_comp": "lq_tech/comp1_7.png",
    "tec_comp2": "lq_tech/comp1_2.png",
    "tec_crate": "lq_tech/crate1_side.png",
    "tec_cratet": "lq_tech/crate1_top.png",
    "tec_crate2": "lq_tech/crate0_side.png",
    "tec_cratet2": "lq_tech/crate0_top.png",
    "tec_crack": ("lq_tech/t_blok04.png", "cracks"),
    # level 2: the dungeon
    "dun_floor": "lq_medieval/med_csl_flr5_2.png",
    "dun_floor2": "lq_medieval/med_csl_flr4_1.png",
    "dun_wall": "lq_medieval/med_csl_brk15.png",
    "dun_wall2": "lq_medieval/med_csl_brk13.png",
    "dun_trim": "lq_medieval/med_csl_flr1_1.png",
    "dun_pillar": "lq_medieval/med_csl_brk18_t.png",
    "dun_door": "lq_medieval/med_dr3a.png",
    "dun_doorx": "lq_medieval/med_door3.png",
    "dun_books": "lq_props/med_books_wood.png",
    "dun_crack": ("lq_medieval/med_csl_brk15.png", "cracks"),
    # level 3: the flesh temple
    "fle_floor": "lq_medieval/med_block_2a.png",
    "fle_floor2": "lq_flesh/may_flesh2_b.png",
    "fle_wall": "lq_flesh/may_flesh1_b.png",
    "fle_wall2": "lq_flesh/meat-teeth0.png",
    "fle_trim": "lq_flesh/bone2_1.png",
    "fle_pillar": "lq_flesh/bone1_1.png",
    "fle_gut": "lq_flesh/flesh_gut1.png",
    "fle_door": "lq_flesh/flesh_wod1_1.png",
    "fle_doorx": "lq_metal/gig1_skull.png",
    "fle_eye": "lq_flesh/may_eat_eye_fbr.png",
    "fle_crack": ("lq_flesh/may_flesh1_b.png", "cracks"),
    # level 4: the Hollow Star
    "voi_floor": ("drawn", "voi_floor"),
    "voi_floor2": ("drawn", "voi_floor2"),
    "voi_wall": ("drawn", "voi_wall"),
    "voi_wall2": ("drawn", "voi_wall2"),
    "voi_trim": ("drawn", "voi_trim"),
    "voi_pillar": ("drawn", "voi_pillar"),
    "voi_door": ("drawn", "voi_door"),
    "voi_crack": ("drawn", "voi_crack"),
    "*lava_void": ("drawn", "void"),
}


# colours mixed in, and how much of the old colour goes: LibreQuake's gravel is blue
TINT = {"tec_floor": ((0.6, 0.54, 0.47), 0.6), "tec_floor2": ((0.8, 0.78, 0.74), 0.3), "cav_floor": ((1.42, 1.2, 0.98), 0.75), "cav_wall": ((1.12, 1.05, 0.98), 0.35), "cav_crack": ((1.12, 1.05, 0.98), 0.35)}

BRIGHTEN = {"*slime_qdc": 2.3, "*slime_blood": 1.2, "*water_qdc": 1.5, "tec_floor2": 1.5}


def add_cracks(img: Image.Image, seed: int = 5) -> Image.Image:
    """Draw a branching crack over a wall texture, so secrets can be spotted."""
    rng = random.Random(seed)
    img = img.convert("RGB")
    if img.width < 128:
        img = tile2(img)
    d = ImageDraw.Draw(img)
    w, h = img.size

    def branch(x, y, ang, length, width):
        while length > 0:
            nx, ny = x + math.cos(ang) * 7, y + math.sin(ang) * 7
            d.line((x + 1, y + 1, nx + 1, ny + 1), fill=(170, 150, 125), width=1)
            d.line((x, y, nx, ny), fill=(8, 6, 5), width=width)
            if rng.random() < 0.28 and width > 1:
                branch(nx, ny, ang + rng.choice((-1, 1)) * rng.uniform(0.6, 1.2), length * 0.5, width - 1)
            x, y, ang, length = nx, ny, ang + rng.uniform(-0.45, 0.45), length - 7
    for k in range(5):
        branch(w * 0.5, h * 0.5, k * 1.257 + rng.uniform(-0.3, 0.3), h * 0.55, 4)
    return img


def tile2(img: Image.Image) -> Image.Image:
    out = Image.new("RGB", (img.width * 2, img.height * 2))
    for x in (0, img.width):
        for y in (0, img.height):
            out.paste(img, (x, y))
    return out


def load_palette(lq_root: Path) -> np.ndarray:
    pal = (lq_root / "lq1" / "gfx" / "palette.lmp").read_bytes()
    return np.frombuffer(pal, dtype=np.uint8).reshape(256, 3).astype(np.int32)


def quantize(rgb: np.ndarray, pal: np.ndarray, glow: bool = False) -> np.ndarray:
    # The last 32 colours glow in the dark in Quake: only lamps may use them.
    usable = pal if glow else pal[:224]
    flat = rgb.reshape(-1, 3).astype(np.int32)
    out = np.empty(len(flat), dtype=np.uint8)
    step = 4096
    for i in range(0, len(flat), step):
        chunk = flat[i:i + step]
        d = ((chunk[:, None, :] - usable[None, :, :]) ** 2).sum(axis=2)
        out[i:i + step] = d.argmin(axis=1)
    return out.reshape(rgb.shape[:2])


def miptex(name: str, img: Image.Image, pal: np.ndarray, glow: bool = False) -> bytes:
    img = img.convert("RGB")
    w, h = img.size
    levels = []
    for lvl in range(4):
        scaled = img.resize((w >> lvl, h >> lvl), Image.BOX) if lvl else img
        levels.append(quantize(np.asarray(scaled), pal, glow).tobytes())
    header_size = 16 + 4 + 4 + 16
    offsets = []
    pos = header_size
    for data in levels:
        offsets.append(pos)
        pos += len(data)
    out = struct.pack("<16sII4I", name.encode()[:15].ljust(16, b"\0"), w, h, *offsets)
    return out + b"".join(levels)


# ---------------------------------------------------------------------------
# The town's own textures, drawn here from nothing
# ---------------------------------------------------------------------------
def fog(n, seed, octaves=5, wide=1):
    """Cloudy noise from 0 to 1 that tiles."""
    rng = np.random.default_rng(seed)
    out, amp, total = np.zeros((n, n)), 1.0, 0.0
    for o in range(octaves):
        k = 2 ** (o + wide)
        g = rng.random((k, k))
        g = np.pad(g, ((0, 1), (0, 1)), mode="wrap")
        t = np.arange(n) * k / n
        i, f = t.astype(int), t % 1
        f = f * f * (3 - 2 * f)
        a = g[i][:, i] * (1 - f) + g[i][:, i + 1] * f
        b = g[i + 1][:, i] * (1 - f) + g[i + 1][:, i + 1] * f
        out += amp * (a * (1 - f[:, None]) + b * f[:, None])
        total += amp
        amp *= 0.55
    out /= total
    return (out - out.min()) / (out.max() - out.min())


def shade(v, *colours):
    """Turn 0-1 numbers into a run of colours."""
    c = np.array(colours, dtype=float)
    p = np.clip(v, 0, 1) * (len(c) - 1)
    i = np.minimum(p.astype(int), len(c) - 2)
    return c[i] + (c[i + 1] - c[i]) * (p - i)[..., None]


def cells(n, count, seed, wide=1.0):
    """Cracked slabs that tile: distance to the nearest edge, which slab, and how far from its middle."""
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    x += (fog(n, seed + 50, 4, 2) - .5) * 14; y += (fog(n, seed + 51, 4, 2) - .5) * 14
    d = []
    for px, py in rng.random((count, 2)) * n:
        dx, dy = np.abs(x - px) % n, np.abs(y - py) % n
        d.append(np.hypot(np.minimum(dx, n - dx) * wide, np.minimum(dy, n - dy)))
    d = np.array(d)
    near = np.sort(d, axis=0)
    return near[1] - near[0], d.argmin(0), near[0]


def eyeball(rgb, cx, cy, r, look=(0, 0), shut=False, seed=0, pupil=(6, 2, 10), iris=((70, 20, 110), (190, 110, 255))):
    """One eye with lids, drawn into a texture that wraps round."""
    n = rgb.shape[0]
    y, x = np.mgrid[0:n, 0:n]
    dx, dy = (x - cx + n / 2) % n - n / 2, (y - cy + n / 2) % n - n / 2
    lid = np.clip(1 - (dx / (r * 1.55)) ** 2, 0, 1) * r * (.12 if shut else .82)
    ball = (np.abs(dy) < lid) & (np.abs(dx) < r * 1.55)
    rim = (np.abs(dy) < lid + r * .28) & (np.abs(dx) < r * 1.75) & ~ball
    rgb[rim] = rgb[rim] * .3 + np.array((52, 26, 46)) * (.6 + .4 * (dy[rim] < 0))[:, None]
    if shut:
        rgb[ball] = (8, 4, 10)
        return
    white = shade(np.clip(1 - np.hypot(dx, dy) / (r * 1.5), 0, 1), (70, 40, 44), (150, 126, 116), (206, 196, 176))
    rgb[ball] = white[ball]
    ix, iy = dx - look[0], dy - look[1]
    d = np.hypot(ix, iy)
    ring = ball & (d < r * .58)
    rgb[ring] = shade(np.clip(d / (r * .58), 0, 1) * .8 + .2 * np.sin(np.arctan2(iy, ix) * 11), *iris)[ring]
    rgb[ball & (d < r * .26 + r * .16 * (np.abs(iy) > np.abs(ix) * 1.6))] = pupil
    rgb[ball & (np.hypot(ix + r * .2, iy + r * .22) < r * .1)] = (236, 230, 240)


def drawn(what):
    rng = np.random.default_rng(11)
    out = lambda rgb, glow=False: (Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), glow)
    if what in ("voi_floor", "voi_floor2"):       # slabs with nothing under them but stars
        n = 128
        gap, slab, _ = cells(n, 13 if what == "voi_floor" else 7, 71 if what == "voi_floor" else 75)
        tone = np.random.default_rng(72).random(20)[slab]
        rgb = shade(.25 + .35 * tone + .5 * (fog(n, 73, 6, 2) - .4), (16, 14, 24), (44, 40, 58), (82, 74, 98), (118, 108, 128))
        rgb *= (.45 + .55 * np.clip((gap - 3) / 5, 0, 1))[..., None]
        if what == "voi_floor2":                  # carved with rings that don't quite close
            y, x = np.mgrid[0:n, 0:n] - 63.5
            a, r = np.arctan2(y, x), np.hypot(x, y)
            for k in range(4):
                cut = (np.abs(r - 13 - k * 13 - 3 * np.sin(a * (k + 2))) < 1.5) & (np.sin(a + k * 1.7) < .9)
                rgb[cut] *= .3
                rgb[np.roll(cut, 1, 0) & ~cut] *= 1.35
        rgb[gap < 3] = (6, 4, 12)
        for _ in range(26):
            a, b = rng.integers(0, n, 2)
            if gap[a, b] < 2:
                rgb[a, b] = (190, 180, 230)
        return out(rgb)
    if what in ("voi_wall", "voi_wall2", "voi_pillar", "voi_crack"):
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        wob = (fog(n, 81, 4, 1) - .5) * 22
        cords = 4 if what == "voi_pillar" else 6
        u = ((x + wob + (y * .5 if what == "voi_pillar" else 0)) * cords / n) % 1          # cords, side by side, running upward
        v = np.sin(u * math.pi) ** .7
        rgb = shade(.12 + .62 * v + .4 * (fog(n, 82, 6, 2) - .5) + .07 * np.sin(y * math.tau / 8 + 5 * wob / 22), (8, 6, 14), (38, 28, 52), (78, 56, 88), (128, 98, 128))
        rgb[u < .06] = (5, 3, 9)
        if what == "voi_wall2":
            for i, (cx, cy, r) in enumerate(((30, 34, 13), (84, 22, 8), (100, 66, 15), (54, 76, 7), (22, 98, 10), (72, 106, 12), (118, 112, 6), (62, 48, 6), (6, 62, 7))):
                eyeball(rgb, cx, cy, r, ((i * 7 % 5 - 2) * r * .13, r * .14), shut=i in (3, 6))
        elif what == "voi_wall":
            for cx, cy, r in ((40, 88, 9), (98, 38, 7)):
                eyeball(rgb, cx, cy, r, shut=True)
        img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))
        return (add_cracks(img, 9) if what == "voi_crack" else img), False
    if what == "voi_trim":                        # teeth, or keys
        n = 64
        y, x = np.mgrid[0:n, 0:n]
        k = (x % 16) / 16
        rgb = shade(.2 + .7 * np.sin(k * math.pi) ** .6 * (.6 + .4 * fog(n, 85, 4, 1)) - .25 * ((y % 32) / 32), (20, 14, 26), (84, 70, 86), (156, 142, 142), (200, 190, 180))
        rgb[(y % 32) < 3] = (10, 6, 14)
        rgb[(x % 16) < 1] = (10, 6, 14)
        return out(rgb)
    if what == "voi_door":
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        rgb = shade(.3 + .4 * (fog(n, 87, 6, 2) - .3), (10, 8, 16), (40, 34, 54), (78, 68, 96))
        rgb[(np.abs(x - 63.5) > 57) | (np.abs(y - 63.5) > 57)] *= .55
        turned = np.transpose(rgb, (1, 0, 2)).copy()          # an eye that opens sideways, as a door does
        eyeball(turned, 64, 64, 30, iris=((120, 30, 20), (255, 150, 60)))
        rgb = np.transpose(turned, (1, 0, 2))
        rgb[:, 63:65] *= .3
        return out(rgb)
    if what == "void":                            # the hazard: a sky, underfoot
        n = 128
        a = fog(n, 91, 5, 1); b = fog(n, 92, 5, 1)
        rgb = shade(np.clip(a * 1.7 - .72, 0, 1), (1, 1, 5), (18, 7, 38), (64, 20, 92), (150, 74, 160))
        rgb += shade(np.clip(b * 1.8 - 1.12, 0, 1), (0, 0, 0), (6, 26, 58), (30, 84, 130))
        for i in range(70):
            p, q = rng.integers(0, n, 2)
            rgb[p, q] = np.array((235, 225, 255) if i % 3 else (150, 175, 255)) * rng.uniform(.35, 1)
            if i % 14 == 0:
                rgb[(p + 1) % n, q] = rgb[(p - 1) % n, q] = rgb[p, (q + 1) % n] = rgb[p, (q - 1) % n] = (120, 105, 165)
        return out(rgb)
    if what == "timber":            # plaster between dark oak beams
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        rgb = shade(fog(n, 1) * 0.7 + 0.15 * rng.random((n, n)), (88, 74, 54), (146, 126, 94), (184, 164, 126))
        grain = fog(n, 2, 6, 3) * 0.6 + 0.4 * rng.random((n, n))
        oak = shade(grain, (24, 15, 9), (52, 33, 19), (78, 51, 30))
        beam = (x < 9) | (x > 118) | (np.abs(x - 64) < 6) | (y < 10) | (y > 117) | (np.abs(y - 64) < 5)
        beam |= (np.abs((x - 64) - (y - 64)) < 6) & (y > 64) & (x > 64)
        beam |= (np.abs((64 - x) - (y - 64)) < 6) & (y > 64) & (x < 64)
        edge = beam & ~(np.roll(beam, 1, 0) & np.roll(beam, 1, 1))
        under = ~beam & (np.roll(beam, 2, 0) | np.roll(beam, 2, 1))
        rgb[under] *= 0.55
        rgb[beam] = oak[beam]
        rgb[edge] *= 1.5
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), False
    if what == "thatch":
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        straw = np.zeros((n, n))
        for i in range(2600):
            a, b, l, v = rng.integers(n), rng.integers(n), rng.integers(8, 20), rng.random()
            for k in range(l):
                straw[(b + k) % n, (a + k // 7 * (1 if i % 2 else -1)) % n] = v
        row = (y % 32) / 32
        rgb = shade(straw * 0.6 + row * 0.35, (40, 28, 12), (92, 68, 30), (140, 108, 52), (172, 140, 78))
        rgb *= (0.55 + 0.45 * np.clip(row * 5, 0, 1))[..., None]
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), False
    if what == "ashlar":            # dressed grey stone
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        row = y // 32
        xx = (x + 32 * (row % 2)) % n
        block = row * 2 + xx // 64
        tone = np.array([.42, .55, .6, .47, .52, .4, .46, .58])[block]
        rgb = shade(tone + 0.4 * (fog(n, 31, 6, 2) - 0.5) + 0.12 * (rng.random((n, n)) - .5), (30, 32, 36), (74, 76, 80), (118, 118, 116), (156, 154, 146))
        u, v = xx % 64, y % 32
        rgb[(u < 2) | (v < 2)] *= 0.35
        rgb[(u == 2) | (v == 2)] *= 1.35
        rgb[(u > 61) | (v > 29)] *= 0.7
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), False
    if what == "marsh":
        n = 64
        f, g = fog(n, 41, 4, 2), fog(n, 43, 4, 2)
        rgb = shade(f, (8, 20, 24), (18, 44, 46), (34, 72, 66))
        rgb[np.abs(g - .5) < .03] = (96, 140, 128)
        rgb[(g > .8)] = (52, 78, 30)
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), False
    if what == "wheat":
        n = 64
        v = np.zeros((n, n))
        for i in range(260):
            a, l, s, c = rng.integers(n), rng.integers(30, 62), rng.uniform(-.12, .12), rng.uniform(.3, .75)
            for k in range(l):
                v[n - 1 - k, int(a + k * s) % n] = c + (0.35 if k > l - 12 else 0) * rng.random()
        rgb = shade(v, (26, 20, 8), (84, 62, 22), (150, 116, 44), (206, 172, 88))
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), False
    if what == "soil":
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        v = 0.5 + 0.38 * np.sin((x + 5 * np.sin(y * math.tau / 64)) * math.tau / 16) + 0.4 * (fog(n, 5, 6, 3) - 0.5)
        return Image.fromarray(np.clip(shade(v, (22, 14, 8), (54, 36, 20), (88, 62, 38)), 0, 255).astype(np.uint8)), False
    if what == "blight":            # ground that something has got into
        n = 256
        f, g, h = fog(n, 7, 6, 2), fog(n, 9, 4, 1), fog(n, 10, 3, 1)
        rgb = shade(f * 0.8 + rng.random((n, n)) * 0.2, (8, 6, 9), (24, 15, 22), (44, 28, 36), (58, 42, 44))
        d = np.abs(g - 0.5)
        open_ = np.clip((h - 0.42) * 4, 0, 1)       # the veins only surface here and there
        near = d < 0.022 * open_ + 0.006
        rgb[near] = shade(f, (34, 9, 22), (82, 22, 38))[near]
        rgb[d < 0.009 * open_] = (235, 95, 25)
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), True
    if what == "star":              # what falls from the sky
        n = 64
        f, g = fog(n, 21, 5, 2), fog(n, 23, 4, 2)
        rgb = shade(f, (12, 10, 20), (40, 34, 60), (84, 74, 110))
        rgb[np.abs(g - 0.5) < 0.05] = (255, 190, 70)
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), True
    if what == "slab":
        n = 64
        y, x = np.mgrid[0:n, 0:n]
        rgb = shade(fog(n, 13) * 0.8 + 0.2 * rng.random((n, n)), (50, 52, 50), (98, 100, 94), (138, 140, 130))
        cross = ((np.abs(x - 32) < 4) & (y > 8) & (y < 50)) | ((np.abs(y - 20) < 4) & (np.abs(x - 32) < 14))
        rgb[cross] *= 0.4
        rgb[np.roll(cross, 1, 0) & ~cross] *= 1.4
        moss = fog(n, 15) > 0.7
        rgb[moss] = rgb[moss] * 0.5 + np.array((30, 46, 14)) * 0.7
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), False
    if what == "banner":
        n = 64
        y, x = np.mgrid[0:n, 0:n]
        fold = 0.75 + 0.25 * np.sin(x * math.tau / 16)
        rgb = shade(fog(n, 17) * 0.4 + 0.4, (70, 6, 8), (130, 16, 16), (170, 34, 24)) * fold[..., None]
        d = np.hypot(x - 32, y - 28)
        gold = (np.abs(d - 13) < 2) | ((d < 13) & (np.abs(np.sin(np.arctan2(y - 28, x - 32) * 4)) < 0.25)) | (x < 4) | (x > 59) | (y > 58)
        rgb[gold] = (shade(fog(n, 19), (120, 84, 20), (214, 168, 60)) * fold[..., None])[gold]
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), False
    # a lit window with small panes
    n = 32
    y, x = np.mgrid[0:n, 0:n]
    d = np.hypot(x - 16, y - 20) / 20
    rgb = shade(1 - d, (150, 60, 8), (240, 140, 30), (255, 220, 120))
    lead = ((x + y) % 8 == 0) | ((x - y) % 8 == 0)
    rgb[lead] = (30, 20, 10)
    rgb[(x < 3) | (x > 28) | (y < 3) | (y > 28)] = (50, 32, 18)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), True


CEILINGS = ("cav_wall", "dun_wall2", "fle_wall", "voi_wall")


def tinted(img, colour, grey):
    a = np.asarray(img).astype(float)
    a += (a.mean(axis=2, keepdims=True) - a) * grey
    return Image.fromarray(np.clip(a * colour, 0, 255).astype(np.uint8))


def main():
    lq_root = Path(sys.argv[1])
    out_path = Path(sys.argv[2])
    pal = load_palette(lq_root)
    lumps = [("skip", miptex("skip", Image.new("RGB", (16, 16)), pal)),
             ("qdc_black", miptex("qdc_black", Image.new("RGB", (16, 16)), pal))]
    for name, rel in TEXTURES.items():
        if rel[0] == "drawn":
            img, glow = drawn(rel[1])
            lumps.append((name, miptex(name, img, pal, glow=glow)))
            continue
        crack = isinstance(rel, tuple)
        img = Image.open(lq_root / "texture-wads" / (rel[0] if crack else rel)).convert("RGB")
        if name in TINT:
            img = tinted(img, *TINT[name])
        if crack:
            img = add_cracks(img)
        if name in BRIGHTEN:       # liquids aren't lit, so dark ones look black
            img = img.point(lambda v, k=BRIGHTEN[name]: min(255, int(v * k)))
        lumps.append((name, miptex(name, img, pal, glow="_fbr" in str(rel))))

    body = b""
    directory = b""
    offset = 12
    for name, data in lumps:
        directory += struct.pack("<IIIBBH16s", offset, len(data), len(data), 0x44, 0, 0,
                                 name.encode().ljust(16, b"\0"))
        body += data
        offset += len(data)
    header = struct.pack("<4sII", b"WAD2", len(lumps), offset)
    out_path.write_bytes(header + body + directory)

    # The ceilings of the four levels, drawn by src/csqc/ceiling.qc. (The maps
    # have none, so that you can look into them from above.)
    for i, name in enumerate(CEILINGS, 1):
        rel = TEXTURES[name]
        img = drawn(rel[1])[0] if rel[0] == "drawn" else Image.open(lq_root / "texture-wads" / rel).convert("RGB")
        img.save(Path(__file__).parent.parent / f"qdc/gfx/qdc/ceil{i}.tga")
    print(f"wrote {out_path} with {len(lumps)} textures")


if __name__ == "__main__":
    main()
