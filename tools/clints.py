"""qdc_clints.map: the Clints, between Hallowmere and the Hoarfell.

Limestone, with grass on it. South to north it is one long climb with three
gorges across it, and a bridge over each; between the first two a meadow, and
between the second and the third the Priory, where nobody rings anything.
A gorge is a pit that goes a good deal further down than pits usually do
(BASE, PIT and LIQUID below), so what falls into it is somebody else's rain.
(src/ssqc/clints.qc has who lives here.)
"""
import math
import re

from qmap import ALT, FLOOR, HAZARD, HOUSE, SOLID, TILE, WATER, box, prism
from town import GROUND
from wood import HALLOWMERE
from fell import MOOR
from rime import RIME, High, raised
from homes import Room, open_house

CLINTS, GRIKE, TOWER = 25, 26, 61
DOG, SCRAG, LAMB, WOSE, DELVER, POWDER, WETHER = 4, 7, 18, 20, 34, 35, 39
PRIOR, CUDDY, TOBIT, LULL, WREN, BROTHER = 25, 26, 27, 28, 29, 30        # src/ssqc/clints.qc
SPAN = "n"                                      # what carries you over a gorge

LIME = dict(MOOR,
    floor="clt_grass", floor2="clt_turf", metal="clt_path", side="clt_rock", wall="clt_rock", wall2="clt_rock", trim="clt_rock", pillar="clt_rock", cracked="clt_rock",
    rail=960, hazard="*water_run_w", water="*water_clints", ceil=1000, patch=.3,
    ambient=150, ambient_color="0.86 0.9 0.9", raised="clt_path", minlight=22, wall_mix=0,
    bank=(46, 64, 82, 54, 100, 72), bank_top="clt_grass",
    tiles={**GROUND, "y": "clt_path", "x": "clt_slab", "q": "clt_meadow", "g": "clt_gravel", "f": "pri_floor", "k": "pri_floor", SPAN: "clt_path"},
    world=dict(_sunlight=285, _sun_mangle="64 -46 0", _sunlight_color="1 0.93 0.8", _sunlight2=185, _sunlight2_color="0.62 0.72 0.86"))
SWAPS = {"fel_rock": "clt_rock", "fel_bank": "clt_bank", "fel_grass": "clt_grass", "fel_heath": "clt_grass", "wod_rock": "clt_rock", "wod_bank": "clt_bank", "wod_floor2": "clt_grass", "vil_dirt": "clt_path", "rim_rock": "clt_rock", "rim_snow": "clt_grass"}


def strut(a, b, w, h, tex, scale=.5):
    """A beam from a to b, whichever way that is. w across, h thick."""
    d = [b[i] - a[i] for i in range(3)]
    l = math.hypot(d[0], d[1])
    s = (-d[1] / l * w / 2, d[0] / l * w / 2) if l > .1 else (w / 2, 0)
    c = lambda p, q, z: (round(p[0] + s[0] * q, 2), round(p[1] + s[1] * q, 2), round(p[2] + z, 2))
    lo, hi = -h / 2, h / 2
    P = {(e, q, z): c((a, b)[e], q, (lo, hi)[z]) for e in (0, 1) for q in (-1, 1) for z in (0, 1)}
    faces = ((P[0, -1, 1], P[0, 1, 1], P[1, -1, 1]), (P[0, -1, 0], P[1, -1, 0], P[0, 1, 0]), (P[0, 1, 0], P[1, 1, 0], P[0, 1, 1]), (P[0, -1, 0], P[0, -1, 1], P[1, -1, 0]),
             (P[0, -1, 0], P[0, 1, 0], P[0, -1, 1]), (P[1, -1, 0], P[1, -1, 1], P[1, 1, 0]))
    return ["( %s ) ( %s ) ( %s ) %s 0 0 0 %g %g" % (*(" ".join(f"{v:g}" for v in p) for p in f), tex, scale, scale) for f in faces]


