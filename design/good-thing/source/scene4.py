"""Mei Pack 33 v4 (v3 with more depth and detail in the art): "Good thing" flower. The card becomes a paper bud, the Keep it button becomes its seed and stem,
Mei helps it bloom, sneezes at it, and the camera pulls back on a garden of good things that open one by one.
frame(T) draws one frame; everything is a pure function of T."""
import math, functools, copy
import numpy as np
import skia
from common import *
from rig import Pose, draw_mei, paw_stage, art_to_stage, mei_matrix, PIVOT, PAW, FEET
import lantern as LN
import flower as FL
FL.DETAIL = 1
from flower import FState

# ---------------- timing ----------------
T1 = 2.6
LOOP = 6.0
L = T1 + LOOP
P3 = 6.45
END = L + P3
HOLD = 0.4
TOTAL = END + HOLD
E0 = 0.45           # the ending runs this much later than in the lantern versions (the sneeze beat)

FLOOR = 650.0
MX = 282.0
K_MEI = 0.40
CARD_C = (201.0, 444.0)
BASE = (140.0, FLOOR)        # where the seed lands and the stem stands
STEM_L = 90.0                # stem length (base -> bottom of the bud)
HEAD_S = 0.92                # head scale

TEXT = 'The sun came out'
CFG = {'text': TEXT, 'n_old': 12, 'coat': 'white'}

def LP(T): return T - L

# ---------------- camera (zoom about the screen point A; layers at depth d) ----------------
A = (201.0, 290.0)
CAM0 = (201.0, 290.0)
WIDE = (2.3, 209.0, -63.0)    # Dc, cam x, cam y at the widest

WIDE_FIRST = (1.75, 205.0, 60.0)   # the very first good thing: a smaller pull-back, the flower stays the star

def camera(T):
    lam = LP(T)
    WIDE = globals()['WIDE'] if CFG['n_old'] > 0 else WIDE_FIRST
    if lam < 2.55: return 1.0, CAM0[0], CAM0[1]
    if lam < 3.55:
        k = eio_sine(seg(lam, 2.55, 3.55))
        return lerp(1.0, WIDE[0], k), lerp(CAM0[0], WIDE[1], k), lerp(CAM0[1], WIDE[2], k)
    if lam < 4.55:
        k = eio_sine(seg(lam, 3.55, 4.55))
        return WIDE[0] - 0.12 * k, WIDE[1], WIDE[2] + 6 * k
    k = eio_cubic(seg(lam, 4.55, 5.25))
    return lerp(WIDE[0] - 0.12, 1.0, k), lerp(WIDE[1], CAM0[0], k), lerp(WIDE[2] + 6, CAM0[1], k)

def layer_scale(Dc, d):
    q = Dc + d - 1.0
    return 1.0 / q if q > 0.05 else 20.0

def to_screen(T, P, d=1.0):
    Dc, cx, cy = camera(T)
    s = layer_scale(Dc, d)
    return A[0] + (P[0] - cx) * s, A[1] + (P[1] - cy) * s, s

def apply_layer(canvas, T, d=1.0):
    Dc, cx, cy = camera(T)
    s = layer_scale(Dc, d)
    canvas.translate(A[0] - cx * s, A[1] - cy * s); canvas.scale(s, s)
    return s

def evening(T):
    lam = LP(T)
    e = eio_cubic(seg(T, 0.0, 0.9))
    if lam > 3.5:
        e = 1 - 0.42 * eio_sine(seg(lam, 3.5, 4.9))          # the garden's light brings the morning back a little
    if lam > 5.70:
        e = 0.58 * (1 - eio_cubic(seg(lam, 5.80, 6.40)))
    return e

# ---------------- arm helpers ----------------
def _paw_vec(part, rot):
    px, py = PAW[part]; pv = PIVOT[part]
    a = math.radians(-rot); dx, dy = px - pv[0], py - pv[1]
    return pv[0] + dx * math.cos(a) - dy * math.sin(a), pv[1] + dx * math.sin(a) + dy * math.cos(a)

def match_rot(pfrom, rfrom, pto):
    tx, ty = _paw_vec(pfrom, rfrom)
    f = lambda r: (lambda q: (q[0] - tx) ** 2 + (q[1] - ty) ** 2)(_paw_vec(pto, r))
    best = min(range(-180, 181), key=f)
    lo, hi = best - 1.0, best + 1.0
    for _ in range(30):
        m1, m2 = lo + (hi - lo) / 3, hi - (hi - lo) / 3
        if f(m1) < f(m2): hi = m2
        else: lo = m1
    return (lo + hi) / 2

UP_FROM_HIP = match_rot('ArmLHip', 0, 'ArmLUp')
ASK = 14.0
OUT_FROM_UP = match_rot('ArmLUp', ASK, 'ArmLOut')
OUT_FROM_HIP = match_rot('ArmLHip', 0, 'ArmLOut')

def aim_rot(pose, part, target):
    best, bd = 0, 1e9
    for r in np.arange(-120, 120, 1.0):
        p = copy.copy(pose); p.armL = part; p.armLrot = float(r)
        x, y = paw_stage(p); d = (x - target[0]) ** 2 + (y - target[1]) ** 2
        if d < bd: bd, best = d, float(r)
    return best

# ---------------- the plant ----------------
def head_base_state():
    return FState(cx=BASE[0], cy=BASE[1] - STEM_L - 60, scale=HEAD_S, rx=-4.0, paper=CREAM, cut=1, tint=1, veins=1)

def _bud_target():
    st = head_base_state()
    FL.place_on(st, (BASE[0], BASE[1] - STEM_L))
    return st.cx, st.cy
BUD_C = _bud_target()

BOOP_PT = (BUD_C[0] + 46, BUD_C[1] + 24)
PAT_PT = (BASE[0] + 50, BASE[1] - 58)     # near the right leaf's tip
AIM_BOOP = aim_rot(Pose(x=MX - 6, y=FLOOR, k=K_MEI, rot=3.0), 'ArmLOut', BOOP_PT)
AIM_PAT = aim_rot(Pose(x=MX - 12, y=FLOOR, k=K_MEI, rot=8.0), 'ArmLOut', PAT_PT)

def idle_tau(T): return T - T1

