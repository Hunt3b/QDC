#!/usr/bin/env python3
"""Work out how the original Quake ranger moves, so our heroes can wear him.

    python3 tools/fit_ranger.py path/to/player.mdl      writes tools/ranger.json

None of his shape or skin goes into the file (or anywhere in this project):
it only says which of his points belongs to which limb, and how to turn each
limb so that he stands straight with his arms at his sides, the way our own
animations expect. The game puts the two together on the player's machine,
from the player's own copy of Quake (src/csqc/ranger.qc).
"""
import json
import os
import struct
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
FRAME = "axstnd1"          # the moment he is taken from
UP = 2.9                   # the hips go here, which leaves his soles at -24


def load(path):
    b = open(path, "rb").read()
    h = struct.unpack("<4si3f3ff3f8if", b[:84])
    o = dict(scale=np.array(h[2:5]), org=np.array(h[5:8]), w=h[13], h=h[14], nv=h[15], nt=h[16], nf=h[17])
    at = 84 + 4 + o["w"] * o["h"]
    o["skin"] = np.frombuffer(b, np.uint8, o["w"] * o["h"], 88).reshape(o["h"], o["w"])
    o["stat"] = at
    o["st"] = np.frombuffer(b, "<i4", o["nv"] * 3, at).reshape(-1, 3); at += 12 * o["nv"]
    o["triat"] = at
    o["tri"] = np.frombuffer(b, "<i4", o["nt"] * 4, at).reshape(-1, 4); at += 16 * o["nt"]
    o["names"], o["f"], o["at"] = [], [], []
    for _ in range(o["nf"]):
        assert struct.unpack_from("<i", b, at)[0] == 0
        o["names"].append(b[at + 12:at + 28].split(b"\0")[0].decode())
        o["at"].append(at + 28)
        o["f"].append(np.frombuffer(b, np.uint8, 4 * o["nv"], at + 28).reshape(-1, 4)[:, :3] * o["scale"] + o["org"])
        at += 28 + 4 * o["nv"]
    o["f"] = np.array(o["f"])
    return o


def limbs(o):
    """Which limb each point is on, going by where it is on the skin."""
    par = list(range(o["nv"]))

    def top(a):
        while par[a] != a:
            a = par[a]
        return a
    for t in o["tri"][:, 1:]:
        par[top(t[1])] = top(t[0]); par[top(t[2])] = top(t[0])
    groups = {}
    for v in range(o["nv"]):
        groups.setdefault(top(v), []).append(v)
    body = max(groups.values(), key=len)                 # the axe, the gun and the flash are separate
    half = o["w"] // 2
    out = {}
    for v in body:
        x, y = o["st"][v][1] % half, o["st"][v][2]
        arm = x < 60 or x > 112
        d = "r" if x < (88 if y >= 80 and 60 <= x <= 116 else 74) else "l"
        if arm and y < 113:
            out[v] = ("arm" if y < 61 else "fore" if y < 89 else "hand") + d
        elif y < 31 and 73 <= x <= 101:
            out[v] = "head"
        elif y < 79:
            out[v] = "chest"
        elif y < 101:
            out[v] = "hips"
        else:
            out[v] = ("leg" if y < 140 else "shin" if y < 172 else "foot") + d
    return out


def rigid(A, B):
    a, b = A.mean(0), B.mean(0)
    U, _, V = np.linalg.svd((A - a).T @ (B - b))
    R = V.T @ np.diag([1, 1, np.sign(np.linalg.det(V.T @ U.T))]) @ U.T
    return R, b - R @ a


def along(d, n):
    d = d / np.linalg.norm(d)
    n = n - d * (n @ d)
    n = n / np.linalg.norm(n)
    return np.stack([d, n, np.cross(d, n)], 1)


NEXT = {"head": ["chest"], "chest": ["hips", "armr", "arml", "head"], "hips": ["chest", "legr", "legl"]}
for s in "lr":
    NEXT.update({"arm" + s: ["chest", "fore" + s], "fore" + s: ["arm" + s, "hand" + s], "hand" + s: ["fore" + s],
                 "leg" + s: ["hips", "shin" + s], "shin" + s: ["leg" + s, "foot" + s], "foot" + s: ["shin" + s]})


