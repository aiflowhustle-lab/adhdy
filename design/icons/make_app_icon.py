"""App icon and launch logo from the owner's logo (design/icons/logo-original.png, 2026-12-08).
The art is not changed: it is only scaled and put on the app's periwinkle.
Run from the repo root: python3 design/icons/make_app_icon.py"""
import json, os
from PIL import Image

SRC = "design/icons/logo-original.png"
ASSETS = "adhdy/Assets.xcassets"
TOP, BOTTOM = (0x86, 0xA2, 0xF8), (0x6C, 0x8C, 0xF5)   # Theme.periLight -> Theme.peri

logo = Image.open(SRC).convert("RGBA")

# App icon: 1024, no transparency, the logo at 84% on the periwinkle gradient.
size = 1024
bg = Image.new("RGB", (size, size))
px = bg.load()
for y in range(size):
    t = y / (size - 1)
    c = tuple(round(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3))
    for x in range(size):
        px[x, y] = c
w = round(size * 0.84)
art = logo.resize((w, w), Image.LANCZOS)
bg.paste(art, ((size - w) // 2, (size - w) // 2 + 6), art)
bg.save(f"{ASSETS}/AppIcon.appiconset/AppIcon-1024.png")

# Launch logo: 80 pt (owner: the first 160 was too big), shown in the centre of the launch screen and of the opening animation.
d = f"{ASSETS}/LaunchMark.imageset"
os.makedirs(d, exist_ok=True)
for scale in (2, 3):
    logo.resize((80 * scale, 80 * scale), Image.LANCZOS).save(f"{d}/LaunchMark@{scale}x.png")
json.dump({"images": [{"idiom": "universal", "filename": f"LaunchMark@{s}x.png", "scale": f"{s}x"} for s in (2, 3)],
           "info": {"author": "xcode", "version": 1}}, open(f"{d}/Contents.json", "w"), indent=2)

# Launch background: Theme.peri, flat, so the launch screen and the opening animation match.
d = f"{ASSETS}/LaunchBackground.colorset"
os.makedirs(d, exist_ok=True)
json.dump({"colors": [{"idiom": "universal", "color": {"color-space": "srgb", "components": {
    "red": "0.424", "green": "0.549", "blue": "0.961", "alpha": "1.000"}}}],
    "info": {"author": "xcode", "version": 1}}, open(f"{d}/Contents.json", "w"), indent=2)
