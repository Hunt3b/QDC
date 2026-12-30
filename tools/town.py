"""The town of Hallowmere and the country around it (qdc_village.map).

A walled market town stands in the middle with the portal in its square. Four
gates lead out to the fields (south), the drowned marsh (west), the graveyard
(north), the forest (east) and the place where the first strangers came through
(south-east). Beyond those is an outer ring of country that nobody in the town
goes to any more, with an old track running all the way round it. Monsters live
outside; the wards on the walls keep them there.
"""
import math
import random

from qmap import ALT, FLOOR, HAZARD, HOUSE, METAL, SOLID, TILE, WATER, Level, box, plane, prism, roof, shard
from homes import door, open_house
from tavern import tavern

# Tiles are counted from the corner of the inner country, which is 100 across;
# the outer ring lies OUT tiles beyond it on every side.
OUT = 22
LO, HI = -OUT, 100 + OUT
# extra ground, by letter (a-d are sunken floors: see RAISED in qmap.py)
GROUND = {"x": "vil_blight", "q": "vil_grass", "f": "vil_soil", "y": "vil_dirt", "k": "vil_block"}
TOWN = (30, 32, 40, 38)                         # x, y, w, h of the wall


def slope(a, b, c, tex, scale=.75):
    """A three-sided piece of ground whose corners are at different heights. Anticlockwise."""
    f = lambda p, q, r: f"{plane((p, q, r))} {tex} 0 0 0 {scale:g} {scale:g}"
    x, y = a[:2]
    out = [f((x, y, -6), (x + 1, y, -6), (x, y + 1, -6)), f(a, c, b)]
    for p, q in ((a, b), (b, c), (c, a)):
        out.append(f((q[0], q[1], -6), (p[0], p[1], -6), (q[0], q[1], -5)))
    return out


def hull(points):
    """The outline round a handful of points, anticlockwise."""
    p = sorted({(q[0], q[1]) for q in points})

    def half(p):
        out = []
        for q in p:
            while len(out) > 1 and (out[-1][0] - out[-2][0]) * (q[1] - out[-2][1]) - (out[-1][1] - out[-2][1]) * (q[0] - out[-2][0]) <= 0:
                out.pop()
            out.append(q)
        return out[:-1]
    return half(p) + half(p[::-1])


# Where the two that hit the crops lie
IN_THE_CORN = ((20, 12, 3.4), (37, 12, 2))


class Shifted(list):
    """A list that starts at LO."""
    def __getitem__(self, i):
        return list.__getitem__(self, i - LO)

    def __setitem__(self, i, v):
        list.__setitem__(self, i - LO, v)


class Ground:
    def __init__(self, rows):
        self.rows = [Shifted(r) for r in rows]

    def __getitem__(self, y):
        return self.rows[y - LO]


