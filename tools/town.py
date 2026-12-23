"""The town of Hallowmere and the country around it (qdc_village.map).

A walled market town stands in the middle with the portal in its square. Four
gates lead out to the fields (south), the drowned marsh (west), the graveyard
(north), the forest (east) and the place where the first strangers came through
(south-east). Monsters live outside; the wards on the walls keep them there.
"""
import math

from qmap import ALT, FLOOR, HAZARD, HOUSE, METAL, SOLID, TILE, WATER, Level, box, roof

W = H = 100
# extra ground, by letter
GROUND = {"b": "vil_blight", "f": "vil_soil", "d": "vil_dirt", "k": "vil_block"}
TOWN = (30, 32, 40, 38)                         # x, y, w, h of the wall


class Town(Level):
    def __init__(self, theme):
        super().__init__("qdc_village", 0, "Hallowmere", W, H, dict(theme, tiles=GROUND), 3)
        self.trees = []

    def free(self, x, y, w=1, h=1):
        return all(self.at(i, j) in (FLOOR, ALT, "d", "b") and (i, j) not in self.used_tiles for j in range(y, y + h) for i in range(x, x + w))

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

    def house(self, x, y, w, d, floors=1, roof_tex="vil_thatch", wall="vil_timber", lit=True, sign=None):
        """Timber-framed, the upper floor jutting out, its door towards the camera."""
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
        D.append(box(mid - 21, y1 - 7, 0, mid + 21, y1 - 5, 72, "vil_door", scale=0.5, ofs=(64, 0)))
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

    def ruin(self, x, y, w, d):
        """What's left of one."""
        self.rect("d", x, y, w, d)
        a, b, _ = self.pos(x - 0.5, y - 0.5)
        r = self.rng
        x2, y2 = a + w * TILE, b + d * TILE
        for n in range(w):
            if r.random() < 0.8:
                self.detail.append(box(a + n * TILE, y2 - 14, 0, a + n * TILE + TILE, y2, r.choice((20, 44, 72, 90)), "vil_castle"))
                self.g[y + d - 1][x + n] = "d"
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

    def fallen(self, x, y, r):
        """Something from the sky, and what it did to the ground."""
        self.disc("b", x, y, r, only=(FLOOR, ALT, "d", "f"), rough=0.8)
        px, py, _ = self.pos(x, y)
        s = 14 + r * 5
        for i in range(5):
            a = i * 1.257
            q = s * (0.5 if i else 1)
            ox, oy = (math.cos(a) * s * 1.15, math.sin(a) * s * 1.15) if i else (0, 0)
            self.world.append(box(px + ox - q, py + oy - q * .8, 0, px + ox + q, py + oy + q * .8, q * (1.6 if not i else 1.0), "vil_star", scale=0.7))
        self.light_at(x, y - 0.6 - r * 0.1, 70, 300 + r * 30, "1 0.45 0.2", 1)
        for i in range(-1, 2):
            self.use(int(x) + i, int(y), 1, 1)
            self.use(int(x), int(y) + i, 1, 1)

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
        self.rng.shuffle(cells)
        for kind, n, less in kinds:
            for _ in range(n):
                if cells:
                    t = cells.pop()
                    self.monsters(kind, t, **(dict(qdc_lesser=1) if less else {}))
                    self.use(*t)

    def treasure(self, x, y, rare=2, gold=60):
        self.pickup(1, x, y, rare=rare)
        self.pickup(2, x + 0.8, y, count=gold)
        self.pickup(3, x - 0.8, y)
        self.light_at(x, y, 60, 200, "1 0.85 0.45")
        self.use(int(x) - 1, int(y), 3, 1)

    def folk(self, kind, x, y, roam=200):
        self.ent("qdc_townsfolk", x, y, 25, qdc_kind=kind, height=roam)


HUSK, CRAB, TREANT, FLOATER, MARINE = 13, 14, 15, 16, 17


