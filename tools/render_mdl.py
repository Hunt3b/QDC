#!/usr/bin/env python3
"""Pictures of the game's own models, for the inventory and the HUD (make_art.py).

Reads a Quake .mdl and draws one frame of it from any side with a small
software renderer: nearest texel, one light, no smoothing, like the icons of
the old days.
"""
import struct
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
PAL = np.frombuffer((HERE / "palette.lmp").read_bytes()[:768], np.uint8).reshape(256, 3).astype(float)


def load(path, frame=0):
    """Triangles of one frame: positions (n, 3, 3), texture coordinates (n, 3, 2) in pixels, and the skin."""
    d = Path(path).read_bytes()
    scale, origin = np.array(struct.unpack_from("<3f", d, 8)), np.array(struct.unpack_from("<3f", d, 20))
    nskin, sw, sh, nvert, ntri, nframe = struct.unpack_from("<6i", d, 48)
    p, skin = 84, None
    for _ in range(nskin):
        group, = struct.unpack_from("<i", d, p)
        p += 4
        count = 1
        if group:
            count, = struct.unpack_from("<i", d, p)
            p += 4 + 4 * count
        if skin is None:
            skin = np.frombuffer(d, np.uint8, sw * sh, p).reshape(sh, sw)
        p += sw * sh * count
    st = np.frombuffer(d, "<i4", nvert * 3, p).reshape(-1, 3)
    p += nvert * 12
    tri = np.frombuffer(d, "<i4", ntri * 4, p).reshape(-1, 4)
    p += ntri * 16
    pos = None
    for f in range(nframe):
        kind, = struct.unpack_from("<i", d, p)
        p += 4
        count = 1
        if kind:
            count, = struct.unpack_from("<i", d, p)
            p += 12 + 4 * count
        for _ in range(count):
            p += 24
            if pos is None and f >= frame:
                raw = np.frombuffer(d, np.uint8, nvert * 4, p).reshape(-1, 4)[:, :3]
                pos = raw * scale + origin
            p += nvert * 4
    uv = st[tri[:, 1:]][:, :, 1:].astype(float)
    back = (tri[:, :1] == 0) & (st[tri[:, 1:]][:, :, 0] != 0)
    uv[:, :, 0] += back * sw / 2
    return pos[tri[:, 1:]], uv, skin


def turn(yaw=0, pitch=0, roll=0):
    """Rows: right, up, towards the eye. Yaw 0 looks at the model's front (+x)."""
    y, p, r = np.radians([yaw, pitch, roll])
    look = np.array([-np.cos(p) * np.cos(y), -np.cos(p) * np.sin(y), -np.sin(p)])
    right = np.array([-np.sin(y), np.cos(y), 0])
    up = np.cross(right, look)
    return np.stack([right * np.cos(r) + up * np.sin(r), up * np.cos(r) - right * np.sin(r), -look])


def render(path, w, h, yaw=0, pitch=0, roll=0, frame=0, box=None, margin=1.5, ss=3, light=(-0.45, 0.65, 0.6), keep=None):
    """An array (h, w, 4), 0 to 255. box = (x1, y1, x2, y2) in model units on the picture plane, else it fits.
    keep(centres) picks the triangles to draw, by where they are in the model."""
    tris, uv, skin = load(path, frame)
    if keep is not None:
        m = keep(tris.mean(axis=1))
        tris, uv = tris[m], uv[m]
    v = tris @ turn(yaw, pitch, roll).T
    x1, y1, x2, y2 = box or (v[..., 0].min(), v[..., 1].min(), v[..., 0].max(), v[..., 1].max())
    W, H = w * ss, h * ss
    k = min((W - 2 * margin * ss) / (x2 - x1), (H - 2 * margin * ss) / (y2 - y1))
    sx = (v[..., 0] - (x1 + x2) / 2) * k + W / 2
    sy = H / 2 - (v[..., 1] - (y1 + y2) / 2) * k
    n = np.cross(v[:, 1] - v[:, 0], v[:, 2] - v[:, 0])
    n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
    n *= np.sign(n[:, 2:]) + (n[:, 2:] == 0)
    L = np.array(light) / np.linalg.norm(light)
    lum = 0.34 + 0.95 * np.clip(n @ L, 0, 1)
    depth = np.full((H, W), -1e9)
    col = np.zeros((H, W, 3))
    for t in range(len(v)):
        X, Y, Z = sx[t], sy[t], v[t, :, 2]
        a = (X[1] - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (Y[1] - Y[0])
        if abs(a) < 1e-6:
            continue
        lx, hx = max(0, int(X.min())), min(W, int(X.max()) + 2)
        ly, hy = max(0, int(Y.min())), min(H, int(Y.max()) + 2)
        if lx >= hx or ly >= hy:
            continue
        gy, gx = np.mgrid[ly:hy, lx:hx] + 0.5
        b1 = ((gx - X[0]) * (Y[2] - Y[0]) - (X[2] - X[0]) * (gy - Y[0])) / a
        b2 = ((X[1] - X[0]) * (gy - Y[0]) - (gx - X[0]) * (Y[1] - Y[0])) / a
        b0 = 1 - b1 - b2
        z = b0 * Z[0] + b1 * Z[1] + b2 * Z[2]
        m = (b0 >= -1e-6) & (b1 >= -1e-6) & (b2 >= -1e-6) & (z > depth[ly:hy, lx:hx])
        if not m.any():
            continue
        s = np.clip((b0 * uv[t, 0, 0] + b1 * uv[t, 1, 0] + b2 * uv[t, 2, 0])[m], 0, skin.shape[1] - 1).astype(int)
        r = np.clip((b0 * uv[t, 0, 1] + b1 * uv[t, 1, 1] + b2 * uv[t, 2, 1])[m], 0, skin.shape[0] - 1).astype(int)
        i = skin[r, s]
        depth[ly:hy, lx:hx][m] = z[m]
        col[ly:hy, lx:hx][m] = PAL[i] * np.where(i >= 224, 1.0, lum[t])[:, None]
    on = (depth > -1e8).astype(float)
    a = on.reshape(h, ss, w, ss).mean(axis=(1, 3))
    c = (col * on[..., None]).reshape(h, ss, w, ss, 3).sum(axis=(1, 3)) / np.maximum(1, on.reshape(h, ss, w, ss).sum(axis=(1, 3)))[..., None]
    out = np.zeros((h, w, 4))
    out[..., :3] = np.clip(c, 0, 255)
    out[..., 3] = (a > 0.4) * 255
    return out
