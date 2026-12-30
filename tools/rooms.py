"""The room pieces that random levels are made of.

Each theme becomes one map file holding a "kit": about two dozen rooms and
the wall sections, doors, crates and so on that go between them, all as
separate brush models. When a level starts, src/ssqc/generate.qc deals the
rooms out onto a grid and never the same way twice.

Every room fills one 16 x 16 tile cell. Its outer ring is wall; the middle ten
tiles of each side are separate pieces, so a side can be closed, have a
doorway, or be open to the next room. The drawings below are the 14 x 14
tiles inside the ring, seen from above (north at the top):

  .  floor      ,  other floor    =  metal or path    #  wall      O  pillar
  ~  acid, blood or lava          w  shallow water    m  low wall to jump over
  1 to 5  steps, 16 units each; 5 is an upper floor, 80 up
  a to d  steps going down; d is a sunken floor, 64 down
  L  lift from the floor to an upper floor (2 x 2 tiles)      l  from a sunken floor up to the floor
  n  bridge over a pit    v  bridge over a sunken floor    u  bridge at 80 up, over a pit
  P  the spot for something special

Doorways are in the middle of each side, so those tiles must stay open, and
you must be able to walk between all four without jumping. make_levels.py
checks that.
"""
from collections import deque

import math
import re
import passages
import shapes
from qmap import ALT, FLOOR, HAZARD, HOUSE, METAL, PILLAR, RAISED, SOLID, TILE, WATER, Level, box, octagon, prism

CELL = 16
Z_SHIFT = 2048          # room models carry their origin this far down: the wall shader knows them by it
UP_SHIFT = 2140         # ... and raised floors this far
IN_SHIFT = 2170         # ... and the walls that stand inside a room this far

LAYOUTS = {
"hall": """
..............
..............
..O..O..O..O..
..............
..............
..O...==...O..
......=P......
..............
..O...==...O..
..............
..............
..O..O..O..O..
..............
..............""",
"pool": """
..............
..............
..............
...~~~~~~~~...
...~,,,,,,~...
...~,,,,,,~...
...~,,,P,,~...
...~,,,,,,~...
...~,,,,,,~...
...~,,,,,,~...
...~~~~~~~~...
..............
..............
..............""",
"nooks": """
..............
..............
..###....###..
..#........#..
..#........#..
......==......
.....==P=.....
.....====.....
......==......
..#........#..
..#........#..
..###....###..
..............
..............""",
"altar": """
..............
.O..........O.
..............
...11111111...
...12222221...
...12222221...
...122=P221...
...12222221...
...12222221...
...11111111...
..............
..............
.O..........O.
..............""",
"trenches": """
..............
..............
..~~......~~..
..~~......~~..
..~~..==..~~..
......==......
...O..=P..O...
......==......
..~~..==..~~..
..~~......~~..
..~~......~~..
..~~......~~..
..............
..............""",
"maze": """
..............
.####....####.
.#..........#.
.#..##..##..#.
.#..#....#..#.
....#.......#.
......P.......
.........#....
.#..#....#..#.
.#..##..##..#.
.#..........#.
.####....####.
..............
..............""",
"islands": """
..............
..............
..~~~~~~~~~~..
..~,,~,,~,,~..
..~,,~,,~,,~..
..~~~~~~~~~~..
..~,,~,,~,,~..
..~,,~P,~,,~..
..~~~~~~~~~~..
..~,,~,,~,,~..
..~,,~,,~,,~..
..~~~~~~~~~~..
..............
..............""",
"cells": """
..............
.###......###.
.#..........#.
.#..........#.
.###......###.
..............
......P.......
..............
.###......###.
.#..........#.
.#..........#.
.###......###.
..............
..............""",
"colonnade": """
..............
..O..O..O..O..
..............
..O..O..O..O..
..............
..............
.====.=P.====.
.====....====.
..............
..............
..O..O..O..O..
..............
..O..O..O..O..
..............""",
"flooded": """
ww..........ww
ww..........ww
..wwwwwwwwww..
..wwwwwwwwww..
..wwOwwwwOww..
..wwwwwwwwww..
..wwwwwPwwww..
..wwwwwwwwww..
..wwwwwwwwww..
..wwOwwwwOww..
..wwwwwwwwww..
..wwwwwwwwww..
ww..........ww
ww..........ww""",
"barricades": """
..............
..............
.mmmm....mmmm.
..............
..............
...mm....mm...
......P.......
..............
...mm....mm...
..............
..............
.mmmm....mmmm.
..............
..............""",
"blocks": """
..............
..............
..##......##..
..##......##..
..............
.....##.......
.....##.P.....
..............
..............
..............
..##.....##...
..##.....##...
..............
..............""",
"split": """
..............
..............
......P.......
..............
..............
...######.....
...######.....
..............
..............
.....######...
.....######...
..............
..............
..............""",
"terrace": """
..............
..............
..11111111....
..12222221....
..122222211...
..1222P2211...
..122222211...
..12222221....
..11111111....
..............
..........O...
...O..........
..............
..............""",
"arena": """
##..........##
#............#
..............
..............
..............
..............
......P.......
..............
..............
..............
..............
..............
#............#
##..........##""",
"canal": """
..............
..............
..............
~~~~~..~~~~~~.
..............
..............
......P.......
..............
..............
..............
.~~~~~~..~~~~~
..............
..............
..............""",
"keep": """
..............
..............
..###.##.###..
..#........#..
..#........#..
...........#..
..#...P....#..
..#.........#.
..#........#..
..#........#..
..###....###..
..............
..............
..............""",
"spine": """
..............
....O....O....
..............
..~~......~~..
..~~......~~..
O............O
......P.......
..............
O............O
..~~......~~..
..~~......~~..
..............
....O....O....
..............""",
# Built for something in particular (see tools/plans.py)
"nave": """
..............
.O..111111..O.
....122221....
.O..122P21..O.
....122221....
.O..111111..O.
..............
.O....==....O.
......==......
.O....==....O.
......==......
.O....==....O.
..............
..............""",
"commons": """
..............
.O..........O.
..===....===..
..===....===..
..............
O............O
......==......
......=P......
O............O
..............
..===....===..
..===....===..
.O..........O.
..............""",
"crypt": """
..............
###..O..O..###
..............
..............
###..O..O..###
..............
......==......
......=P......
..............
###..O..O..###
..............
..............
###..O..O..###
..............""",
"throne": """
..............
.O..111111..O.
....122221....
....123321....
....12P321....
....122221....
.O..111111..O.
..............
......==......
.O....==....O.
......==......
......==......
.O....==....O.
..............""",
"cloister": """
..............
..O..O..O..O..
..............
..............
..O.,,,,,,.O..
....,,,,,,....
....,,,,,,....
....,,P,,,....
....,,,,,,....
..O.,,,,,,.O..
..............
..............
..O..O..O..O..
..............""",
"wards": """
..............
####......####
..............
..............
####......####
..............
......==......
......P=......
..............
####......####
..............
..............
####......####
..............""",
"well": """
..............
..O........O..
......==......
....=~~~~=....
...=~~~~~~=...
...~~~~~~~~...
..=~~~,,~~~=..
..=~~~P,~~~=..
...~~~nn~~~...
...=~~nn~~=...
....=~nn~=....
......==......
..O........O..
..............""",
# Rooms with an upstairs, or a downstairs
"towers": """
..............
..............
..5555..5555..
..5555555555..
..5555555555..
..5P55..5555..
..LL......44..
..LL......33..
..........22..
..........11..
..............
..............
..............
..............""",
"arenapit": """
..............
..............
...dddddddd...
...dOddddOd...
...dddddddd...
abcddddddddcba
abcddddPdddcba
...dddddddd...
...dOddddll...
...ddddddll...
..............
..............
..............
..............""",
"ziggurat": """
..............
.111111111111.
.122222222221.
.123333333321.
.123444444321.
.123455554321.
.123455P54321.
.123455554321.
.123444444321.
.123333333321.
.122222222221.
.111111111111.
..............
..............""",
"gantry": """
..............
..............
.1234555555LL.
.1234555555LL.
.......55.....
.......55.....
....555P555...
....5555555...
....5555555...
..............
..O........O..
..............
..............
..............""",
"perches": """
..............
.LL........LL.
.LL........LL.
.555......555.
.555......555.
..............
......P.......
..............
....~~..~~....
....~~..~~....
..............
.....5555LL...
.....5555LL...
..............""",
"quarry": """
..............
.5555.........
.55P5..dddddd.
.5555..dddddd.
..44...dddddd.
..33...ddddll.
..22...ddddll.
..11...ddcc...
.........bb...
.........aa...
..............
..O........O..
..............
..............""",
"causeway": """
..............
..............
.dddddd.ddddd.
.dddddd.ddddd.
.dddOdd.dOddd.
.lldddd.ddddd.
.llcccc.ccccd.
...bbbb.bbbb..
...aaaaPaaaa..
..............
..............
..O...==...O..
..............
..............""",
# Rooms with bridges
"span": """
..............
..............
..~~~~nn~~~~..
..~~~~nn~~~~..
..~~~~nn~~~~..
..~~~,,,,~~~..
..nnn,,,,nnn..
..nnn,P,,nnn..
..~~~,,,,~~~..
..~~~~nn~~~~..
..~~~~nn~~~~..
..~~~~nn~~~~..
..............
..............""",
"river": """
..............
..O........O..
..............
~~nn~~~~~~nn~~
~~nn~~~~~~nn~~
~~nn~~~~~~nn~~
..............
......P.......
..............
~~~~~~nn~~~~~~
~~~~~~nn~~~~~~
..............
..O........O..
..............""",
"highway": """
..............
..............
.5555~~~~5555.
.5555uuuu5555.
.5P55uuuu5555.
.5555~~~~5555.
.LL..~~~~..44.
.LL..~~~~..33.
.....nnnn..22.
.....nnnn..11.
..............
..............
..O........O..
..............""",
"catwalk": """
..............
..12345555LL..
..12345555LL..
..~~~~uu~~~~..
..~~~~uu~~~~..
..~~~~uu~~~~..
..~~~5555~~~..
..~~~55P5~~~..
..~~~5555~~~..
..~~~~uu~~~~..
..~~~~uu~~~~..
..LL55554321..
..LL55554321..
..............""",
"gorge": """
..............
..............
.dddddvvddddd.
.dddddvvddddd.
.dOdddvvdddOd.
.dddddvvccccc.
.llddd..bbbbb.
.llddd..aaaaa.
.......P......
..............
..............
..O...==...O..
..............
..............""",
}
# Rooms whose pits are chasms: how far down it is to what's at the bottom. (As far as you can see
# down one from up here: about 76 for every tile it is wide.) The kit file says it to the game.
DEEP = {"span": 230, "river": 230, "well": 250, "highway": 250, "catwalk": 230, "trenches": 130, "spine": 130}
# What comes down the walls, by what lies at the bottom
FALLS = (("*lava_void", "void_fall"), ("*lava", "lava_fall"), ("*slime_blood", "blood_fall"), ("*slime_brine", "brine_fall"), ("*slime_melt", "melt_fall"), ("*slime", "slime_fall"), ("", "water_fall"))