@functools.lru_cache(maxsize=4096)
def plant(T):
    """the hero plant at time T (stage pt, before the camera): dict of stem and leaves, plus the head FState."""
    text = CFG['text']
    lam = LP(T)
    tau = idle_tau(T)
    e = evening(T)
    d = dict(seed=None, mound=0.0, grow=0.0, bend=0.0, top_extra=0.0, leaf=(0.0, 0.0), flap=(0.0, 0.0),
             calyx=0.0, stretch=0.0, glow=0.0, base=BASE)
    st = FState(cx=CARD_C[0], cy=CARD_C[1], words=words_at(T, text), paper=CREAM, cool=0.6 * e, scale=1.0)
    # ---- part 1: card -> bud, button -> seed -> stem
    if T < 1.30:
        t = T
        lift = eout_cubic(seg(t, 0.06, 0.50))
        breath = 0.035 * bump(t, 0.50, 0.80)
        st.scale = 1.0 + 0.05 * lift - breath + (HEAD_S - 1.0) * eio_cubic(seg(t, 0.80, 1.18))
        st.sheet_h = lerp(204.0, FL.SHEET_H_B, eio_cubic(seg(t, 0.50, 0.74)))
        st.curl = eio_cubic(seg(t, 0.60, 0.98))
        st.swell = spring(t - 0.80, 2.1, 6.5) if t > 0.80 else 0.0
        st.scale += 0.04 * bump(t, 0.82, 1.22)
        st.corner = lerp(32.0, 0.0, eio_cubic(seg(t, 0.55, 0.90)))
        st.cut = eio_cubic(seg(t, 0.62, 0.95))
        st.tint = eio_cubic(seg(t, 0.70, 1.05))
        st.veins = eio_cubic(seg(t, 0.78, 1.10))
        st.rx = keys(t, [(0.06, 0.0), (0.50, 8.0), (0.95, 2.0), (1.25, -4.0)])
        st.ry = keys(t, [(0.06, 0.0), (0.50, -11.0), (0.80, -5.0), (1.05, 0.0)])
        st.rz = keys(t, [(0.06, 0.0), (0.50, -1.5), (1.0, 0.0)])
        st.outline = eio_cubic(seg(t, 0.66, 0.90))
        st.paper = mix('#FFFFFF', CREAM, eio_cubic(seg(t, 0.60, 0.92)))
        st.shimmer = bump(t, 0.76, 1.40)
        st.field_a = 1 - eio_cubic(seg(t, 0.14, 0.46))
        # where it would sit on the stem
        tgt = copy.copy(st); tgt.cx, tgt.cy = 0.0, 0.0
        FL.place_on(tgt, (BASE[0], BASE[1] - STEM_L))
        k = eio_cubic(seg(t, 0.55, 1.20))
        st.cx = lerp(CARD_C[0], tgt.cx, k)
        st.cy = lerp(lerp(CARD_C[1], 432.0, lift), tgt.cy, k)
    else:
        st.scale = HEAD_S + 0.04 * bump(T, 0.82, 1.22)
        st.swell = spring(T - 0.80, 2.1, 6.5)
        st.rx = -4.0
        st.shimmer = bump(T, 0.76, 1.40)
    # seed: the button shrinks to a bead, drops and lands in the ground
    if 0.42 <= T < 0.95:
        lf = eout_cubic(seg(0.42, 0.06, 0.50))
        sy0 = lerp(CARD_C[1], 432.0, lf) + (495.2 - CARD_C[1]) * (1.0 + 0.05 * lf)
        k = ein_quad(seg(T, 0.42, 0.78))
        sx = lerp(201.0, BASE[0], eio_sine(seg(T, 0.42, 0.78)))
        sy = lerp(sy0, BASE[1] - 6, k) - 18 * math.sin(math.pi * seg(T, 0.42, 0.78)) * 0.6
        if T >= 0.78:
            sy = BASE[1] - 6 + 9 * eout_cubic(seg(T, 0.80, 0.92))
        d['seed'] = (sx, sy, 1.0 - seg(T, 0.86, 0.94))
    if T >= 0.78:
        d['mound'] = spring(T - 0.78, 2.6, 7.0)
    d['grow'] = eout_cubic(seg(T, 0.92, 1.20))
    d['calyx'] = spring(T - 1.12, 3.0, 7.0) if T > 1.12 else 0.0
    d['leaf'] = (spring(T - 1.30, 2.4, 6.0) if T > 1.30 else 0.0, spring(T - 1.20, 2.4, 6.0) if T > 1.20 else 0.0)
    # the bud settles onto its stem
    if T >= 1.20:
        d['stretch'] = -4.0 * wob(T - 1.20, 2.2, 6.5, 1.0)
    # ---- idle sway (periodic over the loop)
    env = eio_cubic(seg(T, 1.40, 2.10))
    d['bend'] = env * 2.2 * math.sin(2 * math.pi * tau / 6.0)
    d['top_extra'] = env * 2.0 * math.sin(2 * math.pi * tau / 3.0 + 0.7)
    st.spin = env * 4.0 * math.sin(2 * math.pi * tau / 6.0 + 1.0)
    fl_l = env * 3.0 * math.sin(2 * math.pi * tau / 3.0 + 0.3)
    fl_r = env * 3.0 * math.sin(2 * math.pi * tau / 3.0 + 1.6)
    # the pat on the leaf in the loop
    if T1 <= T < L + 0.6:
        tt = (T - T1) % LOOP if T < L else (T - T1)
        w = wob(tt - 3.52, 1.6, 3.2)
        fl_r += -18 * w; d['bend'] += 3.0 * w; st.spin += 6 * w
    # ---- part 3
    if lam >= 0:
        w = wob(lam - 0.22, 1.4, 3.2)
        d['bend'] += -3.5 * w; d['top_extra'] += -5 * w; st.spin += 8 * w
        # gathers itself
        g = bump(lam, 0.30, 0.62)
        st.sx = 1 + 0.06 * g; st.sy = 1 - 0.08 * g
        d['top_extra'] += 1.6 * math.sin(2 * math.pi * 13 * lam) * bump(lam, 0.36, 0.60)
        st.shimmer = 0.9 * bump(lam, 0.30, 0.75)
        # bloom
        b = [spring(lam - 0.58 - 0.03 * kk, 1.7, 5.0) if lam > 0.58 + 0.03 * kk else 0.0 for kk in (3, 1, 4, 0, 2)]
        st.petal_b = tuple(b)
        bm = sum(b) / 5
        st.rx = lerp(-4.0, -24.0, eio_cubic(seg(lam, 0.58, 0.98)))
        st.warm = eio_cubic(seg(lam, 0.60, 1.00))
        st.heart = eio_cubic(seg(lam, 0.66, 1.05))
        st.word_glow = eio_cubic(seg(lam, 0.62, 0.95))
        st.word_col = mix('#2F3550', INK_BLUE, st.word_glow)
        d['glow'] = st.warm
        d['stretch'] += 9 * bump(lam, 0.58, 0.86)
        wl = wob(lam - 0.60, 2.0, 4.5)
        fl_l += 16 * wl; fl_r += -16 * wl
        # bow to Mei
        bow = eio_cubic(seg(lam, 1.05, 1.42)) - eio_cubic(seg(lam, 1.93, 1.99))
        sneeze = 0.0
        if lam >= 1.93:
            if lam < 2.06:
                sneeze = -24 * eout_cubic(seg(lam, 1.95, 2.06))
            else:
                dd = lam - 2.06
                sneeze = -24 * math.exp(-3.6 * dd) * math.cos(2 * math.pi * 1.35 * dd)
        d['bend'] += 3 * bow + sneeze
        d['top_extra'] += 10 * bow + 0.7 * sneeze
        st.spin += -6 * bow
        if lam >= 1.95:
            dd = lam - 1.95
            st.flutter = 20 * math.exp(-3.0 * dd) * seg(lam, 1.95, 1.99); st.flutter_t = dd
            fl_l += -22 * math.exp(-3.4 * dd) * math.sin(2 * math.pi * 2.4 * dd)
            fl_r += -26 * math.exp(-3.4 * dd) * math.sin(2 * math.pi * 2.4 * dd + 0.4)
            st.petal_b = tuple(bb + 0.10 * math.exp(-4 * dd) * math.sin(2 * math.pi * 3.0 * dd + kk) for kk, bb in enumerate(st.petal_b))
        # a soft breath while it holds its pose for the camera
        st.cool = 0.6 * e * (1 - 0.7 * st.warm)
    d['flap'] = (fl_l, fl_r)
    # ---- place the head on the stem
    if T >= 1.20:
        top = stem_top(d)
        st.rz += d['bend'] * 1.5 + d['top_extra']
        st.cx, st.cy = 0.0, 0.0
        FL.place_on(st, top)
    d['head'] = st
    return d

def stem_top(d):
    a = math.radians(d['bend'])
    Ls = STEM_L + d['stretch']
    return BASE[0] + Ls * math.sin(a), BASE[1] - Ls * math.cos(a)

def stem_bez(d, s=1.0, base=None):
    base = base or d.get('base', BASE)
    a = math.radians(d['bend'])
    Ls = (STEM_L + d['stretch'])
    top = (base[0] + Ls * math.sin(a), base[1] - Ls * math.cos(a))
    return FL.stem_curve(base, top, d['bend'] * 1.5 + d['top_extra'], 0.0)

LEAVES = ((0.40, 1, 64, 60.0, 27.0), (0.62, -1, -50, 46.0, 23.0))   # t on the stem, side, angle from the stem, length, width

def draw_plant_parts(canvas, d, head_fn=None, s=1.0, alpha=1.0):
    """leaves, stem, calyx and head (in plant space)."""
    P = stem_bez(d)
    grow = d['grow']
    # leaves (behind the stem)
    for i, (tt, side, ang, ln, wd) in enumerate(LEAVES):
        k = d['leaf'][0 if side < 0 else 1]
        if k <= 0.01 or grow < tt: continue
        x, y, tang = FL.bez(P, tt)
        fl = d['flap'][0 if side < 0 else 1]
        FL.draw_leaf(canvas, x, y, tang + ang + fl * side * -1, k, 1.0, alpha, ln, wd)
    FL.draw_stem(canvas, P, grow, 1.0, alpha)
    st = d['head']
    if d['calyx'] > 0.01:
        bx, by, _ = FL.bottom_point(st)
        FL.draw_calyx(canvas, bx, by, st.rz, st.scale * 0.95, d['calyx'], alpha)
    if head_fn: head_fn(canvas, st)
    else: FL.draw_flower_head(canvas, st)

# ---------------- words ----------------
@functools.lru_cache(maxsize=8)
def word_layouts(text):
    a = LN.card_layout(text, *CARD_C)
    b, sz, n = FL.flower_layout(text)
    return a, b

def words_at(T, text):
    a, b = word_layouts(text)
    out = []
    for i, (wa, wb) in enumerate(zip(a, b)):
        st = 0.48 + 0.03 * i
        ky = eout_cubic(seg(T, st, st + 0.24))
        kx = eio_cubic(seg(T, 0.53, 0.82))
        ks = eio_cubic(seg(T, st - 0.02, st + 0.22))
        out.append((wa[0], lerp(wa[1], wb[1], kx), lerp(wa[2], wb[2], ky), lerp(wa[3], wb[3], ks)))
    return out

# ---------------- Mei ----------------
def breathe(T):
    tau = idle_tau(T)
    env = eio_cubic(seg(T, 1.95, 2.45))
    return env * 0.010 * math.sin(2 * math.pi * tau / 1.5)

def _hop(T, t0, t1, x0, x1, h):
    k = seg(T, t0, t1)
    return lerp(x0, x1, eio_sine(k)), FLOOR - h * math.sin(math.pi * k), math.sin(math.pi * k)

def _land(d, dt, a_y=0.085, a_x=0.05, f=3.0, z=8.0, amp=1.0):
    w = wob(dt, f, z, amp)
    d['sy'] *= 1 - a_y * w; d['sx'] *= 1 + a_x * w
    return w

