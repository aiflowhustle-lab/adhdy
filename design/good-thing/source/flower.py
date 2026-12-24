"""v3: the good-thing flower. One paper sheet that is the flat card, curls into a tulip bud whose top edge is cut
into five petals, and blooms (each petal turns outward about a hinge ring). Drawn as a textured 3D mesh: five petal
strips, depth sorted together, so petals overlap correctly. Everything is a pure function of the state."""
import math
from dataclasses import dataclass, field
import numpy as np
import skia
from scipy.interpolate import PchipInterpolator
from common import *
import lantern as LN

R_B = 58.0          # bud radius at its widest (pt, scale 1)
SHEET_W = 366.0     # the card's width = the bud's circumference before it swells
SHEET_H_B = 140.0   # sheet height once it has breathed in
F_PERSP = 1100.0
NPET = 5
COLS = 12           # mesh columns per petal
NV = 40
VH = -0.42          # hinge ring (petals open above it)
AMAX = 98.0        # petal turn at full bloom (deg, at the tip)
TINT = '#A9BDFA'    # petal tips (periwinkle)
INNER_WARM = '#FFE3BD'
STEM = BTN          # stem and leaves are the "Keep it" button's blue
STEM_HI = '#7E98F4'

_PV = [-1.00, -0.85, -0.65, -0.42, -0.20, 0.10, 0.40, 0.65, 0.85, 1.00]
_PR = [0.22, 0.48, 0.76, 0.94, 1.00, 0.99, 0.90, 0.70, 0.44, 0.17]
_PY = [-74.0, -64.5, -49.0, -30.5, -14.0, 7.0, 28.0, 44.0, 55.0, 60.0]
prof_r = PchipInterpolator(_PV, _PR)
prof_y = PchipInterpolator(_PV, _PY)
DETAIL = 0          # v4 sets this to 1: paper grain, rim light, more veins, richer shading
PETAL_UC = [-0.8, -0.4, 0.0, 0.4, 0.8]
PETAL_AM = [1.05, 1.0, 0.86, 1.0, 1.05]   # the front petal opens a little less, so the words stay clear

@dataclass
class FState:
    cx: float = 136.0; cy: float = 500.0
    scale: float = 1.0
    sheet_h: float = SHEET_H_B
    curl: float = 1.0
    swell: float = 1.0
    corner: float = 0.0
    rx: float = 6.0; ry: float = 0.0; rz: float = 0.0
    spin: float = 0.0
    cut: float = 1.0          # petal cut into the top edge 0..1
    bloom: float = 0.0        # 0 closed bud .. 1 open (may overshoot)
    petal_b: tuple = None     # per-petal bloom (overrides bloom)
    flutter: float = 0.0      # petal flutter amplitude (deg)
    flutter_t: float = 0.0
    tint: float = 1.0         # periwinkle petal tips 0..1
    veins: float = 1.0
    warm: float = 0.0         # warm heart / inner light 0..1
    heart: float = 0.0        # the flower's heart (stamens) 0..1
    words: list = field(default_factory=list)
    word_col: str = '#2F3550'
    word_glow: float = 0.0
    field_a: float = 0.0
    outline: float = 1.0
    paper: str = CREAM
    opacity: float = 1.0
    blur: float = 0.0
    cool: float = 0.0
    shimmer: float = 0.0
    sx: float = 1.0; sy: float = 1.0   # squash about the bud's bottom (anticipation)
    lod: int = 1              # mesh coarseness for small far flowers
    ts: float = 4.0           # texture px per sheet pt

def _rot(rx, ry, rz):
    return LN._rot(rx, ry, rz)

def _blooms(st, pidx):
    if st.petal_b is not None:
        return np.asarray(st.petal_b, float)[pidx]
    return np.full(pidx.shape, st.bloom, float)

