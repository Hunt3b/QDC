"""qdc_fell.map: the high ground north of the graves (src/ssqc/fell.qc has the
rest of it, if you must; it is better walked into).

Laid out south to north: where you come up, a crossroads, the lawn with the
blocks on it, and a gate. West of that is what the strangers built, east of it
is a house. Open ground, unlike the wood: you can see what is coming.
"""
import math

from qmap import ALT, FLOOR, HOUSE, SOLID, TILE, WATER, Level, box, prism, roof
from town import GROUND, HUSK, MARINE
from wood import HALLOWMERE, HANGER, Wood

HOOD = 25
FELL, POST, MEWS = 11, 12, 13
KESH, PERRIN = 10, 11              # src/ssqc/fell.qc

MOOR = dict(
    floor="fel_heath", floor2="fel_grass", metal="fel_peat", side="fel_bank", wall="fel_bank", wall2="fel_rock", trim="fel_rock", pillar="fel_rock", door="vil_door", cracked="fel_rock",
    crate=[("tec_crate", "tec_cratet"), ("crate_a", "crate_c")], hazard="*marsh_run_w", water="*vil_marsh", torch_color="1 0.6 0.25", torch=300, dress=False, sky="skyqdc", ceil=640,
    ambient=165, ambient_color="0.72 0.7 0.72", light_step=9, raised="fel_rock", minlight=16, patch=0.42, ground=True, wall_mix=0.4,
    grown=True, bank=(44, 58, 72, 50, 84, 64), bank_top="fel_grass",
    tiles={**GROUND, "y": "fel_peat", "x": "wod_ash", "k": "mar_plank", "g": "fel_grass"},
    world=dict(_sunlight=235, _sun_mangle="-125 -34 0", _sunlight_color="1 0.82 0.62", _sunlight2=190, _sunlight2_color="0.56 0.58 0.68"))


