"""Cuts the owner's icons (2026-12-07) out of their baked-in checkerboard and makes the tab assets.
The art itself is not changed: only the grey/white checkerboard outside the outline is removed
(flood fill from the edges over low-saturation light pixels), then it is cropped and scaled.
Run from the repo root: python3 design/icons/cut_icons.py"""
from collections import deque
from PIL import Image, ImageFilter, ImageEnhance
import os

ASSETS = "adhdy/Goj/Goj.xcassets"
WORK = 640          # cut at this size, then scale down

def cut(path):
    im = Image.open(path).convert("RGBA").resize((WORK, WORK), Image.LANCZOS)
    px = im.load()
    def bg(x, y):
        r, g, b, _ = px[x, y]
        return max(r, g, b) - min(r, g, b) < 20 and min(r, g, b) > 150
    # Every connected patch of light grey/white: a patch is checkerboard (removed) if it touches the
    # edge or holds the board's grey squares; pure white patches inside the art (snow, awning) stay.
    seen = [[False] * WORK for _ in range(WORK)]
    drop = [[False] * WORK for _ in range(WORK)]
    for sy in range(WORK):
        for sx in range(WORK):
            if seen[sy][sx] or not bg(sx, sy): continue
            seen[sy][sx] = True
            q = deque([(sx, sy)]); comp = []; grey = 0; edge = False
            while q:
                x, y = q.popleft(); comp.append((x, y))
                r, g, b, _ = px[x, y]
                if max(r, g, b) - min(r, g, b) < 8 and 185 < min(r, g, b) < 226: grey += 1   # neutral board grey
                if x in (0, WORK - 1) or y in (0, WORK - 1): edge = True
                for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
                    if 0 <= nx < WORK and 0 <= ny < WORK and not seen[ny][nx] and bg(nx, ny):
                        seen[ny][nx] = True; q.append((nx, ny))
            if edge or grey > 0.2 * len(comp):
                for x, y in comp: drop[y][x] = True
    seen = drop
    mask = Image.new("L", (WORK, WORK), 255)
    mp = mask.load()
    for y in range(WORK):
        for x in range(WORK):
            if seen[y][x]: mp[x, y] = 0
    mask = mask.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))   # clean, soft edge
    im.putalpha(mask)
    box = mask.point(lambda v: 255 if v > 40 else 0).getbbox()
    im = im.crop(box)
    side = max(im.size)
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(im, ((side - im.size[0]) // 2, (side - im.size[1]) // 2))
    return sq

def off(img):
    """Unselected tabs: the same icon, desaturated and lighter."""
    a = img.getchannel("A")
    g = ImageEnhance.Color(img).enhance(0.15)
    g = ImageEnhance.Brightness(g).enhance(1.05)
    g.putalpha(a.point(lambda v: int(v * 0.85)))
    return g

def save(img, name, px):
    d = f"{ASSETS}/{name}.imageset"
    os.makedirs(d, exist_ok=True)
    for f in os.listdir(d):
        if f.endswith(".png"): os.remove(f"{d}/{f}")
    img.resize((px, px), Image.LANCZOS).save(f"{d}/{name}@3x.png")
    open(f"{d}/Contents.json", "w").write('''{
  "images" : [
    { "idiom" : "universal", "scale" : "1x" },
    { "idiom" : "universal", "scale" : "2x" },
    { "filename" : "%s@3x.png", "idiom" : "universal", "scale" : "3x" }
  ],
  "info" : { "author" : "xcode", "version" : 1 }
}
''' % name)

home = cut("design/icons/home-original.png")
wheel = cut("design/icons/wheel-original.png")
home.save("design/icons/home-cut.png"); wheel.save("design/icons/wheel-cut.png")
save(home, "tab-home-on", 96)
save(off(home), "tab-home-off", 96)
# Chores tab: the owner's sparkle (2026-12-08; the tab now holds the wheel and the Lucky Paw card).
# It came on plain white, which the same cut removes. The wheel icon is kept in wheel-cut.png.
sparkle = cut("design/icons/sparkle-original.png")
sparkle.save("design/icons/sparkle-cut.png")
save(sparkle, "tab-chores", 132)
