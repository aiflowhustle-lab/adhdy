"""v4: export the new pictures (transparent PNG at 3x, no words)."""
import sys, os
sys.path.insert(0, '/home/user/w33/src')
import scene4 as scene
import flower as FL
from flower import FState
import lantern as LN
from common import *

OUT = sys.argv[1]
os.makedirs(OUT + '/parts', exist_ok=True); os.makedirs(OUT + '/stills', exist_ok=True)

def save_surface(w_pt, h_pt, draw, name):
    surf = skia.Surface(int(round(w_pt * S)), int(round(h_pt * S)))
    cv = surf.getCanvas(); cv.clear(skia.ColorTRANSPARENT); cv.scale(S, S)
    draw(cv)
    surf.makeImageSnapshot().save(f'{OUT}/parts/{name}')

def head(**kw):
    st = FState(scale=scene.HEAD_S, paper=CREAM, cut=1, tint=1, veins=1, **kw)
    return st

def head_pic(st, name, w=240, h=220, bottom=(120, 200)):
    def d(cv):
        s = FState(**st.__dict__)
        s.cx, s.cy = 0.0, 0.0
        FL.place_on(s, bottom)
        FL.draw_flower_head(cv, s)
    save_surface(w, h, d, name)

def whole_plant(open_, name):
    def d(cv):
        dd = dict(grow=1.0, calyx=1.0, leaf=(1.0, 1.0), stretch=0.0, glow=1.0 if open_ else 0.0, bend=0.0, top_extra=0.0,
                  flap=(0.0, 0.0), base=(120.0, 300.0))
        st = head(rx=-20.0 if open_ else -4.0, bloom=1.0 if open_ else 0.0, warm=1.0 if open_ else 0.0, heart=1.0 if open_ else 0.0)
        FL.place_on(st, (120.0, 300.0 - scene.STEM_L))
        dd['head'] = st
        if open_:
            hx, hy, _ = FL.axis_point(st, FL.hinge_y(st))
            LN.draw_glow(cv, hx, hy, 0.6, radius=110 * st.scale)
        scene.draw_plant_parts(cv, dd)
    save_surface(240, 310, d, name)

