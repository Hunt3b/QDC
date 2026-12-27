#!/usr/bin/env python3
"""Draws the installer's pictures out of the game's own art. Run from anywhere:
python3 installer/make_art.py (needs Pillow and numpy). Writes installer/art."""
import os
import random
import struct

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
OUT = os.path.join(HERE, "art")
S = 2                       # pictures are drawn at twice the window's size
W, H = 940, 600             # keep in step with Ui.cs
PANEL = (312, 44, 916, 576)
FONT = os.path.join(ROOT, "tools", "fonts", "BarlowSemiCondensed-SemiBold.ttf")
rnd = random.Random(33)


def sharp(name):
    return Image.open(os.path.join(ROOT, "qdc", "sharp", name + ".tga")).convert("RGB")


def gfx(name):
    return Image.open(os.path.join(ROOT, "qdc", "gfx", "qdc", name + ".tga")).convert("RGBA")


def tiled(tex, size, tile):
    tex = tex.resize((tile, tile), Image.LANCZOS)
    out = Image.new("RGB", size)
    for y in range(0, size[1], tile):
        for x in range(0, size[0], tile):
            out.paste(tex, (x, y))
    return out


def light(size, spots, ambient):
    """A map of light: spots are (x, y, radius, (r, g, b)) in window units."""
    w, h = size[0] // 4, size[1] // 4
    k = S / 4
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    lit = np.zeros((h, w, 3), np.float32) + np.array(ambient, np.float32)
    for x, y, r, col in spots:
        d = np.sqrt((xx - x * k) ** 2 + (yy - y * k) ** 2) / (r * k)
        lit += (np.clip(1 - d, 0, 1) ** 1.7)[..., None] * np.array(col, np.float32)
    im = Image.fromarray((np.clip(lit / 2, 0, 1) * 255).astype(np.uint8))
    return im.resize(size, Image.BICUBIC)


def shine(im, lit):
    a = np.asarray(im, np.float32) * np.asarray(lit, np.float32) * (2 / 255)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def bevel(im, box, width, up=True):
    d = ImageDraw.Draw(im, "RGBA")
    x0, y0, x1, y1 = box
    hi, lo = (255, 226, 180, 70), (0, 0, 0, 170)
    if not up:
        hi, lo = lo, hi
    for i in range(width):
        d.line([(x0 + i, y1 - i), (x0 + i, y0 + i), (x1 - i, y0 + i)], fill=hi)
        d.line([(x1 - i, y0 + i), (x1 - i, y1 - i), (x0 + i, y1 - i)], fill=lo)


def rivet(im, x, y, r):
    d = ImageDraw.Draw(im, "RGBA")
    d.ellipse((x - r, y - r + 2, x + r, y + r + 3), fill=(0, 0, 0, 150))
    d.ellipse((x - r, y - r, x + r, y + r), fill=(74, 66, 56, 255))
    d.ellipse((x - r * .6, y - r * .7, x + r * .2, y + r * .1), fill=(156, 142, 120, 255))


def plate(size, tint, gain, tile=256):
    im = tiled(sharp("pst_trim").crop((40, 40, 216, 216)) if sharp("pst_trim").width >= 256
               else sharp("pst_trim"), size, tile)
    a = np.asarray(im, np.float32)
    grey = a.mean(axis=2, keepdims=True)
    a = (grey * .65 + a * .35) * np.array(tint, np.float32) * gain
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def torch(im, x, y):
    x, y = x * S, y * S
    d = ImageDraw.Draw(im)
    d.polygon([(x - 7, y), (x + 7, y), (x + 4, y + 70), (x - 4, y + 70)], fill=(58, 36, 20))
    d.rectangle((x - 11, y - 4, x + 11, y + 8), fill=(70, 62, 54))
    d.rectangle((x - 14, y + 34, x + 14, y + 41), fill=(44, 40, 36))
    flame = Image.new("RGB", im.size)
    f = ImageDraw.Draw(flame)
    for col, w, h in (((120, 34, 4), 23, 84), ((220, 96, 14), 16, 62), ((255, 214, 120), 8, 36)):
        f.polygon([(x - w, y - 8), (x - w * .8, y - h * .45), (x - w * .1, y - h),
                   (x + w * .4, y - h * .62), (x + w, y - h * .3), (x + w * .8, y - 2), (x, y + 4)], fill=col)
    box = (x - 80, y - 140, x + 80, y + 60)
    piece = flame.crop(box).filter(ImageFilter.GaussianBlur(5))
    im.paste(ImageChops.screen(im.crop(box), piece), box)


