"""Generates the Negareh launcher icon (assets/icon/icon.png + foreground.png).

Run with Pillow installed:  python tool/make_icon.py
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "icon")
FONT = sys.argv[1] if len(sys.argv) > 1 else r"C:\Windows\Fonts\arabtype.ttf"
S = 1024

TEAL_DARK = (8, 44, 52)
TEAL = (18, 92, 99)
GOLD_LIGHT = (255, 226, 150)
GOLD = (214, 160, 72)
CORAL = (232, 72, 92)


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def background():
    img = Image.new("RGB", (S, S))
    px = img.load()
    cx, cy = S * 0.35, S * 0.25
    maxd = math.hypot(S, S)
    for y in range(S):
        for x in range(S):
            d = math.hypot(x - cx, y - cy) / maxd
            px[x, y] = lerp(TEAL, TEAL_DARK, min(1, d * 1.5))
    return img


def heart(draw, cx, cy, r, fill):
    pts = []
    for i in range(361):
        t = math.radians(i)
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((cx + x * r / 16, cy - y * r / 16))
    draw.polygon(pts, fill=fill)


def glyph_layer(scale=1.0):
    """Gold dotless-noon with a coral heart as its dot, on a transparent layer."""
    layer = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    mask = Image.new("L", (S, S), 0)
    md = ImageDraw.Draw(mask)
    font = ImageFont.truetype(FONT, int(1650 * scale))
    ch = "\u06BA"  # ں dotless noon
    bbox = md.textbbox((0, 0), ch, font=font)
    w, h = bbox[2] - bbox[0], bbox[3] - bbox[1]
    x = (S - w) / 2 - bbox[0]
    y = (S - h) / 2 - bbox[1] + 120 * scale
    md.text((x, y), ch, font=font, fill=255)

    # vertical gold gradient through the glyph mask
    grad = Image.new("RGB", (S, S))
    gd = ImageDraw.Draw(grad)
    for yy in range(S):
        gd.line([(0, yy), (S, yy)], fill=lerp(GOLD_LIGHT, GOLD, yy / S))
    layer.paste(grad, (0, 0), mask)

    # soft shadow under glyph
    shadow = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    shadow.putalpha(mask.filter(ImageFilter.GaussianBlur(18)).point(lambda v: v * 0.45))
    out = Image.alpha_composite(shadow, layer)

    d = ImageDraw.Draw(out)
    gx = (bbox[0] + bbox[2]) / 2 + x
    top = bbox[1] + y
    heart(d, gx, top - 70 * scale, 150 * scale, CORAL)
    return out


def main():
    os.makedirs(OUT, exist_ok=True)
    bg = background().convert("RGBA")
    # rounded square for the legacy icon
    rmask = Image.new("L", (S, S), 0)
    ImageDraw.Draw(rmask).rounded_rectangle([0, 0, S - 1, S - 1], radius=220, fill=255)
    icon = Image.alpha_composite(bg, glyph_layer(0.82))
    final = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    final.paste(icon, (0, 0), rmask)
    final.save(os.path.join(OUT, "icon.png"))
    # adaptive foreground: glyph only, inside the 66% safe zone
    glyph_layer(0.56).save(os.path.join(OUT, "foreground.png"))
    print("icons written to", OUT)


if __name__ == "__main__":
    main()

