"""qdc_rime.map: the Hoarfell, across the fields north of Hallowmere.

South to north, and all of it uphill: a road, a stockade with thirty people in
it, and then the mountain. Somebody else has been up here before you, with
better boots. The ground rises a step at a time (Hoar.lift).
"""
import math
import re

from qmap import ALT, FLOOR, HOUSE, SOLID, TILE, WATER, box, prism, roof, shard
from homes import common, door, feast, open_hall
from town import GROUND
from wood import Wood, palisade
from fell import MOOR, Moor, hull

RIME, COLD, LARDER, CLINTS = 14, 15, 16, 25      # (the last is what lies between here and Hallowmere: tools/clints.py)
WHELP, YETI, BLOODMANE, RIMED = 26, 27, 28, 29
JARL, CARVER, SKALD, HUNTER, SOLDIER = 12, 13, 14, 15, 16       # src/ssqc/rime.qc

HOAR = dict(MOOR,
    floor="rim_snow", floor2="rim_snow2", metal="rim_path", side="rim_rock", wall="rim_snow", wall2="rim_rock", trim="rim_rock", pillar="rim_rock", cracked="rim_rock",
    hazard="*water_run_w", water="*water_clints", rail=600, ceil=900,
    ambient=150, ambient_color="0.6 0.74 1", raised="rim_snow", minlight=18, patch=0.22, wall_mix=0.45,
    bank=(54, 72, 90, 62, 104, 78), bank_top="rim_snow",
    tiles={**GROUND, "y": "rim_path", "x": "rim_red", "k": "mar_plank", "g": "ice_floor2", "q": "rim_snow2"},
    world=dict(_sunlight=210, _sun_mangle="-60 -38 0", _sunlight_color="0.74 0.84 1", _sunlight2=190, _sunlight2_color="0.5 0.6 0.85"))
STEPS = (51, 77, 98, 113, 135)                  # (none of them inside a gorge: a bridge has to be level)
SNOWED = {"fel_rock": "rim_rock", "fel_bank": "rim_snow2", "fel_grass": "rim_snow", "wod_rock": "rim_rock", "wod_bank": "rim_snow", "clt_rock": "rim_rock", "clt_turf": "rim_snow", "clt_grass": "rim_snow", "vil_dirt": "rim_path", "fel_heath": "rim_snow"}


def raised(brush, dz):
    """The same brush, dz higher."""
    return [re.sub(r"\( (\S+) (\S+) (\S+) \)", lambda m: f"( {m[1]} {m[2]} {float(m[3]) + dz:g} )", f) for f in brush]


class High(Moor):
    """Drawn flat, and lifted at the very end: see finish()."""
    STEPS, SWAP, done = (), {}, False

    def lift(self, x, y):
        t = y + 2.4 * math.sin(x * .23 + 1)
        return 16 * sum(t > s for s in self.STEPS)

    def height(self, x, y):
        return super().height(x, y) + (self.lift(int(round(x)), int(round(y))) if self.done else 0)

    def bank_z(self, x, y):
        return super().bank_z(x, y) + (self.lift(x, y) if self.done else 0)

    def finish(self):
        at = lambda x, y: self.lift(math.floor((x - self.ox) / TILE), math.floor((y - self.oy) / TILE))
        for lot in (self.detail, self.world):
            for i, b in enumerate(lot):
                p = [tuple(float(v) for v in q) for f in b for q in re.findall(r"\( (\S+) (\S+) \S+ \)", f)]
                # only the first corner of each side is a corner of the brush
                p = [tuple(float(v) for v in re.match(r"\( (\S+) (\S+) ", f).groups()) for f in b]
                dz = at(sum(q[0] for q in p) / len(p), sum(q[1] for q in p) / len(p))
                b = raised(b, dz) if dz else b
                lot[i] = [re.sub(r"\) (\S+) (?=\S+ \S+ \S+ \S+ \S+$)", lambda m: f") {self.SWAP.get(m[1], m[1])} ", f) for f in b]
        for i, (c, o, k) in enumerate(self.ents):
            e = (o[0], o[1], o[2] + at(o[0], o[1]))
            self.ents[i] = (c, e, k)
            if self.pack_of and o in self.pack_of:
                self.pack_of[e] = self.pack_of[o]
        self.done = True


