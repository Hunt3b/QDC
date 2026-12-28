"""qdc_pans.map: the Pans, where the sea was.

West: the last of the land, and the harbour steps. Then a town made of upturned
boats, and past that it is flat to the end of the world, with wrecks on it. The
far end is deeper than the rest, and is where the big ones went aground.
(src/ssqc/pans.qc has who lives here, and which of the wrecks does.)
"""
import math

from qmap import ALT, FLOOR, HOUSE, METAL, SOLID, TILE, WATER, box, prism
from town import CRAB, GROUND
from ash import MARCH, March

ASH, PANS, SALT = 17, 23, 24
HUSK, HAND, LURE, CURED, FLENSER = 13, 21, 22, 37, 38
MARL, OAKUM, NONNA, TIDE, COOPER = 32, 33, 34, 35, 36              # src/ssqc/pans.qc

DRY = dict(MARCH,
    floor="sal_crust", floor2="sal_wet", metal="mar_plank", side="sal_rock", wall="sal_bank", wall2="sal_rock", trim="sal_rock", pillar="sal_rock", cracked="sal_rock",
    water="*slime_brine", hazard="*slime_brine", hazard_light=150, hazard_color="1 0.4 0.4",
    ambient=112, ambient_color="0.8 0.82 0.92", raised="sal_crust", minlight=26, patch=.16, wall_mix=.4,
    bank=(46, 62, 78, 54, 92, 70), bank_top="sal_bank",
    tiles={**GROUND, "y": "sal_path", "x": "sal_wet", "k": "mar_plank", "g": "sal_wet", "q": "sal_wet", "f": "sal_path"},
    world=dict(_sunlight=205, _sun_mangle="-140 -34 0", _sunlight_color="1 0.88 0.78", _sunlight2=165, _sunlight2_color="0.58 0.62 0.78"))


