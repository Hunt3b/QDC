#!/usr/bin/env python3
"""The floor plans of the levels and the caves, and what belongs in each place.

    python3 tools/plans.py        check every plan and write them for the game

Each level has a few plans drawn by hand. The game picks one, sometimes turned
round like in a mirror, and fills it with monsters, traps and treasure of its
own choosing, so you know what sort of place you are in but never what is there.

HOW TO READ A PLAN. North is up. A room is two characters: the place (a letter
from PLACES below, c is a corridor) and what it is for:
    S start     E the way out    G sealed fight before the way out
    1 2 3       holds what opens lock 1, 2 or 3
    V treasure  ? secret         N a named enemy      . nothing special
    X (level 4) the last room before the boss, which is always on the top row
Between two rooms:
    - |   a doorway        = "   no wall at all      +   a door
    1 2 3 a locked door    %     a cracked wall
"""
import os
import sys
from collections import deque

PLANS = {
"qdc_e1": (6, """
A.=AV    v? QG+GE
|        %  2
c.    R.=R. c.-S2
|     "  "  |
W.=W.-R.=R.1O. v?
   |     |     %
M1-c.-cN-c.    K.
   |  |        |
C.=CV LS-c.-B.=BV
""", """
GE+QG2c.-O.-S2 v?
         |  "  %
MV-M.-c.1cN S.=S.
   "  |
v?%M.-c.-R.=R.-K.
      |  "  "  "
   AV-c.-R.=R. K.
      |        |
CV=C.-LS-c.-B.-B1
""", """
SV-S.-c.1c.-O.-O2
   |  |  |
W.=W. cN c.-K. v?
|     |     "  %
W1 v? R.=R. K.=B.
|  %  "  "     "
c.-c.-R.=R.    B.
   |  |        2
CV=C.-LS-AV GE+QG
"""),
"qdc_e2": (7, """
v?       QG+PE
%        |
Y2       c.    v?%L3
|        3        "
T.       K.       L.
"        "        |
T.-cN1K.=K.=K.2cN-L.
         |
C1=C.    cN    WV
   "     |     |
   C.-c.-GS-c.-A.-AV
""", """
      v?
      %
v?%Y3 H.=H.3QG+PE
   "  "  "
   Y.-H.=H.-cN-L.-LV
         2
F2-F.-c.-cN-T.=TV
         1
AV-A. W.=W.    C.%v?
   |  "  "     "
GS-c.-W.=W.-c.-C1
""", """
T3-T.       Y.-YV v?
   "        |     %
   T.-c.-H.=H.-cN2L.
      3           "
      QG+PE       LV
                  |
         F2=F.-cN-c.
                  1
AV=A1 v?          W.
   |  %           "
GS-c.-K.=K.-c.-W.-W.
"""),
"qdc_e3": (7, """
      GE+QG
         3
   v?    N.    HV
   %     "     |
W2=W.-N.=N.=N.2Y.=Y3
         1
v?%K.    X.
   "     "
   KN    X.    c.%v?
   |     "     |
LV-L.-c.-MS-c.-B.-B1
""", """
      GE+QG
         3
v?       N.=N.-OV
%        "  "
Y3=Y.-c.-X.=X.=X.
               2
H2=H.-cN-c.-B.=B.
         1  %
WV       L. v? KN
"        "     |
W1=W.-c.-L.=L.-c.-MS
""", """
         QG+GE
         3
   v?%L. N. Y.%v?
      "  "  "
HV    LN X. YN    OV
"     "  "  "     "
H2=K.-L.1X.2Y.-O.=O3
         "
WV       X.       v?
"        |        %
W1=W.-c.-MS-c.-B.-BV
"""),
"qdc_e4": (6, """
v?%RV ZX3c. O3
   |     |  "
U2-UN-c. c.-O.-OV
      1  2
v?    E.=E.    HV
%     "  "     "
H.-c.-E.=E.-c.-H.
   |  |
   CV cN    P1
   "  |     "
   C.-TS-c.-P.
""", """
v?       ZX
%        3
R3-RN    O.=O.-OV
   |     "
v?%L.=L.-cN    U.
         2     "
A1    HV-H.-c.-U2
"        1
AV    E.=E.    P.
|     "  "     |
TS-c.-E.=E.-c.-P.
""", """
v?    ZX
%     3
R3=R.-c.-cN-C.-CV
            2
U2=U.-c.-O.=O.%v?
   1
LV-E.=E.=E.
      |
HV    cN    A.=AV
"     |     |
H.=H1-c.-P.-P.-TS
"""),
# the caves under the Tithewood
"qdc_c1": (5, """
D.-c.-D2    v?
|     |     %
K.=K. cN-S.=S.
|     |
c.    M.-c.1RV
|     |
LS-c.-D1 QG+TE
      |  2
W.=W.-c.-c.
""", """
QG+TE v?%K.=K.
2           |
c.-M.-cN-c.-D1
|     |
W.=W. c.-S.=S.
|     |     1
D2    LS-c. RV
"""),
"qdc_c2": (5, """
A.=A. TE+QG v?
|  |     2  %
Y1 c.-P.=P.-c.
   |     |  |
RV1c.-cN-c. O2
      |
H.=H.-LS-c.-B.
""", """
v?%H.-c.-A.=A.
      |     |
RV1c.-cN-B1 Y2
   |  |
O.=O. P.=P. TE
|     |     +
c.-LS c.-c.2QG
"""),
"qdc_c3": (5, """
F.=F.-c.-F1 TE
|     |     +
c. v?%C.    QG
|     |     2
K.=K. cN-c.-c.
   |  |  |
RV1c.-LS M.=M2
""", """
QG+TE K.=K.-c.
2     |     |
c.-M.-c.-cN C1
|        |
F.=F. v? c.1RV
|     %  |
F2-c.-C.-LS
"""),
# and what was built on the high ground
"qdc_c4": (5, """
A.=A.-c.-B1 TE
|     |     +
W. v?%cN    QG
|     |     2
K.-c.-R.-M2-c.
   |  |
   LS c.1RV
""", """
v?%M.=M2 QG+TE
   |     2
A.-c.-cN-c. RV
|     |     1
A.    R.=R.-c.
|     |     |
B1-c.-c.-LS K.
"""),
"qdc_c5": (5, """
D.=D.-H.=H. TE
|     |     +
c. v?%cN    QG
|     |     2
K2-F.=F.-c.-c.
   |     |
LS-P.=P. B11RV
""", """
TE+QG v?%F.=F.
   2     |
P.-c.-cN-c.-K.
|  |     |  |
P. H.=H. D. K1
   |     |
B2-c.-LS-c.1RV
"""),
# the mountain
"qdc_c7": (5, """
v?%M.=M2 TE+QG
   |        2
c.-C.-cN-F.=F.
|     |  |
A.=A. c.-Q1 v?
|     |     %
LS-B.=B.-c.1RV
""", """
QG+TE A.=A.-c.
2     |     |
F.=F.-cN v? A1
|     |  %  |
M.-c.-C.=C2 c.
      |     |
RV1c.-B.-c.-LS
"""),
"qdc_c8": (5, """
v?%H. NX3c.-N3
   "        |
c.-H.-P.=P. D2
|     1     |
D.=D1 cN-S.=S.
|           2
LS-c.-H.-c. RV
""", """
   v?%c. NX
      |  3
P.=P. cN-S.=S.
|     2
N.=N3 H.=H. c.
|     |     |
D2-c.1H.-LS-D1
"""),
# the castle
"qdc_c10": (5, """
v?%C.=C2 SE+QG
   |        2
C.-c.-cN-T.=T.
|     |  |
C.=C. K.-c. v?
      |     %
LS-c.-H1-O.1RV
""", """
QG+SE T.=T2 v?
2     |     %
O.=O.-cN-c.-C.
|     |  |
K. C.=C. H.1RV
   |     |
c.-c.-LS-c.-K1
"""),
"qdc_c11": (5, """
QG+EE L.-LV v?
2     |     %
G.=G.-cN-B.=B.
   |     |
A1-c.-D.=D. K2
   |  |     |
RV1c. GS-c.-c.
""", """
A.-A1 v?%B.=B.
|        |
c.-D.=D.-cN-K.
|  |     |  |
G. c.-GS c. L2
"        1
G.2QG+EE RV
"""),
}

