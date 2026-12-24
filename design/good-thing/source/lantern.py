"""The good-thing lantern: one paper sheet that is a flat card, curls into a cylinder and swells into a cat lantern.
Rendered as a textured 3D mesh (u across the sheet, v down the sheet), all a pure function of its parameters."""
import math
from dataclasses import dataclass, field
import numpy as np
import skia
from scipy.interpolate import PchipInterpolator
from common import *

R_MAX = 72.0        # lantern radius at its widest (pt, scale 1)
SHEET_W = 366.0     # the card's width = the lantern's circumference before it swells
SHEET_H_L = 120.0   # sheet height once it has breathed in
F_PERSP = 1100.0
NU, NV = 72, 44
PLEAT_A = 3.2   # pleat depth in pt (v2)

# lantern silhouette as a body of revolution: v (-1 top .. 1 bottom) -> (radius / R_MAX, y in pt)
_PV = [-1.00, -0.92, -0.82, -0.70, -0.50, -0.25, 0.25, 0.50, 0.70, 0.85, 1.00]
_PR = [0.00, 0.50, 0.72, 0.84, 0.94, 0.99, 0.985, 0.90, 0.74, 0.55, 0.34]
_PY = [-71.0, -69.0, -64.0, -55.5, -38.5, -18.5, 18.5, 35.0, 46.0, 52.5, 55.5]
prof_r = PchipInterpolator(_PV, _PR)
prof_y = PchipInterpolator(_PV, _PY)
EAR_V, EAR_U = -0.80, 0.235  # where the ears sit on the dome (u = +-0.215 -> +-39 deg)

@dataclass
class LState:
    cx: float = 142.0; cy: float = 538.0
    scale: float = 1.0
    sheet_h: float = SHEET_H_L
    curl: float = 1.0        # 0 flat card .. 1 closed cylinder
    swell: float = 1.0       # 0 cylinder .. 1 lantern shape (may overshoot)
    corner: float = 0.0      # card corner radius (pt)
    rx: float = 6.0; ry: float = 0.0; rz: float = 0.0   # tilt (deg): rx top toward us, ry turn, rz roll
    spin: float = 0.0        # turn about the lantern's own axis (deg, + shows more of the left side)
    ribs: float = 1.0
    outline: float = 1.0
    ears: tuple = (1.0, 1.0) # pop progress of left / right ear (spring values, may overshoot)
    fill: float = 0.0        # light fill 0..1 (bottom to top)
    glow: float = 0.0        # overall lit amount 0..1 (outer glow, inside light)
    pulse: float = 0.0       # extra brightness for the light wave 0..1
    words: list = field(default_factory=list)  # [(text, x_left, baseline, size)] in sheet pt from the sheet centre
    word_col: str = '#2F3550'
    word_glow: float = 0.0
    field_a: float = 0.0     # the blue input field behind the words (card only)
    highlight: float = 1.0
    paper: str = '#FFFFFF'   # paper colour (white card -> cream lantern)
    opacity: float = 1.0
    blur: float = 0.0        # depth blur (pt)
    cool: float = 0.0        # evening shade on unlit paper (0..1)
    glare: float = -1.0      # position of a soft light band sweeping across the paper (0..1 across), <0 = none
    glare_a: float = 0.0
    shimmer: float = 0.0     # soft inner light while the lantern forms (not lit yet)
    pleat: float = 0.0       # v2: accordion pleats in the paper (0..1)

# ---------------- geometry ----------------
def _rot(rx, ry, rz):
    a, b, c = map(math.radians, (rx, ry, rz))
    Rx = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    Ry = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    Rz = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Rz @ Ry @ Rx

def surface(st: LState, u, v):
    """3D points (x right, y down, z toward viewer) relative to the lantern centre, before tilt. u,v arrays."""
    c = max(st.curl, 1e-4)
    Wc = SHEET_W
    r0 = Wc / (2 * math.pi * c)           # radius of the bend
    phi = u * math.pi * c + math.radians(st.spin) * st.curl
    m = st.swell
    rl = R_MAX * prof_r(np.clip(v, -1, 1))
    rr = r0 + m * (rl - Wc / (2 * math.pi))
    yflat = v * st.sheet_h / 2
    y = yflat + clamp(m, 0, 1.2) * (prof_y(np.clip(v, -1, 1)) - yflat)
    if st.pleat > 0.001:
        # accordion pleats: 12 folds round the lantern, pushed along the paper's normal
        # softer on the front where the words sit, so they stay easy to read
        win = 1 - 0.8 * np.exp(-(u / 0.30) ** 2) * np.exp(-(v / 0.60) ** 2)
        rr = rr + st.pleat * PLEAT_A * np.cos(12 * math.pi * u) * np.clip(1.15 - np.abs(v) ** 6, 0, 1) * win
    x = rr * np.sin(phi)
    z = rr * np.cos(phi) - r0
    return x, y, z