class Pans(March):
    SWAP = {"vil_dirt": "sal_path", "fel_rock": "sal_rock", "fel_bank": "sal_bank", "fel_grass": "sal_crust", "wod_rock": "sal_rock", "wod_bank": "sal_bank", "fel_heath": "sal_crust", "ash_floor": "sal_crust", "rim_rock": "sal_rock"}

    def thicket(self):
        """Nothing grows here. It does collect."""
        r, n = self.rng, 0
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                c, z = self.at(x, y), 0
                edge = any(0 <= x + i < self.w and 0 <= y + j < self.h and self.solid(x + i, y + j) != self.solid(x, y) for i in (-2, -1, 0, 1, 2) for j in (-2, -1, 0, 1, 2))
                if c == SOLID and edge and r.random() < .13:
                    z, kind, size = self.bank_z(x, y) - 4, r.choice(("saltspire", "coral2", "saltspire", "kelp2")), r.uniform(.5, 1.1)
                elif c in (FLOOR, ALT) and (x, y) not in self.used_tiles and r.random() < (.05 if edge else .012):
                    kind, size = r.choice(("saltspire", "coral1", "coral2", "bones")), r.uniform(.3, .55)
                else:
                    continue
                px, py, _ = self.pos(x + r.uniform(-.4, .4), y + r.uniform(-.4, .4))
                self.ents.append(("qdc_scenery", (px, py, z), dict(netname=kind, height=round(size, 2), angle=r.randrange(360))))
                n += 1
        print(f"  {self.name}: {n} left behind")

    def tors(self, tries=5000, apart=6.5):
        r, put, n = self.rng, [], 0
        for _ in range(tries):
            x, y = r.uniform(5, self.w - 6), r.uniform(5, self.h - 6)
            i, j = int(round(x)), int(round(y))
            if not self.free(i - 1, j - 1, 3, 3) or math.hypot(x - 108, y - 48) < 17 or any(math.hypot(x - p, y - q) < apart * (.7 + self.noise(i, j, 9)) for p, q in put):
                continue
            put.append((x, y)); n += 1
            k = r.random()
            if k < .36:
                self.boulder(x, y, r.uniform(20, 40))
            elif k < .8:
                self.scenery("saltspire", x, y, round(r.uniform(.8, 1.7), 2), None, 16)
            else:
                self.scenery(r.choice(("ribs", "anchor")), x, y, round(r.uniform(.8, 1.3), 2), None, 14)
        print(f"  {self.name}: {n} things to get behind")

    def ship(self, x, y, long, wide, turn=0.0, high=72, mast=True):
        """Aground, upright, and going nowhere. long, wide: in tiles. turn: which way she was heading, in degrees."""
        r, D, W = self.rng, self.detail, self.world
        px, py, _ = self.pos(x, y)
        c, s = math.cos(math.radians(turn)), math.sin(math.radians(turn))
        L, B = long * TILE / 2, wide * TILE / 2
        at = lambda u, v: (round(px + u * c - v * s), round(py + u * s + v * c))
        half = lambda t: B * (.72 + .28 * min(1, (t + 1) * 2.2)) if t < 0 else B * math.sqrt(max(0, 1 - t ** 2.4))     # square behind, sharp in front
        n = 9
        for i in range(n):
            t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
            h0, h1 = max(3, half(t0)), max(3, half(t1))
            rise = high * (1 + (.36 if i < 2 else 0) + (.3 * max(0, t1) ** 2))
            W.append(prism([at(t0 * L, -h0), at(t1 * L, -h1), at(t1 * L, h1), at(t0 * L, h0)], 0, round(rise * .72), "vil_beam", top="mar_plank"))
            for q in (-1, 1):                                       # what's left of the rail
                if r.random() < .78:
                    p = [at(t0 * L, q * h0), at(t1 * L, q * h1), at(t1 * L, q * max(1, h1 - 9)), at(t0 * L, q * max(1, h0 - 9))]
                    if q > 0:
                        p.reverse()
                    D.append(prism(p, round(rise * .72), round(rise * r.uniform(.9, 1.15)), "mar_plank"))
            m0, m1 = t0 * L + 6, t0 * L + 18                          # ribs, showing through
            D.append(prism([at(m0, -h0 - 5), at(m1, -h0 - 5), at(m1, h0 + 5), at(m0, h0 + 5)], 0, round(rise * .6), "mar_plank"))
        a, b = at(-L * .1, 0), at(L * .32, 0)
        D.append(box(a[0] - 26, a[1] - 26, round(high * .72), a[0] + 26, a[1] + 26, round(high * .72) + 3, "qdc_black"))
        if mast:
            D.append(box(b[0] - 9, b[1] - 9, 0, b[0] + 9, b[1] + 9, high + r.randint(50, 120), "vil_beam"))
        for j in range(int(y - long / 2 - 1), int(y + long / 2 + 2)):
            for i in range(int(x - long / 2 - 1), int(x + long / 2 + 2)):
                qx, qy, _ = self.pos(i, j)
                u, v = (qx - px) * c + (qy - py) * s, -(qx - px) * s + (qy - py) * c
                if abs(u) < L + 20 and abs(v) < half(max(-1, min(1, u / L))) + 24:
                    self.use(i, j)
                    if abs(u) < L - 24 and abs(v) < half(max(-1, min(1, u / L))) - 24:
                        self.g[j][i] = HOUSE

    def hut(self, x, y, long=4.2, turn=0):
        """A boat, upside down, with a door in it."""
        r, D, W = self.rng, self.detail, self.world
        px, py, _ = self.pos(x, y)
        L, B = long * TILE / 2, 92
        for k, (z0, z1) in enumerate(((0, 34), (34, 62), (62, 82), (82, 94))):
            f = (1, .84, .58, .26)[k]
            ring = [(round(px + L * (1 - (1 - f) * .5) * math.cos(a) * (1 if abs(math.cos(a)) < .9 else 1.12)), round(py + B * f * math.sin(a))) for a in (i * math.tau / 14 for i in range(14))]
            (W if not k else D).append(prism(ring, z0, z1, "vil_beam" if k % 2 else "mar_plank"))
        D.append(box(px - L * .9, py - 7, 88, px + L * .9, py + 7, 102, "vil_beam"))
        D += [box(px - 24, py - B - 4, 0, px + 24, py - B + 26, 62, "qdc_black"), box(px - 32, py - B - 9, 0, px - 24, py - B + 24, 70, "mar_plank"), box(px + 24, py - B - 9, 0, px + 32, py - B + 24, 70, "mar_plank"), box(px - 38, py - B - 11, 62, px + 38, py - B + 24, 72, "mar_plank")]
        self.ents += [("light", (px, py - B - 30, 50), dict(light=260, _color="1 0.66 0.36", style=1)), ("qdc_smoke", (px + 30, py, 100), {})]
        n = int(long / 2)
        self.rect(HOUSE, int(x) - n + 1, int(y), 2 * n - 1, 2)
        self.use(int(x) - n, int(y) - 2, 2 * n + 1, 5)


