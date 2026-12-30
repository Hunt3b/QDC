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

from cold import cold_drawn
from stone import stone_drawn
from salt import salt_drawn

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
    **{f"*marsh_run_{d}": ("drawn", "marsh") for d in "nesw"},          # water that runs: north, east, south, west (scripts/qdc_water.shader)
    **{f"*water_run_{d}": ("drawn", "marsh") for d in "nesw"},
    "*tit_water": ("drawn", "marsh"),        # the title screen's: a mirror, with a shader of its own (scripts/qdc_title.shader)
    "vil_dirt": "lq_terra/med_bigdirt3.png",
    "vil_timber": ("drawn", "timber"),
    "vil_thatch": ("drawn", "thatch"),
    "vil_wheat": ("drawn", "wheat"),
    "vil_soil": ("drawn", "soil"),
    "vil_blight": ("drawn", "blight"),
    "vil_slab": ("drawn", "slab"),
    "vil_banner": ("drawn", "banner"),
    "vil_star": ("drawn", "star"),
    "vil_slag": ("drawn", "slag"),
    "vil_scar": ("drawn", "scar"),
    "vil_crop": ("drawn", "fieldrock"),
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
    "*slime_deep": ("drawn", "deep"),
    "*lava_coal": ("drawn", "coal"),
    # the Tithewood
    "wod_floor": ("drawn", "wod_floor"),
    "far_sand": ("drawn", "far_sand"),
    "far_sand2": ("drawn", "far_sand2"),
    "far_mud": ("drawn", "far_mud"),
    "far_rock": ("drawn", "far_rock"),
    "far_rock2": ("drawn", "far_rock2"),
    "wod_floor2": ("drawn", "wod_floor2"),
    "wod_mud": ("drawn", "wod_mud"),
    "wod_ash": ("drawn", "wod_ash"),
    "wod_bank": ("drawn", "wod_bank"),
    "wod_rock": ("drawn", "wod_rock"),
    # its caves: the barrow, the drowned chapel and the charcoal pits
    "bar_wall": ("drawn", "bar_wall"),
    "bar_wall2": ("drawn", "bar_wall2"),
    "bar_floor": ("drawn", "bar_floor"),
    "bar_crack": ("drawn", "bar_crack"),
    "gro_wall": ("drawn", "gro_wall"),
    "gro_wall2": ("drawn", "gro_wall2"),
    "gro_floor": ("drawn", "gro_floor"),
    "gro_crack": ("drawn", "gro_crack"),
    "pit_wall": ("drawn", "pit_wall"),
    "pit_wall2": ("drawn", "pit_wall2"),
    "pit_floor": ("drawn", "pit_floor"),
    "pit_crack": ("drawn", "pit_crack"),
    # Marrowby
    "mar_board": ("drawn", "mar_board"),
    "mar_plank": ("drawn", "mar_plank"),
    "mar_shingle": ("drawn", "mar_shingle"),
    # high ground
    "fel_heath": ("drawn", "fel_heath"),
    "fel_grass": ("drawn", "fel_grass"),
    "fel_peat": ("drawn", "fel_peat"),
    "fel_bank": ("drawn", "fel_bank"),
    "fel_rock": ("drawn", "fel_rock"),
    "pst_wall": "lq_tech/aqsect14.png",
    "pst_wall2": "lq_tech/t_blok09.png",
    "pst_floor": "lq_tech/aqconc03.png",
    "pst_floor2": "lq_tech/aqmetl30.png",
    "pst_trim": "lq_tech/t_blok05.png",
    "pst_crack": ("lq_tech/aqsect14.png", "cracks"),
    "mew_wall": ("drawn", "mew_wall"),
    "mew_wall2": "lq_medieval/med_ebrick17.png",
    "mew_floor": ("drawn", "mew_floor"),
    "mew_floor2": ("drawn", "mew_floor2"),
    "mew_crack": ("drawn", "mew_crack"),
    # the far north, and the ice under it (cold.py)
    "rim_snow": ("drawn", "rim_snow"),
    "rim_snow2": ("drawn", "rim_snow2"),
    "rim_path": ("drawn", "rim_path"),
    "rim_red": ("drawn", "rim_red"),
    "rim_rock": ("drawn", "rim_rock"),
    "rim_log": ("drawn", "rim_log"),
    "rim_roof": ("drawn", "rim_roof"),
    "rim_carve": ("drawn", "rim_carve"),
    "ice_floor": ("drawn", "ice_floor"),
    "ice_floor2": ("drawn", "ice_floor2"),
    "ice_wall": ("drawn", "ice_wall"),
    "ice_red": ("drawn", "ice_red"),
    "ice_wall2": ("drawn", "ice_wall2"),
    "ice_crack": ("drawn", "ice_crack"),
    "*slime_melt": ("drawn", "ice_melt"),
    # the burnt country, and what stands over it
    "ash_floor": ("drawn", "ash_floor"),
    "ash_field": ("drawn", "ash_field"),
    "ash_road": ("drawn", "ash_road"),
    "ash_grass": ("drawn", "ash_grass"),
    "ash_glass": ("drawn", "ash_glass"),
    # where the sea was, and the mine (salt.py)
    "sal_crust": ("drawn", "sal_crust"),
    "sal_wet": ("drawn", "sal_wet"),
    "sal_path": ("drawn", "sal_path"),
    "sal_bank": ("drawn", "sal_bank"),
    "sal_rock": ("drawn", "sal_rock"),
    "sal_wall": ("drawn", "sal_wall"),
    "sal_wall2": ("drawn", "sal_wall2"),
    "sal_crack": ("drawn", "sal_crack"),
    "*slime_brine": ("drawn", "sal_brine"),
    # the Clints (tools/stone.py), the Priory, and the cave
    "clt_grass": ("drawn", "clt_grass"),
    "clt_turf": ("drawn", "clt_turf"),
    "clt_meadow": ("drawn", "clt_meadow"),
    "clt_gravel": ("drawn", "clt_gravel"),
    "clt_path": ("drawn", "clt_path"),
    "clt_slab": ("drawn", "clt_slab"),
    "clt_rock": ("drawn", "clt_rock"),
    "clt_bank": ("drawn", "clt_bank"),
    "clt_rope": ("drawn", "clt_rope"),
    "grk_floor": ("drawn", "grk_floor"),
    "grk_top": ("drawn", "grk_top"),
    "grk_wall": ("drawn", "grk_wall"),
    "grk_wall2": ("drawn", "grk_wall2"),
    "grk_crack": ("drawn", "grk_crack"),
    "pri_wall": ("drawn", "pri_wall"),
    "pri_wall2": ("drawn", "pri_wall2"),
    "pri_floor": ("drawn", "pri_floor"),
    "pri_roof": ("drawn", "pri_roof"),
    "pri_glass": ("drawn", "pri_glass"),
    "pri_cloth": ("drawn", "pri_cloth"),
    "water_fall": ("drawn", "water_fall"),
    "lava_fall": ("drawn", "water_fall"),              # (the shader does the rest)
    "blood_fall": ("drawn", "water_fall"), "void_fall": ("drawn", "water_fall"),
    "slime_fall": ("drawn", "water_fall"), "brine_fall": ("drawn", "water_fall"), "melt_fall": ("drawn", "water_fall"),
    "*water_clints": ("drawn", "clt_water"),
    "min_wall": ("drawn", "min_wall"),
    "min_wall2": ("drawn", "min_wall2"),
    "min_crack": ("drawn", "min_crack"),
    "min_floor": ("drawn", "min_floor"),
    "min_floor2": ("drawn", "min_floor2"),
    "min_trim": ("drawn", "min_trim"),
    "kep_carpet": ("drawn", "kep_carpet"),
    "*lava_oil": ("drawn", "kep_oil"),
    "kep_wall": "lq_medieval/med_csl_brk8_1c.png",
    "kep_wall2": "lq_medieval/med_csl_brk9_1.png",
    "kep_floor": "lq_medieval/med_csl_flr4_4.png",
    "kep_floor2": "lq_medieval/med_csl_flr4_5.png",
    "kep_trim": "lq_medieval/med_dbrick5.png",
    "kep_pillar": "lq_medieval/med_csl_brk19_t.png",
    "kep_door": "lq_medieval/med_dr1b.png",
    "kep_doorx": "lq_medieval/med_door4.png",
    "kep_crack": ("lq_medieval/med_csl_brk8_1c.png", "cracks"),
    "kep_glass": "lq_medieval/med_glass2.png",
    "und_wall": "lq_medieval/med_csl_brk5.png",
    "und_wall2": "lq_medieval/med_dbrick6.png",
    "und_floor": "lq_medieval/med_csl_flr2_2.png",
    "und_floor2": "lq_medieval/med_csl_flr4_4.png",
    "und_crack": ("lq_medieval/med_csl_brk5.png", "cracks"),
}


