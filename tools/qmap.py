"""Build Quake .map files from a grid of square tiles.

A level is a Python script (see tools/levels.py) that carves rooms and
corridors out of solid rock on a tile grid and then places doors, monsters,
crates and so on. This file turns that grid into brushes, adds lights and
wall detail, checks that the level can be finished, and writes:

  maps/<name>.map            the map source (open it in TrenchBroom if you like)
  qdc/data/maps/<name>.txt   the same grid as text, which the minimap reads

Tile (0,0) is the south-west corner. x grows east, y grows north (up on screen).
"""
import math
import random
from collections import deque

TILE = 64
BASE = -112          # underside of every floor
PIT = -80            # bottom of lava/acid pits
LIQUID = -20         # surface of lava/acid
SOLID, FLOOR, ALT, METAL, HAZARD, WATER, PILLAR, HOUSE = "#", ".", ",", "=", "~", "w", "O", "H"
RAISED = {"1": 16, "2": 32, "3": 48, "4": 64, "5": 80, "m": 32,   # floor heights; m = low wall to jump on
          "a": -16, "b": -32, "c": -48, "d": -64, "L": 0, "l": -64,    # sunken floors; L and l = lifts (rooms.py)
          "n": 0, "v": 0, "u": 80}   # bridges: over a pit, over a sunken floor, and up high over a pit


def plane(p):
    return "( %s ) ( %s ) ( %s )" % tuple(" ".join(f"{v:g}" for v in q) for q in p)


def box(x1, y1, z1, x2, y2, z2, tex, top=None, bottom=None, scale=1, ofs=(0, 0)):
    """Axis-aligned box brush, faces in TrenchBroom's standard order."""
    top, bottom = top or tex, bottom or tex
    f = lambda a, b, c, t: f"{plane((a, b, c))} {t} {ofs[0]:g} {ofs[1]:g} 0 {scale:g} {scale:g}"
    return [
        f((x1, y1, z1), (x1, y1 + 1, z1), (x1, y1, z1 + 1), tex),
        f((x1, y1, z1), (x1, y1, z1 + 1), (x1 + 1, y1, z1), tex),
        f((x1, y1, z1), (x1 + 1, y1, z1), (x1, y1 + 1, z1), bottom),
        f((x2, y2, z2), (x2, y2 + 1, z2), (x2 + 1, y2, z2), top),
        f((x2, y2, z2), (x2 + 1, y2, z2), (x2, y2, z2 + 1), tex),
        f((x2, y2, z2), (x2, y2, z2 + 1), (x2, y2 + 1, z2), tex),
    ]


def prism(points, z1, z2, tex, top=None, scale=1, hide=()):
    """An upright brush over any convex outline, given anticlockwise. hide: edges
    (by the number of their first point), or "t" and "b", that nobody will see."""
    f = lambda a, b, c, t: f"{plane((a, b, c))} {t} 0 0 0 {scale:g} {scale:g}"
    x, y = points[0]
    out = [f((x, y, z1), (x + 1, y, z1), (x, y + 1, z1), "skip" if "b" in hide else tex),
           f((x, y, z2), (x, y + 1, z2), (x + 1, y, z2), "skip" if "t" in hide else (top or tex))]
    for i, (ax, ay) in enumerate(points):
        bx, by = points[(i + 1) % len(points)]
        out.append(f((bx, by, z1), (ax, ay, z1), (bx, by, z1 + 1), "skip" if i in hide else tex))
    return out


def octagon(cx, cy, r):
    k = r * 0.4142
    return [(cx + a, cy + b) for a, b in ((r, -k), (r, k), (k, r), (-k, r), (-r, k), (-r, -k), (-k, -r), (k, -r))]


def shard(a, b, c, d, tex, scale=1):
    """A four-cornered splinter of rock."""
    pts = [a, b, c, d]
    out = []
    for i in range(4):
        p, q, r = pts[:i] + pts[i + 1:]
        u, v = [p[k] - q[k] for k in range(3)], [r[k] - q[k] for k in range(3)]
        n = (u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0])
        if sum(n[k] * (pts[i][k] - p[k]) for k in range(3)) > 0:       # the odd one out has to be behind it
            p, r = r, p
        out.append(f"{plane((p, q, r))} {tex} 0 0 0 {scale:g} {scale:g}")
    return out


def roof(x1, y1, x2, y2, z, rise, tex, end):
    """A pitched roof with its ridge running east-west."""
    ym = (y1 + y2) / 2
    f = lambda a, b, c, t: f"{plane((a, b, c))} {t} 0 0 0 1 1"
    return [
        f((x1, y1, z), (x1 + 1, y1, z), (x1, y1 + 1, z), tex),                          # underside
        f((x1, y1, z), (x1, y1 + 1, z), (x1, y1, z + 1), end),                          # west gable
        f((x2, y2, z), (x2, y2, z + 1), (x2, y2 + 1, z), end),                          # east gable
        f((x1, y1, z), (x1, ym, z + rise), (x2, y1, z), tex),                           # south slope
        f((x1, y2, z), (x2, y2, z), (x1, ym, z + rise), tex),                           # north slope
    ]


