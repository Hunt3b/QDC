"""The Tithewood (qdc_woods.map) and Marrowby, the town on the far side of it
(qdc_marrow.map).

The wood is paths cut through solid thicket: the ground between them stands a
little higher and is covered in trees, so you never see what is on the next
path until you are on it. Three caves open off it; each is a map of its own
(see CAVES in make_levels.py). The way south goes through the Fold, or round
it, for anyone who finds how.
"""
import math

from qmap import ALT, FLOOR, HAZARD, HOUSE, METAL, SOLID, TILE, WATER, Level, box, prism, roof, shard
from homes import common, counting, shack
from town import GROUND, HUSK, MARINE, TREANT, Town

LAMB, HANGER, WOSE = 18, 19, 20
# places, as src/ssqc/campaign.qc numbers them
HALLOWMERE, BARROW, CHAPEL, PITS, WOODS, MARROWBY = 0, 5, 6, 7, 8, 9

WOOD = dict(
    floor="wod_floor", floor2="wod_floor2", metal="wod_mud", side="wod_bank", wall="wod_bank", wall2="wod_rock", trim="wod_rock", pillar="wod_rock", door="vil_door", cracked="wod_rock",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*water_qdc", water="*vil_marsh", torch_color="1 0.6 0.25", torch=300, dress=False, sky="skyqdc", ceil=800, rail=600,
    ambient=130, ambient_color="0.5 0.72 0.75", light_step=9, raised="vil_block", minlight=12, patch=0.36, ground=True, wall_mix=0.34,
    grown=True, bank=(60, 64, 70, 66, 74), bank_top="wod_floor",
    tiles={**GROUND, "y": "wod_mud", "x": "wod_ash", "k": "mar_plank", "g": "vil_grass"},
    world=dict(_sunlight=165, _sun_mangle="-50 -58 0", _sunlight_color="0.62 0.85 0.95", _sunlight2=165, _sunlight2_color="0.42 0.62 0.66"))
SHORE = dict(WOOD, floor="wod_floor2", floor2="wod_mud", ambient=185, minlight=24, bank=(60, 76, 92, 70), ceil=620, patch=0.4,
             world=dict(_sunlight=310, _sun_mangle="-50 -52 0", _sunlight_color="0.7 0.85 1", _sunlight2=280, _sunlight2_color="0.45 0.6 0.72"))


