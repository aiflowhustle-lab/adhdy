"""App icon and launch logo from the owner's logo (design/icons/logo-original.png, 2026-12-08).
The art is not changed: it is only scaled and put on the app's periwinkle.
Run from the repo root: python3 design/icons/make_app_icon.py"""
import json, os
from PIL import Image

SRC = "design/icons/logo-original.png"
ASSETS = "adhdy/Assets.xcassets"
TOP, BOTTOM = (0x86, 0xA2, 0xF8), (0x6C, 0x8C, 0xF5)   # Theme.periLight -> Theme.peri

logo = Image.open(SRC).convert("RGBA")

# App icon: 1024, no transparency. The cat's face fills the whole width (owner, 2026-12-08:
# "should fit 100 percent"); the soft glow around it runs off the edges.
size = 1024
bg = Image.new("RGB", (size, size))
px = bg.load()
for y in range(size):
    t = y / (size - 1)
    c = tuple(round(TOP[i] + (BOTTOM[i] - TOP[i]) * t) for i in range(3))
    for x in range(size):
        px[x, y] = c
box = logo.split()[3].point(lambda a: 255 if a > 200 else 0).getbbox()   # the face without its glow
k = size / (box[2] - box[0])
art = logo.resize((round(logo.width * k), round(logo.height * k)), Image.LANCZOS)
cx, cy = (box[0] + box[2]) / 2 * k, (box[1] + box[3]) / 2 * k
bg.paste(art, (round(size / 2 - cx), round(size / 2 - cy)), art)
bg.save(f"{ASSETS}/AppIcon.appiconset/AppIcon-1024.png")

# Launch logo: 80 pt (owner: the first 160 was too big), as loose files in the app, not in the
# asset catalogue: the launch storyboard (adhdy/App/LaunchScreen.storyboard) did not show a
# catalogue image. The opening animation uses the same files.
for scale in (2, 3):
    logo.resize((80 * scale, 80 * scale), Image.LANCZOS).save(f"adhdy/App/LaunchCat@{scale}x.png")

# The same logo for the opening animation, in the asset catalogue (SwiftUI did not draw the loose file).
d = f"{ASSETS}/SplashCat.imageset"
os.makedirs(d, exist_ok=True)
for scale in (2, 3):
    logo.resize((80 * scale, 80 * scale), Image.LANCZOS).save(f"{d}/SplashCat@{scale}x.png")
json.dump({"images": [{"idiom": "universal", "filename": f"SplashCat@{s}x.png", "scale": f"{s}x"} for s in (2, 3)],
           "info": {"author": "xcode", "version": 1}}, open(f"{d}/Contents.json", "w"), indent=2)

# Launch background: Theme.peri, flat, so the launch screen and the opening animation match.
d = f"{ASSETS}/LaunchBackground.colorset"
os.makedirs(d, exist_ok=True)
json.dump({"colors": [{"idiom": "universal", "color": {"color-space": "srgb", "components": {
    "red": "0.424", "green": "0.549", "blue": "0.961", "alpha": "1.000"}}}],
    "info": {"author": "xcode", "version": 1}}, open(f"{d}/Contents.json", "w"), indent=2)
