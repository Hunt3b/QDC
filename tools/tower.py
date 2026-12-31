"""qdc_tower.map: Doctor Crake's tower. Four parts, all in one map:

  the ground floor   indoors, down at G, west. When it is clear the lift works
  the lift           a chamber of its own in the east. The platform stands still, and the
                     walls of the shaft go down past it: they are brush models that the
                     client draws where they belong (src/csqc/crake.qc), RINGS below
  the climb          once round the outside of the tower, always to the right as you look at
                     it. The camera looks at the side the hero is on (src/csqc/turn.qc)
  the roof           one open floor, R to each side, with the doctor's table on it

Only the part the hero is in is drawn (src/shared/areas.qc), so they may lie above each
other. Nothing here is on a grid of tiles: it is all boxes, outside in the frame of a side.

  u  along the ledge, the way up          v  out from the wall of the tower

What the camera needs, looking down at 50 degrees: a spot stays in sight if whatever is
RISE * 4 above it reaches out less than (height / 1.19) past it. see() checks that.

To make the climb longer, raise SIDES (4 are once round) and add to PLAN.
"""
import os

from qmap import box

CX, CY = 400, 1024                         # the middle of the tower (TOWER_MID in src/shared/areas.qc)
R, WIDE, DEEP = 640, 384, 160              # half the tower, the ledge, the rooms in the wall
RISE, STEP, TREAD = 192, 16, 32            # each side climbs this, in two flights
SIDES = 4
Z0 = 900                                   # where the climb begins
BRIGHT = 1.6
SLAB = 64                                  # how thick the ledge is where there is air below
BASE, SKY = -560, 3000
WEST, EAST = -1000, 1950                   # of the open air: the lift is east of it
FLIGHTS = ((-480, -288), (288, 480))
ROOM = 256                                 # how high the openings of the rooms are
SILL = 32
KNIGHT, ENFORCER, ZOMBIE, OGRE, SCRAG, FIEND, HELLKNIGHT, HUSK, MACER, BULWARK = 1, 3, 5, 6, 7, 8, 12, 13, 30, 31
WALL, WALL2, FLOOR, FLOOR2, TRIM, PILLAR = "kep_wall", "kep_wall2", "kep_floor", "kep_floor2", "kep_trim", "kep_pillar"
NUMBER = 61
G, H = -960, -608                          # floor and ceiling of the ground floor
LX, DOOR = 2520, 150                       # the middle of the lift shaft, how high its doors are


def room(a, b, **k):
    return dict(a=a, b=b, sill=0, **k)


def window(a, b):
    return dict(a=a, b=b, sill=SILL)


# For every side: the openings in its wall, where the parapet is gone, who stands about, and who
# comes out of the wall when somebody gets to the first flight. (kind, u, v)
PLAN = [
    dict(open=[window(-240, -112), window(112, 240)], gaps=[(-64, 64)], stand=[(ENFORCER, -176, -90), (ENFORCER, 176, -90), (ZOMBIE, 60, 200), (KNIGHT, 230, 150), (KNIGHT, 130, 290), (HUSK, 560, 200)], ambush=[(ZOMBIE, -150, 90), (HUSK, 90, 250)],
         more=[("coil", -20, 330, .9), ("drums", 262, 340, 0), ("bones", -200, 330, 0), ("cage", 330, 420, 0), ("banner", 0, 6, 150)]),
    dict(open=[room(-264, 264, posts=True)], gaps=[(-270, -170)], stand=[(SCRAG, 40, 330), (SCRAG, 240, 330), (OGRE, 200, 150), (SCRAG, -120, 340), (KNIGHT, 520, 110), (KNIGHT, 570, 250)], ambush=[(ZOMBIE, -190, -80), (HUSK, -30, -80), (HUSK, 60, -80), (ZOMBIE, 200, -80), (FIEND, 0, -80)],
         more=[("pod", -200, -120, 0), ("pod", -60, -120, 0), ("pod", 60, -120, 0), ("pod", 200, -120, 0), ("coil", 250, 330, .9), ("worklamp", -250, 40, 0), ("cage", -380, 420, 0)]),
    dict(open=[room(-128, 128, fire=True)], gaps=[(180, 270)], stand=[(MACER, 540, 120), (KNIGHT, 580, 260), (KNIGHT, 180, 90), (ENFORCER, 590, 60), (ZOMBIE, -200, 220)], ambush=[(FIEND, 60, 200), (HUSK, -120, 120), (HUSK, 160, 260), (ZOMBIE, 220, 160)],
         more=[("slab", -210, 80, 0), ("bones", 200, 330, 0), ("valve", 250, 14, 0), ("banner", -200, 6, 150), ("banner", 200, 6, 150), ("cage", 60, 420, 0)]),
    dict(open=[window(-256, -144), window(144, 256)], gaps=[(-60, 60)], stand=[(ENFORCER, -200, -90), (ENFORCER, 200, -90), (BULWARK, 0, 190), (HELLKNIGHT, 230, 240), (SCRAG, -40, 330), (SCRAG, 120, 340), (KNIGHT, 540, 200)], ambush=[(FIEND, -120, 110), (ZOMBIE, 40, 90), (ZOMBIE, 120, 120), (HUSK, -40, 280)],
         more=[("coil", -230, 330, .9), ("coil", 250, 330, .9), ("console", 0, 20, 0), ("servers", -90, 20, 0), ("servers", 90, 20, 0), ("cage", -330, 420, 0)]),
]
assert len(PLAN) == SIDES
TOP = Z0 + SIDES * RISE + RISE // 2             # the open floor of the last flight, and the roof with it


def see():
    """Would the camera look over the ledge once round further up, into the back of the rooms?"""
    clear = 4 * RISE - SLAB
    need = (WIDE + DEEP) * 1.19 + 24
    assert clear >= need, ("the ledges are too close together", clear, need)
    assert ROOM >= (DEEP - 20) * 1.19 + 60, "the back of the rooms is behind the wall over their openings"