def _blank():
    return dict(x=MX, y=FLOOR, rot=0.0, sx=1.0, sy=1.0, anchor=FEET, armL='ArmLHip', armLrot=0.0, armR=0.0,
                eyes='EyesOpen', mouth='MouthSmall', blush=0.0, light=0.0, light_from=BUD_C, shadow_y=FLOOR,
                shadow=1.0, opacity=1.0, k=K_MEI, earL=0.0, earR=0.0, tail=0.0, armLB=None, armLBrot=0.0, armLB_a=0.0)

@functools.lru_cache(maxsize=4096)
def mei_core(T):
    d = _blank()
    lam = LP(T)
    if T < T1: _part1(T, d)
    elif T < L: _loop(T - T1, d)
    else: _part3(lam, d)
    b = breathe(T)
    d['sy'] *= 1 + b; d['sx'] *= 1 - b * 0.5
    return d

def _part1(t, d):
    if t < 1.18:
        d['x'] = 480.0
    elif t < 1.40:
        x, y, s = _hop(t, 1.18, 1.40, 480, 392, 30)
        d['x'], d['y'] = x, y; d['sy'] = 1 + 0.06 * s; d['sx'] = 1 - 0.03 * s
    elif t < 1.47:
        d['x'] = 392; _land(d, t - 1.40, 0.10, 0.06, 3.4, 9)
    elif t < 1.72:
        x, y, s = _hop(t, 1.47, 1.72, 392, MX, 38)
        d['x'], d['y'] = x, y; d['sy'] = 1 + 0.07 * s; d['sx'] = 1 - 0.035 * s
        d['sy'] *= 1 - 0.07 * wob(t - 1.40, 3.4, 9)
    else:
        d['x'] = MX; w = _land(d, t - 1.72, 0.11, 0.065, 2.8, 7.0, 1.2)
        d['armLrot'] = 6 * w; d['armR'] = -3 * w
    d['shadow'] = 1 - 0.35 * (FLOOR - d['y']) / 40.0
    d['rot'] = keys(t, [(1.76, 0.0), (1.96, 7.0), (2.14, 4.0), (2.40, 2.0)])
    d['x'] -= 6 * keys(t, [(1.76, 0.0), (1.96, 1.0), (2.14, 0.7), (2.40, 0.0)])
    if 1.72 <= t < 1.78: d['eyes'] = 'EyesClosed'
    elif 1.78 <= t < 2.02: d['eyes'] = 'EyesLookL'
    elif 2.02 <= t < 2.22: d['eyes'] = 'EyesHappy'; d['mouth'] = 'MouthW'
    d['blush'] = keys(t, [(2.0, 0.0), (2.2, 1.0), (2.35, 1.0), (2.6, 0.55)])
    if t >= 2.26:
        k = seg(t, 2.26, 2.52)
        d['armL'] = 'ArmLUp'
        d['armLrot'] = lerp(UP_FROM_HIP, ASK, eio_cubic(k)) + 4 * wob(t - 2.52, 2.4, 6)

def _loop(tau, d):
    tau = tau % LOOP
    d['blush'] = 0.55 + 0.45 * bump(tau, 2.10, 3.10)
    if tau < 0.45:
        d['armL'] = 'ArmLUp'; d['armLrot'] = lerp(ASK, UP_FROM_HIP, eio_cubic(seg(tau, 0.0, 0.45)))
    elif tau < 3.22:
        d['armL'] = 'ArmLHip'; d['armLrot'] = 4 * wob(tau - 0.45, 2.2, 6)
    elif tau < 3.86:
        d['armL'] = 'ArmLOut'
        d['armLrot'] = keys(tau, [(3.22, OUT_FROM_HIP), (3.42, AIM_PAT - 6), (3.52, AIM_PAT), (3.62, AIM_PAT - 4), (3.86, OUT_FROM_HIP)])
    elif tau < 5.30:
        d['armL'] = 'ArmLHip'; d['armLrot'] = 3 * wob(tau - 3.86, 2.2, 6)
    else:
        d['armL'] = 'ArmLUp'; d['armLrot'] = lerp(UP_FROM_HIP, ASK, eio_cubic(seg(tau, 5.30, 5.90)))
    sway = 3.5 * math.sin(2 * math.pi * (tau - 2.15) / 0.95) * bump(tau, 2.15, 3.05)
    d['rot'] = keys(tau, [(0.0, 2.0), (0.30, 2.0), (0.80, 4.0), (1.30, 4.0), (1.60, 0.0), (3.20, 0.0), (3.45, 8.0), (3.62, 8.0), (3.95, 0.0), (5.30, 0.0), (5.90, 2.0)]) + sway
    d['x'] = MX - 12 * keys(tau, [(3.20, 0.0), (3.45, 1.0), (3.62, 1.0), (3.95, 0.0)])
    e, m = 'EyesOpen', 'MouthSmall'
    if 0.30 <= tau < 1.30: e = 'EyesLookL'
    elif 1.30 <= tau < 1.38: e = 'EyesClosed'
    elif 2.15 <= tau < 3.05: e = 'EyesHappy'; m = 'MouthW'
    elif 3.05 <= tau < 3.52: e = 'EyesLookL'
    elif 3.52 <= tau < 4.05: e = 'EyesSparkle'; m = 'MouthO' if tau < 3.74 else 'MouthOpen'
    elif 4.70 <= tau < 4.78: e = 'EyesClosed'
    d['eyes'], d['mouth'] = e, m
    d['earR'] = 15 * math.sin(2 * math.pi * (tau - 5.0) / 0.17) * bump(tau, 5.0, 5.34)
    d['earL'] = 9 * math.sin(2 * math.pi * (tau - 1.85) / 0.2) * bump(tau, 1.85, 2.05)