class Moor(Wood):
    def thicket(self):
        """Not much grows. What does leans the way the wind goes."""
        r, n = self.rng, 0
        near = lambda x, y: any(not self.solid(i, j) for i in range(max(0, x - 1), min(self.w, x + 2)) for j in range(max(0, y - 1), min(self.h, y + 2)))
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                c, z = self.at(x, y), 0
                if c == SOLID:
                    if not near(x, y):
                        continue
                    z = self.bank_z(x, y) - 3
                    kind = "bracken" if r.random() < .5 else (r.choice(("pine3", "tree1", "tree2")) if r.random() < .07 else None)
                elif c in (FLOOR, ALT) and (x, y) not in self.used_tiles:
                    kind = "bracken" if r.random() < .13 else None
                else:
                    continue
                if not kind:
                    continue
                px, py, _ = self.pos(x + r.uniform(-.4, .4), y + r.uniform(-.4, .4))
                self.ents.append(("qdc_scenery", (px, py, z), dict(netname=kind, height=round(r.uniform(.7, 1.4) if kind == "bracken" else r.uniform(.4, .62), 2), angle=r.randrange(360))))
                n += 1
        print(f"  {self.name}: {n} growing")

    def tors(self, tries=9000, apart=4.6):
        """Rocks to get behind."""
        r, put, n = self.rng, [], 0
        for _ in range(tries):
            x, y = r.uniform(5, self.w - 6), r.uniform(5, self.h - 6)
            i, j = int(round(x)), int(round(y))
            if (i, j) in self.used_tiles or self.at(i, j) not in (FLOOR, ALT) or any(math.hypot(x - p, y - q) < apart * (.7 + self.noise(i, j, 9)) for p, q in put):
                continue
            if any(self.at(i + a, j + b) in (SOLID, HOUSE) for a in (-1, 0, 1) for b in (-1, 0, 1)) or not self.free(i - 1, j - 1, 3, 3):
                continue
            put.append((x, y)); n += 1
            if r.random() < .8:
                self.boulder(x, y, r.uniform(22, 50))
            else:
                self.tall(r.choice(("tree1", "tree2")), x, y, r.uniform(.42, .62), 9)
        print(f"  {self.name}: {n} things to get behind")

    def boulder(self, x, y, size):
        px, py, _ = self.pos(x, y)
        r = self.rng
        turn, ring = r.uniform(0, 1), []
        for a in range(7):
            k = size * r.uniform(.8, 1.12)
            ring.append((round(px + k * math.cos(turn + a * math.tau / 7)), round(py + k * .8 * math.sin(turn + a * math.tau / 7))))
        z = -4
        for lay in range(r.choice((2, 3, 3))):               # weathered into cakes, one on top of the other
            h = round(size * r.uniform(.4, .62))
            self.detail.append(prism(ring, z, z + h, "fel_rock", top="fel_rock", scale=.7))
            z += h
            ring = [(round(px + (i - px) * .82 + r.uniform(-3, 3)), round(py + (j - py) * .82 + r.uniform(-3, 3))) for i, j in ring]
            if z > 78 or len(set(ring)) < 7:
                break
            ring = hull(ring)
        self.use(int(round(x)), int(round(y)))

    def gibbet(self, x, y, what="gibbet"):
        px, py, _ = self.pos(x, y)
        self.detail.extend([box(px - 46, py - 5, 0, px - 36, py + 5, 196, "vil_beam"), box(px - 46, py - 4, 186, px + 10, py + 4, 195, "vil_beam"), box(px - 54, py - 12, 0, px - 28, py + 12, 8, "fel_rock")])
        self.scenery(what, x, y, 1, 270)
        self.use(int(round(x)) - 1, int(round(y)), 2, 1)

    def hide(self, x, y):
        """Three walls of turf and a slot to look out of. Somebody sat in here for days."""
        px, py, _ = self.pos(x, y)
        W = self.world
        W += [box(px - 92, py + 62, 0, px + 92, py + 84, 70, "fel_bank", top="fel_grass"), box(px - 92, py - 60, 0, px - 72, py + 62, 62, "fel_bank", top="fel_grass"), box(px + 72, py - 60, 0, px + 92, py + 62, 54, "fel_bank", top="fel_grass"),
              box(px - 92, py - 82, 0, px - 30, py - 60, 40, "fel_bank", top="fel_grass")]
        self.detail += [box(px - 100, py + 8, 66, px + 100, py + 92, 74, "mar_plank"), box(px - 40, py + 20, 0, px + 24, py + 40, 16, "mar_plank")]
        for i in range(-1, 2):
            self.use(int(round(x)) + i, int(round(y)) + 1)
        self.use(int(round(x)) - 1, int(round(y)) - 1)

    def doorway(self, x, y, to, title, light):
        self.ents.append(("light", (self.pos(x, y)[0], self.pos(x, y)[1] + 4, 64), dict(light=380, _color=light, style=1)))
        self.way(x, y + .2, to, title, 60)
        self.arrive(x - .5, y - 2, to)
        self.use(x - 2, y - 2, 5, 3)


def downs():
    """The moor, with what the water has cut out of it (tools/clints.py)."""
    from clints import Gorge

    class Downs(Gorge):
        thicket, tors, boulder = Moor.thicket, Moor.tors, Moor.boulder
        SWAP = {"clt_rock": "fel_rock", "clt_turf": "fel_grass", "clt_path": "fel_peat"}
        FALLS = "water_fall", "*marsh_run_s"
    return Downs


def hull(p):
    """Keeps a ring of points convex after it has been jostled."""
    p = sorted(set(p))
    def half(q):
        o = []
        for a in q:
            while len(o) > 1 and (o[-1][0] - o[-2][0]) * (a[1] - o[-2][1]) - (o[-1][1] - o[-2][1]) * (a[0] - o[-2][0]) <= 0:
                o.pop()
            o.append(a)
        return o[:-1]
    return half(p) + half(p[::-1])


