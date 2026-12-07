"""Builds Leafmood launcher icons, Play Store icon and feature graphic.

Usage: python make_icons.py <project dir> <store output dir>
Needs Pillow. Source art: design/icon_plant_1024.png (rendered from the app's
own PlantPainter, so the icon matches the in-app character exactly).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

PROJECT, STORE = sys.argv[1], sys.argv[2]
RES = os.path.join(PROJECT, "android/app/src/main/res")
os.makedirs(STORE, exist_ok=True)
PLANT = Image.open(os.path.join(PROJECT, "design/icon_plant_1024.png")).convert("RGBA")
bbox = PLANT.getbbox()
PLANT = PLANT.crop(bbox)  # tight crop of the drawing
RF = "/Users/hashmi/Development/flutter/bin/cache/artifacts/material_fonts/"

C1, C2, C3 = (31, 107, 69), (46, 139, 87), (92, 184, 110)


def gradient(w, h):
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        for x in range(w):
            t = min(1.0, max(0.0, x / w * 0.45 + y / h * 0.55))
            if t < 0.55:
                k = t / 0.55
                c = [C1[i] + (C2[i] - C1[i]) * k for i in range(3)]
            else:
                k = (t - 0.55) / 0.45
                c = [C2[i] + (C3[i] - C2[i]) * k for i in range(3)]
            px[x, y] = tuple(int(v) for v in c)
    return img.convert("RGBA")


def glow(size, frac=0.66):
    """Soft cream disc behind the plant so green leaves stand out."""
    g = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    r = size * frac / 2
    ImageDraw.Draw(g).ellipse([size / 2 - r, size / 2 - r, size / 2 + r, size / 2 + r], fill=(250, 247, 236, 235))
    return g.filter(ImageFilter.GaussianBlur(size * 0.012))


def plant_layer(size, height_frac, y_offset=0.0):
    """Transparent square with the plant centred at the given height."""
    h = int(size * height_frac)
    w = int(h * PLANT.width / PLANT.height)
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.alpha_composite(PLANT.resize((w, h), Image.LANCZOS), ((size - w) // 2, int((size - h) / 2 + y_offset * size)))
    return out


def mask(size, radius_frac):
    s = 4
    m = Image.new("L", (size * s, size * s), 0)
    ImageDraw.Draw(m).rounded_rectangle([0, 0, size * s - 1, size * s - 1], radius=int(size * s * radius_frac), fill=255)
    return m.resize((size, size), Image.LANCZOS)


def full_icon(size, plant_frac, rounded=None):
    img = gradient(size, size)
    img.alpha_composite(glow(size))
    img.alpha_composite(plant_layer(size, plant_frac))
    if rounded is None:
        return img
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.paste(img, (0, 0), mask(size, rounded))
    return out


def silhouette(layer):
    """White silhouette for the Android 13+ themed (monochrome) icon."""
    a = layer.getchannel("A").point(lambda v: 255 if v > 90 else 0)  # drops the faint ground shadow
    out = Image.new("RGBA", layer.size, (255, 255, 255, 0))
    out.putalpha(a)
    return out


# Launcher icons
ADAPTIVE = 0.56  # plant height on the 108dp canvas (safe zone ~61%)
for name, f in {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}.items():
    d = os.path.join(RES, f"mipmap-{name}")
    os.makedirs(d, exist_ok=True)
    s = int(108 * f)
    bg = gradient(s, s)
    bg.alpha_composite(glow(s))
    bg.convert("RGB").save(os.path.join(d, "ic_launcher_background.png"))
    fg = plant_layer(s, ADAPTIVE)
    fg.save(os.path.join(d, "ic_launcher_foreground.png"))
    silhouette(fg).save(os.path.join(d, "ic_launcher_monochrome.png"))
    full_icon(int(48 * f), 0.70, rounded=0.22).save(os.path.join(d, "ic_launcher.png"))

anydpi = os.path.join(RES, "mipmap-anydpi-v26")
os.makedirs(anydpi, exist_ok=True)
with open(os.path.join(anydpi, "ic_launcher.xml"), "w") as fh:
    fh.write("""<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
""")

# In-app logo
os.makedirs(os.path.join(PROJECT, "assets"), exist_ok=True)
full_icon(384, 0.70, rounded=0.24).save(os.path.join(PROJECT, "assets/app_icon.png"))

# Play Store icon 512 (square; Play applies the mask)
full_icon(512, 0.68).convert("RGB").save(os.path.join(STORE, "play_store_icon_512.png"))

# Feature graphic 1024x500: three characters + name, tagline, feature chips
def load_art(name):
    im = Image.open(os.path.join(PROJECT, "design", name)).convert("RGBA")
    return im.crop(im.getbbox())


def fit(im, h):
    return im.resize((int(im.width * h / im.height), h), Image.LANCZOS)


W, H = 1024, 500
fgimg = gradient(W, H)
deco = Image.new("RGBA", (W, H), (0, 0, 0, 0))
dd = ImageDraw.Draw(deco)
dd.ellipse([740, -220, 1220, 260], fill=(255, 255, 255, 18))
dd.ellipse([-200, 320, 260, 760], fill=(255, 255, 255, 14))
fgimg.alpha_composite(deco)
backdrop = Image.new("RGBA", (W, H), (0, 0, 0, 0))
ImageDraw.Draw(backdrop).ellipse([40, 40, 460, 460], fill=(250, 247, 236, 235))
fgimg.alpha_composite(backdrop.filter(ImageFilter.GaussianBlur(4)))
cactus = fit(load_art("hero_thirsty.png"), 170)
flower = fit(load_art("hero_flower.png"), 175)
main = fit(load_art("hero_main.png"), 330)
fgimg.alpha_composite(cactus, (48, 270))
fgimg.alpha_composite(flower, (330, 262))
fgimg.alpha_composite(main, (250 - main.width // 2, 92))
d = ImageDraw.Draw(fgimg)
title = ImageFont.truetype(RF + "Roboto-Bold.ttf", 92)
tag = ImageFont.truetype(RF + "Roboto-Regular.ttf", 32)
chip = ImageFont.truetype(RF + "Roboto-Bold.ttf", 23)
tx = 500
d.text((tx, 104), "Leafmood", font=title, fill="white")
d.text((tx + 3, 222), "Plants with faces, personalities", font=tag, fill=(255, 255, 255, 242))
d.text((tx + 3, 262), "and room to grow.", font=tag, fill=(255, 255, 255, 242))
cx, cy = tx + 3, 330
for label, col in (("Moods", (46, 125, 79)), ("Personality", (214, 70, 130)), ("Growth", (204, 130, 10))):
    w = int(d.textlength(label, font=chip)) + 34
    d.rounded_rectangle([cx, cy, cx + w, cy + 42], radius=21, fill=(255, 255, 255, 240))
    d.text((cx + 17, cy + 8), label, font=chip, fill=col)
    cx += w + 10
fgimg.convert("RGB").save(os.path.join(STORE, "feature_graphic_1024x500.png"))
print("done")