class Gorge(High):
    """High ground with holes in it that go a long way down."""
    BASE, PIT, LIQUID = -640, -590, -540
    SWAP = SWAPS
    FALLS = "water_fall", "*water_run_s"             # what comes over the edge, and what is on top of it

    def __init__(self, *a):
        super().__init__(*a)
        self.gorges, self.tall_at, self.meadow = [], [], []

    def gorge(self, y, half, wind=1.0, seed=0.0, x1=0, x2=999):
        """All the way across, or from x1 to x2. Its two sides are the lists it hands back: the first tile past the edge, for every x."""
        south, north = [], []
        for x in range(self.w):
            k = wind * (math.sin(x * .21 + seed) + .6 * math.sin(x * .47 + seed * 2.3))
            a, b = round(y - half + k + .7 * self.noise(x, 3, 3)), round(y + half + k * .8 - .7 * self.noise(x, 9, 4))
            for j in range(a, b + 1):
                if max(1, x1 - 1) < x < min(self.w - 2, x2 + 1):
                    self.g[j][x] = HAZARD
            south.append(a - 1); north.append(b + 1)
        self.gorges.append((south, north))
        return south, north

    def bank_z(self, x, y):
        z = super().bank_z(x, y)
        for i, j, w, h, top in self.tall_at:
            if i <= x < i + w and j <= y < j + h:
                z = max(z, top - 22 * self.noise(x, y, 2) + (self.lift(x, y) if self.done else 0))
        return z

    def build(self):
        # a bridge is air with something on it: the grid says you can walk there, and the brushes are drawn by whoever built it
        import qmap
        had = qmap.BASE, qmap.PIT, qmap.LIQUID
        qmap.BASE, qmap.PIT, qmap.LIQUID = self.BASE, self.PIT, self.LIQUID
        span = [(x, y) for y in range(self.h) for x in range(self.w) if self.g[y][x] == SPAN]
        for x, y in span:
            self.g[y][x] = HAZARD
        super().build()
        for x, y in span:
            self.g[y][x] = SPAN
        qmap.BASE, qmap.PIT, qmap.LIQUID = had

    def fill_pockets(self):
        # (nobody can walk to the bottom of a gorge, and that is no reason to fill it in)
        deep = [(x, y) for y in range(self.h) for x in range(self.w) if self.g[y][x] == HAZARD]
        super().fill_pockets()
        for x, y in deep:
            self.g[y][x] = HAZARD

    def ledges(self):
        """Nothing breaks off in squares. Beds of rock along both sides of every gorge, each with its own idea of where the edge is."""
        r, W = self.rng, self.detail
        for south, north in self.gorges:
            for rim, out in ((south, 1), (north, -1)):
                x = 0
                while x < self.w:
                    n = r.choice((1, 2, 2, 3))
                    y = rim[x]
                    m = 1
                    while m < n and x + m < self.w and rim[x + m] == y:
                        m += 1
                    if all(self.at(x + i, y + out) == HAZARD for i in range(m)) and not (out < 0 and any(low is None and abs(fy - y) < 3 and fx - 2.4 < x + m and x - 1 < fx + 2.4 for fx, fy, low, _ in self.falls)):
                        a, b, _ = self.pos(x - .5, y + (.5 if out > 0 else -.5))
                        z = -r.uniform(6, 40)
                        while z > self.BASE + 60 - self.lift(x, y):
                            h, deep = r.uniform(26, 90), r.uniform(3, 34) * (1 + min(1, -z / 500))
                            if r.random() < .78:
                                u, v = a + r.uniform(-14, 14), a + m * TILE + r.uniform(-14, 14)
                                q = [(u, b - out * 8), (v, b - out * 8), (v - r.uniform(2, 20), b + out * deep), (u + r.uniform(2, 20), b + out * deep * r.uniform(.6, 1.2))]
                                W.append(prism([(round(i), round(j)) for i, j in (q if out < 0 else q)][::(1 if out > 0 else -1)], round(z - h), round(z), "clt_rock", top="clt_turf" if r.random() < .5 else "clt_rock"))
                            z -= h + r.uniform(0, 26)
                    x += m

    def fall(self, x, y, wide, low=None, top=-7, deep=16):
        """Water going over the edge of the tile (x, y), southward: one sheet, which the shader does the rest of
        (qdc/glsl/qdc_fall.glsl). wide: in tiles. top: how high it starts. low: where it lands, if that isn't the river."""
        a, b, _ = self.pos(x - wide / 2, y - .5)
        w = wide * TILE
        self.falls.append((x, y, low, (round(a + 4), round(b - deep), self.LIQUID - 3 if low is None else low, round(a + w - 4), round(b + 2 if deep < 40 else b - deep + 4), top)))
        self.ents.append(("qdc_fallnoise", (a + w / 2, b - 60, (-90 if low is None else low) + 30), {}))

    falls = ()

    def shine(self, colour, light=300, every=8):
        """Daylight gets to the bottom somehow. (The Clints face the sun, and don't need it.)"""
        for south, north in self.gorges:
            for x in range(5, self.w - 5, every):
                if self.at(x, (south[x] + north[x]) // 2) not in (HAZARD, SPAN):
                    continue
                px, py, _ = self.pos(x, (south[x] + north[x]) / 2 - .6)
                self.ents.append(("light", (px, py, self.LIQUID + 170), dict(light=light, _color=colour)))
        for x, y, low, (a, b, z1, c, d, z2) in self.falls:
            if low is not None:                             # (that one is in the light already)
                continue
            self.ents.append(("light", ((a + c) / 2, b - 70, z1 + 90), dict(light=light * 1.3, _color=colour)))
            self.ents.append(("light", ((a + c) / 2, b - 80, (z1 + z2) / 2), dict(light=light, _color=colour)))

    # --- bridges ------------------------------------------------------------------------------
    def rails(self, x1, x2, y1, y2):
        """Nobody walks off a bridge by accident."""
        for x in (x1 - 6, x2 - 6):
            self.world.append(box(x, y1, -60, x + 12, y2, 130, "clip"))

    def crossing(self, x, wide, gorge):
        """Lets you over. Hands back where from and to, in units."""
        south, north = gorge
        a, b = min(south[i] for i in range(x, x + wide)), max(north[i] for i in range(x, x + wide))
        for i in range(x, x + wide):
            for j in range(a + 1, b):
                self.g[j][i] = SPAN
        for i in range(x - 1, x + wide + 1):
            for j in (a - 2, a - 1, a, b, b + 1, b + 2):
                self.g[j][i] = "y" if x <= i < x + wide else FLOOR
        self.use(x - 1, a - 2, wide + 2, b - a + 5)
        x1, y1, _ = self.pos(x - .5, a + .5)
        return x1, y1, x1 + wide * TILE, self.pos(0, b - .5)[1]

    def logs(self, x, gorge):
        """Three trunks and what was nailed across them."""
        x1, y1, x2, y2 = self.crossing(x, 2, gorge)
        r, D = self.rng, self.detail
        for q in (.18, .5, .82):
            cx = x1 + (x2 - x1) * q
            D.append(box(cx - 15, y1 - 46, -36, cx + 15, y2 + 46, -7, "vil_beam"))
        self.world.append(box(x1 + 2, y1, -8, x2 - 2, y2, -3, "vil_beam"))
        y = y1 - 30
        while y < y2 + 24:
            D.append(box(x1 + r.uniform(-7, 6), y, -4, x2 + r.uniform(-6, 7), y + 13, r.choice((0, 0, 1, 2)), "mar_plank", scale=.5, ofs=(r.randrange(64), r.randrange(64))))
            y += 15
        for x in (x1 - 4, x2 + 4):
            for q in (0, .33, .67, 1):
                yy = y1 - 16 + (y2 - y1 + 32) * q
                D.append(box(x - 4, yy - 4, -30, x + 4, yy + 4, 34, "vil_beam", scale=.5))
            D.append(strut((x, y1 - 20, 30), (x, y2 + 20, 28), 5, 6, "vil_beam"))
        self.rails(x1 - 4, x2 + 4, y1 - 20, y2 + 20)

    def ropes(self, x, gorge, sag=46):
        """Planks on ropes. It gives, a little, in the middle."""
        x1, y1, x2, y2 = self.crossing(x, 2, gorge)
        r, D = self.rng, self.detail
        L = y2 - y1
        dip = lambda y: -sag * (1 - ((y - y1) / L * 2 - 1) ** 2) if y1 < y < y2 else 0
        y, n = y1 - 4, 0
        while y < y2 + 4:
            z = round(dip(y + 7), 1)
            gone = 3 < n < L / 16 - 3 and r.random() < .06
            if not gone:
                D.append(box(x1 + 10 + r.uniform(-6, 5), round(y, 1), z - 4, x2 - 10 + r.uniform(-5, 6), round(y + 13.4, 1), z, "mar_plank", scale=.5, ofs=(r.randrange(64), r.randrange(64))))
            self.world.append(box(x1 + 4, round(y, 1), z - 6, x2 - 4, round(y + 16, 1), z - (1 if not gone else 3), "clip"))
            y += 16; n += 1
        m = 12
        for x in (x1 + 6, x2 - 6):
            for k in range(m):
                p, q = y1 - 10 + (L + 20) * k / m, y1 - 10 + (L + 20) * (k + 1) / m
                D.append(strut((x, p, dip(p) * 1.1 + 44), (x, q, dip(q) * 1.1 + 44), 4, 4, "clt_rope"))
                D.append(strut((x, p, dip(p) - 3), (x, q, dip(q) - 3), 5, 5, "clt_rope"))
                if k:
                    D.append(box(x - 1.2, round(p - 1.2, 1), round(dip(p) - 3), x + 1.2, round(p + 1.2, 1), round(dip(p) * 1.1 + 44), "clt_rope", scale=.5))
            for yy, a in ((y1 - 12, 90), (y2 + 12, 270)):
                self.ents.append(("qdc_scenery", (x, yy, 0), dict(netname="ropepost", height=1, angle=a)))
        self.rails(x1 + 4, x2 - 4, y1 - 8, y2 + 8)

    def arch(self, x, gorge, low_wall="pri_wall2", trim="pri_wall", floor="pri_floor"):
        """The brothers built this one, and it took them a hundred and ten years. (There are others, of other people's stone.)"""
        x1, y1, x2, y2 = self.crossing(x, 3, gorge)
        W, D = self.world, self.detail
        L, n = y2 - y1, 18
        W.append(box(x1, y1 - 40, -14, x2, y2 + 40, 0, low_wall, top=floor))
        for k in range(n):
            p, q = y1 + L * k / n, y1 + L * (k + 1) / n
            t = ((p + q) / 2 - y1) / L * 2 - 1
            low = -34 - 300 * (1 - math.sqrt(max(0, 1 - (abs(t) * .985) ** 2.2)))
            D.append(box(x1 + 6, round(p), round(low), x2 - 6, round(q), -14, low_wall))
            for x in (x1 + 1, x2 - 1):                      # the ring of the arch, standing a little proud
                D.append(box(x - 7 if x == x2 - 1 else x, round(p), round(low - 4), x if x == x2 - 1 else x + 7, round(q), round(low + 16), trim))
        for x in (x1, x2 - 14):
            D.append(box(x, y1 - 36, 0, x + 14, y2 + 36, 26, low_wall)); D.append(box(x - 3, y1 - 38, 26, x + 17, y2 + 38, 32, trim))
            for y in (y1 - 40, (y1 + y2) / 2, y2 + 40):
                D.append(box(x - 6, y - 14, 0, x + 20, y + 14, 46, trim)); D.append(box(x - 9, y - 17, 46, x + 23, y + 17, 52, low_wall))
        self.rails(x1 + 7, x2 - 7, y1 - 34, y2 + 34)

    # --- what grows ------------------------------------------------------------------------------
    def grow_at(self, what, x, y, z, lo, hi):
        r = self.rng
        px, py, _ = self.pos(x + r.uniform(-.45, .45), y + r.uniform(-.45, .45))
        self.ents.append(("qdc_scenery", (px, py, z), dict(netname=what, height=round(r.uniform(lo, hi), 2), angle=r.randrange(360))))

    def boulder(self, x, y, size):
        n = len(self.detail)
        super().boulder(x, y, size)
        if self.rng.random() < .5:                         # turf on the last of them
            top = self.detail[-1]
            self.detail[-1] = [top[0], top[1].replace("fel_rock", "clt_grass"), *top[2:]] if len(self.detail) > n else top

    def tors(self, tries=9000, apart=4.8):
        r, put, n = self.rng, [], 0
        for _ in range(tries):
            x, y = r.uniform(4, self.w - 5), r.uniform(6, self.h - 6)
            i, j = int(round(x)), int(round(y))
            if not self.free(i - 1, j - 1, 3, 3) or self.at(i, j) in ("y", "f") or any(math.hypot(x - p, y - q) < apart * (.6 + .9 * self.noise(i, j, 9)) for p, q in put) or len({self.lift(i + a, j + b) for a in (-1, 0, 1) for b in (-1, 0, 1)}) > 1:
                continue
            if self.at(i, j) == "q" and r.random() < .8:       # the meadows stay open
                continue
            put.append((x, y)); n += 1
            k = r.random()
            if k < .5:
                self.boulder(x, y, r.uniform(20, 46))
            elif k < .93:
                self.tall(r.choice(("fir1", "fir2", "fir1", "fir3")), x, y, r.uniform(.7, 1.15), 11)
            else:
                self.scenery("deadfall", x, y, r.uniform(.6, .9), r.choice((20, 70, 110, 160, 200)), 14)
        print(f"  {self.name}: {n} things to get behind")

    def thicket(self):
        r, n, n2, had = self.rng, 0, 0, len(self.ents)
        near = lambda x, y, k: any(not self.solid(i, j) for i in range(max(0, x - k), min(self.w, x + k + 1)) for j in range(max(0, y - k), min(self.h, y + k + 1)))
        for y in range(1, self.h - 1):
            for x in range(1, self.w - 1):
                c = self.at(x, y)
                if c == SOLID:
                    if not near(x, y, 4):
                        continue
                    z = self.bank_z(x, y) - 3
                    high = any(i <= x < i + w and j <= y < j + h for i, j, w, h, _ in self.tall_at)
                    if r.random() < (.3 if near(x, y, 2) else .22) * (.45 if high else 1):
                        self.grow_at(r.choice(("fir1", "fir2", "fir1", "fir3", "pine3")), x, y, z, .75, 1.3); n += 1
                    elif near(x, y, 1) and r.random() < .55:
                        self.grow_at(r.choice(("heather", "heather", "tussock", "fern", "bracken")), x, y, z + 1, .8, 1.5)
                    continue
                if (x, y) in self.used_tiles:
                    continue
                if c in ("y", "g", "x"):                    # the grass doesn't stop in a straight line
                    for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                        if self.at(x + i, y + j) in (FLOOR, ALT, "q"):
                            for _ in range(2):
                                if r.random() < .8:
                                    o = r.uniform(-.5, .5)
                                    self.grow_at(r.choice(("tuft", "tuft", "tussock")), x + i * .5 + o * abs(j), y + j * .5 + o * abs(i), 0, .55, 1); n2 += 1
                if c == "q":
                    kind = ("oxeye", "cowslip", "cranesbill")[int(self.soft(x + 40, y, 7) * 2.99)] if r.random() < .8 else r.choice(("oxeye", "cowslip", "cranesbill"))
                    if r.random() < .5:
                        self.grow_at(kind, x, y, 0, .8, 1.3)
                    if r.random() < .3:
                        self.grow_at("tussock" if r.random() < .3 else "tuft", x, y, 0, .8, 1.3)
                elif c == "x":
                    if r.random() < .16:
                        self.grow_at("fern", x, y, 0, .5, .85)
                elif c in (FLOOR, ALT):
                    edge = any(self.at(x + i, y + j) == SOLID for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)))
                    if edge and r.random() < .4:
                        self.grow_at(r.choice(("heather", "fern", "tussock")), x, y, 0, .7, 1.2)
                    elif r.random() < .2:
                        self.grow_at(r.choice(("tuft", "tuft", "tuft", "heather", "tussock", "cowslip", "oxeye")), x, y, 0, .7, 1.25)
        print(f"  {self.name}: {n} trees, {len(self.ents) - had} things growing in all")

    def finish(self):
        up = lambda px, py: self.lift(math.floor((px - self.ox) / TILE), math.floor((py - self.oy) / TILE))
        super().finish()
        for i, (c, k, lot) in enumerate(self.brush_ents):          # (Hoar has none of these on its slopes)
            o = k.get("origin")
            if o:
                x, y, z = (float(v) for v in o.split())
                k["origin"] = f"{x:g} {y:g} {z + up(x, y):g}"
            else:
                p = [[float(v) for v in re.match(r"\( (\S+) (\S+) ", f).groups()] for f in lot[0]]
                dz = up(sum(q[0] for q in p) / len(p), sum(q[1] for q in p) / len(p))
                self.brush_ents[i] = (c, k, [raised(b, dz) for b in lot] if dz else lot)
        for x, y, low, (a, b, z1, c, d, z2) in self.falls:
            dz = self.lift(round(x), y)
            sheet = box(a, b, z1 + dz, c, d, z2 + dz, "skip", top=self.FALLS[1] if z2 < 0 else "skip")
            k = (z2 - z1) / 128                             # its picture goes once from the top to the bottom
            sheet[1] = re.sub(r" skip .*", f" {self.FALLS[0]} 0 {(z2 + dz) / k:.3f} 0 1 {k:.5f}", sheet[1])
            self.brush_ents.append(("qdc_curtain", {}, [sheet]))