class Level:
    def __init__(self, name, number, title, w, h, theme, seed=1):
        self.name, self.number, self.title = name, number, title
        self.w, self.h, self.t = w, h, theme
        self.g = [[SOLID] * w for _ in range(h)]
        self.world, self.detail, self.brush_ents, self.ents = [], [], [], []
        self.doors, self.walls_x, self.spots = [], [], []
        self.rng = random.Random(seed)
        self.start = None
        self.marks = []      # minimap symbols: E exit, S/G keys, W switch, C checkpoint
        self.exit = None
        self.keys, self.switches = [], []
        self.no_torch = set()
        self.used_tiles = set()
        self.currents = {}
        self.views = []
        self.ceil = theme.get("ceil", 192)
        # Keep the level centred on the map origin.
        self.ox, self.oy = -w * TILE // 2, -h * TILE // 2

    # --- carving -----------------------------------------------------------
    def rect(self, ch, x, y, w, h):
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.g[j][i] = ch

    def room(self, x, y, w, h, ch=FLOOR):
        assert x >= 1 and y >= 1 and x + w < self.w and y + h < self.h, (self.name, x, y, w, h)
        self.rect(ch, x, y, w, h)

    def put(self, ch, *tiles):
        for (x, y) in tiles:
            self.g[y][x] = ch

    def at(self, x, y):
        return self.g[y][x] if 0 <= x < self.w and 0 <= y < self.h else SOLID

    def solid(self, x, y):
        return self.at(x, y) in (SOLID, PILLAR, HOUSE)

    def cut(self, x, y):
        """Which corner of a wall tile is taken off at an angle: (dx, dy) or None."""
        return None

    # --- coordinates ---------------------------------------------------------
    def pos(self, x, y, z=0):
        """World position of the centre of a tile (fractions allowed)."""
        return (self.ox + (x + 0.5) * TILE, self.oy + (y + 0.5) * TILE, z)

    def water(self, x, y):
        """What the water on a tile looks like (qdc/scripts/qdc_water.shader)."""
        return self.currents.get((x, y), self.t.get("water", "*water_qdc"))

    def runs(self, tex, x1, y1, x2, y2):
        """The water in these tiles is another sort: a stream, say, *water_run_w."""
        self.currents.update({(x, y): tex for y in range(y1, y2 + 1) for x in range(x1, x2 + 1)})

    def view(self, x1, y1, x2, y2, soft, round_=0, flatter=0, further=0.0, across=False):
        """In these tiles the camera comes round to the left by so many degrees, looks so much flatter, and stands
        off so much further. It begins soft tiles outside them (src/csqc/views.qc). Mind what is between
        it and the hero from there; not more than 45 degrees, or the keys change over (Views_Keys). across: that is meant."""
        assert abs(round_) <= (90 if across else 45), "too far round"
        a, b, _ = self.pos(x1 - .5, y1 - .5)
        c, d, _ = self.pos(x2 + .5, y2 + .5)
        self.views.append(f"{a:g} {b:g} {c:g} {d:g} {soft * TILE:g} {round_:g} {-flatter:g} {further:g}")

    def mark(self, letter, x, y):
        self.marks.append(f"{letter} {x + 0.5:g} {y + 0.5:g}")

    def height(self, x, y):
        c = self.at(int(round(x)), int(round(y)))
        return RAISED.get(c, -16 if c == WATER else 0)

    # --- things ----------------------------------------------------------------
    def ent(self, classname, x, y, z=24, **keys):
        px, py, _ = self.pos(x, y)
        self.ents.append((classname, (px, py, self.height(x, y) + z), keys))

    def monsters(self, kind, *tiles, **keys):
        for t in tiles:
            assert not self.solid(int(round(t[0])), int(round(t[1]))), (self.name, "monster in wall", t)
            self.ent("qdc_monster", t[0], t[1], 26, qdc_mon=kind, **keys)
            self.spots.append(t)

    def named(self, n, x, y, **keys):
        """A named monster (see src/ssqc/named.qc). Its followers appear with it."""
        self.monsters(0, (x, y), qdc_named=n, **keys)

    def swarm(self, x, y, w, h, n, *kinds, **keys):
        """n weak monsters in loose clumps on the free floor of an area."""
        free = [(i, j) for j in range(y, y + h) for i in range(x, x + w)
                if not self.solid(i, j) and self.at(i, j) not in (HAZARD, PILLAR, WATER)]
        # not on top of anybody already there, nor right beside the start
        used = {(int(round(a)), int(round(b))) for a, b in self.spots}
        free = [t for t in free if t not in used and abs(t[0] - self.start[0]) + abs(t[1] - self.start[1]) > 9]
        assert len(free) >= n, (self.name, "no room for swarm", x, y, len(free))
        while n > 0 and free:
            hub = self.rng.choice(free)
            for t in sorted(free, key=lambda t: (t[0] - hub[0]) ** 2 + (t[1] - hub[1]) ** 2)[:min(n, self.rng.randint(3, 4))]:
                free.remove(t)
                self.monsters(self.rng.choice(kinds), t, qdc_lesser=1, **keys)
                n -= 1

    def brush_ent(self, classname, x, y, z, brushes, **keys):
        """A movable/breakable brush model built around its own centre."""
        px, py, _ = self.pos(x, y)
        keys = dict(origin=f"{px:g} {py:g} {z:g}", **keys)
        self.brush_ents.append((classname, keys, brushes))

    def crate(self, *tiles, size=44):
        for (x, y) in tiles:
            s = size * self.rng.choice([0.85, 1, 1, 1.1]) / 2
            jx, jy = self.rng.uniform(-0.12, 0.12), self.rng.uniform(-0.12, 0.12)
            z = self.height(x, y)
            side, top = self.rng.choice(self.t["crate"])
            sc = (2 * s) / 64
            self.brush_ent("qdc_breakable", x + jx, y + jy, z + s,
                           [box(-s, -s, -s, s, s, s, side, top, scale=round(sc, 3), ofs=(32, 32))], qdc_kind=0)
            self.spots.append((x, y))

    def barrel(self, *tiles):
        for (x, y) in tiles:
            z = self.height(x, y)
            self.brush_ent("qdc_breakable", x, y, z + 24,
                           [box(-15, -15, -24, 15, 15, 24, "qdc_boom", "qdc_boomtop", ofs=(16, 32))], qdc_kind=1)
            self.spots.append((x, y))

    def urn(self, *tiles):
        for (x, y) in tiles:
            z = self.height(x, y)
            b = [box(-11, -11, -18, 11, 11, 8, "qdc_urn"), box(-7, -7, 8, 7, 7, 14, "qdc_urn"),
                 box(-10, -10, 14, 10, 10, 18, "qdc_urn")]
            self.brush_ent("qdc_breakable", x, y, z + 18, b, qdc_kind=3)
            self.spots.append((x, y))

    def door(self, x, y, length=2, across="x", kind="plain", **keys):
        """A doorway `length` tiles wide. across="x": you walk north/south through it."""
        cells = [(x + i, y) if across == "x" else (x, y + i) for i in range(length)]
        for c in cells:
            assert not self.solid(*c), (self.name, "door in wall", c)
            self.no_torch.add(c)
        cx = x + (length - 1) / 2 if across == "x" else x
        cy = y + (length - 1) / 2 if across == "y" else y
        half = length * TILE / 2
        tex = {"plain": "door", "silver": "door_s", "gold": "door_g"}.get(kind, "door_x")
        tex = self.t.get(tex, self.t["door"])
        if kind == "silver":
            keys["qdc_key"] = 1
        if kind == "gold":
            keys["qdc_key"] = 2
        hz = self.ceil / 2
        bx, by = (half, 10) if across == "x" else (10, half)
        b = [box(-bx, -by, -hz, bx, by, hz, tex, ofs=(64 if length % 2 else 0, 0))]
        if kind in ("silver", "gold"):
            lock = "qdc_lock_s" if kind == "silver" else "qdc_lock_g"
            b.append(box(-16, -14, -hz + 44, 16, 14, -hz + 76, lock, ofs=(16, 0)) if across == "x"
                     else box(-14, -16, -hz + 44, 14, 16, -hz + 76, lock, ofs=(16, 0)))
        self.brush_ent("qdc_door", cx, cy, hz, b, **keys)
        self.doors.append((cells, kind, keys))

    def cracked(self, *tiles, target=None):
        """A wall that explosions can open. What's behind it is a secret room."""
        for (x, y) in tiles:
            self.g[y][x] = FLOOR
            hz = self.ceil / 2
            keys = {"qdc_kind": 2}
            if target:
                keys["target"] = target
            self.brush_ent("qdc_breakable", x, y, hz, [box(-32, -32, -hz, 32, 32, hz, self.t["cracked"])], **keys)
            self.walls_x.append((x, y))
            self.no_torch.add((x, y))

    def key(self, which, x, y, **keys):
        self.ent("qdc_keyitem", x, y, 28, qdc_key=1 if which == "silver" else 2, **keys)
        self.mark("S" if which == "silver" else "G", x, y)
        self.keys.append((which, (int(x), int(y))))
        self.pedestal(x, y)

    def pedestal(self, x, y):
        px, py, _ = self.pos(x, y)
        z = self.height(x, y)
        self.spots.append((x, y))
        self.world.append(box(px - 14, py - 14, z, px + 14, py + 14, z + 6, self.t["trim"]))
        self.ents.append(("light", (px, py, z + 80), dict(light=220, _color="1 0.9 0.6")))

    def switch(self, x, y, target, message=None, **keys):
        z = self.height(x, y)
        b = [box(-14, -14, -20, 14, 14, 16, self.t["trim"]), box(-11, -16, -12, 11, -14, 10, "+0qdc_sw", scale=0.35),
             box(-11, -11, 16, 11, 11, 20, "+0qdc_sw", scale=0.35)]
        if message:
            keys["message"] = message
        self.brush_ent("qdc_switch", x, y, z + 20, b, target=target, **keys)
        self.mark("W", x, y)
        self.switches.append((target, (int(x), int(y))))
        px, py, _ = self.pos(x, y)
        self.ents.append(("light", (px, py - 40, z + 90), dict(light=240, _color="1 0.5 0.2")))

    def spikes(self, x, y, w, h):
        """A spike floor covering w x h tiles."""
        x1, y1, _ = self.pos(x - 0.5, y - 0.5)
        x2, y2, _ = self.pos(x + w - 0.5, y + h - 0.5)
        self.world.append(box(x1 + 2, y1 + 2, 0, x2 - 2, y2 - 2, 2, "qdc_grate"))
        self.ents.append(("qdc_trap_spikes", ((x1 + x2) / 2, (y1 + y2) / 2, 2),
                          dict(qdc_size=f"{x2 - x1 - 4:g} {y2 - y1 - 4:g} 0")))

    def blade(self, x, y, speed=170):
        b = [box(-12, -12, 0, 12, 12, 28, "qdc_metal"), box(-100, -5, 14, 100, 5, 22, "qdc_blade")]
        self.brush_ent("qdc_trap_blade", x, y, 0, b, speed=speed)

    def checkpoint(self, x, y):
        px, py, _ = self.pos(x, y)
        z = self.height(x, y)
        self.world.append(box(px - 14, py - 14, z, px + 14, py + 14, z + 20, self.t["trim"]))
        self.mark("C", x, y)
        self.ents.append(("qdc_checkpoint", (px, py, z + 26), {}))
        self.ents.append(("light", (px, py - 30, z + 90), dict(light=260, _color="1 0.7 0.35")))
        self.spots.append((x, y))

    def set_start(self, x, y):
        self.start = (int(x), int(y))
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            self.ent("info_player_start", x + dx, y + dy, 25, angle=90)

    def set_exit(self, x, y, **keys):
        self.exit = (int(x), int(y))
        self.mark("E", x, y)
        px, py, _ = self.pos(x, y)
        z = self.height(x, y)
        self.world.append(box(px - 56, py - 56, z, px + 56, py + 56, z + 4, self.t["trim"]))
        self.world.append(box(px - 46, py - 46, z + 4, px + 46, py + 46, z + 6, "*qdc_gate"))
        self.ents.append(("qdc_exit", (px, py, z + 28), keys))
        self.ents.append(("light", (px, py, z + 80), dict(light=320, _color="0.75 0.5 1")))

    def scatter(self, x, y, w, h, crates=0, barrels=0, urns=0):
        """Drop clutter against the walls of a room, clear of its doorways."""
        spots = []
        for j in range(y, y + h):
            for i in range(x, x + w):
                if self.at(i, j) not in (FLOOR, ALT, METAL) or (i, j) in self.used_tiles:
                    continue
                edges = [(i + dx, j + dy) for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))]
                if not any(self.solid(*e) for e in edges):
                    continue
                near_gap = False
                for dy in (-2, -1, 0, 1, 2):
                    for dx in (-2, -1, 0, 1, 2):
                        a, b = i + dx, j + dy
                        inside = x <= a < x + w and y <= b < y + h
                        if not inside and (not self.solid(a, b) or (a, b) in self.walls_x):
                            near_gap = True
                        if self.at(a, b) == HAZARD:
                            near_gap = True
                if not near_gap:
                    spots.append((i, j))
        taken = {(int(round(a)), int(round(b))) for a, b in self.spots} | {p for _, p in self.keys + self.switches}
        spots = [s for s in spots if s not in taken]
        self.rng.shuffle(spots)
        for n, make in ((crates, self.crate), (barrels, self.barrel), (urns, self.urn)):
            for _ in range(min(n, len(spots))):
                t = spots.pop()
                make(t)
                # crates like company
                if make == self.crate and spots and self.rng.random() < 0.5:
                    nxt = [s for s in spots if abs(s[0] - t[0]) + abs(s[1] - t[1]) == 1]
                    if nxt:
                        spots.remove(nxt[0])
                        self.crate(nxt[0])

    # --- checks -----------------------------------------------------------------
    def reach(self, blocked, jump=True, start=None):
        """Every tile you can walk (or jump one tile of pit) to."""
        def h(x, y):
            return RAISED.get(self.at(x, y), 0)
        seen = {start or self.start}
        q = deque(seen)
        while q:
            x, y = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                for step in (1, 2):
                    n = (x + dx * step, y + dy * step)
                    if step == 2:
                        mid = (x + dx, y + dy)
                        if not jump or self.at(*mid) != HAZARD:
                            continue
                    if self.solid(*n) or self.at(*n) == HAZARD or n in blocked or n in seen:
                        continue
                    if h(*n) - h(x, y) > 40:
                        continue
                    seen.add(n)
                    q.append(n)
        return seen

    def check(self):
        """Play the level on paper: gather keys and switches until the exit opens."""
        have = set()
        secret_block = set(self.walls_x)
        order = []
        while True:
            blocked = set(secret_block)
            for cells, kind, keys in self.doors:
                need = None
                if kind in ("silver", "gold"):
                    need = kind
                elif "targetname" in keys:
                    need = keys["targetname"]
                if need and need not in have:
                    blocked |= set(cells)
            seen = self.reach(blocked)
            new = [k for k, p in self.keys + self.switches if k not in have and
                   any((p[0] + dx, p[1] + dy) in seen for dx in (-1, 0, 1) for dy in (-1, 0, 1))]
            if not new:
                break
            order += new
            have |= set(new)
        assert self.exit in seen, (self.name, "exit can't be reached; got", order)
        assert not self.keys or all(k in have for k, _ in self.keys), (self.name, "key unreachable", have)
        for t in self.spots:
            t2 = (int(round(t[0])), int(round(t[1])))
            if t2 not in seen:
                everything = self.reach(set())
                assert t2 in everything, (self.name, "thing out of reach", t)
        self.secret = set()
        for y in range(self.h):
            for x in range(self.w):
                if not self.solid(x, y) and self.at(x, y) != HAZARD and (x, y) not in seen:
                    self.secret.add((x, y))
        print(f"  {self.name}: ok, order {order}, {len(seen)} floor tiles, {len(self.secret)} secret tiles, "
              f"{sum(1 for e in self.ents if e[0] == 'qdc_monster')} monsters")

    # --- brushes ------------------------------------------------------------------
    def merge(self, keyfn):
        """Join neighbouring tiles with the same key into rectangles."""
        done = set()
        for y in range(self.h):
            for x in range(self.w):
                k = keyfn(x, y)
                if k is None or (x, y) in done:
                    continue
                w = 1
                while x + w < self.w and (x + w, y) not in done and keyfn(x + w, y) == k and w < 8:
                    w += 1
                h = 1
                while y + h < self.h and h < 8 and all((i, y + h) not in done and keyfn(i, y + h) == k for i in range(x, x + w)):
                    h += 1
                for j in range(y, y + h):
                    for i in range(x, x + w):
                        done.add((i, j))
                x1, y1, _ = self.pos(x - 0.5, y - 0.5)
                yield k, x1, y1, x1 + w * TILE, y1 + h * TILE

    def cover_secrets(self):
        """The camera would see straight into secret rooms, so each is filled
        with blackness that vanishes when its cracked wall is blown open."""
        for n, (cx, cy) in enumerate(self.walls_x):
            region, q = set(), [(cx, cy)]
            while q:
                x, y = q.pop()
                for t in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if t in self.secret and t not in region:
                        region.add(t)
                        q.append(t)
            if not region:
                continue
            for (classname, keys, _), pos in zip([b for b in self.brush_ents if b[0] == "qdc_breakable" and b[1].get("qdc_kind") == 2], self.walls_x):
                if pos == (cx, cy):
                    keys["target"] = f"secret{n}"
            x0, y0 = min(x for x, _ in region), min(y for _, y in region)
            ox, oy, _ = self.pos(x0, y0)
            region.discard((cx, cy))
            # Two models: a slab on the floor and the space above it. The
            # camera's cut-away can slice the top one open; the slab still hides
            # the floor then.
            for z1, z2 in ((0, 8), (8, self.ceil)):
                brushes = [box(x1 - ox, y1 - oy, z1, x2 - ox, y2 - oy, z2, "qdc_black")
                           for _, x1, y1, x2, y2 in self.merge(lambda x, y: ("s",) if (x, y) in region else None)]
                self.brush_ent("qdc_cover", x0, y0, 0, brushes, targetname=f"secret{n}")

    def noise(self, x, y, n):
        r = random.Random((x // n) * 7919 + (y // n) * 104729 + self.number * 31 + n)
        return r.random()

    def soft(self, x, y, n):
        """The same with no corners: 0 to 1, in patches about n squares across."""
        i, j, u, v = x // n, y // n, x % n / n, y % n / n
        u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
        q = lambda a, b: self.noise((i + a) * n, (j + b) * n, n)
        return (q(0, 0) * (1 - u) + q(1, 0) * u) * (1 - v) + (q(0, 1) * (1 - u) + q(1, 1) * u) * v

    def bank_z(self, x, y):
        """How high the solid ground stands on this tile. It goes up and down, but never leaves one
        tile lower than most of what is round it: that looks like a pit somebody forgot to fill."""
        t = self.t
        step = t.get("bank_step", 4)
        base = lambda i, j: t["bank"][int(self.noise(i, j, step) * len(t["bank"]))]
        near = sorted(base(i, j) for i, j in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)) if self.at(i, j) == SOLID)
        return max(base(x, y), near[-2]) if len(near) > 1 else base(x, y)

    def build(self):
        t = self.t
        H = self.ceil
        W = self.world

        def floor_key(x, y):
            c = self.at(x, y)
            if c in (SOLID, PILLAR):
                return None
            if c == HOUSE:
                return (0, t["floor"])
            if c == HAZARD:
                return ("pit",)
            tex = t["floor"]
            if c == ALT or (c == FLOOR and (self.soft(x, y, 5) if t.get("ground") else self.noise(x, y, 2)) < t.get("patch", 0.14)):
                tex = t["floor2"]
            if c == METAL:
                tex = t["metal"]
            if c in t.get("tiles", {}):
                tex = t["tiles"][c]
            if c in RAISED:
                tex = t.get("raised", t["floor2"])
            return (self.height(x, y), tex)
        for k, x1, y1, x2, y2 in self.merge(floor_key):
            if k[0] == "pit":
                W.append(box(x1, y1, BASE, x2, y2, PIT, t["wall"]))
            else:
                W.append(box(x1, y1, BASE, x2, y2, k[0], t["side"], top=k[1]))
        for k, x1, y1, x2, y2 in self.merge(lambda x, y: ("l",) if self.at(x, y) == HAZARD else None):
            W.append(box(x1, y1, PIT, x2, y2, LIQUID, t["hazard"]))
        for k, x1, y1, x2, y2 in self.merge(lambda x, y: ("w", self.water(x, y), self.height(x, y)) if self.at(x, y) == WATER else None):
            W.append(box(x1, y1, k[2], x2, y2, k[2] + 9, k[1]))

        def wall_key(x, y):
            c = self.at(x, y)
            if c == PILLAR:
                return ("pillar",)
            if c != SOLID:
                return None
            near = any(0 <= x + dx < self.w and 0 <= y + dy < self.h and not self.solid(x + dx, y + dy)
                       for dx in (-1, 0, 1) for dy in (-1, 0, 1))
            if t.get("bank"):            # the woods: solid ground, higher than the paths, with trees on it
                return ("wall", t["wall2"] if self.noise(x, y, 5) < t.get("wall_mix", 0.3) else t["wall"], self.bank_z(x, y))
            if not near:
                return None
            return ("wall", t["wall2"] if self.noise(x, y, 3) < t.get("wall_mix", 0.3) else t["wall"])
        for k, x1, y1, x2, y2 in self.merge(wall_key):
            if k[0] == "pillar":
                W.append(box(x1 + 8, y1 + 8, BASE, x2 - 8, y2 - 8, H, t["pillar"]))
                W.append(box(x1, y1, BASE, x2, y2, 0, t["side"], top=t["floor"]))
                W.append(box(x1 + 2, y1 + 2, 0, x2 - 2, y2 - 2, 12, t["trim"]))
                W.append(box(x1 + 2, y1 + 2, H - 40, x2 - 2, y2 - 2, H, t["trim"]))
            elif t.get("bank"):
                W.append(box(x1, y1, BASE, x2, y2, k[2], k[1], top=t["bank_top"]))
                W.append(box(x1, y1, k[2], x2, y2, min(H, t.get("rail", 240)), "clip"))
            else:
                W.append(box(x1, y1, BASE, x2, y2, H, k[1]))
        # Lid over everything that's open.
        lid = t.get("sky") or t["wall"]
        if t.get("bank"):
            a, b, _ = self.pos(-0.5, -0.5)
            c, d = a + self.w * TILE, b + self.h * TILE
            for o in ((a, b, H, c, d, H + 16), (a, b, BASE - 16, c, d, BASE), (a - 16, b, BASE, a, d, H), (c, b, BASE, c + 16, d, H), (a, b - 16, BASE, c, b, H), (a, d, BASE, c, d + 16, H)):
                W.append(box(*o, lid))
            wall_key = lambda x, y: None
        for k, x1, y1, x2, y2 in self.merge(lambda x, y: ("c",) if not t.get("bank") and (wall_key(x, y) or not self.solid(x, y) or self.at(x, y) in (PILLAR, HOUSE)) else None):
            W.append(box(x1, y1, H, x2, y2, H + 16, lid))

        if t.get("dress", True):
            self.dress_walls()
        self.light()
        self.cover_secrets()

    def flat_wall(self, x, y, dx, dy):
        """Does floor tile x, y have a whole wall on its dx, dy side?"""
        if not (0 <= x < self.w and 0 <= y < self.h and 0 <= x + dx < self.w and 0 <= y + dy < self.h):
            return False
        return not self.solid(x, y) and self.at(x + dx, y + dy) == SOLID and not self.cut(x + dx, y + dy)

    def outcrop(self, x, y, dx, dy, z):
        """Broken rock along the foot of the wall on one side of a floor tile. dx, dy: which way the wall is.
        It ends where the wall does: past a corner it would stand on nothing, and show from above."""
        r, tex = self.rng, self.t["rough"]
        x1, y1, _ = self.pos(x - 0.5, y - 0.5)
        ax, ay = (1, 0) if dy else (0, 1)
        lo = -8 if self.flat_wall(x - ax, y - ay, dx, dy) else 0
        hi = TILE + (32 if self.flat_wall(x + ax, y + ay, dx, dy) else 0)

        def at(along, out, up):             # along the wall, out from it, up
            along = min(max(along, lo), hi)
            if dy:
                return (round(x1 + along), round(y1 + (TILE - out if dy > 0 else out)), round(up))
            return (round(x1 + (TILE - out if dx > 0 else out)), round(y1 + along), round(up))
        for i in range(1 if r.random() < 0.6 else 2):
            a = i * 32 + r.uniform(-6, 6)
            b = a + r.uniform(34, 58)
            tall, deep = r.uniform(24, 130), r.uniform(8, 18)
            b = min(b, hi)
            self.detail.append(shard(at(a, 0, z), at(b, 0, z), at(r.uniform(max(a, lo) + 6, b - 6), deep, z), at(r.uniform(max(a, lo), b), 0, z + tall), tex))

    def dress_walls(self):
        """Skirting, buttresses and torches on the walls the camera can see."""
        t, H, W = self.t, self.ceil, self.detail
        wall = W                       # walls inside a room are a model of their own (rooms.py)
        for y in range(1, self.h):
            run = 0
            for x in range(self.w):
                here = self.at(x, y) == SOLID and not self.solid(x, y - 1) and (x, y - 1) not in self.no_torch and (x, y) not in self.no_torch and not self.cut(x, y)
                if not here:
                    run = 0
                    continue
                run += 1
                if self.at(x, y - 1) == HAZARD:
                    continue
                W = self.detail = self.stand if (x, y) in self.inner else wall
                z = self.height(x, y - 1)
                x1, y1, _ = self.pos(x - 0.5, y - 0.5)
                if t.get("rough"):
                    if run % 4 != 3:
                        self.outcrop(x, y - 1, 0, 1, z)
                    # a pipe runs along it
                    W.append(box(x1, y1 - 11, H - 52, x1 + TILE, y1 - 1, H - 42, "qdc_metal", scale=0.5))
                else:
                    W.append(box(x1, y1 - 5, z, x1 + TILE, y1, z + 14, t["trim"]))
                    W.append(box(x1, y1 - 7, H - 22, x1 + TILE, y1, H - 8, t["trim"]))
                every = t.get("buttress", 4)
                if run % every == 1 and self.at(x + 1, y) == SOLID and self.at(x - 1, y) == SOLID:
                    W.append(box(x1 + 22, y1 - 12, z, x1 + 42, y1, H, t["pillar"]))
                    W.append(box(x1 + 20, y1 - 14, z, x1 + 44, y1, z + 11, t["trim"]))      # a foot, which stays when the rest fades
                elif run % every == 3:
                    if t.get("lamp"):
                        W.append(box(x1 + 16, y1 - 4, z + 72, x1 + 48, y1, z + 104, t["lamp"], scale=0.5))
                    else:
                        self.ents.append(("qdc_torch", (x1 + 32, y1 - 8, z + 72), {}))
                    self.ents.append(("light", (x1 + 32, y1 - 28, z + 96),
                                      dict(light=t.get("torch", 260), _color=t["torch_color"], style=self.rng.choice((0, 0, 10)) if t.get("lamp") else 1)))
        self.detail = wall

    def dress_sides(self):
        """The other walls: skirting, ribs, and a rail along the top."""
        t, H, W = self.t, self.ceil, self.detail
        wall = W
        for dx, dy in ((-1, 0), (1, 0), (0, -1)):              # which way the wall is from the floor
            for y in range(self.h):
                for x in range(self.w):
                    if not (0 <= x + dx < self.w and 0 <= y + dy < self.h) or self.at(x + dx, y + dy) != SOLID or self.solid(x, y) or self.cut(x + dx, y + dy):
                        continue
                    if (x + dx, y + dy) in self.no_torch or (x, y) in self.no_torch or self.at(x, y) == HAZARD:
                        continue
                    W = self.detail = self.stand if (x + dx, y + dy) in self.inner else wall
                    z = self.height(x, y)
                    x1, y1, _ = self.pos(x - 0.5, y - 0.5)

                    def strip(d, a, b, z1, z2, tex):          # d deep, from a to b along the wall
                        if dx:
                            wx = x1 if dx < 0 else x1 + TILE
                            W.append(box(min(wx, wx - dx * d), y1 + a, z1, max(wx, wx - dx * d), y1 + b, z2, tex))
                        else:
                            W.append(box(x1 + a, y1, z1, x1 + b, y1 + d, z2, tex))
                    if t.get("rough"):
                        self.outcrop(x, y, dx, dy, z)
                    else:
                        strip(4, 0, TILE, z, z + 14, t["trim"])
                    if (x if dy else y) % 4 == 2:
                        strip(9, 22, 42, z, H, t["pillar"])
                        strip(11, 20, 44, z, z + 11, t["trim"])     # a foot, which stays when the rest fades
        self.detail = wall

    def light(self):
        t = self.t
        step = t.get("light_step", 4)
        for y in range(1, self.h - 1, step):
            for x in range(1, self.w - 1, step):
                # the open tile nearest the middle of this block
                best = None
                for j in range(y, min(y + step, self.h - 1)):
                    for i in range(x, min(x + step, self.w - 1)):
                        if not self.solid(i, j) and self.at(i, j) != HAZARD:
                            d = (i - x - 1.5) ** 2 + (j - y - 1.5) ** 2
                            if best is None or d < best[0]:
                                best = (d, i, j)
                if best:
                    px, py, _ = self.pos(best[1], best[2])
                    self.ents.append(("light", (px, py, self.ceil - 40), dict(light=t["ambient"], _color=t["ambient_color"])))
        if t.get("hazard_light"):
            n = 0
            for y in range(self.h):
                for x in range(self.w):
                    if self.at(x, y) == HAZARD and (x + 2 * y) % 5 == 0:
                        px, py, _ = self.pos(x, y)
                        self.ents.append(("light", (px, py, 24), dict(light=t["hazard_light"], _color=t["hazard_color"])))

    # --- output ---------------------------------------------------------------------
    def write_trees(self, path):
        """Scenery by the thousand is the client's business (csqc/trees.qc): sorted into
        squares of 512 units, so it only has to look at the ones around the hero."""
        S = 512
        w = (self.w * TILE) // S + 1
        lots = {}
        for e in [e for e in self.ents if e[0] == "qdc_scenery"]:
            (x, y, z), k = e[1], e[2]
            self.ents.remove(e)
            lots.setdefault(int((y - self.oy) // S) * w + int((x - self.ox) // S), []).append((k["netname"], k["height"], k["angle"], round(x), round(y), round(z)))
        kinds = sorted({e[0] for v in lots.values() for e in v})
        out = [f"{w} {self.h * TILE // S + 1} {self.ox} {self.oy} {sum(map(len, lots.values()))}", " ".join(kinds)]
        for b in sorted(lots):
            out += [f"{b} {kinds.index(n)} {s:g} {a % 360} {x} {y} {z}" for n, s, a, x, y, z in lots[b]]
        open(path, "w").write("\n".join(out) + "\n")
        print(f"  {len(out) - 2} trees and such")

    def write(self, path, tiles_path):
        t = self.t
        out = [f"// {self.title}. Generated by tools/make_levels.py", "{", '"classname" "worldspawn"', '"wad" "qdc.wad"',
               f'"message" "{self.title}"', f'"qdc_zone" "{self.number}"', f'"_minlight" "{t.get("minlight", 34)}"']
        for k, v in t.get("world", {}).items():
            out.append(f'"{k}" "{v}"')
        for faces in self.world:
            out += ["{", *faces, "}"]
        out.append("}")
        if self.detail:
            out += ["{", '"classname" "func_detail"']
            for faces in self.detail:
                out += ["{", *faces, "}"]
            out.append("}")
        for classname, keys, bl in self.brush_ents:
            out += ["{", f'"classname" "{classname}"', f'"_minlight" "{t.get("minlight", 34) + 10}"']
            out += [f'"{k}" "{v}"' for k, v in keys.items()]
            for faces in bl:
                out += ["{", *faces, "}"]
            out.append("}")
        if t.get("grown"):
            self.write_trees(tiles_path.replace(".txt", "_trees.txt"))
        for classname, o, keys in self.ents:
            out += ["{", f'"classname" "{classname}"', f'"origin" "{o[0]:g} {o[1]:g} {o[2]:g}"']
            out += [f'"{k}" "{v}"' for k, v in keys.items() if v not in (None, "")]
            out.append("}")
        open(path, "w").write("\n".join(out) + "\n")

        if self.views:
            open(tiles_path.replace(".txt", "_views.txt"), "w").write("\n".join(self.views) + "\n")

        # Minimap grid, south row first. S = secret, D = door, X = cracked wall.
        rows = []
        doors = {c for cells, _, _ in self.doors for c in cells}
        for y in range(self.h):
            row = ""
            for x in range(self.w):
                c = self.at(x, y)
                if (x, y) in self.walls_x:
                    row += "X"
                elif self.solid(x, y):
                    row += "#"
                elif (x, y) in self.secret:
                    row += "S"
                elif (x, y) in doors:
                    row += "D"
                else:
                    row += "~" if c == HAZARD or (c == WATER and self.t.get("sky")) else "."
            rows.append(row)
        open(tiles_path, "w").write(f"{self.w} {self.h} {self.ox} {self.oy}\n" + "\n".join(rows + self.marks) + "\n")
        print(f"  wrote {path}: {len(self.world)} brushes, {len(self.brush_ents)} brush models, {len(self.ents)} entities")