def project(st: LState, x, y, z):
    R = _rot(st.rx, st.ry, st.rz)
    P = np.stack([x, y, z], -1) @ R.T
    X, Y, Z = P[..., 0], P[..., 1], P[..., 2]
    f = F_PERSP / (F_PERSP - Z * st.scale)
    return st.cx + X * st.scale * f, st.cy + Y * st.scale * f, Z

def point(st: LState, u, v):
    x, y, z = surface(st, np.array([u]), np.array([v]))
    X, Y, Z = project(st, x, y, z)
    return float(X[0]), float(Y[0]), float(Z[0])

# ---------------- texture ----------------
TS = 4  # texture px per sheet pt
_tex_font = {}
def _font(sz):
    return font('Caveat-Bold', sz * TS)

def make_texture(st: LState):
    tw, th = int(SHEET_W * TS), int(st.sheet_h * TS)
    surf = skia.Surface(tw, th)
    cv = surf.getCanvas(); cv.clear(skia.ColorTRANSPARENT)
    rr = skia.RRect.MakeRectXY(skia.Rect(0, 0, tw, th), st.corner * TS, st.corner * TS)
    cv.drawRRect(rr, paint('#FFFFFF'))
    cx, cy = tw / 2, th / 2
    if st.field_a > 0.001:
        fr = skia.RRect.MakeRectXY(skia.Rect(cx - 161.7 * TS, cy + (-39.7 - 0) * TS, cx + 161.3 * TS, cy + 16.0 * TS), 18 * TS, 18 * TS)
        cv.drawRRect(fr, paint('#E8EDFE', alpha=st.field_a))
    if st.ribs > 0.001:
        rp = paint('#E6CC9C', alpha=0.85 * st.ribs); rp.setStrokeWidth(1.5 * TS); rp.setStyle(skia.Paint.kStroke_Style)
        for k in range(-5, 7):
            x = cx + (k / 6.0) * tw / 2
            # ribs grow from the middle rib outward, and from the centre line up and down
            g = clamp(st.ribs * 1.9 - abs(k) / 6.0 * 0.9)
            if g <= 0.001: continue
            h2 = th / 2 * (g * g * (3 - 2 * g))
            cv.drawLine(x, cy - h2, x, cy + h2, rp)
        # soft paper band near top and bottom rims
    if st.highlight > 0.001 and st.ribs > 0.001:
        hp = paint('#FFFFFF', alpha=0.9 * st.highlight * st.ribs); hp.setStrokeWidth(3.2 * TS); hp.setStyle(skia.Paint.kStroke_Style)
        hp.setStrokeCap(skia.Paint.kRound_Cap)
        x = cx - 0.30 * tw / 2
        cv.drawLine(x, th * 0.24, x - 3 * TS, th * 0.44, hp)
    # a soft band of light glides across the paper while it changes
    if st.glare_a > 0.001 and st.glare > -0.5:
        gx = -0.3 * tw + st.glare * 1.6 * tw
        w = 0.16 * tw
        sh = skia.GradientShader.MakeLinear([(gx - w, -0.25 * th), (gx + w, 0.25 * th)],
              [hexc('#FFFFFF', 0), hexc('#FFFFFF', int(255 * 0.75 * st.glare_a)), hexc('#FFFFFF', 0)], [0, 0.5, 1])
        cv.drawRect(skia.Rect(0, 0, tw, th), skia.Paint(Shader=sh, BlendMode=skia.BlendMode.kSrcATop))
    # glow halo behind the words once lit
    if st.word_glow > 0.001 and st.words:
        hal = skia.Paint(AntiAlias=True, Color=hexc('#FFFFFF'), MaskFilter=skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, 7 * TS))
        hal.setAlphaf(0.95 * st.word_glow)
        for (w, x, b, sz) in st.words:
            cv.drawString(w, cx + x * TS, cy + b * TS, _font(sz), hal)
    if st.words:
        wp = paint(st.word_col)
        for (w, x, b, sz) in st.words:
            cv.drawString(w, cx + x * TS, cy + b * TS, _font(sz), wp)
    return surf.makeImageSnapshot()

