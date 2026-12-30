"""qdc_grike.map: the Grike, a long crack under the Clints with a river at the bottom.

Walked from south to north like everything else here, except where it can't be:
twice the floor is somewhere else, and there is a rope (src/ssqc/ropes.qc).
Its walls are low where they stand between you and the camera (bank_z), which
is also why it looks as if somebody had taken the lid off.
"""
import math

from qmap import ALT, FLOOR, HAZARD, SOLID, TILE, WATER, box, prism, shard
from clints import CLINTS, DELVER, GRIKE, LIME, POWDER, SCRAG, WETHER, Gorge
from town import GROUND

HAND, LURE, CRAB = 21, 22, 14
DARK = dict(LIME,
    floor="grk_floor", floor2="clt_gravel", side="grk_wall", wall="grk_wall", wall2="grk_wall2", trim="grk_wall", pillar="grk_wall", cracked="grk_wall",
    hazard="*water_clints", ceil=760, patch=.22, ambient=0, ambient_color="0.5 0.6 0.7", light_step=99, minlight=20, wall_mix=.4, sky="grk_wall", rail=700,
    bank=(150, 190, 230, 170, 210, 250), bank_step=3, bank_top="grk_top",
    tiles={**GROUND, "y": "clt_path", "x": "clt_gravel", "q": "clt_gravel", "g": "clt_gravel", "f": "clt_slab", "k": "mar_plank", "n": "mar_plank"},
    world={})


