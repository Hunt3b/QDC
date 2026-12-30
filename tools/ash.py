"""qdc_ash.map: the Scorched March, and qdc_roost.map, the top of its castle.

Nobody will tell you how to get here (src/ssqc/ash.qc has the rest of it).
South: where you come out. The middle: a town with its doors shut and half its
roofs gone. North: a moat, a bridge, and a castle with its gate open, which in
all its years it never was.
"""
import math

from qmap import ALT, FLOOR, HAZARD, HOUSE, METAL, SOLID, TILE, WATER, box, prism, roof
from homes import common
from town import GROUND
from wood import Wood
from fell import MOOR, Moor
from rime import High

WOODS, ASH, UNDER, HALLS, ROOST = 8, 17, 18, 19, 20
MACER, BULWARK, CENSER, WYRMLING, HUSK = 30, 31, 32, 33, 13
REEVE, SHEPHERD, PRIEST, SMITH, SQUIRE = 17, 18, 19, 20, 21       # src/ssqc/ash.qc

MARCH = dict(MOOR, hazard="*lava_coal",
    floor="ash_floor", floor2="ash_road", metal="ash_road", side="rim_rock", wall="ash_floor", wall2="rim_rock", trim="rim_rock", pillar="rim_rock", cracked="rim_rock",
    ambient=150, ambient_color="0.85 0.68 0.6", raised="ash_floor", minlight=24, patch=0.3, wall_mix=0.4,
    bank=(48, 60, 74, 54, 86, 66), bank_top="ash_floor",
    tiles={**GROUND, "y": "ash_road", "x": "ash_floor", "k": "mar_plank", "g": "ash_grass", "q": "ash_glass", "f": "ash_field"},
    world=dict(_sunlight=265, _sun_mangle="-130 -30 0", _sunlight_color="1 0.66 0.42", _sunlight2=225, _sunlight2_color="0.62 0.5 0.5"))
CROWN = dict(MARCH, floor="kep_floor2", floor2="kep_floor", metal="kep_floor", side="kep_wall", wall="kep_wall", wall2="kep_wall2", bank=(40, 52, 40, 64, 40, 46), bank_top="kep_floor2", ambient=170, patch=.3,
             tiles={**GROUND, "y": "kep_floor", "x": "ash_floor", "q": "ash_glass", "k": "mar_plank", "g": "kep_floor2"},
             hazard="*lava_oil", hazard_light=260, hazard_color="1 0.6 0.2",
             world=dict(_sunlight=250, _sun_mangle="-130 -26 0", _sunlight_color="1 0.6 0.34", _sunlight2=190, _sunlight2_color="0.66 0.46 0.46"))


class March(High):
    SWAP = {"vil_dirt": "ash_road", "fel_rock": "rim_rock", "fel_bank": "ash_floor", "fel_grass": "ash_grass", "wod_rock": "rim_rock", "wod_bank": "ash_floor", "fel_heath": "ash_floor"}

    def thicket(self):
        r, n = self.rng, 0
        near = lambda x, y, k: any(not self.solid(i, j) for i in range(max(0, x - k), min(self.w, x + k + 1)) for j in range(max(0, y - k), min(self.h, y + k + 1)))
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                c, z = self.at(x, y), 0
                if c == SOLID and near(x, y, 4):
                    z = self.bank_z(x, y) - 4
                    kind = "burnttree" if r.random() < (.17 if y > 34 else .06) else (r.choice(("tree1", "tree2", "pine3")) if r.random() < .16 else ("bracken" if r.random() < .3 else None))
                elif c in (FLOOR, ALT, "g") and (x, y) not in self.used_tiles:
                    kind = "bracken" if r.random() < (.12 if y < 34 else .04) else None
                else:
                    continue
                if not kind:
                    continue
                px, py, _ = self.pos(x + r.uniform(-.4, .4), y + r.uniform(-.4, .4))
                size = {"burnttree": r.uniform(1, 1.7), "bracken": r.uniform(.7, 1.4)}.get(kind, r.uniform(.42, .62))
                self.ents.append(("qdc_scenery", (px, py, z), dict(netname=kind, height=round(size, 2), angle=r.randrange(360))))
                n += 1
        print(f"  {self.name}: {n} growing")

    def tors(self, tries=9000, apart=4.8):
        r, put, n = self.rng, [], 0
        for _ in range(tries):
            x, y = r.uniform(5, self.w - 6), r.uniform(5, self.h - 6)
            i, j = int(round(x)), int(round(y))
            if not self.free(i - 1, j - 1, 3, 3) or any(math.hypot(x - p, y - q) < apart * (.7 + self.noise(i, j, 9)) for p, q in put):
                continue
            put.append((x, y)); n += 1
            k = r.random()
            if k < .42:
                self.boulder(x, y, r.uniform(20, 44))
            elif k < .88:
                self.tall("burnttree", x, y, r.uniform(.8, 1.5), 9)
            else:
                self.scenery(r.choice(("deadsheep", "deadsheep", "deadcow")), x, y, 1, None, 0)
        print(f"  {self.name}: {n} things to get behind")

    def shell_of(self, x, y, w, d):
        """A house that has had it."""
        self.ruin(x, y, w, d)
        self.scenery("burntframe", x + w / 2 - .5, y + d / 2 - .3, 1.2, self.rng.choice((250, 270, 290)), 20)
        self.ent("qdc_smoke", x + w / 2, y + d / 2, 40)

    def glass(self, x, y, k):
        """Where it breathed on the ground."""
        self.cut_disc("x", x, y, k + 1.2, .9, (FLOOR, ALT, "f", "g", "y"))
        self.cut_disc("q", x, y, k, .6, (FLOOR, ALT, "x", "f", "g", "y"))
        self.light_at(x, y, 26, 170, "1 0.42 0.12", 1)
        self.ent("qdc_smoke", x, y, 6)


