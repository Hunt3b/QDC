"""The Goose & Gallows: down an alley in the south-east corner of Hallowmere, against
the town wall. From outside it is a house like the others. The roof, and what the wall
towards the camera has above the height of a table, are a brush model of their own
(qdc_tavernroof): each player's game opens it while their hero is inside
(Roof_Predraw in src/csqc/ents.qc). Who is in it is src/ssqc/tavern.qc, which has
the same corners in it (TAVERN_* in src/shared/qdc_shared.qh): change them together.
"""
from qmap import box, octagon, prism, roof

X1, Y1, X2, Y2 = 640, -1088, 1216, -576          # the outside of its walls
DOOR = (-900, -826)                              # in the west wall, on the alley


def tavern(m):
    D, S = m.detail, 12
    a, b, c, d = X1 + 4, Y1 + 2, X2 - 2, Y2 - 2
    m.rect("k", 60, 33, 9, 8)
    m.use(59, 33, 10, 9)

    def light(x, y, z, k, colour="1 0.62 0.28", style=1):
        m.ents.append(("light", (x, y, z), dict(light=k, _color=colour, style=style)))

    def thing(what, x, y, z=2, size=1.0, angle=0):
        m.ents.append(("qdc_scenery", (x, y, z), dict(netname=what, height=size, angle=angle)))

    def wall(x1, y1, x2, y2, h, tex="vil_timber"):
        D.append(box(x1 - 2, y1 - 2, 0, x2 + 2, y2 + 2, 12, "vil_castle"))
        D.append(box(x1, y1, 12, x2, y2, h, tex, scale=.625))
        D.append(box(x1 - 2, y1 - 2, h, x2 + 2, y2 + 2, h + 6, "vil_beam"))

    D.append(box(a + S, b + S, 0, c - S, d - S, 2, "mar_plank"))
    # The walls. The one towards the camera is only low here: the rest of it goes with the roof
    wall(a, b, a + S, DOOR[0], 92)
    wall(a, DOOR[1], a + S, d, 92)
    wall(a + S, d - S, c, d, 92)
    wall(c - S, b, c, d - S, 92)
    wall(a + S, b, c - S, b + S, 40)
    D.append(box(a - 2, DOOR[0], 78, a + S + 2, DOOR[1], 98, "vil_beam"))
    top, rise = 98, 118
    mid = (b + d) / 2
    thatch = roof(a - 6, b - 14, c + 6, d + 14, top, rise, "vil_thatch", "vil_timber")
    thatch[0] = thatch[0].replace("vil_thatch", "vil_beam")                # what there is to see of it from inside
    m.brush_ents.append(("qdc_tavernroof", {}, [thatch,
        box(a + .5, b + .5, 46, c - .5, b + S - .5, top, "vil_timber", scale=.625),
        box(c - S - 40, -902, 146, c - S, -808, top + rise + 24, "vil_castle")]))
    # What holds the roof
    for x in (a + S + 7, 834, 1036, c - S - 7):
        for y in (b + S + 7, d - S - 7):
            D.append(box(x - 6, y - 6, 2, x + 6, y + 6, 98, "vil_beam"))
        if x in (834, 1036):                             # the ends of the tie beams: short, so the floor can be seen from above
            D.extend([box(x - 5, b + S, 88, x + 5, b + S + 40, 98, "vil_beam"), box(x - 5, d - S - 44, 88, x + 5, d - S, 98, "vil_beam")])
    D.append(box(a + S, d - S - 13, 88, c - S, d - S - 1, 98, "vil_beam"))
    # Seen from the lane and from the alley: lit windows, a sign on an arm, and a gallows' worth of rope
    for x in (760, 900, 1040, 1140):
        D.append(box(x - 13, d, 38, x + 13, d + 3, 64, "vil_window", scale=.81, ofs=(16, 0)))
        light(x, d + 28, 48, 130, "1 0.7 0.3")
    D.append(box(a - 3, -770, 38, a, -744, 64, "vil_window", scale=.81, ofs=(16, 0)))
    D.append(box(a - 54, d - 9, 100, a + 6, d - 5, 105, "vil_beam"))
    D.append(box(a - 50, d - 8, 68, a - 12, d - 6, 96, "vil_banner", scale=.45))
    light(a - 24, -806, 74, 210, "1 0.4 0.22")
    m.lamp((a + 24 + 3200) / 64 - .5, (d + 34 + 3200) / 64 - .5, light=220)
    m.board(62.4, 41.2, "THE GOOSE & GALLOWS\\nDown the alley. No blades. No beasts. No Alatreon.")
    # The bar, and what is behind it
    D.extend([box(800, -678, 2, 1060, -652, 40, "crate_b", scale=.6), box(794, -684, 40, 1066, -648, 45, "vil_beam")])
    for z in (48, 72):
        D.append(box(806, d - S - 16, z, 1022, d - S, z + 3, "vil_beam"))
        for i in range(15):
            x, h = 814 + i * 14 + (i * 7 % 5), 7 + (i * 5 + z) % 8
            D.append(box(x, d - S - 12, z + 3, x + 6, d - S - 6, z + 3 + h, ("vil_glass", "qdc_urn", "crate_c", "vil_glass", "vil_moss")[(i + z) % 5], scale=.3))
    for x, y in ((694, -616), (732, -612), (770, -616)):
        D.extend([prism(octagon(x, y, 15), 2, 38, "crate_b", scale=.4), prism(octagon(x, y, 16.5), 8, 11, "qdc_metal"), prism(octagon(x, y, 16.5), 29, 32, "qdc_metal")])
    for x in (826, 872, 990, 1036):                      # mugs, not all of them empty
        D.append(box(x - 4, -668, 45, x + 4, -660, 54, "qdc_metal", scale=.3))
    thing("candles", 905, -665, 45, .4)
    light(905, -690, 74, 230)
    light(930, -616, 66, 190)
    for x in (840, 900, 966, 1024):
        stool(D, x, -706)
    # The fire
    D.extend([box(c - S - 50, -906, 2, c - S, -884, 78, "vil_castle"), box(c - S - 50, -826, 2, c - S, -804, 78, "vil_castle"), box(c - S - 54, -910, 78, c - S, -800, 90, "vil_beam"),
              box(c - S - 40, -902, 90, c - S, -808, 146, "vil_castle"), box(c - S - 6, -884, 2, c - S, -826, 78, "qdc_black"), box(c - S - 62, -902, 2, c - S - 6, -808, 6, "vil_castle", scale=.6),
              box(c - S - 34, -874, 6, c - S - 14, -836, 13, "vil_beam")])
    m.ents.append(("qdc_bigflame", (c - S - 24, -855, 18), {}))
    m.ents.append(("qdc_smoke", (c - S - 20, -855, 246), {}))
    light(c - S - 120, -858, 70, 230, "1 0.5 0.2")
    # Somewhere to be sung at from
    D.append(box(1092, -706, 2, c - S, d - S, 12, "crate_a", top="mar_plank"))
    thing("candles", 1184, -606, 12, .6)
    light(1140, -672, 70, 210, "1 0.7 0.35")
    # Dice
    D.extend([prism(octagon(760, -950, 36), 30, 35, "vil_beam"), prism(octagon(760, -950, 9), 2, 30, "vil_beam")])
    for x, y, k in ((748, -960, 5), (766, -952, 5)):
        D.append(box(x, y, 35, x + k, y + k, 35 + k, "bar_wall", scale=.2))
    thing("candles", 776, -934, 35, .35)
    light(764, -962, 72, 230)
    stool(D, 708, -966), stool(D, 812, -972)
    # A long table, and what they had for supper
    D.extend([box(876, -1010, 28, 996, -978, 33, "vil_beam"), box(884, -1004, 2, 892, -984, 28, "vil_beam"), box(980, -1004, 2, 988, -984, 28, "vil_beam"),
              box(880, -1040, 14, 992, -1028, 18, "vil_beam"), box(884, -1038, 2, 890, -1030, 14, "vil_beam"), box(982, -1038, 2, 988, -1030, 14, "vil_beam")])
    for x, y in ((890, -1000), (916, -990), (948, -1002), (978, -992)):
        D.append(box(x - 4, y - 4, 33, x + 4, y + 4, 41, "qdc_metal", scale=.3))
    thing("candles", 934, -994, 33, .35)
    light(934, -1020, 70, 200)
    # Her corner
    D.extend([box(1052, b + S, 2, c - S, -926, 3, "kep_carpet", scale=.6), box(1086, -1018, 2, 1154, -986, 30, "vil_banner", scale=.5), box(1082, -1022, 30, 1158, -982, 34, "vil_beam")])
    D.append(box(c - S - 3, -1050, 20, c - S, -940, 88, "vil_banner", scale=.7))
    D.append(box(1136, -1008, 34, 1150, -994, 37, "crate_c", scale=.3))        # the book everybody is in
    thing("candles", 1100, -1002, 34, .4)
    light(1112, -1030, 70, 270, "1 0.34 0.26")
    # A wall with somebody's face on it, eleven times
    for i in range(11):
        y = -780 + (i % 6) * 26 + (i * 5 % 7)
        z = 26 + (i // 6) * 26 + (i * 3 % 5)
        D.append(box(a + S, y, z, a + S + 1, y + 16, z + 21, "bar_wall", scale=.35))
    light(700, -716, 60, 150)
    light(700, -1020, 66, 90, "0.7 0.8 0.6", 0)             # and a corner with nobody in it


def stool(D, x, y):
    D.extend([prism(octagon(x, y, 10), 16, 20, "vil_beam"), box(x - 3, y - 3, 2, x + 3, y + 3, 16, "vil_beam")])
