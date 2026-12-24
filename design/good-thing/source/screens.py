"""Cut the start and end screens into layers (un-blended mattes) so each piece can move on its own.
Writes RGBA PNGs at 3x into assets/, with their top-left in px in assets/layers.txt."""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import maximum_filter, binary_fill_holes, binary_erosion
sys.path.insert(0, '/home/user/w33/src')
from common import SRC, ASSETS

def bg_rows(a):
    return (a[:, 0:12].mean(1) + a[:, -12:].mean(1)) / 2

def matte(a, B, box, floor=40.0, fill=False):
    x0, y0, x1, y1 = box
    P = a[y0:y1, x0:x1].astype(float)
    Bb = B[y0:y1, x0:x1].astype(float)
    D = np.abs(P - Bb).max(2)
    den = np.maximum(maximum_filter(D, size=11), floor)
    al = np.clip(D / den, 0, 1)
    al[D < 2.5] = 0
    if fill:
        solid = binary_erosion(binary_fill_holes(D > 45), iterations=2)
        al = np.maximum(al, solid.astype(float))
    F = Bb + (P - Bb) / np.maximum(al, 1e-3)[..., None]
    F = np.clip(F, 0, 255)
    out = np.dstack([F, al * 255]).astype(np.uint8)
    return Image.fromarray(out, 'RGBA')

def main():
    rec = []
    for nm, boxes in [
        ('start', {'status': (0, 0, 1206, 140), 'x': (40, 195, 200, 355), 'title': (395, 235, 812, 325),
                   'mei': (380, 360, 880, 872), 'pill': (185, 866, 1021, 990)}),
        ('end', {'status': (0, 0, 1206, 140), 'x': (40, 195, 200, 355), 'title': (395, 235, 812, 325),
                 'mei': (380, 360, 880, 872), 'pill': (265, 866, 941, 990),
                 'today': (40, 1010, 1166, 1445), 'list': (0, 1445, 1206, 2622)}),
    ]:
        a = np.array(Image.open(f'{SRC}/Screen-{nm}.png').convert('RGB')).astype(float)
        B = np.repeat(bg_rows(a)[:, None, :], a.shape[1], 1)
        np.save(f'{ASSETS}/bg_{nm}.npy', bg_rows(a))
        for k, box in boxes.items():
            im = matte(a, B, box, fill=(k in ('mei', 'x')))
            im.save(f'{ASSETS}/{nm}_{k}.png'); rec.append(f'{nm}_{k} {box[0]} {box[1]}')
    # start-card inner pieces: question text on white, "Keep it" on the button
    a = np.array(Image.open(f'{SRC}/Screen-start.png').convert('RGB')).astype(float)
    Bw = np.full_like(a, 255.0)
    im = matte(a, Bw, (100, 1085, 900, 1185)); im.save(f'{ASSETS}/start_question.png'); rec.append('start_question 100 1085')
    btn = a[1418:1578, 150:200].mean(1)  # per-row button colour
    Bb = np.zeros_like(a); Bb[1418:1578] = btn[:, None, :]
    im = matte(a, Bb, (400, 1440, 806, 1556), floor=30); im.save(f'{ASSETS}/start_keep.png'); rec.append('start_keep 400 1440')
    print('button colour rows', btn[5], btn[80], btn[150])
    open(f'{ASSETS}/layers.txt', 'w').write('\n'.join(rec) + '\n')

if __name__ == '__main__':
    main()