TALL = ("towers", "arenapit", "ziggurat", "gantry", "perches", "quarry", "causeway", "highway", "catwalk", "gorge")

# The boss's hall takes four cells. Its way in is the doorway at the bottom left.
BOSS = """
################################
################################
###..........................###
###.~~....................~~.###
###.~~....................~~.###
###..........................###
###.....O...........O........###
###..........................###
###..........................###
###..........................###
###..........................###
###..........................###
###..........~~~~~~..........###
###..........~~~~~~..........###
###..........~~~~~~..........###
###..........~~~~~~..........###
###..........~~~~~~..........###
###..........~~~~~~..........###
###..........................###
###..........................###
###..........................###
###..........................###
###.....O...........O........###
###..........................###
###.~~....................~~.###
###.~~....................~~.###
###..........................###
###..........................###
###..........................###
#######..#######################
#######..#######################
#######..#######################"""

# An open floor for the horrors that walk (src/ssqc/horrors.qc).
BOSS2 = """
################################
################################
#####~~..................~~#####
#####~~..................~~#####
###~~........======........~~###
###~~.....==........==.....~~###
###......=............=......###
###.....=..............=.....###
###....=................=....###
###...=........==........=...###
###...=......==,,==......=...###
###.........=,,,,,,=.........###
###..=.....=,,,,,,,,=.....=..###
###..=.....=,,,,,,,,=.....=..###
###..=....=,,,,,,,,,,=....=..###
###..=....=,,,,,,,,,,=....=..###
###..=.....=,,,,,,,,=.....=..###
###..=.....=,,,,,,,,=.....=..###
###.........=,,,,,,=.........###
###...=......==,,==......=...###
###...=........==........=...###
###....=................=....###
###.....=..............=.....###
###......=............=......###
###.......==........==.......###
###~~........======........~~###
###~~......................~~###
#####~~..................~~#####
#####~~..................~~#####
#######..#######################
#######..#######################
#######..#######################"""


def parse(text):
    rows = text.strip("\n").split("\n")[::-1]          # south row first
    assert all(len(r) == len(rows[0]) for r in rows) and len(rows) == len(rows[0]), text
    return rows


def under(row, x):
    """The floor beneath a P: the same as beside it."""
    return next((c for c in (row[x - 1], row[x + 1]) if c not in "~#OwLl"), FLOOR)


def skip_faces(faces, *which):
    """Give some faces of a box the texture that is never drawn. w s b t n e"""
    for f in which:
        i = "wsbtne".index(f)
        head, tail = faces[i].rsplit(") ", 1)
        faces[i] = head + ") skip " + tail.split(" ", 1)[1]
    return faces


def span(brush):
    """x1, y1, x2, y2 of a box that goes all the way down, or None."""
    n = [[float(v) for v in f.replace("(", " ").replace(")", " ").split()[:3]] for f in brush]
    return (n[0][0], n[0][1], n[3][0], n[3][1]) if n[0][2] == -112 and n[3][2] > 100 else None