def _part3(lam, d):
    d['x'] = MX
    # ---- boop (as in the lantern versions)
    d['rot'] = keys(lam, [(0.0, 2.0), (0.14, -6.0), (0.22, 3.0), (0.30, 2.5), (0.50, 0.0)])
    d['x'] = MX + keys(lam, [(0.0, 0.0), (0.14, 4.0), (0.22, -6.0), (0.30, -6.0), (0.55, 0.0)])
    d['armL'] = 'ArmLUp'; d['armLrot'] = ASK
    if 0.02 <= lam < 0.46:
        d['armL'] = 'ArmLOut'
        d['armLrot'] = keys(lam, [(0.02, OUT_FROM_UP), (0.14, OUT_FROM_UP + 30), (0.22, AIM_BOOP), (0.30, AIM_BOOP + 2), (0.46, OUT_FROM_UP)])
    elif 0.46 <= lam < 0.64:
        d['armLrot'] = lerp(ASK, UP_FROM_HIP, eio_cubic(seg(lam, 0.46, 0.64)))
    elif lam >= 0.64:
        d['armL'] = 'ArmLHip'; d['armLrot'] = 4 * wob(lam - 0.64, 2.2, 6)
    e, m = 'EyesOpen', 'MouthSmall'
    if 0.04 <= lam < 0.22: e, m = 'EyesSquint', 'MouthW'
    elif 0.22 <= lam < 0.36: e, m = 'EyesWide', 'MouthO'
    elif 0.36 <= lam < 0.58: e, m = 'EyesSparkle', 'MouthSmall'
    elif 0.58 <= lam < 0.72: e, m = 'EyesWide', 'MouthO'
    elif 0.72 <= lam < 1.20: e, m = 'EyesSparkle', 'MouthOpen'
    d['blush'] = 0.55 + 0.45 * seg(lam, 0.6, 0.9)
    # a happy little hop when it opens
    if 0.74 <= lam < 0.96:
        k = seg(lam, 0.74, 0.96)
        d['y'] = FLOOR - 13 * math.sin(math.pi * k); d['sy'] *= 1 + 0.05 * math.sin(math.pi * k); d['sx'] *= 1 - 0.025 * math.sin(math.pi * k)
    elif lam >= 0.96:
        _land(d, lam - 0.96, 0.10, 0.06, 3.0, 8.0)
    # ---- lean in and smell it
    lean = eio_cubic(seg(lam, 1.05, 1.38))
    if lam >= 1.05:
        d['rot'] = 7 * lean
        d['x'] = MX - 5 * lean
        if 1.22 <= lam < 1.55: e, m = 'EyesClosed', 'MouthSmall'
        d['sy'] *= 1 + 0.03 * bump(lam, 1.25, 1.55); d['sx'] *= 1 - 0.015 * bump(lam, 1.25, 1.55)
    # ---- ah... ah...
    if lam >= 1.55:
        d['rot'] = keys(lam, [(1.55, 7.0), (1.68, 0.0), (1.76, 2.0), (1.93, -5.0)])
        d['x'] = keys(lam, [(1.55, MX - 5), (1.68, MX - 3), (1.93, MX - 2)])
        d['sy'] = keys(lam, [(1.55, 1.0), (1.68, 1.05), (1.76, 1.03), (1.93, 1.08)])
        d['sx'] = 2 - d['sy'] ** 0.5 - 0.0
        e, m = 'EyesHalf', 'MouthO'
        d['earL'] = -6 * seg(lam, 1.6, 1.9); d['earR'] = 6 * seg(lam, 1.6, 1.9)
    # ---- choo!
    if lam >= 1.93:
        d['rot'] = keys(lam, [(1.93, -5.0), (1.99, 15.0), (2.12, 9.0), (2.35, 3.0), (2.62, 0.0)])
        d['x'] = keys(lam, [(1.93, MX - 2), (1.99, MX - 12), (2.30, MX - 6), (2.62, MX)])
        d['sy'] = keys(lam, [(1.93, 1.08), (1.99, 0.84), (2.12, 0.96), (2.30, 1.0)])
        d['sx'] = keys(lam, [(1.93, 0.96), (1.99, 1.09), (2.12, 1.02), (2.30, 1.0)])
        e, m = ('EyesSquint', 'MouthYawn') if lam < 2.14 else ('EyesHappy', 'MouthW')
        d['earL'] = -6 + 14 * eout_cubic(seg(lam, 1.93, 2.0)) - 8 * seg(lam, 2.0, 2.3)
        d['earR'] = 6 - 14 * eout_cubic(seg(lam, 1.93, 2.0)) + 8 * seg(lam, 2.0, 2.3)
        d['blush'] = 1.0
        # paw goes to her mouth (a crossfade between the two arm drawings, no jump), then down again
        if lam < 2.62:
            d['armL'] = 'ArmLHip'; d['armLrot'] = 0.0
            d['armLB'] = 'ArmLYawn'; d['armLB_a'] = seg(lam, 1.95, 2.02) * (1 - seg(lam, 2.58, 2.66))
            d['armLBrot'] = -6 * (1 - eout_cubic(seg(lam, 1.97, 2.12))) + 5 * math.sin(2 * math.pi * 5.0 * (lam - 2.14)) * bump(lam, 2.14, 2.56)
        else:
            d['armL'] = 'ArmLHip'; d['armLrot'] = 4 * wob(lam - 2.62, 2.2, 6)
        if 2.14 <= lam < 2.56:
            d['rot'] += 2.2 * math.sin(2 * math.pi * 6.0 * (lam - 2.14)) * bump(lam, 2.14, 2.56)
    if lam >= 2.62:
        e, m = 'EyesHappy', 'MouthW'
        if lam >= 2.95: e, m = 'EyesSparkle', 'MouthOpen'
        d['blush'] = lerp(1.0, 0.8, seg(lam, 2.6, 3.0))
    d['eyes'], d['mouth'] = e, m
    # light from the open flower
    pl = plant(L + lam)
    hx, hy, _ = FL.axis_point(pl['head'], FL.hinge_y(pl['head']))
    d['light_from'] = (hx, hy)
    d['light'] = 0.48 * pl['glow'] * (1 - 0.30 * seg(lam, 1.3, 2.0))
    # back in: one slow wink at you
    if lam >= 4.55 + E0 - 0.3:
        l2 = lam - E0
        if l2 < 4.62: e2, m2 = 'EyesOpen', 'MouthSmall'
        elif l2 < 4.95: e2, m2 = 'EyesHappy', 'MouthW'
        elif l2 < 5.28: e2, m2 = 'EyesWink', 'MouthW'
        else: e2, m2 = 'EyesHappy', 'MouthW'
        d['eyes'], d['mouth'] = e2, m2
    # settle into the finished screen
    if lam >= 5.75:
        k = seg(lam, 5.77, 6.25)
        ke = eio_cubic(k)
        d['x'] = lerp(MX, END_MEI[0], ke); d['y'] = lerp(FLOOR, END_MEI[1], ke) - 34 * math.sin(math.pi * k)
        d['k'] = lerp(K_MEI, END_MEI[2], ke)
        d['sy'] = 1 + 0.05 * math.sin(math.pi * k); d['sx'] = 1 - 0.025 * math.sin(math.pi * k)
        if lam >= 6.25: _land(d, lam - 6.25, 0.05, 0.03, 3.0, 9.0)
        d['shadow_y'] = d['y'] if lam >= 6.25 else lerp(FLOOR, END_MEI[1], ke)
        if lam >= 6.15: d['eyes'], d['mouth'] = 'EyesOpen', 'MouthSmall'
        d['rot'] = 0.0
        d['tail'] = -3.5 * ke
        d['light'] *= 1 - ke

END_MEI = (186.6, 280.4, 0.3148)

def mei_pose(T):
    d = mei_core(T)
    lagE, lagT = 0.07, 0.12
    dtv = 1 / 60
    vyE = (mei_core(T - lagE)['y'] - mei_core(T - lagE - dtv)['y']) / dtv if T > 0.2 else 0
    rotE = mei_core(T - 0.09)['rot'] - d['rot']
    vxT = (mei_core(T - lagT)['x'] - mei_core(T - lagT - dtv)['x']) / dtv if T > 0.2 else 0
    rotT = mei_core(T - 0.15)['rot'] - d['rot']
    vyE = clamp(vyE, -600, 600); vxT = clamp(vxT, -900, 900)
    ear = clamp(-0.022 * vyE, -12, 12)
    earL = d['earL'] + ear + 0.9 * rotE
    earR = d['earR'] - ear + 0.9 * rotE
    tau = idle_tau(T)
    idle = eio_cubic(seg(T, 2.0, 2.4))
    tail = d['tail'] + clamp(0.012 * vxT, -12, 12) + 1.2 * rotT + idle * 3.5 * math.sin(2 * math.pi * tau / 2.0)
    earL += idle * 1.5 * math.sin(2 * math.pi * tau / 3.0)
    earR += idle * 1.5 * math.sin(2 * math.pi * tau / 3.0 + 1.3)
    cool = evening(T) * (1 - 0.55 * clamp(d['light'] / 0.48))
    return Pose(cool=cool, x=d['x'], y=d['y'], k=d['k'], sx=d['sx'], sy=d['sy'], rot=d['rot'], anchor=d['anchor'],
                earL=earL, earR=earR, tail=tail, armL=d['armL'], armLrot=d['armLrot'], armR=d['armR'],
                eyes=d['eyes'], mouth=d['mouth'], blush=d['blush'], opacity=d['opacity'], shadow=d['shadow'],
                shadow_y=d['shadow_y'], light=d['light'], light_from=d['light_from'],
                armLB=d['armLB'], armLBrot=d['armLBrot'], armLB_a=d['armLB_a'])

# ---------------- the garden of good things kept ----------------
# (screen x at the widest shot, depth, plant size, words, hill side) - depth 1 = the hero's own ground
SLOTS = [
    (52, 0.35, 1.00, 'Ate a real breakfast'),
    (352, 0.12, 1.00, 'My sister called'),
    (150, 2.6, 1.05, None),
    (300, 1.7, 1.00, 'A long hot shower'),
    (380, 0.62, 0.95, 'Finished the laundry'),
    (70, 4.2, 1.00, None),
    (262, 2.6, 0.95, None),
    (345, 4.2, 1.10, None),
    (30, 1.7, 0.95, None),
    (200, 7.0, 1.00, None),
    (120, 7.0, 0.90, None),
    (390, 2.6, 1.00, None),
]
END_SLOTS = [(104.0, 283.0, 0.34), (46.0, 286.0, 0.22), (326.0, 285.0, 0.26), (368.0, 287.0, 0.19)]

def slot_world(i):
    sx, d, size, words = SLOTS[i]
    s = layer_scale(WIDE[0], d)
    return WIDE[1] + (sx - 201.0) / s, d, size, words

def hero_wide_screen():
    return to_screen(L + 3.55, (BUD_C[0], BUD_C[1]), 1.0)

def wave_t(i):
    x, d, size, w = slot_world(i)
    sx, sy, s = to_screen(L + 3.55, (x, FLOOR - 120 * size), d)
    hx, hy, _ = hero_wide_screen()
    return 3.45 + math.hypot(sx - hx, sy - hy) / 540.0

@functools.lru_cache(maxsize=4096)
def old_plant(i, T):
    """one old flower (plant space at its own depth: base at (x, FLOOR), its own size)."""
    x, d_, size, words = slot_world(i)
    lam = LP(T)
    t0 = wave_t(i)
    ph = 1.3 * i
    d = dict(grow=1.0, calyx=1.0, leaf=(1.0, 1.0), stretch=0.0, glow=0.0,
             bend=2.0 * math.sin(2 * math.pi * 0.22 * lam + ph), top_extra=2.0 * math.sin(2 * math.pi * 0.33 * lam + ph + 1),
             flap=(3 * math.sin(2 * math.pi * 0.4 * lam + ph), 3 * math.sin(2 * math.pi * 0.4 * lam + ph + 1.3)))
    b = spring(lam - t0, 1.8, 5.2) if lam > t0 else 0.0
    w = wob(lam - t0, 1.6, 4.0)
    d['bend'] += 4 * w; d['stretch'] = 6 * bump(lam, t0, t0 + 0.35)
    fl = 14 * w; d['flap'] = (d['flap'][0] + fl, d['flap'][1] - fl)
    e = evening(T)
    st = FState(scale=HEAD_S, rx=lerp(-4.0, -20.0, eio_cubic(seg(lam, t0, t0 + 0.4))), paper=CREAM, cut=1, tint=1, veins=1,
                bloom=b, warm=eio_cubic(seg(lam, t0 + 0.02, t0 + 0.42)), heart=eio_cubic(seg(lam, t0 + 0.08, t0 + 0.45)),
                cool=0.6 * e, spin=4 * math.sin(2 * math.pi * 0.2 * lam + ph), ts=3.0 if words else 1.5,
                lod=1 if d_ < 1 else (2 if d_ < 3 else 3))
    st.cool *= 1 - 0.7 * st.warm
    if words:
        st.words = FL.flower_layout(words)[0]; st.word_col = INK_BLUE; st.word_glow = st.warm
    d['glow'] = st.warm
    a = math.radians(d['bend']); Ls = STEM_L + d['stretch']
    top = (x + Ls * math.sin(a), FLOOR - Ls * math.cos(a))
    st.rz = d['bend'] * 1.5 + d['top_extra']
    FL.place_on(st, top)
    d['head'] = st; d['base'] = (x, FLOOR); d['size'] = size; d['depth'] = d_
    return d