def fit(o):
    F, k0 = o["f"], o["names"].index(FRAME)
    P = F[k0]
    limb = limbs(o)
    G = {}
    for v, s in limb.items():
        G.setdefault(s, []).append(v)
    T = {s: [rigid(P[vs], f[vs]) for f in F] for s, vs in G.items()}      # every limb, every frame

    def joint(a, b):
        A = np.vstack([x[0] - y[0] for x, y in zip(T[a], T[b])])
        B = np.hstack([y[1] - x[1] for x, y in zip(T[a], T[b])])
        return np.linalg.lstsq(A, B, rcond=None)[0]
    # points near a joint go partly with each side of it
    share = {}
    for v, s in limb.items():
        best = (1e9, s, s, 1.0)
        own = np.array([R @ P[v] + t for R, t in T[s]])
        for n in [s] + NEXT[s]:
            other = np.array([R @ P[v] + t for R, t in T[n]])
            for w in (1.0,) if n == s else (.75, .5, .25):
                e = np.linalg.norm(own * w + other * (1 - w) - F[:, v], axis=1).mean() + (0 if n == s else .12)
                if e < best[0]:
                    best = (e, s, n, w)
        share[v] = best
    print("average miss", np.mean([b[0] for b in share.values()]).round(2))

    J = {"chest": joint("hips", "chest"), "head": joint("chest", "head")}
    for s in "lr":
        J["arm" + s], J["fore" + s] = joint("chest", "arm" + s), joint("arm" + s, "fore" + s)
        J["leg" + s], J["shin" + s], J["foot" + s] = joint("hips", "leg" + s), joint("leg" + s, "shin" + s), joint("shin" + s, "foot" + s)
        J["hand" + s] = P[G["hand" + s]].mean(0)
    M, rest = {}, {}

    def put(s, R, frm, to):
        M[s] = (R, to - R @ frm)
    # hips: level and square, over the origin
    mid = (J["legr"] + J["legl"]) / 2
    side = J["legl"] - J["legr"]
    R = np.linalg.inv(np.stack([np.cross(side / np.linalg.norm(side), [0, 0, 1]), side / np.linalg.norm(side), [0, 0, 1]], 1))
    put("hips", R, mid, np.array([-.8, 0, UP]))
    at = lambda s, p: M[s][0] @ p + M[s][1]
    rest["hips"] = np.array([0, 0, UP])
    rest["chest"] = at("hips", J["chest"]); rest["chest"][1] = 0
    # chest: shoulders square, neck nearly over the waist
    side = J["arml"] - J["armr"]; side /= np.linalg.norm(side)
    up = J["head"] - J["chest"]; up -= side * (up @ side); up /= np.linalg.norm(up)
    lean = np.radians(5)
    R = np.stack([np.cross([0, 1, 0], [np.sin(lean), 0, np.cos(lean)]), [0, 1, 0], [np.sin(lean), 0, np.cos(lean)]], 1) @ np.stack([np.cross(side, up), side, up], 1).T
    put("chest", R, J["chest"], rest["chest"])
    sh = (at("chest", J["arml"]) + at("chest", J["armr"])) / 2
    M["chest"] = (R, M["chest"][1] - [0, sh[1], 0])
    rest["head"] = at("chest", J["head"]); rest["head"][1] = 0
    # head: as he holds it when he looks straight ahead
    R = T["head"][o["names"].index("stand1")][0]
    vs = np.array(G["head"])
    put("head", R, J["head"], rest["head"])
    q = P[vs] @ R.T + M["head"][1]
    M["head"] = (R, M["head"][1] - [0, (q[:, 1].max() + q[:, 1].min()) / 2, 0])
    bent = o["names"].index("stand1")
    for s, y in (("l", 1), ("r", -1)):
        rest["arm" + s] = np.array([sh[0], y * (at("chest", J["arml"])[1] - at("chest", J["armr"])[1]) / 2, sh[2]])
        # arms straight down, elbows bending the way they do when he holds his gun
        w = lambda seg, p: T[seg][bent][0] @ p + T[seg][bent][1]
        S, E, H = w("arm" + s, J["arm" + s]), w("arm" + s, J["fore" + s]), w("hand" + s, J["hand" + s])
        n = np.cross(E - S, H - E)
        down, n0 = np.array([0, 0, -1.0]), np.array([0, -1.0, 0])
        Ra = along(down, n0) @ along(E - S, n).T @ T["arm" + s][bent][0]
        Rf = along(down, n0) @ along(H - E, n).T
        rest["fore" + s] = rest["arm" + s] + down * np.linalg.norm(E - S)
        rest["hand" + s] = rest["fore" + s] + down * np.linalg.norm(H - E)
        put("arm" + s, Ra, J["fore" + s], rest["fore" + s])
        Rh = Rf @ T["hand" + s][bent][0]; Rf = Rf @ T["fore" + s][bent][0]
        put("fore" + s, Rf, J["fore" + s], rest["fore" + s])
        put("hand" + s, Rh, J["hand" + s], rest["hand" + s])
        # legs straight down, knees forward, soles flat
        rest["leg" + s] = np.array([0, y * np.linalg.norm(J["legl"] - J["legr"]) / 2, UP])
        k = o["names"].index("axrun1")
        w = lambda seg, p: T[seg][k][0] @ p + T[seg][k][1]
        a, b, c = w("leg" + s, J["leg" + s]), w("leg" + s, J["shin" + s]), w("shin" + s, J["foot" + s])
        n = np.cross(c - b, b - a)              # knees bend the other way
        Rl = along(down, n0) @ along(b - a, n).T @ T["leg" + s][k][0]
        Rs = along(down, n0) @ along(c - b, n).T @ T["shin" + s][k][0]
        rest["shin" + s] = rest["leg" + s] + down * np.linalg.norm(b - a)
        ankle = rest["shin" + s] + down * np.linalg.norm(c - b)
        put("leg" + s, Rl, J["shin" + s], rest["shin" + s])
        put("shin" + s, Rs, J["shin" + s], rest["shin" + s])
        f = np.array(G["foot" + s])
        c2 = P[f][:, :2] - P[f][:, :2].mean(0)
        d = np.linalg.eigh(c2.T @ c2)[1][:, -1]; d = d if d[0] > 0 else -d
        a = -np.arctan2(d[1], d[0]) + np.radians(6 * y)
        put("foot" + s, np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]]), J["foot" + s], ankle)
    # The right shoulder guard faces the same way as the left one.
    def faces(d):
        vs = np.array([v for v in G["arm" + d] if o["st"][v][2] < 52])
        q = (P[vs] @ M["arm" + d][0].T + M["arm" + d][1]).mean(0) - rest["arm" + d]
        return np.arctan2(q[0], q[1] if d == "l" else -q[1])
    a = faces("r") - faces("l")                          # it hangs down, so this is a turn about its length
    Z = np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
    put("armr", Z @ M["armr"][0], J["forer"], rest["forer"])
    return limb, share, M, rest, k0