def surface(st: FState, u, v, pidx):
    c = max(st.curl, 1e-4)
    Wc = SHEET_W
    r0 = Wc / (2 * math.pi * c)
    sp = math.radians(st.spin) * st.curl
    phi = u * math.pi * c + sp
    m = st.swell
    vv = np.clip(v, -1, 1)
    base = Wc / (2 * math.pi)
    rr = r0 + m * (R_B * prof_r(vv) - base)
    yflat = v * st.sheet_h / 2
    mm = clamp(m, 0, 1.2)
    y = yflat + mm * (prof_y(vv) - yflat)
    b = _blooms(st, pidx)
    if np.any(np.abs(b) > 1e-4) or st.flutter > 1e-3:
        bmean = float(np.mean(b))
        # the cup relaxes a little as it opens
        vw = np.maximum(v, VH)
        widen = bmean * 0.07 * R_B * np.exp(-((vw - VH) / 0.40) ** 2)
        rr = rr + widen
        rh = r0 + m * (R_B * float(prof_r(VH)) - base) + bmean * 0.07 * R_B
        yh = VH * st.sheet_h / 2 + mm * (float(prof_y(VH)) - VH * st.sheet_h / 2)
        s = np.clip((VH - v) / (VH + 1), 0, 1)
        a = np.radians(AMAX) * b * (1 - (1 - s) ** 2) * np.asarray(PETAL_AM)[pidx]
        if st.flutter > 1e-3:
            a = a + np.radians(st.flutter) * s * np.sin(2 * math.pi * 6.5 * st.flutter_t + 1.9 * pidx)
        dr = rr - rh; dy = y - yh
        rr2 = rh + dr * np.cos(a) - dy * np.sin(a)
        y2 = yh + dr * np.sin(a) + dy * np.cos(a)
        # keep each petal's paper width as it moves out: petals part, with gaps between them
        uc = np.asarray(PETAL_UC)[pidx]
        phic = uc * math.pi * c + sp
        fac = np.where(s > 0, np.clip(rh / np.maximum(rr2, 1e-3), 0.74, 1.0), 1.0)
        phi = phic + (phi - phic) * fac
        rr, y = rr2, y2
    # squash about the bottom of the bud
    if st.sx != 1.0 or st.sy != 1.0:
        yb = 60.0 * mm + (1 - mm) * st.sheet_h / 2
        rr = rr * st.sx
        y = yb + (y - yb) * st.sy
    x = rr * np.sin(phi)
    z = rr * np.cos(phi) - r0
    return x, y, z

def project(st, x, y, z):
    R = _rot(st.rx, st.ry, st.rz)
    P = np.stack([x, y, z], -1) @ R.T
    X, Y, Z = P[..., 0], P[..., 1], P[..., 2]
    f = F_PERSP / (F_PERSP - Z * st.scale)
    return st.cx + X * st.scale * f, st.cy + Y * st.scale * f, Z

def point(st, u, v):
    p = int(clamp(round((u + 0.8) / 0.4), 0, 4))
    x, y, z = surface(st, np.array([u]), np.array([v]), np.array([p]))
    X, Y, Z = project(st, x, y, z)
    return float(X[0]), float(Y[0]), float(Z[0])

def axis_point(st, y_local):
    """a point on the bud's own axis (inside), at local height y (pt, scale 1)."""
    c = max(st.curl, 1e-4); r0 = SHEET_W / (2 * math.pi * c)
    X, Y, Z = project(st, np.array([0.0]), np.array([y_local]), np.array([-r0]))
    return float(X[0]), float(Y[0]), float(Z[0])

def hinge_y(st):
    mm = clamp(st.swell, 0, 1.2)
    return VH * st.sheet_h / 2 + mm * (float(prof_y(VH)) - VH * st.sheet_h / 2)

# ---------------- texture ----------------
def _font(sz, TS=4):
    return font('Caveat-Bold', sz * TS)

def crown_path(tw, th, cut, closed=True):
    """top edge cut into five petals (texture px). closed=True gives the whole sheet outline."""
    p = skia.Path()
    def vt(u):
        k = int(clamp(math.floor((u + 1) / 0.4), 0, 4))
        uc = -0.8 + 0.4 * k
        x = (u - uc) / 0.2
        return -1 + cut * 0.58 * abs(x) ** 1.7
    n = 30
    pts = []
    for k in range(5):
        for j in range(n + 1):
            u = -1 + 0.4 * k + 0.4 * j / n
            u = min(u, 1.0)
            uu = u if j < n else u - 1e-6
            pts.append(((u + 1) / 2 * tw, (vt(uu) + 1) / 2 * th))
    if closed:
        p.moveTo(0, th)
        for x, y in pts: p.lineTo(x, y)
        p.lineTo(tw, th); p.close()
    else:
        p.moveTo(*pts[0])
        for x, y in pts[1:]: p.lineTo(x, y)
    return p