def old_alpha(i, T):
    lam = LP(T)
    d_ = SLOTS[i][1]
    if d_ < 1: return 1.0
    a = eio_cubic(seg(lam, 2.62 + 0.10 * min(d_, 7) / 7, 3.25 + 0.15 * min(d_, 7) / 7))
    a *= 1 - eio_cubic(seg(lam, 4.62, 5.05))
    return a

def draw_old(canvas, i, T):
    if i >= CFG['n_old']: return
    a = old_alpha(i, T)
    if a <= 0.003: return
    d = old_plant(i, T)
    s_layer = to_screen(T, (0, 0), d['depth'])[2]
    if s_layer > 3.0: return
    bx, by, s = to_screen(T, d['base'], d['depth'])
    tot = s * d['size']
    if bx < -160 * tot or bx > W + 160 * tot or by - 240 * tot > H or by < -20: return
    # depth of field: very near ones are soft
    blur = 0.0
    if d['depth'] < 1: blur = clamp((tot - 0.78) * 5.0, 0, 3.0)
    far = clamp((d['depth'] - 1.5) / 6.0)
    canvas.save()
    canvas.translate(bx, by); canvas.scale(tot, tot); canvas.translate(-d['base'][0], -d['base'][1])
    lp = skia.Paint(); lp.setAlphaf(clamp(a))
    if d['depth'] >= 4: blur = 0.5 + 0.12 * (d['depth'] - 4)
    if blur > 0.05: lp.setImageFilter(blur_filter(blur / tot))
    haze = 0.10 + 0.40 * far
    canvas.saveLayer(None, lp)
    if d['glow'] > 0.01:
        st = d['head']; hx, hy, _ = FL.axis_point(st, FL.hinge_y(st))
        LN.draw_glow(canvas, hx, hy, 0.55 * d['glow'], radius=120 * st.scale)
    LN.draw_floor_pool(canvas, d['base'][0] + 10, FLOOR + 3, 0.75 * d['glow'], w=120)
    draw_plant_parts(canvas, d)
    draw_tufts(canvas, d['base'][0], FLOOR, 1.0, 1.0, 1.0)
    # evening haze on far flowers
    canvas.drawPaint(skia.Paint(Color=hexc('#7C95F0', int(255 * haze * (1 - 0.5 * d['glow']))), BlendMode=skia.BlendMode.kSrcATop))
    canvas.restore()
    canvas.restore()

# ---------------- background ----------------
BG_DAY = np.load(ASSETS + '/bg_start.npy')
def day_col(y_pt):
    return BG_DAY[int(clamp(y_pt * S, 0, len(BG_DAY) - 1))]

def draw_bg(canvas, T):
    e = evening(T)
    lam = LP(T)
    Dc, cx, cy = camera(T)
    sh = 0.25 * (cy - CAM0[1])
    eve = [(0 - sh, '#4F66D8'), (520 - sh, '#5D78E6'), (874 - sh, '#7894F4')]
    ys = list(range(0, 875, 46))
    cols = []
    for y in ys:
        if y <= eve[0][0]: ce = rgb(eve[0][1])
        elif y >= eve[-1][0]: ce = rgb(eve[-1][1])
        else:
            for (a, ca), (b, cb) in zip(eve, eve[1:]):
                if a <= y <= b: ce = rgb(ca) + (rgb(cb) - rgb(ca)) * (y - a) / (b - a); break
        cd = day_col(y)
        cc = cd + (ce - cd) * e
        cols.append(skia.Color(*[int(round(v)) for v in cc]))
    sh_ = skia.GradientShader.MakeLinear([(0, 0), (0, H)], cols, [y / H for y in ys])
    canvas.drawRect(skia.Rect(0, 0, W, H), skia.Paint(Shader=sh_))
    if e > 0.01:
        for (bx, by, r, a, ph) in [(60, 150, 90, 0.22, 0.0), (330, 240, 70, 0.18, 1.0), (300, 520, 110, 0.12, 2.0),
                                   (40, 430, 60, 0.14, 3.0), (210, 70, 80, 0.14, 4.0), (150, 300, 46, 0.12, 1.5), (380, 400, 40, 0.14, 2.5)]:
            tau = T - T1
            yy = by - 0.12 * (cy - CAM0[1]) + 9 * math.sin(2 * math.pi * tau / 6.0 + ph)
            xx = bx + 7 * math.sin(2 * math.pi * tau / 6.0 + ph + 1.3)
            g = skia.GradientShader.MakeRadial((xx, yy), r, [hexc(PERI2, int(255 * a * e)), hexc(PERI2, 0)], [0, 1])
            canvas.drawCircle(xx, yy, r, skia.Paint(Shader=g, AntiAlias=True))

# hills: (depth, height, wavelength, phase, colour)
HILLS = [(11.0, 70, 260, 0.3, '#7690EF'), (7.0, 60, 230, 1.7, '#6E89EC'), (4.2, 56, 210, 2.9, '#6680E8'),
         (2.6, 50, 190, 0.9, '#5E79E3'), (1.7, 44, 170, 4.1, '#5872DD'), (1.0, 38, 160, 5.2, '#526BD6')]
NEAR_HILL = (0.75, 34, 150, 2.4, '#4A62CF')   # a soft foreground hill that frames the wide shot

def hill_alpha(T, d):
    lam = LP(T)
    a = eio_cubic(seg(lam, 2.55 + 0.05 * min(d, 11) / 11, 3.20))
    if d > 3.0: a *= 1 - eio_cubic(seg(lam, 4.62, 5.05))
    if lam > 5.75: a *= 1 - eio_cubic(seg(lam, 5.75, 6.10))
    return a

def _hill_y(x, h, wl, ph, tufts=True):
    y = FLOOR - h * (0.55 + 0.30 * math.sin(x / wl + ph) + 0.15 * math.sin(x / (wl * 0.43) + 2 * ph))
    # small paper grass tufts cut into the edge (near hills only)
    if tufts:
        k = (x / 9.0 + ph * 7) % 31.0
        if k < 3.0: y -= 6.0 * math.sin(math.pi * k / 3.0) * (0.6 + 0.4 * math.sin(x * 0.37 + ph))
    return y

def draw_hill(canvas, T, d, h, wl, ph, col):
    a = hill_alpha(T, d)
    if a <= 0.003: return
    Dc, cx, cy = camera(T)
    s = layer_scale(Dc, d)
    if s > 3: return
    x0 = cx - (A[0] + 30) / s; x1 = cx + (W - A[0] + 30) / s
    n = 160
    pts = []
    for j in range(n + 1):
        x = x0 + (x1 - x0) * j / n
        pts.append((A[0] + (x - cx) * s, A[1] + (_hill_y(x, h, wl, ph, d < 3.0) - cy) * s))
    p = skia.Path(); p.moveTo(pts[0][0], H + 10)
    for q in pts: p.lineTo(*q)
    p.lineTo(pts[-1][0], H + 10); p.close()
    e = evening(T)
    c = mix(mix('#8FA6F6', col, 0.85), col, e)
    # the paper layer casts a soft shadow onto the layer behind it
    sp = paint(NAVY, alpha=0.20 * a * (0.5 + 0.5 * e))
    sp.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, max(1.0, 4.0 * min(s, 1.2))))
    canvas.save(); canvas.translate(0, -2.5 * min(s, 1.2)); canvas.drawPath(p, sp); canvas.restore()
    # paper fill: lighter at the top edge, deeper below
    top = min(q[1] for q in pts)
    g = skia.GradientShader.MakeLinear([(0, top), (0, top + 140 * s + 30)], [hexc(mix(c, '#A9BDFA', 0.28)), hexc(c), hexc(mix(c, '#3F55C4', 0.22))], [0, 0.35, 1])
    fp = skia.Paint(AntiAlias=True, Shader=g); fp.setAlphaf(a)
    if d < 1.0: fp.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, 1.6))
    canvas.drawPath(p, fp)
    if FL.DETAIL:
        gp = skia.Paint(BlendMode=skia.BlendMode.kMultiply); gp.setAlphaf(0.5 * a)
        m = skia.Matrix(); m.setScale(0.35, 0.35)
        gp.setShader(FL.grain_image().makeShader(skia.TileMode.kRepeat, skia.TileMode.kRepeat, SAMP_L, m))
        canvas.save(); canvas.clipPath(p, skia.ClipOp.kIntersect, True); canvas.drawRect(skia.Rect(0, top - 10, W, H + 10), gp); canvas.restore()
    rim = skia.Path(); rim.moveTo(*pts[0])
    for q in pts[1:]: rim.lineTo(*q)
    rp = paint('#B4C5FB', alpha=0.70 * a); rp.setStyle(skia.Paint.kStroke_Style); rp.setStrokeWidth(max(0.8, 2.0 * min(s, 1)))
    canvas.drawPath(rim, rp)
