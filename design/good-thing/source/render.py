"""render the whole take to PNG frames and encode. python3 render.py outdir [step]"""
import sys, os, subprocess
sys.path.insert(0, '/home/user/w33/src')
from multiprocessing import Pool
import os, importlib; scene = importlib.import_module(os.environ.get("SCENE", "scene"))
from common import *

OUT = sys.argv[1]; STEP = int(sys.argv[2]) if len(sys.argv) > 2 else 1
os.makedirs(OUT + '/f', exist_ok=True)
N = int(round(scene.TOTAL * FPS))

def job(i):
    p = f'{OUT}/f/{i:04d}.png'
    if os.path.exists(p): return
    img = scene.render(i / FPS)
    img.save(p)

if __name__ == '__main__':
    idx = list(range(0, N, STEP))
    with Pool(4) as pool:
        for k, _ in enumerate(pool.imap_unordered(job, idx, chunksize=4)):
            if k % 60 == 0: print(k, '/', len(idx), flush=True)
    print('frames', len(idx))
