import sys; sys.path.insert(0, '/home/user/w33/src')
import scene4 as scene
from common import *
OUT = sys.argv[1]
LONG = 'Called the dentist at last, then walked home slowly and watched the sky go pink.'
def clear():
    for f in (scene.plant, scene.mei_core, scene.word_layouts, scene.old_plant):
        f.cache_clear()
def shot(name, T, text=scene.TEXT, n_old=12):
    scene.CFG['text'] = text; scene.CFG['n_old'] = n_old; clear()
    scene.render(T).save(f'{OUT}/stills/{name}')
if __name__ == '__main__':
    shot('1-card-half-turned-into-bud.png', 0.84)
    shot('2-mei-reading.png', 1.93)
    shot('3-the-sneeze.png', scene.L + 1.99)
    shot('4-garden-with-12-flowers.png', scene.L + 4.30)
    shot('5-garden-very-first-good-thing.png', scene.L + 4.30, n_old=0)
    shot('6-eighty-letter-good-thing.png', 1.93, text=LONG)
    shot('extra-80-letters-open.png', scene.L + 1.0, text=LONG)
    shot('extra-bloom.png', scene.L + 0.80)
    shot('extra-end-very-first-good-thing.png', scene.END, n_old=0)
    shot('extra-garden-3-flowers.png', scene.L + 4.30, n_old=3)