STEM_DARK = '#4258C8'

# clouds: paper cut-outs far behind the hills (depth, world x, world y, width, drift pt/s)
CLOUDS = [(26.0, -2900, -3150, 2600, 2.2), (26.0, 1700, -3600, 2200, 2.2), (18.0, -700, -2450, 1700, 3.4),
          (18.0, 2600, -2150, 1500, 3.4), (12.0, 300, -1700, 1150, 5.0)]

_CLOUD = {}
def cloud_path(w):
    """a long soft paper cloud: a few wide bumps on a flat base (one outline, no inner lines)."""
    key = round(w, 1)
    if key in _CLOUD: return _CLOUD[key]
    bumps = [(-0.30, 0.16), (-0.10, 0.24), (0.12, 0.20), (0.30, 0.13)]
    p = skia.Path(); p.addRRect(skia.RRect.MakeRectXY(skia.Rect(-0.45 * w, -0.07 * w, 0.45 * w, 0), 0.035 * w, 0.035 * w))
    for bx, r in bumps:
        q = skia.Path(); q.addOval(skia.Rect(bx * w - r * w, -0.07 * w - r * 0.9 * w, bx * w + r * w, -0.07 * w + r * 0.5 * w))
        p = skia.Op(p, q, skia.PathOp.kUnion_PathOp)
    clip = skia.Path(); clip.addRect(skia.Rect(-w, -w, w, 0))
    p = skia.Op(p, clip, skia.PathOp.kIntersect_PathOp)
    _CLOUD[key] = p
    return p

def draw_clouds(canvas, T):
    e = evening(T)
    if e <= 0.01: return
    Dc, cx, cy = camera(T)
    for (d, x, y, w, v) in CLOUDS:
        s = layer_scale(Dc, d)
        # drift: a slow 6 s sway until the second tap (so the waiting loop has no seam), then it travels on
        xx = x + 10 * d * math.sin(2 * math.pi * (T - T1) / 6.0 + d) + v * max(0.0, T - L) * d * 0.6
        sx = A[0] + (xx - cx) * s; sy = A[1] + (y - cy) * s
        ww = w * s
        if sx + ww < -40 or sx - ww > W + 40: continue
        canvas.save(); canvas.translate(sx, sy)
        p = cloud_path(ww)
        sh = paint(NAVY, alpha=0.10 * e); sh.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, 3.0))
        canvas.save(); canvas.translate(0, 3); canvas.drawPath(p, sh); canvas.restore()
        far = clamp((d - 12) / 14)
        c1 = mix('#7F98F2', '#6D87EE', far); c2 = mix('#9AB0F7', '#86A0F4', far)
        g = skia.GradientShader.MakeLinear([(0, -0.35 * ww), (0, 0)], [hexc(c2), hexc(c1)], [0, 1])
        fp = skia.Paint(AntiAlias=True, Shader=g); fp.setAlphaf(0.85 * e)
        canvas.drawPath(p, fp)
        rp = paint('#BDCBFA', alpha=0.45 * e); rp.setStyle(skia.Paint.kStroke_Style); rp.setStrokeWidth(1.0)
        canvas.drawPath(p, rp)
        canvas.restore()

def draw_horizon_glow(canvas, T):
    """the garden's light warms the horizon a little as the flowers open (cream, never yellow)."""
    lam = LP(T)
    k = eio_sine(seg(lam, 3.55, 4.75)) * (1 - eio_cubic(seg(lam, 4.62, 5.10)))
    a = hill_alpha(T, 11.0) * k
    if a <= 0.01: return
    Dc, cx, cy = camera(T)
    s = layer_scale(Dc, 11.0)
    y = A[1] + (FLOOR - 60 - cy) * s
    canvas.save(); canvas.translate(201, y); canvas.scale(1, 0.30)
    g = skia.GradientShader.MakeRadial((0, 0), 330, [hexc('#FFF1DF', int(255 * 0.30 * a)), hexc('#F4ECFF', int(255 * 0.12 * a)), hexc('#F4ECFF', 0)], [0, 0.5, 1])
    canvas.drawCircle(0, 0, 330, skia.Paint(Shader=g, AntiAlias=True))
    canvas.restore()

def draw_tufts(canvas, x, y, k, s=1.0, alpha=1.0, seed=0):
    """small paper grass tufts at a plant's base (plant space)."""
    if k <= 0.01 or alpha <= 0.01: return
    for j, (dx, hh, lean) in enumerate(((-22, 13, -10), (19, 15, 8), (31, 10, 16))):
        kk = clamp(k * 1.4 - 0.1 * j, 0, 1.2)
        if kk <= 0.01: continue
        canvas.save(); canvas.translate(x + dx * s, y + 2); canvas.rotate(lean); canvas.scale(s, s * kk)
        p = skia.Path()
        p.moveTo(-6, 0); p.quadTo(-6, -hh * 0.5, -5, -hh * 0.85); p.lineTo(-1.5, -hh * 0.42); p.quadTo(0, -hh * 0.8, 1, -hh)
        p.lineTo(2.5, -hh * 0.45); p.quadTo(4.5, -hh * 0.62, 6, -hh * 0.66); p.lineTo(5, 0); p.close()
        canvas.drawPath(p, paint('#5D78E6', alpha=alpha))
        canvas.save(); canvas.clipPath(p, skia.ClipOp.kIntersect, True)
        canvas.drawRect(skia.Rect(-7, -hh, -0.5, 0), paint('#8AA2F6', alpha=alpha)); canvas.restore()
        op = paint(NAVY, alpha=alpha * 0.85); op.setStyle(skia.Paint.kStroke_Style); op.setStrokeWidth(1.1 / max(kk, 0.4)); op.setStrokeJoin(skia.Paint.kRound_Join)
        canvas.drawPath(p, op)
        canvas.restore()

def draw_vignette(canvas, T):
    e = evening(T)
    if e <= 0.01: return
    g = skia.GradientShader.MakeRadial((201, 470), 560, [hexc('#1E2147', 0), hexc('#1E2147', 0), hexc('#1E2147', int(255 * 0.16 * e))], [0, 0.55, 1])
    canvas.drawRect(skia.Rect(0, 0, W, H), skia.Paint(Shader=g))

def draw_ground_glow(canvas, T):
    """a soft lighter floor under Mei and the flower (hero plane, before the camera)."""
    e = evening(T)
    lam = LP(T)
    a = e * (1 - hill_alpha(T, 1.0) * 0.7) if lam < 5.75 else e
    if a <= 0.01: return
    canvas.save(); canvas.translate(205, FLOOR + 6); canvas.scale(1, 0.16)
    g = skia.GradientShader.MakeRadial((0, 0), 250, [hexc(PERI2, int(255 * 0.50 * a)), hexc(PERI2, 0)], [0, 1])
    canvas.drawCircle(0, 0, 250, skia.Paint(Shader=g, AntiAlias=True))
    canvas.restore()

# ---------------- screen pieces ----------------
@functools.lru_cache(maxsize=None)
def layer(name):
    pos = {}
    for line in open(ASSETS + '/layers.txt'):
        n, x, y = line.split(); pos[n] = (int(x) / S, int(y) / S)
    img = load_img(f'{ASSETS}/{name}.png')
    return img, pos[name]

def draw_layer(canvas, name, dx=0.0, dy=0.0, alpha=1.0, scale=1.0, origin=None):
    if alpha <= 0.002: return
    img, (x, y) = layer(name)
    w, h = img.width() / S, img.height() / S
    canvas.save()
    if scale != 1.0:
        ox, oy = origin if origin else (x + w / 2, y + h / 2)
        canvas.translate(ox + dx, oy + dy); canvas.scale(scale, scale); canvas.translate(-ox, -oy)
    else:
        canvas.translate(dx, dy)
    p = skia.Paint(AntiAlias=True); p.setAlphaf(clamp(alpha))
    canvas.drawImageRect(img, skia.Rect(x, y, x + w, y + h), SAMP_L, p)
    canvas.restore()

def draw_start_ui(canvas, T):
    t = T
    if t > 0.6: return
    k = lambda a, b: eio_cubic(seg(t, a, b))
    draw_layer(canvas, 'start_x', dy=-10 * k(0.04, 0.34), alpha=1 - k(0.04, 0.30))
    draw_layer(canvas, 'start_title', dy=-10 * k(0.06, 0.36), alpha=1 - k(0.06, 0.32))
    draw_layer(canvas, 'start_mei', dy=-14 * k(0.08, 0.40), alpha=1 - k(0.08, 0.36), scale=1 - 0.05 * k(0.08, 0.40), origin=(201, 280))
    draw_layer(canvas, 'start_pill', dy=-8 * k(0.10, 0.40), alpha=1 - k(0.10, 0.36))