_TEX = {}
_GRAIN = None
def grain_image():
    """a fixed paper-grain tile (fine tooth plus a few long fibres), white with soft grey, 512 px."""
    global _GRAIN
    if _GRAIN is None:
        rng = np.random.default_rng(33)
        n = 512
        from scipy.ndimage import gaussian_filter
        a = gaussian_filter(rng.standard_normal((n, n)), 0.8, mode='wrap') * 0.55
        a += gaussian_filter(rng.standard_normal((n, n)), 3.0, mode='wrap') * 1.6
        fib = np.zeros((n, n))
        for _ in range(140):
            x0, y0 = rng.uniform(0, n, 2); ang = rng.uniform(0, np.pi); ln = rng.uniform(20, 70)
            t = np.linspace(0, 1, 120)
            xs = (x0 + np.cos(ang) * ln * t + 4 * np.sin(t * 6 + x0)).astype(int) % n
            ys = (y0 + np.sin(ang) * ln * t).astype(int) % n
            fib[ys, xs] += 1.0
        a -= gaussian_filter(fib, 0.9, mode='wrap') * 0.5
        a = (a - a.mean()) / (a.std() + 1e-9)
        v = np.clip(251 + 4.0 * a, 236, 255).astype(np.uint8)
        rgba = np.dstack([v, v, (np.clip(v.astype(int) + 2, 0, 255)).astype(np.uint8), np.full_like(v, 255)])
        _GRAIN = skia.Image.fromarray(np.ascontiguousarray(rgba), colorType=skia.ColorType.kRGBA_8888_ColorType)
    return _GRAIN
def make_texture(st: FState):
    key = (round(st.cut, 4), round(st.corner, 3), round(st.veins, 4), round(st.field_a, 4), tuple(st.words), round(st.word_glow, 4),
           st.word_col, round(st.outline, 4), round(st.sheet_h, 3), st.ts, DETAIL)
    if key in _TEX: return _TEX[key]
    img = _make_texture(st)
    if len(_TEX) > 64: _TEX.clear()
    _TEX[key] = img
    return img

def _make_texture(st: FState):
    TS = st.ts
    tw, th = int(SHEET_W * TS), int(st.sheet_h * TS)
    surf = skia.Surface(tw, th)
    cv = surf.getCanvas(); cv.clear(skia.ColorTRANSPARENT)
    rr = skia.RRect.MakeRectXY(skia.Rect(0, 0, tw, th), st.corner * TS, st.corner * TS)
    cv.save(); cv.clipRRect(rr, True)
    cv.drawPath(crown_path(tw, th, st.cut), paint('#FFFFFF'))
    cx, cy = tw / 2, th / 2
    cv.clipPath(crown_path(tw, th, st.cut), skia.ClipOp.kIntersect, True)
    if st.field_a > 0.001:
        fr = skia.RRect.MakeRectXY(skia.Rect(cx - 161.7 * TS, cy - 39.7 * TS, cx + 161.3 * TS, cy + 16.0 * TS), 18 * TS, 18 * TS)
        cv.drawRRect(fr, paint('#E8EDFE', alpha=st.field_a))
    if DETAIL:
        # paper grain (multiplied, so it shows on both sides of the paper)
        gp = skia.Paint(BlendMode=skia.BlendMode.kMultiply); gp.setAlphaf(clamp(st.cut * 1.6))
        m = skia.Matrix(); m.setScale(TS / 4.0, TS / 4.0)
        gp.setShader(grain_image().makeShader(skia.TileMode.kRepeat, skia.TileMode.kRepeat, SAMP_L, m))
        cv.drawRect(skia.Rect(0, 0, tw, th), gp)
        # fine side veins on each petal
        if st.veins > 0.001:
            g = st.veins
            for uc in PETAL_UC:
                x = (uc + 1) / 2 * tw
                ybot = (-0.30 + 1) / 2 * th
                for sd in (-1, 1):
                    for j, (dx, h) in enumerate(((0.030, 0.22), (0.075, 0.16), (0.120, 0.10))):
                        q = skia.Path(); y0 = ybot - (0.05 + 0.07 * j) * th * g
                        q.moveTo(x + sd * 0.012 * tw / 2, y0)
                        q.quadTo(x + sd * dx * 0.6 * tw / 2, y0 - h * 0.5 * th * g, x + sd * dx * tw / 2 * g, y0 - h * th * g)
                        vp3 = paint('#B9C7F8', alpha=0.45 * g); vp3.setStyle(skia.Paint.kStroke_Style)
                        vp3.setStrokeWidth(0.7 * TS); vp3.setStrokeCap(skia.Paint.kRound_Cap)
                        cv.drawPath(q, vp3)
        # a faint crease where the petals will fold out
        hy = (VH + 1) / 2 * th
        cp = paint('#D8DCEA', alpha=0.35 * clamp(st.cut)); cp.setStyle(skia.Paint.kStroke_Style); cp.setStrokeWidth(0.9 * TS)
        cv.drawLine(0, hy + 2 * TS, tw, hy + 2 * TS, cp)
    if st.veins > 0.001:
        vp = paint('#AFC0F8', alpha=0.75 * st.veins); vp.setStyle(skia.Paint.kStroke_Style)
        vp.setStrokeWidth(1.3 * TS); vp.setStrokeCap(skia.Paint.kRound_Cap)
        g = st.veins
        for uc in PETAL_UC:
            x = (uc + 1) / 2 * tw
            ytop = (-0.86 + 1) / 2 * th; ybot = (-0.30 + 1) / 2 * th
            y1 = ybot + (ytop - ybot) * g
            cv.drawLine(x, ybot, x, y1, vp)
            for sd in (-1, 1):
                q = skia.Path(); q.moveTo(x, ybot + 0.02 * th)
                q.quadTo(x + sd * 0.06 * tw / 2, ybot - 0.18 * th * g, x + sd * 0.11 * tw / 2 * g, ybot - 0.34 * th * g)
                vp2 = paint('#AFC0F8', alpha=0.55 * st.veins); vp2.setStyle(skia.Paint.kStroke_Style)
                vp2.setStrokeWidth(1.0 * TS); vp2.setStrokeCap(skia.Paint.kRound_Cap)
                cv.drawPath(q, vp2)
    if st.word_glow > 0.001 and st.words:
        hal = skia.Paint(AntiAlias=True, Color=hexc('#FFFFFF'), MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, 6 * TS))
        hal.setAlphaf(0.9 * st.word_glow)
        for (w, x, b, sz) in st.words:
            cv.drawString(w, cx + x * TS, cy + b * TS, _font(sz, TS), hal)
    if st.words:
        wp = paint(st.word_col)
        for (w, x, b, sz) in st.words:
            cv.drawString(w, cx + x * TS, cy + b * TS, _font(sz, TS), wp)
    cv.restore()
    # navy edge on the petals (part of the paper, so it is depth-correct on both sides)
    if st.cut > 0.001 and st.outline > 0.001:
        if DETAIL:
            cv.save(); cv.clipRRect(rr, True); cv.clipPath(crown_path(tw, th, st.cut), skia.ClipOp.kIntersect, True)
            wp2 = paint('#FFFFFF', alpha=0.85 * clamp(st.cut * 2)); wp2.setStyle(skia.Paint.kStroke_Style)
            wp2.setStrokeWidth(6.0 * TS); wp2.setStrokeJoin(skia.Paint.kRound_Join)
            wp2.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, 0.8 * TS))
            cv.drawPath(crown_path(tw, th, st.cut, closed=False), wp2)
            cv.restore()
        ep = paint(NAVY, alpha=clamp(st.outline) * clamp(st.cut * 3)); ep.setStyle(skia.Paint.kStroke_Style)
        ep.setStrokeWidth(2.6 * TS); ep.setStrokeJoin(skia.Paint.kRound_Join)
        cv.save(); cv.clipRRect(rr, True)
        cv.drawPath(crown_path(tw, th, st.cut, closed=False), ep)
        cv.restore()
    return surf.makeImageSnapshot()