class Hoar(High):
    STEPS, SWAP = STEPS, SNOWED

    def thicket(self):
        r, n = self.rng, 0
        near = lambda x, y, k: any(not self.solid(i, j) for i in range(max(0, x - k), min(self.w, x + k + 1)) for j in range(max(0, y - k), min(self.h, y + k + 1)))
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                if self.at(x, y) != SOLID or not near(x, y, 5):
                    continue
                high = y / self.h
                if r.random() > (.42 - .34 * high) * (1 if near(x, y, 2) else .6):
                    continue
                px, py, _ = self.pos(x + r.uniform(-.4, .4), y + r.uniform(-.4, .4))
                kind = r.choice(("snowpine1", "snowpine1", "snowpine2", "pine3")) if r.random() > high * .4 else "icespire"
                self.ents.append(("qdc_scenery", (px, py, self.bank_z(x, y) - 4), dict(netname=kind, height=round(r.uniform(1.1, 2.0) if kind.startswith("snow") else r.uniform(.6, .95), 2), angle=r.randrange(360))))
                n += 1
        print(f"  {self.name}: {n} growing")

    def tors(self, tries=9000, apart=4.4):
        r, put, n = self.rng, [], 0
        for _ in range(tries):
            x, y = r.uniform(5, self.w - 6), r.uniform(46, self.h - 6)
            i, j = int(round(x)), int(round(y))
            if not self.free(i - 1, j - 1, 3, 3) or any(math.hypot(x - p, y - q) < apart * (.7 + self.noise(i, j, 9)) for p, q in put) or len({self.lift(i + a, j + b) for a in (-1, 0, 1) for b in (-1, 0, 1)}) > 1:
                continue
            put.append((x, y)); n += 1
            k = r.random()
            if k < .5:
                self.boulder(x, y, r.uniform(22, 48))
            elif k < .8 - y / self.h * .3:
                self.tall(r.choice(("snowpine1", "snowpine2")), x, y, r.uniform(1, 1.7), 11)
            else:
                self.scenery("icespire", x, y, round(r.uniform(.7, 1.5), 2), None, 15)
        print(f"  {self.name}: {n} things to get behind")

    def boulder(self, x, y, size):
        n = len(self.detail)
        super().boulder(x, y, size)
        self.detail[n:] = [[f.replace("fel_rock", "rim_rock") for f in b] for b in self.detail[n:]]
        top = self.detail[-1]                                       # snow on the last of them
        self.detail[-1] = [top[0], top[1].replace("rim_rock", "rim_snow"), *top[2:]]

    def hall(self, x, y, w, d, high=84, who=None, room=None):
        """Logs, a roof that comes nearly to the ground, and beasts at both ends of it."""
        self.rect(HOUSE, x, y, w, d)
        had = len(self.detail), len(self.ents)
        a, b, _ = self.pos(x - .5, y - .5)
        x1, y1, x2, y2 = a + 10, b + 14, a + w * TILE - 10, b + d * TILE - 10
        D, mid = self.detail, (x1 + x2) / 2
        D.append(box(x1 - 6, y1 - 6, 0, x2 + 6, y2 + 6, 10, "rim_rock"))
        self.shell(x1, y1, 10, x2, y2, high, "rim_log", t=14)
        self.indoors(x1, y1, x2, y2)
        q = x1 + 30
        while q < x2 - 20:
            if abs(q - mid) > 46:
                D.append(box(q - 7, y1 - 9, 0, q + 7, y1, high + 8, "rim_carve", scale=.5))
            q += 96
        D += [box(mid - 34, y1 - 12, 0, mid - 24, y1, 88, "rim_carve", scale=.5), box(mid + 24, y1 - 12, 0, mid + 34, y1, 88, "rim_carve", scale=.5), box(mid - 38, y1 - 13, 80, mid + 38, y1, 94, "rim_carve", scale=.5),
              box(mid - 24, y1 - 4, 0, mid + 24, y1, 80, "qdc_black"), box(mid - 34, y1 - 34, 0, mid + 34, y1 - 6, 6, "vil_beam")]
        rise = (y2 - y1) * .62
        D.append(roof(x1 - 20, y1 - 26, x2 + 20, y2 + 18, high, rise, "rim_roof", "rim_log"))
        cy = (y1 + y2) / 2 - 4
        for s, e in ((-1, x1 - 20), (1, x2 + 20)):                  # the crossed boards
            D += [box(min(e, e + s * 10), cy - 6, high + rise - 10, max(e, e + s * 10), cy + 6, high + rise + 34, "rim_carve", scale=.5), box(min(e, e + s * 26), cy - 5, high + rise + 22, max(e, e + s * 26), cy + 5, high + rise + 34, "rim_carve", scale=.5)]
        self.ents += [("light", (mid, y1 - 40, 70), dict(light=300, _color="1 0.62 0.28", style=1)), ("qdc_smoke", (mid + 60, cy, high + rise + 10), {})]
        self.use(x, y - 1, w, 1)
        if who is None:
            door(self, mid + 24, y1 - 9, y1 - 9, 1, 48, 6.5, 79, 1)
        else:
            del self.detail[had[0]:], self.ents[had[1]:]            # (the dice have been thrown)
            open_hall(self, x, y, w, d, high, who, room)

    def drift(self, x, y, k):
        px, py, _ = self.pos(x, y)
        r = self.rng
        ring = hull([(round(px + k * r.uniform(.8, 1.15) * math.cos(a * math.tau / 9)), round(py + k * .6 * r.uniform(.8, 1.15) * math.sin(a * math.tau / 9))) for a in range(9)])
        for q, (s, z) in enumerate(((1, 5), (.72, 9), (.42, 12))):
            self.detail.append(prism([(round(px + (i - px) * s), round(py + (j - py) * s)) for i, j in ring], -4, z, "rim_snow2" if q else "rim_snow"))