# ---------------- colours per vertex ----------------
def _c(h): return rgb(h) / 255.0

def vertex_colors(st, u, v, nz, nl, back):
    paper = _c(st.paper)
    sh = clamp(max(st.curl * 1.4, (abs(st.rx) + abs(st.ry)) / 40.0))  # the flat card only shades when it tilts
    pk = 0.06 + 0.10 * st.pleat
    unlit = paper * (1 - sh * (pk * (1 - nl[..., None]) + 0.09 * (1 - np.clip(nz, 0, 1)[..., None]) ** 2))
    unlit = unlit * (1 - st.cool * (1 - np.array([0.91, 0.93, 1.0])))
    # inside light: rises from the bottom (v=1) to the top (v=-1)
    level = 1 - 2 * st.fill  # v above this is still dark
    k = np.clip((v - level) / 0.35 + 0.5, 0, 1) * (st.fill > 0)
    k = k * k * (3 - 2 * k)
    litc = _c(LIT)
    core = _c('#FFFCF6')
    cen = np.clip(nz, 0, 1)[..., None] ** 1.5
    lit = litc * (0.97 + 0.03 * cen) + (core - litc) * np.clip(cen * 1.4, 0, 1) ** 0.8
    if st.pleat > 0.001:
        lit = lit * (1 - 0.07 * st.pleat * (1 - nl[..., None]))
    lit = lit * (1 + 0.10 * st.pulse)
    col = unlit + (lit - unlit) * k[..., None]
    if back is not None:
        inner_unlit = paper * 0.86 * np.array([1.0, 0.97, 0.92])
        inner_lit = _c('#FFE3BD')
        inner = inner_unlit + (inner_lit - inner_unlit) * k[..., None]
        col = np.where(back[..., None], inner, col)
    return np.clip(col, 0, 1)

# ---------------- drawing ----------------
def ear_path(base_x, base_y, side, k, scale, tilt_deg):
    """an outward-leaning cat ear standing on (base_x, base_y). side -1 left, +1 right. k = pop progress."""
    h = 35 * k * scale; wb = 44 * scale
    a = math.radians(side * (16 + 6 * (1 - min(k, 1))) + tilt_deg)
    ax, ay = math.cos(a), math.sin(a)      # across
    ux, uy = math.sin(a), -math.cos(a)     # up
    def P(dx, dy):
        return (base_x + dx * ax + dy * ux, base_y + dx * ay + dy * uy)
    p = skia.Path()
    bl = P(-wb / 2, -6 * scale); br = P(wb / 2, -6 * scale)
    tip = P(side * 3 * scale, h)
    c1 = P(-wb * 0.32, h * 0.62); c2 = P(wb * 0.30, h * 0.62)
    p.moveTo(*bl)
    p.quadTo(c1[0], c1[1], tip[0], tip[1])
    p.quadTo(c2[0], c2[1], br[0], br[1])
    p.close()
    q = skia.Path()
    il = P(-wb * 0.26, h * 0.18); ir = P(wb * 0.26, h * 0.18); it = P(side * 3 * scale, h * 0.80)
    ci1 = P(-wb * 0.16, h * 0.55); ci2 = P(wb * 0.15, h * 0.55)
    q.moveTo(*il); q.quadTo(ci1[0], ci1[1], it[0], it[1]); q.quadTo(ci2[0], ci2[1], ir[0], ir[1]); q.close()
    return p, q

OUTLINE_PT = 2.2

def outline_filter(alpha, ss):
    """navy outline around everything drawn in the layer (soft round dilation)."""
    sig = OUTLINE_PT / 1.35   # layer filters work in the layer's own (pt) units
    K = 25.0
    cm = skia.ColorFilters.Matrix([0, 0, 0, 0, 0,  0, 0, 0, 0, 0,  0, 0, 0, 0, 0,  0, 0, 0, K, -1.75])
    dil = skia.ImageFilters.ColorFilter(cm,
                                        skia.ImageFilters.Blur(sig, sig))
    nav = skia.ImageFilters.ColorFilter(skia.ColorFilters.Blend(hexc(NAVY, int(255 * clamp(alpha))), skia.BlendMode.kSrcIn), dil)
    return skia.ImageFilters.Merge([nav, None])