class Tower:
    def __init__(self):
        self.world, self.detail, self.models, self.ents = [], [], [], []      # models: (keys, brushes)

    # --- from the frame of a side to the map -------------------------------------
    def at(self, side, u, v, z=0):
        o = R + v
        x, y = ((u, -o), (o, u), (-u, o), (-o, -u))[side % 4]
        return CX + x, CY + y, z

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
        z = Z0 + i * RISE
        for a, b in FLIGHTS:
            if u >= b:
                z += RISE // 2
            elif u > a:
                z += STEP * (int((u - a) // TREAD) + 1)
        return z

    def ledge(self, i, a, b, z, under, tex=FLOOR):
        self.box(i, a, b, 0, WIDE, BASE if under < Z0 + 4 * RISE else under - SLAB, z, WALL, top=tex)

    def parapet(self, i, a, b, z, v1=WIDE - 20, v2=WIDE, high=36):
        self.box(i, a, b, v1, v2, z, z + high - 8, WALL2)
        self.box(i, a, b, v1 - 4, v2 + 4, z + high - 8, z + high, TRIM, to=self.detail)
        self.box(i, a, b, v1, v2, z + high, z + 260, "clip")

    def side(self, i, plan):
        z0, T = Z0 + i * RISE, Z0 + i * RISE + RISE // 2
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
        z1 = z0 + RISE
        self.ledge(i, FLIGHTS[1][1], R, z1, z1)
        self.parapet(i, FLIGHTS[1][1], R, z1)
        for f, (a, b) in enumerate(FLIGHTS):
            low = z0 + f * RISE // 2
            for k in range(RISE // 2 // STEP):
                self.ledge(i, a + k * TREAD, a + (k + 1) * TREAD, low + (k + 1) * STEP, low, TRIM)
                self.parapet(i, a + k * TREAD, a + (k + 1) * TREAD, low + (k + 1) * STEP)
        self.corner(i, z1)
        self.wall(i, plan["open"], T)
        for u, z in ((-420 if not i else -560, z0), (560, z1)) if i else ((560, z1),):
            self.torch(i, u, z)
        for u in (-296, 296):
            clear = all(not (o["a"] - 40 < u < o["b"] + 40) for o in plan["open"])
            if clear:
                self.torch(i, u * .93 if abs(u) < 300 else u, T)
        for kind, u, v in plan["stand"]:
            sill = next((o["sill"] for o in plan["open"] if v < 0 and o["a"] < u < o["b"]), 0)
            self.monster(i, kind, u, v, self.floor_at(i, u) + sill)
        self.dress(i, plan["more"], T)
        if plan["ambush"]:
            self.ent("qdc_trigger", i, -400, WIDE / 2, z0 + 60, target=f"wake{i}", height=200)
            for kind, u, v in plan["ambush"]:
                self.monster(i, kind, u, v, T, targetname=f"wake{i}")

    def dress(self, i, what, T):
        """What there is to look at on the way up: pipes and cable up the wall, stone ribs, and what
        the doctor has left lying about. Low, or flat against the wall: it must hide nobody."""
        d, z0 = self.detail, Z0 + i * RISE
        for u in (-608, 604):                                     # ribs, at both ends of the side
            if not (i == 0 and u < 0):
                self.box(i, u - 18, u + 18, 0, 16, z0, TOP - 40, WALL2, to=d)
                self.box(i, u - 24, u + 24, 0, 22, TOP - 40, TOP - 24, TRIM, to=d)
        for u in (-468, -452, 330, 346, 362):                       # cable, from the lift's engine to the roof
            self.box(i, u - 4, u + 4, 0, 8, z0 + 4, TOP, "qdc_metal", to=d)
        for z in range(z0 + 130, TOP - 30, 150):
            self.box(i, -478, -442, 0, 11, z, z + 10, TRIM, to=d); self.box(i, 320, 372, 0, 11, z, z + 10, TRIM, to=d)
        for name, u, v, k in what:
            if name == "coil":
                self.box(i, u - 24, u + 24, v - 24, v + 24, T, T + 14, PILLAR, top=TRIM)
                self.ent("qdc_bigcoil", i, u, v, T + 14, scale=k)
                self.lamp(i, u, v, T + 110, 260, "0.5 0.75 1")
            elif name == "cage":                                   # hung out over the drop, on an arm
                z = self.floor_at(i, u)
                self.box(i, u - 5, u + 5, WIDE - 12, v + 6, z + 44, z + 52, "qdc_metal", to=d)
                self.box(i, u - 2, u + 2, v - 2, v + 2, z - 30, z + 44, "qdc_metal", to=d)
                self.box(i, u - 26, u + 26, v - 24, v + 24, z - 38, z - 30, "qdc_metal", to=d); self.box(i, u - 26, u + 26, v - 24, v + 24, z - 130, z - 124, "qdc_metal", to=d)
                for a in (-26, -9, 6, 23):
                    self.box(i, u + a, u + a + 3, v + 21, v + 24, z - 124, z - 38, "qdc_metal", to=d); self.box(i, u + a, u + a + 3, v - 24, v - 21, z - 124, z - 38, "qdc_metal", to=d)
                self.ent("qdc_prop", i, u, v, z - 124, netname="bones", angle=self.yaw(i, 0) or 360)
            else:
                self.ent("qdc_prop", i, u, v, T + (k if name == "banner" else 0), netname=name, angle=self.yaw(i, 0) or 360)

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
        top = TOP
        low = BASE if i < 4 else T
        a = -R
        if not i:                                   # the door the lift comes out at
            for u1, u2, f, t in ((-R, -632, low, top), (-632, -504, low, Z0), (-632, -504, Z0 + 170, top)):
                self.box(0, u1, u2, -DEEP, 0, f, t, WALL, top=FLOOR2)
            for u in (-646, -504):
                self.box(0, u, u + 14, 0, 10, Z0, Z0 + 170, PILLAR, to=self.detail)
            self.box(0, -650, -486, 0, 12, Z0 + 170, Z0 + 188, TRIM, to=self.detail)
            self.box(0, -632, -504, -DEEP, -DEEP + 8, Z0, Z0 + 170, "qdc_black", to=self.detail)
            self.box(0, -632, -504, -40, -8, Z0, Z0 + 170, "clip")          # (nobody goes back in)
            self.lamp(0, -568, -60, Z0 + 130, 260, "1 0.8 0.5")
            a = -504
        for o in sorted(openings, key=lambda o: o["a"]):
            floor, head = T + o["sill"], min(T + ROOM, TOP - 28)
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
                    self.box(i, u - 14, u + 14, -34, -6, T, head, PILLAR)
            if o.get("fire"):
                self.box(i, mid - 14, mid + 14, -94, -66, T, T + 20, TRIM)
                self.ent("qdc_checkpoint", i, mid, -80, T + 26, height=300)        # (whoever only walks past has it too)
        self.box(i, a, R - DEEP, -DEEP, 0, low, top, WALL, top=FLOOR2)
        # a band of stone round it at the height of every ledge, and lit panes higher up
        if top - T > 460:
            for u in (-420, 420):
                self.box(i, u - 28, u + 28, 0, 3, T + 330, T + 450, "kep_glass", to=self.detail)
                self.box(i, u - 34, u + 34, 0, 8, T + 322, T + 330, TRIM, to=self.detail)
                self.lamp(i, u, 40, T + 380, 150)

    def start(self):
        """Out of the door: the corner before the first side, railed off."""
        a, b, z = -R - WIDE, -R, Z0
        self.box(0, a, b, 0, WIDE, BASE, z, WALL, top=FLOOR2)
        self.parapet(0, a, b, z)
        self.box(0, a, a + 20, 0, WIDE - 20, z, z + 28, WALL2); self.box(0, a, a + 20, 0, WIDE - 20, z + 36, z + 260, "clip")
        self.box(0, a - 4, a + 24, 0, WIDE - 24, z + 28, z + 36, TRIM, to=self.detail)
        self.box(0, a + 20, b, -20, 0, z, z + 28, WALL2); self.box(0, a + 20, b, -20, 0, z + 36, z + 260, "clip")
        self.box(0, a + 20, b, -24, 4, z + 28, z + 36, TRIM, to=self.detail)
        self.lamp(0, (a + b) / 2, 180, z + 150, 260, "0.62 0.72 1")
        for k in range(4):
            self.ent("qdc_spot", 0, -590 + (k % 2) * 44, 40 + k // 2 * 50, z + 26, targetname="door", angle=270)
        self.ent("qdc_checkpoint", 0, -760, 190, z + 26)

    def summit(self):
        """The last flight, and the roof it comes out on."""
        z0, (a, b) = Z0 + SIDES * RISE, FLIGHTS[0]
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
            x, y, _ = self.at(s, R - 60, -60)
            self.world += [box(x - 40, y - 40, TOP, x + 40, y + 40, TOP + 16, PILLAR, top=TRIM), box(x - 28, y - 28, TOP + 16, x + 28, y + 28, TOP + 28, TRIM)]
            self.ents += [("qdc_bigcoil", (x, y, TOP + 28), dict(count=s)), ("light", (x, y, TOP + 190), dict(light=900, _color="0.5 0.75 1"))]
        self.ents += [("light", (CX + a, CY + b, TOP + 280), dict(light=900, _color="0.6 0.72 1")) for a in (-300, 300) for b in (-300, 300)]
        self.ent("qdc_checkpoint", SIDES, 0, 130, TOP + 26)
        # the bars that shut behind them
        x1, y1, _ = self.at(0, b, -20); x2, y2, _ = self.at(0, 64, 0)
        self.bars("roof", min(x1, x2), min(y1, y2) + 6, max(x1, x2), max(y1, y2) - 6, TOP, 100, down=True)
        # where it was made: a round of stone, the table (a model), and the mast over it
        m = (CX, CY + 60)
        self.world += [box(m[0] - 230, m[1] - 130, TOP, m[0] + 230, m[1] + 130, TOP + 2, TRIM, top=FLOOR)]
        k = (CX - 210, CY + 60)
        self.world.append(box(k[0] - 30, k[1] - 60, TOP + 2, k[0] + 20, k[1] + 60, TOP + 14, TRIM))
        self.detail += [box(k[0] - 14, k[1] - 8, TOP + 14, k[0] + 2, k[1] + 8, TOP + 330, "kep_trim"), box(k[0] - 24, k[1] - 18, TOP + 14, k[0] + 12, k[1] + 18, TOP + 44, PILLAR)]
        self.detail += [box(k[0] - 18, k[1] - 12, TOP + z, k[0] + 6, k[1] + 12, TOP + z + 8, WALL2) for z in (110, 190, 270)]
        self.ents += [("qdc_crakelair", (CX, CY + 60, TOP + 26), dict(height=600)), ("qdc_towerexit", (CX, CY - 330, TOP + 36), dict(targetname="won")), ("qdc_spot", (CX, CY - 470, TOP + 26), dict(targetname="arena", angle=90))]
        for x, y, what, way in ((-560, 60, "console", 0), (-560, 130, "console", 0), (-520, -160, "servers", 0), (560, 80, "servers", 180), (540, -40, "drums", 180), (-200, 575, "console", 270), (200, 575, "servers", 270), (330, 570, "valve", 270)):
            self.prop(what, CX + x, CY + y, TOP, way)

    # --- indoors --------------------------------------------------------------------
    def prop(self, what, x, y, z, way=0, **k):
        self.ents.append(("qdc_prop", (x, y, z), dict(netname=what, angle=way or 360, **k)))

    def bars(self, name, x1, y1, x2, y2, z, high, down=False):
        """Iron bars that go into the floor. down: they are in it to begin with."""
        b, long, n = [], x2 - x1 > y2 - y1, 0
        n = int(max(x2 - x1, y2 - y1) // 20)
        for i in range(n + 1):
            q = i * (max(x2 - x1, y2 - y1) - 6) / n
            b.append(box(x1 + q, y1, z, x1 + q + 6, y2, z + high, "qdc_metal") if long else box(x1, y1 + q, z, x2, y1 + q + 6, z + high, "qdc_metal"))
        for q in (.25, .8):
            b.append(box(x1, y1 - 2, z + high * q, x2, y2 + 2, z + high * q + 6, "qdc_metal"))
        self.models.append((dict(classname="qdc_bars", targetname=name, height=high + 4, count=int(down)), b))

    def ground(self):
        """G: the floor, H: the ceiling. Rooms are carved out of a block; walls that run east-west
        inside are low, or they would hide what is north of them."""
        rooms = [(784, -960, 1264, -480), (560, -480, 1488, 560), (0, -950, 528, 900), (1520, -950, 1930, 900), (704, 560, 1344, 1008), (528, -940, 784, -800), (1264, -940, 1520, -800),
                 (-760, -950, -32, 900), (1962, -950, 2690, 240)]
        X0, Y0, X1, Y1 = -792, -992, 2722, 1040
        EX, EY = 1962, 272                                  # beyond this, and north of that, is the lift's chamber
        self.unseen = []
        xs = sorted({X0, X1, *[r[0] for r in rooms], *[r[2] for r in rooms]}); ys = sorted({Y0, Y1, EY, *[r[1] for r in rooms], *[r[3] for r in rooms]})
        for y1, y2 in zip(ys, ys[1:]):
            run = None
            for x1, x2 in [*zip(xs, xs[1:]), (X1, X1)]:
                solid = x1 < X1 and not (x1 >= EX and y1 >= EY) and not any(r[0] <= x1 and x2 <= r[2] and r[1] <= y1 and y2 <= r[3] for r in rooms)
                # What stands between two rooms is low: the camera looks in from the south and from
                # above, and would see a wall's end and nothing but black behind it. What has no
                # room north of it, or is the end of the floor, stands
                in_row = [r for r in rooms if r[1] <= y1 and y2 <= r[3]]
                low = y1 >= -950 and (any(r[0] < x2 and x1 < r[2] and y2 <= r[1] < y2 + 400 for r in rooms) or any(r[2] <= x1 for r in in_row) and any(r[0] >= x2 for r in in_row))
                if run and (not solid or low != run[2]):
                    self.world += self.holed(run[:2], y1, y2, run[2]); run = None
                if solid:
                    run = (run[0], x2, low) if run else (x1, x2, low)
        self.models.append((dict(classname="qdc_unseen"), self.unseen))
        for x1, x2, y2 in ((X0, EX, Y1), (EX, X1, EY)):
            self.world += [box(x1, Y0, G - 32, x2, y2, G, FLOOR), box(x1, Y0, H, x2, y2, H + 16, WALL)]
        lay = lambda x1, y1, x2, y2, t, h=1: self.detail.append(box(x1, y1, G, x2, y2, G + h, t))
        lay(960, -900, 1088, -480, "kep_carpet"); lay(960, -480, 1088, 540, "kep_carpet")
        lay(0, -330, 528, 330, FLOOR2); lay(1520, -330, 1930, 330, FLOOR2)
        lay(528, -900, 960, -840, "kep_carpet"); lay(1088, -900, 1520, -840, "kep_carpet")
        self.more_rooms()
        # the lift: the same platform, and the same shaft, as the one in the east
        self.platform(1024, G)
        for a, b in ((704, 896), (1152, 1344)):
            self.world.append(box(a, 552, G, b, 570, G + 44, WALL2)); self.detail.append(box(a, 548, G + 44, b, 574, G + 52, TRIM)); self.world.append(box(a, 552, G + 52, b, 570, H, "clip"))
        self.bars("lift", 896, 556, 1152, 564, G, 84)
        for x in (700, 896 - 26, 1152, 1348 - 26):
            self.world.append(box(x, 546, G, x + 26, 574, G + 110, PILLAR, top=TRIM))
        for y in (1009,):
            self.detail += [box(1024 + q - 30, y - 9, G + 90, 1024 + q + 30, y - 1, G + 200, "kep_glass") for q in (-220, 0, 220)]
        # coils on plinths down the hall, and the engine in the middle of it all
        for x in (690, 1358):
            for y in (-330, 380):
                self.world += [box(x - 30, y - 30, G, x + 30, y + 30, G + 24, PILLAR, top=TRIM)]
                self.ents += [("qdc_bigcoil", (x, y, G + 24), dict(scale=1.6)), ("light", (x, y, G + 170), dict(light=520, _color="0.5 0.75 1"))]
        for q in (-1, 1):                                      # chimney breasts, along the side walls
            for y in (-460, 0, 460):
                x = 1024 + q * 464
                self.detail.append(box(min(x, x - q * 18), y - 22, G, max(x, x - q * 18), y + 22, H if y > 330 else G + 110, PILLAR, top=TRIM))
        for x, y, w, d in ((850, -380, 90, 24), (1108, -380, 90, 24), (620, 120, 24, 100), (1404, 120, 24, 100), (860, 250, 100, 24), (1088, 250, 100, 24)):
            self.world += [box(x, y, G, x + w, y + d, G + 36, WALL2, top=TRIM)]
        P = self.prop
        for x in (620, 1428):
            P("banner", x, 896, G + 190, 270)
            P("drums", 672 if x < 1024 else 1392, -700, G + 64, 90); P("valve", 672 if x < 1024 else 1392, -590, G + 64, 90)
        for y in (-820, -640):
            P("statue", 806, y, G, 0); P("statue", 1242, y, G, 180)
        for i, x in enumerate((50, 130, 370, 450)):
            P("pod", x, 306, G, 270)
        for y, w in ((-220, "servers"), (-150, "servers"), (140, "console")):
            P(w, 20, y, G, 0)
        P("reactor", 250, -10, G); P("worklamp", 420, -250, G, 120); P("drums", 120, -290, G, 90); P("valve", 170, -308, G, 90); P("shelf", 420, -308, G, 90)
        for y in (-200, -20, 160):
            for x in (1620, 1790):
                P("slab", x, y, G, 90)
        P("hung", 1700, 300, G + 200, 270);
        P("shelf", 1906, -120, G, 180); P("shelf", 1906, 130, G, 180); P("worklamp", 1550, 280, G, 300); P("bones", 1890, -285, G); P("drums", 620, -430, G, 45); P("drums", 1430, -430, G, 135); P("bones", 610, 500, G); P("candles", 1440, 500, G)
        for x, y, z, l, c in ((1024, -720, 200, 380, "1 0.72 0.42"), (1024, -200, 230, 460, "1 0.72 0.42"), (1024, 330, 230, 460, "1 0.72 0.42"), (720, 30, 200, 320, "1 0.72 0.42"), (1330, 30, 200, 320, "1 0.72 0.42"),
                              (120, 180, 190, 330, "0.5 1 0.66"), (400, 180, 190, 330, "0.5 1 0.66"), (250, -10, 160, 300, "0.6 0.85 1"), (120, -200, 190, 260, "1 0.8 0.6"), (430, -200, 190, 300, "1 0.8 0.6"),
                              (1640, -180, 190, 330, "1 0.55 0.4"), (1820, 40, 190, 330, "1 0.55 0.4"), (1640, 220, 190, 330, "1 0.55 0.4"), (1024, 780, 220, 520, "1 0.8 0.5"), (800, 680, 160, 260, "1 0.8 0.5"), (1250, 680, 160, 260, "1 0.8 0.5")):
            self.ents.append(("light", (x, y, G + z), dict(light=round(l * 1.7), _color=c)))
        for k in range(4):
            self.ents.append(("info_player_start", (980 + k % 2 * 90, -860 + k // 2 * 80, G + 26), dict(angle=90)))
        self.ents += [("qdc_way", (1024, -935, G + 26), dict(qdc_to=25, message="the Clints", height=46)), ("qdc_towerlift", (1024, 784, G + 26), {}), ("qdc_checkpoint", (1200, -540, G + 26), {})]
        for kind, x, y, w in ((ZOMBIE, 960, -560, 0), (ZOMBIE, 1090, -590, 0), (KNIGHT, 1020, -330, 0), (KNIGHT, 800, -160, 0), (KNIGHT, 1250, -160, 0), (OGRE, 1024, 120, 0), (MACER, 860, 400, 0), (KNIGHT, 1190, 400, 0),
                              (ENFORCER, 120, 60, 0), (ENFORCER, 400, 120, 0), (HUSK, 330, -200, 0), (HUSK, 160, -160, 0),
                              (ZOMBIE, 1705, -110, 0), (ZOMBIE, 1705, 70, 0), (ZOMBIE, 1880, 200, 0), (FIEND, 1840, -240, 0)):
            self.ents.append(("qdc_monster", (x, y, G + 26), dict(qdc_mon=kind, angle=270)))
        self.ents += [("qdc_chest", (60, -290, G), dict(ch_gold=60, ch_rarity=1, ch_potions=1, angle=90)), ("qdc_chest", (1890, 280, G), dict(ch_gold=60, ch_rarity=1, ch_potions=1, angle=270))]

    def low(self, x1, x2, y, gap):
        """A wall that runs east-west with a way through: low, so that it hides nobody, and shut above."""
        for a, b in ((x1, gap[0]), (gap[1], x2)):
            self.world += [box(a, y - 9, G, b, y + 9, G + 44, WALL2), box(a, y - 9, G + 52, b, y + 9, H, "clip")]
            self.detail.append(box(a, y - 13, G + 44, b, y + 13, G + 52, TRIM))
        for x in (gap[0] - 26, gap[1]):
            self.world.append(box(x, y - 14, G, x + 26, y + 14, G + 100, PILLAR, top=TRIM))

    def more_rooms(self):
        """South of the wings a cold store and a workshop, both also to be reached from the front
        door, and north of the pods the cells of whoever is next."""
        P, L = self.prop, []
        self.low(0, 528, -346, (210, 330)); self.low(1520, 1930, -346, (1660, 1800)); self.low(0, 528, 346, (190, 330))
        for x1, x2 in ((528, 560), (752, 784), (1264, 1296), (1488, 1520)):              # the two passages
            self.detail += [box(x1, -800 - 12, G, x2, -800, G + 110, PILLAR, top=TRIM)]
        # the cold store: two rows of slabs between half walls, and what hangs over them
        for y in (-820, -640, -480):
            for x in (90, 440):
                P("slab", x, y, G, 90)
        for x in (180, 330):
            self.world.append(box(x, -760, G, x + 18, -520, G + 40, WALL2, top=TRIM))
        for x, y in ((90, -730), (265, -640), (440, -560), (265, -450)):
            P("hung", x, y, G + 200, 270)
        P("shelf", 20, -560, G, 0); P("shelf", 20, -720, G, 0); P("bones", 500, -400, G); P("worklamp", 490, -760, G, 200); P("drums", 40, -900, G, 45)
        L += [(110, -800, 190, 330, "0.55 0.8 1"), (420, -640, 190, 330, "0.55 0.8 1"), (120, -480, 190, 330, "0.55 0.8 1"), (420, -440, 170, 240, "1 0.72 0.42")]
        # the workshop: an island of machines to go round, and a coil at each end of it
        self.world += [box(1650, -720, G, 1810, -560, G + 28, PILLAR, top=TRIM)]
        P("reactor", 1730, -640, G + 28)
        for y in (-820, -460):
            self.world.append(box(1700, y - 28, G, 1760, y + 28, G + 20, PILLAR, top=TRIM))
            self.ents += [("qdc_bigcoil", (1730, y, G + 20), dict(scale=1.2)), ("light", (1730, y, G + 150), dict(light=480, _color="0.5 0.75 1"))]
        for y in (-800, -700, -500):
            P("console" if y % 200 else "servers", 1908, y, G, 180)
        P("shelf", 1540, -620, G, 0); P("shelf", 1540, -500, G, 0); P("valve", 1540, -720, G, 0); P("drums", 1880, -910, G, 135); P("drums", 1570, -400, G, 0)
        L += [(1590, -700, 190, 330, "1 0.66 0.36"), (1870, -700, 190, 330, "1 0.66 0.36"), (1600, -440, 190, 300, "1 0.66 0.36"), (1860, -440, 190, 300, "1 0.66 0.36")]
        # the cells: three along the north wall, open at the front now
        for x in (170, 350):
            self.world.append(box(x - 6, 690, G, x + 6, 900, G + 90, WALL2, top=TRIM))
        for x1, x2 in ((0, 40), (130, 164), (176, 212), (312, 344), (356, 394), (488, 528)):
            self.detail += [box(x, 690, G, x + 5, 696, G + 90, "qdc_metal") for x in range(x1, x2, 14)] + [box(x1, 689, G + 84, x2, 697, G + 92, "qdc_metal")]
            self.world.append(box(x1, 688, G, x2, 698, G + 92, "clip"))
        for x in (85, 262, 440):
            P("bones", x + 40, 860, G)
        P("pod", 60, 470, G, 0); P("candles", 480, 420, G); P("slab", 262, 540, G, 90); P("hung", 440, 830, G + 200, 270)
        L += [(262, 520, 190, 340, "0.5 1 0.66"), (85, 800, 150, 250, "1 0.55 0.4"), (262, 800, 150, 250, "1 0.55 0.4"), (440, 800, 150, 250, "1 0.55 0.4")]
        for x, y, z, l, c in L + [(656, -870, 170, 260, "1 0.72 0.42"), (1392, -870, 170, 260, "1 0.72 0.42")]:
            self.ents.append(("light", (x, y, G + z), dict(light=round(l * 1.7), _color=c)))
        for kind, x, y in ((ZOMBIE, 265, -820), (ZOMBIE, 265, -560), (HUSK, 100, -400), (HUSK, 440, -720), (FIEND, 262, -700),
                           (ENFORCER, 1600, -560), (ENFORCER, 1860, -640), (KNIGHT, 1600, -840), (MACER, 1730, -380),
                           (ZOMBIE, 85, 800), (HELLKNIGHT, 262, 790), (ZOMBIE, 440, 790), (HUSK, 380, 560)):
            self.ents.append(("qdc_monster", (x, y, G + 26), dict(qdc_mon=kind, angle=270, **(dict(qdc_elite=1) if kind in (HELLKNIGHT, MACER) else {}))))
        self.ents += [("qdc_chest", (262, 868, G), dict(ch_gold=90, ch_rarity=2, ch_potions=1, angle=270)), ("qdc_chest", (1880, -400, G), dict(ch_gold=40, ch_rarity=1, ch_potions=1, angle=180))]

        self.far_wings()

    def far_wings(self):
        """Beyond the old outer walls: in the west the kennels, the library and the gallery of those
        who paid for it all, in the east the foundry and the store, and north of the slabs the nursery."""
        P, W, L = self.prop, self.world, []
        self.low(-760, -32, -346, (-460, -320)); self.low(-760, -32, 346, (-460, -320))
        self.low(1520, 1930, 346, (1660, 1800)); self.low(1962, 2690, -346, (2260, 2400))
        cold, warm, green, fire = "0.55 0.8 1", "1 0.72 0.42", "0.5 1 0.66", "1 0.58 0.32"
        # the kennels: two pens with their fronts broken open, and a yard between them
        for x1, x2 in ((-740, -540), (-250, -52)):
            for y in (-900, -420):
                W.append(box(x1, y, G, x2, y + 10, G + 40, WALL2, top=TRIM))
        for x, holes in ((-540, ((-760, -640),)), (-250, ((-880, -770), (-560, -460)))):
            y = -890
            for a, b in (*holes, (-420, -420)):
                if a > y:
                    self.detail += [box(x, q, G, x + 5, q + 5, G + 84, "qdc_metal") for q in range(y, a, 16)] + [box(x - 1, y, G + 78, x + 6, a, G + 86, "qdc_metal")]
                    W.append(box(x, y, G, x + 6, a, G + 86, "clip"))
                y = b
        P("bones", -680, -800, G); P("bones", -640, -560, G); P("bones", -140, -640, G); P("drums", -720, -380, G, 0); P("hung", -400, -760, G + 200, 270); P("hung", -390, -520, G + 200, 270)
        L += [(-640, -700, 180, 300, fire), (-150, -780, 180, 280, fire), (-395, -620, 200, 340, warm)]
        # the library: shelves back to back, a carpet between them
        self.detail.append(box(-440, -320, G, -340, 320, G + 1, "kep_carpet"))
        for x in (-640, -530, -250, -150):
            for y in (-220, 200):
                W.append(box(x - 14, y - 70, G, x + 14, y + 70, G + 56, WALL2, top=TRIM))
                P("shelf", x + 30, y - 30, G, 0); P("shelf", x + 30, y + 34, G, 0)
        for x in (-690, -100):
            P("candles", x, -10, G)
        P("console", -738, -60, G, 0); P("console", -738, 60, G, 0); P("worklamp", -590, 0, G, 90)
        L += [(-590, -160, 190, 320, warm), (-590, 170, 190, 320, warm), (-390, 0, 210, 360, warm), (-190, -170, 190, 320, warm), (-190, 180, 190, 320, warm)]
        # the gallery: who paid for it, on both sides, and a dais at the end
        for x in (-560, -220):
            for y in (460, 600, 740):
                W.append(box(x - 26, y - 26, G, x + 26, y + 26, G + 20, PILLAR, top=TRIM)); P("statue", x, y, G + 20, 0 if x < -390 else 180)
        self.detail.append(box(-440, 360, G, -340, 800, G + 1, "kep_carpet"))
        W.append(box(-520, 800, G, -260, 900, G + 14, PILLAR, top=FLOOR2))
        for x in (-660, -390, -120):
            P("banner", x, 896, G + 190, 270)
        P("candles", -490, 780, G); P("candles", -290, 780, G); P("shelf", -738, 520, G, 0); P("shelf", -738, 700, G, 0)
        L += [(-390, 480, 200, 330, cold), (-390, 720, 200, 360, warm), (-660, 600, 180, 280, cold), (-120, 740, 180, 280, cold)]
        # the foundry: two furnaces to go round, and pipes from one to the other
        for x in (2160, 2480):
            W.append(box(x - 80, -760, G, x + 80, -600, G + 36, PILLAR, top="qdc_metal")); P("reactor", x, -680, G + 36)
            L.append((x, -540, 150, 380, fire)); L.append((x, -830, 170, 330, fire))
        self.detail.append(box(2240, -690, G + 14, 2400, -670, G + 30, "qdc_metal")); W.append(box(2240, -690, G, 2400, -670, G + 30, "clip"))
        for y in (-840, -700, -480):
            P("valve", 2668, y, G, 180); P("drums", 1995, {-840: -920, -700: -400, -480: -460}[y], G, 45)
        # the store: crates and barrels, never in a straight line
        for x, y, w, d in ((2040, -240, 150, 40), (2280, -140, 40, 170), (2420, -260, 180, 40), (2060, 90, 160, 40), (2400, 60, 40, 150), (2530, -60, 130, 40)):
            W.append(box(x, y, G, x + w, y + d, G + 40, WALL2, top=TRIM))
        for x, y in ((2010, -300), (2660, -290), (2310, 212), (2650, 60), (2350, -120), (2010, 200)):
            P("drums", x, y, G, x % 90)
        P("servers", 2520, 214, G, 270); P("servers", 2590, 214, G, 270); P("bones", 2160, -60, G); P("worklamp", 2360, -290, G, 60)
        L += [(2110, -100, 190, 320, warm), (2350, 130, 190, 320, warm), (2560, -180, 190, 320, warm), (2580, 130, 180, 280, cold)]
        # the nursery: the small ones, still asleep
        for y in (480, 620, 760):
            P("pod", 1570, y, G, 0); P("pod", 1880, y, G, 180)
        P("console", 1725, 870, G, 270); P("servers", 1630, 870, G, 270); P("servers", 1820, 870, G, 270); P("candles", 1560, 400, G)
        L += [(1725, 460, 190, 320, green), (1725, 700, 190, 360, green)]
        for x, y, z, l, c in L:
            self.ents.append(("light", (x, y, G + z), dict(light=round(l * 1.7), _color=c)))
        for kind, x, y in ((FIEND, -640, -480), (FIEND, -150, -500), (HUSK, -400, -650), (ZOMBIE, -400, -430),
                           (KNIGHT, -390, -200), (ENFORCER, -390, 200), (ENFORCER, -70, 60), (HELLKNIGHT, -700, 120),
                           (KNIGHT, -390, 460), (BULWARK, -390, 760), (KNIGHT, -120, 460),
                           (OGRE, 2330, -780), (OGRE, 2330, -540), (HUSK, 2020, -600), (MACER, 2600, -420),
                           (ENFORCER, 2100, -150), (ENFORCER, 2560, 120), (ZOMBIE, 2350, -220), (KNIGHT, 2200, 180),
                           (HUSK, 1725, 480), (HUSK, 1660, 620), (HUSK, 1790, 620)):
            self.ents.append(("qdc_monster", (x, y, G + 26), dict(qdc_mon=kind, angle=270, **(dict(qdc_elite=1) if kind == BULWARK else {}))))
        self.ents += [("qdc_chest", (-390, 876, G + 14), dict(ch_gold=110, ch_rarity=2, ch_potions=1, angle=270)), ("qdc_chest", (2650, 180, G), dict(ch_gold=80, ch_rarity=1, ch_potions=1, angle=180)), ("qdc_chest", (-700, -850, G), dict(ch_gold=60, ch_rarity=1, ch_potions=1, angle=0)),
                      ("qdc_checkpoint", (-390, -290, G + 26), {}), ("qdc_checkpoint", (2100, -300, G + 26), {})]

    LOW = 64

    def holed(self, run, y1, y2, low):
        """A bit of wall; the ones between the hall and the wings have two ways through."""
        x1, x2 = run
        if not low:
            return [box(x1, y1, G, x2, y2, H, WALL)]
        out, y, L = [], y1, self.LOW
        doors = {528: ((-230, -90), (90, 230)), 1488: ((-230, -90), (90, 230)), -32: ((-690, -590), (-60, 60), (570, 670)), 1930: ((-660, -545), (-60, 60))}
        holes = [h for h in doors.get(x1, ()) if h[0] >= y1 and h[1] <= y2] if x2 - x1 == 32 else []

        def bit(a, b):
            out.append(box(x1, a, G, x2, b, G + L, WALL, top=FLOOR2 if x2 - x1 > 40 else TRIM))
            out.append(box(x1, a, G + L, x2, b, H, "clip"))
            self.unseen.append(box(x1, a, G + L + 1, x2, b, H, "skip"))       # nobody sees or shoots over it
        for a, b in holes:
            bit(y, a)
            self.detail += [box(x1 - 6, q, G, x2 + 6, q + 12, G + 110, PILLAR, top=TRIM) for q in (a, b - 12)]
            y = b
        bit(y, y2)
        return out

    def platform(self, cx, z):
        """What rides. Drawn twice, down there and in the shaft, and the same to an inch."""
        D = self.detail
        x1, y1, x2, y2 = cx - 320, 560, cx + 320, 1008
        for a, b, c, d in ((x1, y1, x2, y1 + 16), (x1, y2 - 16, x2, y2), (x1, y1 + 16, x1 + 16, y2 - 16), (x2 - 16, y1 + 16, x2, y2 - 16)):
            D.append(box(a, b, z, c, d, z + 3, TRIM))
        for q in (-1, 1):
            D.append(box(cx + q * 150 - 6, y1 + 16, z, cx + q * 150 + 6, y2 - 16, z + 1, "qdc_metal"))
        D.append(box(cx - 60, 724, z, cx + 60, 844, z + 1, "qdc_metal")); D.append(box(cx - 48, 736, z, cx + 48, 832, z + 2, FLOOR2))

    # --- the lift ---------------------------------------------------------------------
    def shaft(self):
        """The chamber it rides in. LX is its middle, and its floor is at 0."""
        W, black = self.world, "qdc_black"
        x1, y1, z1, x2, y2, z2 = 2000, 300, -900, 3040, 1200, 900
        for o in ((x1, y1, z1 - 16, x2, y2, z1), (x1, y1, z2, x2, y2, z2 + 16), (x1 - 16, y1, z1, x1, y2, z2), (x2, y1, z1, x2 + 16, y2, z2), (x1, y1 - 16, z1, x2, y1, z2), (x1, y2, z1, x2, y2 + 16, z2)):
            W.append(box(*o, black))
        x1, x2 = LX - 320, LX + 320
        W += [box(x1, 560, -20, x2, 1008, 0, WALL2, top=FLOOR), box(x1 + 60, 600, -60, x1 + 100, 968, -20, PILLAR), box(x2 - 100, 600, -60, x2 - 60, 968, -20, PILLAR), box(x1 + 20, 580, -36, x2 - 20, 610, -20, "qdc_metal")]
        self.platform(LX, 0)
        for o in ((x1 - 16, 544, 0, x1, 1024, 700), (x2, 544, 0, x2 + 16, 1024, 700), (x1, 544, 0, x2, 560, 700), (x1, 1008, 0, x2, 1024, 700)):
            W.append(box(*o, "clip"))
        for x in (x1, x2 - 14):                               # a rail in front, too low to hide anything
            W.append(box(x, 560, 0, x + 14, 574, 30, PILLAR))
        self.detail.append(box(x1 + 14, 564, 20, x2 - 14, 570, 26, "qdc_metal"))
        self.ents += [("light", (LX + x, y, z), dict(light=round(l * 2.1), _color=c)) for x, y, z, l, c in ((-180, 760, 190, 420, "1 0.78 0.5"), (180, 760, 190, 420, "1 0.78 0.5"), (0, 900, 60, 260, "1 0.7 0.42"), (0, 640, 240, 300, "0.8 0.85 1"), (0, 480, 60, 200, "1 0.7 0.42"))]
        for k in range(4):
            self.ents.append(("qdc_spot", (LX - 45 + k % 2 * 90, 740 + k // 2 * 80, 26), dict(targetname="ride", angle=90)))

    def ring(self, north=(), sides=False, glass=True):
        """256 of the shaft: the wall to the north, and one to each side. north: where the
        doors in it are (from the middle, half as wide). No wall to the south: nobody would see
        it but from behind. Made at the height of the platform, and drawn wherever it is wanted."""
        b, black, z = [], "qdc_black", 256
        n1, n2, w, e = 1012, 1048, LX - 324, LX + 324

        def wall(lay, a, c, holes):
            """lay(along1, along2, in1, in2, z1, z2, tex): in = how deep behind the face of it."""
            at = a
            for q, half in holes:
                b.append(lay(at, q - half, 0, 36, 0, z, WALL)); b.append(lay(q - half, q + half, 0, 36, DOOR, z, WALL)); b.append(lay(q - half, q + half, 28, 36, 0, DOOR, black))
                for s in (-1, 1):
                    b.append(lay(min(q + s * half, q + s * (half + 14)), max(q + s * half, q + s * (half + 14)), -4, 0, 0, DOOR, PILLAR))
                b.append(lay(q - half - 14, q + half + 14, -4, 0, DOOR, DOOR + 16, TRIM))
                at = q + half
            b.append(lay(at, c, 0, 36, 0, z, WALL))
            b.append(lay(a, c, -4, 0, z - 20, z - 8, TRIM))
        wall(lambda a, c, i1, i2, z1, z2, t: box(a, n1 + i1, z1, c, n1 + i2, z2, t), w - 36, e + 36, [(LX + q, h) for q, h in north])
        for s in (-1, 1):
            f = w if s < 0 else e
            wall(lambda a, c, i1, i2, z1, z2, t: box(min(f + s * i1, f + s * i2), a, z1, max(f + s * i1, f + s * i2), c, z2, t), 470, n1, [(784, 60)] if sides else [])
            for y in ((560, 940) if sides else (560, 750, 940)):
                b.append(box(min(f, f - s * 4), y - 12, 0, max(f, f - s * 4), y + 12, z - 20, PILLAR))
        if glass:
            for q in (-230, -75, 75, 230) if not north else ((0,) if len(north) > 1 else (-230, 230)):
                b += [box(LX + q - 24, n1 - 3, 70, LX + q + 24, n1, 180, "kep_glass"), box(LX + q - 32, n1 - 6, 58, LX + q + 32, n1, 70, TRIM)]
        return b

    def rings(self):
        """In this order: the client asks for them by number (*1 and on)."""
        N = ((-170, 62), (170, 62))
        leaf = lambda q, h: box(LX + q - h, 1018, 0, LX + q + h, 1026, DOOR, "kep_door", scale=DOOR / 128)
        for b in (self.ring(), self.ring(N), self.ring(sides=True), self.ring(N, True), self.ring(((0, 90),)),
                  [leaf(*n) for n in N], [box(LX + s * 334 - 4, 724, 0, LX + s * 334 + 4, 844, DOOR, "kep_door", scale=DOOR / 128) for s in (-1, 1)], [leaf(0, 90)]):
            self.models.append((dict(classname="qdc_ring", _minlight=46), b))

    def shell(self):
        a, b, c, d = WEST, -1000, EAST, 3040
        for o in ((a, b, SKY, c, d, SKY + 16), (a, b, BASE - 16, c, d, BASE), (a - 16, b, BASE, a, d, SKY), (c, b, BASE, c + 16, d, SKY), (a, b - 16, BASE, c, b, SKY), (a, d, BASE, c, d + 16, SKY)):
            self.world.append(box(*o, "skyqdc"))
        self.world.append(box(a, b, BASE, c, d, BASE + 4, "far_rock2"))
        k = R - DEEP
        self.world.append(box(CX - k, CY - k, BASE, CX + k, CY + k, TOP, WALL, top=FLOOR2))

    def build(self):
        see()
        self.rings()
        self.shaft()
        self.ground()
        self.shell()
        self.start()
        for i, plan in enumerate(PLAN):
            self.side(i, plan)
        self.summit()

    def write(self, path):
        out = ["// Doctor Crake's tower. Generated by tools/tower.py", "{", '"classname" "worldspawn"', '"wad" "qdc.wad"', '"message" "Crake Tower"', f'"qdc_zone" "{NUMBER}"',
               '"_minlight" "34"', '"_sunlight" "190"', '"_sun_mangle" "-60 -52 0"', '"_sunlight_color" "0.6 0.72 1"', '"_sunlight2" "190"', '"_sunlight2_color" "0.46 0.54 0.8"']
        for faces in self.world:
            out += ["{", *faces, "}"]
        out += ["}", "{", '"classname" "func_detail"']
        for faces in self.detail:
            out += ["{", *faces, "}"]
        out.append("}")
        for keys, brushes in self.models:
            out += ["{", *(f'"{k}" "{v}"' for k, v in keys.items())]
            for faces in brushes:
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