def post(m, x, y):
    """A listening post: a slab let into the hill, and a door in it. (x, y) is the tile in front."""
    m.rect(HOUSE, x - 4, y + 1, 9, 5)
    a, b, _ = m.pos(x - 4.5, y + .5)
    c, D, W = a + 288, m.detail, m.world
    W += [box(a, b + 20, 0, a + 576, b + 320, 104, "pst_wall2"), box(a + 40, b + 40, 104, a + 536, b + 300, 140, "pst_trim")]
    D += [box(c - 50, b + 6, 0, c + 50, b + 21, 100, "qdc_black"), box(c - 82, b - 10, 0, c - 50, b + 22, 124, "pst_trim"), box(c + 50, b - 10, 0, c + 82, b + 22, 124, "pst_trim"), box(c - 82, b - 10, 100, c + 82, b + 22, 124, "pst_trim"),
          box(c - 60, b - 30, 0, c + 60, b - 6, 4, "pst_floor2"), box(c - 40, b + 2, 60, c + 34, b + 10, 98, "pst_trim"),          # the shutter stuck halfway
          box(a + 60, b + 14, 40, a + 150, b + 22, 76, "tec_comp", scale=.6), box(a + 420, b + 14, 40, a + 510, b + 22, 76, "tec_comp", scale=.6)]
    for q in (a + 26, a + 550):
        D.append(box(q - 9, b + 8, 0, q + 9, b + 24, 118, "pst_trim"))
    for i in range(6):                                              # a radio mast on the roof, held up by hope
        D.append(box(a + 470 - i, b + 170, 140 + i * 34, a + 478 - i, b + 178, 174 + i * 34, "qdc_metal"))
        D.append(box(a + 458 - i, b + 172, 168 + i * 34, a + 490 - i, b + 176, 171 + i * 34, "qdc_metal"))


def manor(m, x, y):
    """A gentleman's house, with the front still on. (x, y) is the tile in front of the door."""
    m.rect(HOUSE, x - 7, y + 1, 15, 7)
    a, b, _ = m.pos(x - 7.5, y + .5)
    c, D, W, r = a + 480, m.detail, m.world, m.rng
    W += [box(a + 8, b + 40, 0, a + 330, b + 420, 176, "mew_wall2"), box(a + 630, b + 40, 0, a + 952, b + 420, 150, "mew_wall2"), box(a + 330, b + 16, 0, a + 630, b + 420, 214, "mew_wall2")]
    D += [box(a, b + 32, 0, a + 338, b + 44, 16, "vil_block"), box(a + 622, b + 32, 0, a + 960, b + 44, 16, "vil_block"), box(a, b + 30, 168, a + 338, b + 428, 180, "vil_block"),
          roof(a + 322, b + 8, a + 638, b + 428, 214, 96, "vil_roof2", "mew_wall2"), roof(a - 4, b + 28, a + 336, b + 428, 180, 80, "vil_roof2", "mew_wall2")]
    for i, h in enumerate((34, 12, 52, 22, 8, 40, 16)):              # the east wing has no roof
        D.append(box(a + 634 + i * 46, b + 40, 150, a + 634 + i * 46 + 46, b + 64, 150 + h, "mew_wall2"))
    for q in (60, 160, 260, 690, 790, 890):                           # windows, boarded from the outside
        D.append(box(a + q - 26, b + 34, 54, a + q + 26, b + 42, 132, "qdc_black"))
        D += [box(a + q - 32, b + 28, 48, a + q + 32, b + 42, 54, "vil_block"), box(a + q - 32, b + 28, 132, a + q + 32, b + 42, 140, "vil_block")]
        for k in range(3):
            z = 62 + k * 23
            D.append(box(a + q - 34, b + 28 - k, z, a + q + 34, b + 34 - k, z + 11, "mar_plank"))
    D += [box(c - 46, b + 2, 0, c + 46, b + 17, 108, "qdc_black"), box(c - 70, b - 12, 0, c - 46, b + 18, 128, "vil_castle"), box(c + 46, b - 12, 0, c + 70, b + 18, 128, "vil_castle"), box(c - 84, b - 18, 128, c + 84, b + 18, 146, "vil_block"),
          box(c - 78, b - 40, 0, c + 78, b - 12, 7, "vil_block"), box(c - 60, b + 10, 152, c + 60, b + 17, 200, "qdc_black")]
    for s in (-1, 1):                                                 # a stone bird on either side of the step
        px = (c + s * 104, b - 24)
        qx, qy, _ = m.pos(0, 0)
        m.scenery("stonehawk", (px[0] - qx) / TILE, (px[1] - qy) / TILE, 1, 270, 14)