def draw_card_ui(canvas, T, st):
    """the question slips away; the button squashes under the finger and pulls itself into a seed."""
    t = T
    if t > 0.45: return
    k = lambda a, b: eio_cubic(seg(t, a, b))
    canvas.save()
    canvas.translate(st.cx, st.cy); canvas.scale(st.scale, st.scale); canvas.translate(-CARD_C[0], -CARD_C[1])
    if t >= 0.42:
        draw_layer(canvas, 'start_question', dy=-6 * k(0.05, 0.32), alpha=1 - k(0.05, 0.28)); canvas.restore(); return
    draw_layer(canvas, 'start_question', dy=-6 * k(0.05, 0.32), alpha=1 - k(0.05, 0.28))
    sq = 0.06 * bump(t, 0.0, 0.22)
    kk = eio_cubic(seg(t, 0.12, 0.42))
    w = lerp(323.0, 14.0, kk); h = lerp(53.0, 14.0, eio_cubic(seg(t, 0.20, 0.42)))
    cx, cy = 201.0, 499.2 - 4 * kk
    canvas.save(); canvas.translate(cx, cy); canvas.scale(1 + sq * 0.3, 1 - sq)
    rr = skia.RRect.MakeRectXY(skia.Rect(-w / 2, -h / 2, w / 2, h / 2), h / 2, h / 2)
    canvas.drawRRect(rr, paint(BTN))
    if kk > 0.5:
        op = paint(NAVY, alpha=seg(kk, 0.5, 1.0)); op.setStyle(skia.Paint.kStroke_Style); op.setStrokeWidth(2.0)
        canvas.drawRRect(rr, op)
    canvas.restore()
    draw_layer(canvas, 'start_keep', alpha=1 - k(0.10, 0.22), scale=(1 - sq * 0.5) * (1 - 0.3 * k(0.10, 0.22)), origin=(201, 499))
    canvas.restore()

def draw_seed(canvas, x, y, a=1.0, r=7.0):
    if a <= 0.01: return
    canvas.drawCircle(x, y, r, paint(BTN, alpha=a))
    canvas.drawCircle(x - 2.0, y - 2.2, 2.4, paint(STEM_HI_, alpha=a))
    op = paint(NAVY, alpha=a); op.setStyle(skia.Paint.kStroke_Style); op.setStrokeWidth(2.0)
    canvas.drawCircle(x, y, r, op)
STEM_HI_ = FL.STEM_HI

def draw_mound(canvas, x, y, k, a=1.0):
    """a small soft hump of ground where the seed went in."""
    if k <= 0.01 or a <= 0.01: return
    w, h = 38 * clamp(k, 0, 1.2), 12 * k
    p = skia.Path(); p.moveTo(x - w, y + 2); p.cubicTo(x - w * 0.5, y - h * 1.1, x + w * 0.5, y - h * 1.1, x + w, y + 2); p.close()
    canvas.drawPath(p, paint('#5671DA', alpha=a))
    rp = paint(PERI2, alpha=0.8 * a); rp.setStyle(skia.Paint.kStroke_Style); rp.setStrokeWidth(2.0); rp.setStrokeCap(skia.Paint.kRound_Cap)
    q = skia.Path(); q.moveTo(x - w * 0.8, y - h * 0.25); q.cubicTo(x - w * 0.45, y - h * 0.95, x + w * 0.45, y - h * 0.95, x + w * 0.8, y - h * 0.25)
    canvas.drawPath(q, rp)

def draw_card_shadow(canvas, T, st):
    t = T
    a_card = (1 - eio_cubic(seg(t, 0.62, 1.0))) if t < 1.2 else 0
    if a_card > 0.002:
        lift = eout_cubic(seg(t, 0.06, 0.50))
        w = 366 * st.scale * (1 - 0.6 * st.curl); h = st.sheet_h * st.scale
        rr = skia.RRect.MakeRectXY(skia.Rect(st.cx - w / 2, st.cy - h / 2 + 8 + 16 * lift, st.cx + w / 2, st.cy + h / 2 + 8 + 16 * lift), 32, 32)
        p = paint('#2A3A8C', alpha=a_card * 0.30 * lift)
        p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, 6 + 10 * lift))
        canvas.drawRRect(rr, p)

def draw_floor_shadow(canvas, x, fy, a, w=40):
    if a <= 0.002: return
    canvas.save(); canvas.translate(x, fy); canvas.scale(1, 0.18)
    g = skia.GradientShader.MakeRadial((0, 0), w, [hexc('#2A3A8C', int(255 * 0.30 * a)), hexc('#2A3A8C', 0)], [0, 1])
    canvas.drawCircle(0, 0, w, skia.Paint(Shader=g, AntiAlias=True))
    canvas.restore()

PILL_TEXT = 'Tap to help it bloom'
def draw_pill(canvas, T):
    lam = LP(T)
    if T < 2.30 or lam > 0.3: return
    if T < L:
        k = seg(T, 2.34, 2.62)
        a = eio_cubic(seg(T, 2.34, 2.50)); s = 0.86 + 0.14 * eout_back(k, 2.2); dy = 6 * (1 - eout_cubic(k))
    else:
        a = 1 - eio_cubic(seg(lam, 0.05, 0.24)); s = 1 - 0.07 * eout_cubic(seg(lam, 0.0, 0.08)); dy = 0
    if T1 <= T < L: s = 1 + 0.02 * math.sin(2 * math.pi * (T - T1) / 2.0); a = 1; dy = 0
    f = font('Nunito-ExtraBold', 16)
    tw = f.measureText(PILL_TEXT)
    w, h = tw + 40, 38
    cx, cy = 201.0, 748.0 + dy
    canvas.save(); canvas.translate(cx, cy); canvas.scale(s, s)
    sp = paint('#2A3A8C', alpha=0.18 * a); sp.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, 5))
    canvas.drawRRect(skia.RRect.MakeRectXY(skia.Rect(-w / 2, -h / 2 + 3, w / 2, h / 2 + 3), h / 2, h / 2), sp)
    canvas.drawRRect(skia.RRect.MakeRectXY(skia.Rect(-w / 2, -h / 2, w / 2, h / 2), h / 2, h / 2), paint('#FFFFFF', alpha=a))
    canvas.drawString(PILL_TEXT, -tw / 2, 5.6, f, paint(INK_BLUE, alpha=a))
    canvas.restore()

def heart_path(s):
    p = skia.Path()
    p.moveTo(0, 0.35 * s)
    p.cubicTo(-0.55 * s, -0.05 * s, -0.42 * s, -0.55 * s, 0, -0.25 * s)
    p.cubicTo(0.42 * s, -0.55 * s, 0.55 * s, -0.05 * s, 0, 0.35 * s)
    return p

def draw_heart(canvas, T):
    lam = LP(T)
    if lam < 0.21 or lam > 0.40: return
    st = plant(T)['head']
    start = BOOP_PT
    end = (st.cx, st.cy + 6)
    k = eio_cubic(seg(lam, 0.22, 0.38))
    x = lerp(start[0], end[0], k); y = lerp(start[1], end[1], k) - 16 * math.sin(math.pi * k)
    s = 30 * (eout_back(seg(lam, 0.21, 0.27), 2.5) * (1 - 0.55 * k))
    a = 1 - eio_cubic(seg(lam, 0.33, 0.40))
    g = skia.GradientShader.MakeRadial((x, y), s * 1.6, [hexc('#FFB9CB', int(200 * a)), hexc('#FFB9CB', 0)], [0, 1])
    canvas.drawCircle(x, y, s * 1.6, skia.Paint(Shader=g, AntiAlias=True))
    canvas.save(); canvas.translate(x, y)
    canvas.drawPath(heart_path(s), paint('#FF8FB0', alpha=a))
    canvas.drawPath(heart_path(s * 0.55), paint('#FFD3DF', alpha=a))
    canvas.restore()

def draw_line(canvas, T):
    lam = LP(T) - E0
    if lam < 4.72 or lam > 5.46: return
    txt = "That's a good one."
    f = font('Caveat-Bold', 38)
    tw = f.measureText(txt)
    x0, base = 201 - tw / 2, 394.0 - 6 * eout_cubic(seg(lam, 4.75, 5.4))
    a = 1 - eio_cubic(seg(lam, 5.26, 5.44))
    k = seg(lam, 4.76, 5.30)
    rx = x0 - 20 + (tw + 40) * eio_sine(k)
    canvas.saveLayer(None, paint(alpha=a))
    sh = paint('#2A3A8C', alpha=0.25); sh.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, 3))
    canvas.drawString(txt, x0, base + 2, f, sh)
    canvas.drawString(txt, x0, base, f, paint('#FFFFFF'))
    m = skia.GradientShader.MakeLinear([(rx - 18, 0), (rx + 2, 0)], [hexc('#000000', 255), hexc('#000000', 0)], [0, 1])
    canvas.drawRect(skia.Rect(x0 - 30, base - 50, x0 + tw + 40, base + 20), skia.Paint(Shader=m, BlendMode=skia.BlendMode.kDstIn))
    canvas.restore()

def draw_end_cards(canvas, T):
    lam = LP(T) - E0
    if lam < 5.45: return
    k = lambda a, b: eio_cubic(seg(lam, a, b))
    draw_layer(canvas, 'end_today', dy=90 * (1 - eout_cubic(seg(lam, 5.58, 5.98))), alpha=k(5.58, 5.76))
    draw_layer(canvas, 'end_list', dy=140 * (1 - eout_cubic(seg(lam, 5.64, 6.0))), alpha=k(5.64, 5.84))

