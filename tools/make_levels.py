#!/usr/bin/env python3
"""The village and the four campaign levels, described tile by tile.

    python3 tools/make_levels.py            write every map
    python3 tools/make_levels.py qdc_e2     write just one

See qmap.py for what each call does. Tiles are 64 units wide; (0,0) is the
south-west corner and y grows towards the top of the screen. After changing
something run tools/build_map.sh to compile the maps.
"""
import os
import sys

from qmap import ALT, FLOOR, HAZARD, HOUSE, METAL, PILLAR, WATER, Level, box, roof

# Monsters (see src/ssqc/monsters.qc)
KNIGHT, GRUNT, ENFORCER, DOG, ZOMBIE, OGRE, SCRAG, FIEND, SPAWN, VORE, SHAMBLER, HELLKNIGHT = range(1, 13)
# Pickups and found weapons (see src/ssqc/items.qc)
ITEM, GOLD, POTION, ROCKETS, NAILS = 1, 2, 3, 4, 5
GRENADE_LAUNCHER, NAILGUN, ROCKET_LAUNCHER = 16, 17, 18
GEM = -1                 # any gem
RING, AMULET = 11, 12
# Named monsters (see src/ssqc/named.qc)
(SERGEANT_MAW, OLD_RATTLER, BROTHER_ASH, SISTER_HOLLOW, DROWNED_KING, VEXETH, WEEPING_WIDOW, LORD_CINDER,
 GASH, THRICE_CROWNED, CHOIRMASTER, PALE_THIRST) = range(1, 13)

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
    hazard_color="0.4 1 0.3", torch_color="1 0.9 0.7", torch=280, ambient=270, ambient_color="0.7 0.85 1", minlight=26, patch=0.1)
DUNGEON = dict(
    floor="dun_floor", floor2="dun_floor2", metal="dun_floor2", side="dun_wall", wall="dun_wall", wall2="dun_wall2",
    trim="dun_trim", pillar="dun_pillar", door="dun_door", door_x="dun_doorx", cracked="dun_crack",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*slime_qdc", hazard_light=140, hazard_color="0.4 0.9 0.4",
    torch_color="1 0.62 0.28", torch=310, ambient=265, ambient_color="0.5 0.7 1", minlight=26)
FLESH = dict(
    floor="fle_floor", floor2="fle_floor2", metal="fle_gut", side="fle_wall", wall="fle_wall", wall2="fle_wall2",
    trim="fle_trim", pillar="fle_pillar", door="fle_door", door_x="fle_doorx", cracked="fle_crack",
    crate=[("fle_door", "crate_c")], hazard="*slime_blood", hazard_light=170, hazard_color="1 0.2 0.15",
    torch_color="1 0.45 0.3", torch=310, ambient=290, ambient_color="1 0.55 0.6", minlight=28, wall_mix=0.2)
LAVA = dict(
    floor="lav_floor", floor2="lav_floor2", metal="lav_trim", side="lav_wall", wall="lav_wall", wall2="lav_wall2",
    trim="lav_trim", pillar="lav_pillar", door="lav_door", cracked="lav_crack",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*lava_qdc", hazard_light=260, hazard_color="1 0.45 0.12",
    torch_color="1 0.55 0.25", torch=290, ambient=285, ambient_color="0.8 0.65 0.95", minlight=28)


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