# letter: name, rooms it may use, packs, what stands in it.
#
# Packs are recipes (see Put_Pack in generate.qc). What stands in a room, and how:
#   north:X   an even row of them along the wall at the top
#   sides:X   the same down both side walls
#   flank:X   a pair at every way in
#   rows:X    rows of them facing the top wall, with an aisle up the middle
#   quad:X    four, round the middle       mid:X   one, in the middle
#   floor:X   drawn on the floor           hang:X  four, from the ceiling
#   ring:X    a circle of them             stack:X piled up in two of the corners
PLACES = {
"qdc_e1": {
"L": ("The Landing Bay", "commons hall", "gggG", "flank:worklamp stack:crate north:drums"),
"C": ("Cargo Hold", "barricades blocks highway gantry quarry", "ggggggEG;dddddddD;(GO)ggggg;ddddggggO*", "stack:crate stack:crate sides:drums flank:worklamp"),
"B": ("Barracks", "commons", "ggggggEG;gggggEE*;ggggggggG*;(GD)(GD)gggg", "rows:bunk flank:rack north:impaled"),
"K": ("Mess Hall", "commons", "zzzzzgggG;gggddddGD;ddddggggO*", "rows:mess stack:barrel north:fallen"),
"M": ("The Infirmary", "wards crypt nooks", "zzzzzgggG;zzzzzzzE*;ggggggEG", "sides:slab north:console flank:worklamp"),
"O": ("Control Room", "throne terrace altar", "gggggEE*;eeeddddE*;(EO)ddd", "north:console sides:servers flank:console"),
"R": ("The Reactor", "well span pool islands arenapit", "ggggggEG;eeeddddE*;gggggSS;(EO)ddd", "mid:reactor sides:valve north:servers"),
"W": ("Coolant Works", "trenches canal river flooded", "gggggSS;dddddddD;zzzzzgggG", "sides:valve north:drums flank:drums"),
"S": ("Specimen Lab", "cloister nooks perches keep", "zzzzzzzE*;(GO)ggggg;dddddddD;zzzzzgggG", "north:pod sides:pod mid:slab"),
"A": ("The Armoury", "wards crypt hall", "gggggEE*;(EO)ddd;ggggggggG*", "north:rack sides:rack stack:crate"),
"Q": ("Quarantine", "arena cloister", "ggggggEG;(EO)ddd;gggggEE*", "flank:worklamp quad:pod north:impaled"),
"G": ("The Slipgate", "throne nave", "", "flank:servers quad:worklamp sides:console"),
"v": ("Sealed Store", "hall wards", "", "stack:crate north:pile"),
},
"qdc_e2": {
"G": ("The Gatehouse", "arena hall colonnade", "kkk", "flank:statue north:banner"),
"K": ("The Great Hall", "commons nave span", "kkkkkkKK;kkkkkkH*;kkkkkddO;kkkkkkkkKK*;zzzzkkkkF", "rows:mess north:banner flank:candles"),
"C": ("Cell Block", "cells wards crypt", "zzzzzzzZZ*;zzzzzbbbb;kkkkkddO;(ZO)(ZO)kkk", "sides:stocks north:skin hang:gibbet"),
"T": ("The Question Chamber", "nooks keep wards", "kkkkkSSS;zzzzzzzZZ*;(ZO)(ZO)kkk;gggggkkkkO*", "mid:slab sides:stocks north:impaled hang:hung"),
"Y": ("The Crypt", "crypt -rrotunda cloister", "zzzzzzzZZ*;(SO)zzzzz;ssssssSS*;zzzzzbbbb", "rows:tomb flank:candles north:skulls"),
"H": ("The Drowned Chapel", "nave -rchapel altar causeway river", "ssssssSS*;kkkkkSSS;kkkkkkH*;zzzzkkkkF", "rows:pew north:banner flank:candles mid:font"),
"L": ("The Library", "commons blocks", "kkkkkSSS;ssssssSS*;kkkkkkKK", "north:shelf rows:shelf flank:candles"),
"W": ("The Cistern", "flooded canal islands river gorge", "zzzzzbbbb;(SO)zzzzz;zzzzzzzZZ*", "sides:skulls north:statue"),
"A": ("The Armoury", "wards hall commons", "kkkkkkKK;(KD)(KD)(KD)kkk;kkkkkkkkKK*", "north:rack sides:rack flank:banner stack:crate"),
"F": ("The Forge", "trenches spine catwalk", "kkkkkddO;(KD)(KD)(KD)kkk;gggggkkkkO*", "sides:rack stack:barrel north:drums"),
"Q": ("The Warden's Court", "throne arena", "kkkkkkkkKK*;kkkkkkH*;kkkkkddO", "flank:statue north:banner quad:candles"),
"P": ("The Descent", "well throne nave", "", "quad:candles flank:statue north:tomb"),
"v": ("Walled Up", "crypt hall", "", "north:skulls mid:tomb"),
},
"qdc_e3": {
"M": ("The Mouth", "arena hall", "bbb", "flank:tendrils north:wallface"),
"N": ("The Nave", "nave throne colonnade", "kkkkkkFF;(SF)zzzzz;kkkkkkkHH*;kkkkkkV", "rows:pew north:downcross flank:candles hang:hung mid:altar"),
"X": ("Avenue of Crosses", "wards colonnade hall", "kkkkkkFF;bbbbkkkkF*;(BF)(BF)kkkk;zzzzzzzVS", "sides:cross quad:downcross flank:impaled"),
"L": ("The Larder", "crypt wards cells", "zzzzzzzVS;(SF)zzzzz;zzzzssssO*", "hang:hung sides:skin north:pile stack:barrel"),
"K": ("The Skinning Rooms", "wards keep nooks", "(SF)zzzzz;kkkkkkFF;zzzzssssO*", "sides:slab north:skin hang:hung"),
"W": ("The Nursery", "-rlobes -rcave cloister nooks", "bbbbbbBB*;(BF)(BF)kkkk;fffSS", "sides:sac quad:sac north:tendrils"),
"B": ("The Font", "pool well span islands", "ssssssHH*;bbbbbbBB*;kkkkkkV", "mid:font sides:candles north:wallface"),
"Y": ("The Ossuary", "crypt -rrotunda catwalk", "zzzzzzzVS;ssssssHH*;kkkkkkkHH*", "north:pile sides:skulls flank:skulls quad:impaled"),
"H": ("The Heart", "cloister altar arenapit ziggurat", "bbbbkkkkF*;kkkkkkFF;(HF)kkkkk", "mid:heart quad:heart sides:tendrils"),
"O": ("The Choir", "perches terrace nave", "ssssssHH*;(SF)zzzzz;ssssssHH*", "north:wallface quad:xcross hang:crawler flank:candles"),
"Q": ("The Last Rite", "throne arena altar", "(HF)kkkkk;kkkkkkkHH*;kkkkkkFF", "sides:cross flank:downcross floor:sigil"),
"G": ("The Open Wound", "well throne", "", "quad:tendrils sides:heart north:wallface"),
"v": ("Something Sewn Shut", "-rcave hall", "", "north:sac sides:skin"),
},
"qdc_e4": {
"T": ("The Threshold", "arena hall", "ulu", "flank:lonedoor north:monolith"),
"E": ("Hall of Eyes", "well islands colonnade", "llllL;uuuuuLL*;ssssllLV;(LX)uuu", "sides:watcher quad:watcher north:watcher"),
"C": ("The Congregation", "nave throne", "kkkkkkOO*;uuuuuuuM*;kkkkkkkHV;hhhhkkkkH*", "rows:pilgrim north:monolith flank:candles floor:sigil"),
"O": ("The Orrery", "cloister arenapit pool ziggurat", "llllssL*;fffffF*;cccccTT;ssssllLV", "mid:orrery quad:obelisk sides:crystal"),
"U": ("The Unfinished Room", "causeway split highway catwalk", "uuuuuuTT;(MO)uuuu;tttuuuT*;bbbbbssssV*", "north:lonedoor sides:monolith flank:obelisk"),
"A": ("The Asylum", "commons wards", "uuuuuuuM*;mmmmM*;zzzzzuuuuX", "rows:bed hang:hung sides:hands flank:candles"),
"H": ("Garden of Hands", "-rcave -rlobes terrace", "cccccTT;tttuuuT*;(SF)(SF)uuuu;cccccccC*", "sides:hands quad:hands north:hands mid:idol"),
"L": ("The Library of Skin", "commons blocks", "uuuuLLL;mmmmM*;uuuuuuuM*;(HX)uuuu", "north:shelf rows:shelf sides:skin flank:hands"),
"R": ("The Room You Were Born In", "hall -rrotunda wards", "uuuuuuTT;zzzzzzzzUU*;(VO)bbbbb", "mid:bed ring:candles sides:lonedoor north:watcher"),
"P": ("Pilgrims' Way", "colonnade span river", "uuuuuuuM*;mmmmM*;kkkkkeeeeM*;hhhhkkkkH*", "sides:pilgrim north:idol flank:monolith"),
"Z": ("The Antechamber", "throne arena", "mmmmM*;(LX)uuu;hhhhkkkkH*", "sides:watcher flank:monolith floor:sigil"),
"v": ("Nowhere", "hall split", "", "north:lonedoor mid:hands"),
},
"qdc_c1": {
"L": ("Under the Stones", "hall nooks", "ppP", "flank:totem north:candles"),
"D": ("Grave Goods", "keep towers cells", "kkkkkkkK*;zzzzzzYY;kkkkppP", "north:totem sides:tomb flank:skulls"),
"K": ("The King's Larder", "crypt nave", "ppppppP*;(WK)kkkk;zzzzpppK*", "sides:block hang:hooks flank:candles north:hooks"),
"S": ("Shelves of the Dead", "crypt nooks maze", "zzzzzzzZ*;yyyyyY*;uuuuuPP", "sides:skulls quad:tomb north:pile"),
"M": ("The Mourners", "nave hall altar", "ppppppP*;kkkkkkH;aaaaaaA*", "rows:kneeler north:totem flank:candles"),
"R": ("What the King Kept", "throne altar well", "kkkkkH*;pppppPP*", "north:obelisk sides:tomb ring:candles"),
"W": ("Where the Roots Come In", "-rcave -rlobes cells span river", "aaaaaaaA*;uuuuuuPP;(WK)aaaa", "sides:wicker quad:bones north:totem"),
"Q": ("The King's Bell", "arena throne", "kkkkkppHH;zzzzzpPPK", "flank:totem sides:kneeler floor:sigil"),
"T": ("The King, Seated", "throne altar", "", "north:idol flank:totem sides:kneeler"),
"v": ("A Smaller Grave", "-rcave cells", "", "north:tomb sides:candles"),
},
"qdc_c2": {
"L": ("The Lychgate", "hall cloister", "ppP", "flank:totem north:candles"),
"A": ("The Congregation", "colonnade nave", "pppppPP;uuuuuuuU*;ppppppP*", "rows:kneeler flank:candles north:downcross"),
"Y": ("The Lady Chapel", "altar cloister", "yyyyyYY*;zzzzzzP*", "north:altar sides:kneeler flank:candles"),
"P": ("The Nave, Flooded", "flooded canal causeway river", "zzzzzzzZ*;cccccccC*;sssssYY", "sides:statue flank:fungus north:downcross"),
"O": ("The Font", "pool well islands", "ccccccCC;ppppppP*;uuuuuuS*", "mid:font sides:kneeler flank:totem"),
"H": ("The Refectory", "cloister colonnade", "ppppppP*;zzzzzzPP", "rows:feast flank:candles north:cauldron"),
"B": ("The Bell Rope", "well hall", "uuuuuuU*;yyyyyPP", "hang:hooks north:totem sides:fungus"),
"R": ("The Reliquary", "altar well", "pppppPP*;zzzzzzzV", "north:skin flank:candles floor:sigil"),
"Q": ("The Prior's Table", "nave cloister", "zzzzpppPPY;uuuuuuPSS", "rows:feast north:altar flank:totem"),
"T": ("Where the Stairs Go On Down", "altar hall", "", "north:idol flank:totem sides:kneeler"),
"v": ("The Priest's Hole", "-rcave hall", "", "north:shelf sides:candles"),
},
"qdc_c3": {
"L": ("The Drift", "hall barricades", "ppP", "stack:crate north:totem"),
"F": ("The Clamps", "quarry gantry trenches span river", "uuuuuuuU*;ddddppO;uuuuuuW", "sides:charred quad:deadfall north:roast"),
"K": ("The Kitchens", "barricades blocks", "ppppppP*;(WK)uuuu;aaaaappP*", "north:cauldron sides:block flank:roast hang:hooks"),
"C": ("The Chimney", "arenapit gorge ziggurat catwalk", "llllL*;ddddddOO;uuuuuuW*", "sides:charred flank:totem north:impaled"),
"M": ("The Smoulder", "arenapit terrace split", "llllL*;uuuuuuWW;ppppppW*", "quad:roast north:pile sides:deadfall"),
"R": ("Nine Pairs of Boots", "terrace blocks", "uuuuuuUU*;pppppPW", "north:hooks sides:block ring:bones"),
"Q": ("The Long Supper", "split terrace", "uuuuppPPU;aaaaaaWW", "rows:feast flank:totem north:cauldron"),
"T": ("Still Alight", "ziggurat hall", "", "north:charred flank:totem sides:kneeler"),
"v": ("Somebody's Hiding Place", "-rcave hall", "", "north:bones sides:drums"),
},
"qdc_c4": {
"L": ("The Airlock", "hall barricades", "ggG", "stack:crate flank:worklamp"),
"A": ("Accommodation", "cells nooks blocks", "mmmmM*;ggggggG;uuuuuuUM", "sides:pod north:console floor:sigil"),
"W": ("The Wind Room", "gantry catwalk span", "nnnnnN*;ddddddND", "north:valve sides:drums"),
"K": ("Stores", "blocks barricades", "ggggEE;mmmmmM*;(NM)ggg", "stack:crate sides:drums flank:worklamp"),
"R": ("Forty-One Coats", "colonnade hall", "uuuuuuuU*;mmmmmmM*", "sides:hung rows:block north:pile"),
"B": ("Interview Room", "maze cells", "nnnnnN;eeeeE*", "mid:perch flank:worklamp north:hooks"),
"M": ("The Listening Room", "terrace split", "mmmmmMM*;llllL*", "rows:console north:servers mid:dish"),
"Q": ("The Last Watch Bill", "split trenches", "mmmmmMMNN;ggggggEENN", "sides:drums flank:worklamp north:servers"),
"T": ("The Set, Still Warm", "terrace hall", "", "north:servers mid:dish flank:console"),
"v": ("Someone Was Living Here", "-rcave hall", "", "north:pod sides:drums"),
},
"qdc_c5": {
"L": ("The Boot Room", "hall colonnade", "nnN", "sides:block north:shelf"),
"P": ("The Portrait Gallery", "colonnade nave cloister", "kkkkkKN;ssssssS*;nnnnnN", "sides:statue north:skin flank:candles"),
"D": ("The Weighing Room", "keep throne altar well", "nnnnnnN*;zzzzzzNN", "mid:block sides:hooks hang:hooks north:cauldron"),
"H": ("The Long Mews", "nave hall span", "nnnnnnnN*;nnnnnNN", "rows:mewsbow north:perch flank:candles"),
"K": ("The Kitchen, For Them", "crypt cells", "kkkkkkK*;zzzzzzzZ*", "north:cauldron sides:hooks flank:block"),
"F": ("The Feather Room", "nooks maze", "ssssssS*;nnnnNN", "sides:shelf quad:pile mid:perch"),
"B": ("The Boy's Room", "nooks cells", "nnnnN*;aaaaaaA", "north:shelf mid:perch sides:candles"),
"R": ("His Cabinet", "altar throne", "nnnnnNN*;kkkkkH*", "north:shelf sides:statue ring:candles"),
"Q": ("The Hooding Room", "arena throne", "nnnnnnNNN;kkkkkkHNN", "quad:mewsbow flank:totem floor:sigil"),
"T": ("The Glove on the Table", "altar throne", "", "north:altar mid:perch sides:candles"),
"v": ("Where He Keeps the Eyes", "cells hall", "", "north:shelf mid:block sides:candles"),
},
"qdc_c7": {
"L": ("Out of the Wind", "hall commons", "iiJ", "flank:beacon stack:crate north:icespire"),
"B": ("The Breathing Room", "islands gorge pool river", "iiiiiiI*;iiiJJ;qqqqqJ", "sides:icespire hang:icicle mid:icebody"),
"A": ("Accommodation Block A", "blocks commons quarry span", "qqqqqqQ*;iiiiiQQ;(QJ)iiii", "rows:bunk north:fallen flank:worklamp stack:crate"),
"C": ("Camp Three", "commons hall blocks", "qqqqqQQ;qqqqqqqQ*;iiiiiiJ", "mid:campfire quad:worklamp sides:fallen north:console stack:crate"),
"M": ("The Mess Tent", "commons hall", "iiiiiiiI*;qqqqQQ;iiiiJJ", "rows:mess north:drums flank:worklamp hang:icicle"),
"F": ("Where the Floor Went", "causeway span gorge", "iiiiJJ*;qqqqqQJ;iiiiiiiR", "sides:icespire north:icebody hang:icicle flank:beacon"),
"Q": ("The Cook's Door", "quarry arenapit terrace", "iiiiiJJR;qqqqqQQRJ", "sides:antlers north:nest hang:icehung flank:icespire"),
"R": ("The Quartermaster's Cage", "blocks split terrace", "qqqqqQQ*;iiiiRR", "north:rack sides:drums stack:crate mid:icebody"),
"T": ("The Chimney Down", "cloister hall terrace", "", "north:icespire flank:antlers sides:icebody mid:beacon"),
"v": ("Somebody Dug This by Hand", "-rcave hall", "", "north:fallen sides:candles"),
},
"qdc_c8": {
"L": ("The Drop", "hall nooks", "iiJ", "sides:bones north:icebody hang:icicle"),
"H": ("The Hanging Room", "gorge river hall", "iiiiiJJ*;jjjjR;iiiiiiiR*", "hang:icehung sides:hooks north:pile"),
"N": ("The Nest", "arenapit pool perches river well", "iiiiiiiiI*;iiiiiJJ;iiiiiiR", "quad:nest north:nest sides:bones"),
"P": ("The Plaything Room", "maze ziggurat nooks", "qqqqqqQQ*;iiiiJJ;(QR)qqqq", "sides:fallen north:servers mid:icebody quad:drums"),
"D": ("Den", "nooks crypt cells", "jjjJJ*;iiiiRJ;iiiiiiiJ", "mid:nest sides:pile north:antlers"),
"S": ("The Shrine of Antlers", "altar throne ziggurat", "iiiiiRR*;jjjjJR;qqqqqQR", "sides:antlers north:runestone ring:candles floor:sigil"),
"R": ("What It Kept", "altar throne", "jjjJJR*;iiiiiRR", "north:rack sides:fallen quad:icebody"),
"v": ("The One Who Held His Breath", "-rcave cells", "", "north:icebody sides:candles"),
},
"qdc_c10": {
"L": ("The Postern", "hall keep", "iiI", "flank:firebowl north:armour stack:barrel"),
"C": ("The Cells", "cells wards crypt", "zzzzzzZZ*;iiiiiII;zzzzzzQ*", "sides:stocks north:skin hang:gibbet flank:firebowl"),
"T": ("The Torture Chamber", "nooks keep wards well", "iiiiQQ;zzzzzzQ*;iiiiiiiQ", "mid:racked sides:maiden north:wheel hang:hung flank:firebowl"),
"K": ("The Kennels", "keep crypt cells", "dddddddRR;rrrrR*;dddddRQ", "sides:bones north:hooks flank:block stack:barrel"),
"H": ("The Oil Store", "trenches catwalk canal", "iiiiiiI*;iiiiJQ;zzzzzzII", "hang:oilpot sides:drums stack:barrel flank:firebowl"),
"O": ("The Oubliette", "well flooded maze", "zzzzzzzZ*;rrrrRR;iiiiiQJ", "sides:skulls north:racked hang:gibbet"),
"R": ("What the Gaoler Kept", "crypt wards", "iiiiQQ*;zzzzzJJ", "north:maiden sides:skin quad:firebowl"),
"Q": ("The Gaoler's Table", "keep hall", "iiiiiIIJQQ;iiiiJJJQQ", "rows:mess north:wheel flank:firebowl"),
"S": ("The Turning Stair", "well hall", "", "flank:armour quad:firebowl north:banner"),
"v": ("Somebody Nearly Got Out", "-rcave cells", "", "north:fallen sides:candles"),
},
"qdc_c11": {
"G": ("The Great Hall", "commons nave", "iiiiiiII;iiiiiIJ*;iiiiiHH", "rows:mess north:tapestry flank:firebowl"),
"B": ("The Barbican", "gantry towers perches highway catwalk", "iiiiiiIJJ;iiiiiiiJ*;iiiiRR", "hang:oilpot flank:armour sides:rack stack:barrel"),
"A": ("The Armoury", "wards hall colonnade", "iiiiiiJJ*;iiiiiiiIJ;(IJ)iiii", "sides:armour north:rack rows:armour stack:crate flank:firebowl"),
"D": ("The Long Gallery", "colonnade nave cloister span", "ssssssS*;iiiiiHJ;iiiiiQQ", "sides:armour north:tapestry flank:firebowl"),
"K": ("The Kitchens", "keep trenches commons", "iiiiiiI*;rrrrRR;iiiiiQI", "north:cauldron sides:hooks hang:oilpot flank:block"),
"L": ("The Library Nobody Reads", "commons altar", "iiiiiQQ*;ssssssQ;iiiiHQ", "north:shelf rows:shelf flank:candles"),
"R": ("The Reliquary", "altar cloister well", "iiiiQQ*;iiiHHJ", "north:altar sides:tapestry ring:candles"),
"Q": ("The Throne Room", "throne", "iiiiiiIIJJHH;iiiiiIJJJQQ", "mid:throne sides:armour north:tapestry flank:firebowl"),
"E": ("The Stair to the Crown", "throne towers", "", "flank:statue north:banner quad:firebowl"),
"v": ("Where the Family Hid", "hall cells", "", "north:tapestry sides:candles mid:eggs"),
},
}