def town(theme, stall):
    m = Town(theme)
    r = m.rng
    # The land: everything inside a ragged ring of cliffs
    for y in range(2, H - 2):
        for x in range(2, W - 2):
            edge = 3.2 + 1.8 * math.sin(x * 0.31) * math.cos(y * 0.23) + 1.4 * math.sin((x + y) * 0.17)
            if min(x, y, W - 1 - x, H - 1 - y) >= edge:
                m.g[y][x] = FLOOR
    # --- roads ---
    for y in range(6, H - 8):
        c = round(1.6 * math.sin(y * 0.22)) if not 28 < y < 74 else 0
        for i in range(48, 52):
            m.g[y][i + c] = "d"
    for x in range(8, W - 8):
        c = round(1.6 * math.sin(x * 0.2)) if not 26 < x < 74 else 0
        for j in range(49, 53):
            m.g[j + c][x] = "d"
    for i in range(30):                      # to the place where they came through
        m.disc("d", 52 + i, 17 + math.sin(i * .25) * 1.5, 1.4, only=(FLOOR,))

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
    m.house(54, 60, 7, 5, 2, "vil_roof2", sign="vil_banner")       # the inn
    m.house(63, 60, 5, 4, 2)
    m.house(33, 53, 5, 4, 2, "vil_roof2")
    m.house(62, 53, 5, 4, 1)
    m.house(32, 43, 5, 4, 1)
    m.house(62, 43, 6, 4, 2, "vil_thatch")
    m.house(33, 35, 5, 4, 2)
    m.house(40, 35, 5, 4, 1, "vil_roof2")
    m.house(54, 35, 5, 4, 2, "vil_roof2")
    m.house(61, 35, 6, 4, 1)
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
    for i, x in enumerate((43.5, 46.5, 52.5, 55.5)):
        px, py, _ = m.pos(x, 45.5)
        m.world.append(box(px - 26, py - 26, 0, px + 26, py + 26, 8, "vil_block"))
        m.world.append(box(px - 30, py - 30, 0, px + 30, py + 30, 4, "vil_castle"))
        m.ent("qdc_shrine", x, 45.5, 34, qdc_class=i + 1, angle=270)
        m.ents.append(("light", (px, py - 40, 100), dict(light=230, _color=("0.6 0.75 1", "1 0.4 0.3", "0.8 0.5 1", "0.5 1 0.5")[i])))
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
    for x, y in ((45, 40), (54, 40), (40, 53.5), (59, 53.5), (45.5, 58.6), (53.6, 58.6), (39, 41), (60, 41), (46.6, 34), (52.4, 34), (46.6, 67), (52.4, 67)):
        m.lamp(x, y)
        m.use(int(round(x)), int(round(y)))
    m.crate((60, 57), (61, 57), (39, 57), (38, 40), (66, 58), (57, 41))
    m.barrel((53, 59), (62, 58), (67, 50))
    m.urn((39, 58), (60, 40), (45, 59), (34, 41))
    # a cart of hay
    px, py, _ = m.pos(56, 42)
    m.detail += [box(px - 40, py - 22, 14, px + 40, py + 22, 20, "vil_beam"), box(px - 36, py - 19, 20, px + 30, py + 19, 46, "vil_thatch", scale=0.6),
                 box(px - 28, py - 27, 0, px - 6, py - 22, 28, "vil_beam"), box(px + 8, py - 27, 0, px + 30, py - 22, 28, "vil_beam"), box(px + 40, py - 4, 14, px + 84, py + 4, 19, "vil_beam")]
    m.use(55, 41, 3, 2)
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
                if r.random() < 0.62 and all(m.at(i, y) == "f" for i in range(x, min(x + n, fx + fw))):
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
    m.fallen(20, 12, 3.4)
    m.fallen(37, 12, 2)

    # --- south-east: where they came through ------------------------------------
    m.disc("b", 81, 17, 9, only=(FLOOR, ALT, "d"), rough=2.4)
    px, py, _ = m.pos(81, 20)
    D = m.world
    for s in (-1, 1):                      # a dead portal, still lit
        D.append(box(px + s * 84 - 18, py - 16, 0, px + s * 84 + 18, py + 16, 150, "tec_pillar"))
        D.append(box(px + s * 84 - 26, py - 24, 0, px + s * 84 + 26, py + 24, 14, "tec_metal"))
    D.append(box(px - 102, py - 16, 150, px + 102, py + 16, 178, "tec_wall"))
    D.append(box(px - 66, py - 3, 10, px + 66, py + 3, 150, "*qdc_gate"))
    m.light_at(81, 19, 90, 420, "0.7 0.45 1")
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
    m.disc("b", 86, 60, 2.4, only=(FLOOR,), rough=.5)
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

    seen = m.reach(set())
    for y in range(H):
        for x in range(W):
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

    # Trees: thick to the east, thin elsewhere, none in the crops or the town
    for y in range(4, H - 4):
        for x in range(4, W - 4):
            inside = tx - 2 <= x < tx + tw + 2 and ty - 2 <= y < ty + th + 2
            if inside or m.at(x, y) not in (FLOOR, ALT) or any(m.at(x + i, y + j) in ("d", METAL) for i in (-1, 0, 1) for j in (-1, 0, 1)):
                continue
            cliff = any(m.at(x + i, y + j) == SOLID for i in range(-2, 3) for j in range(-2, 3))
            p = 0.16 if cliff else (0.12 if x > 72 and 26 < y < 74 else 0.03)
            if r.random() < p:
                m.tree(x + r.uniform(-.25, .25), y + r.uniform(-.25, .25))
    for x, y in ((37, 41), (58, 58), (43, 59), (62, 48), (36, 48)):
        m.tree(x, y, 3)
    px, py, _ = m.pos(tx - 0.5, ty - 0.5)
    m.ents.append(("qdc_town", (px, py, 0), dict(qdc_size=f"{tw * TILE} {th * TILE} 0")))
    # lights along the roads
    for x, y in ((46.4, 26), (53, 20), (46, 12), (24, 53.6), (16, 53), (75, 53.6), (83, 51), (46, 74), (53.4, 79), (47, 88), (66, 19)):
        if m.at(int(round(x)), int(round(y))) in (FLOOR, ALT, "d", "f"):
            m.lamp(x, y, light=340)
    return m