def title(im):
    font = ImageFont.truetype(FONT, 168 * S)
    x, y = 30 * S, 12 * S
    mask = Image.new("L", im.size)
    d = ImageDraw.Draw(mask)
    d.text((x, y), "QDC", font=font, fill=255)
    base = d.textbbox((x, y), "QDC", font=font)
    q = d.textbbox((x, y), "Q", font=font)     # this font's Q is nearly an O
    d.line([(q[2] - 74, q[3] - 84), (q[2] + 2, q[3] + 14)], fill=255, width=30)
    # blood runs down from the letters
    for px in range(q[2] + 40, base[2] - 14, 17):
        if rnd.random() < .5:
            continue
        col = [yy for yy in range(base[3] - 90, base[3]) if mask.getpixel((px, yy))]
        if not col:
            continue
        ln, w = rnd.randint(18, 88), rnd.choice((3, 4, 5))
        d.rectangle((px - w, col[-1] - 10, px + w, col[-1] + ln), fill=255)
        d.ellipse((px - w - 2, col[-1] + ln - 8, px + w + 2, col[-1] + ln + 10), fill=255)
    shadow = Image.new("L", im.size)
    shadow.paste(mask, (8, 12))
    im.paste((0, 0, 0), (0, 0), shadow.filter(ImageFilter.GaussianBlur(8)))
    edge = mask.filter(ImageFilter.MaxFilter(7))
    im.paste((14, 4, 4), (0, 0), edge)
    gut = tiled(sharp("fle_gut"), im.size, 300)
    gut = Image.fromarray(np.clip(np.asarray(gut, np.float32) * 1.25 + (22, 0, 0), 0, 255).astype(np.uint8))
    im.paste(gut, (0, 0), mask)
    rim = ImageChops.subtract(mask, ImageChops.offset(mask, 4, 5))
    im.paste((236, 120, 92), (0, 0), rim.point(lambda v: int(v * .55)))