def read(text, w):
    rows = text.strip("\n").split("\n")
    rows = [r.ljust(w * 3) for r in rows]
    h = (len(rows) + 1) // 2
    cells, links = {}, {}
    for i, r in enumerate(rows):
        y = h - 1 - i // 2
        for x in range(w):
            if i % 2 == 0:
                if r[x * 3] != " ":
                    cells[x, y] = r[x * 3], r[x * 3 + 1]
                if r[x * 3 + 2] != " ":
                    links[(x, y), (x + 1, y)] = r[x * 3 + 2]
            elif r[x * 3] != " ":
                links[(x, y - 1), (x, y)] = r[x * 3]
            if i % 2:
                assert r[x * 3 + 1:x * 3 + 3] == "  ", ("stray mark", r)
    return rows, h, cells, links


def check(name, n, w, text, places):
    rows, h, cells, links = read(text, w)
    at = {}
    for c, (p, role) in cells.items():
        assert p == "c" or p in places, (name, n, "no such place", p, c, rows)
        at.setdefault(role, []).append(c)
    assert len(at["S"]) == 1, (name, n, "start")
    hall = name in ("qdc_e4", "qdc_c8")
    end = at["X" if hall else "E"]
    assert len(end) == 1
    start, end = at["S"][0], end[0]
    for (a, b), l in links.items():
        assert a in cells and b in cells, (name, n, "link to nothing", a, b, l)
        assert (l == "%") == ("?" in (cells[a][1], cells[b][1])), (name, n, "secrets go behind cracks", a, b)
    assert not any(b == start and a[1] < b[1] for a, b in links), (name, n, "the start needs its south wall")
    locks = max(int(l) for l in links.values() if l in "123")

    def reach(keys, cracks=True):
        seen, q = {start}, deque([start])
        while q:
            c = q.popleft()
            for (a, b), l in links.items():
                if c not in (a, b) or l in "123" and int(l) not in keys or l == "%" and not cracks:
                    continue
                o = b if c == a else a
                if o not in seen:
                    seen.add(o); q.append(o)
        return seen
    keys = set()
    while True:
        more = {k for k in range(1, locks + 1) if at[str(k)][0] in reach(keys, False)} - keys
        if not more:
            break
        keys |= more
    assert len(keys) == locks, (name, n, "keys out of reach", keys)
    assert reach(keys) == set(cells), (name, n, "cut off", set(cells) - reach(keys))
    assert end not in reach(keys - {locks}), (name, n, "the last lock can be walked round")
    for k in range(1, locks + 1):
        assert reach(keys - {k}) != reach(keys), (name, n, "lock does nothing", k)
    if hall:
        assert end[1] == h - 1 and 1 <= end[0] <= w - 2, (name, n, "boss")
    else:
        assert any("G" in (cells[a][1], cells[b][1]) and end in (a, b) and l == "+" for (a, b), l in links.items())
    print(f"{name} plan {n + 1}: {len(cells)} rooms, {locks} locks")
    return [f"plan {w} {h} {locks}"] + [":" + r for r in rows]


def main():
    out = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "qdc", "data", "maps")
    for name, (w, *plans) in PLANS.items():
        lines = []
        for letter, (title, rooms, packs, stuff) in PLACES[name].items():
            lines.append(f"place|{letter}|{title}|{rooms}|{packs}|{stuff}")
        for n, text in enumerate(plans):
            lines += check(name, n, w, text, PLACES[name])
        open(os.path.join(out, name + "_plan.txt"), "w", newline="\n").write("\n".join(lines) + "\n")


if __name__ == "__main__":
    sys.exit(main())