# ---------------------------------------------------------------------------
def e1():
    """Hub base. West wing switch -> acid pit -> silver key -> reactor -> exit."""
    m = Level("qdc_e1", 1, "Outpost 9", 50, 46, BASE, 11)
    m.room(20, 2, 10, 6)                             # arrival
    m.room(24, 8, 2, 3)
    m.room(17, 11, 16, 10)                           # hub
    m.room(13, 15, 4, 2)
    m.room(3, 10, 10, 11)                            # west wing
    m.room(8, 4, 12, 2); m.room(8, 6, 2, 4)          # back way from arrival to the west wing
    m.room(6, 21, 2, 3)
    m.room(3, 24, 10, 8)                             # control room
    m.room(13, 27, 4, 2)
    m.room(17, 24, 6, 8)                             # armoury
    m.room(33, 15, 4, 2)
    m.room(37, 9, 11, 14, HAZARD)                    # acid pit
    m.rect(FLOOR, 37, 14, 2, 4)
    m.rect(METAL, 40, 15, 2, 2); m.rect(METAL, 40, 18, 2, 2); m.rect(METAL, 43, 18, 2, 2)
    m.rect(FLOOR, 43, 21, 4, 2)
    m.rect(METAL, 40, 12, 2, 2); m.rect(FLOOR, 43, 10, 3, 3)
    m.room(24, 21, 2, 12)                            # silver door corridor
    m.room(26, 27, 2, 2)
    m.room(28, 24, 8, 7)                             # barracks
    m.room(17, 33, 18, 10)                           # reactor
    m.room(35, 37, 2, 2)
    m.room(37, 34, 8, 8)                             # exit
    m.room(14, 11, 2, 3)                             # secret 1
    m.room(37, 25, 4, 5)                             # secret 2

    m.put(PILLAR, (21, 14), (28, 14), (21, 18), (28, 18), (7, 27), (10, 27))
    m.rect(METAL, 24, 11, 2, 10); m.rect(METAL, 17, 15, 16, 2)
    m.rect(METAL, 25, 33, 2, 4)
    m.rect("m", 5, 17, 6, 1)                         # low barricade to hop over
    m.rect(HAZARD, 21, 36, 2, 4); m.rect(HAZARD, 29, 36, 2, 4)     # coolant tanks in the reactor
    m.rect("2", 25, 38, 2, 2)

    m.door(35, 15, 2, "y", targetname="pit")
    m.door(24, 22, 2, "x", "silver")
    m.door(35, 37, 2, "y", qdc_group=5)
    m.door(24, 9, 2, "x")
    m.door(15, 27, 2, "y")
    m.switch(8, 30, "pit", "The acid pit door grinds open, east of the hub")
    m.key("silver", 44.5, 21.5)
    m.cracked((13, 12), (36, 27))

    m.set_start(24, 3)
    m.set_exit(41, 37.5)
    m.checkpoint(27, 12)
    m.checkpoint(27, 34)

    m.monsters(GRUNT, (24, 13), (19, 18), (30, 18), (18, 12.5))
    m.monsters(DOG, (31, 12), (30, 13))
    m.monsters(GRUNT, (5, 12), (10, 13), (4, 19), (9, 19))
    m.monsters(ENFORCER, (7, 19))
    m.monsters(DOG, (9, 8))
    m.monsters(GRUNT, (5, 26), (11, 26), (4, 30))
    m.monsters(ENFORCER, (11, 30))
    m.monsters(ENFORCER, (20, 29), qdc_elite=1)
    m.monsters(GRUNT, (18, 25))
    m.monsters(GRUNT, (44, 12), (45, 21))
    m.monsters(ENFORCER, (46, 22))
    m.monsters(DOG, (30, 26), (33, 28), (31, 29), (34, 25))
    m.monsters(GRUNT, (24.5, 26))
    m.monsters(GRUNT, (19, 35), (32, 35), (24, 41), (27, 41), qdc_group=5)
    m.monsters(ENFORCER, (18, 40), (33, 40), (25.5, 37), qdc_group=5)
    m.monsters(OGRE, (25.5, 40.7), qdc_group=5, qdc_elite=1)

    m.pickup(ITEM, 20, 30, GRENADE_LAUNCHER, pedestal=True)
    m.pickup(ROCKETS, 18, 30, count=6)
    m.pickup(ROCKETS, 22, 26, count=4)
    m.pickup(ROCKETS, 34, 30, count=4)
    m.pickup(POTION, 22, 3); m.pickup(POTION, 4, 25); m.pickup(POTION, 26, 34)
    m.pickup(ITEM, 44, 11, 0, rare=1)
    m.pickup(ITEM, 15, 13, NAILGUN, pedestal=True); m.pickup(NAILS, 14, 11, count=60)
    m.pickup(ITEM, 39, 27, 0, rare=2, pedestal=True); m.pickup(GOLD, 39, 29, count=120); m.pickup(ROCKETS, 40, 26, count=5)

    m.scatter(20, 2, 10, 6, 5, 1)
    m.scatter(17, 11, 16, 10, 8, 3)
    m.scatter(3, 10, 10, 11, 5, 2)
    m.scatter(3, 24, 10, 8, 3, 2)
    m.scatter(17, 24, 6, 8, 3, 0)
    m.scatter(28, 24, 8, 7, 4, 2)
    m.scatter(17, 33, 18, 10, 5, 4)
    m.scatter(37, 34, 8, 8, 4, 1)
    # crowds
    m.swarm(17, 11, 16, 10, 9, GRUNT, GRUNT, DOG)
    m.swarm(3, 10, 10, 11, 7, GRUNT, DOG)
    m.swarm(3, 24, 10, 8, 6, GRUNT)
    m.swarm(17, 24, 6, 8, 4, GRUNT, DOG)
    m.swarm(28, 24, 8, 7, 5, DOG, GRUNT)
    m.swarm(17, 33, 18, 10, 7, GRUNT, DOG)
    m.named(SERGEANT_MAW, 8, 28.6)
    m.named(OLD_RATTLER, 31.5, 27.5)
    m.pickup(ITEM, 40, 29, GEM); m.pickup(ITEM, 45, 10, GEM)
    # banks of computers along the control room's far wall
    for x in (4, 5, 9.5, 10.5):
        px, py, _ = m.pos(x, 31.5)
        m.detail.append(box(px - 30, py - 26, 0, px + 30, py, 64, "tec_comp"))
    for x in (18.5, 22, 30, 33.5):
        px, py, _ = m.pos(x, 42.5)
        m.detail.append(box(px - 32, py - 30, 0, px + 32, py, 64, "tec_comp2"))
    return m