def lantern_bounds(st):
    u = np.linspace(-1, 1, 25); v = np.linspace(-1, 1, 13)
    U, V = np.meshgrid(u, v)
    x, y, z = surface(st, U, V); X, Y, Z = project(st, x, y, z)
    return X.min() - 16 * st.scale, Y.min() - 48 * st.scale, X.max() + 16 * st.scale, Y.max()

def draw_body(cv, st: LState, ss):
    """ears + mesh + outline into the current canvas (already scaled to pt)."""
    nu = NU if st.pleat <= 0.001 else 144
    u = np.linspace(-1, 1, nu + 1); v = np.linspace(-1, 1, NV + 1)
    U, V = np.meshgrid(u, v)
    x, y, z = surface(st, U, V)
    X, Y, Z = project(st, x, y, z)
    # normals in view space
    R = _rot(st.rx, st.ry, st.rz)
    P3 = np.stack([x, y, z], -1) @ R.T
    du = np.gradient(P3, axis=1); dv = np.gradient(P3, axis=0)
    N = np.cross(dv, du)  # outward-ish
    N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
    if N[NV // 2, nu // 2, 2] < 0: N = -N
    nz = N[..., 2]
    L = np.array([-0.45, -0.55, 0.70]); L /= np.linalg.norm(L)
    nl = np.clip((N @ L), 0, 1)
    # screen-space winding decides front/back per triangle
    tex = make_texture(st)
    tw, th = tex.width(), tex.height()
    TU = (U + 1) / 2 * tw; TV = (V + 1) / 2 * th
    i0 = np.arange(NV)[:, None] * (nu + 1) + np.arange(nu)[None, :]
    a, b, c_, d = i0, i0 + 1, i0 + nu + 1, i0 + nu + 2
    tris = np.concatenate([np.stack([a, b, d], -1).reshape(-1, 3), np.stack([a, d, c_], -1).reshape(-1, 3)])
    Xf, Yf, Zf = X.ravel(), Y.ravel(), Z.ravel()
    p0, p1, p2 = tris[:, 0], tris[:, 1], tris[:, 2]
    cross = (Xf[p1] - Xf[p0]) * (Yf[p2] - Yf[p0]) - (Yf[p1] - Yf[p0]) * (Xf[p2] - Xf[p0])
    back_t = cross < 0
    depth = (Zf[p0] + Zf[p1] + Zf[p2]) / 3
    cols_front = vertex_colors(st, U, V, nz, nl, None).reshape(-1, 3)
    cols_back = vertex_colors(st, U, V, nz, nl, np.ones_like(U, bool)).reshape(-1, 3)
    # ears behind the body
    ears = []
    for side, ek in ((-1, st.ears[0]), (1, st.ears[1])):
        if ek <= 0.01: continue
        ex, ey, ez = point(st, side * EAR_U, EAR_V)
        if math.cos(side * EAR_U * math.pi * st.curl + math.radians(st.spin) * st.curl) < 0.15: continue
        ears.append((side, ek, ex, ey))
    paper = _c(st.paper)
    earcol = paper * 0.97
    litk = clamp((st.fill - 0.75) / 0.25)
    earcol = earcol + (_c(LIT) - earcol) * litk
    for side, ek, ex, ey in ears:
        p, q = ear_path(ex, ey, side, ek, st.scale, -st.rz)
        cv.drawPath(p, paint(skia.Color4f(*earcol, 1.0).toColor()))
        cv.drawPath(q, paint(mix('#F7B3C4', '#FFC4C0', litk), alpha=min(1, ek)))
    # mesh: back faces first, then front faces far -> near
    def batch(mask, cols):
        idx = np.where(mask)[0]
        if len(idx) == 0: return
        idx = idx[np.argsort(depth[idx])]
        T = tris[idx].ravel()
        pos = [skia.Point(float(Xf[i]), float(Yf[i])) for i in T]
        tx = [skia.Point(float(TU.ravel()[i]), float(TV.ravel()[i])) for i in T]
        cc = (np.clip(cols[T], 0, 1) * 255).astype(int)
        colors = [skia.ColorSetARGB(255, int(r), int(g), int(b_)) for r, g, b_ in cc]
        vt = skia.Vertices.MakeCopy(skia.Vertices.kTriangles_VertexMode, pos, tx, colors)
        pt = skia.Paint(AntiAlias=True)
        pt.setShader(tex.makeShader(skia.TileMode.kClamp, skia.TileMode.kClamp, SAMP_L))
        cv.drawVertices(vt, pt, skia.BlendMode.kModulate)
    batch(back_t, cols_back)
    batch(~back_t, cols_front)

def draw_lantern(canvas, st: LState, ss_extra=2):
    """draw the hero lantern into `canvas` (stage pt space). Supersampled for clean edges."""
    if st.opacity <= 0.002: return
    x0, y0, x1, y1 = lantern_bounds(st)
    pad = 14
    x0 -= pad; y0 -= pad; x1 += pad; y1 += pad
    ss = S * ss_extra
    sw, sh = int((x1 - x0) * ss) + 2, int((y1 - y0) * ss) + 2
    surf = skia.Surface(sw, sh)
    cv = surf.getCanvas(); cv.clear(skia.ColorTRANSPARENT)
    cv.scale(ss, ss); cv.translate(-x0, -y0)
    lp = skia.Paint()
    if st.outline > 0.001:
        lp.setImageFilter(outline_filter(st.outline, ss))
    cv.saveLayer(None, lp)
    draw_body(cv, st, ss)
    if st.shimmer > 0.01:
        bx, by, _ = point(st, 0.0, 0.78)
        r = 66 * st.scale
        g = skia.GradientShader.MakeRadial((bx, by), r, [hexc('#FFF6E8', int(150 * clamp(st.shimmer))), hexc('#FFEFD8', int(90 * clamp(st.shimmer))), hexc('#FFEFD8', 0)], [0, 0.6, 1])
        cv.drawCircle(bx, by, r, skia.Paint(Shader=g, AntiAlias=True, BlendMode=skia.BlendMode.kSrcATop))
    if st.glow > 0.01:
        # light seen through the paper: a soft additive bloom clipped to the lantern
        # centred below the words so they stay easy to read
        bx, by, _ = point(st, 0.0, 0.62)
        r = 64 * st.scale
        g = skia.GradientShader.MakeRadial((bx, by), r, [hexc('#FFF1DC', int(170 * clamp(st.glow))), hexc('#FFE9C9', int(60 * clamp(st.glow))), hexc('#FFE9C9', 0)], [0, 0.6, 1])
        cv.drawCircle(bx, by, r, skia.Paint(Shader=g, AntiAlias=True, BlendMode=skia.BlendMode.kSrcATop))
    cv.restore()
    img = surf.makeImageSnapshot()
    p = skia.Paint(AntiAlias=True); p.setAlphaf(clamp(st.opacity))
    if st.blur > 0.01:
        p.setImageFilter(blur_filter(st.blur))
    canvas.drawImageRect(img, skia.Rect(x0, y0, x0 + sw / ss, y0 + sh / ss), SAMP_L, p)

def cap_point(st):
    """bottom-centre of the lantern (where the cap goes)."""
    return point(st, 0.0, 1.0)

def draw_cap(canvas, st: LState, k=1.0, dy=0.0, lit=0.0):
    """periwinkle cap under the lantern; k = drop-in progress (alpha), dy = extra offset."""
    if k <= 0.01: return
    bx, by, _ = cap_point(st)
    s = st.scale
    canvas.save(); canvas.translate(bx, by + dy); canvas.rotate(-st.rz)
    w, h = 54 * s, 13 * s
    body = skia.RRect.MakeRectXY(skia.Rect(-w / 2, -h * 0.35, w / 2, h * 0.65), h * 0.5, h * 0.5)
    pa = clamp(k)
    canvas.drawRRect(body, paint(mix(PERI, '#9DB3FA', lit * 0.5), alpha=pa))
    top = skia.RRect.MakeRectXY(skia.Rect(-w / 2 + 3 * s, -h * 0.35, w / 2 - 3 * s, h * 0.10), h * 0.25, h * 0.25)
    canvas.drawRRect(top, paint(mix(PERI2, '#C9D6FF', lit * 0.6), alpha=pa))
    op = paint(NAVY, alpha=pa); op.setStyle(skia.Paint.kStroke_Style); op.setStrokeWidth(OUTLINE_PT * s)
    canvas.drawRRect(body, op)
    canvas.restore()

def string_path(p0, p1, sag):
    p = skia.Path(); p.moveTo(*p0)
    mx, my = (p0[0] + p1[0]) / 2, (p0[1] + p1[1]) / 2 + sag
    p.quadTo(mx, my, *p1)
    return p

def draw_string(canvas, a, b, sag=0.0, alpha=1.0, bead=True, scale=1.0):
    if alpha <= 0.01: return
    sp = paint(NAVY, alpha=alpha); sp.setStyle(skia.Paint.kStroke_Style); sp.setStrokeWidth(1.7 * scale)
    sp.setStrokeCap(skia.Paint.kRound_Cap)
    canvas.drawPath(string_path(a, b, sag), sp)
    if bead:
        canvas.drawCircle(b[0], b[1], 5.2 * scale, paint(PERI, alpha=alpha))
        canvas.drawCircle(b[0] - 1.4 * scale, b[1] - 1.6 * scale, 1.8 * scale, paint(PERI2, alpha=alpha))
        op = paint(NAVY, alpha=alpha); op.setStyle(skia.Paint.kStroke_Style); op.setStrokeWidth(1.8 * scale)
        canvas.drawCircle(b[0], b[1], 5.2 * scale, op)

def draw_glow(canvas, cx, cy, amount, radius=150.0, scale=1.0):
    if amount <= 0.002: return
    r = radius * scale
    sh = skia.GradientShader.MakeRadial((cx, cy), r,
        [hexc('#FFF1DC', int(255 * 0.62 * clamp(amount))), hexc('#FFE9C9', int(255 * 0.26 * clamp(amount))), hexc('#FFE9C9', 0)],
        [0.0, 0.42, 1.0])
    canvas.drawCircle(cx, cy, r, skia.Paint(Shader=sh, AntiAlias=True))

def draw_floor_pool(canvas, cx, fy, amount, w=150.0):
    if amount <= 0.002: return
    canvas.save(); canvas.translate(cx, fy); canvas.scale(1, 0.22)
    sh = skia.GradientShader.MakeRadial((0, 0), w,
        [hexc('#FFEBD0', int(255 * 0.55 * clamp(amount))), hexc('#FFE9C9', int(255 * 0.18 * clamp(amount))), hexc('#FFE9C9', 0)], [0, 0.5, 1])
    canvas.drawCircle(0, 0, w, skia.Paint(Shader=sh, AntiAlias=True))
    canvas.restore()

# ---------------- word layout ----------------
def measure(word, size):
    return font('Caveat-Bold', size).measureText(word)

def lantern_layout(text):
    """lines of words centred on the sheet; returns ([(w, x, baseline, size)], size, lines).
    widths in sheet pt (x 1.236 on the lantern)."""
    words = text.split()
    best = None
    for nlines, maxw, smax, smin in ((1, 100, 27, 19), (2, 112, 24, 14.5), (3, 112, 19, 10.5)):
        sz = smax
        while sz >= smin - 1e-6:
            lines = _wrap(words, sz, maxw)
            if lines is not None and len(lines) <= nlines:
                best = (lines, sz); break
            sz -= 0.5
        if best: break
    if not best:
        sz = 10.5; best = (_wrap(words, sz, 112, force=True), sz)
    lines, sz = best
    lh = sz * 0.98
    out = []
    n = len(lines)
    y0 = -(n - 1) * lh / 2 + sz * 0.30  # baseline of first line, block centred slightly above the middle
    y0 -= 3.0
    sp = measure(' ', sz)
    for i, ln in enumerate(lines):
        lw = sum(measure(w, sz) for w in ln) + sp * (len(ln) - 1)
        x = -lw / 2
        for w in ln:
            out.append((w, x, y0 + i * lh, sz)); x += measure(w, sz) + sp
    return out, sz, len(lines)

def _wrap(words, sz, maxw, force=False):
    sp = measure(' ', sz)
    lines, cur, cw = [], [], 0
    for w in words:
        ww = measure(w, sz)
        if ww > maxw and not force: return None
        if cur and cw + sp + ww > maxw:
            lines.append(cur); cur, cw = [w], ww
        else:
            cw = cw + (sp if cur else 0) + ww; cur.append(w)
    if cur: lines.append(cur)
    return lines

CARD_SIZE = 28.0
def card_layout(text, card_cx=201.0, card_cy=444.0):
    """the words where the app shows them on the card (left aligned, x 52.5 pt, baseline 441 pt)."""
    sp = measure(' ', CARD_SIZE)
    x = 52.5 - card_cx; b = 441.0 - card_cy
    out = []; maxw = 300
    lx = x
    for w in text.split():
        ww = measure(w, CARD_SIZE)
        if lx > x and lx + ww - x > maxw:
            lx = x; b += CARD_SIZE * 1.0
        out.append((w, lx, b, CARD_SIZE)); lx += ww + sp
    return out
