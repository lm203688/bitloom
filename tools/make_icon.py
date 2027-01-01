#!/usr/bin/env python3
"""Render the opaque 1024x1024 RGB icon for Compile Errors: The Bit Loom."""
import os
import math
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "icon.png")
FONT_BLACK = os.path.join(ROOT, "assets", "fonts", "Lato-Black.ttf")

BG_TOP = (21, 14, 30)
BG_MID = (47, 33, 62)
BG_BOT = (24, 16, 34)
PANEL = (43, 32, 53)
PANEL_DK = (28, 21, 36)
LINE = (109, 88, 124)
GOLD = (215, 162, 70)
GOLD_HI = (246, 216, 146)
GOLD_DK = (128, 95, 36)
BLUE = (79, 120, 168)
BLUE_HI = (142, 195, 240)
RED = (199, 91, 74)
RED_HI = (240, 138, 120)
PAPER = (241, 230, 208)
PAPER_HI = (251, 242, 220)
INK = (30, 23, 36)

DEMO4 = [0, 0, 1, 1, 1, 1, 0, 0, 0, 1, 1, 0, 1, 0, 0, 1]


def gradient(size, top, mid, bottom):
    w, h = size
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        if t < 0.5:
            k = t / 0.5
            c = tuple(int(top[i] + (mid[i] - top[i]) * k) for i in range(3))
        else:
            k = (t - 0.5) / 0.5
            c = tuple(int(mid[i] + (bottom[i] - mid[i]) * k) for i in range(3))
        d.line([(0, y), (w, y)], fill=c)
    return img


def centered_text(d, cx, cy, txt, fnt, fill):
    box = d.textbbox((0, 0), txt, font=fnt)
    tw, th = box[2] - box[0], box[3] - box[1]
    d.text((cx - tw / 2.0 - box[0], cy - th / 2.0 - box[1]), txt, font=fnt, fill=fill)


