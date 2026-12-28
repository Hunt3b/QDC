"""qdc_far.map, and how it is got to (see src/ssqc/far.qc, if you must).

Laid out south to north: where you come in, a wreck in the middle, a crack in
the ground with three ways over it, and the light at the far end. West of that
is weed and a village; east of it, bones and brine. Everything off the straight
way has something in it.
"""
import math

from qmap import ALT, FLOOR, HAZARD, HOUSE, SOLID, TILE, WATER, Level, box, prism, roof, shard
from town import CRAB, GROUND, HUSK
from wood import HALLOWMERE, Wood

HAND, LURE, PLUMB = 21, 22, 23
FAR = 10

BED = dict(
    floor="far_sand", floor2="far_sand2", metal="far_mud", side="far_rock", wall="far_rock", wall2="far_rock2", trim="far_rock", pillar="far_rock", door="vil_door", cracked="far_rock",
    crate=[("crate_a", "crate_c"), ("crate_b", "crate_c")], hazard="*slime_deep", hazard_light=200, hazard_color="0.2 0.95 0.8", water="*vil_marsh", torch_color="0.4 1 0.8", torch=300, dress=False, sky="skyqdc", ceil=600,
    ambient=135, ambient_color="0.42 0.78 0.8", light_step=9, raised="far_rock", minlight=14, patch=0.3, wall_mix=0.36,
    grown=True, bank=(52, 66, 80, 60, 94, 72), bank_top="far_sand2",
    tiles={**GROUND, "y": "far_mud", "x": "far_mud", "k": "mar_plank", "g": "far_sand2"},
    world=dict(_sunlight=150, _sun_mangle="-65 -58 0", _sunlight_color="0.5 0.9 0.92", _sunlight2=135, _sunlight2_color="0.3 0.62 0.66"))

HULL = "vil_beam"