# ---------------------------------------------------------------------------
def e2():
    """Two ways in. Silver key across the slime, gold key past a switch."""
    m = Level("qdc_e2", 2, "The Sunken Dungeon", 52, 52, DUNGEON, 22)
    m.room(3, 3, 8, 7)                               # arrival
    m.room(11, 5, 4, 2)
    m.room(15, 3, 12, 10)                            # ossuary
    m.room(6, 10, 2, 5)
    m.room(3, 15, 11, 10)                            # guard hall
    m.room(20, 13, 2, 4)
    m.room(14, 19, 3, 2)
    m.room(17, 17, 16, 12)                           # great hall
    m.room(33, 21, 4, 2)
    m.room(37, 15, 13, 14, HAZARD)                   # slime cavern
    m.room(27, 7, 4, 2)
    m.room(31, 3, 12, 9)                             # blade hall
    m.room(39, 12, 2, 3)
    m.room(24, 29, 2, 2)
    m.room(17, 31, 16, 10)                           # library
    m.room(13, 35, 4, 2)
    m.room(3, 30, 10, 12)                            # prison
    m.room(33, 35, 4, 2)
    m.room(37, 31, 12, 11)                           # treasury
    m.room(24, 41, 2, 2)
    m.room(18, 43, 14, 7)                            # last stand
    m.room(32, 46, 3, 2)
    m.room(35, 43, 8, 7)                             # exit
    m.room(6, 26, 5, 3)                              # secret 1
    m.room(44, 6, 5, 5)                              # secret 2
    # slime cavern: islands
    m.rect(FLOOR, 37, 20, 2, 4)
    m.rect(FLOOR, 38, 15, 4, 2)
    m.rect(FLOOR, 40, 21, 2, 2); m.rect(FLOOR, 40, 18, 2, 2); m.rect(FLOOR, 43, 21, 2, 2)
    m.rect(FLOOR, 43, 17, 3, 3); m.rect(FLOOR, 43, 24, 2, 2); m.rect(FLOOR, 46, 24, 3, 4)
    m.rect(FLOOR, 38, 26, 4, 3); m.rect(FLOOR, 40, 24, 2, 1)

    m.put(PILLAR, (20, 20), (29, 20), (20, 25), (29, 25), (6, 18), (10, 18), (6, 22), (10, 22),
          (18, 6), (23, 6), (18, 10), (23, 10), (40, 34), (45, 34), (40, 38), (45, 38), (21, 46), (28, 46))
    m.rect(WATER, 23, 21, 4, 4)                      # flooded middle of the great hall
    m.rect(PILLAR, 19, 34, 4, 1); m.rect(PILLAR, 27, 34, 4, 1); m.rect(PILLAR, 19, 37, 4, 1); m.rect(PILLAR, 27, 37, 4, 1)
    for y in (32, 35, 38):                           # cells
        m.rect("#", 6, y - 1 if y > 32 else y + 1, 3, 1)

    m.door(6, 12, 2, "x")
    m.door(24, 30, 2, "x", "silver")
    m.door(35, 35, 2, "y", targetname="treasury")
    m.door(24, 42, 2, "x", "gold")
    m.door(33, 46, 2, "y", qdc_group=6)
    m.switch(4, 40, "treasury", "Chains rattle: the treasury is open")
    m.key("silver", 47, 26.5)
    m.key("gold", 47, 40)
    m.cracked((8, 25), (43, 8))
    m.spikes(20, 14, 2, 2)
    m.spikes(14, 35, 2, 2)
    m.spikes(42, 35, 2, 3)
    m.blade(34, 7); m.blade(38, 5, 200); m.blade(38.5, 9, -190)
    m.blade(9.5, 40, 150)

    m.set_start(6, 5)
    m.set_exit(39, 46)
    m.checkpoint(18, 28)
    m.checkpoint(28, 40)

    m.monsters(ZOMBIE, (17, 8), (21, 5), (25, 9), (21, 11), (25, 4))
    m.monsters(KNIGHT, (5, 20), (8, 20), (11, 23), (5, 23))
    m.monsters(DOG, (12, 16), (4, 16))
    m.monsters(KNIGHT, (22, 26), (27, 19), (31, 27))
    m.monsters(OGRE, (25, 27))
    m.monsters(ZOMBIE, (18, 18), (31, 18), (24, 23))
    m.monsters(SCRAG, (44, 18), (47, 25), (39, 27))
    m.monsters(OGRE, (41, 4))
    m.monsters(KNIGHT, (41, 10), (36, 10))
    m.monsters(SCRAG, (18, 39), (31, 39), (25, 36))
    m.monsters(KNIGHT, (20, 32), (29, 32))
    m.monsters(OGRE, (24.5, 39))
    m.monsters(ZOMBIE, (4, 32), (7, 35), (4, 35), (7, 39), (11, 32), (11, 38))
    m.monsters(OGRE, (46, 36), qdc_elite=1)
    m.monsters(KNIGHT, (39, 40), (47, 32), (39, 32))
    m.monsters(HELLKNIGHT, (25, 47), qdc_elite=1, qdc_group=6)
    m.monsters(OGRE, (20, 48), (29.5, 48), qdc_group=6)
    m.monsters(KNIGHT, (23, 45), (27, 45), qdc_group=6)
    m.monsters(SCRAG, (19, 44), (30, 44), qdc_group=6)

    m.pickup(POTION, 9, 8); m.pickup(POTION, 31, 28); m.pickup(POTION, 4, 41); m.pickup(POTION, 19, 40)
    m.pickup(ROCKETS, 25, 12, count=5); m.pickup(ROCKETS, 42, 11, count=4); m.pickup(NAILS, 13, 24, count=50)
    m.pickup(ITEM, 44, 18, 0, rare=1); m.pickup(ITEM, 39, 28, 0, rare=1)
    m.pickup(ITEM, 38, 41, 0, rare=1); m.pickup(GOLD, 46, 41, count=90); m.pickup(GOLD, 48, 41, count=90)
    m.pickup(ITEM, 8, 28, AMULET, rare=2, pedestal=True); m.pickup(ROCKETS, 6, 27, count=5)
    m.pickup(ITEM, 46, 8, RING, rare=2, pedestal=True); m.pickup(ITEM, 48, 9, NAILGUN); m.pickup(NAILS, 48, 7, count=80)

    m.scatter(3, 3, 8, 7, 3, 1, 2)
    m.scatter(15, 3, 12, 10, 2, 1, 5)
    m.scatter(3, 15, 11, 10, 4, 1, 2)
    m.scatter(17, 17, 16, 12, 5, 3, 3)
    m.scatter(31, 3, 12, 9, 3, 1, 1)
    m.scatter(17, 31, 16, 10, 2, 1, 3)
    m.scatter(3, 30, 10, 12, 2, 1, 2)
    m.scatter(37, 31, 12, 11, 3, 2, 4)
    m.scatter(18, 43, 14, 7, 2, 3, 2)
    m.scatter(35, 43, 8, 7, 2, 0, 3)
    m.swarm(15, 3, 12, 10, 6, ZOMBIE, KNIGHT)
    m.swarm(3, 15, 11, 10, 7, KNIGHT, KNIGHT, DOG)
    m.swarm(17, 17, 16, 12, 9, KNIGHT, ZOMBIE)
    m.swarm(31, 3, 12, 9, 4, KNIGHT)
    m.swarm(17, 31, 16, 10, 6, KNIGHT, ZOMBIE)
    m.swarm(3, 30, 10, 12, 6, ZOMBIE)
    m.swarm(37, 31, 12, 11, 5, KNIGHT)
    m.named(BROTHER_ASH, 8, 23)
    m.named(SISTER_HOLLOW, 9.5, 36)
    m.named(DROWNED_KING, 43, 38)
    m.pickup(ITEM, 7, 28, GEM); m.pickup(ITEM, 47, 9, GEM); m.pickup(ITEM, 48, 38, GEM)
    for x in (18, 20, 22, 27, 29, 31):               # bookshelves
        px, py, _ = m.pos(x, 40.5)
        m.detail.append(box(px - 56, py - 22, 0, px + 56, py, 112, "dun_books"))
    return m