# colours mixed in, and how much of the old colour goes: LibreQuake's gravel is blue
TINT = {"tec_floor": ((0.6, 0.54, 0.47), 0.6), "tec_floor2": ((0.8, 0.78, 0.74), 0.3), "cav_floor": ((1.42, 1.2, 0.98), 0.75), "cav_wall": ((1.12, 1.05, 0.98), 0.35), "cav_crack": ((1.12, 1.05, 0.98), 0.35),
        "pst_wall": ((1.5, 1.62, 1.42), 0.6), "pst_crack": ((1.5, 1.62, 1.42), 0.6), "pst_wall2": ((0.86, 0.94, 0.84), 0.6), "pst_floor": ((1.5, 1.6, 1.46), 0.6), "pst_floor2": ((1.3, 1.36, 1.26), 0.5), "pst_trim": ((0.8, 0.86, 0.78), 0.6),
        "mew_wall2": ((1.35, 1.2, 1.1), 0.3),
        "kep_wall": ((0.86, 0.84, 0.76), 0.35), "kep_crack": ((0.86, 0.84, 0.76), 0.35), "kep_wall2": ((0.9, 0.86, 0.76), 0.3), "kep_floor": ((1.5, 1.4, 1.2), 0.2), "kep_floor2": ((0.66, 0.6, 0.54), 0.45),
        "kep_pillar": ((0.8, 0.76, 0.68), 0.4), "und_wall": ((1.5, 1.42, 1.2), 0.5), "und_crack": ((1.5, 1.42, 1.2), 0.5), "und_wall2": ((1.2, 1.2, 1.06), 0.3), "und_floor": ((1.7, 1.6, 1.4), 0.5), "und_floor2": ((1.15, 1.1, 1.0), 0.3)}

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


