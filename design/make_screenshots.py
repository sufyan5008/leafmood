"""Frames raw 1080x2254 app screens into 1080x1920 Play Store screenshots.

Usage: python make_screenshots.py <raw screens dir> <output dir>
Raw screens come from test renders (see README) named 01_home.png … 08_dark.png.
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

SRC, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
RF = "/Users/hashmi/Development/flutter/bin/cache/artifacts/material_fonts/"
TITLE = ImageFont.truetype(RF + "Roboto-Bold.ttf", 66)
SUB = ImageFont.truetype(RF + "Roboto-Regular.ttf", 36)
W, H = 1080, 1920
C1, C2, C3 = (31, 107, 69), (46, 139, 87), (92, 184, 110)

SHOTS = [
    ("01_home", "Every plant has a mood", "See who needs water at a glance"),
    ("02_personality", "Plants with personality", "Each one talks in its own voice"),
    ("03_growth", "Grow them up, dress them up", "Care points unlock new looks"),
    ("04_celebrate", "Celebrate every milestone", "Water on time and watch them grow"),
    ("05_smart_tip", "A schedule that learns", "Tips that fit each plant's real needs"),
    ("06_vacation", "Going away? Covered.", "Plan ahead and share a care sheet"),
    ("07_personality_pick", "Pick a personality", "Drama queen, grumpy, poet and more"),
    ("08_dark", "Lovely in dark mode", "Easy on the eyes at night"),
]


def gradient():
    img = Image.new("RGB", (W, H))
    px = img.load()
    for y in range(H):
        for x in range(W):
            t = min(1.0, max(0.0, x / W * 0.45 + y / H * 0.55))
            if t < 0.55:
                k = t / 0.55
                c = [C1[i] + (C2[i] - C1[i]) * k for i in range(3)]
            else:
                k = (t - 0.55) / 0.45
                c = [C2[i] + (C3[i] - C2[i]) * k for i in range(3)]
            px[x, y] = tuple(int(v) for v in c)
    return img.convert("RGBA")


def rounded_mask(size, r):
    s = 3
    m = Image.new("L", (size[0] * s, size[1] * s), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size[0] * s - 1, size[1] * s - 1], radius=r * s, fill=255)
    return m.resize(size, Image.LANCZOS)


BG = gradient()
deco = Image.new("RGBA", (W, H), (0, 0, 0, 0))
dd = ImageDraw.Draw(deco)
dd.ellipse([620, -260, 1340, 460], fill=(255, 255, 255, 16))
dd.ellipse([-300, 1300, 380, 1980], fill=(255, 255, 255, 12))
BG.alpha_composite(deco)

for i, (name, title, sub) in enumerate(SHOTS, 1):
    screen = Image.open(os.path.join(SRC, name + ".png")).convert("RGB")
    canvas = BG.copy()
    dr = ImageDraw.Draw(canvas)
    tw = dr.textlength(title, font=TITLE)
    dr.text(((W - tw) / 2, 112), title, font=TITLE, fill="white")
    sw = dr.textlength(sub, font=SUB)
    dr.text(((W - sw) / 2, 204), sub, font=SUB, fill=(255, 255, 255, 228))
    ph = 1550
    pw = int(ph * screen.width / screen.height)
    bezel = 16
    fx, fy = (W - pw) // 2 - bezel, 318
    fw, fh = pw + bezel * 2, ph + bezel * 2
    shadow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ImageDraw.Draw(shadow).rounded_rectangle([fx, fy + 24, fx + fw, fy + fh + 24], radius=70, fill=(0, 25, 35, 110))
    canvas.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(28)))
    canvas.paste(Image.new("RGBA", (fw, fh), (18, 24, 30, 255)), (fx, fy), rounded_mask((fw, fh), 70))
    canvas.paste(screen.resize((pw, ph), Image.LANCZOS), (fx + bezel, fy + bezel), rounded_mask((pw, ph), 56))
    out = os.path.join(OUT, f"{name}.png")
    canvas.convert("RGB").save(out)
    print(out)