class Piece(Level):
    """Part of a cell, made into one brush model with its south-west corner at 0,0."""

    def __init__(self, name, theme, number, rows, include, seed=1):
        super().__init__(name, number, name, len(rows[0]), len(rows), theme, seed)
        self.ox = self.oy = 0
        self.include = include
        self.sided = False
        self.deep = DEEP.get(name, 0)
        self.bottom = -112 if not self.deep else -self.deep - 92          # how far down its floors go
        self.falls = next(f for h, f in FALLS if theme["hazard"].startswith(h))
        self.section = ""                      # a removable wall: "x" if all of it has the same x, or "y"
        self.upper = []                        # floors above the ground, and pillars
        self.stand = []                        # walls inside the room
        self.inner = set()                     # ... and which tiles those are
        self.g = [list(r) for r in rows]
        self.special = None
        self.free = name.startswith("-")       # walls only where there is floor (passages.py)
        for y, r in enumerate(self.g):
            for x, c in enumerate(r):
                if c == "P":
                    self.special = (x, y)
                    # whatever the floor beside it is
                    r[x] = under(r, x)
                if c == "h":
                    r[x] = FLOOR

    def merge(self, keyfn):
        return super().merge(lambda x, y: keyfn(x, y) if self.include(x, y) else None)

    def edge(self, x, y):
        return (x == 0, y == 0, x == self.w - 1, y == self.h - 1)

    def jamb(self, x, y):
        """Rooms whose sides come from Kit.sides(): the ends of the wall either
        side of a side's opening aren't drawn, west, south, east, north. They
        would show from above when the opening is shut. An open side brings its own."""
        if self.section:                # and the ends of a section lie against the room's wall
            along = self.section
            return along == "y" and x == 3, along == "x" and y == 3, along == "y" and x == 12, along == "x" and y == 12
        if not self.sided:
            return (False,) * 4
        a, b = x in (0, self.w - 1), y in (0, self.h - 1)
        return b and x == 13, a and y == 13, b and x == 2, a and y == 2

    def cut(self, x, y):
        """Corners of walls that stick out into the room are cut off, so that
        steps in a wall make a slanting one. The outer ring is left alone: what
        lies behind it isn't known here. src/csqc/ceiling.qc has the same rule."""
        if not (0 < x % CELL < CELL - 1 and 0 < y % CELL < CELL - 1) or not self.include(x, y) or self.at(x, y) != SOLID:
            return None
        wall = lambda a, b: a % CELL in (0, CELL - 1) or b % CELL in (0, CELL - 1) or self.at(a, b) == SOLID
        for dx, dy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            if wall(x + dx, y) or wall(x, y + dy) or not wall(x - dx, y) or not wall(x, y - dy):
                continue
            a, b = self.at(x + dx, y), self.at(x, y + dy)
            if a in "OLlnuv" or b in "OLlnuv" or (a == "~") != (b == "~") or self.height(x + dx, y) != self.height(x, y + dy):
                continue
            return dx, dy
        return None

    def bank(self, x, y):
        """The same for the corners of pits: which corner of this one is filled in."""
        if self.at(x, y) != HAZARD or not (0 < x % CELL < CELL - 1 and 0 < y % CELL < CELL - 1):
            return None
        for dx, dy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
            if self.at(x - dx, y) in ".,=#" and self.at(x, y - dy) in ".,=#" and self.at(x + dx, y) == HAZARD and self.at(x, y + dy) == HAZARD \
                    and self.at(x - dx, y - dy) in ".,=#" and "#" != self.at(x - dx, y) and "#" != self.at(x, y - dy):
                return -dx, -dy
        return None

    def corner(self, x, y, dx, dy):
        """The triangle of a tile that has this corner in it, and the number of its long side."""
        x1, y1, _ = self.pos(x - 0.5, y - 0.5)
        p = [(x1, y1), (x1 + TILE, y1), (x1 + TILE, y1 + TILE), (x1, y1 + TILE)]
        i = {(-1, -1): 0, (1, -1): 1, (1, 1): 2, (-1, 1): 3}[dx, dy]
        return [p[i], p[(i + 1) % 4], p[(i + 3) % 4]], 1

    def corners(self):
        t, H, W = self.t, self.ceil, self.world
        for y in range(self.h):
            for x in range(self.w):
                c = self.cut(x, y)
                if c:
                    dx, dy = c
                    tex = t["wall2"] if self.noise(x, y, 3) < t.get("wall_mix", 0.3) else t["wall"]
                    pts, long = self.corner(x, y, -dx, -dy)
                    W = self.stand if (x, y) in self.inner else self.world
                    W.append(prism(pts, self.bottom, H, tex, hide=("t", "b")))
                    if self.at(x + dx, y) == HAZARD:
                        continue
                    z = self.height(x + dx, y)
                    (ax, ay), (bx, by) = pts[1], pts[2]
                    s = 3.5
                    foot = [(ax, ay), (ax + dx * s, ay + dy * s), (bx + dx * s, by + dy * s), (bx, by)]
                    if not t.get("rough"):
                        W.append(prism(foot, z, z + 14, t["trim"], hide=("b", 3)))
                    if dy < 0 and not t.get("rough"):
                        W.append(prism(foot, H - 22, H - 8, t["trim"], hide=(3,)))
                c = self.bank(x, y)
                W = self.world
                if c:
                    pts, long = self.corner(x, y, *c)
                    W.append(prism(pts, self.bottom, 0, t["side"], top=t["floor"], hide=("b", 0, 2)))

    def build(self):
        t, H, W = self.t, self.ceil, self.world
        BASE, PIT, LIQUID = (-112, -80, -20) if not self.deep else (self.bottom, -self.deep - 60, -self.deep)

        def floor_key(x, y):
            c = self.at(x, y)
            off = self.cut(x, y)
            if off:                     # the floor goes on under the angle
                return floor_key(x + off[0], y)
            if c in (SOLID, PILLAR):
                return None
            if c in "~nu":
                return ("pit",)
            if c == "v":
                return (-64, t.get("raised", t["floor2"]))
            if c in "Ll":
                return (self.height(x, y), t["trim"])
            tex = t["floor"]
            if c == ALT or (c == FLOOR and self.noise(x, y, 2) < t.get("patch", 0.14)):
                tex = t["floor2"]
            if c == METAL:
                tex = t["metal"]
            if c in RAISED:
                tex = t.get("raised", t["floor2"])
            return (self.height(x, y), tex)
        for k, x1, y1, x2, y2 in self.merge(floor_key):
            if k[0] == "pit":
                W.append(skip_faces(box(x1, y1, BASE, x2, y2, PIT, t["wall"]), *"wsbne"))
                W.append(box(x1, y1, PIT, x2, y2, LIQUID, t["hazard"]))
            else:
                # Raised floors make a second model: walls fade out as you pass
                # them, but these only where they hide you (defaultwall.glsl).
                (self.upper if k[0] > 0 else W).append(skip_faces(box(x1, y1, BASE, x2, y2, k[0], t["side"], top=k[1]), "b"))
        self.corners()
        self.chasm()
        self.spouts()
        self.decks()
        self.lips()
        self.posts()
        for k, x1, y1, x2, y2 in self.merge(lambda x, y: ("w",) if self.at(x, y) == WATER else None):
            # Only a skin, with air below it: in these models the compiler takes all liquid for rock, and leaves out
            # a bed that touches it. You are to see the bottom of what is safe.
            W.append(box(x1, y1, -8, x2, y2, -7, t.get("water", "*water_qdc")))

        free = self.free

        def shut(x, y):
            return not (0 <= x < self.w and 0 <= y < self.h) or self.at(x, y) == SOLID

        def wall_key(x, y):
            c = self.at(x, y)
            if c == PILLAR:
                return ("pillar",)
            if c != SOLID or self.cut(x, y):
                return None
            deep = not any(0 <= x + dx < self.w and 0 <= y + dy < self.h and not self.solid(x + dx, y + dy)
                           for dx in (-1, 0, 1) for dy in (-1, 0, 1)) and (free or not any(self.edge(x, y)))
            if deep and free:
                return None
            # (the middle of thick walls is filled in too: a hollow could be seen from above)
            me = (x, y) in self.inner       # (these are another model: no wall shows where the two meet)
            meets = [self.include(a, b) and self.at(a, b) == SOLID and not self.cut(a, b) and ((a, b) in self.inner) != me
                     if 0 <= a < self.w and 0 <= b < self.h else False for a, b in ((x - 1, y), (x, y - 1), (x + 1, y), (x, y + 1))]
            return ("wall", t["wall2"] if not deep and self.noise(x, y, 3) < t.get("wall_mix", 0.3) else t["wall"],
                    (shut(x - 1, y), shut(x, y - 1), shut(x + 1, y), shut(x, y + 1)) if free
                    else tuple(any(q) for q in zip(self.edge(x, y), self.jamb(x, y), meets)), me)
        for k, x1, y1, x2, y2 in self.merge(wall_key):
            if k[0] == "pillar":
                # Eight-sided, one to a tile. They go with the raised floors: solid
                # wherever they stand, and only open up right in front of the hero.
                W.append(skip_faces(box(x1, y1, BASE, x2, y2, 0, t["side"], top=t["floor"]), "b"))
                for i in range(round((x2 - x1) / TILE)):
                    for j in range(round((y2 - y1) / TILE)):
                        cx, cy = x1 + (i + .5) * TILE, y1 + (j + .5) * TILE
                        self.upper.append(prism(octagon(cx, cy, 23), 12, H - 40, t["pillar"], hide=("b", "t")))
                        self.upper.append(prism(octagon(cx, cy, 30), 0, 12, t["trim"], hide=("b",)))
                        self.upper.append(prism(octagon(cx, cy, 26), 12, 22, t["trim"], hide=("b",)))
                        self.upper.append(prism(octagon(cx, cy, 26), H - 48, H - 38, t["trim"], hide=("t",)))
                        self.upper.append(prism(octagon(cx, cy, 30), H - 38, H, t["trim"], hide=("t",)))
            else:
                # Nothing is drawn on the outsides of walls: solid rock. The
                # tops are the client's business (src/csqc/ceiling.qc).
                w, s, e, n = k[2]
                (self.stand if k[3] else W).append(skip_faces(box(x1, y1, BASE, x2, y2, H, k[1]), "b", "t", *(["n"] if n else []),
                                    *(["w"] if w else []), *(["s"] if s else []), *(["e"] if e else [])))
        for y in range(self.h):             # keep dress_walls to our own tiles
            for x in range(self.w):
                if not self.include(x, y):
                    self.no_torch.add((x, y))
        self.dress_walls()
        self.dress_sides()

    def sheet(self, x1, y, x2, low, top, deep=7):
        """Water, or whatever they have here, coming down a wall that faces south at y. Its picture goes once from the
        top to the bottom (qdc/glsl/qdc_fall.glsl), wherever model() moves it."""
        b = box(round(x1), round(y - deep), low, round(x2), round(y - 1), top, "skip")
        k = (top - low) / 128
        b[1] = re.sub(r" skip .*", f" {self.falls} 0 {(top + Z_SHIFT) / k:.3f} 0 1 {k:.5f}", b[1])
        self.detail.append(b)

    def spout(self, x1, y, x2, top, out=16):
        """Where it comes out: a black hole with a stone round it."""
        t, D = self.t, self.detail
        D.append(box(x1 - 2, y - 3, top - 26, x2 + 2, y, top, "qdc_black"))
        D.append(box(x1 - 12, y - out, top, x2 + 12, y, top + 10, t["trim"], scale=.5))
        for q in (x1 - 12, x2 + 2):
            D.append(box(q, y - out + 4, top - 32, q + 10, y, top, t["trim"], scale=.5))

    def chasm(self):
        """The deep rooms: the ground under the removable walls round them, falls down the sides that face us, and light."""
        if not self.deep:
            return
        t, W = self.t, self.world
        for y in range(self.h):
            for x in range(self.w):
                if not self.include(x, y) and any(self.at(*q) == HAZARD or self.at(*q) == "n" for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if 0 <= q[0] < self.w and 0 <= q[1] < self.h):
                    a, b, _ = self.pos(x - .5, y - .5)
                    W.append(skip_faces(box(a, b, self.bottom, a + TILE, b + TILE, -112, t["side"]), "b", "t"))
        n = 0
        for y in range(1, self.h - 1):
            x = 1
            while x < self.w - 1:
                run = 0
                while x + run < self.w - 1 and self.at(x + run, y) == HAZARD and self.at(x + run, y + 1) in ".,=5#" and self.at(x + run, y - 1) == HAZARD and not self.bank(x + run, y):
                    run += 1
                if run >= 2:
                    wide = min(run - .7, 1.3 + .5 * (n % 2))
                    mid = x + run / 2 if run < 5 else x + run * (.32 if n % 2 else .68)
                    a, b, _ = self.pos(mid - wide / 2 - .5, y + .5)
                    c = a + wide * TILE
                    a, c = round(a), round(c)
                    top = -34 if self.deep > 200 else -28
                    self.spout(a, b, c, top, 14)
                    self.sheet(a, b, c, -self.deep - 3, top - 2, 9)
                    self.ents.append(("light", ((a + c) / 2, b - 70, -self.deep * .55), dict(light=max(t["hazard_light"], 210) * 1.7, _color=t["hazard_color"])))
                    n += 1
                x += max(run, 1)
        for y in range(self.h):
            for x in range(self.w):
                if self.at(x, y) == HAZARD and (x + 2 * y) % 5 == 0:
                    px, py, _ = self.pos(x, y)
                    self.ents.append(("light", (px, py, 50 - self.deep), dict(light=max(t["hazard_light"], 190) * 1.5, _color=t["hazard_color"])))

    def spouts(self):
        """The flooded rooms fill from the two corners at the back: those walls are always there."""
        if self.free or self.w != CELL or self.t.get("water", "*water_qdc") != "*water_qdc":
            return
        for x in (1, 13):
            if any(self.at(x + i, 14) != WATER for i in (0, 1)) or any(self.at(x + i, 15) != SOLID or not self.include(x + i, 15) for i in (0, 1)):
                continue
            a, b, _ = self.pos(x - .5, 14.5)
            was, self.falls = self.falls, "water_fall"
            self.spout(a + 26, b, a + 102, 138, 18)
            self.sheet(a + 26, b, a + 102, -9, 134, 12)
            self.falls = was
            self.ents.append(("light", (a + 64, b - 60, 90), dict(light=330, _color="0.55 0.85 0.95")))
            self.ents.append(("light", (a + 64 + (190 if x == 1 else -190), b - 260, 60), dict(light=260, _color="0.45 0.75 0.85")))
            self.no_torch |= {(x + i, j) for i in (0, 1) for j in (13, 14)}

    def decks(self):
        """Bridges: planks or grating on two beams, with a kerb and posts along the drops."""
        t = self.t
        top, beam = t.get("deck", ("qdc_grate", t["trim"]))
        for k, x1, y1, x2, y2 in self.merge(lambda x, y: self.at(x, y) if self.at(x, y) in "nuv" else None):
            z = RAISED[k[0]] if isinstance(k, tuple) else RAISED[k]
            into = self.upper if z > 0 else self.world
            into.append(skip_faces(box(x1, y1, z - 7, x2, y2, z, t["side"], top=top), "b"))
        for y in range(self.h):
            for x in range(self.w):
                c = self.at(x, y)
                if c not in "nuv":
                    continue
                z = RAISED[c]
                into = self.upper if z > 0 else self.world
                x1, y1, _ = self.pos(x - 0.5, y - 0.5)
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if not (0 <= x + dx < self.w and 0 <= y + dy < self.h) or self.at(x + dx, y + dy) not in "~d":
                        continue
                    if dx:
                        e = x1 + (TILE if dx > 0 else 0)
                        b = (e - 4, y1, e + 4, y1 + TILE)
                        px, py = e, y1 + TILE / 2
                    else:
                        e = y1 + (TILE if dy > 0 else 0)
                        b = (x1, e - 4, x1 + TILE, e + 4)
                        px, py = x1 + TILE / 2, e
                    into.append(box(b[0], b[1], z - 14, b[2], b[3], z + 5, beam))
                    if (x + y) % 2 == 0:                     # a leg down into it, and a stump of railing
                        into.append(box(px - 6, py - 6, (-80 if not self.deep else -self.deep - 40) if c != "v" else -64, px + 6, py + 6, z + 18, beam, scale=.5))

    def lips(self):
        """A kerb along the drops, so they read from above."""
        t = self.t
        for y in range(self.h):
            for x in range(self.w):
                c = self.at(x, y)
                if not self.include(x, y) or c in "#O~Llmwnuv":
                    continue
                z = self.height(x, y)
                x1, y1, _ = self.pos(x - 0.5, y - 0.5)
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    if not (0 <= x + dx < self.w and 0 <= y + dy < self.h) or self.solid(x + dx, y + dy) or self.at(x + dx, y + dy) in "wnuv" or (self.at(x + dx, y + dy) == "~" and z <= 0):
                        continue
                    if z - self.height(x + dx, y + dy) < 40 and not (self.at(x + dx, y + dy) in "Ll" and z > self.height(x + dx, y + dy)):
                        continue
                    if dx:
                        b = (x1 + (TILE - 5 if dx > 0 else -1), y1, x1 + (TILE + 1 if dx > 0 else 5), y1 + TILE)
                    else:
                        b = (x1, y1 + (TILE - 5 if dy > 0 else -1), x1 + TILE, y1 + (TILE + 1 if dy > 0 else 5))
                    into = self.upper if z > 0 else self.world
                    into.append(box(b[0], b[1], z - 10, b[2], b[3], z + 3, t["trim"]))

    def posts(self):
        """A lit post on every corner of an upper floor, and light in the depths."""
        t = self.t
        for y in range(self.h):
            for x in range(self.w):
                c = self.at(x, y)
                if c == "d" and (x + 3 * y) % 7 == 0:
                    px, py, _ = self.pos(x, y)
                    self.ents.append(("light", (px, py, 10), dict(light=t["ambient"] * 1.05, _color=t["torch_color"])))
                if c != "5":
                    continue
                for dx in (-1, 1):
                    for dy in (-1, 1):
                        if any(self.at(a, b) in "5#LPu" for a, b in ((x + dx, y), (x, y + dy))) or self.height(x + dx, y) > 0 or self.height(x, y + dy) > 0:
                            continue
                        px, py, _ = self.pos(x + dx * 0.4, y + dy * 0.4)
                        z = self.height(x, y)
                        self.upper += [box(px - 6, py - 6, z, px + 6, py + 6, z + 22, t["pillar"], scale=0.5),
                                       box(px - 4, py - 4, z + 22, px + 4, py + 4, z + 28, "qdc_pylon", scale=0.5)]
                        self.ents.append(("light", (px, py, z + 44), dict(light=t.get("torch", 260) * 0.55, _color=t["torch_color"])))

    def torches(self):
        return [o for c, o, _ in self.ents if c == "qdc_torch"]


