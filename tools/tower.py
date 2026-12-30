"""qdc_tower.map: the winding tower, a test of climbing round a solid middle.

A square tower with a ledge that winds up round it, always to the right as you look at
it. The camera looks at the side the hero is on, and turns as they round a corner
(src/csqc/turn.qc). Nothing is drawn on a grid of tiles here, because every spot has
others above and below it: it is all boxes, in the frame of the side they are on.

  u  along the ledge, the way up          v  out from the wall of the tower

What the camera needs, looking down at 50 degrees: a spot stays in sight if whatever is
RISE * 4 above it reaches out less than (height / 1.19) past it. So the ledge above has
to be high enough for WIDE plus the DEEP of the rooms, and see() checks that it is.

To make it taller, raise SIDES (4 are once round) and add to PLAN. The top is one open
floor, R to each side, with nothing on it but the way out: there is room for a battle.
"""
import os

from qmap import box

C, R, WIDE, DEEP = 1024, 640, 384, 160     # the middle, half the tower, the ledge, the rooms in the wall
RISE, STEP, TREAD = 192, 16, 32            # each side climbs this, in two flights
SIDES = 8
BRIGHT = 1.6
SLAB = 64                                  # how thick the ledge is where there is air below
BASE, SKY = -700, 3000
FLIGHTS = ((-480, -288), (288, 480))
ROOM = 256                                 # how high the openings of the rooms are
SILL = 32
KNIGHT, ENFORCER, ZOMBIE, OGRE, SCRAG, FIEND, HELLKNIGHT, HUSK, MACER, BULWARK = 1, 3, 5, 6, 7, 8, 12, 13, 30, 31
WALL, WALL2, FLOOR, FLOOR2, TRIM, PILLAR = "kep_wall", "kep_wall2", "kep_floor", "kep_floor2", "kep_trim", "kep_pillar"
NUMBER = 61


def room(a, b, **k):
    return dict(a=a, b=b, sill=0, **k)


def window(a, b):
    return dict(a=a, b=b, sill=SILL)


# For every side: the openings in its wall, where the parapet is gone, who stands about, and who
# comes out of the wall when somebody gets to the first flight. (kind, u, v)
PLAN = [
    dict(open=[room(-96, 96)], gaps=[], stand=[(KNIGHT, 20, 200), (KNIGHT, 160, 90), (KNIGHT, 560, 240)], ambush=[]),
    dict(open=[window(-240, -112), window(112, 240)], gaps=[(-64, 64)], stand=[(ENFORCER, -176, -90), (ENFORCER, 176, -90), (ZOMBIE, 60, 200), (ZOMBIE, 230, 150)], ambush=[]),
    dict(open=[room(-128, 128, fire=True)], gaps=[(180, 270)], stand=[(MACER, 540, 120), (KNIGHT, 580, 260)], ambush=[]),
    dict(open=[room(-264, 264, posts=True)], gaps=[(-270, -170)], stand=[(SCRAG, 40, 330), (SCRAG, 240, 330)], ambush=[(ZOMBIE, -190, -80), (KNIGHT, -30, -80), (KNIGHT, 60, -80), (ZOMBIE, 200, -80)]),
    dict(open=[window(-256, -144), window(-56, 56), window(144, 256)], gaps=[(60, 170)], stand=[(ENFORCER, -200, -90), (ENFORCER, 200, -90), (BULWARK, 0, 190)], ambush=[]),
    dict(open=[room(-264, 264, posts=True)], gaps=[], stand=[(OGRE, 190, 150), (KNIGHT, -40, 230), (KNIGHT, 90, 90)], ambush=[(HUSK, -190, -80), (HUSK, 0, -80)]),
    dict(open=[room(-128, 128, fire=True)], gaps=[(-270, -170)], stand=[(MACER, 200, 110), (MACER, 560, 230)], ambush=[]),
    dict(open=[], gaps=[(-60, 60)], stand=[(HELLKNIGHT, 60, 190), (KNIGHT, 200, 110), (KNIGHT, 200, 280), (SCRAG, -40, 330)], ambush=[]),
]
assert len(PLAN) == SIDES
TOP = SIDES * RISE + RISE // 2             # the open floor of the last flight, and the roof with it


