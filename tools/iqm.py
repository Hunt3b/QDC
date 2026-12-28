"""Write a Model (mdl.py) as an .iqm: bones, and frames that only move the bones.

An .mdl keeps every point of every frame in whole steps of a 255th of the
model, and seen from close by the points swim. These don't, so whatever is
looked at from close by is made this way. The skin goes beside it as a .tga.
"""
import math
import os
import struct

import numpy as np

from mdl import rot


def quat(R):
    """Rotation matrix to x y z w."""
    q = np.empty(4)
    t = np.trace(R)
    if t > 0:
        s = math.sqrt(t + 1) * 2
        q[:] = (R[2, 1] - R[1, 2]) / s, (R[0, 2] - R[2, 0]) / s, (R[1, 0] - R[0, 1]) / s, s / 4
    else:
        i = int(np.argmax(np.diag(R))); j, k = (i + 1) % 3, (i + 2) % 3
        s = math.sqrt(max(1e-12, 1 + R[i, i] - R[j, j] - R[k, k])) * 2
        q[i], q[j], q[k], q[3] = s / 4, (R[j, i] + R[i, j]) / s, (R[k, i] + R[i, k]) / s, (R[k, j] - R[j, k]) / s
    return q / np.linalg.norm(q)


def tga(path, a):
    """a: rows of red, green, blue (and alpha)."""
    n = a.shape[2]
    with open(path, "wb") as f:
        f.write(struct.pack("<3B5x4H2B", 0, 0, 2, 0, 0, a.shape[1], a.shape[0], n * 8, 0x20 | (8 if n == 4 else 0)) + a[..., [2, 1, 0, 3][:n]].astype(np.uint8).tobytes())


def skins(m, path):
    """All the materials in one picture, and what of it glows in another."""
    N = m.res
    cols, rows = 4, 1 << math.ceil(math.log2(max(1, (len(m.order) + 3) // 4)))
    img, luma = (np.zeros((rows * N, cols * N, 3), np.uint8) for _ in range(2))
    for i, n in enumerate(m.order):
        r, c = divmod(i, cols)
        rgb, g = m.mats[n]
        at = (slice(r * N, (r + 1) * N), slice(c * N, (c + 1) * N))
        img[at], luma[at] = np.clip(rgb, 0, 255), np.clip(np.where(g[..., None], rgb, 0), 0, 255)
    tga(path + ".tga", img)
    if luma.any():
        tga(path + "_luma.tga", luma)
    return cols, rows


def write(m, folder, name, skin):
    """folder is where the files go, skin what the game calls the picture."""
    N = m.res
    cols, rows = skins(m, os.path.join(folder, name))
    bones = []
    while len(bones) < len(m.bones):                         # whoever carries another comes first
        bones += [b for b, (up, _) in m.bones.items() if b not in bones and (up is None or up in bones)]
    ix = {b: i for i, b in enumerate(bones)}
    pos, uv, nor, bi, tri, base = [], [], [], [], [], 0
    for bn, v, t, u, mat in m.parts:
        r, c = divmod(m.order.index(mat), cols)
        n, key = np.zeros_like(v), {}
        fn = np.cross(v[t[:, 2]] - v[t[:, 0]], v[t[:, 1]] - v[t[:, 0]])
        for k in range(3):
            np.add.at(n, t[:, k], fn)
        for i, p in enumerate(v):                            # smooth over the seams
            key.setdefault(tuple(np.round(p, 3)), []).append(i)
        for g in key.values():
            s = n[g].sum(0)
            if np.linalg.norm(s) > .2 * np.linalg.norm(n[g], axis=1).sum():      # (but not from one side of a sheet to the other)
                n[g] = s
        nor.append(n / (np.linalg.norm(n, axis=1, keepdims=True) + 1e-9)); pos.append(v)
        uv.append(np.stack([(c + (1 + np.clip(u[:, 0], 0, 1) * (N - 2)) / N) / cols, (r + (1 + np.clip(u[:, 1], 0, 1) * (N - 2)) / N) / rows], 1))
        bi.append([[ix[b], 0, 0, 0] for b in bn]); tri.append(t + base); base += len(v)
    nv, nt = base, sum(map(len, tri))
    F = lambda x, t: np.vstack(x).astype(t).tobytes()
    frames = [f for _, f in m.frames] or [{}]
    chan = np.zeros((len(frames), len(bones), 10))
    for f, fr in enumerate(frames):
        for b in bones:
            up, piv = m.bones[b]
            v = fr.get(b, (0, 0, 0))
            if isinstance(v, np.ndarray):
                R, T = v, np.zeros(3)
            else:
                v = tuple(v) + (0, 0, 0)
                R, T = rot(*v[:3]), np.array(v[3:6], float)
            q, c = quat(R), chan[f, ix[b]]
            c[:3] = piv - (m.bones[up][1] if up else 0) + T
            c[3:7] = q if not f or q @ chan[f - 1, ix[b], 3:7] >= 0 else -q
            c[7:] = 1
    lo, hi = chan.min(0), chan.max(0)
    step, moves = (hi - lo) / 65535, hi - lo > 1e-5
    data = np.round((chan - lo) / np.where(moves, step, 1)).astype("<u2")[:, moves].tobytes()
    text = bytearray(b"\0")

    def word(s):
        text.extend(s.encode() + b"\0")
        return len(text) - len(s) - 1
    names, fn = [word(b) for b in bones], word("f")
    mesh = struct.pack("<6I", word("body"), word(skin), 0, nv, 0, nt)
    blob = bytearray()

    def add(b):
        b = bytes(b) + b"\0" * (-len(b) % 4)
        blob.extend(b)
        return 124 + len(blob) - len(b)
    o_text, o_mesh = add(text), add(mesh)
    va = [(t, 0, f, s, add(b)) for t, f, s, b in ((0, 7, 3, F(pos, "<f4")), (1, 7, 2, F(uv, "<f4")), (2, 7, 3, F(nor, "<f4")), (4, 1, 4, F(bi, "u1")),
                                                  (5, 1, 4, np.tile(np.array([255, 0, 0, 0], "u1"), nv).tobytes()))]
    o_va, o_tri = add(b"".join(struct.pack("<5I", *x) for x in va)), add(F(tri, "<u4"))
    par = [ix[m.bones[b][0]] if m.bones[b][0] else -1 for b in bones]
    o_joint = add(b"".join(struct.pack("<Ii10f", names[i], par[i], *(m.bones[b][1] - (m.bones[m.bones[b][0]][1] if m.bones[b][0] else 0)), 0, 0, 0, 1, 1, 1, 1) for i, b in enumerate(bones)))
    o_pose = add(b"".join(struct.pack("<iI20f", par[i], sum(1 << k for k in range(10) if moves[i, k]), *lo[i], *np.where(moves[i], step[i], 0)) for i in range(len(bones))))
    o_anim = add(b"".join(struct.pack("<3IfI", fn, i, 1, 10, 1) for i in range(len(frames))))
    o_frame = add(data)
    head = b"INTERQUAKEMODEL\0" + struct.pack("<27I", 2, 124 + len(blob), 0, len(text), o_text, 1, o_mesh, len(va), nv, o_va, nt, o_tri, 0, len(bones), o_joint, len(bones), o_pose,
                                              len(frames), o_anim, len(frames), int(moves.sum()), o_frame, 0, 0, 0, 0, 0)
    with open(os.path.join(folder, name + ".iqm"), "wb") as f:
        f.write(head + blob)
    print(f"  {name}.iqm: {nv} points, {nt} triangles, {len(frames)} frames, {(124 + len(blob)) // 1024} KB")