def moated():
    """The March, with a ditch round its castle that goes a good deal further down than a ditch (tools/clints.py)."""
    from clints import Gorge

    class Moated(March, Gorge):
        SWAP = {**March.SWAP, "clt_rock": "rim_rock", "clt_turf": "ash_floor"}
        FALLS = "lava_fall", "*lava_coal"
    return Moated


def castle(m, x, y):
    """The curtain wall and what is behind it. (x, y): the middle of the gate."""
    D, W, r = m.detail, m.world, m.rng
    X1, X2, Y1, Y2 = x - 22, x + 22, y, y + 27

    def wall(i, j, w, d, h, tex="kep_wall", top=18):
        m.rect(HOUSE, i, j, w, d)
        a, b, _ = m.pos(i - .5, j - .5)
        c, e = a + w * TILE, b + d * TILE
        W.append(box(a + 4, b + 4, 0, c - 4, e - 4, h, tex))
        D.extend([box(a, b, 0, c, e, 12, "kep_trim"), box(a, b, h - 8, c, e, h, "kep_trim")])
        q = a + 4
        while q < c - 20:                                          # merlons, front and back
            D.extend([box(q, b, h, q + 26, b + 14, h + top, "kep_wall2"), box(q, e - 14, h, q + 26, e, h + top, "kep_wall2")])
            q += 50
        q = b + 30
        while q < e - 40:
            D.extend([box(a, q, h, a + 14, q + 26, h + top, "kep_wall2"), box(c - 14, q, h, c, q + 26, h + top, "kep_wall2")])
            q += 50

    def tower(i, j, r_, h, roofed=False):
        for yy in range(int(j - r_), int(j + r_) + 1):
            for xx in range(int(i - r_), int(i + r_) + 1):
                if math.hypot(xx - i, yy - j) <= r_ + .3:
                    m.g[yy][xx] = HOUSE
        px, py, _ = m.pos(i, j)
        ring = lambda k: [(round(px + k * math.cos(a * math.tau / 12 + .13)), round(py + k * math.sin(a * math.tau / 12 + .13))) for a in range(12)]
        R = (r_ + .42) * TILE
        W.append(prism(ring(R), 0, h, "kep_wall"))
        D.extend([prism(ring(R + 8), 0, 16, "kep_trim"), prism(ring(R + 9), h - 14, h, "kep_trim")])
        for a in range(12):
            if a % 2:
                k = a * math.tau / 12
                q, s = px + (R - 5) * math.cos(k), py + (R - 5) * math.sin(k)
                D.append(box(q - 12, s - 12, h, q + 12, s + 12, h + 24, "kep_wall2"))
        D.append(box(px - 8, py - R - 3, h * .5, px + 8, py - R + 12, h * .5 + 46, "qdc_black"))
        m.lit = getattr(m, "lit", 0) + 1
    H = 168
    wall(X1, Y1, 19, 3, H); wall(x + 4, Y1, 19, 3, H)
    wall(X1, Y1 + 3, 3, Y2 - Y1 - 3, H); wall(X2 - 2, Y1 + 3, 3, Y2 - Y1 - 3, H)
    for i, j in ((X1 + 1, Y1 + 1), (X2 - 1, Y1 + 1)):
        tower(i, j, 2.4, 220)
    tower(x - 5.4, Y1 + .6, 2.1, 232); tower(x + 5.4, Y1 + .6, 2.1, 232)
    # the keep itself: too big for the map, so it goes on out of it
    kx, ky = x - 13, Y2 - 6
    m.rect(HOUSE, X1, ky, 45, m.h - 3 - ky)
    a, b, _ = m.pos(kx - .5, ky - .5)
    c, w = a + 13.5 * TILE, 27 * TILE
    W.extend([box(a, b + 40, 0, a + w, b + 7 * TILE, 260, "kep_wall"), box(a + 6 * TILE, b, 0, a + w - 6 * TILE, b + 60, 300, "kep_wall2"), box(m.pos(X1 - .5, 0)[0], b + 120, 0, a, b + 7 * TILE, 200, "kep_wall2"), box(a + w, b + 120, 0, m.pos(X2 + .5, 0)[0], b + 7 * TILE, 200, "kep_wall2")])
    D.extend([box(a - 6, b + 32, 0, a + w + 6, b + 44, 20, "kep_trim"), box(a - 6, b + 30, 246, a + w + 6, b + 56, 260, "kep_trim"), box(a + 6 * TILE - 6, b - 8, 286, a + w - 6 * TILE + 6, b + 66, 300, "kep_trim")])
    q = a
    while q < a + w - 20:
        D.append(box(q, b + 30, 260, q + 30, b + 48, 284, "kep_wall2")); q += 58
    for i in range(4):                                              # buttresses, and windows with something behind them
        for s in (-1, 1):
            q = c + s * (260 + i * 150)
            if abs(q - c) < w / 2 - 20:
                D.append(box(q - 18, b + (4 if abs(q - c) > 480 else -34), 0, q + 18, b + 44, 210 - i * 10, "kep_pillar", scale=.7))
            q += s * 75
            if abs(q - c) < w / 2 - 40:
                f = b + 40 if abs(q - c) > 480 else b
                D.extend([box(q - 20, f - 4, 96, q + 20, f + 2, 182, "kep_glass"), box(q - 27, f - 8, 88, q + 27, f + 2, 96, "kep_trim")])
                m.ents.append(("light", (q, f - 40, 130), dict(light=230, _color="1 0.55 0.22")))
    # and its door
    D.extend([box(c - 62, b - 6, 0, c + 62, b + 1, 150, "qdc_black"), box(c - 92, b - 30, 0, c - 62, b + 4, 170, "kep_pillar"), box(c + 62, b - 30, 0, c + 92, b + 4, 170, "kep_pillar"), box(c - 104, b - 34, 150, c + 104, b + 4, 178, "kep_trim"),
              box(c - 100, b - 70, 0, c + 100, b - 30, 12, "kep_floor2"), box(c - 116, b - 96, 0, c + 116, b - 70, 6, "kep_floor2")])
    return kx + 13, ky