class Wood(Town):
    def __init__(self, name, number, title, w, h, theme, seed):
        Level.__init__(self, name, number, title, w, h, theme, seed)

    at = Level.at

    def trail(self, *pts, r=1.5, ch=FLOOR, sway=1.6, rough=.5, only=None):
        """Along these points, never quite straight."""
        n = 0
        for (x1, y1), (x2, y2) in zip(pts, pts[1:]):
            d = math.hypot(x2 - x1, y2 - y1)
            for i in range(int(d * 1.5) + 1):
                t = i / (d * 1.5)
                k = sway * math.sin(t * math.pi) * math.sin(n * .19 + x1)
                self.cut_disc(ch, x1 + (x2 - x1) * t - k * (y2 - y1) / d, y1 + (y2 - y1) * t + k * (x2 - x1) / d, r + self.rng.uniform(-.2, .35), rough, only)
                n += 1

    def cut_disc(self, ch, cx, cy, r, rough=.5, only=None):
        for y in range(max(3, int(cy - r - 1)), min(self.h - 3, int(cy + r + 2))):
            for x in range(max(3, int(cx - r - 1)), min(self.w - 3, int(cx + r + 2))):
                if math.hypot(x - cx, y - cy) <= r + self.rng.uniform(-rough, rough) and self.at(x, y) != HOUSE and (only is None or self.at(x, y) in only):
                    self.g[y][x] = ch

    def fill_pockets(self):
        """Ground nobody can get to goes back to being thicket."""
        seen = self.reach(set())
        for y in range(self.h):
            for x in range(self.w):
                if not self.solid(x, y) and (x, y) not in seen:
                    self.g[y][x] = SOLID

    def clearings(self, keep, thick=.3, size=8.5):
        """Opens the thicket up: most of it becomes ground to walk on, with
        islands of it left standing. Nothing closer than its radius to a place
        in keep (x, y, radius) is touched."""
        r = self.rng
        grid = [[[r.random() for _ in range(64)] for _ in range(64)] for _ in range(2)]

        def soft(k, x, y):
            i, j = int(x) % 64, int(y) % 64
            a, b = x % 1, y % 1
            a, b = a * a * (3 - 2 * a), b * b * (3 - 2 * b)
            g = grid[k]
            p, q = (i + 1) % 64, (j + 1) % 64
            return (g[j][i] * (1 - a) + g[j][p] * a) * (1 - b) + (g[q][i] * (1 - a) + g[q][p] * a) * b
        found = {}
        for y in range(self.h):
            for x in range(self.w):
                if self.at(x, y) == SOLID:
                    found[(x, y)] = soft(0, x / size, y / size) * .72 + soft(1, x / 3.3, y / 3.3) * .28
        cut = sorted(found.values())[int(len(found) * (1 - thick))]
        self.opened = set()
        for (x, y), v in found.items():
            edge = min(x, y, self.w - 1 - x, self.h - 1 - y)
            v += max(0, 7 - edge) * .1                   # the wood closes at the edge of the map
            if edge < 4 or v > cut or any(math.hypot(x - i, y - j) < k for i, j, k in keep):
                continue
            self.g[y][x] = FLOOR
            self.opened.add((x, y))
        for y in range(1, self.h - 1):                   # no single blocks left over
            for x in range(1, self.w - 1):
                if self.at(x, y) == SOLID and (x, y) in found and sum(self.at(x + i, y + j) == SOLID for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))) < 2:
                    self.g[y][x] = FLOOR
                    self.opened.add((x, y))

    def trunks(self, apart=1.95, tries=14000):
        """Trees, stones and fallen timber on the open ground: this is what you walk around, and hide behind."""
        r, put, n = self.rng, {}, 0
        for _ in range(tries):
            x, y = r.uniform(4, self.w - 5), r.uniform(4, self.h - 5)
            i, j = int(round(x)), int(round(y))
            if (i, j) in self.used_tiles or self.at(i, j) not in (FLOOR, ALT, "x"):
                continue
            wide = apart * (1 if (i, j) in self.opened else 1.7) * (.75 + .9 * self.noise(i, j, 9))
            if any(math.hypot(x - p, y - q) < wide for a in range(i // 4 - 1, i // 4 + 2) for b in range(j // 4 - 1, j // 4 + 2) for p, q in put.get((a, b), ())):
                continue
            # leave room beside anything that is already a wall
            if sum(self.at(i + a, j + b) in (SOLID, HOUSE) for a in (-1, 0, 1) for b in (-1, 0, 1)) > 1:
                continue
            put.setdefault((i // 4, j // 4), []).append((x, y))
            n += 1
            k = r.random()
            if k < .74:
                self.tall(r.choice(("pine1", "pine1", "pine2", "pine3", "tree1", "tree2", "tree3")), x, y, r.uniform(.72, 1.15), 11)
            elif k < .9:
                self.boulder(x, y, r.uniform(24, 46))
            else:
                self.scenery("deadfall", x, y, r.uniform(.6, .95), r.choice((20, 70, 110, 160, 200)), 14)
            for _ in range(r.choice((0, 1, 1, 2))):        # fern round its foot
                px, py, _z = self.pos(x + r.uniform(-.8, .8), y + r.uniform(-.8, .8))
                self.ents.append(("qdc_scenery", (px, py, 0), dict(netname="bracken", height=round(r.uniform(.8, 1.6), 2), angle=r.randrange(360))))
        print(f"  {self.name}: {n} things to walk around")

    def boulder(self, x, y, size):
        px, py, _ = self.pos(x, y)
        r = self.rng
        turn, ring = r.uniform(0, 1), []
        for a in range(7):
            k = size * r.uniform(.82, 1.12)
            ring.append((round(px + k * math.cos(turn + a * math.tau / 7)), round(py + k * .8 * math.sin(turn + a * math.tau / 7))))
        h = size * r.uniform(.5, .8)
        self.detail.append(prism(ring, -4, round(h), "wod_rock", top="wod_bank", scale=.6))
        self.detail.append(prism([(round(px + (i - px) * .66 + 3), round(py + (j - py) * .66 + 2)) for i, j in ring], round(h), round(h * r.uniform(1.4, 1.9)), "wod_rock", top="wod_bank", scale=.6))
        self.use(int(round(x)), int(round(y)))

    def lurkers(self, n, *kinds):
        """More of them, on the ground between the old paths."""
        r, have = self.rng, [(e[1][0], e[1][1]) for e in self.ents if e[0].startswith("monster") or "monster" in e[0]]
        for x, y in r.sample(sorted(self.opened), len(self.opened)):
            px, py, _ = self.pos(x, y)
            if not n:
                break
            if self.at(x, y) != FLOOR or math.hypot(x - 49, y - 130) < 16 or any(math.hypot(px - i, py - j) < 8.5 * TILE for i, j in have):
                continue
            self.pack(x, y, 3, *r.choice(kinds))
            have.append((px, py))
            n -= 1

    def lantern(self, x, y, light=230, colour="1 0.7 0.32"):
        """A post with a light in a cage: whoever puts the candles in, nobody has seen them do it."""
        px, py, _ = self.pos(x, y)
        z = self.height(x, y)
        self.detail += [box(px - 4, py - 4, z, px + 4, py + 4, z + 82, "vil_beam"), box(px - 4, py - 22, z + 74, px + 4, py - 4, z + 80, "vil_beam"),
                        box(px - 6, py - 25, z + 46, px + 6, py - 13, z + 64, "vil_window", scale=.4), box(px - 8, py - 27, z + 64, px + 8, py - 11, z + 68, "qdc_metal", scale=.5), box(px - 8, py - 27, z + 43, px + 8, py - 11, z + 46, "qdc_metal", scale=.5)]
        self.ents.append(("light", (px, py - 32, z + 60), dict(light=light, _color=colour, style=1)))
        self.use(int(round(x)), int(round(y)))

    def rocks(self, cx, cy, n, size=26, tex="wod_rock", spread=60):
        r = self.rng
        px, py, _ = self.pos(cx, cy)
        z = self.height(cx, cy)
        for _ in range(n):
            x, y, k = px + r.uniform(-spread, spread), py + r.uniform(-spread, spread), size * r.uniform(.5, 1.2)
            a = r.uniform(0, 2)
            p = [(x + k * math.cos(a + q) * r.uniform(.8, 1.2), y + k * math.sin(a + q) * r.uniform(.8, 1.2), z - 6) for q in (0, 2.1, 4.2)]
            self.detail.append(shard(*[tuple(round(v) for v in q) for q in p], (round(x + r.uniform(-6, 6)), round(y + r.uniform(-6, 6)), round(z + k * r.uniform(.7, 1.3))), tex, .5))

    def banks(self, tex="wod_bank"):
        """Take the corners off the thicket, and let it crumble on to the paths."""
        r, D = self.rng, self.detail
        # Notches one tile wide: the slanting banks beside them would shut them off, and leave a pit.
        taken = {(int(round((o[0] - self.ox) / TILE - .5)), int(round((o[1] - self.oy) / TILE - .5))) for c, o, _ in self.ents if c not in ("light", "qdc_scenery")}
        todo = [(x, y) for y in range(1, self.h - 1) for x in range(1, self.w - 1)]
        while todo:
            x, y = todo.pop()
            near = ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1))
            if self.at(x, y) in (FLOOR, ALT) and (x, y) not in taken and sum(self.at(*q) == SOLID for q in near) > 2:
                self.g[y][x] = SOLID
                todo += [q for q in near if 0 < q[0] < self.w - 1 and 0 < q[1] < self.h - 1]
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                if self.solid(x, y):
                    continue
                side = {d: self.at(x + d[0], y + d[1]) == SOLID for d in ((1, 0), (-1, 0), (0, 1), (0, -1))}
                a, b, _ = self.pos(x - .5, y - .5)
                z0 = -16 if self.at(x, y) == WATER else 0
                for dx in (-1, 1):
                    for dy in (-1, 1):
                        if side[(dx, 0)] and side[(0, dy)] and not (side[(-dx, 0)] or side[(0, -dy)]):
                            cx, cy = a + (TILE if dx > 0 else 0), b + (TILE if dy > 0 else 0)
                            p = [(cx, cy), (cx - dx * TILE, cy), (cx, cy - dy * TILE)]
                            if dx * dy < 0:
                                p.reverse()
                            h = min(self.bank_z(x + dx, y), self.bank_z(x, y + dy)) - 2
                            D.append(prism(p, z0, h, tex, top=self.t["bank_top"]))
                            self.used_tiles.add((x, y))
                for (dx, dy), on in side.items():
                    if not on or r.random() < .35:
                        continue
                    u = r.uniform(0, 26)
                    v = u + r.uniform(26, 44)
                    deep, tall = r.uniform(9, 24), r.uniform(26, 70)

                    def at(along, out, up):
                        if dy:
                            return (round(a + along), round(b + (TILE - out if dy > 0 else out)), round(up))
                        return (round(a + (TILE - out if dx > 0 else out)), round(b + along), round(up))
                    D.append(shard(at(u, 0, z0), at(v, 0, z0), at(r.uniform(u + 6, v - 6), deep, z0), at(r.uniform(u, v), 0, z0 + tall), tex if r.random() < .6 else "wod_rock", .75))

    def thicket(self, close=.5, far=.2):
        """The trees. Most of them where nobody can walk."""
        r = self.rng
        open_ = [[not self.solid(x, y) for x in range(self.w)] for y in range(self.h)]

        def near(x, y, k):
            return any(open_[j][i] for j in range(max(0, y - k), min(self.h, y + k + 1)) for i in range(max(0, x - k), min(self.w, x + k + 1)))
        n = 0
        for y in range(self.h):
            for x in range(self.w):
                if self.at(x, y) != SOLID:
                    continue
                edge = near(x, y, 1)
                if not edge and not near(x, y, 9):
                    continue
                if r.random() > (close if near(x, y, 3) else far):
                    continue
                px, py, _ = self.pos(x + r.uniform(-.35, .35), y + r.uniform(-.35, .35))
                z = self.bank_z(x, y)
                kind = r.choice(("pine1", "pine1", "pine2", "pine3", "tree1", "tree2") if edge else ("pine1", "pine1", "pine2", "pine2", "pine3"))
                self.ents.append(("qdc_scenery", (px, py, z - 3), dict(netname=kind, height=round(r.uniform(.62, 1.12), 2), angle=r.randrange(360))))
                n += 1
        # undergrowth, along the tops of the banks
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                if self.at(x, y) == SOLID and near(x, y, 2):
                    for _ in range(1 if near(x, y, 1) or r.random() < .5 else 0):
                        px, py, _z = self.pos(x + r.uniform(-.5, .5), y + r.uniform(-.5, .5))
                        z = self.bank_z(x, y)
                        self.ents.append(("qdc_scenery", (px, py, z - 2), dict(netname="deadfall" if r.random() < .02 else "bracken", height=round(r.uniform(.9, 1.9), 2), angle=r.randrange(360))))
        # and on the paths, a few, and dead fern along every edge
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                if self.at(x, y) not in (FLOOR, ALT) or (x, y) in self.used_tiles:
                    continue
                edge = any(self.at(x + i, y + j) == SOLID for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                if edge and r.random() < .3:
                    px, py, _ = self.pos(x + r.uniform(-.4, .4), y + r.uniform(-.4, .4))
                    self.ents.append(("qdc_scenery", (px, py, 0), dict(netname="bracken", height=round(r.uniform(.8, 1.5), 2), angle=r.randrange(360))))
                elif not edge and r.random() < .035 and self.free(x - 1, y - 1, 3, 3):
                    self.tall(r.choice(("pine1", "pine3", "tree1", "tree2")), x + r.uniform(-.2, .2), y + r.uniform(-.2, .2), r.uniform(.7, 1.05), 10)
        print(f"  {self.name}: {n} trees")

    def tall(self, what, x, y, size, half):
        px, py, _ = self.pos(x, y)
        self.world.append(box(px - half, py - half, 0, px + half, py + half, 96, "clip"))
        self.ents.append(("qdc_scenery", (px, py, 0), dict(netname=what, height=round(size, 2), angle=self.rng.randrange(360))))
        self.use(int(round(x)), int(round(y)))

    def oak(self, x, y, size=1.0, kind=1):
        """One of the old ones: its face is turned to whoever is coming up the path."""
        px, py, _ = self.pos(x, y)
        self.world.append(box(px - 20 * size, py - 18 * size, 0, px + 20 * size, py + 18 * size, 110, "clip"))
        self.ents.append(("qdc_scenery", (px, py, 0), dict(netname=f"oak{kind}", height=size, angle=360)))
        self.use(int(round(x)), int(round(y)))

    def mouth(self, x, y, to, title, tex, trim, light, frame="vil_beam"):
        """A way down: a doorway in a mound. (x, y) is the tile in front of it."""
        self.rect(HOUSE, x - 3, y + 1, 7, 4)
        a, b, _ = self.pos(x - 3.5, y + .5)
        D, r = self.detail, self.rng
        c = a + 224
        D += [prism([(a, b + 60), (a + 70, b + 8), (a + 378, b + 8), (a + 448, b + 60), (a + 448, b + 256), (a, b + 256)], 0, 74, tex, top="wod_floor2"),
              prism([(a + 60, b + 90), (a + 120, b + 30), (a + 328, b + 30), (a + 388, b + 90), (a + 388, b + 256), (a + 60, b + 256)], 74, 128, tex, top="wod_floor2"),
              prism([(a + 130, b + 110), (a + 318, b + 110), (a + 330, b + 256), (a + 118, b + 256)], 128, 160, tex, top="wod_floor2"),
              box(c - 44, b, 0, c + 44, b + 9, 96, "qdc_black"),
              box(c - 66, b - 18, 0, c - 42, b + 12, 104, trim), box(c + 42, b - 18, 0, c + 66, b + 12, 104, trim), box(c - 82, b - 22, 104, c + 82, b + 14, 128, trim),
              box(c - 58, b - 40, 0, c + 58, b - 18, 6, trim)]
        for k in range(5):
            D.append(box(c - 40 + k * 18, b - 12, 88 - (k % 2) * 7, c - 36 + k * 18, b - 8, 104, frame))
        for s in (-1, 1):
            self.rocks(x + s * 2.6, y + .4, 3, 30, tex, 40)
        self.ents.append(("light", (c, b - 44, 60), dict(light=360, _color=light, style=1)))
        for i in (-3.4, -2.2, 2.4, 3.5):
            px, py, _ = self.pos(x + i, y + 3.4)
            self.ents.append(("qdc_scenery", (px, py, 70 if abs(i) > 3 else 120), dict(netname=r.choice(("pine3", "tree1", "tree2")), height=.75, angle=r.randrange(360))))
        self.way(x, y + .2, to, title, 60)
        self.arrive(x - .5, y - 2, to)
        for i in range(-2, 3):
            self.use(x + i, y - 2, 1, 3)


def hollow():
    """The wood, with high ground at the head of the mere, and water coming off it (tools/clints.py)."""
    import qmap
    from clints import Gorge

    class Hollow(Gorge):
        BASE, PIT, LIQUID = qmap.BASE, qmap.PIT, qmap.LIQUID
        thicket, boulder = Wood.thicket, Wood.boulder
        STEPS, SWAP = (), {}

        def footbridge(self, x, y, wide=2):
            """Over the beck, for whoever minds wet feet: from bank to bank, along the column x."""
            y1 = y
            while self.at(x, y1) != WATER:
                y1 += 1
            y2 = y1
            while any(self.at(x + i, y2) == WATER for i in range(wide)):
                y2 += 1
            while any(self.at(x + i, y1 - 1) == WATER for i in range(wide)):
                y1 -= 1
            r, D = self.rng, self.detail
            a, b, _ = self.pos(x - .5, y1 - .5)
            c, d = a + wide * TILE, self.pos(0, y2 - .5)[1]
            for q in (a + 10, c - 22):
                D.append(box(q, b - 14, -14, q + 12, d + 14, 2, "vil_beam", scale=.5))
            D.append(box(a + 6, b - 16, -2, c - 6, d + 16, 2, "vil_beam", scale=.5))      # (or the gaps would stop what hunts you)
            t = b - 18
            while t < d + 8:
                D.append(box(a + r.uniform(-5, 3), t, 2, c + r.uniform(-3, 5), t + 12, 5 + r.choice((0, 0, 1)), "mar_plank", scale=.5, ofs=(r.randrange(64), r.randrange(64))))
                t += 13.6
            self.world.append(box(a, b - 18, -16, c, d + 18, 5, "clip"))
            for q in (a - 3, c + 3):
                for t in (b - 12, (b + d) / 2, d + 12):
                    D.append(box(q - 4, t - 4, -16, q + 4, t + 4, 38, "vil_beam", scale=.5))
                D.append(box(q - 2, b - 12, 30, q + 2, d + 12, 35, "vil_beam", scale=.5))
            self.use(x - 1, y1 - 2, wide + 2, y2 - y1 + 4)
            return x + wide / 2 - .5, (y1 + y2 - 1) / 2
    return Hollow


def tithewood():
    from wider import carve, furnish, more
    m = hollow()("qdc_woods", WOODS, "The Tithewood", 100 + more("qdc_woods"), 140, WOOD, 19)
    r, D, W = m.rng, m.detail, m.world

    # --- where you can walk --------------------------------------------------------
    m.trail((50, 135), (50, 128), (45, 118), (54, 108), (50, 98), (39, 90), (42, 79), (52, 69), (61, 58), (54, 47), (48, 38), (48, 27), (48, 15), (50, 4), r=2.2, sway=1.2)
    m.trail((50, 98), (37, 102), (25, 104), (17, 106), r=1.6)                    # west, to the barrow
    m.trail((16, 104), (13, 94), (18, 84), (30, 80), (42, 79), r=1.5)              # and home by the hanging grove
    m.trail((50, 98), (64, 101), (75, 96), (84, 89), r=1.6)                       # east, to the mere
    m.trail((86, 82), (84, 75), (77, 69), (65, 66), (52, 69), r=1.5)
    m.trail((52, 69), (39, 63), (27, 58), (17, 50), r=1.6)                        # south-west, to the pits
    m.trail((17, 48), (19, 36), (22, 28), (25, 15), (38, 9), (50, 9), r=1.35)     # the way round the Fold
    m.trail((77, 69), (87, 58), (84, 47), (77, 36), (81, 22), (67, 11), (50, 9), r=1.4)
    for p in (((45, 118), (30, 120), (12, 122)), ((54, 108), (72, 114), (90, 119)), ((64, 101), (67, 90), (66, 85)), ((39, 63), (32, 50), (31, 44)), ((61, 58), (72, 52), (84, 47)),
              ((84, 47), (92, 40), (93, 33)), ((22, 28), (12, 20), (9, 13)), ((77, 36), (66, 34), (64, 29)), ((25, 104), (30, 113), (30, 120)), ((13, 94), (6, 88), (6, 80)), ((87, 58), (94, 64), (94, 72))):
        m.trail(*p, r=1.05, sway=2.2)
    m.trail((82, 86), (71, 81), (60, 83), (47, 85), (34, 73), (20, 69), (4, 64), r=.85, ch=WATER, sway=1.8, rough=.3)     # a beck, for anyone who doesn't mind wet feet
    for x, y, k in ((50, 128, 5), (50, 98, 5), (17, 106, 7), (18, 84, 6.4), (84, 89, 9.4), (77, 69, 5), (52, 69, 6.6), (17, 49, 9), (22, 28, 5), (84, 47, 5.2), (81, 22, 5.4), (48, 27, 10.4), (50, 8, 4.4),
                    (12, 122, 3), (90, 119, 3), (66, 85, 2.6), (31, 44, 3), (93, 33, 2.8), (9, 13, 3), (64, 29, 2.6), (6, 80, 2.4), (94, 72, 2.4), (30, 120, 2.6), (42, 79, 3.2)):
        m.cut_disc(FLOOR, x, y, k, .7)
    from ash import gap, gap_things
    from asking import stand_things, stands
    gap(m)
    m.trail((50, 135), (50, 128), (45, 118), (54, 108), (50, 98), (39, 90), (42, 79), (52, 69), (61, 58), (54, 47), (48, 38), (48, 27), (48, 15), (50, 4), r=1.1, sway=1.2, ch="y", only=(FLOOR,))
    m.set_start(49, 128)
    m.exit = (50, 6)
    carve(m)
    m.clearings(((48, 27, 12.6), (50, 6, 6), (50, 135, 5.5), (17, 110, 5), (84, 96, 5), (17, 54, 5), (91, 13, 8), (92, 24, 5)))
    dice = m.rng.getstate()
    stands(m)
    m.rng.setstate(dice)
    m.fill_pockets()
    m.arrive(49, 130, HALLOWMERE)
    m.way(50, 135.4, HALLOWMERE, "the south road to Hallowmere", 86)
    m.way(50, 4, MARROWBY, "Marrowby", 86)
    m.arrive(49, 8, MARROWBY, 90)

    # --- the north end: the last of the lamps ----------------------------------------
    for x, y in ((47, 131.6), (53.2, 131.6), (46.4, 125.6), (47, 113), (52.6, 103.6)):
        m.lantern(x, y, 260)
    m.scenery("wicker", 54, 126.6, 1.15, 270, 16)
    m.scenery("wicker", 46, 128.4, .9, 280, 16)
    m.board(48.2, 124.4, "TITHEWOOD\nKeep to the lamps. Do not answer the bell.")
    m.oak(53.4, 98.6, 1.35, 1)                            # the crossroads
    for x, y, a in ((55, 95.4, 260), (46.6, 101.4, 290)):
        m.scenery("wicker", x, y, 1, a, 16)
    px, py, _ = m.pos(53.4, 98.6)
    m.scenery("hung", 51.7, 98.2, 1, 300)
    m.scenery("skulls", 53.4, 96.8, 1.2, 270, 20)
    m.lantern(47.4, 95.6, 260)
    gap_things(m)
    stand_things(m)
    m.board(49.4, 101.6, "West, the barrow. East, the mere.\nSouth, nothing that is yours.")

    # --- west: the barrow ----------------------------------------------------------------
    m.mouth(17, 109, BARROW, "the Bell Barrow", "bar_wall", "vil_block", "1 0.62 0.3")
    m.stones(17, 105.4, 5.4, 9, "wod_rock", 84)
    for x, y in ((14, 107), (20.4, 107)):
        m.scenery("candles", x, y, 1.1, None, 10)
    m.scenery("skulls", 11.6, 104, 1.4, 20, 20)
    for i in range(7):
        m.grave(12 + (i % 4) * 3, 101.6 + (i // 4) * 1.8)

    # --- the hanging grove --------------------------------------------------------------------
    m.oak(18, 85, 1.75, 2)
    for x, y, k in ((13.6, 87, 1.2), (23, 86.6, 1.1), (14, 80.6, 1.15)):
        m.oak(x, y, k, 1 + (k > 1.1))
    for x, y in ((16.4, 83.6), (20, 83.8), (21.6, 85.8), (14.6, 84.4)):
        m.scenery("hung", x, y, 1, None)
    m.light_at(18, 82.6, 90, 300, "0.55 1 0.5", 1)
    m.treasure(18, 88.6, 2, 90)

    # --- east: the mere, and what is under it ------------------------------------------------------
    m.cut_disc(WATER, 84, 88, 6.4, .5, (FLOOR, ALT, WATER))
    m.runs("*water_run_w", 0, 60, 77, 90)                    # the beck comes out of it, and goes off west
    m.cut_disc(ALT, 84, 88, 8.6, .4, (FLOOR,))
    m.trail((46, 82), (42, 80), (37, 79), r=.75, ch=WATER, sway=.3, rough=.2, only=(FLOOR, ALT, "y"))      # under the road, too
    for x, y in ((41, 76), (62, 80), (27, 66)):
        x, y = m.footbridge(x, y)
        m.view(x - 1, y - 3, x + 1, y + 3, 4, 26 if x < 50 else -26, 12, 0)      # up the water, or down it
    m.falls = []
    m.rect(SOLID, 77, 95, 4, 8); m.rect(SOLID, 88, 95, 9, 8); m.rect(SOLID, 77, 100, 20, 4)       # the head of the mere: rock, on three sides of the door
    m.tall_at += [(77, 95, 4, 9, 236), (88, 95, 5, 9, 290), (93, 95, 4, 9, 200), (81, 100, 7, 4, 250)]
    for x, k in ((79, 1), (90, 1)):
        for y in range(90, 95):
            for i in range(x - k, x + k + 1):
                if m.at(i, y) in (FLOOR, ALT, "y"):
                    m.g[y][i] = WATER
    m.mouth(84, 95, CHAPEL, "the Drowned Chapel", "gro_wall", "vil_castle", "0.4 0.95 0.85")
    for y in range(83, 96):                              # planks, most of them still there
        if m.at(84, y) == WATER and y % 5 != 2:
            m.g[y][84] = "k"
        if m.at(83, y) == WATER and y % 7 != 3:
            m.g[y][83] = "k"
    for x, y, h in ((80, 91, 74), (88, 91, 110), (80, 86, 40), (88, 86, 58), (80.4, 82.6, 26)):
        px, py, _ = m.pos(x, y)
        D.append(box(px - 14, py - 14, -20, px + 14, py + 14, h, "vil_castle"))
        m.use(int(round(x)), int(round(y)))
    m.scenery("statue", 77.4, 89.6, 1.7, 0, 22)
    m.scenery("statue", 91, 89.6, 1.7, 180, 22)
    m.light_at(84, 87, 70, 360, "0.35 0.9 0.8")
    for x, wide, top in ((78.4, 1.4, 214), (79.6, 1.3, 206), (89.4, 1.5, 268), (90.7, 1.5, 258)):
        m.fall(x, 95, wide, -10, top)
    m.light_at(79, 93, 110, 330, "0.5 0.95 0.9"); m.light_at(90, 93, 130, 370, "0.5 0.95 0.9")
    m.view(78, 84, 91, 94, 6, 0, 16, .25)                 # all of it at once
    m.view(48, 20, 48, 33, 8, 0, 8, .15)                  # the Fold: you see it before it sees you
    m.light_at(79, 84, 60, 240, "0.35 0.9 0.8", 1)
    m.lantern(74.6, 91.4, 240)

    # --- a camp: three marines got this far ---------------------------------------------------------
    m.tent(75, 71.4)
    m.tent(80, 71, torn=True)
    m.scenery("worklamp", 78, 72, 1, 260, 12)
    m.light_at(78, 70.6, 70, 330, "1 0.95 0.8")
    for x, y, a in ((76.4, 67.8, 40), (80, 67.4, 200)):
        m.scenery("fallen", x, y, 1, a)
    m.scenery("impaled", 73.6, 68, 1.05, 290, 12)
    m.scenery("drums", 81.4, 69.4, .9, None, 26)
    m.treasure(76.4, 73, 2, 80)

    # --- the middle: a ring that was here before the trees -----------------------------------------
    m.stones(52, 69, 5, 9, "wod_rock", 116)
    m.cut_disc("x", 52, 69, 2.2, .3, (FLOOR, "y"))
    m.scenery("idol", 52, 70, 2, 270, 34)
    m.scenery("sigil", 52, 68, 1.2, 0, z=1)
    m.light_at(52, 67.6, 90, 400, "0.55 1 0.6", 1)
    m.scenery("wicker", 47.4, 73.4, 1.2, 300, 16)
    m.scenery("wicker", 56.4, 73, 1.05, 245, 16)
    m.treasure(52, 72.4, 2, 80)

    # --- south-west: where they burned the charcoal --------------------------------------------------
    m.cut_disc("x", 17, 49, 8.2, .8, (FLOOR,))
    m.mouth(17, 53, PITS, "the Charcoal Pits", "pit_wall", "pit_wall", "1 0.42 0.14")
    for x, y, k in ((11, 50, 1), (22.6, 48, .85), (12.6, 44.6, .8), (20.8, 43.8, 1.1)):          # clamps, still smoking
        px, py, _ = m.pos(x, y)
        for q, (h, z) in enumerate(((74, 0), (56, 22), (34, 42))):
            D.append(prism([(px + h * k * math.cos(a * math.tau / 8), py + h * k * math.sin(a * math.tau / 8)) for a in range(8)], z * k, (z + 23) * k, "pit_wall2" if q == 1 else "pit_floor", scale=.7))
        m.ent("qdc_smoke", x, y, 66 * k)
        m.light_at(x, y - 1.6, 40, 230, "1 0.45 0.12", 1)
        m.use(int(x) - 1, int(y) - 1, 3, 3)
    m.scenery("charred", 15, 46, 1.1, 280, 16)
    m.scenery("charred", 24, 51, 1.1, 240, 16)
    m.house(28, 60, 5, 3, 1, "mar_shingle", "mar_board", lit=False)
    m.lantern(26, 59.4, 240)
    m.board(24.4, 55.6, "They told us burn nothing with a face.\nIt all has faces.")

    # --- the shepherd's hut, and the way round ----------------------------------------------------------
    m.house(20, 30, 5, 3, 1, "vil_thatch", "mar_board")
    m.scenery("bones", 24.6, 28.6, 1.1, None, 10)
    m.treasure(18.6, 28.4, 2, 100)
    for i in range(6):
        px, py, _ = m.pos(19 + i, 25.4)
        D += [box(px - 3, py - 3, 0, px + 3, py + 3, 34, "vil_beam"), box(px - 32, py - 2, 14, px + 32, py + 2, 19, "vil_beam"), box(px - 32, py - 2, 26, px + 32, py + 2, 31, "vil_beam")]
    m.board(25.4, 30, "It counts us at dusk.\nTonight it counted me twice.")

    # --- south-east: a chapel with the roof off, and a lodge -----------------------------------------------
    m.ruin(81, 47, 7, 4)
    m.scenery("altar", 84, 49, 1.2, 270, 26)
    m.scenery("downcross", 86.6, 49.4, 1.1, 270, 14)
    m.treasure(82.6, 48.6, 2, 90)
    m.house(79, 24, 6, 3, 1, "mar_shingle", "mar_board")
    m.scenery("skin", 77, 23.6, 1.1, 290, 12)
    m.scenery("skin", 86, 23.4, 1.1, 250, 12)
    m.treasure(82, 19, 2, 90)

    # --- the Fold ---------------------------------------------------------------------------------------------
    m.cut_disc("y", 48, 27, 6.6, .6, (FLOOR,))
    for i in range(34):                                   # hurdles all the way round, with a gap at each end
        a = i * math.tau / 34 + .09
        if abs(math.cos(a)) < .24:
            continue
        x, y = 48 + math.cos(a) * 9.4, 27 + math.sin(a) * 9.4
        px, py, _ = m.pos(x, y)
        D.append(box(px - 4, py - 4, 0, px + 4, py + 4, r.choice((50, 58, 66)), "vil_beam"))
        s = math.sin(a) ** 2 > .5
        for z in (12, 26, 40):
            D.append(box(px - (34 if s else 3), py - (3 if s else 34), z, px + (34 if s else 3), py + (3 if s else 34), z + 6, "vil_beam"))
        if i % 5 == 0:
            m.scenery("skulls", x, y, .7, None, z=0)
    for x, y in ((41.6, 32.6), (54.6, 32.6), (41, 22), (55, 22)):
        m.scenery("wicker", x, y, 1.4, 270, 18)
        m.light_at(x, y - 1, 60, 230, "1 0.5 0.2", 1)
    for x, y, w in ((44, 34.4, "gibbet"), (52, 34.4, "gibbet")):
        px, py, _ = m.pos(x, y)
        D.extend([box(px - 46, py - 5, 0, px - 36, py + 5, 196, "vil_beam"), box(px - 46, py - 4, 186, px + 10, py + 4, 195, "vil_beam")])
        m.scenery(w, x, y, 1, 270)
    for x, y in ((46.6, 99.4), (56.4, 71.6), (50.6, 40.6)):
        m.checkpoint(int(x), int(y))
    m.ent("qdc_lair", 48, 27, 26, height=520)
    m.light_at(48, 26, 130, 520, "0.55 0.8 0.75")
    for i, y in ((44, 14.6), (53.6, 11.8), (46.4, 7)):
        m.lantern(i, y, 250)
    m.board(45.6, 38.6, "THE FOLD")
    for x, y in ((62, 60), (39, 92), (72, 97), (36, 62), (56, 47), (20, 97), (86, 60), (44, 118), (28, 80), (80, 36)):      # where it lets itself be seen
        m.ent("qdc_omen", x, y, 26)

    # nothing worth having lies on the road
    for x, y, q in ((12, 122.6, 2), (90, 119.6, 2), (66, 85, 1), (31, 44.4, 2), (93, 33.4, 2), (9, 13.4, 2), (64, 29.4, 2), (6, 80.4, 1), (94, 72.4, 1), (30, 120.4, 1)):
        m.treasure(x, y, q, 70)
    for x, y, what, k in ((36, 101, "deadfall", 1), (68, 99, "deadfall", .9), (58, 61.4, "deadfall", 1), (86, 62, "deadfall", 1), (20, 40, "deadfall", .9), (70, 112.6, "deadfall", .9), (44, 88.6, "deadfall", .8)):
        m.scenery(what, x, y, k, r.choice((20, 70, 160, 200)), 0)
    for x, y, what in ((40, 104, "wicker"), (61, 102.6, "wicker"), (26, 102, "ribs"), (37, 88, "bones"), (32, 58.6, "wicker"), (88, 55, "tomb"), (79, 33, "wicker"), (24, 18, "wicker"), (70, 14, "bones"), (36, 11, "wicker"), (63, 66.6, "pile"), (48, 45, "wicker")):
        m.scenery(what, x, y, 1.05, r.choice((240, 270, 300)), 12)
    for x, y in ((38, 103.4), (72, 95.4), (35, 79.6), (45, 72.4), (63.4, 56), (52, 43), (33, 61), (88, 52), (30, 12.6), (72, 13.4), (58, 104), (12.6, 97)):
        if m.free(int(round(x)), int(round(y))):
            m.lantern(x, y, 210)
    for x, y, k in ((41, 92.6, 1.1), (60, 55, 1.2), (74, 98.6, 1.1), (27, 56, 1.1), (85.6, 77, 1), (50, 112, 1.1)):
        if m.free(int(round(x)), int(round(y))):
            m.oak(x, y, k, 1 + (k > 1.05))

    # --- who lives here ------------------------------------------------------------------------------------------
    m.pack(46, 116, 5, (LAMB, 3, 1))
    m.pack(53, 107, 4, (LAMB, 4, 1), (HUSK, 1, 1))
    m.pack(50, 95, 5, (LAMB, 4, 1), (HANGER, 1, 0))
    m.pack(33, 103, 5, (LAMB, 5, 1), (WOSE, 1, 0))
    m.pack(18, 102, 5, (HUSK, 5, 1), (HANGER, 1, 0))
    m.monsters(LAMB, (17, 103), qdc_elite=1)
    m.pack(12, 93, 4, (LAMB, 4, 1))
    m.pack(18, 83, 6, (HANGER, 6, 0), (HANGER, 3, 1))
    m.pack(33, 80, 4, (LAMB, 4, 1))
    m.pack(66, 100, 5, (LAMB, 5, 1), (HANGER, 1, 0))
    m.pack(84, 88, 7, (HANGER, 3, 0), (HUSK, 5, 1))
    m.monsters(WOSE, (80, 94), qdc_elite=1)
    m.pack(77, 68, 5, (MARINE, 4, 0), (LAMB, 2, 1))
    m.pack(66, 66, 3, (LAMB, 4, 1))
    m.pack(40, 86, 5, (WOSE, 1, 0), (LAMB, 4, 1))
    m.pack(52, 67, 6, (LAMB, 6, 1), (WOSE, 2, 0))
    m.monsters(TREANT, (48, 67), qdc_elite=1)
    m.pack(34, 60, 5, (LAMB, 5, 1), (HANGER, 2, 0))
    m.pack(17, 47, 7, (WOSE, 2, 0), (HUSK, 6, 1))
    m.monsters(HUSK, (18, 45), qdc_elite=1)
    m.pack(18, 37, 4, (LAMB, 4, 1))
    m.pack(22, 26, 4, (HANGER, 2, 0), (LAMB, 3, 1))
    m.pack(28, 13, 4, (LAMB, 4, 1), (TREANT, 1, 0))
    m.pack(60, 57, 5, (HANGER, 2, 0), (LAMB, 4, 1))
    m.pack(54, 46, 5, (WOSE, 2, 0), (LAMB, 4, 1))
    m.pack(87, 57, 4, (LAMB, 4, 1))
    m.pack(84, 44, 5, (HUSK, 5, 1), (HANGER, 2, 0))
    m.pack(78, 35, 4, (TREANT, 1, 0), (LAMB, 3, 1))
    m.pack(81, 20, 5, (WOSE, 2, 0), (LAMB, 4, 1))
    m.pack(68, 12, 4, (LAMB, 5, 1))
    for x, y in ((12, 121), (90, 118), (31, 43), (93, 32), (9, 14), (64, 28), (6, 79), (94, 71), (30, 119), (66, 84)):
        m.pack(x, y, 3, (r.choice((LAMB, HANGER)), 2, 0), (LAMB, 2, 1))
    furnish(m)
    m.lurkers(17, ((LAMB, 4, 1),), ((LAMB, 3, 1), (HANGER, 1, 0)), ((HUSK, 4, 1),), ((HANGER, 2, 0), (LAMB, 1, 1)), ((WOSE, 1, 0),))
    m.trunks()
    m.banks()
    m.thicket()
    m.finish()                                            # the falls
    return m


FARMER, MAID, MONK, GUARD, ELDER = 1, 2, 3, 4, 5
SEXTON, CHARCOALER, WIDOW, HEADMAN = 6, 7, 8, 9          # Marrowby's own (src/ssqc/marrow.qc)
ANGLER = 24                                              # at the end of the jetty


def palisade(m, x1, y1, x2, y2, gates, h=112):
    """Stakes, all of them sharpened on the side that faces the wood."""
    r, D = m.rng, m.detail
    ring = [(i, j) for i in range(x1, x2 + 1) for j in range(y1, y2 + 1) if (i in (x1, x2) or j in (y1, y2)) and (i, j) not in gates]
    for i, j in ring:
        m.g[j][i] = HOUSE
        px, py, _ = m.pos(i, j)
        flat = j in (y1, y2)
        for k in range(4):
            q = -24 + k * 16
            a, b = (px + q, py + r.uniform(-3, 3)) if flat else (px + r.uniform(-3, 3), py + q)
            t = h + r.uniform(-14, 16)
            w = r.uniform(6.6, 8.2)
            poly = [(a + w * math.cos(c * math.tau / 6), b + w * math.sin(c * math.tau / 6)) for c in range(6)]
            D.append(prism(poly, 0, t - 20, "mar_board" if r.random() < .7 else "vil_beam", scale=.6))
            D.append(prism([(a + (u - a) * .5, b + (v - b) * .5) for u, v in poly], t - 20, t, "vil_beam", scale=.6))
        a, b = (31, 6) if flat else (6, 31)
        for z in (30, 74):
            D.append(box(px - a, py - b - (5 if flat else 0), z, px + a, py + b - (5 if flat else 0), z + 8, "vil_beam"))
    for i, j in ring[::9]:
        m.world.append(box(*m.corner(i, j), 0, *m.corner(i + 1, j + 1), 10, "vil_beam"))


def keep_out(m, decks, slack=14, step=8):
    """Nobody walks into the water: something nobody sees stands on all of it. It begins a little
    way out, so that you can stand on the very edge of the shore, or of a deck (x1, y1, x2, y2).
    What is thrown, and the line of a fishing rod, pass through it."""
    n = TILE // step
    wet = set()
    for y in range(m.h):
        for x in range(m.w):
            if m.at(x, y) == WATER:
                wet |= {(x * n + i, y * n + j) for i in range(n) for j in range(n)}
    x0, y0, _ = m.pos(-.5, -.5)
    k = math.ceil(slack / step)
    near = [(i, j) for i in range(-k, k + 1) for j in range(-k, k + 1) if max(abs(i), abs(j)) * step - step < slack]
    dry = set()
    for x1, y1, x2, y2 in decks:
        dry |= {(i, j) for i in range(math.floor((x1 - x0) / step), math.ceil((x2 - x0) / step)) for j in range(math.floor((y1 - y0) / step), math.ceil((y2 - y0) / step))}
    wet -= dry
    left = {c for c in wet if all((c[0] + i, c[1] + j) in wet for i, j in near)}
    count = 0
    while left:
        i, j = min(left, key=lambda c: (c[1], c[0]))
        w = 1
        while (i + w, j) in left and w < 96:
            w += 1
        h = 1
        while h < 96 and all((q, j + h) in left for q in range(i, i + w)):
            h += 1
        left -= {(a, b) for a in range(i, i + w) for b in range(j, j + h)}
        m.world.append(box(x0 + i * step, y0 + j * step, -16, x0 + (i + w) * step, y0 + (j + h) * step, 300, "clip"))
        count += 1
    return count


def marrowby(stall):
    m = Wood("qdc_marrow", MARROWBY, "Marrowby", 84, 84, SHORE, 27)
    r, D, W = m.rng, m.detail, m.world
    pos = m.pos
    m.corner = lambda i, j: pos(i - .5, j - .5)[:2]

    # the ground: a clearing on the shore of something black
    m.cut_disc(FLOOR, 42, 44, 27, 1.6)
    m.cut_disc(FLOOR, 25, 46, 13, 1.4)
    m.cut_disc(FLOOR, 60, 46, 13, 1.4)
    m.trail((41, 81), (41, 74), (42, 66), r=2.6)
    m.trail((16, 46), (9, 47), (3, 48), r=2.2)
    for y in range(3, 31):                              # the mere, all along the south
        for x in range(3, 81):
            if y < 19 + 3.2 * math.sin(x * .17) + 2 * math.sin(x * .41 + 1):
                m.g[y][x] = WATER
            elif y < 24 and 10 < x < 74 and m.at(x, y) == SOLID:
                m.g[y][x] = ALT
    # streets
    m.cut_disc("y", 42, 45, 6.6, .4)
    m.trail((41, 80), (41, 70), (42, 60), (42, 45), (42, 24), r=1.6, sway=.5, ch="y")
    m.trail((3, 48), (16, 46), (28, 47), (42, 46), (56, 47), (66, 46), r=1.3, sway=.6, ch="y")
    m.trail((30, 47), (29, 35), (42, 31), (55, 35), (55, 47), r=1.1, sway=.8, ch="y")
    gates = {(i, 66) for i in range(39, 45)} | {(17, j) for j in range(44, 50)}
    # inside the stakes it's all open ground
    for y in range(27, 66):
        for x in range(18, 67):
            if m.at(x, y) == SOLID:
                m.g[y][x] = FLOOR
    palisade(m, 17, 26, 67, 66, gates | {(i, 26) for i in range(18, 67)} | {(17, 26), (67, 26)})
    m.set_start(41, 72)
    m.exit = (41, 78)
    m.fill_pockets()
    m.way(41, 80, WOODS, "the Tithewood", 86)
    m.arrive(41, 76, WOODS)
    m.way(4, 48, HALLOWMERE, "Hallowmere, by the carter's road", 86)
    m.arrive(8, 47, HALLOWMERE, 0)
    m.board(38.4, 70, "MARROWBY\nAll are counted.")
    m.board(13, 50.4, "Hallowmere, two days.\nThe carter goes by daylight or not at all.")

    # the gates: two leaves standing open, and something hung over each
    for x in (38.4, 44.6):
        px, py, _ = pos(x, 66)
        D += [box(px - 12, py - 12, 0, px + 12, py + 12, 172, "vil_beam"), box(px - 15, py - 15, 172, px + 15, py + 15, 180, "mar_plank")]
        m.lantern(x + (.9 if x < 41 else -.9), 64.6, 260)
    a, b, _ = pos(38.4, 66)
    D.append(box(a, b - 7, 150, a + 6.2 * TILE, b + 7, 166, "vil_beam"))
    for x in (40, 41.5, 43):
        m.scenery("skulls", x, 65.8, .8, 270, z=166)
    m.scenery("hung", 36.6, 67.6, 1, 270)
    for y in (43.4, 49.8):
        px, py, _ = pos(17, y)
        D += [box(px - 12, py - 12, 0, px + 12, py + 12, 160, "vil_beam")]
    m.lantern(18.6, 43, 240)

    # the square: a bell frame with no bell in it, and a stone with everyone's name on it
    px, py, _ = pos(42, 45.4)
    for s in (-1, 1):
        D.append(box(px + s * 54 - 7, py - 7, 0, px + s * 54 + 7, py + 7, 150, "vil_beam"))
        D.append(box(px + s * 54 - 7, py - 34, 0, px + s * 54 + 7, py + 34, 10, "vil_beam"))
    D += [box(px - 76, py - 8, 150, px + 76, py + 8, 166, "vil_beam"), roof(px - 84, py - 34, px + 84, py + 34, 166, 34, "mar_shingle", "vil_beam"),
          box(px - 3, py - 3, 112, px + 3, py + 3, 150, "qdc_metal"), box(px - 40, py - 40, 0, px + 40, py + 40, 9, "vil_castle")]
    m.board(44.6, 43, "The bell went into the wood.\nIt rings there still.")
    m.use(40, 44, 5, 3)
    m.scenery("obelisk", 37, 48.6, 1.5, 270, 16)
    m.light_at(42, 42.6, 100, 340, "1 0.72 0.4")
    for x, y in ((36.6, 41), (47.6, 41), (36.6, 50.6), (47.8, 50.4), (42, 57), (30, 49), (54.6, 49), (30.6, 38), (53.6, 38), (42, 34)):
        m.lantern(x, y, 280)

    # houses: weathered boards, wooden shingles, everything leaning on everything else
    H = (("mar_shingle", "mar_board"), ("vil_thatch", "mar_board"), ("mar_shingle", "mar_plank"), ("vil_roof2", "mar_board"))
    for i, (x, y, w, d, f) in enumerate(((21, 55, 5, 4, 1), (28, 57, 6, 4, 2), (48, 57, 6, 4, 2), (57, 55, 5, 4, 1), (60, 48.0, 5, 4, 1), (20, 50, 5, 3, 1),
                                         (20, 38, 5, 4, 2), (58, 38, 6, 4, 2), (22, 31, 5, 3, 1), (58, 31, 5, 3, 1), (36, 60, 3, 3, 1), (32, 40.0, 4, 3, 1), (49, 40.0, 4, 3, 1))):
        m.house(int(x), int(y), w, d, f, *H[i % 4], lit=i not in (3, 8), sign="vil_banner" if i in (1, 2) else None, who=100 + i, room=common)
    # the counting house, by the water: every year a name goes in the book
    m.house(37, 31, 8, 4, 2, "mar_shingle", "mar_plank", sign="vil_banner", who=113, room=counting)
    m.scenery("candles", 38.4, 30, 1.1, None, 8)
    m.scenery("candles", 44.6, 30, 1.1, None, 8)

    # the market
    stall(m, 35, 53.4, 4, "vil_banner", "1 0.75 0.4")
    stall(m, 48.4, 53.4, 5, "vil_roof2", "0.6 0.75 1")
    stall(m, 52, 44.6, 6, "vil_banner", "0.55 0.95 0.85")
    for x, y, w in ((33, 52.6, "drums"), (50.6, 53.4, "tomb"), (50.8, 52, "skulls"), (54, 43.8, "bones"), (32.6, 54, "skin")):
        m.scenery(w, x, y, 1, 270 if w in ("skin", "tomb") else None, 12)
    for x, y, k in ((24, 47.8, 0), (25, 47.9, 0), (36, 37.6, 1), (56, 51, 0), (57, 51.2, 1), (27.6, 53.6, 1), (62, 43.6, 0), (47, 60, 0), (34, 58.8, 1)):
        m.ent("qdc_breakable", x, y, 0, qdc_kind=k)
        m.use(int(x), int(y))

    # drying racks, and what's drying on them
    for x, y in ((24, 27.6), (28, 27.4), (54, 27.6), (62, 27.6)):
        px, py, _ = pos(x, y)
        for s in (-1, 1):
            D.append(box(px + s * 50 - 3, py - 3, 0, px + s * 50 + 3, py + 3, 74, "vil_beam"))
        D.append(box(px - 58, py - 3, 66, px + 58, py + 3, 71, "vil_beam"))
        for i in range(7):
            D.append(box(px - 46 + i * 15, py - 1, 66 - r.uniform(20, 40), px - 40 + i * 15, py + 1, 66, "mar_plank", scale=.4))
        m.use(int(x) - 1, int(y), 3, 1)
    # the jetty, and one boat that came back
    for y in range(6, 23):
        for x in (41, 42, 43):
            if m.at(x, y) == WATER and not (y in (9, 13) and x != 42):
                m.g[y][x] = "k"
    for y in (7, 11, 15, 19):
        for x in (40.4, 43.6):
            px, py, _ = pos(x, y)
            D.append(box(px - 6, py - 6, -24, px + 6, py + 6, 26, "vil_beam"))
    m.lantern(40.4, 6.6, 300, "0.5 0.95 0.9")
    m.folk(ANGLER, 41.6, 6.0, 0)                           # at the very end of it, with a rod to lend (src/ssqc/fishing.qc)
    m.ents.append(("qdc_scenery", (*pos(41.0, 6.5)[:2], m.height(42, 7)), dict(netname="bucket", height=1, angle=200)))
    m.light_at(42, 5.4, 70, 110, "1 0.75 0.4")
    px, py, _ = pos(46.6, 14)
    D += [prism([(px - 20, py - 60), (px + 20, py - 60), (px + 26, py), (px + 14, py + 54), (px, py + 70), (px - 14, py + 54), (px - 26, py)], -14, -2, "mar_plank"),
          box(px - 24, py - 60, -2, px - 18, py + 40, 10, "vil_beam"), box(px + 18, py - 60, -2, px + 24, py + 40, 10, "vil_beam"), box(px - 20, py - 60, -2, px + 20, py - 54, 12, "vil_beam")]
    m.light_at(46.6, 13, 50, 220, "0.4 0.9 0.8")
    m.scenery("fallen", 46.6, 14, .9, 80, z=-2)
    m.scenery("monolith", 30, 11, 2, 270, z=-16)
    m.scenery("monolith", 57, 9, 2.4, 270, z=-16)
    m.light_at(30, 9.6, 60, 260, "0.35 0.8 0.75", 1)

    shack(m, 24, 15)                                       # Joss's. He used to stand about by the west gate

    # by the north gate: the place where they leave it
    m.stones(28, 71, 3, 6, "vil_block", 60)
    m.cut_disc(FLOOR, 28, 71, 4.2, .4)
    m.trail((28, 71), (35, 71), (40, 71), r=1.1)
    m.scenery("stocks", 28, 72, 1.1, 270, 14)
    m.scenery("wicker", 25.4, 73, 1.2, 300, 16)
    m.scenery("wicker", 30.8, 73, 1.1, 240, 16)
    m.scenery("candles", 26.6, 69.6, 1, None, 8)
    m.light_at(28, 70, 70, 260, "1 0.55 0.25", 1)
    m.board(31.4, 69.4, "Leave it before dusk.\nDo not speak to it. Do not tell it your name.")
    # and those there was nothing left of
    for i in range(12):
        m.grave(62 + (i % 3) * 1.6, 57 + (i // 3) * 1.7)
    m.oak(64, 64, 1.3, 1)
    m.scenery("wicker", 62, 52.6, 1, 260, 16)
    m.oak(12, 41, 1.4, 2)
    m.scenery("hung", 13.4, 39.6, 1, 290)

    for kind, x, y, roam in ((HEADMAN, 42, 41.4, 0), (SEXTON, 61.4, 56.4, 90), (WIDOW, 41.6, 24.4, 90), (GUARD, 38, 63.6, 0), (GUARD, 45.4, 63.6, 0), (GUARD, 19.4, 47, 0),
                             (FARMER, 33, 46, 220), (FARMER, 56, 45, 220), (MAID, 47, 47, 200), (MAID, 29, 36, 200), (MONK, 37.6, 46.4, 160), (FARMER, 26, 29, 140), (MAID, 56, 30, 160), (FARMER, 53, 55, 160), (MAID, 32, 55.4, 160)):
        m.folk(kind, x, y, roam)
    m.banks()
    m.thicket(.45, .18)
    # The mere is off limits: only the jetty, and Joss's landing, steps and gangway
    ox, oy, _ = pos(24, 15)
    keep_out(m, [(ox + a, oy + b, ox + c, oy + d) for a, b, c, d in ((-150, -196, 262, -128), (32, -130, 94, 2), (204, -130, 260, 28), (-236, -4, 118, 114))])
    return m
