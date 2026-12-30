#!/usr/bin/env python3
"""The village, tile by tile, and the look of the random levels.

    python3 tools/make_levels.py            write every map
    python3 tools/make_levels.py qdc_e2     write just one

The levels themselves are dealt out from room pieces when you play: see
rooms.py. For the village, see qmap.py for what each call does. Tiles are 64 units wide; (0,0) is the
south-west corner and y grows towards the top of the screen. After changing
something run tools/build_map.sh to compile the maps.
"""
import os
import sys

import tower

from porch import porch
from qmap import ALT, FLOOR, HAZARD, HOUSE, METAL, PILLAR, WATER, Level, box, roof
from rooms import make_kit
from town import town
from far import far
from fell import fell
from rime import rime
from ash import ash, roost
from pans import pans
from clints import clints
from grike import grike
from asking import ask
from wood import marrowby, tithewood

VILLAGE = dict(
    floor="vil_grass", floor2="vil_moss", metal="vil_path", side="vil_rock", wall="vil_rock", wall2="vil_rock2",
    trim="vil_rock2", pillar="vil_rock", door="vil_door", cracked="vil_rock", crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")],
    hazard="*water_qdc", torch_color="1 0.6 0.25", torch=300, ambient=120, water="*vil_marsh", dress=False, ambient_color="0.55 0.65 1", sky="skyqdc",
    ceil=340, light_step=9, raised="vil_block", bank=(74, 90, 82, 100, 94), bank_step=2, bank_top="vil_moss", minlight=16, buttress=6, patch=0.3,
    world=dict(_sunlight=300, _sun_mangle="-60 -55 0", _sunlight_color="0.75 0.8 1", _sunlight2=215, _sunlight2_color="0.55 0.6 1"))
BASE = dict(
    deck=("qdc_grate", "qdc_metal"),
    # dug out of the rock: rough walls, with plating wherever somebody got round to it
    rough="cav_wall", caves=0.55, wall_mix=0.24,
    floor="cav_floor", floor2="tec_floor", metal="tec_floor2", side="cav_wall", wall="cav_wall", wall2="tec_wall", raised="tec_metal",
    trim="tec_trim", pillar="tec_pillar", door="tec_door", door_x="tec_doorx", cracked="cav_crack", lamp="tec_lamp",
    crate=[("tec_crate", "tec_cratet"), ("tec_crate2", "tec_cratet2")], hazard="*slime_qdc", hazard_light=150,
    hazard_color="0.4 1 0.3", torch_color="1 0.9 0.7", torch=280, ambient=352, ambient_color="0.72 0.86 1", minlight=26, patch=0.2,
    decor=dict(tex="tec_comp", w=60, d=26, h=64))
DUNGEON = dict(
    deck=("vil_beam", "vil_beam"),
    floor="dun_floor", floor2="dun_floor2", metal="dun_floor2", side="dun_wall", wall="dun_wall", wall2="dun_wall2",
    trim="dun_trim", pillar="dun_pillar", door="dun_door", door_x="dun_doorx", cracked="dun_crack",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*slime_qdc", hazard_light=140, hazard_color="0.4 0.9 0.4",
    torch_color="1 0.62 0.28", torch=310, ambient=358, ambient_color="0.5 0.7 1", minlight=26,
    decor=dict(tex="dun_books", w=112, d=22, h=112, at=(4.5, 7, 9, 11.5)))
FLESH = dict(
    deck=("vil_beam", "fle_trim"),
    floor="fle_floor", floor2="fle_floor2", metal="fle_gut", side="fle_wall", wall="fle_wall", wall2="fle_wall2",
    trim="fle_trim", pillar="fle_pillar", door="fle_door", door_x="fle_doorx", cracked="fle_crack",
    crate=[("fle_door", "crate_c")], hazard="*slime_blood", hazard_light=170, hazard_color="1 0.2 0.15",
    torch_color="1 0.45 0.3", torch=310, ambient=392, ambient_color="1 0.55 0.6", minlight=28, wall_mix=0.2,
    decor=dict(tex="fle_eye", w=48, d=6, h=48, z=60, scale=0.75))
VOID = dict(
    deck=("qdc_grate", "voi_trim"),
    floor="voi_floor", floor2="voi_floor2", metal="voi_floor2", side="voi_wall", wall="voi_wall", wall2="voi_wall2",
    trim="voi_trim", pillar="voi_pillar", door="voi_door", door_x="voi_door", cracked="voi_crack",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*lava_void", hazard_light=230, hazard_color="0.62 0.3 1",
    torch_color="0.8 0.74 0.42", torch=300, ambient=325, ambient_color="0.5 0.62 0.56", minlight=20, wall_mix=0.22)