def fell():
    from wider import carve, furnish, more
    m = downs()("qdc_fell", FELL, "The Weathering", 104 + more("qdc_fell"), 124, MOOR, 43)
    r, D, W = m.rng, m.detail, m.world

    # --- where you can walk --------------------------------------------------------------
    m.trail((52, 6), (52, 16), (49, 28), (52, 40), (52, 54), (51, 68), (52, 80), r=2.3, sway=1.3)
    m.trail((49, 29), (36, 32), (26, 37), (20, 46), r=2.0)                       # west: the strangers'
    m.trail((52, 40), (64, 42), (74, 44), (81, 52), r=2.0)                       # east: the house
    m.trail((20, 46), (22, 58), (32, 66), (44, 70), r=1.7)
    m.trail((81, 50), (80, 64), (70, 72), (58, 72), r=1.7)
    for p in (((52, 16), (66, 16), (82, 17)), ((36, 32), (28, 22), (16, 16)), ((22, 58), (12, 68), (10, 82)), ((80, 64), (90, 74), (91, 84)), ((32, 66), (28, 80), (24, 94)), ((70, 72), (76, 86), (82, 100)), ((74, 44), (84, 36), (94, 32))):
        m.trail(*p, r=1.4, sway=2)
    for x, y, k in ((52, 9, 5.4), (49, 28, 5), (21, 45, 9), (81, 50, 9.6), (52, 62, 9.4), (82, 17, 4.6), (16, 16, 4), (10, 82, 4.8), (91, 84, 4.8), (24, 94, 3.6), (82, 100, 3.6), (94, 32, 3.2), (52, 82, 4.4)):
        m.cut_disc(FLOOR, x, y, k, .7)
    m.cut_disc(FLOOR, 52, 104, 13.4, .5)                                         # past the gate
    m.trail((52, 6), (52, 16), (49, 28), (52, 40), (52, 54), (51, 68), (52, 82), r=1.0, sway=1.3, ch="y", only=(FLOOR,))
    m.trail((49, 29), (36, 32), (26, 37), (20, 46), r=.8, ch="y", only=(FLOOR,))
    m.trail((52, 40), (64, 42), (74, 44), (81, 52), r=.8, ch="y", only=(FLOOR,))
    for yy in range(84, 94):
        for xx in range(49, 56):
            m.g[yy][xx] = "y" if xx in (52, 53) else SOLID
    m.set_start(51, 8)
    m.exit = (52, 5)
    carve(m)
    m.clearings(((52, 104, 17.5), (52, 89, 6.5), (21, 56, 6), (81, 63, 9)), thick=.2, size=12)
    for yy in range(84, 94):                                                    # (nothing opens it again)
        for xx in range(47, 59):
            if xx not in (52, 53) and yy < 91:
                m.g[yy][xx] = SOLID
    m.trail((37, 52), (42, 48), (40, 58), (34, 76), r=1.6, ch=WATER, sway=2, rough=.6, only=(FLOOR, ALT))                 # bog
    m.trail((66, 26), (72, 30), (68, 58), r=1.3, ch=WATER, sway=2.4, rough=.6, only=(FLOOR, ALT))
    # --- what the rain has cut -------------------------------------------------------------
    m.falls = []
    one, two = m.gorge(22, 2, .7, .9, 0, 103), m.gorge(74, 4, 1, 2.6, 0, 106)
    m.arch(50, one, "vil_castle", "vil_block", "vil_block"); m.logs(28, one); m.logs(82, one)
    m.ropes(51, two); m.logs(24, two); m.logs(88, two)
    pools = []
    for x, g, k in ((61, one, 1), (40, one, 1), (64, two, 2), (38, two, 1), (76, two, 1)):
        y = g[1][x]
        for j in range(y, y + 5):
            for i in range(x - k, x + k + 1):
                if m.at(i, j) in (FLOOR, ALT, SOLID):
                    m.g[j][i] = WATER
        m.runs("*marsh_run_s", x - k, y, x + k, y + 4)
        pools.append((x, y, 2 * k))
    m.fill_pockets()
    for p in pools:
        m.fall(*p)
    m.shine("0.8 0.78 0.72", 560)
    m.view(50, 20, 52, 25, 5, -34, 14, .15)                 # over the gentleman's bridge
    m.view(28, 20, 29, 25, 4, -36, 14, .1)
    m.view(82, 20, 83, 25, 4, 36, 14, .1)
    m.view(51, 71, 52, 78, 5, -40, 16, .15)                 # over the ropes, to the big fall
    m.view(24, 71, 25, 78, 5, -38, 14, .15)
    m.view(88, 71, 89, 78, 5, 38, 14, .15)
    m.view(47, 99, 57, 109, 6, 0, 10, .15)                  # his lawn
    for x in (48.4, 54):                                    # somebody's idea of a welcome
        m.scenery("stonehawk", x, one[0][51] - 1.6, 1.1, 270, 14)
    m.arrive(51, 8, HALLOWMERE, 90)
    m.way(52, 4.4, HALLOWMERE, "the graves, and Hallowmere", 80)

    # --- where you come up ------------------------------------------------------------------
    m.gibbet(47.6, 13.4)
    m.gibbet(57.2, 12.4, "hung")
    m.gibbet(58.6, 16)
    m.lantern(49, 9.6, 240)
    m.lantern(55.4, 9.6, 240)
    m.board(48.4, 17, "THE WEATHERING\nWear a hat. Do not look up.")
    m.checkpoint(54, 15)

    # --- the crossroads ---------------------------------------------------------------------------
    m.stones(49, 30, 4.6, 7, "fel_rock", 104)
    m.scenery("perch", 49, 31.6, 1.3, 40, 16)
    m.scenery("skulls", 46.4, 27.2, 1.1, 280, 14)
    m.board(52.6, 33.4, "West: the men who came to look for him.\nEast: his house.\nNorth: he will come to you.")
    m.light_at(49, 29, 90, 320, "1 0.75 0.5")

    # --- west: the strangers. They'd dug in -----------------------------------------------------------
    post(m, 20, 52)
    m.doorway(20, 52, POST, "Listening Post 4", "0.6 1 0.6")
    for x, y, k, a in ((13.6, 48, 1.3, 40), (28, 47.4, 1.1, 120)):
        m.scenery("dish", x, y, k, a, 18)
        m.light_at(x, y - 1, 120, 200, "1 0.3 0.2", 1)
    m.tent(15, 41.4)
    m.tent(26, 41, torn=True)
    m.scenery("worklamp", 22.6, 43.4, 1, 250, 12)
    m.light_at(22, 42.6, 70, 360, "1 0.95 0.8")
    for x, y, a in ((18, 37.4, 40), (25, 37.6, 200), (29.4, 42.6, 120), (13, 44.6, 300)):
        m.scenery("fallen", x, y, 1, a)
    m.scenery("console", 17, 45.6, 1, 250, 16)
    m.scenery("drums", 26.4, 49.4, 1, None, 24)
    m.crate((13, 39), (14, 39), (28, 39))
    m.barrel((29, 45), (12, 46))
    m.folk(KESH, 23, 48.4, 0)
    m.board(18, 47.6, "Forty-one names on a slate. Thirty-eight are crossed out.")
    m.treasure(13, 42.4, 2, 90)
    m.checkpoint(25, 46)
    for x in range(-3, 4):                                      # sandbags, facing the wrong way: up
        px, py, _ = m.pos(20 + x * 1.7, 36.4)
        if x:
            W.append(box(px - 40, py - 12, 0, px + 40, py + 12, 24 + 8 * (x % 2), "fel_bank", scale=.6))
            m.use(int(round(20 + x * 1.7)), 36)

    # --- east: a house, and what it was built for ---------------------------------------------------------
    manor(m, 81, 58)
    m.doorway(81, 58, MEWS, "the Mews", "1 0.72 0.4")
    for i, (x, y) in enumerate(((75, 53), (87, 53), (75, 48.4), (87, 48.4), (76, 44), (86, 44))):
        m.scenery("mewsbow" if i < 4 else "perch", x, y, 1.15, 270 if i < 4 else None, 16)
    for x, y in ((77, 55.4), (85, 55.4), (78, 46), (84, 46)):
        m.lantern(x, y, 250)
    m.scenery("impaled", 89.6, 50.6, 1, 200, 12)
    m.scenery("pile", 73, 50.6, 1, None, 16)
    m.folk(PERRIN, 83, 50.6, 90)
    m.board(78.6, 42.4, "MEWS\nWipe your feet. Speak low.\nDo not feed them. They have been fed.")
    m.treasure(89.4, 46.4, 2, 90)
    m.checkpoint(81, 45)

    # --- the lawn: where they are put out to look at the sky ---------------------------------------------------
    m.cut_disc("g", 52, 62, 8.4, .6, (FLOOR, ALT))
    for i in range(9):
        a = i * math.tau / 9 + .35
        x, y = 52 + 6.6 * math.cos(a), 62 + 6.2 * math.sin(a)
        if m.free(int(round(x)), int(round(y))):
            m.scenery("mewsbow" if i in (1, 4, 7) else "perch", x, y, 1.2, r.randrange(360), 16)
    m.scenery("perch", 52, 64, 2.2, 20, 28)
    m.scenery("pile", 54.8, 62, 1.2, None, 18)
    m.light_at(52, 62, 110, 420, "0.95 0.8 0.65")
    m.treasure(49.4, 64.6, 3, 110)

    # --- three that have been here longer --------------------------------------------------------------------------
    for n, x, y in ((1, 82, 18), (2, 10, 83), (3, 91, 85)):
        m.ent("qdc_hawkbell", x, y, 0, count=n)
        W.append(box(*[v for v in (m.pos(x, y)[0] - 12, m.pos(x, y)[1] - 12)], 0, m.pos(x, y)[0] + 12, m.pos(x, y)[1] + 12, 70, "clip"))
        m.use(x - 1, y - 1, 3, 3)
        m.stones(x, y, 3.2, 5, "fel_rock", 60)
        m.light_at(x, y - 1, 60, 220, "0.7 0.8 1")

    # --- the gate, and the other side of it ----------------------------------------------------------------------------
    for s in (-1, 1):
        px, py, _ = m.pos(52.5 + s * 1.36, 87)
        W.append(box(px - 22, py - 24, 0, px + 22, py + 24, 150, "vil_castle"))
        D.append(box(px - 28, py - 30, 150, px + 28, py + 30, 162, "vil_block"))
        m.ents.append(("qdc_scenery", (px, py, 160), dict(netname="stonehawk", height=1.1, angle=270)))
    m.ent("qdc_fellgate", 52.5, 87, 0, count=1)
    m.lantern(50, 81, 260)
    m.lantern(55, 81, 260)
    m.scenery("hung", 48.8, 79.6, 1, 300)
    m.board(55.6, 82, "THE WEATHERING LAWN\nThe gentleman is at home to those\nwho have seen both his houses.")
    m.checkpoint(49, 82)
    m.cut_disc("g", 52, 104, 9.4, .5, (FLOOR, ALT))
    for i in range(10):
        a = i * math.tau / 10 + .1
        if math.sin(a) > -.86:
            x, y = 52 + 11 * math.cos(a), 104 + 11 * math.sin(a)
            m.scenery(("mewsbow", "perch")[i % 2], x, y, 1.3, 180 + math.degrees(a), 18)
            m.light_at(x * .92 + 52 * .08, y * .92 + 104 * .08, 70, 180, "1 0.7 0.4", 1)
    for x, y in ((46, 100), (58.4, 100.6), (46.4, 108.6), (58, 108.4)):          # something to stand behind
        px, py, _ = m.pos(x, y)
        ring = [(round(px + 34 * math.cos(i * math.tau / 7 + x)), round(py + 34 * math.sin(i * math.tau / 7 + x))) for i in range(7)]
        W.append(prism(ring, 0, 84, "fel_rock"))
        W.append(prism([(round(px + (i - px) * .7), round(py + (j - py) * .7)) for i, j in ring], 84, 122, "fel_rock"))
        m.use(int(x) - 1, int(y) - 1, 4, 4)
    m.ent("qdc_felllair", 52, 105, 26, height=660)
    m.light_at(52, 104, 170, 560, "1 0.85 0.7")

    # --- off the road ----------------------------------------------------------------------------------------------------------
    for x, y in ((64, 34), (38, 42), (62, 84), (31, 31), (72, 60)):
        i, j = int(x), int(y)
        if m.free(i - 1, j - 1, 3, 3):
            m.hide(x, y)
            m.treasure(x + .4, y - .1, 1, 60)
    for x, y, q in ((16, 16.6, 2), (24, 94.6, 3), (82, 100.6, 3), (94, 32.6, 2)):
        assert not m.solid(int(x), int(y)), (x, y)
        m.treasure(x, y, q, 90)
    m.scenery("fallen", 26, 92.6, 1, 60)
    m.board(22, 93, "Cpl. Yates. He waved at it.")
    m.gibbet(35, 33.4)
    m.gibbet(66, 44.4, "hung")
    m.gibbet(41.4, 67)
    for x, y, what, k in ((40, 29, "bones", 1.2), (60, 27, "ribs", 1.3), (44, 52, "pile", 1), (60, 50, "skulls", 1), (31, 60, "bones", 1.2), (70, 78, "ribs", 1.4), (18, 72, "skulls", 1), (88, 70, "bones", 1.2), (22, 26, "impaled", 1), (72, 20, "wicker", 1.1), (62, 72, "wicker", 1)):
        if m.free(int(x), int(y)):
            m.scenery(what, x, y, k, r.randrange(360), 12)
    for x, y in ((42, 31), (60, 41.6), (70, 43), (33, 34), (47.6, 46), (56.6, 53), (27, 63), (74, 69)):
        if m.free(int(round(x)), int(round(y))):
            m.lantern(x, y, 220)

    # --- who lives here ---------------------------------------------------------------------------------------------------------------
    m.pack(52, 16, 4, (HOOD, 2, 1))
    m.pack(44, 33, 5, (HOOD, 3, 1), (HOOD, 1, 0))
    m.pack(34, 31, 4, (MARINE, 3, 0), (HUSK, 2, 1))
    m.pack(20, 38, 6, (MARINE, 5, 0), (HUSK, 3, 1))
    m.monsters(MARINE, (17, 40), qdc_elite=1)
    m.pack(52, 45, 5, (HOOD, 4, 1), (HUSK, 3, 1))
    m.pack(67, 41, 4, (HOOD, 2, 0), (HOOD, 2, 1))
    m.pack(80, 38, 5, (HOOD, 4, 1), (HANGER, 2, 0))
    m.pack(52, 60, 7, (HOOD, 4, 0), (HOOD, 4, 1))
    m.monsters(HOOD, (52, 58), qdc_elite=1)
    m.pack(22, 61, 5, (HUSK, 5, 1), (MARINE, 2, 0))
    m.pack(34, 68, 4, (HOOD, 4, 1))
    m.pack(72, 67, 5, (HOOD, 2, 0), (HUSK, 4, 1))
    m.pack(54, 81, 4, (HOOD, 3, 0), (MARINE, 2, 0))
    for x, y in ((81, 20), (16, 18), (11, 80), (90, 82), (25, 92), (82, 98), (92, 33)):
        m.pack(x, y, 3, (HOOD, 2, 0), (HOOD, 2, 1))
    furnish(m)
    m.lurkers(20, ((HOOD, 3, 1),), ((HUSK, 4, 1),), ((MARINE, 2, 0),), ((HOOD, 1, 0), (HANGER, 2, 0)))
    m.tors()
    m.ledges()
    m.banks("fel_rock")
    m.thicket()
    m.finish()
    return m


def gate(m):
    """In Hallowmere (tools/town.py), behind the hill of the old dead."""
    D, W = m.detail, m.world
    for y in range(110, 121):
        for x in range(57, 69):
            if y >= 116:
                m.g[y][x] = "y" if x in (62, 63) else SOLID
            elif x in (62, 63) or (y == 111 and x < 62):
                m.g[y][x] = "y"
    for s in (-1, 1):
        px, py, _ = m.pos(62.5 + s * 1.36, 117)
        W.append(box(px - 22, py - 20, 0, px + 22, py + 20, 128, "vil_castle"))
        D.append(box(px - 28, py - 26, 128, px + 28, py + 26, 140, "vil_block"))
    m.ent("qdc_fellgate", 62.5, 117, 0, count=0)
    m.use(61, 110, 4, 11)
    m.board(60.2, 113.8, "NORTH: THE WEATHERING\nClosed, by the wish of the gentleman.")
    m.way(62.5, 119.6, FELL, "the Weathering", 70)
    m.arrive(62, 113, FELL, 270)