def ash():
    from wider import carve, furnish, more
    m = moated()("qdc_ash", ASH, "The Scorched March", 100 + more("qdc_ash"), 132, MARCH, 87)
    m.corner = lambda i, j: m.pos(i - .5, j - .5)[:2]
    r, D, W = m.rng, m.detail, m.world

    # --- where you can walk -------------------------------------------------------------------------
    way = ((22, 6), (26, 14), (36, 20), (46, 26), (50, 36), (50, 60), (52, 72), (50, 84), (50, 92))
    m.trail(*way, r=2.4, sway=1.2)
    for p in (((36, 20), (52, 14), (70, 14), (84, 18)), ((50, 26), (66, 28), (80, 34)), ((52, 72), (34, 74), (18, 70)), ((52, 74), (70, 72), (84, 66)), ((18, 70), (12, 56), (14, 40), (24, 28)), ((84, 66), (88, 50), (80, 34)), ((34, 74), (22, 84)), ((70, 72), (82, 82))):
        m.trail(*p, r=2.0, sway=2)
    for x, y, k in ((22, 7, 4.6), (84, 18, 5), (82, 34, 6), (16, 70, 7), (84, 66, 7), (13, 44, 6), (22, 85, 4), (82, 83, 4), (52, 74, 6), (24, 26, 5)):
        m.cut_disc(FLOOR, x, y, k, .8)
    for y in range(33, 64):                                                      # Emberley
        for x in range(29, 73):
            m.g[y][x] = FLOOR
    m.trail(*way, r=1.2, sway=1.2, ch="y", only=(FLOOR,))
    m.trail((30, 48), (50, 47), (72, 48), r=1.2, sway=.5, ch="y", only=(FLOOR,))
    m.cut_disc(METAL, 50, 47, 5.6, .3, (FLOOR, "y"))
    m.set_start(22, 7)
    m.exit = (22, 5)
    carve(m)
    m.clearings(((22, 6, 8), (50, 47, 24), (50, 100, 24)), thick=.26, size=12)
    for y in range(86, 129):                                                     # room for a castle
        for x in range(22, 79):
            m.g[y][x] = FLOOR if y < 116 else SOLID
    m.fill_pockets()
    m.arrive(22, 8, WOODS, 90)
    m.way(22, 4.4, WOODS, "the gap in the trees, and the Tithewood", 80)

    # --- fields. There was barley in them ----------------------------------------------------------------
    for fx, fy, fw, fh in ((60, 10, 14, 7), (74, 26, 13, 8), (8, 36, 12, 9), (9, 62, 13, 9), (76, 58, 14, 9)):
        for y in range(fy, fy + fh):
            for x in range(fx, fx + fw):
                if m.at(x, y) in (FLOOR, SOLID) and 3 < x < 96:
                    m.g[y][x] = "f"
            x = fx
            while x < fx + fw:
                n = r.randint(2, 4)
                if r.random() < .22:                                             # what's left standing
                    a, b, _ = m.pos(x - .5, y)
                    D.append(box(a + 4, b - 10, 0, a + min(n, fx + fw - x) * TILE - 4, b + 4, 20, "vil_wheat", top="ash_floor", scale=.375))
                x += n
    for x, y, k in ((66, 13, 2.2), (80, 30, 2.8), (13, 41, 2.6), (15, 67, 2.4), (83, 62, 2.6), (40, 24, 1.8), (54, 68, 2), (60, 80, 1.7), (38, 82, 2), (24, 28, 1.6)):
        m.glass(x, y, k)
    for x, y, what in ((62, 15.6, "deadsheep"), (64, 10.6, "deadsheep"), (70, 16, "deadsheep"), (77, 27.6, "deadcow"), (84, 28.4, "deadcow"), (10, 38, "deadsheep"), (17.4, 43, "deadsheep"), (12, 47, "deadsheep"), (18, 64, "deadcow"),
                       (11, 69.4, "deadcow"), (79, 60, "deadsheep"), (88, 64.4, "deadsheep"), (81.4, 66.4, "deadcow"), (30, 18.4, "deadsheep"), (45, 21, "deadcow"), (56, 76, "deadsheep"), (44, 78, "deadcow")):
        m.scenery(what, x, y, 1, r.randrange(360), 0)
    for x, y in ((73.6, 12), (72.6, 32), (22, 40), (8, 60), (90, 58)):
        if not m.solid(int(x), int(y)):
            m.scenery("burnttree", x, y, 1.5, None, 9)
    m.shell_of(56, 17, 5, 3); m.shell_of(86, 36, 5, 3); m.shell_of(20, 54, 4, 3) if not m.solid(21, 55) else None

    # --- where you come out -----------------------------------------------------------------------------------
    m.scenery("impaled", 18.6, 9, 1, 300, 12)
    m.board(26, 11.4, "EMBERLEY, 1 mile.\nPut your fire out. It thinks it is another one.")
    m.lantern(19.8, 6.6, 230)
    m.checkpoint(25, 9)

    # --- Emberley ------------------------------------------------------------------------------------------------
    m.ents.append(("qdc_haven", (*m.corner(29, 33), 0), dict(qdc_size=f"{44 * TILE} {31 * TILE} 0")))
    H = (("vil_roof2", "vil_timber"), ("mar_shingle", "vil_timber"), ("vil_roof", "vil_timber"))
    for i, (x, y, w, d, f) in enumerate(((37, 53, 6, 4, 2), (56, 53, 7, 4, 2), (32, 41, 5, 4, 2), (64, 41, 5, 4, 1), (38, 36, 5, 3, 1), (57, 36, 5, 3, 2), (65, 54, 5, 4, 1))):
        m.house(x, y, w, d, f, *H[i % 3], lit=i != 3, sign="vil_banner" if i in (0, 1) else None, who=100 + i, room=common)
    m.shell_of(30, 53, 5, 4); m.shell_of(66, 36, 5, 3); m.shell_of(31, 36, 5, 3); m.shell_of(45, 57, 4, 3)
    m.scenery("statue", 50, 48.6, 2.1, 270, 26)                                    # somebody's saint, with somebody else's bird on the wrist
    m.board(53.4, 45.6, "ST. EUSTACE OF THE GLOVE\nHe knew when to let go.")
    m.scenery("deadcow", 45.4, 42.4, 1.1, 200, 0)
    for x, y in ((44, 51), (56.4, 51), (44, 43), (56.4, 43), (47.4, 35), (53, 35), (47.4, 61.6), (53.4, 61.6), (35, 48.8), (66, 49.4)):
        m.lamp(x, y); m.use(int(round(x)), int(round(y)))
    for i in range(12):
        m.grave(34 + (i % 6) * 1.2, 59.6 + (i // 6) * 1.7)
    from make_levels import stall
    stall(m, 42.6, 49.4, 10, "vil_banner", "1 0.62 0.3"); stall(m, 58.6, 47, 11, "vil_roof2", "0.75 0.6 1")
    m.use(41, 49, 3, 2); m.use(57, 46, 3, 2)
    m.crate((60, 51), (61, 51), (36, 51)); m.barrel((63, 52), (55, 40), (38, 41)); m.urn((41, 44), (62, 45))
    for k, x, y, roam in ((REEVE, 50, 43.4, 0), (SHEPHERD, 44, 46, 70), (PRIEST, 38, 58, 70), (SMITH, 56, 48.6, 50), (SQUIRE, 57.4, 59.4, 40),
                          (1, 47, 51, 220), (1, 60, 43, 200), (2, 53, 53, 220), (2, 40, 45, 200), (3, 41, 60.6, 160), (4, 48.4, 34.4, 0), (4, 52, 34.4, 0), (4, 48.4, 62.6, 0), (4, 52, 62.6, 0), (1, 62, 58, 160), (2, 36, 46, 160)):
        m.folk(k, x, y, roam)
    m.checkpoint(50, 39)

    # --- the road to the gate -----------------------------------------------------------------------------------------
    m.gibbet(45.6, 68); m.gibbet(56.4, 69, "hung"); m.gibbet(45.4, 78, "hung"); m.gibbet(55, 82)
    m.board(46.6, 72.4, "NO HAWKERS\nNO HERALDS\nNO FLAME")
    m.scenery("impaled", 47, 86.4, 1, 280, 12); m.scenery("impaled", 53.4, 86.4, 1, 255, 12)
    for x in range(23, 78):                                                       # the moat, and what they poured in it
        for y in range(89, 93):
            m.g[y][x] = HAZARD if x not in range(47, 54) else "n"
    m.falls = []
    m.gorges.append(([88] * m.w, [93] * m.w))
    a, b, _ = m.pos(46.5, 88.5)                                                    # what carries you over: oak, on two legs of stone
    W.append(box(a, b - 20, -10, a + 7 * TILE, b + 4 * TILE + 20, -3, "vil_beam"))
    for i in range(18):
        D.append(box(a + r.uniform(-5, 4), b - 12 + i * 15.6, -3, a + 7 * TILE + r.uniform(-4, 5), b + 2 + i * 15.6, r.choice((0, 0, 0, 1)), "mar_plank", scale=.5, ofs=(r.randrange(64), r.randrange(64))))
    for q in (90, 90 + 4 * TILE - 40 - 50):
        W.append(box(a + 40, b + q - 30, m.BASE, a + 7 * TILE - 40, b + q, -10, "kep_wall2"))
        D.append(box(a + 24, b + q - 38, -40, a + 7 * TILE - 24, b + q + 8, -10, "kep_trim"))
    m.rails(a + 2, a + 7 * TILE - 2, b, b + 4 * TILE)
    for x, wide in ((31, 1.6), (40, 2.4), (60, 2.4), (69, 1.6)):                      # and what they pour in it, still
        px, py, _ = m.pos(x, 92.5)
        k = wide * TILE / 2
        D += [box(px - k - 14, py - 26, -8, px + k + 14, py + 46, 10, "kep_trim"), box(px - k, py + 6, 10, px + k, py + 46, 34, "kep_wall2"), box(px - k + 6, py + 2, 12, px + k - 6, py + 8, 30, "qdc_grate", scale=.5)]
        m.falls.append((x, 93, None, (round(px - k), round(py - 32), m.LIQUID - 3, round(px + k), round(py - 24), -7)))
    m.shine("1 0.45 0.14", 520, 5)
    m.view(48, 87, 52, 93, 6, 0, 15, .2)                                            # the castle, as it wants to be seen
    kx, ky = castle(m, 50, 95)
    for s in (-1, 1):                                                              # the bridge has chains on it
        px, py, _ = m.pos(50 + s * 3.6, 88.4)
        D += [box(px - 9, py - 9, 0, px + 9, py + 9, 70, "vil_beam"), box(px - 4, py, 58, px + 4, py + 5.6 * TILE, 63, "qdc_metal")]
        m.scenery("firebowl", 50 + s * 4.3, 86.8, 1.2, None, 12)
        m.light_at(50 + s * 4.3, 86.4, 80, 320, "1 0.6 0.24", 1)
    a, b, _ = m.pos(46.5, 94.5)
    D += [box(a, b + 20, 152, a + 7 * TILE + 40, b + 120, 196, "kep_wall2"), box(a, b + 16, 146, a + 7 * TILE + 40, b + 124, 154, "kep_trim")]
    for i in range(8):                                                              # a portcullis, up, and staying up
        D.append(box(a + 16 + i * 60, b + 60, 118, a + 24 + i * 60, b + 68, 156, "qdc_metal"))
    m.ent("qdc_oilgate", 50, 96, 160)                                               # and somebody still on the roof

    # --- the bailey ------------------------------------------------------------------------------------------------------
    m.checkpoint(50, 101)
    m.cut_disc(METAL, 50, 107, 4.6, .4, (FLOOR, ALT))
    m.scenery("wheel", 38, 108, 1.1, 290, 24); m.scenery("impaled", 61, 104.6, 1.1, 240, 12); m.scenery("impaled", 63.4, 107, 1, 250, 12); m.scenery("block", 41.4, 104, 1, 300, 14)
    m.glass(50, 107, 2.6)
    m.scenery("deadcow", 58, 109, 1.1, None, 0); m.scenery("ribs", 43, 111, 2, 200, 14)
    for x, y in ((45, 113), (55, 113), (34, 101), (66, 101), (34, 112), (66, 112)):
        m.scenery("firebowl", x, y, 1.2, None, 12)
        m.light_at(x, y - .4, 80, 320, "1 0.6 0.24", 1)
    for x in (46.4, 53.6):
        m.scenery("statue", x, 113.2, 1.6, 270, 18)
    m.way(50, ky - 1 + .3, HALLS, "the castle hall", 56)
    m.ent("qdc_keepdoor", 50, ky - 1, 28)                                           # barred from inside, the first time
    m.arrive(49, 108, HALLS); m.arrive(49, 110, ROOST)
    # the postern: down
    x, y = 71, 109                                                                   # against the east wall
    px, py, _ = m.pos(x, y)
    m.rect(HOUSE, 68, 111, 3, 3)
    a, b, _ = m.pos(67.5, 110.5)
    W.append(box(a, b + 10, 0, a + 192, b + 192, 96, "und_wall"))
    D += [roof(a - 10, b - 4, a + 202, b + 200, 96, 60, "vil_roof2", "und_wall"), box(a + 60, b + 4, 0, a + 132, b + 11, 84, "qdc_black"), box(a + 44, b - 6, 0, a + 60, b + 12, 92, "kep_trim"), box(a + 132, b - 6, 0, a + 148, b + 12, 92, "kep_trim"), box(a + 44, b - 6, 84, a + 148, b + 12, 96, "kep_trim")]
    m.way(69, 110.2, UNDER, "the stair down, under the castle", 56)
    m.arrive(66, 106, UNDER)
    m.light_at(69, 109, 60, 280, "0.7 0.9 0.6", 1)
    m.board(66, 109.4, "GAOL. BUTTERY. OIL.\nMind your head.")

    # --- off the road ------------------------------------------------------------------------------------------------------
    for x, y, q in ((85, 18.6, 2), (84, 35, 2), (13.4, 46.4, 2), (22, 86, 3), (82.4, 84, 3), (17, 71.4, 2), (86, 68.4, 2), (61.4, 98.4, 2)):
        m.treasure(x, y, q, 90)
    m.scenery("eggs", 82, 81, 1.5, 270, 26); m.light_at(82, 80.4, 40, 260, "1 0.5 0.15", 1)
    m.scenery("eggs", 24.4, 82.6, 1.2, 270, 24)
    m.scenery("ringgate", 88, 20, 1.2, 230, 40) if m.free(87, 19, 3, 3) else None     # they were everywhere, once
    for x, y, a, k in ((86, 15.6, 200, 6), (20, 88, 40, 7)):
        m.scenery("fallen", x, y, 1, a)
        m.ent("qdc_note", x + 1.2, y - 1, 2, count=k, angle=30)
    for x, y in ((30, 16.6), (42, 27.4), (54, 30), (54, 65.4), (47, 82.6), (30, 72), (72, 75.4), (66, 26), (16, 52), (90, 56)):
        if m.free(int(round(x)), int(round(y))):
            m.lantern(x, y, 220)

    # --- who lives here now ------------------------------------------------------------------------------------------------------
    m.pack(34, 18, 5, (WYRMLING, 4, 1)); m.pack(66, 13, 6, (HUSK, 5, 1), (WYRMLING, 3, 1)); m.pack(82, 20, 5, (WYRMLING, 4, 1), (WYRMLING, 1, 0))
    m.pack(80, 32, 6, (HUSK, 5, 1), (CENSER, 1, 0)); m.pack(14, 42, 6, (HUSK, 6, 1), (WYRMLING, 2, 1)); m.pack(16, 66, 6, (WYRMLING, 5, 1), (WYRMLING, 1, 0))
    m.pack(84, 62, 6, (HUSK, 5, 1), (CENSER, 1, 0), (WYRMLING, 2, 1)); m.pack(52, 74, 5, (MACER, 4, 1), (BULWARK, 1, 0)); m.pack(34, 76, 5, (HUSK, 4, 1), (MACER, 2, 0)); m.pack(72, 74, 5, (MACER, 4, 1), (CENSER, 1, 0))
    m.pack(22, 83, 4, (WYRMLING, 4, 1), (WYRMLING, 1, 0)); m.pack(80, 84, 4, (WYRMLING, 4, 1), (WYRMLING, 1, 0))
    m.pack(50, 84, 5, (MACER, 4, 1), (MACER, 1, 0), (BULWARK, 1, 0))
    m.pack(40, 104, 5, (MACER, 5, 1), (CENSER, 1, 0)); m.pack(60, 103, 5, (MACER, 4, 1), (BULWARK, 2, 0)); m.pack(50, 110, 4, (MACER, 2, 0), (WYRMLING, 3, 1))
    furnish(m)
    m.lurkers(18, ((WYRMLING, 3, 1),), ((HUSK, 4, 1),), ((MACER, 3, 1),), ((HUSK, 3, 1), (WYRMLING, 2, 1)))
    m.tors()
    m.ledges()
    m.banks("ash_floor")
    m.thicket()
    m.finish()
    return m


def roost():
    """A great round floor with the sky over it, and the family's furniture."""
    m = March("qdc_roost", ROOST, "The Broken Crown", 64, 72, CROWN, 91)
    r, D, W = m.rng, m.detail, m.world
    cx, cy = 32, 40
    m.cut_disc(FLOOR, cx, cy, 21.4, .3)
    m.trail((32, 6), (32, 20), r=2.6, sway=0, rough=0)
    m.cut_disc("y", cx, cy, 15, .1, (FLOOR,)); m.cut_disc(FLOOR, cx, cy, 13.6, .1, ("y",)); m.cut_disc("y", cx, cy, 6, .1, (FLOOR,)); m.cut_disc(FLOOR, cx, cy, 4.8, .1, ("y",))
    for i in range(7):
        a = i * 2.4; k = 5 + (i * 37 % 11)
        m.glass(cx + k * math.cos(a), cy + k * math.sin(a), 1.2 + (i % 3) * .5)
    m.set_start(31, 7)
    m.exit = (32, 5)
    m.fill_pockets()
    m.arrive(31, 8, HALLS, 90); m.arrive(31, 10, ASH, 90)
    m.way(32, 4.6, ASH, "the stair, and the bailey", 60)
    # the crown: what is left of the drum that stood here
    for i in range(22):
        a = i * math.tau / 22 + .14
        if math.sin(a) < -.93:
            continue
        px, py, _ = m.pos(cx + 22.4 * math.cos(a), cy + 22.4 * math.sin(a))
        h = 70 + r.choice((0, 30, 80, 120, 170, 20))
        W.append(prism([(round(px + 70 * math.cos(a + q)), round(py + 70 * math.sin(a + q))) for q in (.7, 2.44, 3.84, 5.58)], 0, h, "kep_wall2" if i % 3 else "kep_wall"))
    # eight stumps to get behind when it breathes
    for i in range(8):
        a = i * math.tau / 8 + math.tau / 16
        x, y = cx + 11.4 * math.cos(a), cy + 11.4 * math.sin(a)
        px, py, _ = m.pos(x, y)
        ring = lambda k: [(round(px + k * math.cos(q * math.tau / 8 + .39)), round(py + k * math.sin(q * math.tau / 8 + .39))) for q in range(8)]
        h = (100, 84, 120, 92)[i % 4]
        W += [prism(ring(40), 0, h, "kep_pillar", scale=.7), prism(ring(50), 0, 14, "kep_trim")]
        D.append(prism(ring(47), h - 10, h, "kep_trim"))
        m.use(int(x) - 1, int(y) - 1, 3, 3)
        m.light_at(cx + 9.6 * math.cos(a), cy + 9.6 * math.sin(a), 60, 180, "1 0.5 0.2", 1)
    m.scenery("throne", 32, 59.4, 1.5, 270, 44)
    for x, k in ((22.6, 1.8), (41.6, 1.6)):
        m.scenery("eggs", x, 55, k, 270, 30)
    m.scenery("pile", 27, 57.4, 1.6, None, 20); m.scenery("ribs", 38, 57, 2.6, 250, 20); m.scenery("deadcow", 20, 47, 1.2, None, 0); m.scenery("deadcow", 44.6, 33, 1.2, None, 0)
    for x, y in ((29.4, 15), (34.6, 15), (28.6, 20), (35.4, 20)):
        m.scenery("firebowl", x, y, 1.2, None, 12)
        m.light_at(x, y, 80, 320, "1 0.6 0.24", 1)
    for x, y in ((15.6, 40), (48.4, 40), (22, 26), (42, 26)):
        m.scenery("firebowl", x, y, 1.3, None, 12)
        m.light_at(x, y, 80, 360, "1 0.55 0.2", 1)
    m.board(29.6, 10.6, "THE CROWN\nNo hoods past this stone.")
    m.checkpoint(34, 12)
    for x, y in ((28, 8), (36, 8)):
        m.ent("qdc_chest", x, y, 0, angle=270, ch_potions=2, ch_rockets=6, ch_nails=60)
        m.use(x, y)
    m.ent("qdc_dragonlair", cx, cy, 26, height=1240)
    m.light_at(cx, cy, 220, 700, "1 0.62 0.36")
    m.finish()
    return m


def gap(m):
    """In the Tithewood (tools/wood.py), at the end of a path with nothing much on it: a hole burnt through the edge of the wood.
    Nobody will mention it, and there is no board."""
    m.trail((93, 33), (96, 33), r=1.7, sway=0, rough=.4)
    m.cut_disc("x", 95, 33, 2.4, .7, (FLOOR, ALT, "y"))
    m.cut_disc("x", 91, 36, 1.3, .8, (FLOOR, ALT, "y")); m.cut_disc("x", 91.6, 40, .9, .6, (FLOOR, ALT, "y"))


def gap_things(m):
    m.scenery("deadsheep", 91.4, 38.6, 1, 40, 0)
    m.scenery("deadsheep", 92.6, 34.8, 1, 210, 0)
    m.scenery("burnttree", 95, 35.2, 1.2, None, 9); m.scenery("burnttree", 94.4, 30.8, 1.4, None, 9)
    m.light_at(95.4, 33, 50, 260, "1 0.45 0.15", 1)
    m.ent("qdc_smoke", 94.6, 34, 8)
    m.way(96, 33, ASH, "where the wood is burnt through", 58)
    m.arrive(92, 32, ASH, 180)