# What the Tithewood grew over (see wood.py). Smaller: each has only some of the rooms.
BARROW = dict(
    deck=("vil_beam", "vil_beam"), caves=0.5, wall_mix=0.26,
    floor="bar_floor", floor2="wod_mud", metal="vil_slab", side="bar_wall", wall="bar_wall", wall2="bar_wall2",
    trim="vil_block", pillar="vil_block", door="dun_door", door_x="dun_doorx", cracked="bar_crack", raised="vil_slab",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*slime_deep", hazard_light=110, hazard_color="0.35 0.8 0.75",
    torch_color="1 0.66 0.32", torch=290, ambient=300, ambient_color="0.62 0.72 0.8", minlight=22,
    hall=True, rooms=("crypt", "cells", "hall", "nooks", "altar", "throne", "keep", "maze", "towers", "span", "nave", "arena", "well", "river"))
CHAPEL = dict(
    deck=("vil_beam", "vil_beam"), caves=0.65, wall_mix=0.3,
    floor="gro_floor", floor2="gro_floor", metal="vil_slab", side="gro_wall", wall="gro_wall", wall2="gro_wall2",
    trim="vil_castle", pillar="vil_castle", door="dun_door", door_x="dun_doorx", cracked="gro_crack", raised="vil_slab", water="*water_qdc",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*slime_deep", hazard_light=210, hazard_color="0.3 0.95 0.85",
    torch_color="0.5 0.95 0.8", torch=290, ambient=320, ambient_color="0.4 0.75 0.85", minlight=22,
    hall=True, rooms=("nave", "flooded", "canal", "pool", "islands", "causeway", "colonnade", "cloister", "altar", "well", "hall", "river"))
PITS = dict(
    deck=("vil_beam", "vil_beam"), caves=0.75, wall_mix=0.34, rough="pit_wall",
    floor="pit_floor", floor2="wod_mud", metal="qdc_metal", side="pit_wall", wall="pit_wall", wall2="pit_wall2",
    trim="vil_beam", pillar="vil_beam", door="dun_door", door_x="dun_doorx", cracked="pit_crack", raised="mar_plank",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*lava_coal", hazard_light=260, hazard_color="1 0.45 0.15",
    torch_color="1 0.5 0.2", torch=300, ambient=290, ambient_color="0.85 0.62 0.55", minlight=22,
    hall=True, rooms=("hall", "trenches", "arenapit", "quarry", "gorge", "barricades", "blocks", "split", "terrace", "gantry", "catwalk", "ziggurat", "span", "river"))

# North of the graves (see fell.py)
POST = dict(
    deck=("qdc_grate", "qdc_metal"), caves=0.12, wall_mix=0.4,
    floor="pst_floor", floor2="pst_floor2", metal="pst_floor2", side="pst_wall", wall="pst_wall", wall2="pst_wall2",
    trim="pst_trim", pillar="pst_trim", door="tec_door", door_x="tec_doorx", cracked="pst_crack", raised="tec_metal", lamp="tec_lamp",
    crate=[("tec_crate", "tec_cratet"), ("tec_crate2", "tec_cratet2")], hazard="*slime_qdc", hazard_light=150, hazard_color="0.4 1 0.3",
    torch_color="0.85 1 0.8", torch=280, ambient=310, ambient_color="0.7 0.95 0.8", minlight=22, patch=0.24,
    decor=dict(tex="tec_comp", w=60, d=26, h=64),
    rooms=("hall", "gantry", "catwalk", "blocks", "barricades", "cells", "split", "terrace", "trenches", "maze", "towers", "colonnade", "span"))
MEWS = dict(
    deck=("vil_beam", "vil_beam"), caves=0.1, wall_mix=0.3,
    floor="mew_floor", floor2="mew_floor2", metal="mar_plank", side="mew_wall", wall="mew_wall", wall2="mew_wall2",
    trim="vil_beam", pillar="vil_beam", door="dun_door", door_x="dun_doorx", cracked="mew_crack", raised="mar_plank",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*slime_deep", hazard_light=110, hazard_color="0.7 0.7 0.45",
    torch_color="1 0.7 0.36", torch=300, ambient=290, ambient_color="0.85 0.74 0.6", minlight=22, patch=0.4,
    decor=dict(tex="dun_books", w=112, d=22, h=112, at=(4.5, 7, 9, 11.5)),
    rooms=("nave", "hall", "cells", "colonnade", "cloister", "altar", "throne", "nooks", "maze", "crypt", "keep", "arena", "well", "span"))