SEGS = ["hips", "chest", "head", "arml", "forel", "handl", "armr", "forer", "handr", "legl", "shinl", "footl", "legr", "shinr", "footr"]


def main():
    o = load(sys.argv[1])
    limb, share, M, rest, k0 = fit(o)
    P = o["f"][k0]
    tris = [i for i, t in enumerate(o["tri"]) if all(int(v) in limb for v in t[1:])]
    def moved(v):
        _, a, b, w = share[v]
        return w * (M[a][0] @ P[v] + M[a][1]) + (1 - w) * (M[b][0] @ P[v] + M[b][1])
    q = np.array([moved(v) for v in limb])
    print("rest", q.min(0).round(1), q.max(0).round(1), {k: r.round(1).tolist() for k, r in rest.items()})
    soles = [moved(v).round(2).tolist() for v in limb if limb[v].startswith("foot") and moved(v)[2] < q[:, 2].min() + 1.5]
    # He is drawn in parts, as our own heroes are: chest and arms, legs, and the
    # forearms by themselves for first person. The waist is in both halves.
    low = ("hips", "legl", "legr", "shinl", "shinr", "footl", "footr")
    parts = {"": [], "_l": [], "_a": []}
    for i in tris:
        on = [limb[int(v)] for v in o["tri"][i][1:]]
        if any(x not in low for x in on):
            parts[""].append(i)
        if any(x in low for x in on):
            parts["_l"].append(i)
        if all(x[:4] in ("fore", "hand") for x in on):
            parts["_a"].append(i)
    points = {}
    for name, ts in parts.items():
        points[name] = sorted({(int(v), int(not o["tri"][i][0] and o["st"][v][0] != 0)) for i in ts for v in o["tri"][i][1:]})
    json.dump(dict(
        check=[o["w"], o["h"], o["nv"], o["nt"], o["nf"]], frame_at=o["at"][k0], st_at=o["stat"], tri_at=o["triat"],
        segs=SEGS, mats=[[*map(lambda x: round(float(x), 5), np.hstack([M[s][0], M[s][1][:, None]]).ravel())] for s in SEGS],
        rest={k: np.round(r, 3).tolist() for k, r in rest.items()},
        share={str(v): [SEGS.index(share[v][1]), SEGS.index(share[v][2]), share[v][3]] for v in limb},
        parts=parts, points=points, soles=soles),
        open(os.path.join(HERE, "ranger.json"), "w"))
    print(len(limb), "points", len(tris), "triangles")


if __name__ == "__main__":
    main()
