#!/usr/bin/env python3
"""The village, tile by tile, and the look of the four random levels.

    python3 tools/make_levels.py            write every map
    python3 tools/make_levels.py qdc_e2     write just one

The levels themselves are dealt out from room pieces when you play: see
rooms.py. For the village, see qmap.py for what each call does. Tiles are 64 units wide; (0,0) is the
south-west corner and y grows towards the top of the screen. After changing
something run tools/build_map.sh to compile the maps.
"""
import os
import sys

from qmap import ALT, FLOOR, HAZARD, HOUSE, METAL, PILLAR, WATER, Level, box, roof
from rooms import make_kit

VILLAGE = dict(
    floor="vil_grass", floor2="vil_moss", metal="vil_path", side="vil_rock", wall="vil_rock", wall2="vil_rock2",
    trim="vil_rock2", pillar="vil_rock", door="vil_door", cracked="vil_rock", crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")],
    hazard="*water_qdc", torch_color="1 0.6 0.25", torch=300, ambient=70, ambient_color="0.55 0.6 1", sky="skyqdc",
    ceil=320, minlight=14, buttress=6, patch=0.3,
    world=dict(_sunlight=125, _sun_mangle="-60 -55 0", _sunlight_color="0.75 0.8 1", _sunlight2=85, _sunlight2_color="0.55 0.6 1"))
BASE = dict(
    floor="tec_floor", floor2="tec_floor2", metal="tec_metal", side="tec_trim", wall="tec_wall", wall2="tec_wall2",
    trim="tec_trim", pillar="tec_pillar", door="tec_door", door_x="tec_doorx", cracked="tec_crack", lamp="tec_lamp",
    crate=[("tec_crate", "tec_cratet"), ("tec_crate2", "tec_cratet2")], hazard="*slime_qdc", hazard_light=150,
    hazard_color="0.4 1 0.3", torch_color="1 0.9 0.7", torch=280, ambient=364, ambient_color="0.7 0.85 1", minlight=26, patch=0.1,
    decor=dict(tex="tec_comp", w=60, d=26, h=64))
DUNGEON = dict(
    floor="dun_floor", floor2="dun_floor2", metal="dun_floor2", side="dun_wall", wall="dun_wall", wall2="dun_wall2",
    trim="dun_trim", pillar="dun_pillar", door="dun_door", door_x="dun_doorx", cracked="dun_crack",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*slime_qdc", hazard_light=140, hazard_color="0.4 0.9 0.4",
    torch_color="1 0.62 0.28", torch=310, ambient=358, ambient_color="0.5 0.7 1", minlight=26,
    decor=dict(tex="dun_books", w=112, d=22, h=112, at=(4.5, 7, 9, 11.5)))
FLESH = dict(
    floor="fle_floor", floor2="fle_floor2", metal="fle_gut", side="fle_wall", wall="fle_wall", wall2="fle_wall2",
    trim="fle_trim", pillar="fle_pillar", door="fle_door", door_x="fle_doorx", cracked="fle_crack",
    crate=[("fle_door", "crate_c")], hazard="*slime_blood", hazard_light=170, hazard_color="1 0.2 0.15",
    torch_color="1 0.45 0.3", torch=310, ambient=392, ambient_color="1 0.55 0.6", minlight=28, wall_mix=0.2,
    decor=dict(tex="fle_eye", w=48, d=6, h=48, z=60, scale=0.75))
LAVA = dict(
    floor="lav_floor", floor2="lav_floor2", metal="lav_trim", side="lav_wall", wall="lav_wall", wall2="lav_wall2",
    trim="lav_trim", pillar="lav_pillar", door="lav_door", cracked="lav_crack",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*lava_qdc", hazard_light=260, hazard_color="1 0.45 0.12",
    torch_color="1 0.55 0.25", torch=290, ambient=385, ambient_color="0.8 0.65 0.95", minlight=28)


# ---------------------------------------------------------------------------
def house(m, x, y, w, d, roof_tex="vil_roof"):
    """A cottage w x d tiles, with its door on the side facing the camera."""
    m.rect(HOUSE, x, y, w, d)
    x1, y1, _ = m.pos(x - 0.5, y - 0.5)
    x2, y2 = x1 + w * 64, y1 + d * 64
    x1, y1, x2, y2 = x1 + 8, y1 + 8, x2 - 8, y2 - 8
    W = m.detail
    W.append(box(x1, y1, 0, x2, y2, 96, "vil_wall"))
    for cx in (x1, x2 - 8):
        W.append(box(cx, y1 - 3, 0, cx + 8, y1, 96, "vil_beam"))
    W.append(box(x1, y1 - 3, 84, x2, y1, 96, "vil_beam"))
    dx = (x1 + x2) / 2
    W.append(box(dx - 22, y1 - 4, 0, dx + 22, y1, 72, "vil_door", scale=0.5, ofs=(64, 0)))
    for wx in ([dx - 70, dx + 70] if w >= 4 else []):
        W.append(box(wx - 14, y1 - 3, 34, wx + 14, y1, 66, "vil_glass", scale=0.5))
        m.ents.append(("light", (wx, y1 - 30, 50), dict(light=190, _color="1 0.75 0.35")))
    W.append(roof(x1 - 14, y1 - 16, x2 + 14, y2 + 14, 96, (y2 - y1) * 0.42, roof_tex, "vil_wall"))
    W.append(box(x2 - 46, (y1 + y2) / 2 - 12, 100, x2 - 22, (y1 + y2) / 2 + 12, 96 + (y2 - y1) * 0.42 + 26, "vil_rock"))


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