# --- the Priory ---------------------------------------------------------------------------------------------------------

def nave(m, x, y, w, d, who):
    """The church: long, narrow, tall, and very quiet. The front and the roof of it open when you are in (homes.py)."""
    a, b, _ = m.pos(x - .5, y - .5)
    x1, y1, x2, y2 = a + 8, b + 12, a + w * TILE - 8, b + d * TILE - 8
    D, up, mid, t, high, low = m.detail, [], (x1 + x2) / 2, 16, 150, 44
    m.rect("k", x, y, w, d)
    D.append(box(x1 - 6, y1 - 6, 0, x2 + 6, y2 + 6, 10, "pri_wall", top="pri_floor"))
    D.append(box(mid - 56, y1 - 40, 0, mid + 56, y1 - 6, 5, "pri_floor"))
    D += [box(x1, y2 - t, 10, x2, y2, high, "pri_wall2")]
    for p, q in ((x1, x1 + t), (x2 - t, x2)):              # the long walls: low enough to look over, and the rest of them comes off with the roof
        D.append(box(p, y1, 10, q, y2 - t, 70, "pri_wall2", top="pri_wall"))
        up.append(box(p + .5, y1, 70, q - .5, y2 - t, high, "pri_wall2"))
    for p, q in ((x1 + t, mid - 40), (mid + 40, x2 - t)):
        D.append(box(p, y1, 10, q, y1 + t, low, "pri_wall2", top="pri_wall"))
        up.append(box(p, y1 + .5, low, q, y1 + t - .5, high, "pri_wall2"))
    up.append(box(mid - 40, y1 + 1, 92, mid + 40, y1 + t - 1, high, "pri_wall2"))
    for s in (-1, 1):                                       # the door, folded back
        D.append(box(mid + s * 44 - 5, y1 - 5, 0, mid + s * 44 + 5, y1 + t + 2, low + 2, "pri_wall"))
        up.append(box(mid + s * 44 - 5, y1 - 5, low + 2, mid + s * 44 + 5, y1 + t + 2, 98, "pri_wall"))
        p, q = sorted((mid + s * 50, mid + s * 88))
        up.append(box(p, y1 - 5, 8, q, y1 - 1, 88, "vil_door", scale=.61, ofs=(64, 0)))
        for k in range(1, 5):                               # buttresses and windows down the sides
            yy = y1 + (y2 - y1) * k / 5
            e = x1 if s < 0 else x2
            D.append(box(min(e, e + s * 20), yy - 13, 0, max(e, e + s * 20), yy + 13, 66, "pri_wall")); up.append(box(min(e, e + s * 14), yy - 11, 66, max(e, e + s * 14), yy + 11, 118, "pri_wall"))
        for k in range(5):
            yy = y1 + (y2 - y1) * (k + .5) / 5
            e = x1 - 1 if s < 0 else x2 + 1
            up.append(box(min(e, e - s * (t + 2)), yy - 14, 78, max(e, e - s * (t + 2)), yy + 14, 134, "pri_glass", scale=.6))
    up.append(box(mid - 74, y1 - 2.5, 72, mid - 52, y1 + 2, 124, "pri_glass", scale=.5)); up.append(box(mid + 52, y1 - 2.5, 72, mid + 74, y1 + 2, 124, "pri_glass", scale=.5))
    up.append(box(mid - 20, y1 - 3, 106, mid + 20, y1 + 2, 146, "pri_glass", scale=.5))
    rise, xm = (x2 - x1) * .52, mid
    f = lambda p, q, r, tex: "( %s ) ( %s ) ( %s ) %s 0 0 0 1 1" % (*(" ".join(f"{v:g}" for v in e) for e in (p, q, r)), tex)
    a1, b1, a2, b2, z = x1 - 18, y1 - 14, x2 + 18, y2 + 12, high
    up.append([f((a1, b1, z), (a1 + 1, b1, z), (a1, b1 + 1, z), "pri_roof"), f((a1, b1, z), (a1, b1, z + 1), (a1 + 1, b1, z), "pri_wall2"), f((a1, b2, z), (a1 + 1, b2, z), (a1, b2, z + 1), "pri_wall2"),
               f((a1, b1, z), (a1, b1 + 1, z), (xm, b1, z + rise), "pri_roof"), f((a2, b1, z), (xm, b1, z + rise), (a2, b1 + 1, z), "pri_roof")])
    # the bell-cote. There is no bell in it: look
    c = b1 + 30
    up += [box(xm - 34, c - 12, high + rise - 40, xm + 34, c + 12, high + rise + 22, "pri_wall"), box(xm - 34, c - 12, high + rise + 22, xm - 20, c + 12, high + rise + 66, "pri_wall"), box(xm + 20, c - 12, high + rise + 22, xm + 34, c + 12, high + rise + 66, "pri_wall"),
           box(xm - 40, c - 16, high + rise + 66, xm + 40, c + 16, high + rise + 76, "pri_wall2")]
    m.brush_ents.append(("qdc_openroof", dict(qdc_in1=f"{x1:g} {y1 + 4:g} 0", qdc_in2=f"{x2:g} {y2:g} 0"), up))
    R = Room(m, who, x1 + t, y1 + t, x2 - t, y2 - t, mid)
    R.furnish(choir)
    for i in range(w):
        m.use(x + i, y - 1)


