"""Mei rig: the user's 31 HomeRig parts, only moved, turned, scaled and swapped."""
import math
from dataclasses import dataclass, field
import skia
from common import *

PARTS = {}
def part(name):
    if name not in PARTS:
        PARTS[name] = load_img(f'{SRC}/mei-parts/HomeRig{name}.png')
    return PARTS[name]

FEET = (209.0, 512.0)
PIVOT = {
    'EarL': (140, 172), 'EarR': (300, 176), 'Tail': (352, 440), 'Arm': (340, 345),
    'ArmLHip': (150, 330), 'ArmLUp': (160, 345), 'ArmLOut': (165, 345), 'ArmLDown': (150, 330),
    'ArmLPoint': (150, 330), 'ArmLYawn': (165, 345),
}
PAW = {  # centre of the paw pad, art px
    'ArmLHip': (88, 398), 'ArmLUp': (74, 297), 'ArmLOut': (61, 339), 'ArmLDown': (80, 393),
    'ArmLPoint': (71, 410), 'ArmLYawn': (177, 305),
}
CHEEKS = [(132, 268), (292, 268)]  # where the drawn blush sits on BodyNoArm
FACE = (215, 245)

@dataclass
class Pose:
    x: float = 290.0          # where the anchor sits on the stage (pt)
    y: float = 700.0
    k: float = 0.36           # pt per art px
    sx: float = 1.0           # squash/stretch about the anchor
    sy: float = 1.0
    rot: float = 0.0          # degrees, + = counter-clockwise (stage y down, so we negate for skia)
    anchor: tuple = FEET      # art-px point placed at (x, y)
    earL: float = 0.0
    earR: float = 0.0
    tail: float = 0.0
    armL: str = 'ArmLHip'
    armLrot: float = 0.0
    armR: float = 0.0
    eyes: str = 'EyesOpen'
    mouth: str = 'MouthSmall'
    blush: float = 0.0        # extra soft pink on the cheeks, 0..1
    opacity: float = 1.0
    shadow: float = 1.0       # shadow opacity factor
    shadow_y: float = None    # floor y for the shadow (pt); None = no separate floor
    shadow_scale: float = 1.0
    light: float = 0.0        # warm lantern light on the fur, 0..1
    light_from: tuple = (150.0, 560.0)   # stage point the light comes from
    light_col: str = '#FFE6C4'
    cool: float = 0.0         # evening shade on the fur (0..1), drawn before the light
    armLB: str = None         # v3: a second left arm crossfading in (swap without a jump)
    armLBrot: float = 0.0
    armLB_a: float = 0.0

def mei_matrix(p: Pose):
    m = skia.Matrix()
    m.preTranslate(p.x, p.y)
    m.preRotate(-p.rot)
    m.preScale(p.k * p.sx, p.k * p.sy)
    m.preTranslate(-p.anchor[0], -p.anchor[1])
    return m

def art_to_stage(p: Pose, pt):
    return tuple(mei_matrix(p).mapXY(pt[0], pt[1]))

def _rot_about(canvas, piv, deg):
    canvas.translate(piv[0], piv[1]); canvas.rotate(-deg); canvas.translate(-piv[0], -piv[1])

def paw_stage(p: Pose):
    """stage point of the left paw pad, with the arm's own rotation."""
    px, py = PAW[p.armL]; pv = PIVOT[p.armL]
    a = math.radians(-p.armLrot)
    dx, dy = px - pv[0], py - pv[1]
    rx = pv[0] + dx * math.cos(a) - dy * math.sin(a)
    ry = pv[1] + dx * math.sin(a) + dy * math.cos(a)
    return art_to_stage(p, (rx, ry))

def draw_mei(canvas, p: Pose, between=None, floor_shadow=True):
    """Draw Mei. `between(canvas)` is called between the right arm and the left arm (for a held string)."""
    if p.opacity <= 0.001: return
    # floor shadow (drawn separately so it stays on the floor while Mei hops)
    if floor_shadow and p.shadow > 0.001:
        canvas.save()
        sy = p.shadow_y if p.shadow_y is not None else p.y
        canvas.translate(p.x, sy)
        canvas.scale(p.k * p.shadow_scale * max(p.sx, 0.8), p.k * p.shadow_scale)
        canvas.translate(-FEET[0], -FEET[1])
        sp = paint(); sp.setAlphaf(clamp(p.shadow * p.opacity))
        canvas.drawImage(part('Shadow'), 0, 0, SAMP_L, sp)
        canvas.restore()
    canvas.saveLayer(None, paint(alpha=p.opacity))
    canvas.save()
    canvas.concat(mei_matrix(p))
    def img(name, deg=0.0, piv=None):
        if deg and piv:
            canvas.save(); _rot_about(canvas, piv, deg)
            canvas.drawImage(part(name), 0, 0, SAMP); canvas.restore()
        else:
            canvas.drawImage(part(name), 0, 0, SAMP)
    img('Tail', p.tail, PIVOT['Tail'])
    img('EarL', p.earL, PIVOT['EarL'])
    img('EarR', p.earR, PIVOT['EarR'])
    img('BodyNoArm')
    img(p.eyes)
    img(p.mouth)
    if p.blush > 0.001:
        for cx, cy in CHEEKS:
            sh = skia.GradientShader.MakeRadial((cx, cy), 30, [hexc('#FF8FB0', int(200 * clamp(p.blush))), hexc('#FF8FB0', 0)], [0, 1])
            canvas.drawCircle(cx, cy, 30, skia.Paint(Shader=sh, AntiAlias=True))
    img('Arm', p.armR, PIVOT['Arm'])
    canvas.restore()
    if between: between(canvas)
    canvas.save(); canvas.concat(mei_matrix(p))
    if p.armLB and p.armLB_a > 0.001:
        canvas.saveLayer(None, paint(alpha=1 - p.armLB_a)); img(p.armL, p.armLrot, PIVOT[p.armL]); canvas.restore()
        canvas.saveLayer(None, paint(alpha=p.armLB_a)); img(p.armLB, p.armLBrot, PIVOT[p.armLB]); canvas.restore()
    else:
        img(p.armL, p.armLrot, PIVOT[p.armL])
    canvas.restore()
    # evening shade on the fur (source-atop inside Mei's layer), so the lantern's light shows against it
    if p.cool > 0.001:
        cp = skia.Paint(Color=hexc('#4F66D8', int(255 * 0.09 * clamp(p.cool))), BlendMode=skia.BlendMode.kSrcATop)
        canvas.drawRect(skia.Rect(-W, -H, 2 * W, 3 * H), cp)
    # warm light on the fur: source-atop inside Mei's layer
    if p.light > 0.001:
        lx, ly = p.light_from
        c = hexc(p.light_col) & 0x00FFFFFF
        a = clamp(p.light)
        sh = skia.GradientShader.MakeRadial((lx, ly), 240,
              [c | (int(255 * 0.62 * a) << 24), c | (int(255 * 0.40 * a) << 24), c | (int(255 * 0.14 * a) << 24), c],
              [0, 0.40, 0.70, 1])
        lp = skia.Paint(Shader=sh, BlendMode=skia.BlendMode.kSrcATop)
        canvas.drawRect(skia.Rect(-W, -H, 2 * W, 3 * H), lp)
    canvas.restore()