def walkable(g, start):
    """Tiles you can walk to from start without a jump."""
    h = lambda x, y: RAISED.get(g[y][x], 0)
    seen, q = {start}, deque([start])
    n = len(g)
    while q:
        x, y = q.popleft()
        for a, b in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= a < n and 0 <= b < n and (a, b) not in seen and g[b][a] not in "#O~" and g[b][a] != "m" and h(a, b) - h(x, y) <= 18:
                seen.add((a, b))
                q.append((a, b))
    return seen


def jumpable(g, start):
    seen, q = set(walkable(g, start)), deque(walkable(g, start))
    n = len(g)
    while q:
        x, y = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            for s in (1, 2):
                a, b = x + dx * s, y + dy * s
                if not (0 <= a < n and 0 <= b < n) or (a, b) in seen or g[b][a] in "#O~":
                    continue
                if RAISED.get(g[b][a], 0) - RAISED.get(g[y][x], 0) > 32:
                    continue
                if s == 2 and g[y + dy][x + dx] != "~":
                    continue
                seen.add((a, b))
                q.append((a, b))
    return seen


def by_lift(g, start):
    """Everything you can get to, riding the lifts as well."""
    seen = set(jumpable(g, start))
    n = len(g)
    while True:
        more = set()
        for y in range(n):
            for x in range(n):
                if g[y][x] in "Ll" and any((i, j) in seen for i in (x - 1, x, x + 1) for j in (y - 1, y, y + 1)):
                    for a, b in ((x, y), (x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                        if 0 <= a < n and 0 <= b < n and g[b][a] not in "#O~" and (a, b) not in seen:
                            more |= set(jumpable(g, (a, b)))
        if not more - seen:
            return seen
        seen |= more


def ring(rows):
    """Put the outer wall round a 14 x 14 drawing. h marks the removable sections."""
    out = [SOLID * 3 + "h" * 10 + SOLID * 3]
    for i, r in enumerate(rows):
        e = "h" if 2 <= i <= 11 else SOLID
        out.append(e + r + e)
    return out + [out[0]]


def flip(rows, how):
    if how == 1:
        return [r[::-1] for r in rows]
    if how == 2:
        return rows[::-1]
    if how == 3:
        return ["".join(c) for c in zip(*rows)]
    return rows


def check(name, rows, sides=15):
    g = [list(r.replace("h", ".")) for r in rows]
    for r in g:
        for x, c in enumerate(r):
            if c == "P":
                r[x] = under(r, x)
    doors = [d for bit, ds in ((8, ((7, 1), (8, 1))), (2, ((7, 14), (8, 14))), (4, ((1, 7), (1, 8))), (1, ((14, 7), (14, 8)))) if sides & bit for d in ds]
    start = doors[0]
    seen = walkable(g, start)
    for d in doors:
        assert d in seen, (name, "doorway cut off", d)
    y = next(i for i, r in enumerate(rows) if "P" in r)
    x = rows[y].index("P")
    assert (x, y) in jumpable(g, start), (name, "special spot out of reach")
    every = by_lift(g, start)
    lost = [(i, j) for j in range(1, 15) for i in range(1, 15) if g[j][i] not in "#O~" and (i, j) not in every]
    assert not lost, (name, "sealed floor", lost)


def widen(rows):
    """Opens the corners nobody fits round. Where a wall's corner is cut off (Piece.cut)
    right across from a pillar, another wall or a high floor, the slanting way between
    the two looks open but is a hair too narrow for a hero. The whole corner goes."""
    g = [list(r) for r in rows]
    size = range(len(g))
    ring = lambda v: v % CELL in (0, CELL - 1)
    wall = lambda a, b: ring(a) or ring(b) or g[b][a] == SOLID
    high = lambda c: 80 if c == "u" else 0 if c in "Ph" else RAISED.get(c, -16 if c == WATER else 0)
    again = True
    while again:
        again = False
        for y in size:
            for x in range(len(g[0])):
                if ring(x) or ring(y) or g[y][x] != SOLID:
                    continue
                for dx, dy in ((1, 1), (1, -1), (-1, 1), (-1, -1)):
                    if wall(x + dx, y) or wall(x, y + dy) or not wall(x - dx, y) or not wall(x, y - dy):
                        continue
                    a, b, far = g[y][x + dx], g[y + dy][x], g[y + dy][x + dx]
                    if a in "OLlnuv~" or b in "OLlnuv~" or high(a) != high(b):
                        continue
                    if far in (SOLID, PILLAR) or far != HAZARD and high(far) - high(a) > 18:
                        g[y][x] = FLOOR if a in "Ph" else a
                        again = True
                        break
    return ["".join(r) for r in g]


def standing(rows, free):
    """The wall tiles that stand in the room rather than around it: blocks on their own,
    dividers, and spurs that reach out from the sides. They are what is left when the
    rock around the room has been swept with a broad brush, seven tiles square.
    In corridors (free) only blocks that you can walk around, unless they are huge."""
    w, h, B = len(rows[0]), len(rows), 7
    rock = lambda x, y: not (0 < x < w - 1 and 0 < y < h - 1) or rows[y][x] == SOLID
    if free:
        thick = {(x, y) for x in range(-1, w + 1) for y in range(-1, h + 1) if rock(x, y)}
    else:
        thick = {(x, y) for x in range(-1, w + 1) for y in range(-1, h + 1) if not (0 < x < w - 1 and 0 < y < h - 1)}
        for x in range(-B, w + 1):
            for y in range(-B, h + 1):
                sq = [(x + i, y + j) for i in range(B) for j in range(B)]
                if all(rock(i, j) for i, j in sq):
                    thick.update(sq)
    # what hangs together with the outside
    around, todo = {(-1, -1)}, [(-1, -1)]
    while todo:
        x, y = todo.pop()
        for q in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if q in thick and q not in around:
                around.add(q)
                todo.append(q)
    out = {(x, y) for y in range(1, h - 1) for x in range(1, w - 1) if rows[y][x] == SOLID and (x, y) not in around}
    return set() if free and len(out) > 30 else out


class Kit:
    """All the pieces of one theme, laid out in rows in a big empty box."""

    def __init__(self, name, number, title, theme):
        self.name, self.number, self.title, self.t = name, number, title, theme
        self.out = []
        self.data = [f"H {theme['hazard']}"]
        self.slot = self.big = 0
        self.count = 0

    def place(self, size=1):
        """The next free spot in the workshop."""
        if size > 1:
            self.big += 1
            return (self.big * 2600 - 6800, 4600)
        x, y = self.slot % 8, self.slot // 8
        self.slot += 1
        if y >= 8:                              # two more columns, past the props
            x, y = 8 + (self.slot - 65) // 6, (0, 1, 4, 5, 6, 7)[(self.slot - 65) % 6]
        return (x * 1536 - 7700, y * 1536 - 7700)

    def model(self, name, brushes, origin, room=False, light=None, shift=None):
        """One brush model the game can make copies of."""
        shift = shift or (Z_SHIFT if room else 0)
        out = ["{", '"classname" "qdc_tpl"', f'"netname" "{name}"', f'"origin" "{origin[0]:g} {origin[1]:g} {origin[2] - shift:g}"',
               f'"_minlight" "{(light or self.t.get("minlight", 26))}"', '"_shadow" "1"', '"_shadowself" "1"']
        for faces in brushes:
            out.append("{")
            for f in faces:
                if shift:
                    pts = f.split(")")
                    for i in range(3):
                        a, b = pts[i].split("(")
                        x, y, z = b.split()
                        pts[i] = f"{a}( {x} {y} {float(z) + shift:g} "
                    f = ")".join(pts)
                out.append(f)
            out.append("}")
        out.append("}")
        self.out += out

    def light(self, o, **keys):
        self.out += ["{", '"classname" "light"', f'"origin" "{o[0]:g} {o[1]:g} {o[2]:g}"'] + [f'"{k}" "{v}"' for k, v in keys.items()] + ["}"]

    def blocker(self, x, y, w, h, low=-130):
        """Walls that only exist while the light is being worked out."""
        o = ["{", '"classname" "qdc_junk"', f'"origin" "{x:g} {y:g} 0"', '"_shadow" "1"']
        for b in ((-20, -20, w + 20, -4), (-20, h + 4, w + 20, h + 20), (-20, -4, -4, h + 4), (w + 4, -4, w + 20, h + 4)):
            o += ["{", *box(b[0], b[1], low, b[2], b[3], 260, "skip"), "}"]
        self.out += o + ["}"]

    def room(self, name, rows, flags=""):
        rows = widen(rows)
        w, h = len(rows[0]), len(rows)
        loose = lambda x, y: rows[y][x] == "h"
        p = Piece(name, self.t, self.number, rows, lambda x, y: not loose(x, y), seed=self.count + 5)
        if not flags and w == CELL:
            p.sided = True
            ring = {(i, j) for i in range(w) for j in range(h) if any(p.edge(i, j)) and p.at(i, j) != SOLID}
            p.no_torch |= ring              # and nothing is stuck to the walls out there either
        p.inner = standing(["".join(r) for r in p.g], p.free)
        p.build()
        p.light()
        ox, oy = self.place(w // CELL)
        self.model(f"room{self.count}", p.world + p.detail, (ox, oy, 0), room=True)
        if p.upper:
            self.model(f"up{self.count}", p.upper, (ox, oy, 0), shift=UP_SHIFT)
        if p.stand:
            self.model(f"in{self.count}", p.stand, (ox, oy, 0), shift=IN_SHIFT)
        for c, o, keys in p.ents:
            if c == "light":
                self.light((o[0] + ox, o[1] + oy, o[2]), **keys)
        # the light the torches of the removable north wall will give
        if w == CELL and not p.free:
            for x in (4.5, 11.5):
                self.light((ox + x * TILE, oy + 14.6 * TILE, 100), light=self.t.get("torch", 260) * 0.85, _color=self.t["torch_color"], style=1)
        if name == "boss2":
            # What walks here is worth seeing.
            for i in range(8):
                a = i * math.pi / 4
                self.light((ox + (16 + 7.5 * math.cos(a)) * TILE, oy + (17 + 7.5 * math.sin(a)) * TILE, 170), light=330, _color=self.t["torch_color"] if i % 2 else "0.7 0.55 1")
            self.light((ox + 16 * TILE, oy + 17 * TILE, 200), light=420, _color="1 0.45 0.25")
        self.blocker(ox, oy, w * TILE, h * TILE, p.bottom - 18)
        # The tiles, for the generator and the minimap; big rooms as several cells.
        for cy in range(0, h, CELL):
            for cx in range(0, w, CELL):
                part = name if not (cx or cy) else "+"
                self.data.append(f"R {part} {flags}".strip())
                for y in range(cy, cy + CELL):
                    self.data.append("".join("." if c == "h" else (under(rows[y], cx + i) if c == "P" else c) for i, c in enumerate(rows[y][cx:cx + CELL])))
                if p.special and not (cx or cy):
                    self.data.append(f"P {p.special[0]} {p.special[1]}")
                if p.deep:
                    self.data.append(f"D {p.deep}")
                here = [sum(1 << x for x in range(CELL) if (cx + x, cy + y) in p.inner) for y in range(CELL)]
                if any(here):                    # the walls inside the room, a bit for each tile
                    self.data.append("I " + " ".join(map(str, here)))
                for o in p.torches():
                    if cx * TILE <= o[0] < (cx + CELL) * TILE and cy * TILE <= o[1] < (cy + CELL) * TILE:
                        self.data.append(f"T {o[0] - cx * TILE:g} {o[1] - cy * TILE:g} {o[2]:g}")
        self.count += (w // CELL) * (h // CELL)     # numbered as the generator counts them

    def sides(self):
        """The removable wall sections: 0 closed, 1 doorway, 2 open, 3 closed and decorated."""
        for side in "NSEW":
            for kind in range(4 if side == "N" else 3):
                rows = [["."] * CELL for _ in range(CELL)]
                part = set()
                for i in range(3, 13):
                    x, y = {"N": (i, 15), "S": (i, 0), "E": (15, i), "W": (0, i)}[side]
                    part.add((x, y))
                    solid = kind in (0, 3) or (kind == 1 and i not in (7, 8))
                    rows[y][x] = SOLID if solid else FLOOR
                for i in (0, 1, 2, 13, 14, 15):
                    x, y = {"N": (i, 15), "S": (i, 0), "E": (15, i), "W": (0, i)}[side]
                    rows[y][x] = SOLID
                p = Piece(f"{side}{kind}", self.t, self.number, ["".join(r) for r in rows], lambda x, y: (x, y) in part)
                p.section = "x" if side in "EW" else "y"
                if kind == 1:
                    p.no_torch |= {(6, 14), (7, 14), (8, 14), (9, 14)}
                p.build()
                if kind == 2:                   # what Piece.jamb left out
                    for i in (192, 832 - 2):
                        lo, hi = {"N": ((i, 960), (i + 2, 1024)), "S": ((i, 0), (i + 2, 64)), "E": ((960, i), (1024, i + 2)), "W": ((0, i), (64, i + 2))}[side]
                        p.world.append(skip_faces(box(*lo, -112, *hi, p.ceil, self.t["wall"]), "t", "b"))
                if kind == 3:
                    self.decorate(p)
                ox, oy = self.place()
                self.model(p.name, p.world + p.detail, (ox, oy, 0), room=True)
                for x in range(2, 16, 4):
                    for y in range(2, 16, 4):
                        self.light((ox + x * TILE, oy + y * TILE, 150), light=self.t["ambient"], _color=self.t["ambient_color"])
                for c, o, keys in p.ents:
                    if c == "light":
                        self.light((o[0] + ox, o[1] + oy, o[2]), **keys)
                    if c == "qdc_torch":
                        self.data.append(f"V {p.name} {o[0]:g} {o[1]:g} {o[2]:g}")
                self.blocker(ox, oy, 1024, 1024)

    def decorate(self, p):
        d = self.t.get("decor")
        if not d:
            return
        for x in d.get("at", (4, 6.5, 9, 11.5)):
            cx = x * TILE
            p.detail.append(box(cx - d["w"] / 2, 960 - d["d"], d.get("z", 0), cx + d["w"] / 2, 960, d.get("z", 0) + d["h"], d["tex"], scale=d.get("scale", 1)))

    def plugs(self):
        """What closes off a passage that leads nowhere."""
        for side, (x, y) in (("N", (7, 15)), ("S", (7, 0)), ("E", (15, 7)), ("W", (0, 7))):
            rows = [[FLOOR] * CELL for _ in range(CELL)]
            part = {(x, y), (x + 1, y) if side in "NS" else (x, y + 1)}
            for i, j in part:
                rows[j][i] = SOLID
            p = Piece(f"P{side}", self.t, self.number, ["".join(r) for r in rows], lambda i, j: (i, j) in part)
            p.no_torch |= {(i, j) for i in range(16) for j in range(16)}
            p.build()
            # The room has floor under here, and a wall is left out when it is
            # in your way (defaultwall.glsl): all of it above 12, bar what faces
            # up. So there is blackness inside, or you'd look down on a niche that
            # isn't one. Twice: at 11, which always stays, and at 15, above the
            # skirting boards of the walls beside it (dress_walls: 14).
            x1, y1 = x * TILE, y * TILE
            x2, y2 = x1 + TILE * (2 if side in "NS" else 1), y1 + TILE * (1 if side in "NS" else 2)
            whole = [i for i, b in enumerate(p.world) if " ".join(b).count("( ") >= 12 and span(b) == (x1, y1, x2, y2)]
            assert len(whole) == 1, (side, len(whole))
            H = p.ceil
            face = {"S": "n", "N": "s", "E": "w", "W": "e"}[side]            # the only side anybody sees
            unseen = [f for f in "wsbne" if f != face]
            wall = self.t["wall"]
            p.world[whole[0]:whole[0] + 1] = [
                skip_faces(box(x1, y1, -112, x2, y2, 11, wall, top="qdc_black"), *unseen),
                skip_faces(box(x1, y1, 12, x2, y2, 15, wall, top="qdc_black"), *unseen),
                skip_faces(box(x1, y1, 16, x2, y2, H, wall), "t", *unseen)]
            ox, oy = self.place()
            self.model(p.name, p.world, (ox, oy, 0), room=True)
            self.light((ox + 512, oy + 512, 150), light=self.t["ambient"], _color=self.t["ambient_color"])

    def props(self):
        """Doors, crates, barrels and the rest, borrowed from the hand-made level tools."""
        t = self.t
        m = Level("props", self.number, "", 40, 40, t, 7)
        m.room(1, 1, 38, 38)
        names = []

        def last(name):
            names.append((name, len(m.brush_ents) - 1))
        for i in range(4):
            m.crate((3 + 3 * i, 3)); last(f"crate{i}")
        m.barrel((16, 3)); last("barrel")
        m.urn((19, 3)); last("urn")
        for i, kind in enumerate(("plain", "silver", "gold", "x")):
            m.door(4 + 6 * i, 8, 2, "x", kind); last(f"door{i}x")
            m.door(4 + 6 * i, 12, 2, "y", kind); last(f"door{i}y")
        m.switch(5, 17, "x"); last("switch")
        m.blade(12, 18); last("blade")
        hz = t.get("ceil", 192) / 2
        m.brush_ent("x", 20, 18, hz, [box(-64, -30, -hz, 64, 30, hz, t["cracked"])]); last("crackx")
        m.brush_ent("x", 26, 18, hz, [box(-30, -64, -hz, 30, 64, hz, t["cracked"])]); last("cracky")
        m.brush_ent("x", 5, 23, 0, [box(-60, -60, 0, 60, 60, 2, "qdc_grate")]); last("spikes")
        m.brush_ent("x", 9, 23, 0, [box(-14, -14, 0, 14, 14, 6, t["trim"])]); last("pedestal")
        m.brush_ent("x", 13, 23, 0, [box(-14, -14, 0, 14, 14, 20, t["trim"])]); last("brazier")
        m.brush_ent("x", 18, 23, 0, [box(-56, -56, 0, 56, 56, 4, t["trim"]), box(-46, -46, 4, 46, 46, 6, "*qdc_gate")]); last("gate")
        m.brush_ent("x", 25, 23, 0, [box(-18, -18, 0, 18, 18, 14, "qdc_metal"), box(-9, -9, 14, 9, 9, 76, "qdc_pylon"),
                                    box(-14, -14, 76, 14, 14, 92, "qdc_metal")]); last("pylon")
        # What a trap sits in, so it's part of the floor
        m.brush_ent("x", 25, 28, 0, [box(-60, -60, 0, 60, 60, 1.5, "qdc_grate"), box(-64, -64, 0, 64, -56, 3, t["trim"]), box(-64, 56, 0, 64, 64, 3, t["trim"]),
                                     box(-64, -56, 0, -56, 56, 3, t["trim"]), box(56, -56, 0, 64, 56, 3, t["trim"])]); last("inset")
        # Lifts: the top is at 0 and the rest hangs below it. 0 goes up to an upper floor, 1 comes up from a sunken one.
        for i, deep in enumerate((86, 70)):
            m.brush_ent("x", 31, 23, 0, [box(-62, -62, -deep, 62, 62, -8, t["side"], scale=0.5), box(-63, -63, -8, 63, 63, 0, t["trim"], top="qdc_grate"),
                                         box(-63, -63, 0, -55, 63, 2, t["trim"]), box(55, -63, 0, 63, 63, 2, t["trim"]),
                                         box(-55, -63, 0, 55, -55, 2, t["trim"]), box(-55, 55, 0, 55, 63, 2, t["trim"])]); last(f"lift{i}")
        # Blackness that fills a secret room: a slab on the floor, and the air above it.
        m.brush_ent("x", 2, 26, 0, [box(0, 0, 0, 1024, 1024, 8, "qdc_black")]); last("cover0")
        m.brush_ent("x", 2, 26, 0, [box(0, 0, 8, 1024, 1024, t.get("ceil", 192), "qdc_black")]); last("cover1")
        px, py = 6200, -3000
        for name, i in names:
            _, keys, brushes = m.brush_ents[i]
            x, y, z = (float(v) for v in keys["origin"].split())
            if name.startswith("cover"):
                x, y = -7500 - px, 5200 - py
            self.model(name, brushes, (x + px, y + py, z), light=t.get("minlight", 26) + 14)
        for x in range(1, 40, 5):
            for y in range(1, 26, 5):
                self.light((px + (x - 20) * 64, py + (y - 20) * 64, 170), light=t["ambient"] * 0.9, _color=t["ambient_color"])

    def write(self, path, data_path):
        t = self.t
        R = 9600
        head = [f"// {self.title}: a kit of rooms. Generated by tools/make_levels.py", "{", '"classname" "worldspawn"', '"wad" "qdc.wad"',
                f'"message" "{self.title}"', f'"qdc_zone" "{self.number}"',
                f'"_minlight" "{t.get("monster_light", 180)}"', f'"_minlight_color" "{t["ambient_color"]}"']
        for b in ((-R, -R, -2200, R, R, -2184), (-R, -R, 1500, R, R, 1516), (-R - 16, -R, -2200, -R, R, 1516), (R, -R, -2200, R + 16, R, 1516),
                  (-R, -R - 16, -2200, R, -R, 1516), (-R, R, -2200, R, R + 16, 1516)):
            # The engine lights monsters by the world's floor below them, and
            # rooms aren't part of the world. So the world has a floor of its own,
            # far down and black, that carries an even light.
            head += ["{", *box(*b, "skip", top="qdc_black" if b[5] == -2184 else None, scale=8), "}"]
        # The engine can't load a world without a single visible face.
        head += ["{", *box(7000, 7000, -2100, 7016, 7016, -2084, self.t["trim"]), "}", "}"]
        for i in range(4):
            head += ["{", '"classname" "info_player_start"', f'"origin" "{i * 40} 0 0"', "}"]
        open(path, "w").write("\n".join(head + self.out) + "\n")
        open(data_path, "w").write("\n".join(self.data) + "\n")
        print(f"  {self.name}: {self.count} rooms, {self.slot} pieces")


def make_kit(name, number, title, theme):
    kit = Kit(name, number, title, theme)
    n = 0
    for key, text in LAYOUTS.items():
        if key not in theme.get("rooms", LAYOUTS):
            continue
        rows = parse(text)
        how = (n + number) % 4
        r = ring(flip(rows, how))
        check((key, how), r)
        r, shape = shapes.carve(r, f"{key}{number}", lambda q: check(key, q), theme.get("caves", 0))
        print(f"    {key}: {shape}")
        kit.room(key, r)
        n += 1
    for name, rows, sides in passages.everything(theme.get("shapes", number)):
        check(name, rows, sides)
        kit.room(name, rows, str(sides))
    kit.sides()
    kit.plugs()
    kit.props()
    if number == 4 or theme.get("hall"):
        if number == 4:
            kit.room("boss", parse(BOSS), "boss")
        kit.room("boss2", parse(BOSS2), "boss")
    return kit