def main():
    s = 2048
    base = gradient((s, s), BG_TOP, BG_MID, BG_BOT).convert("RGBA")

    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((60, 80, 1180, 1200), fill=BLUE + (64,))
    gd.ellipse((1120, 980, 2000, 1830), fill=RED + (36,))
    gd.ellipse((420, 380, 1660, 1620), fill=GOLD + (20,))
    glow = glow.filter(ImageFilter.GaussianBlur(170))
    base.alpha_composite(glow)

    d = ImageDraw.Draw(base)
    d.rounded_rectangle((130, 130, s - 130, s - 130), radius=300,
                        fill=PANEL + (255,), outline=GOLD + (255,), width=40)
    d.rounded_rectangle((198, 198, s - 198, s - 198), radius=250,
                        outline=GOLD_DK + (255,), width=14)
    d.rounded_rectangle((232, 232, s - 232, s - 232), radius=220,
                        outline=BLUE + (90,), width=8)

    # Woven warp and weft lines behind the frame.
    weave = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    wd = ImageDraw.Draw(weave)
    for y in range(300, 1760, 112):
        wd.line((260, y, s - 260, y), fill=GOLD + (20,), width=4)
    for x in range(300, 1760, 112):
        wd.line((x, 260, x, s - 260), fill=BLUE_HI + (18,), width=4)
    for rr, w in ((760, 7), (640, 4)):
        wd.ellipse((s // 2 - rr, s // 2 - rr, s // 2 + rr, s // 2 + rr),
                   outline=GOLD_HI + (34,), width=w)
    base.alpha_composite(weave)
    d = ImageDraw.Draw(base)

    # Loom frame holding the 4x4 true weave.
    cell = 232
    gap = 16
    board = 4 * cell + 3 * gap
    x0 = (s - board) // 2
    y0 = (s - board) // 2 - 22
    d.rounded_rectangle((x0 - 46, y0 - 46, x0 + board + 46, y0 + board + 46),
                        radius=84, fill=PANEL_DK + (255,), outline=GOLD + (255,), width=14)
    d.rounded_rectangle((x0 - 30, y0 - 30, x0 + board + 30, y0 + board + 30),
                        radius=66, outline=GOLD_DK + (255,), width=6)

    # Warp and weft threads running into the plaque edge.
    for k in range(4):
        tx = x0 + k * (cell + gap) + cell // 2
        ty = y0 + k * (cell + gap) + cell // 2
        d.line((tx, 214, tx, y0 - 50), fill=GOLD + (110,), width=7)
        d.line((tx, y0 + board + 50, tx, 1740), fill=GOLD + (110,), width=7)
        d.line((264, ty, x0 - 50, ty), fill=BLUE_HI + (95,), width=7)
        d.line((x0 + board + 50, ty, 1784, ty), fill=BLUE_HI + (95,), width=7)

    fnt = ImageFont.truetype(FONT_BLACK, 144)
    for r in range(4):
        for c in range(4):
            idx = r * 4 + c
            val = DEMO4[idx]
            given = (r + c) % 2 == 0
            x = x0 + c * (cell + gap)
            y = y0 + r * (cell + gap)
            cx, cy = x + cell / 2.0, y + cell / 2.0
            d.rounded_rectangle((x + 5, y + 9, x + cell + 5, y + cell + 9),
                                radius=26, fill=(0, 0, 0, 110))
            if given:
                d.rounded_rectangle((x, y, x + cell, y + cell), radius=26,
                                    fill=PAPER_HI + (255,), outline=GOLD_DK + (255,), width=8)
                d.ellipse((x + 20, y + 20, x + 42, y + 42), fill=GOLD + (255,))
                d.ellipse((x + 27, y + 27, x + 35, y + 35), fill=GOLD_DK + (255,))
                centered_text(d, cx, cy + 4, str(val), fnt, INK + (255,))
            elif val == 0:
                rad = cell * 0.35
                d.rounded_rectangle((x, y, x + cell, y + cell), radius=26,
                                    fill=PANEL_DK + (255,), outline=LINE + (255,), width=6)
                d.ellipse((cx - rad, cy - rad, cx + rad, cy + rad),
                          fill=(36, 54, 82, 230), outline=BLUE_HI + (255,), width=16)
                centered_text(d, cx, cy + 4, "0", fnt, PAPER_HI + (255,))
            else:
                rad = cell * 0.36
                d.rounded_rectangle((x, y, x + cell, y + cell), radius=26,
                                    fill=PANEL_DK + (255,), outline=LINE + (255,), width=6)
                d.line((cx, y + 14, cx, cy - rad + 8), fill=RED_HI + (255,), width=12)
                d.line((cx, cy + rad - 8, cx, y + cell - 14), fill=RED_HI + (255,), width=12)
                d.ellipse((cx - rad, cy - rad, cx + rad, cy + rad),
                          fill=RED + (255,), outline=RED_HI + (255,), width=16)
                centered_text(d, cx, cy + 4, "1", fnt, PAPER_HI + (255,))

    # Reed band under the frame: alternating blue rings and red bobbins.
    band_y = 1732
    n = 7
    span = 760
    bx0 = (s - span) // 2
    for k in range(n):
        cx = bx0 + int((span - 1) * k / float(n - 1))
        if k % 2 == 0:
            d.ellipse((cx - 22, band_y - 22, cx + 22, band_y + 22),
                      fill=(36, 54, 82, 230), outline=BLUE_HI + (255,), width=8)
        else:
            d.ellipse((cx - 22, band_y - 22, cx + 22, band_y + 22),
                      fill=RED + (255,), outline=RED_HI + (255,), width=8)
    d.line((bx0 - 70, band_y, bx0 - 44, band_y), fill=GOLD + (180,), width=6)
    d.line((bx0 + span + 44, band_y, bx0 + span + 70, band_y), fill=GOLD + (180,), width=6)

    img = base.convert("RGB").resize((1024, 1024), Image.LANCZOS)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    img.save(OUT, "PNG", optimize=True)
    print("WROTE", OUT, os.path.getsize(OUT), img.size, img.mode)


if __name__ == "__main__":
    main()
