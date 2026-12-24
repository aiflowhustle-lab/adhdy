"""contact sheet of frames: python3 sheet.py out.png t1 t2 ..."""
import sys; sys.path.insert(0, '/home/user/w33/src')
import os, importlib; scene = importlib.import_module(os.environ.get("SCENE", "scene"))
from common import *
from PIL import Image, ImageDraw
out = sys.argv[1]; ts = [float(a) for a in sys.argv[2:]]
cols = min(5, len(ts)); rows = (len(ts) + cols - 1) // cols
tw, th = 268, 583
sheet = Image.new('RGB', (cols * tw, rows * (th + 16)), 'white')
d = ImageDraw.Draw(sheet)
for i, t in enumerate(ts):
    img = scene.render(t, scale=2)
    im = Image.fromarray(img.toarray()[:, :, :3][:, :, ::-1] if False else img.convert(alphaType=skia.AlphaType.kUnpremul_AlphaType, colorType=skia.ColorType.kRGBA_8888_ColorType).toarray()[:, :, :3])
    im = im.resize((tw, th))
    x, y = (i % cols) * tw, (i // cols) * (th + 16)
    sheet.paste(im, (x, y)); d.text((x + 4, y + th + 2), f'{t:.2f}', fill='black')
sheet.save(out)