class Bed(Wood):
    def fill_pockets(self):
        crack = [(x, y) for y in range(self.h) for x in range(self.w) if self.at(x, y) == HAZARD]
        super().fill_pockets()
        for x, y in crack:
            self.g[y][x] = HAZARD

    def thicket(self, close=.42, far=.12):
        """What grew here. It hasn't all noticed yet."""
        r = self.rng
        open_ = [[not self.solid(x, y) for x in range(self.w)] for y in range(self.h)]

        def near(x, y, k):
            return any(open_[j][i] for j in range(max(0, y - k), min(self.h, y + k + 1)) for i in range(max(0, x - k), min(self.w, x + k + 1)))
        n = 0
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                c = self.at(x, y)
                if c == SOLID:
                    if not near(x, y, 9) or r.random() > (close if near(x, y, 2) else far):
                        continue
                    z = self.bank_z(x, y) - 3
                    weed = self.noise(x, y, 14) < .5 or x < 34
                    kind = r.choice(("kelp1", "kelp1", "kelp2", "coral2") if weed else ("coral1", "coral1", "coral2", "kelp2", "coral2"))
                    k = r.uniform(.7, 1.5)
                elif c in (FLOOR, ALT) and (x, y) not in self.used_tiles:
                    edge = any(self.at(x + i, y + j) == SOLID for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                    if r.random() > (.2 if edge else .02):
                        continue
                    z, kind, k = 0, r.choice(("kelp2", "coral1", "coral2", "kelp2")), r.uniform(.3, .6)
                else:
                    continue
                px, py, _ = self.pos(x + r.uniform(-.35, .35), y + r.uniform(-.35, .35))
                self.ents.append(("qdc_scenery", (px, py, z), dict(netname=kind, height=round(k, 2), angle=r.randrange(360))))
                n += 1
        print(f"  {self.name}: {n} growing")

    def glasslight(self, x, y, light=260, colour="0.35 1 0.75"):
        self.scenery("lamplit", x, y, .8, None, 12)
        self.light_at(x, y - .6, 60, light, colour, 1)

    def post(self, x, y, h, lean=(0, 0), w=9, tex=HULL):
        """A timber, standing more or less upright."""
        px, py, _ = self.pos(x, y)
        a, b = lean
        self.detail.append(box(px - w, py - w, 0, px + w, py + w, h * .55, tex))
        self.detail.append(box(px - w * .8 + a, py - w * .8 + b, h * .5, px + w * .8 + a, py + w * .8 + b, h, tex))
        self.use(int(round(x)), int(round(y)))

    def ribs(self, x, y, size, angle, solid=True):
        """One pair out of something that size."""
        self.scenery("ribs", x, y, size, angle)


def wreck(m, x, y):
    """Broken-backed, across the middle of everything: the bow west, the stern east, and a way through between."""
    D, W, r = m.detail, m.world, m.rng
    px, py, _ = m.pos(x, y)
    for s, near_, far_ in ((-1, 130, 560), (1, 130, 600)):          # -1 the bow, 1 the stern
        n = 7
        for i in range(n):
            u0, u1 = near_ + (far_ - near_) * i / n, near_ + (far_ - near_) * (i + 1) / n
            t = (i + .5) / n
            half = 120 * (math.sqrt(1 - (t * .96) ** 2) if s < 0 else 1 - .25 * t)
            a, b = sorted((px + s * u0, px + s * u1))
            high = 62 + (34 * t if s > 0 else 26 * t ** 2)
            for q in (-1, 1):                                          # planking, less of it on the side you see in by
                h = high * (r.uniform(.25, .55) if q < 0 else r.uniform(.85, 1.1)) if i else high * r.uniform(.3, .6)
                y0 = py + q * half
                W.append(box(a, y0 - 9, 0, b, y0 + 9, round(h), "mar_plank"))
                D.append(box(a, y0 - 12, 14, b, y0 + 12, 20, HULL))
                D.append(box((a + b) / 2 - 6, y0 - 14 * (q > 0) - 2, 0, (a + b) / 2 + 6, y0 + 14 * (q < 0) + 2, round(high * r.uniform(1.05, 1.4)), HULL))
            if i in (1, 2, 4, 5):                                      # deck beams, and what's left of the deck
                D.append(box((a + b) / 2 - 7, py - half, high - 12, (a + b) / 2 + 7, py + half * (.2 if i % 2 else 1), high - 2, HULL))
        c, d = sorted((px + s * far_, px + s * (far_ + 16)))
        W.append(box(c, py - (40 if s < 0 else 92), 0, d, py + (40 if s < 0 else 92), 98 if s > 0 else 86, "mar_plank"))
        for q in range(int(near_ // TILE), int(far_ // TILE) + 2):
            for j in (-2, -1, 0, 1, 2):
                m.use(x + s * q, y + j)
    D.append(box(px - 740, py - 8, 60, px - 560, py + 8, 72, HULL))       # the bowsprit
    D.append(box(px + 230, py - 22, 0, px + 274, py + 22, 150, HULL))     # a mast with its top gone
    D.append(box(px + 120, py + 150, 0, px + 520, py + 176, 24, HULL))    # and there is the top
    D.append(box(px + 250, py + 60, 0, px + 268, py + 270, 14, HULL))
    m.light_at(x - 5, y, 40, 260, "0.3 1 0.75", 1)
    m.light_at(x + 5, y, 40, 260, "0.3 1 0.75", 1)


def tower(m, x, y):
    """The light. Built for a coast that was here before the last one."""
    D, W = m.detail, m.world
    px, py, _ = m.pos(x, y)
    ring = lambda r, n=12: [(px + r * math.cos(a * math.tau / n + .13), py + r * math.sin(a * math.tau / n + .13)) for a in range(n)]
    m.rect(HOUSE, x - 2, y - 2, 5, 5)
    W.append(prism(ring(158), 0, 14, "vil_castle"))
    for k, (r1, z1, z2, tex) in enumerate(((134, 14, 92, "vil_castle"), (122, 92, 170, "far_rock"), (110, 170, 250, "vil_castle"), (128, 250, 262, "vil_block"), (70, 262, 268, "vil_block"), (96, 330, 344, "vil_roof2"), (60, 344, 366, "vil_roof2"))):
        D.append(prism(ring(r1), z1, z2, tex))
    for a in range(8):
        q = a * math.tau / 8
        D.append(box(px + 74 * math.cos(q) - 4, py + 74 * math.sin(q) - 4, 262, px + 74 * math.cos(q) + 4, py + 74 * math.sin(q) + 4, 332, "qdc_metal", scale=.5))
    D.append(box(px - 26, py - 142, 14, px + 26, py - 126, 92, "vil_door", scale=.5, ofs=(64, 0)))
    D.append(box(px - 44, py - 176, 0, px + 44, py - 140, 8, "vil_block"))
    m.light_at(x, y - 3, 90, 460, "0.45 1 0.85", 1)


def far():
    from wider import carve, furnish, more
    m = Bed("qdc_far", FAR, "The Ebb", 104 + more("qdc_far"), 118, BED, 31)
    r, D, W = m.rng, m.detail, m.world

    # --- where you can walk -------------------------------------------------------------
    m.trail((52, 11), (50, 20), (54, 28), (52, 38), r=2.3)                                   # in, and up to the wreck
    m.trail((52, 38), (50, 47), (52, 56), (55, 66), (51, 76), (52, 92), r=2.1)               # the straight way
    m.trail((50, 21), (38, 22), (26, 27), (19, 36), r=1.6)                                   # west: the weed
    m.trail((19, 36), (14, 46), (18, 55), (19, 66), r=1.5)
    m.trail((44, 38), (32, 40), (20, 38), r=1.5)
    m.trail((19, 66), (24, 78), (36, 84), (46, 92), r=1.6)                                   # the village, and out behind it
    m.trail((22, 66), (34, 68), (46, 72), (52, 74), r=1.4)
    m.trail((54, 27), (66, 24), (78, 27), (84, 36), r=1.6)                                   # east: the bones
    m.trail((60, 38), (72, 40), (84, 38), r=1.5)
    m.trail((84, 37), (90, 47), (86, 57), (84, 68), r=2.0)
    m.trail((84, 68), (82, 80), (72, 87), (60, 92), r=1.6)
    m.trail((80, 66), (70, 68), (55, 67), r=1.4)
    for p in (((26, 27), (18, 20), (12, 16)), ((14, 46), (8, 50), (6, 57)), ((19, 66), (10, 70), (7, 78)), ((24, 78), (18, 87), (13, 94)), ((66, 24), (72, 16), (80, 12)), ((84, 36), (94, 32), (96, 25)),
              ((86, 59), (93, 61), (98, 60)), ((82, 80), (91, 84), (95, 92)), ((38, 22), (36, 14), (30, 9)), ((34, 68), (36, 60), (33, 54)), ((70, 68), (69, 60), (72, 53))):
        m.trail(*p, r=1.1, sway=2.0)
    for x, y, k in ((52, 11, 6.4), (52, 38, 11.4), (20, 36, 8), (19, 66, 9), (84, 37, 6.4), (84, 69, 9.4), (52, 96, 12.4), (55, 67, 5), (12, 15, 3), (6, 58, 2.8), (7, 79, 2.8), (13, 95, 3.2), (81, 12, 3.2),
                    (96, 24, 3), (98, 60, 3), (95, 93, 3.2), (30, 9, 3), (33, 53, 3), (72, 52, 3.2), (51, 77, 4)):
        m.cut_disc(FLOOR, x, y, k, .7)
    m.trail((52, 11), (50, 20), (54, 28), (52, 38), (50, 47), (52, 56), (55, 66), (51, 76), (52, 92), r=1, ch="y", only=(FLOOR,))
    m.trail((40, 84), (30, 83), (24, 78), (19, 66), (18, 55), r=.8, ch="y", only=(FLOOR,))
    # the crack: from one side of the map to the other, and nobody has seen the bottom
    for x in range(3, 101):
        c = 52 + 3.4 * math.sin(x * .13) + 1.3 * math.sin(x * .37 + 2)
        for y in range(int(c - 1.6), int(c + 1.7)):
            m.g[y][x] = HAZARD
    for cx in (6, 7, 15, 16, 51, 52, 87, 88, 89):                                                     # three ways over, and one that goes nowhere else
        for y in range(40, 70):
            if m.at(cx, y) == HAZARD:
                m.g[y][cx] = "k" if not (cx in (15, 89) and y % 5 == 0) else HAZARD
    m.set_start(51, 9)
    m.exit = (52, 92)
    carve(m)
    m.fill_pockets()
    m.arrive(51, 9, HALLOWMERE, 90)
    m.way(52, 5.6, HALLOWMERE, "the air again", 60)
    m.ent("qdc_whorl", 52, 5.6, 22, angle=0)

    # --- where you come in ---------------------------------------------------------------------
    m.cut_disc(ALT, 52, 11, 5, .6, (FLOOR,))
    m.cut_disc(WATER, 52, 5.6, 2.4, .3, (FLOOR, ALT, "y"))
    for a in range(9):
        q = a * math.tau / 9 + .3
        if math.sin(q) < .8:
            m.post(52 + 6 * math.cos(q), 11 + 5.6 * math.sin(q), r.choice((50, 80, 104)), (r.uniform(-8, 8), r.uniform(-8, 8)))
    m.glasslight(48.6, 13.4)
    m.glasslight(55.6, 13.4)
    m.scenery("anchor", 56.4, 8.4, 1, 220, 18)
    m.board(48.6, 17, "HALLOWMERE HARBOUR\nNo swimming past the light.")
    m.checkpoint(54, 16)

    # --- the wreck ------------------------------------------------------------------------------
    wreck(m, 52, 38)
    m.scenery("anchor", 42.4, 33.6, 1.5, 30, 24)
    m.scenery("fallen", 48, 34, 1, 40)
    m.scenery("fallen", 57.4, 43.4, 1, 210)
    m.scenery("skulls", 50, 43.6, 1.2, 270, 18)
    m.treasure(59, 37.6, 3, 120)
    m.glasslight(47, 30.4)
    m.crate((56, 33), (57, 33), (47, 44))
    m.barrel((58, 45), (46, 33))
    m.board(55.4, 47.4, "It goes round four times a minute.\nCount.")

    # --- west: the weed --------------------------------------------------------------------------
    for i in range(26):
        a, q = r.uniform(0, math.tau), r.uniform(2.2, 7.4)
        x, y = 20 + q * math.cos(a), 36 + q * math.sin(a)
        if m.free(int(round(x)), int(round(y))):
            m.tall(r.choice(("kelp1", "kelp1", "kelp2")), x, y, r.uniform(1, 1.7), 7)
    m.scenery("monolith", 20, 37.4, 1, 270, 24)
    m.light_at(20, 35.6, 60, 380, "0.35 1 0.6", 1)
    m.treasure(20, 40, 2, 90)

    # --- the village. The tide came in on a Sunday. ---------------------------------------------------
    m.cut_disc("y", 19, 66, 4, .5, (FLOOR,))
    m.house(12, 71, 5, 3, 1, "mar_shingle", "mar_board", lit=False)
    m.house(24, 69, 5, 3, 1, "mar_shingle", "mar_board", lit=False)
    m.ruin(12, 60, 5, 3)
    m.ruin(22, 60, 5, 4)
    px, py, _ = m.pos(18, 73.6)                    # the top of a steeple, and the rest of it under the sand
    D.extend([box(px - 44, py - 44, 0, px + 44, py + 44, 96, "vil_castle"), roof(px - 50, py - 50, px + 50, py + 50, 96, 90, "mar_shingle", "vil_castle"), box(px - 18, py - 47, 20, px + 18, py - 43, 80, "qdc_black")])
    m.use(17, 73, 3, 2)
    for x, y, k in ((17, 63.4, "pilgrim"), (21.6, 65.2, "pilgrim"), (18.6, 68.4, "pilgrim"), (15.4, 65.6, "pilgrim")):      # still in their pews, more or less
        m.scenery(k, x, y, 1, 250 + r.randrange(40), 12)
    m.scenery("tomb", 25, 67, 1, 270, 20)
    m.glasslight(19, 61.6)
    m.treasure(24, 61.6, 3, 110)
    m.board(20.6, 57.6, "NETHER HALLOW\nPop. 212, at low water.")
    m.checkpoint(22, 76)

    # --- east: bones -------------------------------------------------------------------------------------
    for i, (x, y, a) in enumerate(((84, 33, 80), (84.4, 37, 86), (85.6, 41, 65), (88.6, 45, 60), (87, 58.4, 110), (85, 62, 100))):
        m.scenery("whale", x, y, 1.15 - i * .07, a)
    m.scenery("bones", 81, 33, 1.6, None, 14)
    m.scenery("pile", 87.6, 37.6, 1.2, None, 16)
    m.treasure(84, 40.4, 2, 100)
    m.light_at(84, 36, 80, 320, "0.6 0.95 0.9")
    m.glasslight(80.4, 40)

    # --- the brine: a lake at the bottom of the sea --------------------------------------------------------
    m.cut_disc(WATER, 84, 70, 6.6, .5, (FLOOR, ALT, "y"))
    m.cut_disc(ALT, 84, 70, 8.8, .4, (FLOOR,))
    m.cut_disc(ALT, 84, 71, 2.2, .3, (WATER,))
    for y in range(61, 80):
        if m.at(84, y) == WATER and y % 6 != 1:
            m.g[y][84] = "k"
    m.scenery("idol", 84, 72.2, 2, 270, 34)
    m.scenery("candles", 82.6, 70.8, 1, None, 8)
    m.scenery("candles", 85.6, 70.8, 1, None, 8)
    m.light_at(84, 70, 80, 440, "0.3 1 0.8", 1)
    m.treasure(84, 70.6, 3, 130)
    for x, y in ((78, 74), (90, 66), (78.4, 65)):
        m.glasslight(x, y, 230)

    # --- halfway along: somebody's camp ---------------------------------------------------------------------
    m.stones(55, 67, 4, 7, "far_rock2", 90)
    m.scenery("sigil", 55, 67, 1.1, 0, z=1)
    m.scenery("crystal", 55, 68.6, 1.4, None, 18)
    m.light_at(55, 66.6, 80, 340, "0.4 1 0.9", 1)
    m.treasure(51, 79.4, 2, 90)
    m.scenery("anchor", 48.4, 78, 1.2, 140, 18)

    # --- the light -----------------------------------------------------------------------------------------------
    m.cut_disc("y", 52, 96, 7, .6, (FLOOR,))
    tower(m, 52, 110)
    for a, q, k in ((.3, 5.4, 1), (1.45, 5.2, 1.1), (2.5, 5.6, 1), (3.7, 5.2, 1.1), (4.8, 5.8, .9), (5.6, 5.4, 1.1), (0, 9.4, 1.2), (1.05, 9.6, 1.1), (2.1, 9.6, 1.2), (3.14, 9.2, 1.1), (4.2, 9.6, 1.2), (5.3, 9.6, 1.1)):
        px, py, _ = m.pos(52 + q * math.cos(a), 96 + q * math.sin(a))          # rocks: they're what you hide behind
        n, w = 7, 44 * k
        ring = lambda s, o=0.0: [(px + s * math.cos(i * math.tau / n + a + o), py + s * math.sin(i * math.tau / n + a + o)) for i in range(n)]
        W.append(prism(ring(w), 0, 46, "far_rock"))
        W.append(prism(ring(w * .8, .3), 46, 76, "far_rock2"))
        m.use(int(px // TILE - m.ox // TILE), int(py // TILE - m.oy // TILE))
        x, y = 52 + q * math.cos(a), 96 + q * math.sin(a)
        m.use(int(round(x)) - 1, int(round(y)) - 1, 3, 3)
    m.ent("qdc_farlair", 52, 96, 26, height=640)
    m.light_at(52, 96, 150, 520, "0.5 0.95 0.9")
    for x, y in ((46, 86), (58, 86)):
        m.glasslight(x, y, 300)
    m.checkpoint(52, 83)
    m.board(55, 81.4, "KEEP THE LIGHT BETWEEN YOU\nAND NOTHING AT ALL")

    # --- off the road ---------------------------------------------------------------------------------------------
    for x, y, q in ((12, 15.6, 2), (6, 58.6, 2), (7, 79.6, 2), (13, 95.6, 3), (81, 12.6, 2), (96, 24.6, 2), (98, 60.6, 2), (95, 93.6, 3), (30, 9.6, 2), (33, 53, 2), (72, 52.4, 2)):
        assert not m.solid(int(x), int(y)), (x, y)
        m.treasure(x, y, q, 80)
    for x, y, what, k in ((36, 23, "anchor", 1), (28, 41, "bones", 1.2), (69, 26, "ribs", 1.6), (74, 41, "anchor", 1.1), (30, 82, "tomb", 1), (77, 84, "ribs", 1.7), (43, 72, "bones", 1.2), (64, 68, "pile", 1), (16, 50, "skulls", 1),
                          (91, 45, "ribs", 1.4), (50, 60, "anchor", .9), (62, 91, "skulls", 1.1)):
        m.scenery(what, x, y, k, r.randrange(360), 12)
    for x, y in ((38, 20.4), (66, 26), (30, 38.4), (72, 38), (13.4, 48), (92, 49), (36, 82), (72, 85), (62, 69), (44, 70.4)):
        if m.free(int(round(x)), int(round(y))):
            m.glasslight(x, y, 230)

    # --- who lives here ----------------------------------------------------------------------------------------------
    m.pack(51, 23, 4, (HAND, 3, 1))
    m.pack(52, 32, 5, (HAND, 4, 1), (LURE, 1, 0))
    m.pack(46, 43, 5, (HAND, 4, 1), (PLUMB, 1, 0))
    m.pack(59, 42, 4, (HAND, 3, 1), (CRAB, 3, 1))
    m.monsters(HAND, (52, 44), qdc_elite=1)
    m.pack(33, 23, 5, (LURE, 2, 0), (HAND, 3, 1))
    m.pack(20, 34, 7, (LURE, 5, 0), (HAND, 3, 1))
    m.pack(32, 40, 4, (CRAB, 5, 1))
    m.pack(15, 47, 4, (HAND, 4, 1), (LURE, 1, 0))
    m.pack(18, 64, 8, (HAND, 9, 1), (PLUMB, 1, 0))
    m.monsters(PLUMB, (19, 69), qdc_elite=1)
    m.pack(27, 80, 4, (HAND, 3, 1), (LURE, 1, 0))
    m.pack(38, 85, 4, (PLUMB, 1, 0), (HAND, 4, 1))
    m.pack(36, 69, 4, (CRAB, 4, 1), (LURE, 1, 0))
    m.pack(67, 25, 4, (HAND, 4, 1), (LURE, 1, 0))
    m.pack(84, 36, 6, (CRAB, 6, 1), (LURE, 3, 0))
    m.pack(72, 40, 4, (HAND, 4, 1))
    m.pack(89, 47, 4, (PLUMB, 1, 0), (HAND, 3, 1))
    m.pack(84, 67, 8, (LURE, 4, 0), (HAND, 4, 1), (PLUMB, 1, 0))
    m.monsters(LURE, (80, 72), qdc_elite=1)
    m.pack(80, 82, 4, (HAND, 4, 1), (LURE, 1, 0))
    m.pack(70, 87, 4, (PLUMB, 1, 0), (CRAB, 4, 1))
    m.pack(51, 57, 4, (HAND, 4, 1), (PLUMB, 1, 0))
    m.pack(55, 65, 5, (HAND, 5, 1), (LURE, 1, 0))
    m.monsters(PLUMB, (58, 70), qdc_elite=1)
    m.pack(51, 76, 4, (HAND, 4, 1), (LURE, 2, 0))
    for x, y in ((12, 16), (6, 57), (7, 78), (13, 94), (81, 11), (96, 25), (98, 59), (95, 92), (30, 8), (33, 54), (72, 53)):
        m.pack(x, y, 3, (r.choice((HAND, LURE, LURE)), 2, 0), (HAND, 2, 1))
    furnish(m)
    m.banks("far_rock")
    m.thicket()
    return m


def lamps(m):
    """In Hallowmere (tools/town.py): three lamps nobody lights, and the water they were for."""
    for n, x, y in ((1, 46.4, 104), (2, -6.4, 58.6), (3, 105.4, 55)):
        for dx in (0, 1, -1, 2, -2, 3):
            if m.at(int(x) + dx, int(y)) in (FLOOR, ALT, "x", "y") and (int(x) + dx, int(y)) not in m.used_tiles:
                x += dx
                break
        else:
            raise AssertionError(("no room for a lamp", n))
        m.ent("qdc_farlamp", x, y, 0, count=n)
        m.use(int(x), int(y))
    m.ent("qdc_whorl", -5, -15, 22, angle=0)
    m.ent("qdc_way", -5, -15, 28, qdc_to=FAR, message="wherever the water goes", height=74)
    m.arrive(-3, -10, FAR, 0)
    m.scenery("anchor", -1.4, -12.6, 1.1, 200, 18)