# In the Hoarfell (see rime.py): ice first, and stone further down
COLD = dict(
    deck=("vil_beam", "vil_beam"), caves=0.8, wall_mix=0.4, rough="ice_wall",
    floor="ice_floor", floor2="ice_floor2", metal="rim_rock", side="ice_wall", wall="ice_wall", wall2="rim_rock",
    trim="ice_wall2", pillar="ice_wall2", door="dun_door", door_x="dun_doorx", cracked="ice_crack", raised="ice_floor2",
    crate=[("tec_crate", "tec_cratet"), ("crate_a", "crate_c")], hazard="*slime_melt", hazard_light=170, hazard_color="0.4 0.7 1",
    torch_color="1 0.6 0.28", torch=300, ambient=300, ambient_color="0.55 0.74 1", minlight=20, patch=0.34,
    hall=True, rooms=("hall", "islands", "causeway", "gorge", "quarry", "terrace", "span", "pool", "cloister", "blocks", "split", "arenapit", "commons", "river"))
LARDER = dict(
    deck=("vil_beam", "vil_beam"), caves=0.85, wall_mix=0.42, rough="ice_wall2", hall=True, shapes=17,
    floor="ice_floor2", floor2="ice_red", metal="rim_rock", side="ice_wall2", wall="ice_wall2", wall2="ice_wall",
    trim="rim_rock", pillar="rim_rock", door="dun_door", door_x="dun_doorx", cracked="ice_crack", raised="rim_rock",
    crate=[("tec_crate", "tec_cratet"), ("crate_a", "crate_c")], hazard="*slime_blood", hazard_light=190, hazard_color="1 0.16 0.12",
    torch_color="1 0.5 0.28", torch=290, ambient=250, ambient_color="0.78 0.62 0.74", minlight=16, patch=0.46,
    rooms=("hall", "nooks", "crypt", "pool", "river", "arenapit", "gorge", "altar", "cells", "ziggurat", "perches", "throne", "maze", "well"))
# Castle Vambrace, from underneath and from inside (see ash.py)
UNDER = dict(
    deck=("vil_beam", "vil_beam"), caves=0.2, wall_mix=0.32,
    floor="und_floor", floor2="und_floor2", metal="und_floor2", side="und_wall", wall="und_wall", wall2="und_wall2",
    trim="vil_castle", pillar="vil_castle", door="dun_door", door_x="dun_doorx", cracked="und_crack", raised="vil_slab",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*lava_oil", hazard_light=230, hazard_color="1 0.6 0.2",
    torch_color="1 0.6 0.24", torch=400, ambient=330, ambient_color="0.62 0.74 0.7", minlight=22, patch=0.3,
    hall=True, rooms=("cells", "crypt", "wards", "maze", "nooks", "canal", "trenches", "keep", "flooded", "hall", "well", "spine", "catwalk"))
HALLS = dict(
    deck=("vil_beam", "vil_beam"), wall_mix=0.28,
    floor="kep_floor", floor2="kep_floor2", metal="kep_carpet", side="kep_wall", wall="kep_wall", wall2="kep_wall2",
    trim="kep_trim", pillar="kep_pillar", door="kep_door", door_x="kep_doorx", cracked="kep_crack", raised="kep_floor2",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*lava_oil", hazard_light=250, hazard_color="1 0.6 0.2",
    torch_color="1 0.62 0.26", torch=460, ambient=400, ambient_color="0.72 0.68 0.8", minlight=26, patch=0.26,
    decor=dict(tex="dun_books", w=112, d=22, h=112, at=(4.5, 7, 9, 11.5)),
    rooms=("hall", "commons", "nave", "throne", "colonnade", "cloister", "towers", "keep", "altar", "gantry", "perches", "arena", "wards", "terrace", "highway", "catwalk", "span", "well"))

# Under the Hoarfell, and what the holes in the Pans lead to
MINE = dict(
    deck=("vil_beam", "vil_beam"), caves=0.7, wall_mix=0.3, hall=True, shapes=14, rough="min_wall",
    floor="min_floor", floor2="min_floor", metal="min_floor2", side="min_wall", wall="min_wall", wall2="min_wall2",
    trim="min_trim", pillar="min_wall2", door="dun_door", door_x="dun_doorx", cracked="min_crack", raised="min_trim",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*lava_coal", hazard_light=280, hazard_color="1 0.5 0.18",
    torch_color="1 0.68 0.32", torch=330, ambient=310, ambient_color="0.72 0.7 0.78", minlight=22, patch=0.5,
    rooms=("hall", "quarry", "gorge", "terrace", "gantry", "catwalk", "span", "trenches", "split", "barricades", "towers", "blocks", "ziggurat"))
