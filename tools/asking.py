"""qdc_ask.map: the place on the other side of the three stands, and the stands themselves.

A round floor with nothing round it. Three great stones with a letter each, and
at the north end room for something to stand up in (src/ssqc/wcc.qc).
"""
import math

from ash import CROWN, March
from qmap import ALT, FLOOR, SOLID, box, prism
from town import GROUND

WOODS, ASK = 8, 21
VOID = dict(CROWN, floor="voi_floor", floor2="voi_floor2", metal="voi_floor2", side="voi_wall", wall="voi_wall", wall2="voi_wall2", trim="voi_trim", pillar="voi_pillar", cracked="voi_wall2",
            bank=(70, 96, 58, 120, 84, 104), bank_top="voi_floor2", raised="voi_floor2", ambient=205, ambient_color="0.62 0.56 0.86", minlight=26,
            tiles={**GROUND, "y": "voi_floor2", "x": "voi_floor2", "k": "mar_plank", "g": "voi_floor", "q": "voi_floor2", "f": "voi_floor"},
            hazard="*lava_void", hazard_light=230, hazard_color="0.62 0.3 1",
            world=dict(_sunlight=215, _sun_mangle="-100 -42 0", _sunlight_color="0.86 0.76 1", _sunlight2=190, _sunlight2_color="0.5 0.46 0.72"))
RIM = 15.2


class Nowhere(March):
    SWAP = {**March.SWAP, "ash_floor": "voi_floor2", "ash_road": "voi_floor2", "rim_rock": "voi_wall", "ash_grass": "voi_floor", "vil_dirt": "voi_floor2", "fel_rock": "voi_wall", "fel_bank": "voi_wall", "wod_rock": "voi_wall", "wod_bank": "voi_floor2"}


def slab(m, x, y, h, wide=62, deep=26):
    """One of the great stones: broad, and leaning on nothing."""
    px, py, _ = m.pos(x, y)
    r = m.rng
    at = lambda k, z: [(round(px + a * wide * k + r.uniform(-3, 3)), round(py + b * deep * k)) for a, b in ((-1, -1), (1, -1), (1.06, .2), (.8, 1), (-.8, 1), (-1.06, .2))]
    m.world.append(prism(at(1, 0), 0, h, "voi_wall2", scale=.6))
    m.world.append(prism(at(1.22, 0), 0, 12, "voi_trim"))
    m.detail.append(prism(at(.8, 0), h, h + 18, "voi_pillar", scale=.6))
    m.use(int(x) - 1, int(y) - 1, 3, 3)


def ask():
    m = Nowhere("qdc_ask", ASK, "The Asking", 52, 58, VOID, 211)
    cx, cy = 26, 31
    m.cut_disc(FLOOR, cx, cy, RIM, .25)
    m.trail((26, 6), (26, 17), r=3.2, sway=.4, rough=.2)
    m.cut_disc("y", cx, cy, 11.6, .1, (FLOOR,)); m.cut_disc(FLOOR, cx, cy, 10.6, .1, ("y",)); m.cut_disc("y", cx, cy, 4.6, .1, (FLOOR,)); m.cut_disc(FLOOR, cx, cy, 3.6, .1, ("y",))
    m.set_start(25, 7)
    m.exit = (26, 5)
    m.fill_pockets()
    m.arrive(25, 8, WOODS, 90)
    m.way(26, 4.6, WOODS, "the trees", 60)
    for k, (x, y) in enumerate(((17.4, 30), (26, 23.4), (34.6, 30))):
        slab(m, x, y, 176)
        px, py, _ = m.pos(x, y)
        m.ents.append(("qdc_askstone", (px, py - 34, 96), dict(count=k)))
        m.light_at(x, y - 1.4, 90, 330, "1 0.66 0.36", 1)
    # what stands round the edge: a good many others, with nothing on them any more
    r = m.rng
    for i in range(26):
        a = i * math.tau / 26 + .1
        if math.sin(a) < -.95 or math.sin(a) > .86:
            continue
        x, y = cx + (RIM - .8) * math.cos(a), cy + (RIM - .8) * math.sin(a)
        px, py, _ = m.pos(x, y)
        ring = lambda k, q0: [(round(px + k * math.cos(a + q)), round(py + k * math.sin(a + q))) for q in (q0, 1.57, 3.14 - q0, 3.14 + q0, 4.71, 6.28 - q0)]
        m.world.append(prism(ring(r.uniform(24, 36), .5), 0, r.choice((40, 70, 96, 130, 150, 60)), "voi_wall2" if i % 2 else "voi_pillar", scale=.7))
    for i in range(9):
        a = 3.3 + i * .72
        x, y = cx + r.uniform(5, 13) * math.cos(a), cy + r.uniform(5, 13) * math.sin(a)
        if m.free(int(round(x)), int(round(y)), 1, 1):
            m.scenery(r.choice(("bones", "skulls", "fallen", "pilgrim", "kneeler")), x, y, r.uniform(.9, 1.3), None, 0)
    for x, y in ((23.6, 13), (28.4, 13), (22.8, 17.6), (29.2, 17.6)):
        m.scenery("candles", x, y, 1.3, None, 10)
        m.light_at(x, y, 60, 240, "1 0.66 0.3", 1)
    m.light_at(cx, cy + 10, 260, 620, "0.72 0.56 1", 12)
    m.light_at(cx, cy, 240, 560, "0.86 0.74 1")
    m.checkpoint(28, 10)
    for x, y in ((23, 9.6),):
        m.ent("qdc_chest", x, y, 0, angle=270, ch_potions=3, ch_rockets=8, ch_nails=80)
        m.use(int(x), int(y))
    m.ent("qdc_answerlair", cx, cy, 26, height=int(RIM * 64) - 30)
    m.finish()
    return m


# --- in the Tithewood (tools/wood.py) -------------------------------------------------------------
AT = (90.4, 13.4)


def stands(m):
    """Somewhere to put them. Nobody says where, there is no board, and the way in looks like the end of the road."""
    m.trail((92.4, 31), (94, 27), (90.4, 23), (92.6, 19), (90.6, 16), r=.8, sway=.5, rough=.2)
    m.cut_disc(FLOOR, *AT, 4.3, .5)
    m.cut_disc("x", *AT, 3, .5, (FLOOR, ALT, "y"))


def stand_things(m):
    x, y = AT
    for k, (dx, dy) in enumerate(((-2.1, .3), (0, 2.1), (2.1, .3))):
        px, py, _ = m.pos(x + dx, y + dy)
        m.ents.append(("qdc_stand", (px, py, m.height(int(round(x + dx)), int(round(y + dy)))), dict(count=k)))
        m.light_at(x + dx, y + dy - .8, 70, 210, "0.62 0.7 1", 1)
        m.use(int(round(x + dx)), int(round(y + dy)))
    m.ent("qdc_askspot", x, y - .4, 2)
    m.light_at(x, y, 130, 260, "0.5 0.62 0.9")
    for i in range(-3, 4):
        for j in range(-3, 4):
            if math.hypot(i, j) < 3.6:
                m.use(int(round(x)) + i, int(round(y)) + j)
    m.arrive(90, 17, ASK, 270)