def draw_end_ui(canvas, T):
    lam = LP(T) - E0
    if lam < 5.45: return
    k = lambda a, b: eio_cubic(seg(lam, a, b))
    draw_layer(canvas, 'end_x', dy=-8 * (1 - k(5.55, 5.85)), alpha=k(5.55, 5.80))
    draw_layer(canvas, 'end_title', dy=-8 * (1 - k(5.55, 5.85)), alpha=k(5.55, 5.80))
    kp = seg(lam, 5.70, 5.98)
    draw_layer(canvas, 'end_pill', alpha=eio_cubic(seg(lam, 5.70, 5.86)), scale=0.92 + 0.08 * eout_back(kp, 1.8), origin=(201, 309))

# ---------------- the finished screen's small garden ----------------
def hero_end_k(T):
    lam = LP(T)
    return seg(lam, 5.77, 6.25)

def draw_hero_plant(canvas, T, d):
    """the hero plant with its glow, in hero-plane coordinates (camera applied by the caller)."""
    st = d['head']
    if d['glow'] > 0.01:
        hx, hy, _ = FL.axis_point(st, FL.hinge_y(st))
        LN.draw_glow(canvas, hx, hy, 0.75 * d['glow'], radius=125 * st.scale)
        LN.draw_glow(canvas, hx, hy, 0.95 * d['glow'] * bump(LP(T), 0.58, 1.3), radius=210 * st.scale)
        if CFG['n_old'] == 0:
            # alone in the garden: its light reaches further while the camera holds
            LN.draw_glow(canvas, hx, hy, 0.85 * d['glow'] * bump(LP(T), 3.3, 4.9), radius=330 * st.scale)
            LN.draw_floor_pool(canvas, BASE[0] + 40, FLOOR + 4, 0.9 * bump(LP(T), 3.3, 4.9), w=260)
    draw_mound(canvas, BASE[0], BASE[1], d['mound'])
    if d['grow'] > 0.001 or T >= 1.2:
        draw_plant_parts(canvas, d)
    else:
        FL.draw_flower_head(canvas, st)
    tk = spring(T - 1.00, 2.4, 6.5) if T > 1.00 else 0.0
    draw_tufts(canvas, BASE[0], BASE[1], tk, 1.0, 1.0)
    if d['seed']:
        draw_seed(canvas, *d['seed'])

def end_small(i, T):
    """little flowers that come up beside Mei on the finished screen: (x, y, scale, grow k)."""
    lam = LP(T)
    x, y, s = END_SLOTS[i]
    t0 = 5.95 + 0.07 * i
    return x, y, s, spring(lam - t0, 2.2, 6.0) if lam > t0 else 0.0

@functools.lru_cache(maxsize=64)
def small_sprite(words_key, bloom_q):
    """an open small flower (for the finished screen), drawn once."""
    d = dict(grow=1.0, calyx=1.0, leaf=(1.0, 1.0), stretch=0.0, glow=1.0, bend=0.0, top_extra=0.0, flap=(0.0, 0.0))
    st = FState(scale=HEAD_S, rx=-20.0, paper=CREAM, bloom=bloom_q / 20.0, warm=1.0, heart=1.0, ts=2.0)
    a = 0.0; top = (0.0, -STEM_L)
    FL.place_on(st, top)
    d['head'] = st
    pad = 140
    ss = 2
    surf = skia.Surface(int(2 * pad * ss), int((240 + 20) * ss))
    cv = surf.getCanvas(); cv.clear(skia.ColorTRANSPARENT); cv.scale(ss, ss); cv.translate(pad, 240)
    hx, hy, _ = FL.axis_point(st, FL.hinge_y(st))
    LN.draw_glow(cv, hx, hy, 0.6, radius=110 * st.scale)
    P = FL.stem_curve((0.0, 0.0), top, 0.0, 0.0)
    for (tt, side, ang, ln, wd) in LEAVES:
        x, y, tang = FL.bez(P, tt)
        FL.draw_leaf(cv, x, y, tang + ang, 1.0, 1.0, 1.0, ln, wd)
    FL.draw_stem(cv, P, 1.0, 1.0, 1.0)
    bx, by, _ = FL.bottom_point(st)
    FL.draw_calyx(cv, bx, by, 0.0, st.scale * 0.95, 1.0, 1.0)
    FL.draw_flower_head(cv, st, ss_extra=1)
    return surf.makeImageSnapshot(), pad, ss

def draw_end_garden(canvas, T):
    lam = LP(T)
    if lam < 5.90: return
    n = 1 + min(3, CFG['n_old'])
    for i in range(1, n):
        x, y, s, k = end_small(i, T)
        if k <= 0.01: continue
        img, pad, ss = small_sprite(None, 20)
        canvas.save(); canvas.translate(x, y); canvas.scale(s * clamp(0.6 + 0.4 * k, 0, 1.2), s * k)
        p = skia.Paint(AntiAlias=True); p.setAlphaf(clamp(k * 3))
        canvas.drawImageRect(img, skia.Rect(-pad, -240, pad, 20), SAMP_L, p)
        canvas.restore()

# ---------------- frame ----------------
def frame(T, canvas):
    T = min(T, END)
    lam = LP(T)
    Dc, cx, cy = camera(T)
    draw_bg(canvas, T)
    draw_clouds(canvas, T)
    draw_horizon_glow(canvas, T)
    n_old = min(12, CFG['n_old'])
    # far hills and flowers (depth > 1), back to front
    layers = sorted(set([h[0] for h in HILLS] + [SLOTS[i][1] for i in range(n_old)]), reverse=True)
    for dl in layers:
        if dl <= 1.0: continue
        for h in HILLS:
            if h[0] == dl: draw_hill(canvas, T, *h)
        for i in range(n_old):
            if SLOTS[i][1] == dl: draw_old(canvas, i, T)
    for h in HILLS:
        if h[0] == 1.0: draw_hill(canvas, T, *h)
    if T < 0.6: draw_start_ui(canvas, T)
    # ---- the hero plane (Mei and today's flower) with the camera
    pl = plant(T)
    mp = mei_pose(T)
    canvas.save()
    s1 = apply_layer(canvas, T, 1.0)
    st = pl['head']
    ke = hero_end_k(T)
    draw_ground_glow(canvas, T)
    # ground light and shadows
    if T > 0.62 and lam < 5.8:
        fa = eio_cubic(seg(T, 0.9, 1.3)) * (1 - 0.6 * pl['glow'])
        draw_floor_shadow(canvas, BASE[0], FLOOR + 3, fa, w=36)
        LN.draw_floor_pool(canvas, BASE[0] + 30, FLOOR + 4, 0.8 * pl['glow'] * (1 - seg(lam, 1.5, 2.5) * 0.4), w=150)
    draw_card_shadow(canvas, T, st)
    shimmer = 0.6 * bump(T, 0.76, 1.40)
    if shimmer > 0.003:
        LN.draw_glow(canvas, st.cx, st.cy, shimmer, radius=140 * st.scale)
    if ke <= 0:
        draw_hero_plant(canvas, T, pl)
    else:
        # today's flower travels with Mei to its place beside her
        kk = eio_cubic(ke)
        ex, ey, es = END_SLOTS[0]
        bx = lerp(BASE[0], ex, kk); by = lerp(BASE[1], ey, kk) - 30 * math.sin(math.pi * ke)
        sc = lerp(1.0, es, kk)
        canvas.save(); canvas.translate(bx, by); canvas.scale(sc, sc); canvas.translate(-BASE[0], -BASE[1])
        draw_hero_plant(canvas, T, pl)
        canvas.restore()
    canvas.restore()
    draw_end_cards(canvas, T)
    draw_end_garden(canvas, T)
    canvas.save()
    apply_layer(canvas, T, 1.0)
    if not (lam >= 6.45):
        draw_mei(canvas, mp)
    canvas.restore()
    if lam >= 6.37:
        draw_layer(canvas, 'end_mei', alpha=eio_cubic(seg(lam, 6.37, 6.45)))
    # near old flowers (depth < 1) in front
    near = sorted(set([SLOTS[i][1] for i in range(n_old)] + [NEAR_HILL[0]]), reverse=True)
    for dl in near:
        if dl >= 1.0: continue
        if dl == NEAR_HILL[0]: draw_hill(canvas, T, *NEAR_HILL)
        for i in range(n_old):
            if SLOTS[i][1] == dl: draw_old(canvas, i, T)
    draw_vignette(canvas, T)
    if T < 0.6: draw_card_ui(canvas, T, st)
    canvas.save(); apply_layer(canvas, T, 1.0); draw_heart(canvas, T); canvas.restore()
    draw_pill(canvas, T)
    draw_line(canvas, T)
    draw_end_ui(canvas, T)
    draw_layer(canvas, 'start_status' if lam < 5.5 + E0 else 'end_status')

def render(T, path=None, scale=S):
    surf = skia.Surface(int(W * scale), int(H * scale))
    cv = surf.getCanvas(); cv.scale(scale, scale)
    frame(T, cv)
    img = surf.makeImageSnapshot()
    if path: img.save(path)
    return img
