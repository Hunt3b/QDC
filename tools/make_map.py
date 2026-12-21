#!/usr/bin/env python3
"""Write maps/qdc_arena.map as a plain Quake .map file. It holds two areas:

  - the village (east): where you start, pick a class at a shrine, and take the portal
  - the crypt (the test room, centred on 0,0): enemies, loot and traps, plus a portal back

Built from code so it's easy to tweak sizes. You can also open the .map in
TrenchBroom and edit it by hand from then on.

Usage:
    python tools/make_map.py maps/qdc_arena.map
"""
import sys

W, D, H = 1408, 1088, 224        # inside width (x), depth (y), height (z)
T = 32                           # wall thickness

brushes = []   # (list of brushes) for worldspawn
entities = []  # (classname, origin, extra keys)
brush_ents = []  # (classname, keys, list of brushes): moving things like the blades


def box_faces(x1, y1, z1, x2, y2, z2, tex):
    saved = len(brushes)
    box(x1, y1, z1, x2, y2, z2, tex)
    return brushes.pop(saved)


def box(x1, y1, z1, x2, y2, z2, tex="qdc_wall", top=None, bottom=None):
    """Axis-aligned box brush. Faces in TrenchBroom's standard order."""
    top = top or tex
    bottom = bottom or tex
    f = lambda a, b, c, t: f"( {a[0]} {a[1]} {a[2]} ) ( {b[0]} {b[1]} {b[2]} ) ( {c[0]} {c[1]} {c[2]} ) {t} 0 0 0 1 1"
    faces = [
        f((x1, y1, z1), (x1, y1 + 1, z1), (x1, y1, z1 + 1), tex),        # -X
        f((x1, y1, z1), (x1, y1, z1 + 1), (x1 + 1, y1, z1), tex),        # -Y
        f((x1, y1, z1), (x1 + 1, y1, z1), (x1, y1 + 1, z1), bottom),     # -Z
        f((x2, y2, z2), (x2, y2 + 1, z2), (x2 + 1, y2, z2), top),        # +Z
        f((x2, y2, z2), (x2 + 1, y2, z2), (x2, y2, z2 + 1), tex),        # +Y
        f((x2, y2, z2), (x2, y2, z2 + 1), (x2, y2 + 1, z2), tex),        # +X
    ]
    brushes.append(faces)


def ent(classname, origin, **keys):
    entities.append((classname, origin, keys))


def shell(x0, y0, x1, y1, h, floor_tex, wall_tex, ceil_tex):
    box(x0 - T, y0 - T, -T, x1 + T, y1 + T, 0, wall_tex, top=floor_tex)
    box(x0 - T, y0 - T, h, x1 + T, y1 + T, h + T, ceil_tex, bottom=ceil_tex)
    box(x0 - T, y0 - T, 0, x0, y1 + T, h, wall_tex)
    box(x1, y0 - T, 0, x1 + T, y1 + T, h, wall_tex)
    box(x0, y0 - T, 0, x1, y0, h, wall_tex)
    box(x0, y1, 0, x1, y1 + T, h, wall_tex)


VX, VY = 2700, 0                       # village centre
VW, VD, VH = 1536, 1152, 288


def build_village():
    x0, y0, x1, y1 = VX - VW // 2, VY - VD // 2, VX + VW // 2, VY + VD // 2
    shell(x0, y0, x1, y1, VH, "qdc_cobble", "qdc_rock", "qdc_rock")

    # Four houses with plank walls and tiled roofs
    for hx in (VX - 560, VX + 560):
        for hy in (VY - 330, VY + 300):
            box(hx - 112, hy - 96, 0, hx + 112, hy + 96, 144, "qdc_wood", top="qdc_roof")
            box(hx - 128, hy - 112, 144, hx + 128, hy + 112, 160, "qdc_roof")

    # A well in the square, off to one side so the road north stays clear
    box(VX - 300, VY - 200, 0, VX - 220, VY - 120, 36, "qdc_rock", top="qdc_metal")

    # Four class shrines: pedestals with a statue on each (drawn by the game)
    for i, sx in enumerate((VX - 330, VX - 110, VX + 110, VX + 330)):
        box(sx - 40, VY + 80, 0, sx + 40, VY + 160, 16, "qdc_wall2", top="qdc_trim")
        ent("qdc_shrine", (sx, VY + 120, 40), qdc_class=i + 1)
        col = ["0.6 0.75 1", "1 0.25 0.2", "0.75 0.4 1", "0.4 1 0.4"][i]
        ent("light", (sx, VY + 60, 96), light=260, _color=col)

    # The portal to the crypt: an arch at the north end with a flesh floor
    px, py = VX, y1 - 110
    box(px - 120, py - 40, 0, px - 80, py + 40, 200, "qdc_wall2", top="qdc_trim")
    box(px + 80, py - 40, 0, px + 120, py + 40, 200, "qdc_wall2", top="qdc_trim")
    box(px - 120, py - 40, 200, px + 120, py + 40, 232, "qdc_wall2", top="qdc_trim")
    box(px - 72, py - 64, 0, px + 72, py + 64, 2, "qdc_portal")
    ent("qdc_portal", (px, py, 28), qdc_zone=1, qdc_pos="0 -360 24")
    ent("light", (px, py - 80, 120), light=300, _color="0.8 0.3 1")

    ent("info_player_start", (VX, y0 + 140, 24), angle=90)
    ent("info_player_start", (VX - 80, y0 + 140, 24), angle=90)
    ent("info_player_start", (VX + 80, y0 + 140, 24), angle=90)
    ent("info_player_start", (VX, y0 + 220, 24), angle=90)

    # Warm lanterns
    for lx in range(x0 + 192, x1, 384):
        for ly in range(y0 + 160, y1, 320):
            ent("light", (lx, ly, VH - 64), light=360, _color="1 0.8 0.55")