def see():
    """Would the camera look over the ledge once round further up, into the back of the rooms?"""
    clear = 4 * RISE - SLAB
    need = (WIDE + DEEP) * 1.19 + 24
    assert clear >= need, ("the ledges are too close together", clear, need)
    assert ROOM >= (DEEP - 20) * 1.19 + 60, "the back of the rooms is behind the wall over their openings"


class Tower:
    def __init__(self):
        self.world, self.detail, self.models, self.ents = [], [], [], []

    # --- from the frame of a side to the map -------------------------------------
    def at(self, side, u, v, z=0):
        o = R + v
        x, y = ((u, -o), (o, u), (-u, o), (-o, -u))[side % 4]
        return C + x, C + y, z

    def box(self, side, u1, u2, v1, v2, z1, z2, tex, top=None, to=None, **k):
        assert u2 > u1 and v2 > v1 and z2 > z1, (side, u1, u2, v1, v2, z1, z2, tex)
        (a, b, _), (c, d, _) = self.at(side, u1, v1), self.at(side, u2, v2)
        (self.world if to is None else to).append(box(min(a, c), min(b, d), z1, max(a, c), max(b, d), z2, tex, top=top, **k))

    def yaw(self, side, way):
        """way: 0 looks out from the wall, 90 up the ledge, 270 down it, 180 at the wall."""
        return (270 + side * 90 + way) % 360

    def ent(self, name, side, u, v, z, **keys):
        self.ents.append((name, self.at(side, u, v, z), keys))

    def lamp(self, side, u, v, z, light, colour="1 0.62 0.28", **k):
        self.ent("light", side, u, v, z, light=round(light * BRIGHT), _color=colour, **k)

    def torch(self, side, u, z, v=0, light=330):
        o = self.at(side, u, v, z + 72)
        self.ents.append(("qdc_sconce", o, dict(angle=self.yaw(side, 0) or 360)))
        self.lamp(side, u, v + 34, z + 96, light, style=1)

    def monster(self, side, kind, u, v, z, **keys):
        self.ent("qdc_monster", side, u, v, z + 26, qdc_mon=kind, angle=self.yaw(side, 270) or 360, **keys)

    # --- the parts ------------------------------------------------------------------
    def floor_at(self, i, u):
        """How high the ledge is on side i."""
        z = i * RISE
        for a, b in FLIGHTS:
            if u >= b:
                z += RISE // 2
            elif u > a:
                z += STEP * (int((u - a) // TREAD) + 1)
        return z

    def ledge(self, i, a, b, z, under, tex=FLOOR):
        self.box(i, a, b, 0, WIDE, BASE if under < 4 * RISE else under - SLAB, z, WALL, top=tex)

    def parapet(self, i, a, b, z, v1=WIDE - 20, v2=WIDE, high=36):
        self.box(i, a, b, v1, v2, z, z + high - 8, WALL2)
        self.box(i, a, b, v1 - 4, v2 + 4, z + high - 8, z + high, TRIM, to=self.detail)
        self.box(i, a, b, v1, v2, z + high, z + 260, "clip")

    def side(self, i, plan):
        z0, T = i * RISE, i * RISE + RISE // 2
        self.ledge(i, -R, FLIGHTS[0][0], z0, z0)
        self.parapet(i, -R, FLIGHTS[0][0], z0)
        self.ledge(i, FLIGHTS[0][1], FLIGHTS[1][0], T, T, FLOOR2)
        at = FLIGHTS[0][1]
        for a, b in plan["gaps"] + [(FLIGHTS[1][0], FLIGHTS[1][0])]:
            if a > at:
                self.parapet(i, at, a, T)
            if b > a:                                   # what is left of it
                self.box(i, a, a + 14, WIDE - 18, WIDE, T, T + 14, WALL2, to=self.detail)
                self.box(i, b - 22, b, WIDE - 18, WIDE, T, T + 20, WALL2, to=self.detail)
            at = b
        z1 = (i + 1) * RISE
        self.ledge(i, FLIGHTS[1][1], R, z1, z1)
        self.parapet(i, FLIGHTS[1][1], R, z1)
        for f, (a, b) in enumerate(FLIGHTS):
            low = z0 + f * RISE // 2
            for k in range(RISE // 2 // STEP):
                self.ledge(i, a + k * TREAD, a + (k + 1) * TREAD, low + (k + 1) * STEP, low, TRIM)
                self.parapet(i, a + k * TREAD, a + (k + 1) * TREAD, low + (k + 1) * STEP)
        self.corner(i, z1)
        self.wall(i, plan["open"], T)
        for u, z in ((-560, z0), (560, z1)):
            self.torch(i, u, z)
        for u in (-296, 296):
            clear = all(not (o["a"] - 40 < u < o["b"] + 40) for o in plan["open"])
            if clear:
                self.torch(i, u * .93 if abs(u) < 300 else u, T)
        for kind, u, v in plan["stand"]:
            sill = next((o["sill"] for o in plan["open"] if v < 0 and o["a"] < u < o["b"]), 0)
            self.monster(i, kind, u, v, self.floor_at(i, u) + sill)
        if plan["ambush"]:
            self.ent("qdc_trigger", i, -400, WIDE / 2, z0 + 60, target=f"wake{i}", height=200)
            for kind, u, v in plan["ambush"]:
                self.monster(i, kind, u, v, T, targetname=f"wake{i}")

    def corner(self, i, z, under=None):
        """The landing past the end of side i."""
        self.ledge(i, R, R + WIDE, z, z, FLOOR2)
        self.parapet(i, R, R + WIDE, z)
        # the far side of it is the next side's parapet, a little further back
        self.box(i, R + WIDE - 20, R + WIDE, 0, WIDE - 20, z, z + 28, WALL2)
        self.box(i, R + WIDE - 24, R + WIDE + 4, 0, WIDE - 24, z + 28, z + 36, TRIM, to=self.detail)
        self.box(i, R + WIDE - 20, R + WIDE, 0, WIDE - 20, z + 36, z + 260, "clip")
        self.lamp(i, R + WIDE * .5, WIDE * .5, z + 150, 210, "0.62 0.72 1")

    def wall(self, i, openings, T):
        """The shell of the tower on this side, once round high, with holes in it. Side by side
        the four shells go round the block in the middle like the blades of a windmill."""
        top = min(TOP, (i + 4) * RISE + RISE // 2 if i + 4 < SIDES else TOP)
        low = BASE if i < 4 else T
        a = -R
        for o in sorted(openings, key=lambda o: o["a"]):
            floor, head = T + o["sill"], T + ROOM
            self.box(i, a, o["a"], -DEEP, 0, low, top, WALL, top=FLOOR2)
            if floor > low:
                self.box(i, o["a"], o["b"], -DEEP, 0, low, floor, WALL, top=FLOOR2)
            self.box(i, o["a"], o["b"], -DEEP, 0, head, top, WALL, top=FLOOR2)
            a = o["b"]
            mid, d = (o["a"] + o["b"]) / 2, self.detail
            for q, s in ((o["a"], -1), (o["b"], 1)):
                self.box(i, min(q, q + 14 * s), max(q, q + 14 * s), 0, 8, floor, head, PILLAR, to=d)
            self.box(i, o["a"] - 14, o["b"] + 14, 0, 10, head, head + 16, TRIM, to=d)
            if o["sill"]:
                self.box(i, o["a"] - 6, o["b"] + 6, 0, 6, floor - 10, floor, TRIM, to=d)
            self.lamp(i, mid, -DEEP * .55, T + 130, 240, "1 0.55 0.22", style=1)
            if o["b"] - o["a"] > 400:
                self.lamp(i, o["a"] + 90, -60, T + 120, 190); self.lamp(i, o["b"] - 90, -60, T + 120, 190)
            if o.get("posts"):
                for u in (-110, 110):
                    self.box(i, u - 14, u + 14, -34, -6, T, T + ROOM, PILLAR)
            if o.get("fire"):
                self.box(i, mid - 14, mid + 14, -94, -66, T, T + 20, TRIM)
                self.ent("qdc_checkpoint", i, mid, -80, T + 26)
        self.box(i, a, R - DEEP, -DEEP, 0, low, top, WALL, top=FLOOR2)
        # a band of stone round it at the height of every ledge, and lit panes higher up
        if top - T > 400:
            for u in (-420, 420):
                self.box(i, u - 28, u + 28, 0, 3, T + 330, T + 450, "kep_glass", to=self.detail)
                self.box(i, u - 34, u + 34, 0, 8, T + 322, T + 330, TRIM, to=self.detail)
                self.lamp(i, u, 40, T + 380, 150)

    def start(self):
        """Where they arrive: the corner before the first side, and a jetty of stone to the south."""
        a, b = -R - WIDE, -R
        self.box(0, a, b, 0, WIDE + 260, BASE, 0, WALL, top=FLOOR2)
        self.parapet(0, a, b, 0, WIDE + 240, WIDE + 260)
        self.box(0, a, a + 20, 0, WIDE + 240, 0, 28, WALL2); self.box(0, a, a + 20, 0, WIDE + 240, 36, 260, "clip")
        self.box(0, a - 4, a + 24, 0, WIDE + 236, 28, 36, TRIM, to=self.detail)
        self.box(0, a + 20, b, -20, 0, 0, 28, WALL2); self.box(0, a + 20, b, -20, 0, 36, 260, "clip")
        self.box(0, a + 20, b, -24, 4, 28, 36, TRIM, to=self.detail)
        self.box(0, b - 20, b, WIDE, WIDE + 240, 0, 28, WALL2); self.box(0, b - 20, b, WIDE, WIDE + 240, 36, 260, "clip")
        self.box(0, b - 24, b + 4, WIDE, WIDE + 236, 28, 36, TRIM, to=self.detail)
        mid = (a + b) / 2
        for k in range(4):
            self.ent("info_player_start", 0, mid + (k % 2 * 2 - 1) * 45, WIDE + 20 - k // 2 * 90, 25, angle=90)
        self.ent("qdc_way", 0, mid, WIDE + 160, 26, qdc_to=0, message="the fields outside Hallowmere", height=44)
        self.lamp(0, mid, WIDE + 100, 130, 300, "0.62 0.72 1")
        self.lamp(0, mid, 180, 150, 260, "0.62 0.72 1")

    def summit(self):
        """The last flight, and the roof it comes out on."""
        z0, (a, b) = SIDES * RISE, FLIGHTS[0]
        self.ledge(SIDES, -R, a, z0, z0)
        self.parapet(SIDES, -R, a, z0)
        for k in range(RISE // 2 // STEP):
            self.ledge(SIDES, a + k * TREAD, a + (k + 1) * TREAD, z0 + (k + 1) * STEP, z0, TRIM)
            self.parapet(SIDES, a + k * TREAD, a + (k + 1) * TREAD, z0 + (k + 1) * STEP)
        self.ledge(SIDES, b, 64, TOP, TOP, FLOOR2)
        self.parapet(SIDES, b, 64, TOP)
        self.box(SIDES, 44, 64, 0, WIDE - 20, TOP, TOP + 28, WALL2); self.box(SIDES, 44, 64, 0, WIDE - 20, TOP + 36, TOP + 260, "clip")
        self.box(SIDES, 40, 68, 0, WIDE - 24, TOP + 28, TOP + 36, TRIM, to=self.detail)
        for s in range(4):
            if s == 0:
                self.parapet(s, 64, R, TOP, -20, 0); self.parapet(s, -R, b, TOP, -20, 0)
            else:
                self.parapet(s, -R, R, TOP, -20, 0)
            x, y, _ = self.at(s, R - 34, -34)
            self.world.append(box(x - 26, y - 26, TOP, x + 26, y + 26, TOP + 60, PILLAR, top=TRIM))
            self.ents += [("qdc_bigflame", (x, y, TOP + 66), {}), ("light", (x, y, TOP + 130), dict(light=600, _color="1 0.62 0.28", style=1))]
        self.ents += [("light", (C + a, C + b, TOP + 260), dict(light=480, _color="0.6 0.7 1")) for a in (-300, 300) for b in (-300, 300)]
        # the way out, and the pay
        self.world += [box(C - 200, C - 200, TOP, C + 200, C + 200, TOP + 8, TRIM, top=FLOOR), box(C - 56, C + 44, TOP + 8, C + 56, C + 156, TOP + 12, TRIM), box(C - 46, C + 54, TOP + 12, C + 46, C + 146, TOP + 14, "*qdc_gate")]
        self.ents += [("qdc_towerexit", (C, C + 100, TOP + 36), {}), ("light", (C, C + 100, TOP + 90), dict(light=320, _color="0.75 0.5 1")),
                      ("qdc_chest", (C, C - 90, TOP + 8), dict(ch_hoard=2, angle=270))]
        for kind, x, y in ((OGRE, -180, 120), (HELLKNIGHT, 180, 60), (KNIGHT, -90, -260), (KNIGHT, 110, -250)):
            self.ents.append(("qdc_monster", (C + x, C + y, TOP + 34), dict(qdc_mon=kind, angle=270)))

    def shell(self):
        a, b = -1000, 2 * C + 1000
        for o in ((a, a, SKY, b, b, SKY + 16), (a, a, BASE - 16, b, b, BASE), (a - 16, a, BASE, a, b, SKY), (b, a, BASE, b + 16, b, SKY), (a, a - 16, BASE, b, a, SKY), (a, b, BASE, b, b + 16, SKY)):
            self.world.append(box(*o, "skyqdc"))
        self.world.append(box(a, a, BASE, b, b, BASE + 4, "far_rock2"))
        k = R - DEEP
        self.world.append(box(C - k, C - k, BASE, C + k, C + k, TOP, WALL, top=FLOOR2))

    def build(self):
        see()
        self.shell()
        self.start()
        for i, plan in enumerate(PLAN):
            self.side(i, plan)
        self.summit()

    def write(self, path):
        out = ["// The Winding Tower. Generated by tools/tower.py", "{", '"classname" "worldspawn"', '"wad" "qdc.wad"', '"message" "The Winding Tower"', f'"qdc_zone" "{NUMBER}"',
               '"_minlight" "34"', '"_sunlight" "190"', '"_sun_mangle" "-60 -52 0"', '"_sunlight_color" "0.6 0.72 1"', '"_sunlight2" "190"', '"_sunlight2_color" "0.46 0.54 0.8"']
        for faces in self.world:
            out += ["{", *faces, "}"]
        out += ["}", "{", '"classname" "func_detail"']
        for faces in self.detail:
            out += ["{", *faces, "}"]
        out.append("}")
        for name, o, keys in self.ents:
            out += ["{", f'"classname" "{name}"', '"origin" "%g %g %g"' % o, *(f'"{k}" "{v}"' for k, v in keys.items()), "}"]
        open(path, "w").write("\n".join(out) + "\n")
        print(f"  wrote {path}: {len(self.world)} + {len(self.detail)} brushes, {sum(e[0] == 'qdc_monster' for e in self.ents)} monsters, top at {TOP}")


def make(root):
    t = Tower()
    t.build()
    t.write(os.path.join(root, "maps", "qdc_tower.map"))