SALT = dict(
    deck=("vil_beam", "vil_beam"), caves=0.6, wall_mix=0.4, hall=True, shapes=15, rough="sal_wall2",
    floor="sal_path", floor2="sal_wet", metal="mar_plank", side="sal_wall", wall="sal_wall", wall2="sal_wall2",
    trim="vil_beam", pillar="sal_wall2", door="dun_door", door_x="dun_doorx", cracked="sal_crack", raised="mar_plank",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*slime_brine", hazard_light=190, hazard_color="1 0.35 0.35",
    torch_color="1 0.74 0.46", torch=280, ambient=250, ambient_color="0.86 0.74 0.78", minlight=18, patch=0.4,
    rooms=("cells", "crypt", "pool", "canal", "islands", "causeway", "nave", "nooks", "river", "well", "hall", "maze", "colonnade", "span"))


# ---------------------------------------------------------------------------
def stall(m, x, y, kind, cloth, light):
    """A vendor's stall: counter in front, cloth behind, a lamp above."""
    px, py, _ = m.pos(x, y)
    W = m.detail
    W.append(box(px - 58, py - 44, 0, px + 58, py - 28, 24, "crate_a", scale=0.75))
    W.append(box(px - 62, py - 47, 24, px + 62, py - 25, 28, "vil_beam"))
    for s in (-1, 1):
        W.append(box(px + s * 58 - 4, py + 34, 0, px + s * 58 + 4, py + 42, 104, "vil_beam"))
    W.append(box(px - 58, py + 38, 14, px + 58, py + 41, 100, cloth))
    W.append(box(px - 64, py + 32, 100, px + 64, py + 44, 107, "vil_beam"))
    for i, dx in enumerate((-40, -14, 18, 42)):          # wares on the counter
        h = (8, 13, 6, 10)[(i + kind) % 4]
        W.append(box(px + dx - 6, py - 41, 28, px + dx + 6, py - 31, 28 + h, ("qdc_metal", "crate_c", "vil_rock2")[(i + kind) % 3], scale=0.4))
    m.ent("qdc_vendor", x, y, 26, qdc_kind=kind)
    m.ents.append(("light", (px, py - 50, 90), dict(light=320, _color=light, style=1)))


KITS = (("qdc_e1", 1, "Outpost 9", BASE), ("qdc_e2", 2, "The Sunken Dungeon", DUNGEON),
        ("qdc_e3", 3, "The Flesh Temple", FLESH), ("qdc_e4", 4, "The Hollow Star", VOID),
        ("qdc_c1", 5, "The Bell Barrow", BARROW), ("qdc_c2", 6, "The Drowned Chapel", CHAPEL), ("qdc_c3", 7, "The Charcoal Pits", PITS),
        ("qdc_c4", 12, "Listening Post 4", POST), ("qdc_c5", 13, "The Mews", MEWS),
        ("qdc_c7", 15, "The Long Cold", COLD), ("qdc_c8", 16, "The Red Larder", LARDER), ("qdc_c10", 18, "Below Vambrace", UNDER), ("qdc_c11", 19, "Vambrace", HALLS),
        ("qdc_c14", 22, "The Long Want", MINE), ("qdc_c16", 24, "The Cellarage", SALT))


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    data = os.path.join(root, "qdc", "data", "maps")
    os.makedirs(data, exist_ok=True)
    want = lambda name: len(sys.argv) < 2 or name in sys.argv[1:]
    if want("qdc_village"):
        m = town(VILLAGE, stall)
        m.check()
        m.build()
        m.write(os.path.join(root, "maps", m.name + ".map"), os.path.join(data, m.name + ".txt"))
    for name, make in (("qdc_woods", tithewood), ("qdc_marrow", lambda: marrowby(stall)), ("qdc_far", far), ("qdc_fell", fell), ("qdc_rime", rime), ("qdc_ash", ash), ("qdc_roost", roost), ("qdc_pans", pans), ("qdc_clints", clints), ("qdc_grike", grike), ("qdc_ask", ask)):
        if want(name):
            m = make()
            m.check()
            m.build()
            m.write(os.path.join(root, "maps", m.name + ".map"), os.path.join(data, m.name + ".txt"))
    if want("qdc_tower"):
        tower.make(root)
    if want("qdc_title"):
        porch().write(os.path.join(root, "maps", "qdc_title.map"), os.path.join(data, "qdc_title.txt"))
    for name, number, title, theme in KITS:
        if want(name):
            make_kit(name, number, title, theme).write(os.path.join(root, "maps", name + ".map"), os.path.join(data, name + ".txt"))


if __name__ == "__main__":
    main()
