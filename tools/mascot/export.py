import subprocess, json
from PIL import Image
from coolcat import draw_cat, svg_frame

MOODS = {
    "cool":         dict(glasses="on",  mouth="big"),
    "excited":      dict(glasses="on",  mouth="big", armR=-120, earR=6),
    "happy":        dict(glasses="off", eyes="happy", mouth="smile", blush=1.0),
    "curious":      dict(glasses="off", eyes="open", look=10, tilt=5, mouth="o", pupil=1.15, earR=8),
    "curious_blink":dict(glasses="off", eyes="open", look=10, tilt=5, mouth="o", blink=0.0, earR=8),
    "sleepy":       dict(glasses="off", eyes="open", blink=0.4, mouth="w"),
    "proud":        dict(glasses="hand", eyes="open", blink=0.55, mouth="w", blush=1.0),
    "proud_blink":  dict(glasses="hand", eyes="open", blink=0.0, mouth="w", blush=1.0),
}
W, H = 1080, 1920
boxes = {}
for name, st in MOODS.items():
    svg = svg_frame(draw_cat("c", x=540, y=1500, scale=1.0, **st), bg=None)
    open(f"out/{name}_full.svg", "w").write(svg)
    subprocess.run(["rsvg-convert", "-w", str(W), "-h", str(H), "-o", f"out/{name}_full.png", f"out/{name}_full.svg"], check=True)
    im = Image.open(f"out/{name}_full.png").convert("RGBA")
    a = im.split()[3].point(lambda v: 255 if v > 8 else 0)
    boxes[name] = a.getbbox()
print(boxes)
# union bbox so every mood shares the same frame (no size jumps when the mood changes)
x0 = min(b[0] for b in boxes.values()); y0 = min(b[1] for b in boxes.values())
x1 = max(b[2] for b in boxes.values()); y1 = max(b[3] for b in boxes.values())
pad = 12
x0, y0, x1, y1 = x0 - pad, y0 - pad, x1 + pad, y1 + pad
# make it square so it drops neatly into SwiftUI frames
w, h = x1 - x0, y1 - y0
side = max(w, h)
cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
vb = (cx - side / 2, cy - side / 2, side, side)
print("viewBox", vb)
for name in MOODS:
    svg = open(f"out/{name}_full.svg").read()
    svg = svg.replace(f'width="{W}" height="{H}" viewBox="0 0 {W} {H}"',
                      f'width="{side:.0f}" height="{side:.0f}" viewBox="{vb[0]:.1f} {vb[1]:.1f} {vb[2]:.1f} {vb[3]:.1f}"')
    open(f"out/jo_{name}.svg", "w").write(svg)
    subprocess.run(["rsvg-convert", "-f", "pdf", "-o", f"out/jo_{name}.pdf", f"out/jo_{name}.svg"], check=True)
    subprocess.run(["rsvg-convert", "-w", "400", "-h", "400", "-o", f"out/jo_{name}.png", f"out/jo_{name}.svg"], check=True)
json.dump(dict(viewBox=vb), open("out/meta.json", "w"))