def camp(m, x, y, what):
    """Third Survey, north party: tents, a lamp that still works, and whoever is left."""
    r = m.rng
    m.tent(x - 3.4, y + 2.2, torn=r.random() < .5)
    m.tent(x + 3, y + 2.4, torn=True)
    m.scenery("worklamp", x + .4, y + 3, 1, 255, 12)
    m.light_at(x + .4, y + 1.6, 70, 360, "1 0.95 0.8")
    m.scenery("campfire", x, y, 1, 270, 20)
    m.light_at(x, y - .6, 40, 200, "1 0.5 0.2", 1)
    for i, (a, b) in enumerate(((-4.6, -1.6), (4.4, -1), (1.8, -3.6))):
        if m.free(int(round(x + a)), int(round(y + b))):
            m.scenery("fallen", x + a, y + b, 1, r.randrange(360))
    m.ent("qdc_note", x - 1.8, y - 2, 2, count=what, angle=r.randrange(360))
    m.use(int(x - 2), int(y - 2), 1, 1)


def heights():
    """The mountain, with the gorges and the falls of the Clints in it (tools/clints.py), and ice on them."""
    from clints import Gorge

    class Heights(Hoar, Gorge):
        def ice_arch(self, x, gorge):
            """Nobody built this one. The river used to be a good deal higher, and it froze."""
            x1, y1, x2, y2 = self.crossing(x, 3, gorge)
            W, D, r = self.world, self.detail, self.rng
            L, n = y2 - y1, 14
            W.append(box(x1, y1 - 30, -16, x2, y2 + 30, 0, "ice_wall", top="rim_snow"))
            for k in range(n):
                p, q = y1 + L * k / n, y1 + L * (k + 1) / n
                t = ((p + q) / 2 - y1) / L * 2 - 1
                low = -44 - 260 * abs(t) ** 2.6
                D.append(box(x1 + r.uniform(2, 16), round(p), round(low), x2 - r.uniform(2, 16), round(q), -16, "ice_wall2" if k % 3 == 1 else "ice_wall"))
                for _ in range(2):                          # what hangs from it
                    u, v, w = r.uniform(x1 + 14, x2 - 30), (p + q) / 2, r.uniform(9, 16)
                    D.append(shard((round(u), round(v - w / 2), round(low + 4)), (round(u + w), round(v - w / 2), round(low + 4)), (round(u + w / 2), round(v + w / 2), round(low + 4)), (round(u + w / 2), round(v), round(low - r.uniform(30, 96))), "ice_wall", .5))
            for e, s in ((x1, 1), (x2, -1)):                # a lip of old snow, so you know where the side is
                y = y1 - 20
                while y < y2 + 10:
                    d = r.uniform(26, 52)
                    D.append(prism(hull([(round(e - s * 5), round(y)), (round(e + s * r.uniform(9, 17)), round(y + 4)), (round(e + s * r.uniform(9, 17)), round(y + d - 4)), (round(e - s * 5), round(y + d))]), -14, round(r.uniform(9, 20)), "rim_snow"))
                    y += d
            self.rails(x1 + 5, x2 - 5, y1 - 24, y2 + 24)

        def icicles(self, x, y, wide, top, long):
            """Down both sides of a fall, where the spray lands and stays. (x, y): the tile it goes over the edge of."""
            r = self.rng
            a, b, _ = self.pos(x - wide / 2, y - .5)
            for s, e in ((-1, a + 6), (1, a + wide * TILE - 6)):
                for i in range(8):
                    u, w = e + s * (i * 11 + r.uniform(-3, 4)), r.uniform(13, 24)
                    z, l = top - r.uniform(0, 14), long * r.uniform(.5, 1) * (1 - i * .085)
                    self.detail.append(shard((round(u - w / 2), round(b + 6), round(z)), (round(u + w / 2), round(b + 6), round(z)), (round(u), round(b - w * .95), round(z)), (round(u), round(b + 1), round(z - l)), "ice_wall" if i % 3 else "ice_wall2", .6))

        def floes(self):
            """Ice, on its way down to be the Clints' river."""
            r = self.rng
            for south, north in self.gorges:
                x = 4.0
                while x < self.w - 4:
                    i = int(x)
                    y = r.uniform(south[i] + 1.8, north[i] - 1.8)
                    k = r.uniform(18, 50)
                    px, py, _ = self.pos(x, y)
                    ring = hull([(round(px + k * r.uniform(.75, 1.2) * math.cos(q * math.tau / 7)), round(py + k * .7 * r.uniform(.75, 1.2) * math.sin(q * math.tau / 7))) for q in range(7)])
                    self.detail.append(prism(ring, self.LIQUID - 8, self.LIQUID + 5, "ice_wall", top="rim_snow"))
                    x += r.uniform(.9, 3.4)
    return Heights