def choir(R):
    """No pews: they stand. There are two rows of stalls to lean on, facing each other, and a very old carpet."""
    c = R.w / 2
    R.rug(c - 28, 10, 56, R.d - 170, "kep_carpet")
    R.box(0, -96, 10, R.w, 96, 16, "pri_floor")                       # a step, and the altar on it
    R.box(c - 60, -58, 16, 120, 34, 48, "pri_wall")
    R.box(c - 68, -62, 48, 136, 42, 54, "pri_wall2")
    R.box(c - 24, -63, 20, 48, 44, 55, "pri_cloth", scale=.5)
    for s in (-1, 1):
        x = c + s * 92
        R.box(x - 14, 150, 10, 28, R.d - 300, 24, "vil_beam")
        R.box(x + s * 12 - 3, 150, 10, 6, R.d - 300, 50, "vil_beam")
        for k in range(int((R.d - 300) // 44) + 1):
            R.box(x - 14, 148 + k * 44, 10, 28, 5, 40, "vil_beam")
        R.thing("candles", c + s * 46, -42, .5, z=54)
        R.thing("saint", c + s * 104, -44, .95, 270, z=14)
        R.thing("candles", x, 96, .9)
        R.light(x, 90, 60, 150)
        R.light(c + s * 46, -74, 96, 105)
        R.light(x, R.d / 2 + 40, 80, 120, "1 0.72 0.4", 0)
    R.pots((16, 18), (-16, 18), (16, 44), (-16, 44))
    R.light(c, R.d - 160, 120, 130, "0.8 0.9 1", 0)
    R.folk(PRIOR, c, -118)
    R.folk(BROTHER, c - 90, R.d / 2 + 20)
    R.folk(BROTHER, c + 90, R.d / 2 - 34)


def frater(R):
    """Where they eat: one table, and one book, which somebody holds up and nobody reads aloud."""
    R.hearth(70, "stew")
    R.table(60, 110, 190, 42)
    for i in range(4):
        R.stool(82 + i * 48, 96); R.stool(82 + i * 48, 166)
    R.shelf(40, 180)
    for i in range(3):
        R.barrel(20, 40 + i * 32)
    R.crate(-40, -40, 32); R.crate(-74, -38, 26)
    R.pots((16, -20), (-18, 20), (-46, 18))
    R.folk(TOBIT, -110, 120)


def dorter(R):
    """Six beds, all made."""
    for i, c in enumerate(("pri_cloth", "pri_cloth", "pri_cloth", "vil_moss")):
        R.bed(10 + i * 66, -94, c)
        R.box(14 + i * 66, -120, 10, 30, 16, 24, "crate_a", scale=.4)
    R.table(24, 60, 70, 36)
    R.stool(50, 46)
    R.rug(R.door - 30, 16, 60, 60, "pri_cloth")
    R.light(R.w - 40, -60, 70, 190)
    R.pots((16, 18), (-18, 18), (-18, 44))
    R.pots((-20, 72), netname="heart")


def infirmary(R):
    for i in range(3):
        R.bed(12 + i * 64, -94, ("bar_wall", "pri_cloth", "pri_cloth")[i])
    R.hearth(24, "stew")
    R.shelf(200 if R.w > 300 else 90, 80)
    R.box(8, 40, 10, 30, 74, 42, "vil_beam")
    R.thing("candles", 22, 90, .35, z=42)
    R.light(50, 80, 72, 230)
    R.pots((16, 18), (-18, -18))
    R.folk(LULL, R.w / 2, 70)


def garth(m, x, y, w, d):
    """The cloister: a square of grass that nobody is allowed on, and a walk round it with a roof on posts."""
    a, b, _ = m.pos(x - .5, y - .5)
    c, e = a + w * TILE, b + d * TILE
    m.rect("f", x - 1, y - 1, w + 2, d + 2)
    D = m.detail
    m.rect("q", x, y, w, d)
    n = 0
    for (p, q), (u, v) in (((a, b), (c, b)), ((a, e), (c, e)), ((a, b), (a, e)), ((c, b), (c, e))):
        flat = q == v
        L = (u - p) if flat else (v - q)
        k = max(2, round(L / 74))
        for i in range(k + 1):
            t = i / k
            i1, j1 = p + (u - p) * t, q + (v - q) * t
            if not (abs(t - .5) < .5 / k and k % 2 == 0):
                D += [box(i1 - 6, j1 - 6, 0, i1 + 6, j1 + 6, 34, "pri_wall", scale=.5), box(i1 - 9, j1 - 9, 34, i1 + 9, j1 + 9, 40, "pri_wall2", scale=.5)]
                n += 1
            if i < k and not (abs((i + .5) / k - .5) < .6 / k):
                i2, j2 = p + (u - p) * (i + 1) / k, q + (v - q) * (i + 1) / k
                D.append(box(min(i1, i2) - (0 if flat else 5), min(j1, j2) - (5 if flat else 0), 0, max(i1, i2) + (0 if flat else 5), max(j1, j2) + (5 if flat else 0), 18, "pri_wall2", top="pri_wall", scale=.5))
    m.scenery("saint", x + w / 2 - .5, y + d / 2 - .5, 1.2, 270, 18)
    for i in range(int(w)):
        for j in range(int(d)):
            m.use(x + i, y + j)
            if (i, j) != (int(w / 2), int(d / 2)):
                m.grow_at(m.rng.choice(("oxeye", "cranesbill", "tuft", "cowslip")), x + i, y + j, 0, .8, 1.2)


def precinct(m, x1, y1, x2, y2, gates):
    """The wall round it: high enough to keep sheep out, and thought."""
    D, W = m.detail, m.world
    a, b, _ = m.pos(x1 - .5, y1 - .5)
    c, d, _ = m.pos(x2 + .5, y2 + .5)
    for (p, q), (u, v), side in (((a, b), (c, b), "s"), ((a, b), (a, d), "w"), ((c, b), (c, d), "e")):
        flat = q == v
        cuts = sorted((g - .5, g + n - .5) for s, g, n in gates if s == side)
        at = lambda t: (m.pos(t, 0)[0] if flat else m.pos(0, t)[1])
        spans, t = [], (p if flat else q)
        for g, h in cuts:
            spans.append((t, at(g))); t = at(h)
            for e in (at(g), at(h)):
                o = (e, q) if flat else (p, e)
                D += [box(o[0] - 17, o[1] - 17, 0, o[0] + 17, o[1] + 17, 92, "pri_wall"), box(o[0] - 21, o[1] - 21, 92, o[0] + 21, o[1] + 21, 102, "pri_wall2"), box(o[0] - 12, o[1] - 12, 102, o[0] + 12, o[1] + 12, 112, "pri_wall")]
        spans.append((t, u if flat else v))
        for s, e in spans:
            W.append(box(s, q - 9, -8, e, q + 9, 44, "pri_wall2") if flat else box(p - 9, s, -8, p + 9, e, 44, "pri_wall2"))
            D.append(box(s, q - 13, 44, e, q + 13, 51, "pri_wall") if flat else box(p - 13, s, 44, p + 13, e, 51, "pri_wall"))


def crake_tower(m, x, y):
    """Doctor Crake's, as it looks from the road: his door in the foot of it, and something on the roof
    that hums. (x, y) is the tile in front of the door. What is inside is tools/tower.py."""
    r, D, W = m.rng, m.detail, m.world
    a, b, _ = m.pos(x - 3.5, y + .5)                       # seven tiles of rock, and the tower standing in it
    c, back = a + 224, b + 384
    wall, trim = "kep_wall", "kep_trim"
    W += [box(c - 150, b + 6, -8, c + 150, back - 60, 250, wall, top=trim), box(c - 136, b + 20, 250, c + 136, back - 74, 470, wall, top=trim)]
    D += [box(c - 158, b - 2, 0, c + 158, back - 52, 22, trim), box(c - 156, b, 250, c + 156, back - 54, 262, trim), box(c - 150, b + 6, 456, c + 150, back - 60, 474, trim)]
    for k in range(7):                                      # teeth
        q = c - 150 + k * 45.7
        for v in (b + 6, back - 78):
            D.append(box(round(q), v, 474, round(q + 26), v + 18, 500, wall, top=trim))
    for k in range(1, 6):
        for q in (c - 150, c + 132):
            D.append(box(q, round(b + 6 + k * 50), 474, q + 18, round(b + 32 + k * 50), 500, wall, top=trim))
    for q in (c - 150, c + 126):                            # buttresses up the corners
        D.append(box(q - 6, b - 10, 0, q + 30, b + 26, 262, wall, top=trim))
    # the stair that goes round the outside of it, as far as anybody can see
    for k in range(9):
        D.append(box(c - 118 + k * 26, b + 2, 278 + k * 15, c - 92 + k * 26, b + 20, 286 + k * 15, trim))
    for q, z in ((-84, 120), (84, 120), (-70, 200), (70, 200), (0, 404)):
        D += [box(c + q - 11, b + (4 if z < 250 else 18), z, c + q + 11, b + (10 if z < 250 else 24), z + 40, "kep_glass", scale=.5), box(c + q - 15, b + (2 if z < 250 else 16), z - 6, c + q + 15, b + (10 if z < 250 else 24), z, trim)]
        m.ents.append(("light", (c + q, b - 26, z + 20), dict(light=130, _color="0.6 0.8 1", style=1)))
    # the door
    D += [box(c - 44, b - 3, 0, c + 44, b + 6, 104, "qdc_black"), box(c - 66, b - 20, 0, c - 42, b + 8, 112, trim), box(c + 42, b - 20, 0, c + 66, b + 8, 112, trim),
          box(c - 80, b - 24, 112, c + 80, b + 10, 134, trim), box(c - 60, b - 46, 0, c + 60, b - 20, 5, trim)]
    m.ents.append(("light", (c, b - 48, 70), dict(light=380, _color="0.55 0.75 1", style=1)))
    # rods and coils on the roof
    for q, v in ((-90, 60), (90, 60), (0, 170)):
        D += [box(c + q - 7, b + v - 7, 470, c + q + 7, b + v + 7, 570, "qdc_metal")] + [box(c + q - 16 + k * 2, b + v - 16 + k * 2, 486 + k * 20, c + q + 16 - k * 2, b + v + 16 - k * 2, 494 + k * 20, trim) for k in range(4)]
        m.ents.append(("light", (c + q, b + v - 30, 590), dict(light=300, _color="0.5 0.75 1", style=1)))
    for s in (-1, 1):
        m.rocks(x + s * 2.9, y + .5, 3, 34, "clt_rock", 40)
    m.way(x, y + .2, TOWER, "Doctor Crake's tower", 60)
    m.arrive(x - .5, y - 2, TOWER)
    for i in range(-2, 3):
        m.use(x + i, y - 2, 1, 3)


def clints():
    m = Gorge("qdc_clints", CLINTS, "The Clints", 88, 178, LIME, 257)
    m.STEPS = (19, 36, 57, 60, 79, 82, 86, 90, 122, 142, 151, 155, 159, 163)
    m.falls = []
    m.corner = lambda i, j: m.pos(i - .5, j - .5)[:2]
    r, D, W = m.rng, m.detail, m.world
    # --- where you can walk ---------------------------------------------------------------------------------
    way = ((44, 5), (44, 14), (40, 21), (40, 32), (34, 42), (44, 51), (50, 58), (50, 76), (43, 83), (53, 90), (50, 98), (50, 112), (45, 121), (45, 139), (39, 147), (49, 154), (43, 162), (44, 172))
    m.trail(*way, r=2.6, sway=1.2)
    for p in (((34, 42), (22, 47), (13, 42)), ((44, 51), (56, 49), (68, 50)), ((50, 60), (62, 60), (69, 59)), ((43, 83), (28, 84), (18, 81)), ((53, 90), (66, 88), (76, 82)), ((50, 104), (62, 104)), ((45, 139), (58, 141), (67, 142)), ((49, 154), (62, 156), (72, 160)), ((43, 162), (28, 160), (18, 154))):
        m.trail(*p, r=1.7, sway=1.6)
    for x, y, k in ((44, 8, 6), (30, 12, 5), (36, 43, 10), (22, 47, 6), (56, 48, 7), (70, 50, 5), (13, 42, 4), (50, 60, 4), (69, 59.4, 3.6), (18, 81, 4.6), (76, 82, 4.4), (57, 102, 9), (66, 100, 7), (45, 119, 5), (45, 139, 5), (66, 141, 6), (73, 160, 4.6), (18, 154, 4.6), (44, 156, 5), (44, 171, 5)):
        m.cut_disc(FLOOR, x, y, k, .7)
    m.rect(FLOOR, 8, 94, 36, 25)
    m.set_start(43, 8)
    m.exit = (44, 5)
    m.clearings(((44, 6, 9), (44, 172, 8), (26, 106, 20), (66, 113, 10), (66, 146, 7)), thick=.34, size=10)
    # the three gorges, and the ways over
    one, two, three = m.gorge(27, 3, .8, .4), m.gorge(68, 5, 1, 2.1), m.gorge(131, 5, 1.1, 4.4)
    for south, north in m.gorges:                          # room to stand on both sides of a bridge
        for x in range(34, 58):
            for q in (1, 2, 3):
                for y in (south[x] - q + 1, north[x] + q - 1):
                    if m.at(x, y) == SOLID and r.random() < .8:
                        m.g[y][x] = FLOOR
    m.logs(40, one); m.ropes(50, two); m.arch(44, three)
    # over what is left of the bridge before the rope one: one jump after another
    s, n = two[0][70], two[1][70]
    for y in range(s + 1, n):
        for x in range(66, 75):
            m.g[y][x] = HAZARD
    old = [(70, s + 1), (71, s + 1), (70, s + 2), (70, s + 4), (71, s + 4)] + [(x, y) for x in (69, 70, 71, 72) for y in (s + 6, s + 7, s + 8)]
    for x, y in old:
        m.g[y][x] = "f"
    for x in range(67, 74):
        for y in (s, s - 1):
            m.g[y][x] = FLOOR
    # a stream across the meadow, and a tarn under the big fall
    m.trail((66, 53), (60, 46), (52, 42), (45, 39), (31, 38), (24, 34), (24, 30), r=.8, ch=WATER, sway=1.4, rough=.25, only=(FLOOR, SOLID))
    m.cut_disc(WATER, 66, 104, 6.2, .5)
    m.cut_disc(WATER, 66, 109, 3, .2)
    m.rect(SOLID, 58, 112, 17, 9)
    m.tall_at.append((58, 112, 17, 8, 300)); m.tall_at.append((55, 113, 4, 7, 190)); m.tall_at.append((75, 112, 6, 8, 210))
    m.trail((71, 101), (76, 108), (79, 116), (79, 127), r=.7, ch=WATER, sway=.8, rough=.2, only=(FLOOR, SOLID))
    for x, y, k in ((36, 44, 8), (22, 47, 4), (57, 49, 6), (56, 98, 5), (30, 12, 4), (73, 160, 3), (18, 154, 3)):
        m.cut_disc("q", x, y, k, 1.4, (FLOOR, ALT))
    for x, y, k in ((48, 57, 4), (43, 85, 5), (56, 89, 4), (20, 82, 4), (74, 82, 4), (45, 139, 4), (52, 154, 5), (40, 162, 5), (62, 60, 4), (30, 160, 4)):
        m.cut_disc("x", x, y, k, 1.2, (FLOOR, ALT))
    for x, y, k in ((44, 149, 4), (46, 158, 4), (44, 167, 4), (48, 80, 3), (66, 88, 3)):
        m.cut_disc("g", x, y, k, 1, (FLOOR, ALT))
    m.trail(*way, r=1.2, sway=1.2, ch="y", only=(FLOOR, ALT, "q", "x", "g"))
    # a crag by the road, before the third gorge: the doctor's
    m.rect(SOLID, 51, 112, 7, 10); m.rect(HOUSE, 51, 112, 7, 6)
    m.tall_at.append((50, 118, 9, 4, 150))
    for x, y in ((x, y) for x in range(52, 57) for y in range(108, 112)):
        if m.at(x, y) == SOLID:
            m.g[y][x] = FLOOR
    m.fill_pockets()
    m.arrive(43, 9, HALLOWMERE, 90)
    m.way(44, 4.4, HALLOWMERE, "the drove road, and Hallowmere", 80)
    m.arrive(43, 169, RIME, 270)
    m.way(44, 173.4, RIME, "the snow, and Skarhold", 80)

    # which way it runs. (What stands still is a mirror, and there is only the one: the basin)
    m.runs("*water_run_w", 22, 28, 68, 56); m.runs("*water_run_s", 71, 98, 82, 130); m.runs("*water_run_s", 24, 70, 66, 78); m.runs("*water_run_s", 22, 131, 70, 143)

    # --- the bottom end -----------------------------------------------------------------------------------------
    m.board(47.4, 11, "THE CLINTS\nMind the edges. There are three, and they are the same edge.")
    m.scenery("cairn", 40.4, 10.6, 1.3, 20, 16)
    for x, y in ((27, 10), (31, 14), (33, 9.4)):
        m.scenery("deadsheep", x, y, 1, None, 0) if m.free(int(x), int(y)) else None
    m.lantern(37.6, 21, 230); m.lantern(42.6, 33, 230)
    m.checkpoint(46.4, 15)

    # --- the lower meadow: somebody was here before the brothers ------------------------------------------------
    m.stones(30, 45, 4.4, 9, "clt_rock", 74)
    m.use(29, 44, 3, 3)
    m.ent("qdc_officechest", 30, 45, 0, angle=270, ch_hoard=1)          # when the five cairns have been seen to (clints.qc)
    m.light_at(30, 44.6, 60, 200, "0.8 0.95 1")
    m.scenery("saint", 60, 52.6, 1.1, 250, 18)
    m.checkpoint(47, 54)
    m.board(47.4, 59.8, "ONE AT A TIME.\nThe brothers go over it four abreast, carrying a cheese.")
    m.board(66.4, 57.6, "OLD BRIDGE\nClosed for repairs, year of the comet.")
    px, py, _ = m.pos(70.5, s + 7)
    m.ent("qdc_chest", 70.5, s + 7.2, 0, angle=270, ch_hoard=1)
    m.light_at(70.5, s + 6.6, 70, 260, "1 0.9 0.6")

    # --- the Priory --------------------------------------------------------------------------------------------------
    m.ents.append(("qdc_haven", (*m.corner(8, 93), 0), dict(qdc_size=f"{37 * TILE} {26 * TILE} 0")))
    precinct(m, 8, 94, 43, 118, (("e", 102, 4), ("s", 36, 4)))
    nave(m, 11, 106, 7, 11, 150)
    open_house(m, 22, 111, 9, 6, 1, "pri_roof", "pri_wall2", None, m.pos(26, 0)[0], 131, frater)
    open_house(m, 34, 112, 6, 5, 2, "pri_roof", "pri_wall2", None, m.pos(36.5, 0)[0], 136, dorter)
    open_house(m, 10, 97, 7, 5, 1, "pri_roof", "pri_wall2", None, m.pos(13, 0)[0], 141, infirmary)
    garth(m, 23, 100, 7, 6)
    m.trail((44, 103.5), (34, 103.5), (33, 108.5), (14.4, 104.4), r=1.1, sway=.3, ch="f", only=(FLOOR, ALT, "y", "q"))
    m.trail((37.5, 94), (37.5, 103), r=1, sway=0, ch="f", only=(FLOOR, ALT, "y", "q"))
    from make_levels import stall
    stall(m, 39.6, 108, 16, "pri_cloth", "1 0.75 0.45"); stall(m, 32.6, 97.4, 17, "vil_moss", "0.8 0.95 0.8")
    m.use(38, 107, 4, 2); m.use(31, 96, 4, 2)
    for x, y in ((20, 104), (34.4, 106), (41, 100), (31, 109.6)):
        m.lantern(x, y, 230)
    for i in range(8):
        m.grave(19.6 + (i % 2) * 1.5, 107 + (i // 2) * 1.8)
    m.crate((32, 111), (32, 112)); m.barrel((41, 113), (41, 114), (19, 98)); m.urn((41, 97), (19, 100))
    for i, x, y in ((0, 40.4, 96), (2, 36, 96), (1, 48.4, 15), (3, 38.8, 169)):          # the baskets
        m.use(int(x) - 1, int(y) - 1, 3, 3)
        m.scenery("creel", x, y, 1, 0, 26); m.ent("qdc_creel", x, y, 26, count=i)
    m.board(38.2, 97.4, "BASKETS\nLeft, the snow. Right, the road.\nOne at a time, or all at once, but not two.")
    m.board(46.4, 107, "THE PRIORY OF SAINT HUSH\nGuests are welcome. So is not talking about it.")
    for k, x, y, roam in ((CUDDY, 46.6, 118.4, 0), (WREN, 34, 100, 60), (BROTHER, 28, 108.4, 160), (BROTHER, 20.4, 102.4, 120), (BROTHER, 36, 109, 140), (4, 42, 101, 0), (4, 42, 106.4, 0)):
        m.folk(k, x, y, roam)
    m.checkpoint(39, 104.4)

    # --- the tarn ------------------------------------------------------------------------------------------------------------
    for i, x in enumerate((64.4, 66, 67.6)):
        m.fall(x, 112, 1.5, -10, 280 - 14 * (i % 2))
    m.board(58, 97.6, "SAINT HUSH'S BASIN\nFor feet.")
    m.scenery("saint", 58.6, 107.4, 1.2, 300, 18)

    # --- the doctor's ------------------------------------------------------------------------------------------------------------
    dice = r.getstate()
    crake_tower(m, 54, 111)
    m.board(50.2, 109.4, "DR. A. CRAKE\nTeeth drawn. No appointment needed.\nNo screaming on the stairs.")
    m.scenery("bones", 57.4, 109.6, 1, None, 0)
    r.setstate(dice)

    # --- the third gorge ---------------------------------------------------------------------------------------------------------
    m.fall(27, three[1][27], 2.6); m.fall(62, three[1][62], 3.4)
    m.fall(57, two[1][57], 2.4); m.fall(39, two[1][39], 1.6); m.fall(30, one[1][30], 2)
    for x, g in ((27, three), (62, three), (57, two), (39, two)):      # where it comes from
        y = g[1][x]
        for j in range(y, y + 5):
            for i in range(x - 1, x + 2):
                if m.at(i, j) != SPAN and m.at(i, j) != "y":
                    m.g[j][i] = WATER if abs(i - x) < (2 if j < y + 3 else 1) else m.g[j][i]
    m.lantern(43, 122, 230); m.lantern(48.6, 140, 230)
    m.checkpoint(42, 141)

    # --- the hole: behind the water, where holes are -----------------------------------------------------------------------------------
    m.mouth(67, 145, GRIKE, "the Grike", "clt_rock", "clt_rock", "0.6 0.85 0.9", "clt_rock")
    m.fall(67, 146, 2.6, -8, 150, 50)
    m.board(61, 139.6, "No way through.\nNo way behind it, either.")

    # --- the five cairns that are a stone short -------------------------------------------------------------------------------------------
    for i, (x, y) in enumerate(((35, 15), (55, 50), (57, 92), (62, 139), (32, 160))):
        x, y = next((x + a, y + b) for k in range(9) for a in range(-k, k + 1) for b in range(-k, k + 1) if all(m.free(x + a + c, y + b + d) for c in (-1, 0, 1) for d in (-1, 0, 1)))
        m.use(x - 1, y - 1, 3, 3)
        m.scenery("cairn", x, y, 1.5, None, 20); m.ent("qdc_office", x, y, 0, count=i)

    # --- the last of the grass ------------------------------------------------------------------------------------------------------------------
    m.board(47.4, 165, "Above this, wool.\nAbove that, regret.")
    for x, y in ((40, 151), (50, 157), (40.6, 166), (47.6, 170)):
        m.scenery("cairn", x, y, r.uniform(.9, 1.3), None, 15) if m.free(int(x), int(y)) else None
    m.scenery("runestone", 48.4, 171, 1.1, 262, 15)
    m.checkpoint(41, 168)

    # --- off the road ----------------------------------------------------------------------------------------------------------------------------
    for x, y, q in ((13, 42, 2), (70, 51, 2), (17, 81, 3), (77, 82, 2), (74, 161, 3), (17, 154, 2), (31, 11, 2)):
        if m.free(int(x), int(y)):
            m.treasure(x, y, q, 100)
    for x, y in ((37, 38), (46, 48), (50, 78), (45, 86), (55, 93), (51, 109), (41, 145), (48, 152), (44, 160)):
        if m.free(x, y):
            m.lantern(x, y, 220)
    m.scenery("fallen", 24, 84, 1, 200); m.ent("qdc_note", 25.4, 83.4, 2, count=17, angle=20)

    # --- who was here first -------------------------------------------------------------------------------------------------------------------------
    m.pack(30, 15, 4, (LAMB, 6, 1)); m.pack(44, 18, 4, (DOG, 4, 1))
    m.pack(30, 38, 5, (LAMB, 6, 1), (WOSE, 1, 0)); m.pack(46, 45, 5, (DOG, 5, 1)); m.pack(60, 49, 5, (LAMB, 5, 1), (WETHER, 1, 0)); m.pack(18, 45, 5, (DELVER, 4, 1), (POWDER, 1, 0))
    m.pack(56, 58, 4, (SCRAG, 4, 1)); m.pack(50, 79, 5, (WETHER, 2, 0), (DELVER, 3, 1)); m.pack(30, 84, 5, (DELVER, 5, 1), (POWDER, 1, 0)); m.pack(66, 88, 5, (DOG, 5, 1), (WETHER, 1, 0)); m.pack(46, 90, 4, (SCRAG, 4, 1))
    m.pack(76, 84, 3, (DELVER, 3, 1), (POWDER, 1, 0)); m.pack(56, 141, 5, (WETHER, 2, 0), (SCRAG, 3, 1)); m.pack(38, 143, 4, (DOG, 5, 1)); m.pack(68, 139, 4, (DELVER, 4, 1), (POWDER, 2, 0))
    m.pack(50, 154, 5, (WETHER, 3, 0)); m.pack(66, 157, 5, (LAMB, 6, 1), (WOSE, 1, 0)); m.pack(26, 159, 5, (SCRAG, 5, 1), (WETHER, 1, 0)); m.pack(42, 163, 4, (DOG, 6, 1))
    m.lurkers(10, ((DOG, 4, 1),), ((LAMB, 5, 1),), ((WETHER, 1, 0), (DELVER, 2, 1)), ((SCRAG, 4, 1),))
    m.tors()
    m.ledges()
    m.banks("clt_bank")
    m.thicket()
    m.finish()
    return m