class Crack(Gorge):
    SWAP = {"fel_rock": "grk_wall", "fel_bank": "grk_wall", "fel_grass": "grk_top", "clt_rock": "grk_wall", "clt_turf": "grk_wall2", "clt_bank": "grk_wall", "clt_grass": "grk_wall", "wod_rock": "grk_wall", "wod_bank": "grk_wall", "vil_dirt": "clt_gravel"}

    def bank_z(self, x, y):
        z = super().bank_z(x, y)
        if any(self.at(x + i, y + j) != SOLID for j in (1, 2, 3) for i in (0, -1, 1)):
            return 26 + 14 * self.noise(x, y, 2)
        return z

    def reach(self, blocked, jump=True, start=None):
        """On paper a rope is as good as a plank."""
        over = [(x, y) for y in range(self.h) for x in (23, 24, 25) if self.g[y][x] == HAZARD]
        for x, y in over:
            self.g[y][x] = FLOOR
        seen = super().reach(blocked, jump, start)
        for x, y in over:
            self.g[y][x] = HAZARD
        return seen - set(over)

    def chasm(self, x1, x2, y1, y2):
        """Where the floor isn't: from the tile y1 to the tile y2, between two walls."""
        south, north = [], []
        for x in range(self.w):
            a, b = y1, y2
            if x1 <= x <= x2:
                a, b = y1 + (self.noise(x, 5, 2) > .55), y2 - (self.noise(x, 8, 2) > .6)
                for y in range(a, b + 1):
                    self.g[y][x] = HAZARD
            south.append(a - 1); north.append(b + 1)
        self.gorges.append((south, north))
        return self.pos(0, y1 - .5)[1], self.pos(0, y2 + .5)[1]

    def rope(self, x, y, high=286, reach=250):
        """y in units. It comes down out of the dark. (There was a beam from wall to wall. Seen
        from above it was a black bar across the ledge you are jumping for)"""
        px = self.pos(x, 0)[0]
        self.ents.append(("qdc_rope", (px, y, high), dict(height=reach)))
        self.ents.append(("light", (px, y, 110), dict(light=560, _color="0.8 0.93 1")))
        self.ents.append(("light", (px, y, -330), dict(light=620, _color="0.35 0.75 0.8")))
        self.ents.append(("light", (px, y - 40, high - 30), dict(light=380, _color="0.9 0.97 1")))

    def spike(self, x, y, h, w):
        """Up from the floor, for as long as it has been dripping."""
        px, py, _ = self.pos(x, y)
        r, z, q = self.rng, -4, w
        ring = [(math.cos(a * math.tau / 7), math.sin(a * math.tau / 7)) for a in range(7)]
        while z < h:
            s = min(h - z + 1, r.uniform(16, 30))
            self.detail.append(prism([(round(px + i * q), round(py + j * q)) for i, j in ring], round(z), round(z + s), "grk_wall2", scale=.6))
            z += s; q = max(3.4, q * r.uniform(.66, .84))
        self.use(int(round(x)), int(round(y)))

    def damp(self):
        r = self.rng
        for y in range(2, self.h - 2):
            for x in range(2, self.w - 2):
                if self.at(x, y) not in (FLOOR, ALT, "x") or (x, y) in self.used_tiles:
                    continue
                edge = sum(self.at(x + i, y + j) == SOLID for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                if edge and r.random() < .16:
                    self.spike(x + r.uniform(-.2, .2), y + r.uniform(-.2, .2), r.uniform(26, 92), r.uniform(11, 19))
                elif edge and r.random() < .22:
                    self.grow_at("fern", x, y, 0, .6, 1)
                elif edge and r.random() < .2:
                    px, py, _ = self.pos(x, y)
                    self.ents.append(("qdc_scenery", (px, py, 0), dict(netname="fungus", height=round(r.uniform(.6, 1.1), 2), angle=r.randrange(360))))
                    self.ents.append(("light", (px, py, 34), dict(light=110, _color="0.45 1 0.75")))
                elif r.random() < .03:
                    self.rocks(x, y, 2, 16, "grk_wall", 20)


def shaft(m, x, y, light=520, tall=300, colour="0.85 0.95 1"):
    """Daylight, from a crack a long way up."""
    m.light_at(x, y, tall, light, colour); m.light_at(x, y, 60, light * .45, colour)


def grike():
    m = Crack("qdc_grike", GRIKE, "The Grike", 48, 92, DARK, 263)
    m.falls = []
    m.corner = lambda i, j: m.pos(i - .5, j - .5)[:2]
    r, D, W = m.rng, m.detail, m.world
    way = ((22, 6), (22, 11), (27, 16), (24, 23), (24, 27))
    m.trail(*way, r=2, sway=1)
    m.cut_disc(FLOOR, 25, 16, 5.6, .7); m.cut_disc(FLOOR, 16, 19, 3.6, .6); m.trail((25, 17), (16, 19), r=1.4)
    m.rect(FLOOR, 18, 25, 13, 13)                                   # the first of them, and its two sides
    m.trail((24, 36), (20, 42), (24, 48), r=2, sway=1)
    m.cut_disc(FLOOR, 21, 44, 6.6, .7); m.cut_disc(FLOOR, 33, 45, 4, .6); m.trail((22, 45), (33, 45), r=1.4)
    m.rect(FLOOR, 18, 51, 13, 17)
    m.trail((24, 49), (24, 53), r=2.4, sway=.4)
    m.cut_disc(FLOOR, 24, 74, 8.4, .6); m.rect(FLOOR, 21, 66, 7, 6)
    m.trail((30, 78), (36, 82), r=1.6, sway=.5)
    a1, b1 = m.chasm(17, 31, 28, 33)
    a2, b2 = m.chasm(17, 31, 54, 63)
    for y in (24, 25, 26, 27, 34, 35, 36, 52, 53, 64, 65):          # ledges to run up on
        for x in range(20, 29):
            m.g[y][x] = FLOOR
    m.set_start(21, 7)
    m.exit = (22, 5)
    for x, y, k in ((16, 19, 2.2), (20, 47, 2), (29, 71, 1.8)):
        m.cut_disc(WATER, x, y, k, .4, (FLOOR,))
    m.trail(*way, r=1, sway=1, ch="y", only=(FLOOR,))
    m.trail((24, 34), (24, 36), (20, 42), (24, 48), (24, 53), r=1, sway=1, ch="y", only=(FLOOR,))
    m.cut_disc("f", 24, 75, 4.4, .4, (FLOOR,))
    m.arrive(21, 8, CLINTS, 90)
    m.way(22, 4, CLINTS, "daylight, and the Clints", 64)
    m.way(37.4, 82.4, CLINTS, "a crack with grass at the top of it", 56)
    m.light_at(22, 4, 80, 520, "0.9 0.97 1"); m.light_at(37.4, 82.4, 90, 460, "0.9 0.97 1")

    m.rope(24, (a1 + b1) / 2)
    m.rope(24, a2 + 190); m.rope(24, b2 - 190)
    # You swing across the screen, from left to right. The camera is round before you come to the
    # edge, and stays so until you have your feet on the other side
    m.view(12, 26.4, 36, 35.6, 5, 90, 6, .1, across=True)
    m.view(12, 52.4, 36, 65.6, 5, 90, 6, .28, across=True)
    m.board(27.4, 26.2, "ROPE\nRun, jump, hold on. Let go when it's going your way.\nThat's the whole of the Rule, really.")
    m.board(27.4, 52.4, "TWO ROPES\nAs above.")
    for y in (26, 35, 52.6, 65):
        for x in (20, 28):
            m.scenery("ropepost", x, y, .8, 270, 8)
    for x, y in ((21, 26), (27, 35), (21, 52), (27, 66)):
        m.lantern(x, y, 260)
    m.checkpoint(22, 24); m.checkpoint(26.6, 36.6); m.checkpoint(22, 51); m.checkpoint(26, 66.6)

    shaft(m, 25, 16); shaft(m, 21, 43, 560); shaft(m, 24, 75, 460, 330, "1 0.95 0.8"); shaft(m, 33, 45, 380)
    m.scenery("fallen", 14.6, 21.4, 1, 40); m.ent("qdc_note", 16, 21.6, 2, count=18, angle=60)
    m.treasure(34, 47, 2, 90)
    m.crate((31, 42), (32, 42)); m.barrel((35, 43)); m.scenery("orecart", 30.4, 47, 1, 30, 20)
    # somebody's hoard. They walled themselves in with it, and it wasn't a good idea
    m.scenery("goldpile", 21.6, 78.6, 1, 250, 0); m.scenery("goldpile", 26.6, 78.8, .9, 300, 0); m.scenery("saint", 20.4, 76, 1.2, 290, 18); m.scenery("saint", 27.8, 76, 1.2, 250, 18)
    m.ent("qdc_chest", 24, 78.6, 0, angle=270, ch_hoard=2)
    m.use(23, 77, 3, 3)
    m.light_at(24, 77, 70, 170, "1 0.82 0.45")
    m.scenery("throne", 24, 80.4, 1.1, 270, 20)

    m.pack(25, 16, 4, (CRAB, 4, 1), (DELVER, 2, 1)); m.pack(16, 18, 3, (HAND, 1, 0), (CRAB, 2, 1))
    m.pack(20, 43, 5, (DELVER, 5, 1), (POWDER, 1, 0), (WETHER, 1, 0)); m.pack(33, 45, 3, (DELVER, 2, 1), (WETHER, 1, 0)); m.pack(22, 47, 3, (CRAB, 4, 1))
    m.named(31, 24, 74)
    m.pack(24, 72, 5, (WETHER, 1, 0), (CRAB, 4, 1))
    m.ledges()
    m.damp()
    m.finish()
    return m