def rime():
    from wider import carve, furnish, more
    m = heights()("qdc_rime", RIME, "The Hoarfell", 92 + more("qdc_rime"), 158, HOAR, 71)
    m.falls = []
    m.corner = lambda i, j: m.pos(i - .5, j - .5)[:2]
    r, D, W = m.rng, m.detail, m.world

    # --- where you can walk -----------------------------------------------------------------
    way = ((46, 5), (46, 16), (46, 30), (46, 46), (40, 56), (54, 66), (58, 76), (44, 84), (32, 92), (40, 102), (58, 108), (60, 118), (48, 126), (46, 142))
    m.trail(*way, r=2.5, sway=1.4)
    for p in (((40, 56), (24, 54), (14, 52)), ((58, 70), (72, 74), (80, 82)), ((32, 92), (18, 98), (12, 108)), ((58, 108), (74, 106), (82, 98)), ((48, 126), (30, 122), (20, 128), (14, 138)), ((60, 118), (74, 124), (78, 136)), ((72, 74), (74, 60), (68, 52))):
        m.trail(*p, r=1.6, sway=2)
    for x, y, k in ((46, 8, 5), (18, 54, 7.6), (56, 68, 7), (30, 91, 8.4), (60, 109, 7), (46, 138, 9), (80, 84, 4), (12, 109, 4), (83, 97, 3.4), (14, 139, 4), (78, 137, 4), (68, 52, 3.4)):
        m.cut_disc(FLOOR, x, y, k, .7)
    for y in range(17, 44):
        for x in range(26, 67):
            m.g[y][x] = FLOOR
    m.trail(*way, r=1.1, sway=1.4, ch="y", only=(FLOOR,))
    m.cut_disc("g", 17, 54, 5.6, .6, (FLOOR,))                          # a tarn, frozen to the bottom
    m.cut_disc("x", 46, 141, 5, 1.2, (FLOOR, "y"))
    m.cut_disc("x", 46, 131, 2.2, .8, (FLOOR, "y"))
    gates = {(i, 16) for i in range(44, 49)} | {(i, 44) for i in range(44, 49)}
    palisade(m, 25, 16, 67, 44, gates, 104)
    m.set_start(45, 7)
    m.exit = (46, 5)
    carve(m)
    m.clearings(((46, 7, 9), (46, 30, 24), (46, 146, 10), (30, 91, 9)), thick=.34, size=10)
    # --- two gorges, and what goes over them ----------------------------------------------------
    low, high = m.gorge(61, 3, .7, 1.3), m.gorge(123, 4, 1, 3.1)
    for south, north in m.gorges:                          # room to stand on both sides of a bridge
        for a, b in ((38, 58), (100, 114)):
            for x in range(a, b):
                for q in (1, 2, 3):
                    for y in (south[x] - q + 1, north[x] + q - 1):
                        if m.at(x, y) == SOLID and r.random() < .8:
                            m.g[y][x] = FLOOR
    m.rect(FLOOR, 51, 114, 6, 5)                         # (a clear way up to the ropes)
    m.logs(47, low); m.ice_arch(107, low)
    m.ropes(53, high); m.ice_arch(108, high)
    # the tall falls, a tarn that hasn't frozen, because it is never left alone, and the way out of it
    m.cut_disc(WATER, 20, 71, 5.4, .5)
    m.rect(SOLID, 12, 76, 17, 6)
    m.cut_disc(WATER, 20, 74, 2.4, .1)
    for x in range(17, 24):
        m.g[75][x] = WATER; m.g[76][x] = SOLID
    m.tall_at += [(13, 76, 15, 6, 290), (10, 77, 3, 5, 180), (28, 77, 4, 5, 200)]
    sluice = low[1][20]
    for y in range(sluice, 67):
        for x in (19, 20, 21):
            m.g[y][x] = WATER
    m.runs("*water_run_s", 19, sluice, 21, 65)
    pools = []
    for x, g, k in ((66, low, 1), (86, low, 1), (30, high, 1), (68, high, 2), (96, high, 1)):
        y = g[1][x]
        for j in range(y, y + 5):
            for i in range(x - k, x + k + 1):
                if m.at(i, j) not in ("n", "y"):
                    m.g[j][i] = WATER
        m.runs("*water_run_s", x - k, y, x + k, y + 4)
        pools.append((x, y, 2 * k + .4))
    m.fill_pockets()
    m.arrive(45, 8, CLINTS, 90)
    m.way(46, 4.4, CLINTS, "green grass, and the Clints", 80)
    m.ents.append(("qdc_haven", (*m.corner(26, 17), 0), dict(qdc_size=f"{41 * TILE} {27 * TILE} 0")))

    for i, x in enumerate((18.6, 20, 21.4)):
        m.fall(x, 76, 1.5, -10, 272 - 14 * (i % 2))
    m.icicles(20, 76, 4.4, 274, 190)
    m.fall(20, sluice, 2.6); m.icicles(20, sluice, 2.8, -4, 150)
    for x, y, wide in pools:
        m.fall(x, y, wide - .4); m.icicles(x, y, wide, -4, 170)
    m.board(26.4, 69, "THE OLD MAN'S BEARD\nIt has never frozen. We have asked it to.")
    m.light_at(20, 72, 120, 460, "0.62 0.82 1")
    m.shine("0.6 0.8 1", 470)
    # and where the camera has something to look at (src/csqc/views.qc)
    m.view(47, 58, 48, 64, 5, -38, 15, .15)                 # over the logs: along the river to the falls in the east
    m.view(106, 58, 110, 64, 5, 38, 14, .15)
    m.view(53, 119, 54, 128, 5, -40, 16, .15)               # and over the ropes
    m.view(107, 119, 111, 128, 5, 36, 14, .15)
    m.view(15, 66, 26, 72, 6, 0, 17, .3)                    # the Old Man's Beard
    m.view(42, 138, 50, 143, 6, 0, 12, .15)                 # the door

    # --- the road, and the gate -------------------------------------------------------------------
    m.board(42.6, 10, "SKARHOLD\nThere is a fire. Wipe the blood off first.")
    m.scenery("runestone", 50, 11.6, 1.2, 262, 16)
    m.scenery("runestone", 41, 13.6, .9, 285, 13)
    for x in (43.2, 48.8):
        for y in (16, 44):
            px, py, _ = m.pos(x, y)
            D += [box(px - 13, py - 13, 0, px + 13, py + 13, 160, "rim_carve"), box(px - 16, py - 16, 160, px + 16, py + 16, 168, "rim_roof")]
    for y in (16, 44):
        a, b, _ = m.pos(43.2, y)
        D += [box(a, b - 8, 140, a + 5.6 * TILE, b + 8, 156, "rim_carve")]
        m.scenery("antlers", 46, y, 1, 270, z=156)

    # --- Skarhold -------------------------------------------------------------------------------------
    m.hall(37, 34, 14, 6, 96, 101, feast)                                                  # the hall. Everybody sleeps in it
    for i, (x, y, d) in enumerate(((28, 36, 4), (56, 36, 4), (28, 27, 4), (60, 28, 4), (29, 19, 3), (58, 19, 3))):
        m.hall(x, y, 5, d, 82, 102 + i, common)
    m.scenery("campfire", 46, 27, 1.7, 270, 30)
    m.light_at(46, 26, 70, 520, "1 0.58 0.24", 1)
    m.ents.append(("qdc_bigflame", (*m.pos(46, 27)[:2], 20), {}))
    m.stones(46, 27, 5, 8, "rim_rock", 34)
    for x, y, k, a in ((40.4, 24.4, 1.25, 290), (51.8, 24.4, 1.25, 250), (39.4, 30.4, 1.05, 310), (52.8, 30.4, 1.05, 230)):
        m.scenery("runestone", x, y, k, a, 16)
        m.light_at(x, y - 1, 40, 150, "1 0.25 0.12", 1)
    m.scenery("prow", 57, 31.6, 1.15, 215, 40)                                 # what they came in. It is four hundred miles to the sea
    m.board(60.6, 24.6, "THE SEA-ELK\nCarried here by forty. Set down by eleven.")
    for x, y, a in ((36, 33, 250), (52, 33, 290), (34, 24, 270), (62, 25.6, 270)):
        m.scenery("antlers", x, y, 1, a, 12)
    for x, y in ((41, 32.4), (51, 32.4), (43.4, 18.4), (48.6, 18.4), (43.4, 42), (48.6, 42), (35, 29), (57, 27)):
        m.scenery("firebowl", x, y, 1, None, 12)
        m.light_at(x, y - .5, 74, 260, "1 0.6 0.26", 1)
    m.scenery("skin", 34.4, 38.4, 1.1, 250, 12); m.scenery("skin", 54.4, 38, 1.1, 290, 12); m.scenery("hooks", 26.9, 33.6, 1, 0, 12)
    m.scenery("wicker", 38, 19.6, 1, 260, 14)
    for i in range(9):
        m.grave(50.5 + (i % 5) * 1.3, 19.4 + (i // 5) * 1.6)
    m.board(56.4, 21.6, "Those who went up to talk to it.")
    from make_levels import stall
    stall(m, 38.4, 21.4, 7, "rim_red", "1 0.5 0.25")
    stall(m, 33.6, 31.6, 9, "rim_roof", "0.6 0.8 1")
    m.use(37, 21, 3, 2); m.use(32, 31, 3, 2)
    m.crate((36, 22), (35, 22), (63, 33), (64, 33)); m.barrel((31, 34), (54, 40), (37, 41)); m.urn((55, 27), (40, 41))
    for k, x, y, roam in ((JARL, 46, 32.2, 0), (CARVER, 41.6, 22.6, 0), (SKALD, 49.4, 28.4, 60), (HUNTER, 50.2, 40.6, 40), (SOLDIER, 32, 25.4, 40),
                          (1, 37, 29, 220), (1, 55, 24, 200), (2, 43, 24, 220), (2, 34, 41, 160), (4, 43.4, 14.6, 0), (4, 48.6, 14.6, 0), (4, 43.4, 45.8, 0), (4, 48.6, 45.8, 0), (1, 52, 36.4, 160), (2, 60, 33.4, 160)):
        m.folk(k, x, y, roam)
    m.checkpoint(46, 20)

    # --- the first of the mountain -------------------------------------------------------------------------
    m.board(50, 49.6, "Up: the men in green.\nFurther up: what they wanted.\nTop: do not.")
    m.scenery("prow", 15, 57.4, .9, 330, 34)
    m.scenery("icebody", 19.4, 51.4, 1, 270, 16)
    m.treasure(13, 53, 2, 90)
    camp(m, 56, 68, 1)
    m.scenery("beacon", 62, 70, 1, 250, 16)
    m.light_at(62, 69.4, 88, 260, "1 0.25 0.15", 10)
    m.scenery("drums", 50.4, 70.6, 1, None, 22)
    m.crate((60, 65), (61, 65), (61, 66))
    m.checkpoint(50, 67)

    # --- the second camp, and what they were building there ----------------------------------------------------
    m.scenery("ringgate", 28, 94.4, 1.9, 285, 60)
    m.light_at(28, 92.4, 80, 420, "0.62 0.45 1", 12)
    camp(m, 34, 89, 2)
    m.scenery("beacon", 22, 90, 1.1, 300, 16)
    m.light_at(22, 89.4, 88, 260, "1 0.25 0.15", 10)
    m.scenery("console", 32.4, 95, 1, 250, 16); m.scenery("servers", 24, 97, 1, 290, 18)
    m.board(38.8, 92.6, "RING 1 OF 1. DO NOT STAND IN RING.")
    m.treasure(25, 87.4, 3, 110)

    # --- the third. They'd stopped putting tents up ----------------------------------------------------------------
    camp(m, 60, 110, 3)
    for x, y, a in ((66, 111.6, 290), (54, 112.4, 250), (65.6, 106, 300)):
        m.scenery("impaled", x, y, 1.05, a, 12)
    m.scenery("rack", 63.6, 113, 1, 270, 16)
    m.checkpoint(57, 104)
    m.scenery("beacon", 56, 118.6, 1, 260, 16)
    m.light_at(56, 118, 88, 240, "1 0.25 0.15", 10)

    # --- the door ------------------------------------------------------------------------------------------------------
    m.mouth(46, 147, COLD, "the cave", "rim_rock", "ice_wall", "0.5 0.75 1", "ice_wall2")
    m.arrive(43, 143, LARDER)
    m.ent("qdc_drop", 51.4, 145, 26)                    # and later on, a rope (src/ssqc/rime.qc)
    for s in (-1, 1):
        m.scenery("icespire", 46 + s * 3.4, 145.6, 1.5, None, 20)
        for q in range(3):
            m.scenery("antlers", 46 + s * 3.6, 141 - q * 4.2, 1.15, 270 - s * 25, 12)
        m.scenery("firebowl", 46 + s * 2.4, 135.4, 1, None, 12)
        m.light_at(46 + s * 2.4, 135, 74, 240, "1 0.55 0.24", 1)
    m.scenery("nest", 52, 139, 1.1, 260, 24); m.scenery("pile", 39.6, 139.6, 1.2, None, 18); m.scenery("ribs", 41, 134.4, 1.5, 200, 12)
    m.scenery("impaled", 50.4, 134, 1.1, 250, 12)
    m.ent("qdc_note", 44, 136.6, 2, count=4, angle=70)
    m.checkpoint(48, 133)

    # --- off the road ------------------------------------------------------------------------------------------------------
    for x, y, q in ((80.6, 84.6, 2), (12, 110.4, 3), (83, 97.6, 2), (14, 140.4, 3), (78, 138.4, 2), (68, 53, 2)):
        m.treasure(x, y, q, 90)
    for x, y, what, k in ((78, 82, "icebody", 1), (10, 107, "runestone", 1.6), (85, 95.6, "nest", 1), (12, 137, "icebody", 1), (76, 135, "nest", 1.1), (81, 135.6, "runestone", 1.5), (66, 50.6, "ribs", 1.4), (36, 60, "bones", 1.2), (70, 63, "ribs", 1.4), (46, 86, "bones", 1.2), (44, 104, "skulls", 1),
                          (18, 97, "antlers", 1.1), (74, 107, "antlers", 1.1), (30, 122, "icebody", 1), (66, 121, "bones", 1.3), (24, 126, "pile", 1)):
        if m.free(int(round(x)), int(round(y))):
            m.scenery(what, x, y, k, r.choice((240, 270, 300)), 15)
    m.scenery("fallen", 14, 136, 1, 200); m.ent("qdc_note", 15.4, 137.4, 2, count=5, angle=20)
    for x, y in ((41, 53), (50, 60), (60, 77), (47, 82), (36, 86), (40, 99), (53, 105), (63, 116), (50, 124), (44, 128)):
        if m.free(int(round(x)), int(round(y))):
            m.lantern(x, y, 230)

    # --- who lives here ---------------------------------------------------------------------------------------------------------
    m.pack(38, 58, 5, (WHELP, 6, 1))
    m.pack(22, 56, 5, (RIMED, 4, 1), (WHELP, 2, 1))
    m.pack(56, 72, 5, (RIMED, 5, 1), (RIMED, 1, 0))
    m.monsters(RIMED, (57, 71), qdc_elite=1)
    m.pack(58, 80, 5, (WHELP, 5, 1), (YETI, 1, 0))
    m.pack(44, 84, 4, (WHELP, 7, 1))
    m.pack(30, 86, 6, (RIMED, 6, 1), (RIMED, 2, 0))
    m.pack(18, 98, 5, (YETI, 2, 0), (WHELP, 3, 1))
    m.pack(40, 102, 5, (WHELP, 6, 1), (WHELP, 1, 0))
    m.pack(60, 106, 6, (RIMED, 4, 1), (YETI, 1, 0))
    m.pack(73, 106, 4, (BLOODMANE, 1, 0), (WHELP, 4, 1))
    m.pack(60, 119, 5, (YETI, 2, 0), (WHELP, 4, 1))
    m.pack(47, 126, 5, (YETI, 2, 0), (RIMED, 4, 1))
    m.pack(46, 137, 6, (YETI, 2, 0), (BLOODMANE, 1, 0), (WHELP, 3, 1))
    for x, y in ((80, 86), (13, 107), (82, 99), (16, 136), (77, 134), (69, 55)):
        m.pack(x, y, 3, (WHELP, 3, 1), (YETI, 1, 0))
    furnish(m)
    m.lurkers(18, ((WHELP, 4, 1),), ((RIMED, 4, 1),), ((WHELP, 3, 1), (YETI, 1, 0)), ((WHELP, 6, 1),))
    m.tors()
    for _ in range(420):
        x, y = r.uniform(5, m.w - 6), r.uniform(5, m.h - 6)
        if m.free(int(round(x)) - 1, int(round(y)), 3, 1) and m.at(int(round(x)), int(round(y))) != "y" and not (24 < x < 68 and 15 < y < 45):
            m.drift(x, y, r.uniform(34, 80))
    m.ledges()
    m.floes()
    m.banks("rim_snow")
    m.thicket()
    m.finish()
    for e in m.ents:                                # snow gives it all back: a fire needs far less here than on earth
        if e[0] == "light":
            e[2]["light"] = round(e[2]["light"] * .68)
    return m


def drove(m):
    """In Hallowmere (tools/town.py): the road the mountain people used to bring furs down, when there was a market."""
    for i in range(90):
        t = i / 89
        x = 48 - 25 * t; y = 103 + 11 * t + 1.6 * math.sin(t * 7)
        m.disc("y", x, y, 1.3, only=(FLOOR, ALT))
    for y in range(110, 121):
        for x in range(20, 27):
            if y < 120 and m.at(x, y) == SOLID:
                m.g[y][x] = FLOOR
            if x in (22, 23, 24) and y < 120:
                m.g[y][x] = "y"
    px, py, _ = m.pos(23, 118)
    for s in (-1, 1):
        q = px + s * 116
        m.detail += [box(q - 11, py - 11, 0, q + 11, py + 11, 150, "rim_carve"), box(q - 14, py - 14, 150, q + 14, py + 14, 158, "rim_roof")]
    m.detail.append(box(px - 130, py - 8, 132, px + 130, py + 8, 146, "rim_carve"))
    m.use(20, 111, 7, 9)
    m.scenery("antlers", 23, 118, 1, 270, z=146)
    m.scenery("runestone", 19.6, 113.4, 1.2, 290, 15)
    m.scenery("fir1", 27.4, 117.4, 1.1, 40, 10); m.scenery("fir2", 18.6, 117.6, 1.2, 80, 10)
    m.lamp(26.6, 113)
    m.board(20.6, 111.4, "THE DROVE ROAD, NORTH\nThe Clints, the Priory, and in the end the snow.\nNot for anybody who hasn't been in a cave or two.")
    m.way(23, 118.6, CLINTS, "the drove road, and the Clints", 76)
    m.arrive(23, 113, CLINTS, 270)