def village():
    m = Level("qdc_village", 0, "The Village", 30, 28, VILLAGE, 3)
    m.room(2, 2, 26, 23)
    # rounded corners so it reads as a clearing between cliffs
    m.put("#", (2, 2), (3, 2), (2, 3), (27, 2), (26, 2), (27, 3), (2, 24), (3, 24), (2, 23), (27, 24), (26, 24), (27, 23))
    m.rect(METAL, 14, 3, 2, 21)          # the path north
    m.rect(METAL, 8, 9, 14, 5)           # the square
    house(m, 4, 17, 5, 4)
    house(m, 21, 17, 5, 4, "vil_roof2")
    house(m, 3, 5, 4, 3, "vil_roof2")
    house(m, 23, 5, 4, 3)
    m.rect(PILLAR, 12, 23, 1, 1)
    m.rect(PILLAR, 17, 23, 1, 1)
    m.set_start(14, 7)
    m.set_exit(14.5, 22.5)
    for i, x in enumerate((9.5, 12.0, 17.0, 19.5)):
        px, py, _ = m.pos(x, 11)
        m.world.append(box(px - 26, py - 26, 0, px + 26, py + 26, 8, "vil_rock2"))
        m.ent("qdc_shrine", x, 11, 34, qdc_class=i + 1, angle=270)
        m.ents.append(("light", (px, py - 40, 100), dict(light=230, _color=("0.6 0.75 1", "1 0.4 0.3", "0.8 0.5 1", "0.5 1 0.5")[i])))
    # the well
    px, py, _ = m.pos(24.5, 13)
    for a in ((-26, -26, 26, -16), (-26, 16, 26, 26), (-26, -16, -16, 16), (16, -16, 26, 16)):
        m.detail.append(box(px + a[0], py + a[1], 0, px + a[2], py + a[3], 26, "vil_rock2"))
    m.detail.append(box(px - 16, py - 16, 0, px + 16, py + 16, 12, "*water_qdc"))
    for s in (-1, 1):
        m.detail.append(box(px + s * 21 - 3, py - 3, 26, px + s * 21 + 3, py + 3, 78, "vil_beam"))
    m.detail.append(roof(px - 34, py - 22, px + 34, py + 22, 78, 20, "vil_roof2", "vil_beam"))
    # a campfire on the other side
    fx, fy, _ = m.pos(5, 13)
    m.detail.append(box(fx - 18, fy - 4, 0, fx + 18, fy + 4, 7, "vil_beam"))
    m.detail.append(box(fx - 4, fy - 18, 0, fx + 4, fy + 18, 7, "vil_beam"))
    m.ents.append(("qdc_bigflame", (fx, fy, 20), {}))
    m.ents.append(("light", (fx, fy, 50), dict(light=380, _color="1 0.55 0.2", style=1)))
    stall(m, 11.4, 18.6, 1, "fle_door", "1 0.6 0.25")
    stall(m, 18.6, 18.6, 2, "vil_roof2", "0.75 0.55 1")
    stall(m, 7.4, 15.4, 3, "vil_moss", "0.5 1 0.5")
    m.crate((20, 15), (8, 6), (22, 7), (26, 10))
    m.barrel((11, 4), (18, 4))
    m.urn((7, 9), (22, 15), (3, 10))
    return m


KITS = (("qdc_e1", 1, "Outpost 9", BASE), ("qdc_e2", 2, "The Sunken Dungeon", DUNGEON),
        ("qdc_e3", 3, "The Flesh Temple", FLESH), ("qdc_e4", 4, "The Molten Deep", LAVA))


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    data = os.path.join(root, "qdc", "data", "maps")
    os.makedirs(data, exist_ok=True)
    want = lambda name: len(sys.argv) < 2 or name in sys.argv[1:]
    if want("qdc_village"):
        m = village()
        m.check()
        m.build()
        m.write(os.path.join(root, "maps", m.name + ".map"), os.path.join(data, m.name + ".txt"))
    for name, number, title, theme in KITS:
        if want(name):
            make_kit(name, number, title, theme).write(os.path.join(root, "maps", name + ".map"), os.path.join(data, name + ".txt"))


if __name__ == "__main__":
    main()