def dank(rgb, seed, down=True):
    """Years of damp: grit in it, a brown and green bloom, black that has run down from every seam."""
    n = rgb.shape[0]
    rng = np.random.default_rng(seed)
    y, x = np.mgrid[0:n, 0:n]
    grey = rgb.mean(2, keepdims=True)
    rgb = grey * .45 + rgb * .55
    rgb *= (1 + .34 * (rng.random((n, n)) - .5) + .5 * (fog(n, seed + 1, 6, 4) - .5))[..., None]        # grit
    for i in range(int(n * n / 300)):                              # pits, lit on the lower lip
        a, b = rng.integers(0, n, 2)
        rgb[a, b] *= .35
        rgb[(a + 1) % n, b] *= 1.35
    bloom = np.clip((fog(n, seed + 2, 6, 2) - .5) * 3.2, 0, .75)[..., None]
    rgb = rgb * (1 - bloom) + shade(fog(n, seed + 3, 6, 3), (14, 13, 8), (44, 42, 24), (72, 66, 40)) * bloom
    if down:
        run = np.zeros((n, n))
        for i in range(n // 9):
            a, b, l, w = rng.integers(n), rng.integers(n), rng.integers(n // 6, n), rng.uniform(.8, 2.6)
            for k in range(l):
                c = a + 1.6 * math.sin(k * .07 + i)
                for q in range(-3, 4):
                    v = max(0, 1 - abs(q) / (w + .6)) * (1 - k / l)
                    run[(b + k) % n, int(c + q) % n] = max(run[(b + k) % n, int(c + q) % n], v)
        rgb *= (1 - .68 * run)[..., None]
        rgb += (np.clip(run - np.roll(run, 1, 1), 0, 1) * 20)[..., None]                               # and is still wet
    else:
        wet = np.clip((fog(n, seed + 4, 4, 1) - .6) * 5, 0, .8)[..., None]
        rgb = rgb * (1 - wet) + np.array((13, 16, 17)) * wet
    return np.clip(rgb, 0, 255)


def wood_drawn(what, rng, out):
    """The Tithewood, what is under it, and the town on the far side."""
    n = 128
    y, x = np.mgrid[0:n, 0:n]
    if what in ("bar_crack", "gro_crack", "pit_crack"):
        img, glow = wood_drawn(what[:4] + "wall", rng, out)
        return add_cracks(img, 9), glow
    if what in ("wod_floor", "wod_floor2"):       # dead leaves over black earth
        n = 256
        y, x = np.mgrid[0:n, 0:n]
        rgb = shade(.75 * fog(n, 201, 6, 2) + .25 * rng.random((n, n)), (10, 9, 7), (28, 24, 17), (48, 40, 27), (62, 54, 38))
        damp = fog(n, 203, 4, 1)
        leaves = 1900
        rng = np.random.default_rng(207)          # the same leaves in both, so one runs into the other
        for i in range(leaves):
            a, b = rng.integers(0, n, 2)
            if damp[a, b] > .72:
                continue
            c = np.array(((92, 58, 28), (74, 44, 24), (108, 78, 40), (60, 44, 30), (84, 34, 22), (52, 50, 34))[rng.integers(6)]) * rng.uniform(.45, 1.05)
            t, l, w = rng.uniform(0, math.pi), rng.uniform(2, 5), rng.uniform(.8, 1.9)
            r = int(l) + 1
            v, u = np.mgrid[-r:r + 1, -r:r + 1]
            p, q = u * math.cos(t) + v * math.sin(t), -u * math.sin(t) + v * math.cos(t)
            on = (p / l) ** 2 + (q / w) ** 2 < 1
            yy, xx = (a + v[on]) % n, (b + u[on]) % n
            rgb[(yy + 1) % n, xx] *= .55
            rgb[yy, xx] = c * (1.15 - .5 * (np.abs(q[on]) < .5))[:, None]
        if what == "wod_floor2":
            moss = np.clip((fog(n, 205, 6, 3) - .56) * 4, 0, .75)[..., None]
            rgb = rgb * (1 - moss) + shade(fog(n, 206, 6, 4), (16, 22, 9), (38, 50, 18), (66, 78, 30), (92, 96, 44)) * moss
        rgb *= (.72 + .4 * damp)[..., None]
        return out(rgb)
    if what == "wod_mud":                         # a track that many feet have used
        n = 256
        y, x = np.mgrid[0:n, 0:n]
        h = fog(n, 211, 6, 2) + .25 * fog(n, 212, 4, 4)
        light = (np.roll(h, 2, 0) - h) * 4 + (np.roll(h, 2, 1) - h) * 2
        rgb = shade(.62 * h + light, (13, 10, 8), (36, 28, 20), (62, 49, 34), (88, 73, 52))
        for i in range(34):                       # hoof prints, two toes each, and some with five
            a, b, t = *rng.integers(0, n, 2), rng.uniform(0, math.tau)
            for s in (-1, 1) if i % 4 else (-2, -1, 0, 1, 2):
                v, u = np.mgrid[-6:7, -6:7]
                p, q = u * math.cos(t) + v * math.sin(t), -u * math.sin(t) + v * math.cos(t)
                on = (p / 4.6) ** 2 + ((q - s * 2.4) / 1.5) ** 2 < 1
                rgb[(a + v[on]) % n, (b + u[on]) % n] *= .42
                rgb[(a + v[on] + 1) % n, (b + u[on] + 1) % n] *= 1.12
        wet = np.clip((.3 - fog(n, 214, 4, 1)) * 8, 0, .8)[..., None]
        rgb = rgb * (1 - wet) + np.array((22, 26, 26)) * wet
        under = wood_drawn("wod_floor", rng, lambda im: (im, None))[0].astype(float)
        keep = np.clip((fog(n, 216, 5, 5) - .3) * 3, .25, .85)[..., None]       # leaves trodden into it
        rgb *= under.mean() / rgb.mean() * 1.08
        return out(rgb * (1 - keep) + under * keep)
    if what == "wod_ash":                         # where something burned, once or every night
        n = 256
        under = wood_drawn("wod_mud", rng, lambda im: (im, None))[0].astype(float)
        h = fog(n, 218, 6, 3)
        ash = shade(h, (8, 8, 8), (30, 28, 27), (58, 55, 52), (96, 92, 88))
        keep = np.clip((fog(n, 216, 5, 5) - .42) * 3, .06, .7)[..., None]
        rgb = ash * (1 - keep) + under * .8 * keep
        spark = (rng.random((n, n)) > .9988) & (h > .5)
        rgb[spark] = (236, 110, 34)
        return out(rgb, True)
    if what == "wod_bank":                        # cut earth, with the roots coming through
        h = fog(n, 221, 6, 2)
        rgb = shade(h * .9 - .1 * (y / n), (8, 6, 5), (27, 20, 14), (50, 38, 26), (70, 57, 40))
        for i in range(30):
            a, t, w = rng.uniform(0, n), rng.uniform(-.7, .7), rng.uniform(1.0, 3.4)
            b, tone = rng.uniform(0, n), rng.uniform(.7, 1.2)
            for k in range(int(rng.uniform(40, 120))):
                t += rng.normal(0, .12)
                t *= .985
                a += math.sin(t); b += math.cos(t) * .9
                r = max(.6, w * (1 - k / 130))
                for q in np.arange(-r, r + .1, .5):
                    e = 1 - abs(q) / (r + .4)
                    rgb[int(b) % n, int(a + q) % n] = np.array((84, 64, 42)) * (.35 + .75 * e) * tone
                rgb[int(b) % n, int(a + r + 1) % n] *= .5
        for i in range(12):
            a, b, r = rng.integers(n), rng.integers(n), rng.uniform(2, 6)
            d = np.hypot((x - a + n / 2) % n - n / 2, ((y - b + n / 2) % n - n / 2) * 1.3)
            rgb[d < r] = shade(.4 + .5 * (r - d) / r + .2 * h, (30, 30, 28), (72, 72, 66), (106, 104, 94))[d < r]
        return out(rgb)
    if what in ("wod_rock", "bar_wall", "gro_wall", "gro_wall2", "bar_floor", "gro_floor"):
        seed, count, wide = dict(wod_rock=(231, 9, .8), bar_wall=(241, 30, .5), gro_wall=(251, 11, .45), gro_wall2=(253, 7, 1.0), bar_floor=(245, 15, .9), gro_floor=(255, 22, 1.0))[what]
        gap, slab, _ = cells(n, count, seed, wide)
        tone = np.random.default_rng(seed + 1).random(40)[slab]
        h = fog(n, seed + 2, 6, 2)
        v = .22 + .34 * tone + .75 * (h - .42) + (np.roll(h, 1, 0) - h) * 2.4
        cols = dict(w=((20, 21, 19), (52, 53, 47), (88, 87, 76), (122, 118, 102)), b=((17, 15, 13), (52, 46, 38), (90, 80, 64), (128, 116, 94)), g=((8, 15, 17), (26, 43, 46), (54, 78, 78), (96, 122, 116)))[what[0]]
        rgb = shade(v, *cols) * (.3 + .7 * np.clip(gap / 5, 0, 1))[..., None]
        moss = np.clip((fog(n, seed + 3, 5, 2) - dict(w=.42, b=.62, g=.6)[what[0]]) * 3.5, 0, .85)[..., None] * (.4 + .6 * rng.random((n, n)))[..., None]
        rgb = rgb * (1 - moss) + np.array(dict(w=(44, 58, 24), b=(40, 48, 26), g=(28, 62, 44))[what[0]]) * moss * (.6 + .8 * h)[..., None]
        if what[0] == "g":                        # water has been running down it for a long time
            run = np.abs(np.sin((x + 7 * np.sin(y * math.tau / n)) * math.tau * 5 / n + 9 * fog(n, seed + 4, 3, 1)))
            rgb[run < .10] = rgb[run < .10] * .5 + np.array((92, 116, 104)) * .5 if what != "gro_floor" else rgb[run < .10]
        return out(rgb)
    if what == "bar_wall2":                       # shelves of the old dead
        rgb = shade(.5 * fog(n, 261, 6, 2) + .1, (12, 10, 8), (42, 36, 29), (74, 65, 51))
        for row in range(4):
            for col in range(5):
                cx, cy = col * 25.6 + 12.8 + (row % 2) * 12.8 + rng.uniform(-1.5, 1.5), row * 32 + 15 + rng.uniform(-1.5, 1.5)
                dx, dy = (x - cx + n / 2) % n - n / 2, (y - cy + n / 2) % n - n / 2
                turn = rng.uniform(-3, 3)
                head = (dx / 10.4) ** 2 + ((dy + 2) / 10.6) ** 2 < 1
                jaw = (np.abs(dx) < 6.4) & (dy > 4) & (dy < 13)
                b = shade(np.clip(.95 - np.hypot(dx + 3, dy + 5) / 19 + .24 * (fog(n, 262, 6, 3) - .5), 0, 1), (30, 24, 16), (86, 73, 52), (142, 125, 94), (170, 154, 122))
                rgb[head | jaw] = b[head | jaw]
                for s in (-1, 1):
                    rgb[((dx - s * 4.2 - turn * .5) / 2.9) ** 2 + ((dy + .4) / 3.1) ** 2 < 1] = (7, 5, 4)
                rgb[(np.abs(dx - turn * .7) < 1.5) & (dy > 3.4) & (dy < 6.6)] = (9, 7, 5)
                teeth = (np.abs(dx) < 5.6) & (dy > 8.4) & (dy < 12)
                rgb[teeth & ((x % 3) == 0)] *= .3
            edge = ((y - row * 32 - 28) % n) < 4
            rgb[edge] = shade(.4 + .5 * fog(n, 263, 5, 3), (22, 19, 15), (62, 55, 45), (98, 90, 74))[edge]
        return out(rgb)
    if what in ("pit_wall", "pit_wall2", "pit_floor"):       # burnt, and not altogether out
        if what == "pit_floor":
            n = 256
        gap, slab, _ = cells(n, 26, 271, .45) if what != "pit_floor" else cells(n, 60, 275, 1)
        h = fog(n, 272, 6, 3)
        tone = np.random.default_rng(273).random(80)[slab]
        rgb = shade(.12 + .3 * tone + .7 * (h - .4), (9, 8, 8), (32, 28, 27), (58, 52, 49), (90, 82, 76))
        heat = np.clip((fog(n, 274, 4, 1) - dict(pit_wall=.84, pit_wall2=.66, pit_floor=.80)[what]) * 5, 0, 1)
        rgb *= (.35 + .65 * np.clip(gap / 4, 0, 1))[..., None]
        hot = (gap < 1.5 + 1.4 * heat) & (heat > .12)
        rgb[hot] = shade(heat * (1 - gap / 4), (70, 16, 6), (190, 58, 12), (255, 164, 48))[hot]
        if what == "pit_floor":
            ash = np.clip((fog(n, 276, 5, 2) - .5) * 3, 0, .8)[..., None]
            rgb = np.where(hot[..., None], rgb, rgb * (1 - ash) + np.array((74, 71, 68)) * (.5 + .7 * h)[..., None] * ash)
        return out(rgb, True)
    # weathered boards: across for floors, upright for walls, split into shingles for roofs
    grain = fog(n, 281, 6, 2)
    if what == "mar_shingle":
        row, k = y // 16, (y % 16) / 16
        u = (x + (row % 2) * 8 + (row * 5) % 7)
        tone = np.random.default_rng(282).random(200)[(row * 13 + (u // 16) % 8 * 3) % 200]
        rgb = shade(.2 + .45 * tone + .4 * (grain - .5) + .18 * k, (14, 15, 16), (42, 44, 45), (74, 75, 73), (102, 101, 94))
        rgb[(u % 16 < 1) | (k < .13)] *= .4
        moss = np.clip((fog(n, 283, 5, 2) - .6) * 4, 0, .8)[..., None]
        return out(rgb * (1 - moss) + np.array((46, 56, 28)) * (.5 + grain)[..., None] * moss)
    a, b = (x, y) if what == "mar_board" else (y, x)
    board = a // 16
    tone = np.random.default_rng(284).random(8)[board]
    g2 = np.sin((a + 3 * np.sin(b * math.tau / 64 + board)) * 2.3 + board) * .12
    rgb = shade(.2 + .3 * tone + .5 * (grain - .45) + g2, (15, 13, 12), (48, 43, 38), (84, 77, 67), (118, 110, 96))
    rgb[a % 16 < 1] *= .22
    rgb[a % 16 == 1] *= 1.25
    end = ((b + board * 37) % 128) < 1
    rgb[end] *= .3
    nail = ((b + board * 37) % 128 == 5) & ((a % 16 == 4) | (a % 16 == 12))
    rgb[nail] = (70, 40, 24)
    stain = np.clip((fog(n, 285, 4, 1) - .55) * 2.4, 0, .6)[..., None]
    return out(rgb * (1 - stain * .7))


def far_drawn(what, out):
    """Ground that ought to have something on top of it."""
    n = 256
    rng = np.random.default_rng(311)
    y, x = np.mgrid[0:n, 0:n]
    h = fog(n, 301, 6, 2)
    if what in ("far_rock", "far_rock2"):         # what grew there, one on top of the other, and stopped
        a, b = (302, 70) if what == "far_rock" else (306, 34)
        gap, slab, mid = cells(n, b, a, 1)
        tone = np.random.default_rng(a + 1).random(b)[slab]
        g = fog(n, a + 2, 6, 4)
        light = (np.roll(gap, 2, 0) - gap) * .05
        cols = ((14, 17, 17), (44, 50, 47), (84, 88, 78), (128, 126, 108)) if what == "far_rock" else ((20, 13, 13), (62, 38, 34), (108, 72, 60), (150, 116, 96))
        rgb = shade(.2 + .3 * tone + .5 * (g - .4) + light, *cols) * (.35 + .65 * np.clip(gap / 7, 0, 1))[..., None]
        rings = np.sin(mid * 1.5) > .4            # each one a head of coral
        rgb[rings & (tone > .55)] *= .78
        for i in range(500):
            p, q, r = rng.integers(n), rng.integers(n), rng.uniform(1, 2.6)
            v, u = np.mgrid[-3:4, -3:4]
            d = np.hypot(u, v)
            on = d < r
            rgb[(p + v[on]) % n, (q + u[on]) % n] = np.array((138, 132, 112)) * (.4 + .6 * (d[on] / r))[:, None] * rng.uniform(.5, 1)
            rgb[p, q] = (10, 10, 9)
        green = np.clip((fog(n, a + 4, 5, 2) - .55) * 3, 0, .7)[..., None]
        return out(rgb * (1 - green) + np.array((24, 48, 36)) * (.5 + g)[..., None] * green)
    if what == "far_mud":                         # the same, where it hasn't dried
        rgb = far_drawn("far_sand", lambda im: im).astype(float)
        wet = np.clip((fog(n, 304, 5, 2) - .3) * 3, .22, .9)[..., None]
        shine = np.clip(np.roll(h, 3, 0) - h, 0, 1)[..., None]
        return out(rgb * (1 - wet) + (rgb * .34 + np.array((10, 24, 25)) + 90 * shine) * wet)
    # ripples, as the last of it ran out
    wob = 9 * (fog(n, 305, 4, 1) - .5) + 4 * np.sin(x * math.tau / n) + 2.5 * np.sin(2 * x * math.tau / n + 1)
    r = np.sin((y + wob * 2.2) * math.tau * 16 / n)
    crest = np.clip(r, -.3, 1)
    rgb = shade(.42 + .15 * crest + .5 * (h - .45) + .08 * rng.random((n, n)), (24, 23, 19), (62, 58, 46), (106, 98, 76), (146, 136, 106))
    if what == "far_sand2":
        salt = np.clip((fog(n, 307, 6, 3) - .5) * 4, 0, .75)[..., None]
        rgb = rgb * (1 - salt) + shade(fog(n, 308, 6, 4), (66, 70, 66), (118, 120, 110), (168, 168, 154)) * salt
    for i in range(130):                          # shells, and bits of what lived in them
        p, q, k, t = rng.integers(n), rng.integers(n), rng.uniform(1.4, 4), rng.uniform(0, math.tau)
        v, u = np.mgrid[-5:6, -5:6]
        a, b = u * math.cos(t) + v * math.sin(t), -u * math.sin(t) + v * math.cos(t)
        on = (a ** 2 + (b * 1.5) ** 2 < k ** 2) & (a > -k * .6)
        ribs = .7 + .3 * np.sin(np.arctan2(b, a + k) * 14)
        rgb[(p + v[on] + 1) % n, (q + u[on] + 1) % n] *= .5
        rgb[(p + v[on]) % n, (q + u[on]) % n] = (np.array(((176, 166, 142), (150, 122, 104), (120, 126, 118))[rng.integers(3)]) * ribs[on][:, None]) * rng.uniform(.6, 1)
    return out(rgb)


def feathers(rgb, count, seed, pale=.5):
    """Moulted, and lying where they fell."""
    n = rgb.shape[0]
    rng = np.random.default_rng(seed)
    for i in range(count):
        a, b, t, l, w = rng.integers(n), rng.integers(n), rng.uniform(0, math.tau), rng.uniform(6, 17), rng.uniform(1.5, 3.2)
        r = int(l) + 2
        v, u = np.mgrid[-r:r + 1, -r:r + 1]
        p, q = u * math.cos(t) + v * math.sin(t), -u * math.sin(t) + v * math.cos(t)
        q = q + .012 * p * p                      # they curl
        k = np.clip(1 - (p / l) ** 2, 0, 1)
        on = (np.abs(q) < w * np.sqrt(k)) & (np.abs(p) < l)
        yy, xx = (a + v[on]) % n, (b + u[on]) % n
        rgb[(yy + 2) % n, (xx + 1) % n] *= .6
        base = np.array((150, 140, 120) if rng.random() < pale else (64, 50, 38)) * rng.uniform(.6, 1.05)
        bar = 1 - .45 * (np.sin(p[on] * 1.5) > .3)
        rgb[yy, xx] = base * (bar * (1 - .4 * (np.abs(q[on]) < .5)))[:, None]


def fell_drawn(what, out):
    """The high ground, and the old house on it."""
    n = 256
    rng = np.random.default_rng(411)
    y, x = np.mgrid[0:n, 0:n]
    if what == "fel_rock":                        # gritstone: coarse, split level, lichen on it
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        gap, slab, _ = cells(n, 12, 421, .4)
        tone = np.random.default_rng(422).random(20)[slab]
        h = fog(n, 423, 6, 2)
        rgb = shade(.2 + .3 * tone + .6 * (h - .4) + (np.roll(h, 1, 0) - h) * 3 + .14 * (rng.random((n, n)) - .5), (19, 19, 20), (54, 53, 52), (92, 88, 82), (130, 125, 114))
        rgb *= (.35 + .65 * np.clip(gap / 5, 0, 1))[..., None]
        for c, k, q in (((132, 128, 92), 424, .7), ((112, 74, 34), 425, .78)):
            on = np.clip((fog(n, k, 6, 3) - q) * 7, 0, .8)[..., None] * (.4 + .6 * rng.random((n, n)))[..., None]
            rgb = rgb * (1 - on) + np.array(c) * on
        return out(rgb)
    if what == "fel_bank":                        # peat, cut: black, wet at the foot, and the turf hanging over
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        h = fog(n, 431, 6, 2)
        lay = np.sin((y + 6 * fog(n, 432, 3, 1)) * math.tau * 7 / n) * .1
        rgb = shade(h * .75 + lay, (9, 8, 8), (28, 21, 17), (52, 40, 31), (76, 60, 46))
        for i in range(420):                      # roots and straw in it
            a, b, l = rng.integers(n), rng.integers(n), rng.integers(4, 16)
            c = np.array((104, 86, 56)) * rng.uniform(.4, 1)
            for k in range(l):
                rgb[(a + int(k * .3)) % n, (b + int(math.sin(k * .4 + i) * 1.5)) % n] = c
        return out(rgb)
    if what == "fel_peat":                        # where feet have been, and water after them
        h = fog(n, 441, 6, 2) + .3 * fog(n, 442, 5, 4)
        light = (np.roll(h, 2, 0) - h) * 4 + (np.roll(h, 2, 1) - h) * 2
        rgb = shade(.55 * h + light, (10, 9, 9), (30, 24, 20), (54, 43, 34), (80, 67, 52))
        wet = np.clip((.4 - fog(n, 443, 4, 1)) * 8, 0, .85)[..., None]
        rgb = rgb * (1 - wet) + (np.array((26, 31, 35)) + 60 * np.clip(np.roll(h, 3, 0) - h, 0, 1)[..., None]) * wet
        under = np.asarray(fell_drawn("fel_heath", out)[0]).astype(float)
        keep = np.clip((fog(n, 444, 6, 4) - .34) * 4, .3, .95)[..., None]        # and the heather it was cut through
        rgb *= under.mean() / rgb.mean() * .92
        return out(rgb * (1 - keep) + under * keep)
    if what in ("fel_heath", "fel_grass"):        # last year's heather, and the pale grass that gets in where it dies
        rgb = shade(.7 * fog(n, 451, 6, 2) + .3 * rng.random((n, n)), (12, 10, 10), (32, 25, 22), (52, 41, 33), (68, 55, 42))
        patch = fog(n, 452, 4, 1)
        tufts = 5200
        for i in range(tufts):
            a, b = rng.integers(0, n, 2)
            # the same tufts in both, so that one runs into the other
            t, l, pick, tone, other = rng.normal(-1.3, .5), rng.random(), rng.random(), rng.uniform(.45, 1), rng.random()
            grass = patch[a, b] > .60 or (what == "fel_grass" and other < .45 and patch[a, b] > .34)
            l = 5 + 8 * l if grass else 2 + 5 * l
            c = np.array(((108, 96, 58), (92, 80, 46), (122, 110, 74), (74, 68, 38))[int(pick * 4)] if grass else ((84, 48, 58), (70, 42, 40), (58, 50, 34), (104, 62, 74), (46, 38, 32))[int(pick * 5)]) * tone
            for k in range(int(l)):
                yy, xx = int(a + math.sin(t) * k) % n, int(b + math.cos(t) * k + .02 * k * k) % n
                rgb[yy, xx] = c * (.55 + .6 * k / l)
                rgb[(yy + 1) % n, (xx + 1) % n] *= .8
        return out(rgb * (.7 + .5 * patch)[..., None])
    if what == "mew_crack":
        return add_cracks(fell_drawn("mew_wall", out)[0], 11), False
    if what == "mew_wall":                        # panelled, by somebody with money. Scratched, by something without
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        g = fog(n, 461, 6, 2)
        line = np.sin((x + 4 * fog(n, 462, 4, 1)) * 1.7) * .1
        rgb = shade(.3 + .5 * (g - .45) + line, (14, 9, 7), (48, 30, 20), (84, 54, 36), (122, 84, 56))
        u, v = np.abs((x % 64) - 31.5), np.abs((y % 64) - 31.5)
        d = np.maximum(u, v)
        rgb[d > 30] *= .3
        rgb[(d > 21) & (d <= 23)] *= .4
        rgb[(d > 19) & (d <= 21)] *= 1.35
        for i in range(11):                       # four at a time, always four
            a, b, t, l = rng.integers(n), rng.integers(n), rng.uniform(.9, 2.2), rng.uniform(14, 34)
            for s in range(4):
                for k in range(int(l)):
                    yy, xx = int(a + math.sin(t) * k) % n, int(b + s * 4 + math.cos(t) * k) % n
                    rgb[yy, xx] = np.array((132, 100, 70)) * (1 - k / l * .5)
                    rgb[yy, (xx + 1) % n] *= .35
        for i in range(8):                        # and what birds leave, down the wall
            b, a, l = rng.integers(n), rng.integers(n), rng.integers(12, 60)
            for k in range(l):
                rgb[(a + k) % n, int(b + math.sin(k * .1 + i)) % n] = np.array((150, 146, 130)) * (1 - .7 * k / l) + rgb[(a + k) % n, int(b + math.sin(k * .1 + i)) % n] * .3
        return out(rgb)
    under = np.asarray(wood_drawn("mar_plank", np.random.default_rng(3), lambda im: (Image.fromarray(np.clip(im, 0, 255).astype(np.uint8)), None))[0]).astype(float)
    rgb = np.tile(under, (2, 2, 1)) * np.array((1.0, .84, .7)) * .9
    white = np.clip((fog(n, 471, 6, 3) - .68) * 6, 0, .7)[..., None] * (.5 + .5 * rng.random((n, n)))[..., None]
    rgb = rgb * (1 - white) + np.array((150, 146, 132)) * white
    if what == "mew_floor2":                      # rushes on the floor, not changed for a long time
        for i in range(2600):
            a, b, t, l = rng.integers(n), rng.integers(n), rng.normal(.4, .8), rng.uniform(8, 26)
            c = np.array(((122, 104, 62), (92, 78, 46), (66, 56, 36))[rng.integers(3)]) * rng.uniform(.4, 1)
            for k in range(int(l)):
                yy, xx = int(a + math.sin(t) * k) % n, int(b + math.cos(t) * k) % n
                rgb[yy, xx] = c
                rgb[(yy + 1) % n, xx] *= .7
    feathers(rgb, 46 if what == "mew_floor" else 90, 472)
    red = np.clip((fog(n, 474, 5, 1) - .7) * 5, 0, .75)[..., None]
    return out(rgb * (1 - red) + rgb * np.array((.5, .12, .1)) * red)


def drawn(what):
    rng = np.random.default_rng(11)
    out = lambda rgb, glow=False: (Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), glow)
    if what[:4] == "far_":
        return far_drawn(what, out)
    if what[:4] in ("rim_", "ice_", "ash_", "kep_"):
        return cold_drawn(what, out, sys.modules[__name__])
    if what[:4] in ("clt_", "grk_", "pri_") or what == "water_fall":
        return stone_drawn(what, out, sys.modules[__name__])
    if what[:4] in ("sal_", "min_"):
        return salt_drawn(what, out, sys.modules[__name__])
    if what[:4] in ("fel_", "mew_"):
        return fell_drawn(what, out)
    if what[:4] in ("wod_", "bar_", "gro_", "pit_", "mar_"):
        return wood_drawn(what, rng, out)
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
        return out(dank(rgb, 301, False))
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
        rgb = dank(rgb, 311)
        if what == "voi_wall2":                   # the eyes stay clean. They blink
            for i, (cx, cy, r) in enumerate(((30, 34, 13), (84, 22, 8), (100, 66, 15), (22, 98, 10), (72, 106, 12), (6, 62, 7))):
                eyeball(rgb, cx, cy, r, ((i * 7 % 5 - 2) * r * .13, r * .14), iris=((60, 34, 20), (170, 140, 70)))
        img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))
        return (add_cracks(img, 9) if what == "voi_crack" else img), False
    if what == "voi_trim":                        # teeth, or keys
        n = 64
        y, x = np.mgrid[0:n, 0:n]
        k = (x % 16) / 16
        rgb = shade(.2 + .7 * np.sin(k * math.pi) ** .6 * (.6 + .4 * fog(n, 85, 4, 1)) - .25 * ((y % 32) / 32), (20, 14, 26), (84, 70, 86), (156, 142, 142), (200, 190, 180))
        rgb[(y % 32) < 3] = (10, 6, 14)
        rgb[(x % 16) < 1] = (10, 6, 14)
        return out(dank(rgb, 321))
    if what == "voi_door":
        n = 128
        y, x = np.mgrid[0:n, 0:n]
        rgb = shade(.3 + .4 * (fog(n, 87, 6, 2) - .3), (10, 8, 16), (40, 34, 54), (78, 68, 96))
        rgb[(np.abs(x - 63.5) > 57) | (np.abs(y - 63.5) > 57)] *= .55
        turned = np.transpose(rgb, (1, 0, 2)).copy()          # an eye that opens sideways, as a door does
        eyeball(turned, 64, 64, 30, iris=((120, 30, 20), (255, 150, 60)))
        rgb = dank(np.transpose(turned, (1, 0, 2)), 331)
        rgb[:, 63:65] *= .3
        return out(rgb)
    if what == "deep":                            # water with no bottom, and something pale just under the top
        n = 128
        a = fog(n, 95, 5, 1); b = np.abs(fog(n, 96, 5, 2) - .5) * 2
        rgb = shade(a, (2, 8, 9), (5, 22, 24), (10, 44, 46), (22, 78, 76))
        rgb += np.clip(1 - b * 9, 0, 1)[..., None] * np.array((34, 92, 86)) * a[..., None]
        return out(rgb)
    if what == "coal":                            # embers under ash
        n = 128
        a = fog(n, 97, 6, 2); b = np.abs(fog(n, 98, 5, 3) - .5) * 2
        rgb = shade(a, (12, 9, 8), (34, 26, 23), (58, 46, 42))
        heat = np.clip(1.15 - b * 5.5, 0, 1) * np.clip(a * 1.8 - .3, 0, 1)
        rgb = rgb * (1 - heat[..., None]) + shade(heat, (90, 16, 4), (190, 58, 10), (255, 160, 50)) * heat[..., None]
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
    if what == "slag":              # ground that ran like glass, and hasn't set underneath
        n = 256
        edge, slab, far = cells(n, 26, 31)
        f, h = fog(n, 32, 6, 2), fog(n, 33, 3, 1)
        w = np.clip((h - 0.36) * 3, 0, 1)
        rgb = shade(f * 0.7 + rng.random((n, n)) * 0.1 + 0.2 * ((slab * 37) % 5) / 5, (7, 6, 9), (20, 17, 24), (38, 32, 42), (62, 52, 64))
        d = edge - 1.6 * (f - 0.5)
        rgb = rgb * (1 - 0.6 * np.clip(1 - d / 7, 0, 1) * w)[..., None] + np.array((120, 26, 8)) * (0.6 * np.clip(1 - d / 7, 0, 1) * w)[..., None]
        rgb[d < 2.0 * w] = (190, 62, 16)
        rgb[d < 1.0 * w] = (245, 130, 36)
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), True
    if what == "scar":              # earth thrown up out of a hole: cinders and clods
        n = 256
        f, g, h = fog(n, 36, 6, 3), fog(n, 37, 5, 4), fog(n, 38, 4, 2)
        v = f * 0.5 + 0.5 * g
        v += 0.9 * (v - (np.roll(v, 3, 0) + np.roll(v, 2, 1)) / 2)        # lumpy, lit from one side
        rgb = shade((v - 0.18) * 1.25 + rng.random((n, n)) * 0.14, (6, 5, 6), (24, 18, 17), (46, 35, 31), (74, 58, 48))
        rgb *= (0.62 + 0.76 * h)[..., None]
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), False
    if what == "fieldrock":         # what the plough turns up, with moss on it
        n = 128
        f, g, h = fog(n, 41, 6, 2), fog(n, 42, 4, 2), fog(n, 43, 4, 1)
        rgb = shade(f * 0.8 + rng.random((n, n)) * 0.15, (30, 30, 28), (62, 60, 54), (98, 94, 84), (132, 126, 112))
        rgb[np.abs(g - 0.5) < 0.018] *= 0.45
        moss = np.clip((h * 0.7 + f * 0.3 - 0.52) * 7, 0, 1)[..., None]
        rgb = rgb * (1 - 0.75 * moss) + shade(f, (18, 26, 10), (48, 62, 24), (82, 94, 38)) * 0.75 * moss
        return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8)), False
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