class Town(Level):
    pack_n = 0                            # packs of monsters so far
    pack_of = None                        # ... and which one each belongs to, by where it stands

    def __init__(self, theme):
        super().__init__("qdc_village", 0, "Hallowmere", HI - LO, HI - LO, dict(theme, tiles=GROUND), 3)
        self.g = Ground(self.g)
        self.sky = random.Random(31)      # its own dice, so that nothing else moves
        self.blast = []
        self.ox += OUT * TILE
        self.oy += OUT * TILE

    def at(self, x, y):
        return self.g[y][x] if LO <= x < HI and LO <= y < HI else SOLID

    def settle(self):
        """Everything is in place: count tiles from the corner of the map, as the rest of the tools do."""
        self.g = [list(r) for r in self.g.rows]
        self.ox -= OUT * TILE
        self.oy -= OUT * TILE
        self.start, self.exit = [(x + OUT, y + OUT) for x, y in (self.start, self.exit)]
        self.spots = [(x + OUT, y + OUT) for x, y in self.spots]
        self.used_tiles = {(x + OUT, y + OUT) for x, y in self.used_tiles}
        self.marks = [f"{c} {float(x) + OUT:g} {float(y) + OUT:g}" for c, x, y in (k.split() for k in self.marks)]
        self.at = super().at

    def free(self, x, y, w=1, h=1):
        return all(self.at(i, j) in (FLOOR, ALT, "y", "x", "q") and (i, j) not in self.used_tiles for j in range(y, y + h) for i in range(x, x + w))

    def use(self, x, y, w=1, h=1):
        self.used_tiles |= {(i, j) for j in range(y, y + h) for i in range(x, x + w)}

    def disc(self, ch, cx, cy, r, only=None, rough=0.0):
        for y in range(int(cy - r - 1), int(cy + r + 2)):
            for x in range(int(cx - r - 1), int(cx + r + 2)):
                if math.hypot(x - cx, y - cy) <= r + self.rng.uniform(-rough, rough) and self.at(x, y) != SOLID and (only is None or self.at(x, y) in only):
                    self.g[y][x] = ch

    def lamp(self, x, y, colour="1 0.62 0.28", light=300, fire=True):
        """A brazier on a post."""
        px, py, _ = self.pos(x, y)
        self.detail += [box(px - 4, py - 4, 0, px + 4, py + 4, 44, "vil_beam"), box(px - 10, py - 10, 44, px + 10, py + 10, 52, "qdc_metal", scale=0.5)]
        if fire:
            self.ents.append(("qdc_bigflame", (px, py, 58), {}))
        self.ents.append(("light", (px, py - 8, 84), dict(light=light, _color=colour, style=1)))

    def light_at(self, x, y, z, light, colour, style=0):
        px, py, _ = self.pos(x, y)
        self.ents.append(("light", (px, py, z), dict(light=light, _color=colour, style=style)))

    def tree(self, x, y, kind=None):
        """Never on a road or in a doorway."""
        t = (int(round(x)), int(round(y)))
        if not self.free(*t):
            return False
        self.use(*t)
        px, py, _ = self.pos(x, y)
        self.world.append(box(px - 9, py - 9, 0, px + 9, py + 9, 90, "clip"))
        self.ents.append(("qdc_tree", (px, py, 0), dict(qdc_kind=kind or self.rng.choice((1, 1, 2, 2, 3)), angle=self.rng.randrange(360), height=round(self.rng.uniform(.8, 1.35), 2))))
        return True

    # --- buildings -------------------------------------------------------------
    def shell(self, x1, y1, z1, x2, y2, z2, tex, t=10, **k):
        """Four walls around nothing, so there's a room to see when the camera cuts them away."""
        self.detail += [box(x1, y1, z1, x2, y1 + t, z2, tex, **k), box(x1, y2 - t, z1, x2, y2, z2, tex, **k),
                        box(x1, y1 + t, z1, x1 + t, y2 - t, z2, tex, **k), box(x2 - t, y1 + t, z1, x2, y2 - t, z2, tex, **k)]

    def indoors(self, x1, y1, x2, y2, z=10):
        """A table, a bed and a hearth, all low enough to stay when the walls are cut."""
        D, r = self.detail, self.rng
        D.append(box(x1 + 24, y2 - 60, z, x1 + 60, y2 - 14, z + 2, "vil_banner", scale=0.5))
        q, s = r.uniform(x1 + 90, x2 - 90), r.uniform(y1 + 60, y2 - 60)
        D.append(box(q - 30, s - 18, z, q + 30, s + 18, z + 2, "crate_a", scale=0.5))
        D.append(box(x2 - 56, y2 - 40, z, x2 - 16, y2 - 12, z + 2, "vil_castle", scale=0.5))
        self.ents.append(("light", ((x1 + x2) / 2, (y1 + y2) / 2, 60), dict(light=230, _color="1 0.6 0.25")))

    def house(self, x, y, w, d, floors=1, roof_tex="vil_thatch", wall="vil_timber", lit=True, sign=None, who=None, room=None):
        """Timber-framed, the upper floor jutting out, its door towards the camera. who: somebody lives there, and it opens (homes.py)"""
        had = len(self.detail), len(self.ents)
        self.rect(HOUSE, x, y, w, d)
        a, b, _ = self.pos(x - 0.5, y - 0.5)
        x1, y1, x2, y2 = a + 8, b + 12, a + w * TILE - 8, b + d * TILE - 8
        D = self.detail
        D.append(box(x1 - 4, y1 - 4, 0, x2 + 4, y2 + 4, 10, "vil_castle", top="crate_b"))
        self.shell(x1, y1, 10, x2, y2, 80, wall, scale=0.625, ofs=(0, 0))
        self.indoors(x1, y1, x2, y2)
        z = 80
        if floors > 1:
            self.shell(x1 - 9, y1 - 11, 76, x2 + 9, y2 + 4, 84, "vil_beam", t=20)
            self.shell(x1 - 7, y1 - 9, 84, x2 + 7, y2 + 4, 148, wall, scale=0.5)
            z = 148
        mid = (x1 + x2) / 2 + self.rng.choice((-1, 0, 1)) * (w - 3) * 14
        D.append(box(mid - 25, y1 - 5, 0, mid + 25, y1, 78, "vil_beam"))
        if who is None:
            door(self, mid + 21, y1 - 8, y1 - 9, 1, 42, 6.5, 72, 1 if lit else 2)
        D.append(box(mid - 26, y1 - 24, 0, mid + 26, y1 - 5, 6, "vil_block"))
        n = 0
        for fl in range(floors):
            wx = x1 + 34
            while wx < x2 - 24:
                if fl or abs(wx - mid) > 48:
                    zz, yy = (38, y1) if not fl else (104, y1 - 9)
                    on = lit and self.rng.random() < 0.65
                    D.append(box(wx - 13, yy - 3, zz, wx + 13, yy, zz + 26, "vil_window" if on else "vil_glass", scale=0.81 if on else 0.5, ofs=(16, 0)))
                    if on:
                        n += 1
                        self.ents.append(("light", (wx, yy - 26, zz + 8), dict(light=150, _color="1 0.7 0.3")))
                wx += 62
        rise = (y2 - y1) * 0.46
        D.append(roof(x1 - 16, y1 - 20, x2 + 16, y2 + 14, z, rise, roof_tex, wall))
        cx = x2 - 40
        D.append(box(cx - 13, (y1 + y2) / 2 + 6, z, cx + 13, (y1 + y2) / 2 + 32, z + rise + 26, "vil_castle"))
        if sign:
            D.append(box(mid + 34, y1 - 40, 66, mid + 38, y1, 70, "vil_beam"))
            D.append(box(mid + 35, y1 - 38, 40, mid + 37, y1 - 14, 64, sign, scale=0.4))
        self.used_tiles |= {(x + i, y - 1) for i in range(w)}
        if who is not None:
            # (its dice have been thrown, so that nothing else in the country moves)
            del self.detail[had[0]:], self.ents[had[1]:]
            open_house(self, x, y, w, d, floors, roof_tex, wall, sign, mid, who, room)

    def ruin(self, x, y, w, d):
        """What's left of one."""
        self.rect("y", x, y, w, d)
        a, b, _ = self.pos(x - 0.5, y - 0.5)
        r = self.rng
        x2, y2 = a + w * TILE, b + d * TILE
        for n in range(w):
            if r.random() < 0.8:
                self.detail.append(box(a + n * TILE, y2 - 14, 0, a + n * TILE + TILE, y2, r.choice((20, 44, 72, 90)), "vil_castle"))
                self.g[y + d - 1][x + n] = "y"
            if n != w // 2 and r.random() < 0.7:
                self.detail.append(box(a + n * TILE, b, 0, a + n * TILE + TILE, b + 12, r.choice((10, 22, 34)), "vil_castle"))
        for n in range(d):
            for xx in (a, x2 - 12):
                if r.random() < 0.75:
                    self.detail.append(box(xx, b + n * TILE, 0, xx + 12, b + n * TILE + TILE, r.choice((14, 30, 56, 70)), "vil_castle"))
        for _ in range(3):
            q, s = r.uniform(a + 30, x2 - 90), r.uniform(b + 30, y2 - 30)
            self.detail.append(box(q, s, 0, q + 70, s + 9, 8, "vil_beam"))
        self.light_at(x + w / 2, y + d / 2, 60, 260, "1 0.4 0.15", 1)

    def wall(self):
        """The town wall: battlements, corner towers and four gatehouses."""
        x, y, w, h = TOWN
        gates = {(i, y) for i in range(48, 52)} | {(i, y + h - 1) for i in range(48, 52)} | {(x, j) for j in range(49, 53)} | {(x + w - 1, j) for j in range(49, 53)}
        ring = [(i, j) for i in range(x, x + w) for j in range(y, y + h) if i in (x, x + w - 1) or j in (y, y + h - 1)]
        for t in ring:
            if t not in gates:
                self.g[t[1]][t[0]] = HOUSE
        D = self.detail

        def stretch(i0, j0, i1, j1):
            a, b, _ = self.pos(i0 - 0.5, j0 - 0.5)
            c, d, _ = self.pos(i1 + 0.5, j1 + 0.5)
            D.append(box(a + 2, b + 2, 0, c - 2, d - 2, 10, "vil_block"))
            self.shell(a + 6, b + 6, 10, c - 6, d - 6, 104, "vil_castle", t=12)
            D.append(box(a + 6, b + 6, 104, c - 6, d - 6, 108, "vil_block"))
            along = i1 > i0
            k = a + 6 if along else b + 6
            while k < (c if along else d) - 20:
                for s in (0, 1):
                    if along:
                        o = b + 6 if not s else d - 18
                        D.append(box(k, o, 108, k + 24, o + 12, 126, "vil_block"))
                    else:
                        o = a + 6 if not s else c - 18
                        D.append(box(o, k, 108, o + 12, k + 24, 126, "vil_block"))
                k += 48
        X, Y = x + w - 1, y + h - 1
        stretch(x + 1, y, 47, y), stretch(52, y, X - 1, y), stretch(x + 1, Y, 47, Y), stretch(52, Y, X - 1, Y)
        stretch(x, y + 1, x, 48), stretch(x, 53, x, Y - 1), stretch(X, y + 1, X, 48), stretch(X, 53, X, Y - 1)

        def tower(i, j, half=50, top=176):
            px, py, _ = self.pos(i, j)
            D.append(box(px - half - 4, py - half - 4, 0, px + half + 4, py + half + 4, 11, "vil_block"))
            self.shell(px - half, py - half, 11, px + half, py + half, top - 14, "vil_castle", t=14)
            D.append(box(px - half - 6, py - half - 6, top - 14, px + half + 6, py + half + 6, top, "vil_block"))
            for sx in (-1, 0, 1):
                for sy in (-1, 0, 1):
                    if sx or sy:
                        D.append(box(px + sx * (half - 7) - 11, py + sy * (half - 7) - 11, top, px + sx * (half - 7) + 11, py + sy * (half - 7) + 11, top + 18, "vil_block"))
            self.use(int(i), int(j))
            for a in (-1, 0, 1):
                for b in (-1, 0, 1):
                    if self.at(int(i) + a, int(j) + b) == FLOOR and math.hypot(a, b) <= 1 and half > 44:
                        self.use(int(i) + a, int(j) + b)
        for i in (x, X):
            for j in (y, Y):
                tower(i, j)
        for i, j, dx, dy in ((47, y, 1, 0), (52, y, 1, 0), (47, Y, 1, 0), (52, Y, 1, 0), (x, 48, 0, 1), (x, 53, 0, 1), (X, 48, 0, 1), (X, 53, 0, 1)):
            tower(i, j, 42, 164)
            px, py, _ = self.pos(i, j)
            # banners, and the ward-stone burning on top
            D.append(box(px - 16, py - 45, 50, px + 16, py - 42, 132, "vil_banner", scale=0.5, ofs=(0, 0)))
            self.ents.append(("qdc_ward", (px, py, 190), {}))
            self.ents.append(("light", (px, py - 60, 110), dict(light=280, _color="0.5 0.75 1")))
        for j in (y, Y):            # the arches over the two gates you see from the front
            a, b, _ = self.pos(47.5, j - 0.4)
            D.append(box(a, b, 128, a + 256, b + 50, 150, "vil_castle"))

    def church(self, x, y):
        w, d = 9, 6
        self.rect(HOUSE, x, y, w, d)
        a, b, _ = self.pos(x - 0.5, y - 0.5)
        x1, y1, x2, y2 = a + 10, b + 12, a + w * TILE - 10, b + d * TILE - 10
        D = self.detail
        D.append(box(x1 - 6, y1 - 6, 0, x2 + 6, y2 + 6, 10, "vil_block", top="dun_floor"))
        self.shell(x1, y1, 10, x2, y2, 132, "vil_castle", t=16)
        for i in range(5):          # pews
            D.append(box(x1 + 150 + i * 60, y1 + 50, 10, x1 + 166 + i * 60, y2 - 50, 12, "vil_beam"))
        D.append(box(x2 - 70, (y1 + y2) / 2 - 40, 10, x2 - 40, (y1 + y2) / 2 + 40, 12, "vil_banner", scale=0.8))
        self.ents.append(("light", ((x1 + x2) / 2 + 60, (y1 + y2) / 2, 70), dict(light=380, _color="1 0.65 0.3")))
        D.append(roof(x1 - 12, y1 - 16, x2 + 12, y2 + 12, 132, 120, "vil_roof", "vil_castle"))
        for i in range(5):
            bx = x1 + 100 + i * 90
            D.append(box(bx - 12, y1 - 18, 0, bx + 12, y1, 116, "vil_block"))
            if i < 4:
                D.append(box(bx + 28, y1 - 4, 44, bx + 62, y1, 112, "vil_window", scale=1.06, ofs=(16, 0)))
                self.ents.append(("light", (bx + 45, y1 - 34, 70), dict(light=190, _color="1 0.65 0.3")))
        # the tower, with its door
        tx = x1 + 34
        D.append(box(tx - 58, y1 - 40, 0, tx + 58, y1 + 76, 10, "vil_castle", top="dun_floor"))
        self.shell(tx - 58, y1 - 40, 10, tx + 58, y1 + 76, 236, "vil_castle", t=14)
        D.append(box(tx - 64, y1 - 46, 222, tx + 64, y1 + 82, 236, "vil_block"))
        D.append(roof(tx - 62, y1 - 44, tx + 62, y1 + 80, 236, 62, "vil_roof", "vil_castle"))
        D.append(box(tx - 28, y1 - 44, 0, tx + 28, y1 - 40, 88, "vil_door", scale=0.61, ofs=(64, 0)))
        D.append(box(tx - 20, y1 - 43, 150, tx + 20, y1 - 40, 204, "qdc_black"))
        D.append(box(tx - 40, y1 - 70, 0, tx + 40, y1 - 40, 8, "vil_block"))
        self.ents.append(("light", (tx, y1 - 90, 80), dict(light=260, _color="1 0.7 0.35", style=1)))
        self.used_tiles |= {(x + i, y - 1) for i in range(w)}
        for i in range(3):
            if self.at(x + i, y - 1) == FLOOR:
                self.g[y - 1][x + i] = METAL

    def grave(self, x, y):
        px, py, _ = self.pos(x, y)
        r = self.rng
        px += r.uniform(-8, 8)
        k = r.random()
        if k < 0.65:
            h = r.choice((26, 30, 34))
            self.detail.append(box(px - 13, py + 16, 0, px + 13, py + 23, h, "vil_slab", scale=0.5, ofs=(0, 0)))
        elif k < 0.85:
            self.detail += [box(px - 3, py + 17, 0, px + 3, py + 22, 40, "vil_block"), box(px - 13, py + 17, 24, px + 13, py + 22, 30, "vil_block")]
        self.detail.append(box(px - 12, py - 26, 0, px + 12, py + 14, 3 if r.random() < 0.7 else 1, "vil_dirt"))
        self.use(int(round(x)), int(round(y)))

    def blot(self, x, y, r, tex, z=.6, rough=.3, n=13, scale=1.0):
        """A stain on the ground with a ragged edge, which tiles can't have. r in tiles."""
        c, (px, py, _) = self.sky, self.pos(x, y)
        ring = []
        for i in range(n):
            a, d = (i + c.uniform(-.3, .3)) * math.tau / n, r * c.uniform(1 - rough, 1 + rough)
            while d > .3 and self.at(int(round(x + math.cos(a) * d)), int(round(y + math.sin(a) * d))) in (SOLID, WATER, HOUSE):
                d -= .3
            ring.append((round(px + math.cos(a) * d * TILE), round(py + math.sin(a) * d * TILE)))
        for i in range(n):
            p = [(round(px), round(py)), ring[i], ring[(i + 1) % n]]
            if (p[1][0] - p[0][0]) * (p[2][1] - p[0][1]) - (p[1][1] - p[0][1]) * (p[2][0] - p[0][0]) > 40:
                self.detail.append(prism(p, -4, z, tex, scale=scale))

    def fallen(self, x, y, r):
        """Something from the sky, and what it did to the ground. (x, y): where it
        lies, r: how far the rim is from it, in tiles. They all came from the same
        quarter of the sky, so all the furrows point the same way."""
        self.disc("q", x, y, r, only=(FLOOR, ALT), rough=0.8)
        px, py, _ = self.pos(x, y)
        c, D = self.sky, self.detail
        came = math.radians(212 + c.uniform(-14, 14))
        n, foot, crest, bowl = 16, r * 66, r * 47, r * 31
        ring = {k: [] for k in ("foot", "crest", "bowl")}
        for i in range(n):
            a = i * math.tau / n + c.uniform(-.07, .07)
            off = abs((a - came + math.pi) % math.tau - math.pi)
            gap = min(1, max(.12, (off - .3) * 1.6))             # no rim where it came in
            for k, d, z in (("foot", foot * c.uniform(.9, 1.14), 0), ("crest", crest * c.uniform(.93, 1.08), (17 + r * 4.6) * c.uniform(.62, 1.15) * gap), ("bowl", bowl * c.uniform(.94, 1.05), 1)):
                ring[k].append((round(px + math.cos(a) * d), round(py + math.sin(a) * d), round(z)))
        for i in range(n):
            j = (i + 1) % n
            for outer, inner, tex in (("foot", "crest", "vil_scar"), ("crest", "bowl", "vil_scar")):
                p, q, s, u = ring[outer][i], ring[outer][j], ring[inner][j], ring[inner][i]
                D.append(slope(p, q, s, tex))
                D.append(slope(p, s, u, tex))
        D.append(prism(hull(ring["bowl"]), -4, 1, "vil_scar", scale=.75))
        self.blot(x, y, bowl / TILE * 1.12, "vil_slag", 4, .24, 15, .75)
        for i in range(round(13 + r * 3)):              # flung out along the ground
            a, w, d = c.uniform(0, math.tau), c.uniform(.05, .13), foot * c.uniform(1.15, 1.75)
            p = [(round(px + math.cos(a + o) * k), round(py + math.sin(a + o) * k)) for o, k in ((-w, foot * .8), (c.uniform(-.05, .05), d), (w, foot * .8))]
            if self.at(int(round(x + math.cos(a) * d / TILE)), int(round(y + math.sin(a) * d / TILE))) not in (SOLID, WATER, HOUSE):
                D.append(prism(p, -4, .5, "vil_scar", scale=.75))
        # What was thrown out of it
        for i in range(round(4 + r * 2)):
            a = came + math.pi + c.uniform(-2.2, 2.2)
            d, k = crest * c.uniform(.95, 1.25), c.uniform(9, 17) * (.6 + r * .2)
            q, s = px + math.cos(a) * d, py + math.sin(a) * d
            base = [(q + k * math.cos(a + w) * .8, s + k * math.sin(a + w) * .8, -4) for w in (0, 2.1, 4.2)]
            D.append(shard(*[tuple(round(v) for v in w) for w in base], (round(q + math.cos(a) * k * 1.5), round(s + math.sin(a) * k * 1.5), min(42, round(k * c.uniform(1.9, 3.1)))), "vil_star" if i % 3 else "vil_scar", .6))
        big = round(r / 2.5, 2)
        self.ents.append(("qdc_meteor", (px, py, 0), dict(netname=str(c.choice((1, 1, 2, 2, 3)) if r > 2.1 else 1), height=big, angle=c.randrange(360))))
        k = 32 * big
        self.world.append(prism([(round(px + k * math.cos(w * math.tau / 8 + .39)), round(py + k * math.sin(w * math.tau / 8 + .39))) for w in range(8)], 0, 90, "clip"))
        self.light_at(x, y - 0.5 - r * 0.12, 44, 290 + r * 40, "1 0.38 0.1", 12)
        self.light_at(x, y, 170, 200 + r * 46, "0.62 0.2 0.6", 12)
        m = math.ceil(r * .74)
        for i in range(-m, m + 1):
            for j in range(-m, m + 1):
                if math.hypot(i, j) <= r * .74:
                    self.use(int(round(x)) + i, int(round(y)) + j)
        self.furrow(x, y, r, came)
        self.blast.append((x, y, r))

    def furrow(self, x, y, r, came):
        """Where it touched the ground first."""
        if r < 2.4:
            return
        c, D = self.sky, self.detail
        dx, dy = math.cos(came), math.sin(came)
        d, last = r * .86, r * 1.7 + 3.4
        while d < last:
            d += .55
            i, j = x + dx * d, y + dy * d
            t = (int(round(i)), int(round(j)))
            if self.at(*t) not in (FLOOR, ALT, "x", "y", "q") or t in self.used_tiles:
                break
            fade = 1 - (d - r * .86) / (last - r * .86 + .6)
            px, py, _ = self.pos(i, j)
            if c.random() < .8:
                self.blot(i, j, .45 + .42 * fade, "vil_scar", .5, .32, 9, .75)
            for s in (-1, 1):                       # turned up on both sides
                w = (26 + 22 * fade) * c.uniform(.9, 1.15)
                q, v, k = px - dy * w * s, py + dx * w * s, c.uniform(15, 24)
                h = (5 + 13 * fade) * c.uniform(.6, 1.2)
                base = [(q + dx * k * 1.3, v + dy * k * 1.3), (q - dy * k * s * .8, v + dx * k * s * .8), (q - dx * k * 1.3, v - dy * k * 1.3), (q + dy * k * s * .45, v - dx * k * s * .45)]
                base = [(round(o), round(e)) for o, e in base]
                D.append(shard(*[(*o, -4) for o in (base[0], base[1], base[2])], (round(q - dy * 3 * s), round(v + dx * 3 * s), round(h)), "vil_scar", .75))
                D.append(shard(*[(*o, -4) for o in (base[0], base[3], base[2])], (round(q - dy * 3 * s), round(v + dx * 3 * s), round(h)), "vil_scar", .75))
            if c.random() < .75 * fade + .15:       # and still soft in the middle
                k = (8 + 14 * fade) * c.uniform(.7, 1.1)
                a0 = c.uniform(0, 1)
                D.append(prism(hull([(round(px + k * (1.5 * dx * math.cos(a0 + w) - dy * math.sin(a0 + w)) * c.uniform(.8, 1.2)), round(py + k * (1.5 * dy * math.cos(a0 + w) + dx * math.sin(a0 + w)) * c.uniform(.8, 1.2))) for w in (0, 1.05, 2.1, 3.14, 4.2, 5.24)]), -4, 1.2, "vil_slag", scale=.75))
            if c.random() < .3:
                self.ents.append(("qdc_scenery", (px + c.uniform(-34, 34), py + c.uniform(-34, 34), 0), dict(netname="ember", height=round(c.uniform(.4, .8), 2), angle=c.randrange(360))))

    # --- what grows and what lies about --------------------------------------
    def stand(self, what, x, y, size, half):
        """Something tall enough to walk around."""
        px, py, _ = self.pos(x, y)
        self.world.append(box(px - half, py - half, 0, px + half, py + half, 90, "clip"))
        self.ents.append(("qdc_scenery", (px, py, 0), dict(netname=what, height=round(size, 2), angle=self.sky.randrange(360))))
        self.use(int(round(x)), int(round(y)))

    def grow(self, what, x, y, size):
        px, py, _ = self.pos(x, y)
        self.ents.append(("qdc_scenery", (px, py, 0), dict(netname=what, height=round(size, 2), angle=self.sky.randrange(360))))

    def rock(self, x, y, size):
        """Weathered into cakes, one on top of the other."""
        c, (px, py, _) = self.sky, self.pos(x, y)
        turn, z, lay = c.uniform(0, 1), -4, c.choice((1, 2, 2, 3))
        ring = [(round(px + size * w * math.cos(turn + a * math.tau / 7)), round(py + size * w * .8 * math.sin(turn + a * math.tau / 7))) for a, w in ((a, c.uniform(.78, 1.14)) for a in range(7))]
        for k in range(lay):
            ring = hull(ring)
            h = round(size * c.uniform(.42, .66) + 4 * (not k))
            h = min(h, 38 - z)                         # no taller: the camera would have to cut them open
            if h < 6:
                break
            self.detail.append(prism(ring, z, z + h, "vil_crop", scale=.6))
            z += h
            sx, sy = c.uniform(-4, 4), c.uniform(-4, 4)
            ring = [(round(px + (i - px) * .76 + sx + c.uniform(-2, 2)), round(py + (j - py) * .76 + sy + c.uniform(-2, 2))) for i, j in ring]
        for _ in range(c.choice((1, 2, 3))):           # and what came off it
            a, k = c.uniform(0, math.tau), size * c.uniform(.22, .42)
            q, s = px + math.cos(a) * size * 1.35, py + math.sin(a) * size * 1.2
            self.detail.append(shard(*[(round(q + k * math.cos(a + w)), round(s + k * math.sin(a + w)), -4) for w in (0, 2.1, 4.2)], (round(q + c.uniform(-4, 4)), round(s + c.uniform(-4, 4)), round(k * c.uniform(.8, 1.3))), "vil_crop", .5))
        self.use(int(round(x)), int(round(y)))

    def stones(self, cx, cy, r, n, tex="vil_block", tall=80):
        for i in range(n):
            a = i * math.tau / n + math.pi / n
            px, py, _ = self.pos(cx + math.cos(a) * r, cy + math.sin(a) * r)
            h = tall * self.rng.uniform(0.75, 1.1)
            self.world.append(box(px - 13, py - 11, 0, px + 13, py + 11, h, tex, scale=0.5))
            self.world.append(box(px - 17, py - 15, 0, px + 17, py + 15, 8, "vil_block"))

    def pack(self, x, y, r, *kinds):
        """kinds: (monster, how many, lesser)"""
        cells = [(i, j) for i in range(int(x - r), int(x + r) + 1) for j in range(int(y - r), int(y + r) + 1)
                 if self.free(i, j) and math.hypot(i - x, j - y) <= r]
        self.pack_n += 1
        self.pack_of = self.pack_of or {}
        before = len(self.ents)
        self.rng.shuffle(cells)
        for kind, n, less in kinds:
            for _ in range(n):
                if cells:
                    t = cells.pop()
                    self.monsters(kind, t, **(dict(qdc_lesser=1) if less else {}))
                    self.use(*t)
        self.pack_of.update({e[1]: self.pack_n for e in self.ents[before:]})

    # What the game needs to deal the monsters, chests and events out afresh on every visit
    # (src/ssqc/shuffle.qc): who belongs together, and open ground to put them on.
    KEEP_OFF = dict(info_player_start=11, qdc_arrive=11, qdc_way=8, qdc_exit=9, qdc_whorl=9, qdc_lair=14, qdc_farlair=14, qdc_felllair=14, qdc_fellgate=9,
                    qdc_hawkbell=6, qdc_checkpoint=6, qdc_townsfolk=8, qdc_vendor=8, qdc_sign=3, qdc_meteor=3, qdc_breakable=2, qdc_smoke=3, qdc_drop=8, qdc_note=4, qdc_dragonlair=16, qdc_hulklair=17)

    def write(self, path, tiles_path):
        if self.pack_n:
            self.write_spots(tiles_path.replace(".txt", "_spots.txt"))
        super().write(path, tiles_path)

    def write_spots(self, path):
        tile = lambda o: ((o[0] - self.ox) / TILE - .5, (o[1] - self.oy) / TILE - .5)
        keep = [(*tile(o), self.KEEP_OFF[c]) for c, o, _ in self.ents if c in self.KEEP_OFF]
        towns = [(*tile(o), *(float(v) / TILE for v in k["qdc_size"].split()[:2])) for c, o, k in self.ents if c in ("qdc_town", "qdc_haven")]
        seen = self.reach(set(), jump=False)
        open_at = lambda x, y: (x, y) in seen and self.at(x, y) not in (HAZARD, WATER)
        spots = []
        order = [(x, y) for y in range(3, self.h - 3) for x in range(3, self.w - 3)]
        random.Random(7).shuffle(order)
        for x, y in order:
            if not all(open_at(x + i, y + j) for i in (-1, 0, 1) for j in (-1, 0, 1)) or sum(open_at(x + i, y + j) for i in range(-3, 4) for j in range(-3, 4)) < 30:
                continue
            if any(math.hypot(x - a, y - b) < r for a, b, r in keep) or any(a - 6 < x < a + w + 6 and b - 6 < y < b + h + 6 for a, b, w, h in towns):
                continue
            if any(abs(x - a) + abs(y - b) < 4 for a, b in spots):
                continue
            spots.append((x, y))
        packs, last, where = [], 0, {}
        for c, o, k in self.ents:
            if c != "qdc_monster":
                continue
            n = self.pack_of.get(o, 0)
            if not n and last and math.dist(where[last], o[:2]) < 10 * TILE:
                n = last                        # its leader
            elif n and n != last:
                last, where[n] = n, o[:2]
            packs.append(n)
        out = [f"{len(spots)}", " ".join(map(str, packs))] + ["{:g} {:g}".format(*self.pos(*s)[:2]) + (f" {self.height(*s):g}" if self.height(*s) else "") for s in spots]
        open(path, "w").write("\n".join(out) + "\n")
        print(f"  {len(spots)} spots for {self.pack_n} packs, {packs.count(0)} monsters stay put")

    def treasure(self, x, y, rare=2, gold=60):
        self.ent("qdc_chest", x, y, 0, angle=270, ch_gear=1, ch_rarity=rare, ch_gold=gold, ch_potions=1)
        self.light_at(x, y, 60, 200, "1 0.85 0.45")
        self.use(int(x) - 1, int(y), 3, 1)

    def scenery(self, what, x, y, size=1.0, angle=None, solid=0, z=0):
        """One of the models from make_props.py. solid: half the width of the space it takes up."""
        px, py, _ = self.pos(x, y)
        self.ents.append(("qdc_scenery", (px, py, self.height(x, y) + z), dict(netname=what, height=size, angle=self.rng.randrange(360) if angle is None else angle)))
        if solid:
            self.world.append(box(px - solid, py - solid, 0, px + solid, py + solid, 96, "clip"))
        n = int(solid // 40)
        self.use(int(round(x)) - n, int(round(y)) - n, 1 + 2 * n, 1 + 2 * n)

    def tent(self, x, y, w=120, d=92, torn=False):
        px, py, _ = self.pos(x, y)
        self.detail.append(roof(px - w / 2, py - d / 2, px + w / 2, py + d / 2, 2, 26 if torn else 62, "vil_banner" if torn else "vil_roof2", "vil_thatch"))
        self.use(int(x) - 1, int(y) - 1, 3, 2)

    def folk(self, kind, x, y, roam=200):
        self.ent("qdc_townsfolk", x, y, 25, qdc_kind=kind, height=roam)

    def way(self, x, y, to, title, r=70):
        """Somewhere to walk off the map. `to` is the place it goes."""
        self.ent("qdc_way", x, y, 28, qdc_to=to, message=title, height=r)
        self.mark("E", x, y)

    def arrive(self, x, y, frm, yaw=270):
        """Where you come in from there."""
        for dx, dy in ((0, 0), (1, 0), (0, 1), (1, 1)):
            self.ent("qdc_arrive", x + dx, y + dy, 25, qdc_to=frm, angle=yaw)

    def board(self, x, y, text):
        """Somebody's warning, on a post."""
        px, py, _ = self.pos(x, y)
        self.detail += [box(px - 3, py - 3, 0, px + 3, py + 3, 52, "vil_beam"), box(px - 24, py - 6, 30, px + 24, py - 3, 48, "mar_plank", scale=.4)]
        self.ent("qdc_sign", x, y, 28, message=text)
        self.use(int(round(x)), int(round(y)))


HUSK, CRAB, TREANT, FLOATER, MARINE = 13, 14, 15, 16, 17


def town(theme, stall):
    m = Town(theme)
    r = m.rng
    # The land: everything inside a ragged ring of cliffs
    for y in range(LO + 2, HI - 2):
        for x in range(LO + 2, HI - 2):
            edge = 3.2 + 1.8 * math.sin(x * 0.31) * math.cos(y * 0.23) + 1.4 * math.sin((x + y) * 0.17)
            if min(x - LO, y - LO, HI - 1 - x, HI - 1 - y) >= edge:
                m.g[y][x] = FLOOR
    # --- roads ---
    for y in range(LO + 6, HI - 8):
        c = round(1.6 * math.sin(y * 0.22)) if not 28 < y < 74 else 0
        for i in range(48, 52):
            m.g[y][i + c] = "y"
    for x in range(LO + 8, HI - 8):
        c = round(1.6 * math.sin(x * 0.2)) if not 26 < x < 74 else 0
        for j in range(49, 53):
            m.g[j + c][x] = "y"
    for i in range(30):                      # to the place where they came through
        m.disc("y", 52 + i, 17 + math.sin(i * .25) * 1.5, 1.4, only=(FLOOR,))

    for y in range(LO + 2, LO + 9):          # the south road goes on, into the Tithewood
        c = round(1.6 * math.sin(y * 0.22))
        for i in range(47, 53):
            m.g[y][i + c] = "y" if 48 <= i < 52 else FLOOR
    track(m)

    # --- the town --------------------------------------------------------------
    tx, ty, tw, th = TOWN
    for y in range(ty, ty + th):
        for i in range(48, 52):
            m.g[y][i] = METAL
    for x in range(tx, tx + tw):
        for j in range(49, 53):
            m.g[j][x] = METAL
    m.disc(METAL, 49.5, 50.5, 9.3)
    m.wall()
    m.church(34, 60)
    m.house(54, 60, 7, 5, 2, "vil_roof2", sign="vil_banner", who=0)       # the inn
    m.house(63, 60, 5, 4, 2, who=1)
    m.house(33, 53, 5, 4, 2, "vil_roof2", who=2)
    m.house(62, 53, 5, 4, 1, who=3)
    m.house(32, 43, 5, 4, 1, who=4)
    m.house(62, 43, 6, 4, 2, "vil_thatch", who=5)
    m.house(33, 35, 5, 4, 2, who=6)
    m.house(40, 35, 5, 4, 1, "vil_roof2", who=7)
    m.house(54, 35, 5, 4, 2, "vil_roof2", who=8)
    # (there was a house here: its dice are still thrown, so that nothing else in the country moves)
    grid, had, ents, was = [list(q) for q in m.g.rows], len(m.detail), len(m.ents), set(m.used_tiles)
    doors = len(m.brush_ents)
    m.house(61, 35, 6, 4, 1)
    for q, o in zip(m.g.rows, grid):
        q.clear(), q.extend(o)
    del m.detail[had:], m.ents[ents:], m.brush_ents[doors:]
    m.used_tiles = was
    tavern(m)
    # the square: the portal in the middle, inside a ring of old stones
    m.set_start(49, 42)
    m.set_exit(49.5, 50.5)
    m.stones(49.5, 50.5, 3.4, 8, "qdc_pylon", 92)
    for q in range(3):
        px, py, _ = m.pos(49.5, 50.5)
        k = 150 - q * 30
        m.world.append(box(px - k, py - k * .62, 0, px + k, py + k * .62, 1 + q, "vil_block"))
        m.world.append(box(px - k * .62, py - k, 0, px + k * .62, py + k, 1 + q, "vil_block"))
    m.use(45, 46, 10, 10)
    for x in (43.5, 46.5, 52.5, 55.5):               # (four stones stood here once, with a hero on each)
        m.use(int(x), 45, 2, 1)
    stall(m, 42.4, 56.6, 1, "vil_banner", "1 0.6 0.25")
    stall(m, 56.6, 56.6, 2, "vil_roof2", "0.75 0.55 1")
    stall(m, 58.4, 46.8, 3, "vil_moss", "0.5 1 0.5")
    for a, b in ((42, 56), (56, 56), (58, 46)):
        m.use(a - 1, b, 3, 2)
    # the well
    px, py, _ = m.pos(41, 47)
    for a in ((-26, -26, 26, -16), (-26, 16, 26, 26), (-26, -16, -16, 16), (16, -16, 26, 16)):
        m.detail.append(box(px + a[0], py + a[1], 0, px + a[2], py + a[3], 26, "vil_castle"))
    m.detail.append(box(px - 16, py - 16, 0, px + 16, py + 16, 12, "*water_qdc"))
    for s in (-1, 1):
        m.detail.append(box(px + s * 21 - 3, py - 3, 26, px + s * 21 + 3, py + 3, 78, "vil_beam"))
    m.detail.append(roof(px - 34, py - 22, px + 34, py + 22, 78, 20, "vil_thatch", "vil_beam"))
    m.use(41, 47)
    for x, y in ((45, 40), (54, 40), (40, 53.5), (59, 53.5), (45.5, 58.6), (53.6, 58.6), (39, 41), (46.6, 34), (52.4, 34), (46.6, 67), (52.4, 67)):
        m.lamp(x, y)
        m.use(int(round(x)), int(round(y)))
    m.crate((60, 57), (61, 57), (39, 57), (38, 40), (66, 58), (57, 41))
    m.barrel((53, 59), (62, 58), (67, 50))
    m.urn((39, 58), (45, 59), (34, 41))
    # a cart of hay
    px, py, _ = m.pos(56, 42)
    m.detail += [box(px - 40, py - 22, 14, px + 40, py + 22, 20, "vil_beam"), box(px - 36, py - 19, 20, px + 30, py + 19, 46, "vil_thatch", scale=0.6),
                 box(px - 28, py - 27, 0, px - 6, py - 22, 28, "vil_beam"), box(px + 8, py - 27, 0, px + 30, py - 22, 28, "vil_beam"), box(px + 40, py - 4, 14, px + 84, py + 4, 19, "vil_beam")]
    m.use(55, 41, 3, 2)
    m.way(55.6, 39.4, 9, "Marrowby, on the carter's cart", 44)          # once he has seen you there
    m.arrive(52, 38, 9)
    m.board(58, 39.6, "THE CARTER\nMarrowby and back, for anyone he has seen there.")
    # Townsfolk: 1 farmer, 2 maid, 3 monk, 4 guard, 5 elder
    for k, x, y, roam in ((5, 47, 43.6, 0), (3, 44, 49, 260), (2, 41, 50, 300), (1, 55, 49, 300), (2, 54, 57, 240), (1, 39, 45, 220),
                          (3, 38, 58, 200), (4, 47.4, 35, 0), (4, 51.6, 66, 0), (4, 33, 49.3, 0), (4, 66, 52.6, 0), (2, 58, 41, 220), (1, 46, 38, 200), (4, 50, 58, 320)):
        m.folk(k, x, y, roam)

    # --- south: the fields -----------------------------------------------------
    for fx, fy, fw, fh in ((10, 17, 15, 10), (28, 16, 16, 11), (11, 7, 14, 8), (29, 7, 14, 7), (56, 22, 14, 7)):
        for y in range(fy, fy + fh):
            for x in range(fx, fx + fw):
                if m.at(x, y) == FLOOR:
                    m.g[y][x] = "f"
        for y in range(fy, fy + fh):           # standing corn, trampled in places
            x = fx
            while x < fx + fw:
                n = r.randint(2, 5)
                burnt = any(math.hypot(max(x - cx, cx - x - n + 1, 0), y - cy) < k + .4 for cx, cy, k in IN_THE_CORN)
                if r.random() < 0.62 and not burnt and all(m.at(i, y) == "f" for i in range(x, min(x + n, fx + fw))):
                    a, b, _ = m.pos(x - 0.5, y)
                    m.detail.append(box(a + 4, b - 12, 0, a + min(n, fx + fw - x) * TILE - 4, b + 2, 24, "vil_wheat", top="vil_thatch", scale=0.375, ofs=(0, 0)))
                    m.detail.append(box(a + 4, b + 18, 0, a + min(n, fx + fw - x) * TILE - 4, b + 32, 24, "vil_wheat", top="vil_thatch", scale=0.375, ofs=(20, 0)))
                x += n
    for x, y in ((17, 22), (36, 21), (62, 25)):          # scarecrows
        px, py, _ = m.pos(x, y)
        m.detail += [box(px - 3, py - 3, 0, px + 3, py + 3, 62, "vil_beam"), box(px - 26, py - 3, 40, px + 26, py + 3, 45, "vil_beam"),
                     box(px - 11, py - 6, 26, px + 11, py + 6, 47, "vil_banner", scale=0.4), box(px - 7, py - 6, 48, px + 7, py + 6, 62, "vil_thatch", scale=0.3)]
    m.ruin(24, 28, 5, 3)
    m.house(38, 27, 5, 3, 1, lit=False)
    for hit in IN_THE_CORN:
        m.fallen(*hit)

    # --- south-east: where they came through ------------------------------------
    m.disc("x", 81, 17, 9, only=(FLOOR, ALT, "y"), rough=2.4)
    px, py, _ = m.pos(81, 20)
    D = m.world
    for s in (-1, 1):                      # a dead portal
        D.append(box(px + s * 84 - 18, py - 16, 0, px + s * 84 + 18, py + 16, 150, "tec_pillar"))
        D.append(box(px + s * 84 - 26, py - 24, 0, px + s * 84 + 26, py + 24, 14, "tec_metal"))
    D.append(box(px - 102, py - 16, 150, px + 102, py + 16, 178, "tec_wall"))
    # What is in it, and the light that comes out, only when it is switched on (src/ssqc/classic.qc)
    m.brush_ents.append(("qdc_slipfilm", {}, [box(px - 66, py - 3, 10, px + 66, py + 3, 150, "*qdc_gate")]))
    m.light_at(81, 19, 90, 420, "0.7 0.45 1", 40)
    m.light_at(83.5, 18, 60, 190, "0.45 1 0.55")          # its panel, which classic.qc puts there
    m.use(79, 19, 5, 3)
    for x, y, w, h, z in ((75, 14, 100, 60, 52), (87, 13, 60, 100, 52), (84, 24, 100, 52, 60)):       # their boxes
        px, py, _ = m.pos(x, y)
        D += [box(px - w / 2, py - h / 2, 0, px + w / 2, py + h / 2, z, "tec_wall", top="tec_metal", scale=0.5), box(px - w / 2 - 3, py - h / 2 - 3, z - 8, px + w / 2 + 3, py + h / 2 + 3, z, "tec_trim", scale=0.5)]
        m.light_at(x, y - 1, 60, 170, "0.5 1 0.5", 10)
        m.use(x - 1, y - 1, 3, 3)
    m.treasure(81, 22.6, 2, 90)

    # --- north: the graveyard ----------------------------------------------------
    for x in range(36, 65):
        for y in (76, 92):
            if m.at(x, y) == FLOOR and r.random() < 0.9:
                m.g[y][x] = "m"
    for y in range(76, 93):
        for x in (36, 64):
            if m.at(x, y) == FLOOR and r.random() < 0.9:
                m.g[y][x] = "m"
    for y in range(78, 90, 3):
        for x in range(38, 63, 2):
            if m.free(x, y) and r.random() < 0.82 and not (47 <= x <= 53):
                m.grave(x, y)
    m.rect(HOUSE, 57, 88, 4, 3)                 # a tomb with its door ajar
    a, b, _ = m.pos(56.5, 87.5)
    m.detail += [box(a + 4, b + 4, 0, a + 252, b + 188, 84, "vil_castle"), box(a - 4, b - 4, 84, a + 260, b + 196, 96, "vil_block"),
                 box(a + 100, b, 0, a + 156, b + 4, 64, "qdc_black"), box(a + 88, b - 8, 0, a + 100, b + 4, 72, "vil_block"), box(a + 156, b - 8, 0, a + 168, b + 4, 72, "vil_block")]
    m.light_at(58.5, 86.4, 50, 260, "0.4 1 0.5", 1)
    m.fallen(42, 85, 2.4)
    m.treasure(58.5, 86, 2, 70)

    # --- north-east: a hamlet that didn't have a wall -----------------------------
    m.ruin(74, 82, 6, 4)
    m.ruin(84, 78, 5, 4)
    m.ruin(82, 88, 5, 3)
    m.fallen(79, 77, 3)
    m.treasure(86, 80, 1, 60)

    # --- west: the marsh ------------------------------------------------------------
    for cx, cy, rr in ((13, 62, 4.5), (20, 70, 4), (10, 42, 3.6), (22, 40, 3.4), (14, 76, 3.4), (24, 60, 2.4)):
        m.disc(WATER, cx, cy, rr, only=(FLOOR, ALT), rough=0.7)
        m.disc(ALT, cx, cy, rr + 1.6, only=(FLOOR,), rough=0.6)
    px, py, _ = m.pos(12, 54.6)                    # the watchtower that didn't stand
    m.rect(HOUSE, 11, 54, 3, 2)
    a, b, _ = m.pos(10.5, 53.5)
    m.detail += [box(a, b, 0, a + 192, b + 24, 70, "vil_castle"), box(a, b + 24, 0, a + 24, b + 128, 150, "vil_castle"), box(a + 168, b + 24, 0, a + 192, b + 128, 110, "vil_castle"),
                 box(a + 24, b + 104, 0, a + 168, b + 128, 180, "vil_castle"), box(a + 24, b + 24, 0, a + 168, b + 104, 12, "vil_block")]
    m.fallen(18, 47, 3)
    m.treasure(12, 58, 2, 70)

    # --- east: the forest --------------------------------------------------------------
    m.stones(86, 60, 3.2, 9, "vil_block", 90)
    m.disc("x", 86, 60, 2.4, only=(FLOOR,), rough=.5)
    m.treasure(86, 60, 2, 90)
    m.light_at(86, 60, 120, 380, "0.6 0.8 1")
    m.fallen(80, 38, 2.6)

    # Crags between the different sorts of country
    for cx, cy, rr in ((25, 76, 3.4), (30, 80, 2.2), (74, 75, 2.8), (69, 79, 2), (75, 27, 3), (80, 29, 2), (22, 32, 2.6), (17, 30, 2), (8, 31, 2.4), (92, 73, 2.6), (68, 13, 2.4), (66, 9, 2.4),
                       (31, 88, 2.2), (69, 88, 2.4), (90, 50, 1.6), (77, 65, 1.7), (76, 34, 1.4), (6, 56, 1.8), (26, 68, 1.6), (93, 20, 2)):
        for y in range(int(cy - 4), int(cy + 5)):
            for x in range(int(cx - 4), int(cx + 5)):
                if math.hypot(x - cx, (y - cy) * 1.2) <= rr + r.uniform(-.5, .5) and m.at(x, y) in (FLOOR, ALT) and (x, y) not in m.used_tiles:
                    m.g[y][x] = SOLID

    outer_ring(m)

    seen = m.reach(set())
    for y in range(LO, HI):
        for x in range(LO, HI):
            if not m.solid(x, y) and (x, y) not in seen:
                m.g[y][x] = SOLID

    # Monsters before trees, so they have room to stand
    m.pack(20, 20, 6, (HUSK, 5, 1), (CRAB, 2, 1))
    m.pack(35, 20, 6, (HUSK, 6, 1))
    m.pack(20, 12, 5, (CRAB, 4, 0), (HUSK, 2, 0))
    m.pack(36, 10, 5, (CRAB, 4, 1), (HUSK, 1, 0))
    m.pack(62, 25, 5, (HUSK, 4, 1))
    m.pack(81, 15, 7, (MARINE, 5, 0), (FLOATER, 2, 0))
    m.monsters(MARINE, (81, 16), qdc_elite=1)
    m.pack(72, 16, 4, (MARINE, 2, 1), (HUSK, 2, 1))
    m.pack(42, 82, 5, (HUSK, 5, 1), (FLOATER, 1, 0))
    m.pack(56, 82, 5, (HUSK, 4, 1), (FLOATER, 2, 0))
    m.monsters(HUSK, (56, 86), qdc_elite=1)
    m.pack(77, 80, 5, (HUSK, 5, 1), (CRAB, 3, 1))
    m.pack(85, 84, 5, (HUSK, 3, 0), (CRAB, 2, 0), (TREANT, 1, 0))
    m.pack(14, 50, 6, (FLOATER, 3, 0), (CRAB, 3, 0))
    m.pack(18, 66, 6, (FLOATER, 3, 0), (HUSK, 3, 1))
    m.pack(18, 82, 6, (CRAB, 5, 1), (FLOATER, 1, 0))
    m.monsters(CRAB, (19, 50), qdc_elite=1)
    m.pack(80, 45, 6, (TREANT, 2, 0), (HUSK, 4, 1))
    m.pack(84, 66, 6, (TREANT, 2, 0), (CRAB, 3, 1))
    m.monsters(TREANT, (86, 56.4), qdc_elite=1)
    m.pack(88, 32, 5, (TREANT, 1, 0), (FLOATER, 2, 0))

    outer_packs(m)
    for _ in range(46):                      # the blight is worse further out
        x, y = r.randrange(LO + 4, HI - 4), r.randrange(LO + 4, HI - 4)
        if not (4 <= x < 96 and 4 <= y < 96):
            k = r.uniform(1.4, 2.8)
            m.disc("q", x, y, k, only=(FLOOR,), rough=.6)
            if m.at(x, y) == "q":
                m.blot(x, y, k * .92, "vil_blight", .6, .36, 23)
                for _ in range(3):
                    a, d = r.uniform(0, math.tau), k * r.uniform(1.15, 1.6)
                    q, s = x + math.cos(a) * d, y + math.sin(a) * d
                    if m.at(int(round(q)), int(round(s))) in (FLOOR, "q"):
                        m.blot(q, s, r.uniform(.2, .5), "vil_blight", .5, .35, 9)

    # Trees: thick to the east, thin elsewhere, none in the crops or the town
    for y in range(LO + 4, HI - 4):
        for x in range(LO + 4, HI - 4):
            inside = tx - 2 <= x < tx + tw + 2 and ty - 2 <= y < ty + th + 2
            if inside or m.at(x, y) not in (FLOOR, ALT) or any(m.at(x + i, y + j) in ("y", METAL) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                continue
            cliff = any(m.at(x + i, y + j) == SOLID for i in range(-2, 3) for j in range(-2, 3))
            p = 0.13 if cliff else (0.12 if x > 72 and 26 < y < 74 else 0.03)
            if r.random() < p:
                m.tree(x + r.uniform(-.25, .25), y + r.uniform(-.25, .25))
    country(m)
    for x, y in ((37, 41), (58, 58), (43, 59), (62, 48), (36, 48)):
        m.tree(x, y, 3)
    px, py, _ = m.pos(tx - 0.5, ty - 0.5)
    m.ents.append(("qdc_town", (px, py, 0), dict(qdc_size=f"{tw * TILE} {th * TILE} 0")))
    # lights along the roads
    for x, y in ((46.4, 26), (53, 20), (46, 12), (24, 53.6), (16, 53), (75, 53.6), (83, 51), (46, 74), (53.4, 79), (47, 88), (66, 19)):
        if m.at(int(round(x)), int(round(y))) in (FLOOR, ALT, "y", "f"):
            m.lamp(x, y, light=340)
    m.settle()
    return m


def country(m):
    """Trees, rocks and the rest, here and there, where there was only grass."""
    c, (tx, ty, tw, th) = m.sky, TOWN
    n = {}

    def count(k):
        n[k] = n.get(k, 0) + 1

    def clear(x, y, k=1):
        i, j = int(round(x)), int(round(y))
        return all(m.at(i + a, j + b) in (FLOOR, ALT, "x", "q") and (i + a, j + b) not in m.used_tiles for a in range(-k, k + 1) for b in range(-k, k + 1))

    # Everything round a crater lies the way it was knocked
    for x, y, r in m.blast:
        for i in range(9):
            a, d = i * math.tau / 9 + c.uniform(-.25, .25), r + c.uniform(1.3, 3.2)
            q, s = x + math.cos(a) * d, y + math.sin(a) * d
            if not clear(q, s, 0) or not clear(q + math.cos(a) * .9, s + math.sin(a) * .9, 0):
                continue
            k = c.random()
            if k < .5:
                m.scenery("deadfall", q, s, c.uniform(.6, .9), round(math.degrees(a)) % 360, 13)
                count("knocked down")
            elif k < .75:
                m.stand("tree3", q, s, c.uniform(.6, .85), 9)
                count("burnt")
            else:
                m.grow("ember", q, s, c.uniform(.5, 1))

    # Things people left on the road
    for x, y, a in ((44.6, 14, 80), (55.4, 90, 250), (22, 50.4, 190), (84.6, 55.6, 15), (72, -8, 160), (106, 20, 100), (30, 109, 20), (-8, 88, 280), (-15, 40, 70), (88, 104, 215)):
        for q, s in ((x, y), (x + 1.5, y), (x - 1.5, y), (x, y + 1.6), (x, y - 1.6), (x + 3, y), (x - 3, y)):
            if clear(q, s):
                m.scenery("wagon", q, s, 1.05, a, 26)
                m.use(int(round(q)) - 1, int(round(s)) - 1, 3, 3)
                count("wagon")
                break

    # The rest, no two of them close together. Bare in the south, where the farms are.
    put, far = {}, 0
    for _ in range(60000):
        x, y = c.uniform(LO + 3, HI - 4), c.uniform(LO + 3, HI - 4)
        if tx - 3 <= x < tx + tw + 3 and ty - 3 <= y < ty + th + 3:
            continue
        farms = 6 < x < 72 and 3 < y < 30
        gap = 7.5 if farms else (3.6 if x > 72 and 26 < y < 74 else 4.7)
        gap *= .75 + .6 * (math.sin(x * .21 + 1.3) * math.sin(y * .17 + .4) + 1) / 2       # thicker in some places than others
        i, j = int(x // 8), int(y // 8)
        if any(math.hypot(x - p, y - q) < gap for a in (-1, 0, 1) for b in (-1, 0, 1) for p, q in put.get((i + a, j + b), ())) or not clear(x, y):
            continue
        put.setdefault((i, j), []).append((x, y))
        marsh, wood = x < 28 and 34 < y < 82, x > 72 and 26 < y < 74
        k = c.random()
        if k < (.12 if farms else .34):
            m.rock(x, y, c.uniform(17, 27) if farms or c.random() < .6 else c.uniform(28, 44))
            count("rock")
        elif k < .62:
            kinds = ("tree1", "tree2", "tree3") if farms else (("tree3", "tree3", "tree2") if marsh else (("pine1", "pine2", "tree1", "tree2") if wood else ("pine1", "pine3", "tree1", "tree2", "tree2")))
            m.stand(c.choice(kinds), x, y, c.uniform(.75, 1.2), 10)
            count("tree")
        elif k < .74:
            m.stand("stump", x, y, c.uniform(.9, 1.35), 12)
            count("stump")
        elif k < .8 and not farms:
            m.scenery("deadfall", x, y, c.uniform(.65, .95), c.choice((20, 70, 110, 160, 200)), 13)
            count("deadfall")
        else:
            m.grow("thorn", x, y, c.uniform(.9, 1.5))
            count("thorn")
        for _ in range(c.choice((0, 1, 1, 2, 3))):         # and what grows in its shelter
            q, s = x + c.uniform(-1.1, 1.1), y + c.uniform(-1.1, 1.1)
            if m.at(int(round(q)), int(round(s))) in (FLOOR, ALT, "q"):
                m.grow("bracken" if c.random() < .7 else "thorn", q, s, c.uniform(.6, 1.2))
    for _ in range(420):                                       # small things, so that no stretch is quite bare
        x, y = c.uniform(LO + 3, HI - 4), c.uniform(LO + 3, HI - 4)
        if (tx - 2 <= x < tx + tw + 2 and ty - 2 <= y < ty + th + 2) or not clear(x, y, 0):
            continue
        if c.random() < .55:
            m.grow("bracken", x, y, c.uniform(.6, 1.3))
            count("fern")
            continue
        px, py, _ = m.pos(x, y)
        for _ in range(c.choice((1, 2, 3))):
            q, s, k = px + c.uniform(-30, 30), py + c.uniform(-30, 30), c.uniform(5, 12)
            w = c.uniform(0, 2)
            m.detail.append(shard(*[(round(q + k * math.cos(w + o)), round(s + k * math.sin(w + o)), -4) for o in (0, 2.1, 4.2)], (round(q), round(s), round(k * c.uniform(.6, 1))), "vil_crop", .5))
        count("stones")
    print("  the country:", ", ".join(f"{v} {k}" for k, v in sorted(n.items())))


# ---------------------------------------------------------------------------
# The outer ring. Ten places on a track that goes all the way round; the four
# roads out of the town cross it.
# ---------------------------------------------------------------------------
TRACK = [(50, -9), (76, -12), (101, -7), (113, 10), (110, 31), (113, 51), (108, 70), (112, 88), (104, 104), (78, 112),
         (50, 109), (22, 112), (-6, 105), (-14, 84), (-9, 66), (-10, 51), (-14, 34), (-11, 14), (-12, -8), (18, -13)]


def track(m):
    for k, (x1, y1) in enumerate(TRACK):
        x2, y2 = TRACK[(k + 1) % len(TRACK)]
        n = int(math.hypot(x2 - x1, y2 - y1))
        for i in range(n):
            t = i / n
            w = 1.6 * math.sin(t * math.tau)
            m.disc("y", x1 + (x2 - x1) * t + w * (y2 - y1) / n, y1 + (y2 - y1) * t - w * (x2 - x1) / n, 1.2, only=(FLOOR,), rough=.35)


def outer_ring(m):
    r = m.rng
    D, W = m.detail, m.world
    for x1, y1, x2, y2 in ((40, -17, 60, -3), (-18, -17, 0, -4), (84, -18, 114, 2), (104, 23, 118, 39), (102, 52, 117, 70), (94, 94, 117, 110),
                           (30, 98, 70, 117), (-17, 94, 0, 110), (-19, 48, -1, 68), (-18, 14, -3, 31)):       # room for all of it
        for y in range(y1, y2 + 1):
            for x in range(x1, x2 + 1):
                if m.at(x, y) == SOLID:
                    m.g[y][x] = FLOOR

    # South: the crossroads where the town used to hang people
    m.disc("y", 49.5, -9, 5.5, only=(FLOOR,), rough=.8)
    for x, y, what in ((44.6, -5.6, "gibbet"), (54.4, -5.6, "hung"), (45.4, -13, "hung"), (53.6, -13, "gibbet")):
        px, py, _ = m.pos(x, y)                    # a post, and an arm to hang them from
        D.extend([box(px - 46, py - 5, 0, px - 36, py + 5, 196, "vil_beam"), box(px - 46, py - 4, 186, px + 10, py + 4, 195, "vil_beam"), box(px - 54, py - 12, 0, px - 28, py + 12, 8, "vil_block")])
        m.scenery(what, x, y, 1, angle=270)
        m.use(int(round(x)) - 1, int(round(y)), 2, 1)
    m.scenery("skulls", 41.5, -9.5, 1.3, 0, 24)
    m.light_at(41.5, -9.5, 50, 240, "1 0.6 0.25", 1)
    for x, y in ((46.8, -9), (52.2, -9)):
        m.lamp(x, y, light=320)
        m.use(int(round(x)), int(round(y)))

    c = round(1.6 * math.sin((LO + 3) * 0.22))
    m.way(49.5 + c, LO + 2.6, 8, "the Tithewood", 90)
    m.arrive(49 + c, LO + 5, 8, 90)
    m.board(46.4 + c, LO + 6.4, "SOUTH: THE TITHEWOOD\nThe parish takes no further responsibility.")
    for s in (-3.4, 3.4):
        m.lamp(49.5 + s + c, LO + 4.4, light=300)
        m.use(int(round(49.5 + s + c)), LO + 4)
    m.use(47 + c, LO + 2, 6, 6)

    # South-west: a chapel that went under
    m.disc(WATER, -11, -14, 4.6, only=(FLOOR, ALT, "y"), rough=.7)
    m.disc(WATER, -5, -15, 3, only=(FLOOR, ALT, "y"), rough=.5)
    m.ruin(-14, -12, 8, 5)
    for i in range(3):                             # pillars, two of them still up
        for y in (-11, -9):
            px, py, _ = m.pos(-12 + i * 2, y)
            D.append(box(px - 12, py - 12, 0, px + 12, py + 12, r.choice((34, 60, 104, 132)), "vil_castle"))
            m.use(-12 + i * 2, y)
    m.scenery("altar", -8, -10, 1.2, 180, 26)
    m.scenery("statue", -14.6, -7.4, 1.5, 270, 20)
    m.scenery("statue", -5.4, -7.4, 1.5, 270, 20)
    m.light_at(-8.6, -10.4, 60, 320, "1 0.45 0.22", 1)
    m.treasure(-11, -10, 2, 80)

    # South-east: the ship that brought them, and the furrow it cut
    for i in range(18):
        m.disc("x", 88 + i, -15 + i * .55, 2.6 - i * .03, only=(FLOOR, ALT, "y"), rough=.6)
    m.disc("x", 104, -6, 7.5, only=(FLOOR, ALT, "y"), rough=1.4)
    px, py, _ = m.pos(105, -4)
    W.extend([box(px - 250, py - 76, 0, px + 120, py + 76, 92, "tec_wall", top="tec_metal"), box(px - 262, py - 84, 78, px + 126, py + 84, 92, "tec_trim"),
              box(px - 230, py - 52, 92, px + 40, py + 52, 128, "tec_wall", top="tec_metal"), box(px + 120, py - 50, 0, px + 200, py + 50, 66, "tec_metal"),
              box(px + 200, py - 26, 0, px + 250, py + 26, 40, "tec_metal")])
    D.extend([box(px - 60, py - 79, 6, px - 4, py - 76, 72, "qdc_black"), box(px - 70, py - 82, 0, px - 60, py - 74, 78, "tec_trim"), box(px - 4, py - 82, 0, px + 6, py - 74, 78, "tec_trim"),
              box(px - 200, py + 90, 0, px - 60, py + 170, 14, "tec_wall"), box(px + 10, py - 230, 0, px + 130, py - 190, 10, "tec_wall"),
              box(px - 320, py - 60, 0, px - 262, py + 10, 30, "tec_metal")])
    for q in range(-5, 5):
        for j in range(-2, 3):
            m.use(105 + q, -4 + j)
    m.light_at(104.4, -6.2, 50, 300, "1 0.35 0.15", 10)
    m.scenery("worklamp", 101, -8.4, 1, 80, 12)
    m.light_at(101, -9, 70, 340, "1 0.95 0.8")
    m.scenery("drums", 107.4, -7.4, 1, None, 30)
    m.scenery("servers", 98.6, -7, 1, 250, 24)
    m.scenery("fallen", 102.6, -9.4, 1, 200)
    m.scenery("fallen", 108.6, -9.6, 1, 90)
    m.treasure(105, -7.4, 2, 110)
    m.fallen(92, -13, 2.6)

    # East: the old mine, and the wood that grows round something
    m.rect(HOUSE, 110, 34, 7, 4)
    a, b, _ = m.pos(109.5, 33.5)
    D.extend([box(a + 6, b + 10, 0, a + 442, b + 250, 120, "vil_castle", top="vil_dirt"), box(a + 60, b + 40, 120, a + 380, b + 240, 170, "vil_castle", top="vil_dirt"),
              box(a + 164, b + 6, 0, a + 284, b + 10, 88, "qdc_black"), box(a + 150, b - 6, 0, a + 166, b + 12, 100, "vil_beam"), box(a + 282, b - 6, 0, a + 298, b + 12, 100, "vil_beam"),
              box(a + 140, b - 8, 96, a + 308, b + 12, 112, "vil_beam")])
    for i in range(7):                             # rails out of it, and what was on them
        D.append(box(a + 182, b - 30 - i * 40, 0, a + 266, b - 20 - i * 40, 2, "vil_beam"))
    for q in (198, 246):
        D.append(box(a + q, b - 280, 2, a + q + 5, b, 5, "qdc_metal", scale=.5))
    D.append(box(a + 192, b - 210, 5, a + 256, b - 130, 44, "vil_beam", top="vil_dirt"))
    m.use(112, 29, 3, 5)
    m.light_at(113, 32.6, 60, 260, "1 0.5 0.2", 1)
    for x, y, k in ((108, 32, 1.1), (117, 31.6, 1.5), (106.6, 27, .9), (115.6, 25.4, 1.2)):
        m.scenery("crystal", x, y, k, None, 20)
        m.light_at(x, y - .5, 50, 230, "1 0.42 0.12")
    m.crate((109, 29), (109, 30), (115, 33))
    m.disc("y", 112, 29, 5.5, only=(FLOOR,), rough=1.2)
    m.treasure(116, 29, 2, 90)

    m.disc("x", 110, 61, 6, only=(FLOOR, ALT, "y"), rough=1.2)
    m.stones(110, 61, 5.2, 11, "qdc_pylon", 120)
    m.scenery("idol", 110, 61.6, 2.4, 270, 44)
    m.scenery("sigil", 110, 59.6, 1.3, 0, z=1)
    m.scenery("candles", 107.8, 60.6, 1, None, 10)
    m.scenery("candles", 112.2, 60.6, 1, None, 10)
    m.light_at(110, 59, 90, 460, "0.45 1 0.6", 1)
    m.treasure(110, 57.6, 3, 120)

    # North-east: the mill, and what it was last used for
    m.rect(HOUSE, 104, 98, 3, 3)
    px, py, _ = m.pos(105, 99)
    D.append(box(px - 88, py - 84, 0, px + 88, py + 84, 12, "vil_block"))
    for k, (h, z1, z2) in enumerate(((78, 12, 84), (68, 84, 150), (58, 150, 210))):
        D.append(box(px - h, py - h, z1, px + h, py + h, z2, "vil_castle" if not k else "vil_timber", scale=.625))
    D.append(roof(px - 70, py - 70, px + 70, py + 70, 210, 60, "vil_thatch", "vil_timber"))
    D.append(box(px - 22, py - 81, 12, px + 22, py - 78, 84, "vil_door", scale=.5, ofs=(64, 0)))
    D.append(box(px - 7, py - 100, 176, px + 7, py - 56, 190, "vil_beam"))
    for dx, dz in ((1, 0), (-1, 0), (0, 1), (0, -1)):   # the sails, stopped for good
        if dx:
            D.extend([box(px + min(dx * 8, dx * 140), py - 98, 180, px + max(dx * 8, dx * 140), py - 94, 186, "vil_beam"), box(px + min(dx * 34, dx * 136), py - 97, 186, px + max(dx * 34, dx * 136), py - 95, 212, "vil_banner", scale=.8)])
        else:
            D.extend([box(px - 3, py - 98, 183 + min(dz * 8, dz * 140), px + 3, py - 94, 183 + max(dz * 8, dz * 140), "vil_beam"), box(px + 3, py - 97, 183 + min(dz * 34, dz * 136), px + 29, py - 95, 183 + max(dz * 34, dz * 136), "vil_banner", scale=.8)])
    m.light_at(105, 96.6, 90, 320, "1 0.55 0.25", 1)
    m.house(110, 103, 5, 4, 2, "vil_roof2", lit=False)
    m.ruin(96, 106, 6, 4)
    for x, y, w in ((99.6, 99, "impaled"), (101.4, 97, "cross"), (109, 97.6, "xcross"), (111, 99.6, "impaled")):
        m.scenery(w, x, y, 1.05, r.choice((250, 270, 290)), 12)
    for fx, fy, fw, fh in ((90, 96, 8, 7), (108, 90, 8, 5)):
        for y in range(fy, fy + fh):
            for x in range(fx, fx + fw):
                if m.at(x, y) == FLOOR:
                    m.g[y][x] = "f"
            if all(m.at(i, y) == "f" for i in range(fx, fx + 5)) and y % 2:
                a, b, _ = m.pos(fx - .5, y)
                D.append(box(a + 4, b - 8, 0, a + 5 * TILE - 4, b + 6, 24, "vil_wheat", top="vil_thatch", scale=.375, ofs=(0, 0)))
    m.treasure(98.6, 108, 2, 80)

    # North: the hill of the old dead, with an avenue up to it
    m.rect(HOUSE, 45, 114, 10, 4)
    a, b, _ = m.pos(44.5, 113.5)
    D.extend([box(a, b, 0, a + 640, b + 250, 14, "vil_block"), box(a + 40, b + 40, 14, a + 600, b + 240, 150, "vil_castle"), box(a + 24, b + 20, 150, a + 616, b + 250, 170, "vil_block"),
              roof(a + 40, b + 24, a + 600, b + 244, 170, 60, "vil_roof", "vil_castle"), box(a + 276, b + 36, 14, a + 364, b + 40, 118, "qdc_black")])
    for i in range(6):
        q = a + 60 + i * 104
        D.append(box(q - 13, b + 12, 14, q + 13, b + 36, 150, "vil_slab", scale=.5))
    m.light_at(49.5, 112.4, 80, 420, "0.4 1 0.55", 1)
    for i in range(3):
        for x in (45.4, 53.8):
            m.scenery("statue", x, 98 + i * 4.4, 1.7, 0 if x < 50 else 180, 22)
    m.scenery("tomb", 40, 109, 1.2, 20, 34)
    m.scenery("tomb", 59.6, 108, 1.2, 160, 34)
    for y in range(100, 113, 3):
        for x in list(range(32, 43, 2)) + list(range(57, 68, 2)):
            if m.free(x, y) and r.random() < .7:
                m.grave(x, y)
    m.treasure(49.5, 111.6, 3, 120)

    # North-west: a camp that was found in the night
    m.disc("y", -8, 101, 6, only=(FLOOR,), rough=1)
    for x, y, t in ((-13, 104, 0), (-4, 105, 0), (-3, 98, 1), (-13, 98, 1)):
        m.tent(x, y, torn=t)
    px, py, _ = m.pos(-8, 101)
    D.extend([box(px - 30, py - 5, 0, px + 30, py + 5, 9, "vil_beam"), box(px - 5, py - 26, 0, px + 5, py + 26, 12, "vil_beam")])
    m.ents.append(("qdc_bigflame", (px, py, 18), {}))
    m.light_at(-8, 100.6, 70, 440, "1 0.5 0.2", 1)
    m.use(-9, 100, 3, 3)
    for x, y, w in ((-11, 102.4, "impaled"), (-5.4, 102.2, "impaled"), (-8, 105.4, "skin"), (-6, 98.4, "pile"), (-10.6, 98, "charred")):
        m.scenery(w, x, y, 1, 270, 12)
    m.treasure(-8, 107.4, 2, 90)

    # West: a lake with something in the middle of it
    m.disc(WATER, -11, 58, 7.5, only=(FLOOR, ALT, "y"), rough=.7)
    m.disc("x", -11, 58.5, 2.9, only=(WATER,), rough=.3)
    m.disc(ALT, -11, 58, 9.2, only=(FLOOR,), rough=.6)
    for x in range(-9, 1):                         # planks out to it
        if m.at(x, 58) == WATER:
            m.g[58][x] = "k"
    m.scenery("heart", -11.6, 59.2, 1.9, 0, 44)
    m.scenery("tendrils", -14.4, 63, 1.6, None, 16)
    m.scenery("tendrils", -6.4, 53.6, 1.3, None, 14)
    m.light_at(-11, 57.4, 70, 420, "0.9 0.15 0.1", 1)
    m.treasure(-10, 57.4, 2, 100)

    # South-west: the Spines. Nobody knows how much more of it is under there
    m.disc("x", -11, 22, 7, only=(FLOOR, ALT, "y"), rough=1.6)
    for i, (x, y, k) in enumerate(((-15, 17.4, 2.2), (-14, 20.4, 2.8), (-13, 23.6, 3.1), (-12.6, 27, 2.6))):
        m.scenery("ribs", x, y, k, 90, 0)
        for q in (-1, 0, 1):
            m.use(int(x) + q, int(y))
    for x, y, k in ((-7, 19, 1.5), (-6.4, 26, 1.3), (-17, 24.4, 1.3)):
        m.scenery("obelisk", x, y, k, 0, 22)
        m.light_at(x, y - .6, 60, 220, "1 0.45 0.15")
    m.scenery("sac", -9, 22.6, 1.1, None, 34)
    m.treasure(-9.6, 25.6, 2, 80)

    # Along the way
    for x, y, w, d in ((24, -10, 5, 3), (74, -17, 5, 4), (28, 104, 5, 4), (76, 104, 6, 4), (106, 78, 5, 4), (-16, 76, 5, 4), (-17, 42, 4, 3)):
        m.ruin(x, y, w, d)
    for x, y, k in ((34, -14, 2.6), (66, -6, 2.2), (112, 18, 3), (102, 44, 2), (100, 82, 2.4), (88, 108, 2.4), (14, 106, 3), (-6, 90, 2.4), (-5, 38, 2.2), (4, -8, 2.6)):
        m.fallen(x, y, k)
    for x, y, w, k in ((64, -13, "stocks", 1), (84, -9, "gibbet", 1), (30, -8, "downcross", 1.1), (108, 14, "tendrils", 1.4), (106, 42, "impaled", 1), (115, 74, "xcross", 1.1), (108, 84, "skulls", 1.4),
                       (68, 107, "downcross", 1.1), (12, 114, "tendrils", 1.5), (-11, 92, "cross", 1.1), (-16, 70, "stocks", 1), (-7, 44, "skulls", 1.2), (-16, 5, "impaled", 1), (8, -14, "tomb", 1.2)):
        if w != "gibbet":
            m.scenery(w, x, y, k, None if w in ("tendrils", "skulls") else r.choice((240, 270, 300)), 14)
    for cx, cy, rr in ((-3, 76, 3), (2, 20, 2.6), (-2, 8, 2.8), (3, 96, 3), (18, 99, 2.4), (32, 97, 2), (68, 98, 2.6), (84, 99, 2.4), (97, 91, 2.6), (100, 66, 2.6), (101, 54, 2), (99, 36, 2.6), (100, 22, 3), (96, 4, 2.6),
                       (80, 1, 2.8), (62, 1, 2), (38, 1, 2.4), (22, 1, 2.6), (6, 2, 3), (-3, 48, 1.8), (1, 32, 2.4), (-17, 12, 2.4), (-18, 90, 2.4), (116, 44, 2), (117, 68, 2), (90, 115, 2.2), (36, 116, 2), (0, 114, 2.2),
                       (40, -17, 2), (62, -18, 2.2), (14, -18, 2)):
        for y in range(int(cy - 4), int(cy + 5)):
            for x in range(int(cx - 4), int(cx + 5)):
                if math.hypot(x - cx, (y - cy) * 1.2) <= rr + r.uniform(-.5, .5) and m.at(x, y) in (FLOOR, ALT) and (x, y) not in m.used_tiles:
                    m.g[y][x] = SOLID
    for x, y in ((46.4, 2), (53.4, 96.4), (2, 53.6), (98, 48.4), (20, -10.6), (78, -9.6), (110.4, 6), (109.6, 46), (105.6, 86), (76, 109.4), (22, 109), (-11.6, 80), (-9, 36), (-9.4, 2)):
        if m.at(int(round(x)), int(round(y))) in (FLOOR, ALT, "y") and (int(round(x)), int(round(y))) not in m.used_tiles:
            m.lamp(x, y, light=340)
            m.use(int(round(x)), int(round(y)))

    from far import lamps
    lamps(m)
    from fell import gate
    gate(m)
    from rime import drove
    drove(m)



def outer_packs(m):
    m.pack(56, -8, 5, (HUSK, 6, 1), (FLOATER, 1, 0))
    m.pack(-10, -8, 6, (HUSK, 4, 1), (FLOATER, 3, 0))
    m.pack(103, -9, 6, (MARINE, 5, 0), (MARINE, 3, 1))
    m.monsters(MARINE, (104, -10), qdc_elite=1)
    m.pack(92, -10, 5, (CRAB, 4, 1), (FLOATER, 1, 0))
    m.pack(112, 28, 5, (HUSK, 5, 1), (CRAB, 2, 0))
    m.monsters(HUSK, (111, 27), qdc_elite=1)
    m.pack(110, 56, 6, (TREANT, 3, 0), (HUSK, 5, 1))
    m.monsters(TREANT, (112, 55), qdc_elite=1)
    m.pack(105, 94, 6, (HUSK, 7, 1), (TREANT, 1, 0))
    m.pack(49.5, 106, 7, (HUSK, 6, 1), (FLOATER, 3, 0))
    m.monsters(HUSK, (49, 109), qdc_elite=1)
    m.pack(-8, 96, 5, (HUSK, 4, 1), (CRAB, 3, 1), (TREANT, 1, 0))
    m.pack(-4, 62, 6, (FLOATER, 3, 0), (CRAB, 3, 1))
    m.monsters(CRAB, (-2, 57), qdc_elite=1)
    m.pack(-8, 21, 6, (CRAB, 6, 1), (FLOATER, 2, 0))
    m.monsters(CRAB, (-9, 18), qdc_elite=1)
    m.pack(26, -8, 5, (HUSK, 4, 1))
    m.pack(76, -11, 5, (CRAB, 4, 1), (HUSK, 1, 0))
    m.pack(78, 107, 5, (HUSK, 3, 1), (FLOATER, 1, 0))
    m.pack(28, 109, 5, (CRAB, 4, 1), (HUSK, 1, 0))
    m.pack(107, 75, 5, (TREANT, 1, 0), (CRAB, 3, 1))
    m.pack(-12, 74, 5, (HUSK, 4, 1), (FLOATER, 1, 0))