# ---------------------------------------------------------------------------
def e3():
    """Three wings around a blood pool, in any order. Each opens one gate."""
    m = Level("qdc_e3", 3, "The Flesh Temple", 52, 47, FLESH, 33)
    m.room(22, 2, 8, 6)                              # arrival
    m.room(25, 8, 2, 3)
    m.room(17, 11, 18, 14)                           # nave
    m.room(13, 17, 4, 2)
    m.room(2, 11, 11, 13)                            # west wing: the pit
    m.room(35, 17, 4, 2)
    m.room(39, 10, 11, 15, HAZARD)                   # east wing: blood lake
    m.room(30, 4, 15, 2); m.room(43, 6, 2, 4)        # side way from arrival
    m.room(6, 24, 2, 5)
    m.room(4, 29, 18, 10)                            # north wing
    m.room(19, 25, 2, 4)
    m.room(29, 25, 2, 8)                             # the three gates
    m.room(24, 33, 19, 11)                           # sanctum
    m.room(43, 38, 2, 2)
    m.room(45, 35, 6, 8)                             # exit
    m.room(14, 12, 2, 4)                             # secret 1
    m.room(9, 40, 7, 5)                              # secret 2
    m.room(15, 2, 6, 5)                              # secret 3

    m.rect(HAZARD, 23, 16, 6, 4); m.rect(FLOOR, 25, 17, 2, 2)
    m.put(PILLAR, (20, 14), (31, 14), (20, 21), (31, 21), (28, 36), (38, 36), (28, 41), (38, 41),
          (8, 32), (13, 32), (18, 32), (8, 36), (13, 36), (18, 36), (5, 14), (9, 14), (5, 20), (9, 20))
    # blood lake islands
    m.rect(FLOOR, 39, 16, 2, 4); m.rect(FLOOR, 42, 10, 4, 2); m.rect(ALT, 43, 13, 2, 2)
    m.rect(ALT, 42, 17, 2, 2); m.rect(ALT, 45, 17, 2, 2); m.rect(ALT, 45, 20, 2, 2); m.rect(FLOOR, 42, 22, 6, 3)
    m.rect(ALT, 48, 17, 2, 2); m.rect(METAL, 25, 11, 2, 5); m.rect(METAL, 29, 20, 2, 5)

    m.door(29, 26, 2, "x", targetname="gate_w")
    m.door(29, 28, 2, "x", targetname="gate_e")
    m.door(29, 30, 2, "x", targetname="gate_n")
    m.door(43, 38, 2, "y", qdc_group=7)
    m.switch(4, 17, "gate_w", "The first gate of flesh parts")
    m.switch(44.5, 23.5, "gate_e", "The gate of blood parts")
    m.switch(11, 37, "gate_n", "The gate of bone parts")
    m.cracked((13, 14), (12, 39), (21, 4))
    m.spikes(14, 17, 2, 2); m.spikes(6, 25, 2, 2); m.spikes(43, 7, 2, 2)
    m.spikes(32, 38, 3, 2)
    m.blade(11, 34, 170); m.blade(16, 34, -170)

    m.set_start(25, 3)
    m.set_exit(47.5, 38.5)
    m.checkpoint(33, 23)
    m.checkpoint(26, 34)

    m.monsters(FIEND, (22, 22), (29, 13))
    m.monsters(SPAWN, (19, 13), (33, 19), (24, 22))
    m.monsters(SCRAG, (32, 13), (19, 23))
    m.monsters(FIEND, (4, 13), (10, 21), (4, 22))
    m.monsters(HELLKNIGHT, (7, 17))
    m.monsters(SPAWN, (36, 5), (40, 5))
    m.monsters(SCRAG, (45, 21), (43, 18), (49, 18))
    m.monsters(HELLKNIGHT, (43, 23), (47, 23))
    m.monsters(VORE, (11, 31))
    m.monsters(HELLKNIGHT, (6, 34), (20, 34))
    m.monsters(SCRAG, (6, 37), (16, 37), (20, 30))
    m.monsters(FIEND, (15, 30))
    m.named(THRICE_CROWNED, 34, 41, qdc_group=7)
    m.monsters(VORE, (26, 42), (41, 42), qdc_group=7)
    m.monsters(HELLKNIGHT, (31, 39), (37, 39), qdc_group=7)
    m.monsters(SPAWN, (26, 37), (41, 36), qdc_group=7)

    m.pickup(POTION, 28, 3); m.pickup(POTION, 11, 12); m.pickup(POTION, 40, 19); m.pickup(POTION, 5, 38); m.pickup(POTION, 30, 34)
    m.pickup(ROCKETS, 18, 24, count=5); m.pickup(ROCKETS, 20, 38, count=5); m.pickup(NAILS, 34, 12, count=60)
    m.pickup(ITEM, 48.5, 17.5, 0, rare=2); m.pickup(ITEM, 25.5, 17.5, 0, rare=1, pedestal=True)
    m.pickup(ITEM, 14.5, 14, ROCKET_LAUNCHER, rare=1, pedestal=True); m.pickup(ROCKETS, 14, 12, count=8)
    m.pickup(ITEM, 12, 42, 0, rare=2, pedestal=True); m.pickup(GOLD, 10, 43, count=150); m.pickup(ROCKETS, 14, 43, count=8)
    m.pickup(ITEM, 17, 4, GRENADE_LAUNCHER, rare=1, pedestal=True); m.pickup(ROCKETS, 16, 3, count=6)

    m.scatter(22, 2, 8, 6, 2, 2, 2)
    m.scatter(17, 11, 18, 14, 3, 2, 6)
    m.scatter(2, 11, 11, 13, 2, 2, 4)
    m.scatter(4, 29, 18, 10, 3, 3, 4)
    m.scatter(24, 33, 19, 11, 1, 4, 5)
    m.scatter(45, 35, 6, 8, 1, 0, 3)
    m.swarm(17, 11, 18, 14, 9, KNIGHT, ZOMBIE, SPAWN)
    m.swarm(2, 11, 11, 13, 7, KNIGHT, ZOMBIE)
    m.swarm(4, 29, 18, 10, 9, KNIGHT, SCRAG, ZOMBIE)
    m.swarm(24, 33, 19, 11, 6, KNIGHT, ZOMBIE)
    m.named(VEXETH, 26, 22.5)
    m.named(PALE_THIRST, 7, 21.5)
    m.named(WEEPING_WIDOW, 15.5, 35.5)
    m.pickup(ITEM, 14.5, 13, GEM); m.pickup(ITEM, 10, 42, GEM); m.pickup(ITEM, 18, 5, GEM); m.pickup(ITEM, 43, 24, GEM)
    for x, y in ((21.5, 25), (26, 25), (7, 24.4), (33, 44)):   # watching eyes
        if m.solid(int(x), int(y)):
            px, py, _ = m.pos(x, y - 0.5)
            m.detail.append(box(px - 24, py - 6, 60, px + 24, py, 108, "fle_eye", scale=0.75))
    return m


