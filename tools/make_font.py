"""make_font.py: the letters QDC writes with, and a few small signs.

  python3 tools/make_font.py            (from the main folder; needs Pillow)

Draws one picture of all the letters for every height in SIZES, each with a dark
edge of its own so that it can be read on anything: qdc/gfx/qdc/font<height>.tga. The
game (src/csqc/text.qc) takes the picture that fits and never stretches it, which is
what keeps the writing sharp. How wide each letter is goes to src/csqc/fontdata.qc.

The font is Barlow Semi Condensed (tools/fonts, under the SIL Open Font License).
"""
import os
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops

HERE = os.path.dirname(os.path.abspath(__file__))
FONT = os.path.join(HERE, "fonts", "BarlowSemiCondensed-SemiBold.ttf")
OUT = os.path.join(HERE, "..", "qdc", "gfx", "qdc")
SIZES = list(range(9, 31)) + [32, 34, 36, 38, 40, 44, 48, 52, 56, 64, 72, 84]
COLS, ROWS = 16, 6


def cell(size):
    """Width and height of one letter's box, and the margin round the letter. text.qc has the same sums."""
    pad = 2 + size // 16
    return size + 2 * pad, size * 5 // 4 + 2 * pad, pad


def sheet(size):
    font = ImageFont.truetype(FONT, size)
    cw, ch, pad = cell(size)
    ink = Image.new("L", (cw * COLS, ch * ROWS), 0)
    draw = ImageDraw.Draw(ink)
    base = pad + round(size * 0.98)
    for i in range(96):
        c = chr(32 + i)
        if i == 95:
            continue
        draw.text((i % COLS * cw + pad, i // COLS * ch + base), c, font=font, fill=255, anchor="ls")
    # The edge: the letter grown by a pixel (more for big ones), and a softer one outside it
    r = 1 + size // 26
    edge = ink.filter(ImageFilter.MaxFilter(2 * r + 1))
    soft = edge.filter(ImageFilter.GaussianBlur(0.7 + size / 60)).point(lambda v: v * 200 // 255)
    dark = ImageChops.lighter(edge.point(lambda v: v * 235 // 255), soft)
    alpha = ImageChops.lighter(ink, dark)
    # Where letter and edge meet, the colour is what the letter covers
    pic = Image.merge("RGBA", (ink, ink, ink, alpha))
    pic.save(os.path.join(OUT, "font%d.tga" % size), compression="tga_rle")
    return font


def sign(name, draw_it):
    s = 256
    ink = Image.new("L", (s, s), 0)
    draw_it(ImageDraw.Draw(ink))
    ink = ink.resize((64, 64), Image.LANCZOS)
    edge = ink.filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(0.8))
    Image.merge("RGBA", (ink, ink, ink, ImageChops.lighter(ink, edge))).save(os.path.join(OUT, "ic_%s.tga" % name), compression="tga_rle")


def main():
    for size in SIZES:
        sheet(size)
    big = ImageFont.truetype(FONT, 1000)
    wide = [round(big.getlength(chr(32 + i))) for i in range(95)] + [500]
    with open(os.path.join(HERE, "..", "src", "csqc", "fontdata.qc"), "w") as f:
        f.write("// fontdata.qc\n// Made by tools/make_font.py: how wide each letter is, in thousandths of its height,\n")
        f.write("// from the space onwards, and the heights there are pictures of.\n\n")
        f.write("#define FONT_SIZES %d\nfloat font_size[FONT_SIZES] = {%s};\n" % (len(SIZES), ", ".join(map(str, SIZES))))
        f.write("float font_wide[96] = {\n")
        for r in range(0, 96, 16):
            f.write("\t" + ", ".join(map(str, wide[r:r + 16])) + ("," if r < 80 else "") + "\n")
        f.write("};\n")
    sign("up", lambda d: d.polygon([(128, 26), (228, 136), (164, 136), (164, 228), (92, 228), (92, 136), (28, 136)], 255))
    sign("down", lambda d: d.polygon([(128, 230), (228, 120), (164, 120), (164, 28), (92, 28), (92, 120), (28, 120)], 255))
    sign("same", lambda d: (d.rectangle((40, 78, 216, 112), 255), d.rectangle((40, 144, 216, 178), 255)))
    sign("cross", lambda d: (d.rectangle((94, 26, 162, 230), 255), d.rectangle((26, 94, 230, 162), 255)))
    sign("no", lambda d: (d.ellipse((28, 28, 228, 228), outline=255, width=34), d.line((66, 66, 190, 190), 255, 34)))

    def inf(d):
        d.ellipse((16, 72, 134, 184), outline=255, width=28)
        d.ellipse((122, 72, 240, 184), outline=255, width=28)
    sign("inf", inf)


if __name__ == "__main__":
    main()