# ---------------- colours ----------------
def _c(h): return rgb(h) / 255.0

def vertex_colors(st, U, V, nz, nl, S_):
    paper = _c(st.paper)
    sh = clamp(max(st.curl * 1.4, (abs(st.rx) + abs(st.ry)) / 40.0))
    tipk = np.clip((-0.22 - V) / 0.62, 0, 1); tipk = tipk * tipk * (3 - 2 * tipk)
    base = paper + (_c(TINT) - paper) * (st.tint * tipk)[..., None]
    front = base * (1 - sh * (0.07 * (1 - nl[..., None]) + 0.10 * (1 - np.clip(nz, 0, 1)[..., None]) ** 2))
    if DETAIL:
        # roundness: darker toward the silhouette, a soft shade low on the cup, a touch of cool bounce light from below
        ao = np.clip((V - 0.55) / 0.45, 0, 1) ** 1.5 * sh   # only once the paper bends
        front = front * (1 - 0.10 * (1 - np.clip(nz, 0, 1)[..., None]) ** 1.5 - 0.12 * ao[..., None])
        front = front + (_c('#DDE5FF') - front) * (0.10 * ao * (1 - np.clip(nz, 0, 1)))[..., None]
        front = front * (1 + 0.04 * sh * nl[..., None])
    front = front * (1 - st.cool * (1 - np.array([0.91, 0.93, 1.0])))
    # the cup glows softly from inside once it has bloomed
    cupk = np.exp(-((V - 0.05) / 0.55) ** 2) * (V > VH - 0.1)
    front = front + (_c('#FFEBD2') - front) * (0.42 * st.warm * cupk)[..., None]
    # inside: closed bud is shaded paper; open, it warms toward the heart
    inner_closed = paper * 0.90 * np.array([0.97, 0.97, 1.0])
    inner_closed = inner_closed * (1 - st.cool * (1 - np.array([0.91, 0.93, 1.0])))
    hk = np.clip(1 - S_ * 1.1, 0, 1) * (V < VH + 0.5)
    inner_open = _c('#FFF4E2') + (_c(INNER_WARM) - _c('#FFF4E2')) * hk[..., None]
    inner_open = inner_open + (_c(TINT) - inner_open) * (0.35 * st.tint * tipk ** 1.5)[..., None]
    if DETAIL:
        # deeper warm at the very base of each petal (inside), lighter at the tips
        inner_open = inner_open * (1 - 0.06 * np.clip(1 - S_ * 2.5, 0, 1)[..., None]) * (1 + 0.03 * nl[..., None])
    inner = inner_closed + (inner_open - inner_closed) * clamp(st.warm)
    return np.clip(front, 0, 1), np.clip(inner, 0, 1)