# ---------------------------------------------------------------------------
def e4():
    """Jump the causeway or walk the long way; gold key; then the boss."""
    m = Level("qdc_e4", 4, "The Molten Deep", 52, 48, LAVA, 44)
    m.room(3, 3, 8, 7)                               # arrival
    m.room(6, 10, 2, 2)
    m.room(2, 12, 13, 16, HAZARD)                    # causeway
    m.room(11, 5, 4, 2)
    m.room(15, 3, 14, 11)                            # foundry
    m.room(20, 14, 2, 3)
    m.room(18, 17, 11, 10)                           # forge
    m.room(15, 24, 3, 2)
    m.room(8, 28, 2, 3)
    m.room(3, 31, 12, 8)                             # hall of ogres
    m.room(15, 34, 4, 2)
    m.room(19, 31, 8, 8)                             # last rest
    m.room(27, 34, 3, 2)
    m.room(30, 25, 19, 20)                           # the furnace
    m.room(30, 8, 5, 5)                              # secret 1
    m.room(20, 40, 6, 5)                             # secret 2

    m.rect(FLOOR, 5, 12, 4, 2)
    m.rect(ALT, 6, 15, 2, 2); m.rect(ALT, 3, 15, 2, 2); m.rect(ALT, 9, 15, 2, 2); m.rect(ALT, 9, 18, 2, 2)
    m.rect(ALT, 6, 18, 2, 1); m.rect(ALT, 6, 20, 2, 2); m.rect(ALT, 12, 18, 2, 3); m.rect(ALT, 9, 21, 2, 2)
    m.rect(FLOOR, 5, 24, 10, 4); m.rect(ALT, 3, 18, 2, 3)
    m.rect(HAZARD, 19, 7, 5, 3); m.rect(PILLAR, 21, 8, 1, 1)
    m.rect(HAZARD, 22, 20, 3, 4)
    m.put(PILLAR, (17, 5), (26, 5), (17, 11), (26, 11), (6, 33), (11, 33), (6, 36), (11, 36))
    # the furnace: the pit the boss stands in, and pools round the edge
    m.rect(HAZARD, 37, 33, 5, 5)
    for x, y in ((31, 26), (46, 26), (31, 42), (46, 42)):
        m.rect(HAZARD, x, y, 2, 2)
    m.put(PILLAR, (34, 29), (44, 29), (34, 41), (44, 41))

    m.door(17, 34, 2, "y", "gold")
    m.door(28, 34, 2, "y")
    m.key("gold", 12.5, 19)
    m.cracked((29, 10), (22, 39))
    m.spikes(20, 15, 2, 2); m.spikes(8, 29, 2, 1)
    m.blade(22, 5, 180); m.blade(26, 22, 190)

    m.set_start(6, 5)
    m.set_exit(39.5, 42)
    m.ents[-2][2]["targetname"] = "boss_dead"
    m.checkpoint(7, 25.6)
    m.checkpoint(23, 36.5)

    m.monsters(HELLKNIGHT, (18, 9), (25, 12))
    m.monsters(OGRE, (22, 12), (27, 8))
    m.monsters(FIEND, (20, 25), (27, 25))
    m.monsters(VORE, (26, 18))
    m.monsters(SCRAG, (4, 16), (10, 16), (10, 22), (4, 20))
    m.monsters(OGRE, (13, 26))
    m.monsters(SPAWN, (19, 19), (20, 20))
    m.monsters(OGRE, (4, 37), (13, 32), (8, 37))
    m.monsters(HELLKNIGHT, (9, 35), qdc_elite=1)
    m.monsters(SHAMBLER, (13, 37))
    m.monsters(FIEND, (32, 40), (47, 40), targetname="boss_wave1")
    m.monsters(FIEND, (32, 30), (47, 30), targetname="boss_wave2")
    m.monsters(HELLKNIGHT, (39, 43.4), targetname="boss_wave2")

    bx, by, _ = m.pos(39, 35)
    lx, ly, _ = m.pos(39, 30)
    m.ents.append(("qdc_boss", (bx, by, -56), dict(targetname="boss", target="boss_dead", qdc_pos=f"{lx:g} {ly:g} 24", angle=270)))
    m.ents.append(("qdc_trigger", m.pos(32, 34.5, 24), dict(target="boss", height=130)))
    m.ents.append(("light", (bx, by, 150), dict(light=500, _color="1 0.4 0.1")))
    for x, y in ((35, 32), (43, 32), (39, 40)):
        b = [box(-18, -18, 0, 18, 18, 14, "qdc_metal"), box(-9, -9, 14, 9, 9, 76, "qdc_pylon"), box(-14, -14, 76, 14, 14, 92, "qdc_metal")]
        m.brush_ent("qdc_pylon", x, y, 0, b)
        px, py, _ = m.pos(x, y)
        m.ents.append(("light", (px, py - 30, 100), dict(light=260, _color="0.5 0.6 1")))

    m.pickup(POTION, 9, 4); m.pickup(POTION, 16, 12); m.pickup(POTION, 25, 32); m.pickup(POTION, 25, 34, count=1)
    m.pickup(POTION, 31, 34); m.pickup(POTION, 47, 35)
    m.pickup(ROCKETS, 27, 12, count=6); m.pickup(ROCKETS, 20, 32, count=6); m.pickup(ROCKETS, 40, 27, count=5)
    m.pickup(NAILS, 24, 32, count=80); m.pickup(ITEM, 3.5, 15.5, 0, rare=1)
    m.pickup(ITEM, 32, 10, 0, rare=2, pedestal=True); m.pickup(ROCKETS, 33, 11, count=8)
    m.pickup(ITEM, 22.5, 42, ROCKET_LAUNCHER, rare=2, pedestal=True); m.pickup(ROCKETS, 21, 43, count=10); m.pickup(POTION, 24, 43)

    m.scatter(3, 3, 8, 7, 3, 1, 2)
    m.scatter(15, 3, 14, 11, 4, 3, 2)
    m.scatter(18, 17, 11, 10, 3, 2, 2)
    m.scatter(3, 31, 12, 8, 2, 3, 3)
    m.scatter(19, 31, 8, 8, 3, 0, 3)
    m.scatter(30, 25, 19, 20, 0, 4, 6)
    m.swarm(15, 3, 14, 11, 9, KNIGHT, GRUNT, DOG)
    m.swarm(18, 17, 11, 10, 7, KNIGHT, SPAWN)
    m.swarm(5, 24, 10, 4, 4, KNIGHT)
    m.swarm(3, 31, 12, 8, 7, KNIGHT, ZOMBIE)
    m.swarm(30, 25, 19, 6, 6, KNIGHT, ZOMBIE)
    m.named(LORD_CINDER, 25, 5.5)
    m.named(GASH, 21, 24.6)
    m.named(CHOIRMASTER, 8.5, 34.6)
    m.pickup(ITEM, 33, 9, GEM); m.pickup(ITEM, 24, 41, GEM)
    return m


def main():
    root = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
    os.makedirs(os.path.join(root, "qdc", "data", "maps"), exist_ok=True)
    for make in (village, e1, e2, e3, e4):
        m = make()
        if len(sys.argv) > 1 and m.name not in sys.argv[1:]:
            continue
        m.check()
        m.build()
        m.write(os.path.join(root, "maps", m.name + ".map"), os.path.join(root, "qdc", "data", "maps", m.name + ".txt"))


if __name__ == "__main__":
    main()