def background():
    size = (W * S, H * S)
    im = tiled(sharp("dun_wall2"), size, 360)
    skulls = sharp("bar_wall2").resize((300, 300), Image.LANCZOS)
    for x in range(0, 330 * S, 300):
        im.paste(skulls, (x, 402 * S))
    floor = tiled(sharp("dun_floor"), (size[0], 48 * S), 240)
    im.paste(floor, (0, (H - 48) * S))
    ImageDraw.Draw(im, "RGBA").rectangle((0, (H - 51) * S, size[0], (H - 47) * S), fill=(0, 0, 0, 190))
    fire = (2.6, 1.35, .55)
    lit = light(size, [(28, 250, 250, fire), (284, 250, 250, fire), (156, 90, 220, (.9, .25, .2)),
                       (930, 20, 240, (.5, .12, .1))], (.24, .2, .2))
    im = shine(im, lit)
    torch(im, 28, 270)
    torch(im, 284, 270)
    title(im)
    axe = gfx("cursor128").resize((172 * S, 172 * S), Image.LANCZOS)
    drop = Image.new("L", im.size)
    drop.paste(axe.getchannel("A"), (72 * S, 218 * S))
    im.paste((0, 0, 0), (0, 0), drop.filter(ImageFilter.GaussianBlur(14)))
    im.paste(axe, (66 * S, 208 * S), axe)
    # the iron panel that everything is written on
    x0, y0, x1, y1 = [v * S for v in PANEL]
    glow = Image.new("L", im.size)
    ImageDraw.Draw(glow).rectangle((x0 - 6, y0, x1 + 10, y1 + 14), fill=230)
    im.paste((0, 0, 0), (0, 0), glow.filter(ImageFilter.GaussianBlur(16)))
    iron = plate((x1 - x0, y1 - y0), (1.0, .93, .84), 1.05, 400)
    iron = shine(iron, light(iron.size, [(0, 230, 420, (.6, .3, .12))], (.62, .6, .6)))
    im.paste(iron, (x0, y0))
    bevel(im, (x0, y0, x1 - 1, y1 - 1), 5)
    m = 13 * S
    inner = (x0 + m, y0 + m, x1 - m, y1 - m)
    dark = im.crop(inner)
    im.paste(Image.blend(dark, Image.new("RGB", dark.size, (13, 10, 9)), .72), inner)
    bevel(im, inner, 3, up=False)
    for x in (x0 + 13, x1 - 14):
        for y in range(y0 + 13, y1, (y1 - y0 - 27) // 6):
            rivet(im, x, y, 6)
    im.save(os.path.join(OUT, "back.jpg"), quality=90)


def buttons():
    w, h = 200, 88
    looks = {"iron": ((1.0, .92, .8), 1.15), "iron_hot": ((1.15, .95, .72), 1.6),
             "blood": ((1.5, .30, .24), 1.45), "blood_hot": ((1.8, .42, .28), 1.9),
             "dead": ((.9, .9, .9), .55)}
    for name, (tint, gain) in looks.items():
        im = plate((w, h), tint, gain, 200)
        ImageDraw.Draw(im).rectangle((0, 0, w - 1, h - 1), outline=(8, 5, 4), width=3)
        bevel(im, (3, 3, w - 4, h - 4), 4)
        for x in (15, w - 16):
            for y in (15, h - 16):
                rivet(im, x, y, 5)
        im.save(os.path.join(OUT, name + ".png"))


def write_icon(im, path):
    """Pillow leaves out the masks that some readers insist on, so this is by hand."""
    entries, data = b"", b""
    sizes = (16, 24, 32, 48, 64, 128)
    for n in sizes:
        a = np.asarray(im.resize((n, n), Image.LANCZOS))[::-1]
        clear = np.packbits(a[..., 3] < 128, axis=1)
        mask = np.pad(clear, ((0, 0), (0, -clear.shape[1] % 4)))
        one = struct.pack("<IiiHHIIiiII", 40, n, n * 2, 1, 32, 0, 0, 0, 0, 0, 0)
        one += a[..., [2, 1, 0, 3]].tobytes() + mask.tobytes()
        entries += struct.pack("<BBBBHHII", n, n, 0, 0, 1, 32, len(one), 6 + 16 * len(sizes) + len(data))
        data += one
    with open(path, "wb") as f:
        f.write(struct.pack("<HHH", 0, 1, len(sizes)) + entries + data)


def main():
    os.makedirs(OUT, exist_ok=True)
    background()
    buttons()
    gfx("bar").resize((1280, 112), Image.NEAREST).save(os.path.join(OUT, "bar.png"))
    tiled(sharp("fle_gut"), (512, 128), 256).save(os.path.join(OUT, "blood.jpg"), quality=88)
    for n in range(1, 5):       # the four heroes, healthy: the first of three looks
        gfx("face%d_0" % n).crop((0, 0, 68, 68)).resize((136, 136), Image.NEAREST).save(
            os.path.join(OUT, "face%d.png" % n))
    axe = gfx("cursor128")
    axe.save(os.path.join(OUT, "axe.png"))
    box = axe.getbbox()
    side = max(box[2] - box[0], box[3] - box[1])
    icon = Image.new("RGBA", (side, side))
    icon.paste(axe.crop(box), ((side - box[2] + box[0]) // 2, (side - box[3] + box[1]) // 2))
    write_icon(icon, os.path.join(HERE, "qdc.ico"))


main()