def pans():
    m = Pans("qdc_pans", PANS, "The Pans", 128, 96, DRY, 113)
    m.corner = lambda i, j: m.pos(i - .5, j - .5)[:2]
    r, D, W = m.rng, m.detail, m.world
    # --- where you can walk: nearly everywhere ---------------------------------------------------------------
    way = ((6, 48), (14, 48), (26, 47), (40, 48), (56, 46), (70, 50), (84, 47), (98, 48))
    m.trail(*way, r=3, sway=1.4)
    for x, y, k in ((9, 48, 5), (32, 48, 13), (56, 46, 10), (72, 50, 10), (108, 48, 17), (60, 72, 12), (78, 76, 10), (44, 76, 7), (60, 20, 12), (80, 18, 10), (42, 20, 7), (96, 76, 8), (98, 18, 7)):
        m.cut_disc(FLOOR, x, y, k, 1.1)
    for p in (((40, 48), (44, 62), (44, 76), (60, 72), (78, 76), (96, 76), (100, 64), (104, 56)), ((40, 48), (42, 34), (42, 20), (60, 20), (80, 18), (98, 18), (102, 30), (104, 40)), ((56, 46), (60, 58), (60, 72)), ((72, 50), (76, 34), (80, 18))):
        m.trail(*p, r=2.6, sway=2)
    m.clearings(((6, 48, 5), (32, 48, 14), (108, 48, 20)), thick=.2, size=13)
    m.trail(*way, r=1.3, sway=1.4, ch="y", only=(FLOOR,))
    m.cut_disc(FLOOR, 108, 48, 15.6, .2)
    for x, y, k in ((50, 58, 3), (66, 38, 3.4), (86, 60, 3), (64, 82, 2.8), (52, 30, 2.6), (88, 30, 3), (70, 14, 2.4), (88, 80, 2.4), (74, 64, 2.2), (92, 38, 1.8)):      # brine, standing
        m.cut_disc("q", x, y, k + 1.4, .9, (FLOOR, ALT))
        m.cut_disc(WATER, x, y, k, .6, (FLOOR, ALT, "q"))
        m.light_at(x, y, 30, 190, "1 0.42 0.42")
    m.set_start(9, 48)
    m.exit = (5, 48)
    m.fill_pockets()
    m.arrive(9, 47, ASH, 0)
    m.way(4.6, 48, ASH, "the harbour steps, and the March", 70)

    # --- the harbour steps ---------------------------------------------------------------------------------------
    for i in range(3):
        a, b, _ = m.pos(6.4 + i * .7, 45)
        D.append(box(a, b, 0, a + 20, b + 6 * TILE, 12 - i * 4, "vil_block"))
    for q in (-1, 1):
        m.lantern(9.6, 48 + q * 3.4, 250)
        m.scenery("anchor", 12.4, 48 + q * 4, 1.3, 90 + q * 40, 20)
    m.board(13, 51, "LASTWATER, straight on.\nIt went out one morning, and it has been late ever since.")
    m.checkpoint(12, 46)

    # --- Lastwater ---------------------------------------------------------------------------------------------------
    m.ents.append(("qdc_haven", (*m.corner(22, 38), 0), dict(qdc_size=f"{20 * TILE} {21 * TILE} 0")))
    m.cut_disc("y", 32, 48, 4.4, .4, (FLOOR, ALT))
    for x, y, k in ((26, 55, 4.2), (33, 56, 5), (39.6, 54, 4.2), (25, 42, 4.2), (39, 41.4, 4.2)):
        m.hut(x, y, k)
    m.scenery("campfire", 32, 48, 1.5, 270, 26)
    m.light_at(32, 47, 70, 460, "1 0.6 0.28", 1)
    m.ents.append(("qdc_bigflame", (*m.pos(32, 48)[:2], 18), {}))
    for x, y, a in ((28.4, 51.6, 200), (36.6, 51, 340), (24, 46.4, 100)):
        m.scenery("fishrack", x, y, 1, a, 16)
    m.scenery("prow", 32, 39.4, 1.1, 270, 34)
    m.board(35.2, 44.4, "TIDE TABLE\nHigh water: no.\nLow water: yes.")
    from make_levels import stall
    stall(m, 27.4, 46.8, 12, "vil_banner", "1 0.7 0.5"); stall(m, 37.4, 47.4, 13, "vil_roof2", "0.8 0.8 1")
    m.use(26, 46, 3, 2); m.use(36, 47, 3, 2)
    m.crate((23, 50), (24, 50), (40, 49)); m.barrel((30, 43), (41, 46), (22, 53)); m.urn((36, 43), (29, 53))
    for x, y in ((29, 44), (35.4, 44.6), (29, 52.6), (35.2, 53)):
        m.lantern(x, y, 220)
    for k, x, y, roam in ((MARL, 32, 44.8, 0), (OAKUM, 38.4, 50.6, 50), (NONNA, 25.8, 50, 40), (TIDE, 34, 41.6, 60),
                          (1, 29.6, 49, 200), (1, 36, 54, 160), (2, 34.6, 50, 200), (2, 27, 53, 160), (4, 21.6, 46, 0), (4, 21.6, 50, 0), (4, 42.4, 46.4, 0), (4, 42.4, 50, 0)):
        m.folk(k, x, y, roam)
    m.checkpoint(32, 52)

    # --- aground ------------------------------------------------------------------------------------------------------------
    m.ship(57, 24, 8.4, 3.2, 20); m.ship(66, 17, 7, 2.8, 170); m.ship(82, 23, 9.4, 3.4, 65); m.ship(77, 12.6, 6.4, 2.6, 10, mast=False)
    m.ship(70, 55.6, 8, 3, 340); m.ship(98, 14, 6, 2.6, 210); m.ship(43, 23, 6.4, 2.6, 100, mast=False)
    m.board(62.4, 28, "THE FOUR SISTERS. THE CONSTANCY.\nTHE MARY OF BRACK. THE PLENTY.\nAll hands ashore. It was not far.")
    # and somebody's big fish, all the way along
    for i in range(9):
        m.scenery("ribs", 54 + i * 2.0, 73 + math.sin(i * .5) * 1.2, round(3.1 - abs(i - 3.6) * .3, 2), 0)
        m.use(int(54 + i * 2), 73)
    m.scenery("skulls", 73.6, 73.6, 2.4, 0, 30)
    m.light_at(62, 73, 80, 420, "1 0.6 0.6", 1)
    m.board(52, 69.4, "She came to see where everyone had gone.")
    m.scenery("block", 48, 78, 1.1, 300, 14); m.scenery("hooks", 50.4, 79.4, 1.1, 260, 14); m.scenery("fishrack", 45.4, 79, 1.1, 280, 16); m.scenery("cauldron", 42.6, 77.4, 1.2, 270, 18)

    # --- the way down ------------------------------------------------------------------------------------------------------------
    m.mouth(96, 80, SALT, "the Cellarage", "sal_rock", "mar_plank", "1 0.55 0.5")
    m.board(99, 77, "DRY GOODS\nThey stopped being, some time ago.")
    m.checkpoint(93, 76)

    # --- the deep end: a ring of the big ones, and room in the middle ------------------------------------------------------------------
    for i in range(7):
        a = i * math.tau / 7 + .42
        if math.cos(a) < -.86:
            continue
        m.ship(108 + 16.6 * math.cos(a), 48 + 16.6 * math.sin(a), 7 + i % 3, 3, math.degrees(a) + 90 + r.uniform(-18, 18), 84 + i % 2 * 12)
    for i in range(6):
        a = i * math.tau / 6
        m.light_at(108 + 12 * math.cos(a), 48 + 12 * math.sin(a), 90, 300, "1 0.66 0.58")
    m.cut_disc("q", 108, 48, 7, .9, (FLOOR, ALT)); m.cut_disc(FLOOR, 108, 48, 4, .8, ("q",))
    m.board(91, 45, "DEEP WATER\nKeep off.")
    m.checkpoint(90, 50)
    m.ent("qdc_hulklair", 108, 48, 26, height=980)
    for x, y in ((121, 44), (121, 52)):
        m.ent("qdc_chest", x, y, 0, angle=180, ch_gear=1, ch_rarity=3, ch_gold=160, ch_potions=1) if m.free(x, y) else None

    # --- worth the walk --------------------------------------------------------------------------------------------------------------------
    for x, y, q in ((60, 13, 2), (86, 17, 3), (42, 16.6, 2), (99, 20.4, 3), (63, 76, 3), (80, 79, 2), (42, 80, 2), (74, 58, 2), (56, 40, 2)):
        if m.free(int(x), int(y)):
            m.treasure(x, y, q, 110)
    for x, y, a, k in ((47, 44, 200, 15), (76, 72, 40, 14), (90, 21, 120, 16)):
        m.scenery("fallen", x, y, 1, a)
        m.ent("qdc_note", x + 1.2, y - 1, 2, count=k, angle=30)
    for x, y in ((48, 50), (62, 47), (80, 50), (44, 66), (42, 32), (60, 66), (74, 26), (90, 74), (94, 24)):
        if m.free(x, y):
            m.lantern(x, y, 230)

    # --- who stayed -----------------------------------------------------------------------------------------------------------------------------
    m.pack(54, 45, 5, (CURED, 4, 1), (CURED, 1, 0)); m.pack(70, 46, 6, (CRAB, 4, 1), (CURED, 3, 1)); m.pack(84, 49, 5, (FLENSER, 2, 0), (CURED, 4, 1))
    m.pack(60, 27, 5, (CURED, 5, 1), (FLENSER, 1, 0)); m.pack(74, 18, 5, (CURED, 4, 1), (LURE, 1, 0)); m.pack(88, 16, 5, (FLENSER, 3, 0)); m.pack(44, 27, 4, (CURED, 5, 1))
    m.pack(58, 68, 5, (FLENSER, 3, 1), (FLENSER, 1, 0)); m.pack(70, 78, 5, (CRAB, 5, 1), (HAND, 1, 0)); m.pack(84, 73, 5, (CURED, 4, 0), (LURE, 1, 0)); m.pack(46, 74, 5, (FLENSER, 2, 0), (CURED, 3, 1))
    m.pack(96, 70, 4, (HAND, 3, 0), (CURED, 3, 1)); m.pack(100, 27, 4, (CRAB, 4, 0)); m.pack(62, 56, 4, (CURED, 6, 1)); m.pack(78, 34, 5, (CRAB, 4, 1), (FLENSER, 1, 0))
    m.lurkers(12, ((CURED, 4, 1),), ((CRAB, 4, 1),), ((FLENSER, 2, 0),), ((CURED, 3, 1), (HAND, 1, 0)))
    m.tors()
    m.banks("sal_bank")
    m.thicket()
    m.finish()
    return m