if __name__ == '__main__':
    head_pic(head(rx=-4.0), 'flower-bud-closed.png')
    head_pic(head(rx=-14.0, bloom=0.5, warm=0.5, heart=0.5), 'flower-half-open.png')
    head_pic(head(rx=-24.0, bloom=1.0, warm=1.0, heart=1.0), 'flower-open.png')
    whole_plant(False, 'plant-closed.png')
    whole_plant(True, 'plant-open.png')
    # paper sheet for the 3D mesh, no words: 366 x 140 pt, five petals cut into the top, veins
    st = head(); st.words = []
    FL._make_texture(st).save(f'{OUT}/parts/petal-sheet-texture.png')
    # the flower's heart (draw squashed by the view tilt)
    def hc(cv):
        s = head(heart=1.0, rx=78.0); s.scale = scene.HEAD_S
        FL.draw_heart_core(cv, s, 30, 30)
    save_surface(60, 60, hc, 'flower-heart.png')
    save_surface(50, 40, lambda cv: FL.draw_calyx(cv, 25, 28, 0.0, scene.HEAD_S * 0.95, 1.0, 1.0), 'calyx.png')
    for (tt, side, ang, ln, wd), nm in zip(scene.LEAVES, ('leaf-right.png', 'leaf-left.png')):
        save_surface(40, 64, lambda cv, ln=ln, wd=wd: FL.draw_leaf(cv, 20, 60, 0.0, 1.0, 1.0, 1.0, ln, wd), nm)
    def stem(cv):
        P = FL.stem_curve((12.0, 96.0), (12.0, 96.0 - scene.STEM_L), 0.0, 0.0)
        FL.draw_stem(cv, P, 1.0, 1.0, 1.0)
    save_surface(24, 102, stem, 'stem.png')
    save_surface(24, 24, lambda cv: scene.draw_seed(cv, 12, 12), 'seed.png')
    save_surface(90, 24, lambda cv: scene.draw_mound(cv, 45, 18, 1.0), 'mound.png')
    # hills: one band per depth, 402 pt wide at the widest shot, 200 pt tall
    for (d, hh, wl, ph, col) in scene.HILLS:
        def hill(cv, d=d, hh=hh, wl=wl, ph=ph, col=col):
            p = skia.Path(); p.moveTo(0, 200)
            for j in range(81):
                x = 402 * j / 80
                y = 200 - 140 + (hh - hh * (0.55 + 0.30 * math.sin(x * 2.4 / wl + ph) + 0.15 * math.sin(x * 2.4 / (wl * 0.43) + 2 * ph)))
                p.lineTo(x, y)
            p.lineTo(402, 200); p.close()
            cv.drawPath(p, paint(col))
            rp = paint(PERI2, alpha=0.55); rp.setStyle(skia.Paint.kStroke_Style); rp.setStrokeWidth(2.0)
            cv.drawPath(p, rp)
        save_surface(402, 200, hill, f'hill-depth-{str(d).replace(".", "_")}.png')
    def lom(cv):
        c = '#FFE6C4'
        sh = skia.GradientShader.MakeRadial((240, 240), 240, [hexc(c, int(255 * 0.62)), hexc(c, int(255 * 0.40)), hexc(c, int(255 * 0.14)), hexc(c, 0)], [0, 0.40, 0.70, 1])
        cv.drawCircle(240, 240, 240, skia.Paint(Shader=sh, AntiAlias=True))
    save_surface(480, 480, lom, 'light-on-mei.png')
    save_surface(300, 70, lambda cv: LN.draw_floor_pool(cv, 150, 35, 1.0, w=150), 'light-floor.png')
    save_surface(260, 260, lambda cv: LN.draw_glow(cv, 130, 130, 1.0, radius=130), 'glow.png')
    def heart(cv):
        g = skia.GradientShader.MakeRadial((24, 24), 24, [hexc('#FFB9CB', 200), hexc('#FFB9CB', 0)], [0, 1])
        cv.drawCircle(24, 24, 24, skia.Paint(Shader=g, AntiAlias=True))
        cv.save(); cv.translate(24, 24)
        cv.drawPath(scene.heart_path(30), paint('#FF8FB0')); cv.drawPath(scene.heart_path(30 * 0.55), paint('#FFD3DF'))
        cv.restore()
    save_surface(48, 48, heart, 'heart.png')
    def haze(cv):
        g = skia.GradientShader.MakeRadial((100, 100), 100, [hexc(PERI2, int(255 * 0.22)), hexc(PERI2, 0)], [0, 1])
        cv.drawCircle(100, 100, 100, skia.Paint(Shader=g, AntiAlias=True))
    save_surface(200, 200, haze, 'sky-haze.png')
    surf = skia.Surface(W * S, H * S); cv = surf.getCanvas(); cv.scale(S, S)
    cols = []; ys = list(range(0, 875, 46))
    for y in ys:
        eve = [(0, '#4F66D8'), (520, '#5D78E6'), (874, '#7894F4')]
        for (a, ca), (b, cb) in zip(eve, eve[1:]):
            if a <= y <= b: ce = rgb(ca) + (rgb(cb) - rgb(ca)) * (y - a) / (b - a); break
        cols.append(skia.Color(*[int(round(v)) for v in ce]))
    sh_ = skia.GradientShader.MakeLinear([(0, 0), (0, H)], cols, [y / H for y in ys])
    cv.drawRect(skia.Rect(0, 0, W, H), skia.Paint(Shader=sh_))
    surf.makeImageSnapshot().save(f'{OUT}/parts/sky-evening.png')
    # v4 extras: paper grain tile, a cloud, grass tufts
    FL.grain_image().save(f'{OUT}/parts/paper-grain-tile.png')
    def cloud(cv):
        p = scene.cloud_path(300.0)
        cv.save(); cv.translate(160, 70)
        g = skia.GradientShader.MakeLinear([(0, -105), (0, 0)], [hexc('#9AB0F7'), hexc('#7F98F2')], [0, 1])
        cv.drawPath(p, skia.Paint(AntiAlias=True, Shader=g))
        rp = paint('#BDCBFA', alpha=0.45); rp.setStyle(skia.Paint.kStroke_Style); rp.setStrokeWidth(1.0); cv.drawPath(p, rp)
        cv.restore()
    save_surface(320, 80, cloud, 'cloud.png')
    save_surface(80, 30, lambda cv: scene.draw_tufts(cv, 36, 26, 1.0), 'grass-tufts.png')
    save_surface(W, H, lambda cv: scene.draw_vignette(cv, scene.L + 1.0), 'vignette.png')
    print('parts done')
