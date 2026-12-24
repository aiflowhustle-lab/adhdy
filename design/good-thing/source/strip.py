"""python3 strip.py out.png t0 n x0 y0 x1 y1 [step_frames]: consecutive frames, cropped (pt box)"""
import sys; sys.path.insert(0, '/home/user/w33/src')
import os, importlib; scene = importlib.import_module(os.environ.get("SCENE", "scene"))
from common import *
from PIL import Image, ImageDraw
out, t0, n = sys.argv[1], float(sys.argv[2]), int(sys.argv[3])
x0, y0, x1, y1 = map(float, sys.argv[4:8]); st = int(sys.argv[8]) if len(sys.argv) > 8 else 1
ims = []
for i in range(n):
    t = t0 + i * st / 60
    img = scene.render(t, scale=2)
    a = img.convert(alphaType=skia.AlphaType.kUnpremul_AlphaType, colorType=skia.ColorType.kRGBA_8888_ColorType).toarray()[:, :, :3]
    im = Image.fromarray(a).crop((int(x0 * 2), int(y0 * 2), int(x1 * 2), int(y1 * 2)))
    d = ImageDraw.Draw(im); d.text((3, 3), f'{t:.3f}', fill='yellow')
    ims.append(im)
w, h = ims[0].size; cols = min(6, n); rows = (n + cols - 1) // cols
sh = Image.new('RGB', (w * cols, h * rows))
for i, im in enumerate(ims): sh.paste(im, ((i % cols) * w, (i // cols) * h))
sh.save(out)