def build():
    x0, y0 = -W // 2, -D // 2
    x1, y1 = W // 2, D // 2

    # Shell: floor, ceiling, four walls
    shell(x0, y0, x1, y1, H, "qdc_floor", "qdc_wall", "qdc_ceil")

    # Four big pillars: things to fight around, and to test the wall cut-away
    for px in (-384, 384):
        for py in (-256, 256):
            box(px - 40, py - 40, 0, px + 40, py + 40, H, "qdc_wall2", top="qdc_trim")

    # A broken half-height wall across the middle with a gap in it
    box(-256, -16, 0, -64, 16, 96, "qdc_wall", top="qdc_trim")
    box(64, -16, 0, 256, 16, 96, "qdc_wall", top="qdc_trim")

    # A low dais at the north end (16 units: low enough to walk onto)
    box(-224, y1 - 224, 0, 224, y1, 16, "qdc_dais", top="qdc_dais")

    # Where players appear in the crypt (portal arrival and respawns)
    ent("qdc_dungeon_start", (0, y0 + 160, 24), angle=90)
    ent("qdc_dungeon_start", (-96, y0 + 160, 24), angle=90)
    ent("qdc_dungeon_start", (96, y0 + 160, 24), angle=90)
    ent("qdc_dungeon_start", (0, y0 + 256, 24), angle=90)

    # Portal back to the village, in the south-west corner
    box(x0 + 80, y0 + 48, 0, x0 + 208, y0 + 176, 2, "qdc_portal")
    ent("qdc_portal", (x0 + 144, y0 + 112, 28), qdc_zone=0, qdc_pos=f"{VX} {VY - VD // 2 + 260} 24")
    ent("light", (x0 + 144, y0 + 112, 100), light=200, _color="0.6 0.75 1")

    # Spike floor traps: a metal grate that's 2 units high, with the trap on top
    for (cx, cy, sw, sd) in [(-560, 0, 160, 192), (0, 216, 192, 128)]:
        box(cx - sw // 2, cy - sd // 2, 0, cx + sw // 2, cy + sd // 2, 2, "qdc_grate")
        ent("qdc_trap_spikes", (cx, cy, 2), qdc_size=f"{sw} {sd} 0")

    # Spinning blades. Their brushes are built around the map origin and the
    # game moves them to qdc_pos.
    for (bx, by, spd) in [(480, 0, 220), (230, -300, -260)]:
        blade = [box_faces(-12, -12, 0, 12, 12, 28, "qdc_metal"),
                 box_faces(-100, -5, 14, 100, 5, 22, "qdc_metal")]
        brush_ents.append(("qdc_trap_blade", {"qdc_pos": f"{bx} {by} 0", "speed": spd}, blade))
        box(bx - 20, by - 20, 0, bx + 20, by + 20, 2, "qdc_grate")

    build_village()

    # Enemy spawn points around the edges
    for (sx, sy) in [(x0 + 96, y1 - 96), (x1 - 96, y1 - 96), (0, y1 - 112),
                     (x0 + 96, 0), (x1 - 96, 0), (x0 + 96, y0 + 320), (x1 - 128, y0 + 96)]:
        ent("qdc_enemy_spawn", (sx, sy, 24))

    # Lighting: dim fill light plus warm torches by the walls and a red glow on the dais
    for lx in range(x0 + 192, x1, 384):
        for ly in range(y0 + 192, y1, 352):
            ent("light", (lx, ly, H - 48), light=420, _color="0.95 0.9 0.85")
    for (tx, ty) in [(x0 + 24, -256), (x0 + 24, 256), (x1 - 24, -256), (x1 - 24, 256),
                     (-320, y0 + 24), (320, y0 + 24), (-320, y1 - 24), (320, y1 - 24)]:
        ent("light", (tx, ty, 120), light=300, _color="1 0.55 0.25", style=1)
    ent("light", (0, y1 - 112, 64), light=300, _color="1 0.15 0.1")


def write(path):
    out = ['// QDC phase 1 test room. Generated by tools/make_arena.py', '{',
           '"classname" "worldspawn"', '"wad" "qdc.wad"', '"_minlight" "64"',
           '"message" "QDC"']
    for faces in brushes:
        out.append("{")
        out.extend(faces)
        out.append("}")
    out.append("}")
    for classname, keys, bl in brush_ents:
        out.append("{")
        out.append(f'"classname" "{classname}"')
        for k, v in keys.items():
            out.append(f'"{k}" "{v}"')
        for faces in bl:
            out.append("{")
            out.extend(faces)
            out.append("}")
        out.append("}")
    for classname, origin, keys in entities:
        out.append("{")
        out.append(f'"classname" "{classname}"')
        out.append(f'"origin" "{origin[0]} {origin[1]} {origin[2]}"')
        for k, v in keys.items():
            out.append(f'"{k}" "{v}"')
        out.append("}")
    open(path, "w").write("\n".join(out) + "\n")
    print(f"wrote {path}: {len(brushes)} brushes, {len(entities)} entities")


if __name__ == "__main__":
    build()
    write(sys.argv[1] if len(sys.argv) > 1 else "maps/qdc_arena.map")