# ---------------- mesh ----------------
def _grid(st):
    us, vs, ps = [], [], []
    v = np.linspace(-1, 1, NV // st.lod + 1)
    for k in range(NPET):
        u = np.linspace(-1 + 0.4 * k, -1 + 0.4 * (k + 1), COLS // st.lod + 1)
        U, V = np.meshgrid(u, v)
        us.append(U); vs.append(V); ps.append(np.full(U.shape, k))
    return us, vs, ps

def flower_bounds(st):
    xs, ys = [], []
    for U, V, P in zip(*_grid(st)):
        x, y, z = surface(st, U[::4, ::3], V[::4, ::3], P[::4, ::3])
        X, Y, Z = project(st, x, y, z)
        xs += [X.min(), X.max()]; ys += [Y.min(), Y.max()]
    return min(xs) - 8, min(ys) - 8, max(xs) + 8, max(ys) + 8

def draw_heart_core(cv, st, hx, hy):
    """the flower's heart: a warm disc with small blue stamens, seen from above (squashed by the tilt)."""
    a = clamp(st.heart)
    if a <= 0.01: return
    s = st.scale
    tilt = max(0.30, math.sin(math.radians(abs(st.rx) + 12)))
    cv.save(); cv.translate(hx, hy); cv.rotate(-st.rz); cv.scale(1, tilt)
    r = 19 * s * (0.6 + 0.4 * a)
    g = skia.GradientShader.MakeRadial((0, 0), r * 1.7, [hexc('#FFF3DF', int(230 * a)), hexc('#FFE3BD', int(140 * a)), hexc('#FFE3BD', 0)], [0, 0.55, 1])
    cv.drawCircle(0, 0, r * 1.7, skia.Paint(Shader=g, AntiAlias=True))
    for i in range(7):
        ang = 2 * math.pi * i / 7 + 0.3
        rr = r * (0.55 if i % 2 else 0.75) * a
        x, y = rr * math.cos(ang), rr * math.sin(ang)
        cv.drawCircle(x, y, 3.0 * s * a, paint(BTN, alpha=a))
        cv.drawCircle(x - 0.8 * s, y - 0.9 * s, 1.1 * s * a, paint(PERI2, alpha=a))
    if DETAIL:
        for i in range(12):
            ang = 2 * math.pi * i / 12 + 0.1
            rr = r * 0.95 * a
            x, y = rr * math.cos(ang), rr * math.sin(ang)
            sp_ = paint(EVE, alpha=0.6 * a); sp_.setStyle(skia.Paint.kStroke_Style); sp_.setStrokeWidth(0.8 * s)
            cv.drawLine(x * 0.35, y * 0.35, x, y, sp_)
            cv.drawCircle(x, y, 1.6 * s * a, paint(BTN, alpha=a))
    cv.drawCircle(0, 0, 4.2 * s * a, paint(EVE, alpha=a))
    cv.drawCircle(-1.0 * s, -1.2 * s, 1.5 * s * a, paint(PERI2, alpha=a))
    cv.restore()

def draw_body(cv, st: FState):
    tex = make_texture(st)
    tw, th = tex.width(), tex.height()
    R = _rot(st.rx, st.ry, st.rz)
    allX, allY, allZ, allTU, allTV, allF, allB, tris = [], [], [], [], [], [], [], []
    off = 0
    L = np.array([-0.45, -0.55, 0.70]); L /= np.linalg.norm(L)
    for U, V, P in zip(*_grid(st)):
        x, y, z = surface(st, U, V, P)
        X, Y, Z = project(st, x, y, z)
        P3 = np.stack([x, y, z], -1) @ R.T
        du = np.gradient(P3, axis=1); dv = np.gradient(P3, axis=0)
        N = np.cross(dv, du); N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
        # outward normal: away from the axis
        c = max(st.curl, 1e-4); r0 = SHEET_W / (2 * math.pi * c)
        ax = np.stack([np.zeros_like(x), y, np.full_like(x, -r0)], -1) @ R.T
        outv = P3 - ax
        sgn = np.sign(np.sum(N * outv, -1, keepdims=True)); sgn[sgn == 0] = 1
        if st.curl < 0.05:
            sgn = np.sign(N[..., 2:3]) + (N[..., 2:3] == 0)
        N = N * sgn
        nz = N[..., 2]; nl = np.clip(N @ L, 0, 1)
        S_ = np.clip((VH - V) / (VH + 1), 0, 1)
        fc, bc = vertex_colors(st, U, V, nz, nl, S_)
        nr, nc = U.shape
        i0 = np.arange(nr - 1)[:, None] * nc + np.arange(nc - 1)[None, :]
        a_, b_, c_, d_ = i0, i0 + 1, i0 + nc, i0 + nc + 1
        t = np.concatenate([np.stack([a_, b_, d_], -1).reshape(-1, 3), np.stack([a_, d_, c_], -1).reshape(-1, 3)]) + off
        tris.append(t)
        allX.append(X.ravel()); allY.append(Y.ravel()); allZ.append(Z.ravel())
        allTU.append(((U + 1) / 2 * tw).ravel()); allTV.append(((V + 1) / 2 * th).ravel())
        allF.append(fc.reshape(-1, 3)); allB.append(bc.reshape(-1, 3))
        off += U.size
    X = np.concatenate(allX); Y = np.concatenate(allY); Z = np.concatenate(allZ)
    TU = np.concatenate(allTU); TV = np.concatenate(allTV)
    FC = np.concatenate(allF); BC = np.concatenate(allB)
    T = np.concatenate(tris)
    p0, p1, p2 = T[:, 0], T[:, 1], T[:, 2]
    cross = (X[p1] - X[p0]) * (Y[p2] - Y[p0]) - (Y[p1] - Y[p0]) * (X[p2] - X[p0])
    # which winding is the outside? decide from the middle of the front petal's cup
    back_t = cross < 0
    depth = (Z[p0] + Z[p1] + Z[p2]) / 3
    order = np.argsort(depth)
    # the heart sits on the axis just above the hinge
    hx, hy, hz = axis_point(st, hinge_y(st) + 8.0)
    def batch(idx):
        if len(idx) == 0: return
        TT = T[idx]
        bt = back_t[idx]
        cols = np.where(bt[:, None, None], BC[TT], FC[TT]).reshape(-1, 3)
        TT = TT.ravel()
        pos = [skia.Point(float(X[i]), float(Y[i])) for i in TT]
        tx = [skia.Point(float(TU[i]), float(TV[i])) for i in TT]
        cc = (np.clip(cols, 0, 1) * 255).astype(int)
        colors = [skia.ColorSetARGB(255, int(r), int(g), int(b)) for r, g, b in cc]
        vt = skia.Vertices.MakeCopy(skia.Vertices.kTriangles_VertexMode, pos, tx, colors)
        pt = skia.Paint(AntiAlias=True)
        pt.setShader(tex.makeShader(skia.TileMode.kClamp, skia.TileMode.kClamp, SAMP_L))
        cv.drawVertices(vt, pt, skia.BlendMode.kModulate)
    if st.heart > 0.01:
        far = order[depth[order] < hz]; near = order[depth[order] >= hz]
        batch(far); draw_heart_core(cv, st, hx, hy); batch(near)
    else:
        batch(order)
    return back_t

def draw_flower_head(canvas, st: FState, ss_extra=2):
    """the paper bud / flower (mesh only) into `canvas` in stage pt. Supersampled."""
    if st.opacity <= 0.002: return
    x0, y0, x1, y1 = flower_bounds(st)
    pad = 12
    x0 -= pad; y0 -= pad; x1 += pad; y1 += pad
    ss = S * ss_extra
    sw, sh = int((x1 - x0) * ss) + 2, int((y1 - y0) * ss) + 2
    surf = skia.Surface(sw, sh)
    cv = surf.getCanvas(); cv.clear(skia.ColorTRANSPARENT)
    cv.scale(ss, ss); cv.translate(-x0, -y0)
    lp = skia.Paint()
    if st.outline > 0.001:
        lp.setImageFilter(LN.outline_filter(st.outline, ss))
    cv.saveLayer(None, lp)
    draw_body(cv, st)
    if st.shimmer > 0.01:
        bx, by, _ = point(st, 0.0, 0.40)
        r = 62 * st.scale
        g = skia.GradientShader.MakeRadial((bx, by), r, [hexc('#FFF6E8', int(150 * clamp(st.shimmer))), hexc('#FFEFD8', int(80 * clamp(st.shimmer))), hexc('#FFEFD8', 0)], [0, 0.6, 1])
        cv.drawCircle(bx, by, r, skia.Paint(Shader=g, AntiAlias=True, BlendMode=skia.BlendMode.kSrcATop))
    cv.restore()
    img = surf.makeImageSnapshot()
    p = skia.Paint(AntiAlias=True); p.setAlphaf(clamp(st.opacity))
    if st.blur > 0.01:
        p.setImageFilter(blur_filter(st.blur))
    canvas.drawImageRect(img, skia.Rect(x0, y0, x0 + sw / ss, y0 + sh / ss), SAMP_L, p)

def bottom_point(st):
    return point(st, 0.0, 1.0)

def place_on(st, attach):
    """move the head so its bottom sits on `attach` (stage pt)."""
    bx, by, _ = bottom_point(st)
    st.cx += attach[0] - bx; st.cy += attach[1] - by
    return st

# ---------------- calyx, stem and leaves (flat shapes) ----------------
def draw_calyx(canvas, x, y, rz, s, k=1.0, alpha=1.0):
    """three small pointed sepals hugging the bottom of the bud."""
    if k <= 0.01 or alpha <= 0.01: return
    canvas.save(); canvas.translate(x, y); canvas.rotate(-rz); canvas.scale(s, s)
    op = paint(NAVY, alpha=alpha); op.setStyle(skia.Paint.kStroke_Style); op.setStrokeWidth(2.0); op.setStrokeJoin(skia.Paint.kRound_Join)
    for ang, ln, w in ((-58, 14, 9), (58, 14, 9), (0, 15, 10)):
        canvas.save(); canvas.rotate(ang * k)
        h = ln * k
        p = skia.Path(); p.moveTo(-w / 2, 4); p.quadTo(-w * 0.55, -h * 0.55, 0, -h); p.quadTo(w * 0.55, -h * 0.55, w / 2, 4); p.close()
        canvas.drawPath(p, paint(STEM, alpha=alpha)); canvas.drawPath(p, op)
        q = skia.Path(); q.moveTo(-w * 0.12, 0); q.quadTo(-w * 0.18, -h * 0.4, 0, -h * 0.72)
        hp = paint(STEM_HI, alpha=alpha * 0.9); hp.setStyle(skia.Paint.kStroke_Style); hp.setStrokeWidth(1.6); hp.setStrokeCap(skia.Paint.kRound_Cap)
        canvas.drawPath(q, hp)
        canvas.restore()
    # a little round knot where the stem joins
    canvas.drawCircle(0, 5, 5.0, paint(STEM, alpha=alpha)); canvas.drawCircle(0, 5, 5.0, op)
    canvas.restore()

def stem_curve(base, top, top_ang, lean):
    """cubic from the base (on the floor) to the top. top_ang: direction at the top (deg from up, + = right)."""
    bx, by = base; tx, ty = top
    L = math.hypot(tx - bx, ty - by)
    a = math.radians(top_ang)
    p1 = (bx + 0.10 * lean, by - 0.42 * L)
    p2 = (tx - 0.36 * L * math.sin(a), ty + 0.36 * L * math.cos(a))
    return (bx, by), p1, p2, (tx, ty)

def bez(P, t):
    (x0, y0), (x1, y1), (x2, y2), (x3, y3) = P
    m = 1 - t
    x = m ** 3 * x0 + 3 * m * m * t * x1 + 3 * m * t * t * x2 + t ** 3 * x3
    y = m ** 3 * y0 + 3 * m * m * t * y1 + 3 * m * t * t * y2 + t ** 3 * y3
    dx = 3 * m * m * (x1 - x0) + 6 * m * t * (x2 - x1) + 3 * t * t * (x3 - x2)
    dy = 3 * m * m * (y1 - y0) + 6 * m * t * (y2 - y1) + 3 * t * t * (y3 - y2)
    return x, y, math.degrees(math.atan2(dx, -dy))

def draw_stem(canvas, P, grow=1.0, s=1.0, alpha=1.0, width=7.0):
    """stem drawn from the base up to `grow` of its length."""
    if grow <= 0.002 or alpha <= 0.01: return
    path = skia.Path()
    n = 40
    pts = [bez(P, grow * i / n)[:2] for i in range(n + 1)]
    path.moveTo(*pts[0])
    for q in pts[1:]: path.lineTo(*q)
    op = paint(NAVY, alpha=alpha); op.setStyle(skia.Paint.kStroke_Style); op.setStrokeWidth((width + 4.0) * s); op.setStrokeCap(skia.Paint.kRound_Cap); op.setStrokeJoin(skia.Paint.kRound_Join)
    canvas.drawPath(path, op)
    sp = paint(STEM, alpha=alpha); sp.setStyle(skia.Paint.kStroke_Style); sp.setStrokeWidth(width * s); sp.setStrokeCap(skia.Paint.kRound_Cap); sp.setStrokeJoin(skia.Paint.kRound_Join)
    canvas.drawPath(path, sp)
    hp = paint(STEM_HI, alpha=alpha); hp.setStyle(skia.Paint.kStroke_Style); hp.setStrokeWidth(1.6 * s); hp.setStrokeCap(skia.Paint.kRound_Cap)
    q = skia.Path(); pts2 = [(x - 1.3 * s, y) for x, y in pts[int(n * 0.08):int(n * 0.9) + 1]]
    if len(pts2) > 1:
        q.moveTo(*pts2[0])
        for p_ in pts2[1:]: q.lineTo(*p_)
        canvas.drawPath(q, hp)

def leaf_path(length, width):
    p = skia.Path()
    p.moveTo(0, 0)
    p.cubicTo(width * 0.55, -length * 0.15, width * 0.62, -length * 0.70, 0, -length)
    p.cubicTo(-width * 0.62, -length * 0.70, -width * 0.55, -length * 0.15, 0, 0)
    p.close()
    return p

def draw_leaf(canvas, x, y, ang, k, s=1.0, alpha=1.0, length=46.0, width=24.0, curl=0.0):
    """a leaf standing on (x, y), pointing `ang` degrees from up (+ = right). k = unfurl (0..1, may overshoot)."""
    if k <= 0.01 or alpha <= 0.01: return
    canvas.save(); canvas.translate(x, y); canvas.rotate(ang); canvas.scale(s, s)
    kk = max(k, 0)
    canvas.scale(clamp(0.35 + 0.65 * kk, 0, 1.3), kk)
    p = leaf_path(length, width * (1 - 0.35 * curl))
    canvas.drawPath(p, paint(STEM, alpha=alpha))
    # lighter half of the leaf (it catches the light)
    canvas.save(); canvas.clipPath(p, skia.ClipOp.kIntersect, True)
    canvas.drawRect(skia.Rect(-width, -length * 1.1, 0, 2), paint(STEM_HI, alpha=alpha * 0.85))
    canvas.restore()
    if DETAIL:
        canvas.save(); canvas.clipPath(p, skia.ClipOp.kIntersect, True)
        g = skia.GradientShader.MakeLinear([(0, 0), (0, -length)], [hexc('#2F47B8', int(90 * alpha)), hexc('#2F47B8', 0), hexc('#FFFFFF', int(50 * alpha))], [0, 0.45, 1])
        canvas.drawRect(skia.Rect(-width, -length * 1.1, width, 2), skia.Paint(Shader=g))
        vp = paint(NAVY, alpha=alpha * 0.30); vp.setStyle(skia.Paint.kStroke_Style); vp.setStrokeWidth(0.8); vp.setStrokeCap(skia.Paint.kRound_Cap)
        for j in range(4):
            y0 = -length * (0.18 + 0.17 * j)
            for sd in (-1, 1):
                q = skia.Path(); q.moveTo(0, y0); q.quadTo(sd * width * 0.20, y0 - length * 0.05, sd * width * 0.34 * (1 - 0.18 * j), y0 - length * 0.13)
                canvas.drawPath(q, vp)
        # light catching the edge
        ep = paint('#FFFFFF', alpha=alpha * 0.45); ep.setStyle(skia.Paint.kStroke_Style); ep.setStrokeWidth(1.6)
        canvas.save(); canvas.translate(-0.9, 0.6); canvas.drawPath(p, ep); canvas.restore()
        canvas.restore()
    op = paint(NAVY, alpha=alpha); op.setStyle(skia.Paint.kStroke_Style); op.setStrokeWidth(2.0 / max(kk, 0.3)); op.setStrokeJoin(skia.Paint.kRound_Join)
    canvas.drawPath(p, op)
    mp = paint(NAVY, alpha=alpha * 0.55); mp.setStyle(skia.Paint.kStroke_Style); mp.setStrokeWidth(1.2); mp.setStrokeCap(skia.Paint.kRound_Cap)
    q = skia.Path(); q.moveTo(0, -2); q.quadTo(width * 0.06, -length * 0.5, 0, -length * 0.82)
    canvas.drawPath(q, mp)
    canvas.restore()

# ---------------- word layout ----------------
def flower_layout(text):
    out, sz, n = LN.lantern_layout(text)
    dy = 3.0
    return [(w, x, b + dy, s) for (w, x, b, s) in out], sz, n