CEILINGS = ("cav_wall", "dun_wall2", "fle_wall", "voi_wall", "bar_wall", "gro_wall", "pit_wall", "pst_wall", "mew_wall", "ice_wall2", "und_wall", "kep_wall", "min_wall", "sal_wall", "grk_wall")


def tinted(img, colour, grey):
    a = np.asarray(img).astype(float)
    a += (a.mean(axis=2, keepdims=True) - a) * grey
    return Image.fromarray(np.clip(a * colour, 0, 255).astype(np.uint8))


def add(names):
    """Drawn here, so LibreQuake isn't needed: put these into the wad that is there already."""
    path = Path(__file__).parent.parent / "maps/qdc.wad"
    old = path.read_bytes()
    count, at = struct.unpack("<4xII", old[:12])
    pal = np.frombuffer((Path(__file__).parent / "palette.lmp").read_bytes(), np.uint8).reshape(256, 3)
    lumps = {}
    for i in range(count):
        o, size, _, _, _, _, name = struct.unpack("<IIIBBH16s", old[at + i * 32:at + i * 32 + 32])
        lumps[name.split(b"\0")[0].decode()] = old[o:o + size]
    for name in names:
        img, glow = drawn(TEXTURES[name][1])
        lumps[name] = miptex(name, img, pal, glow=glow)
        if name in CEILINGS:
            img.save(Path(__file__).parent.parent / f"qdc/gfx/qdc/ceil{CEILINGS.index(name) + 1}.tga")
    write(path, list(lumps.items()))


def main():
    if sys.argv[1] == "--add":
        add(sys.argv[2:])
        return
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

    write(out_path, lumps)

    # The ceilings of the levels and the caves, drawn by src/csqc/ceiling.qc. (The maps
    # have none, so that you can look into them from above.)
    for i, name in enumerate(CEILINGS, 1):
        rel = TEXTURES[name]
        img = drawn(rel[1])[0] if rel[0] == "drawn" else Image.open(lq_root / "texture-wads" / rel).convert("RGB")
        img.save(Path(__file__).parent.parent / f"qdc/gfx/qdc/ceil{i}.tga")


def write(out_path, lumps):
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
    print(f"wrote {out_path} with {len(lumps)} textures")


if __name__ == "__main__":
    main()
