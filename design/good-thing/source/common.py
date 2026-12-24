"""Shared helpers for Mei Pack 33 (Good thing lantern). All units are points on the 402 x 874 stage."""
import math, os
import numpy as np
import skia

W, H = 402, 874
S = 3  # px per pt
FPS = 60
SRC = '/tmp/in33/MeiPack33-Good-thing'
ASSETS = '/home/user/w33/assets'

# ---------- colours ----------
def hexc(h, a=255):
    h = h.lstrip('#')
    return skia.Color(int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

def rgb(h):
    h = h.lstrip('#'); return np.array([int(h[i:i+2], 16) for i in (0, 2, 4)], float)

def mix(c1, c2, k):
    a, b = rgb(c1), rgb(c2); c = a + (b - a) * k
    return '#%02X%02X%02X' % tuple(int(round(v)) for v in c)

PERI = '#6C8CF5'; PERI2 = '#86A2F8'; EVE = '#4F66D8'; BTN = '#4F6FE8'; INK_BLUE = '#2C3D88'
CREAM = '#FFF6E4'; LIT = '#FFE9C9'; NAVY = '#1E2147'; PINK = '#FF9DB8'

# ---------- easing ----------
def clamp(x, a=0.0, b=1.0): return a if x < a else b if x > b else x
def seg(t, a, b): return clamp((t - a) / (b - a)) if b != a else float(t >= a)
def lerp(a, b, k): return a + (b - a) * k
def eio_cubic(k): k = clamp(k); return 4*k*k*k if k < .5 else 1 - (-2*k + 2)**3 / 2
def eout_cubic(k): k = clamp(k); return 1 - (1 - k)**3
def ein_cubic(k): k = clamp(k); return k*k*k
def eio_sine(k): k = clamp(k); return -(math.cos(math.pi*k) - 1) / 2
def eout_sine(k): k = clamp(k); return math.sin(math.pi*k/2)
def ein_sine(k): k = clamp(k); return 1 - math.cos(math.pi*k/2)
def eout_back(k, s=1.70158): k = clamp(k); k -= 1; return k*k*((s+1)*k + s) + 1
def eout_quad(k): k = clamp(k); return 1 - (1-k)**2
def ein_quad(k): k = clamp(k); return k*k
def smooth(k): k = clamp(k); return k*k*(3 - 2*k)
def spring(d, f=2.6, z=8.0):
    """0 -> 1 with overshoot; d = seconds since start."""
    if d <= 0: return 0.0
    w = 2*math.pi*f
    return 1 - math.exp(-z*d) * (math.cos(w*d) + (z/w)*math.sin(w*d))
def wob(d, f=2.8, z=8.0, a=1.6):
    """damped wobble that starts at 0: a e^(-z d) sin(2 pi f d)."""
    if d <= 0: return 0.0
    return a * math.exp(-z*d) * math.sin(2*math.pi*f*d)
def bump(t, a, b):
    """0 -> 1 -> 0 over [a, b] (sin pi k)."""
    if t <= a or t >= b: return 0.0
    return math.sin(math.pi * (t - a) / (b - a))

def keys(t, kf, ease=eio_cubic):
    """piecewise keyframes [(t, v), ...] with easing on each segment."""
    if t <= kf[0][0]: return kf[0][1]
    for (t0, v0), (t1, v1) in zip(kf, kf[1:]):
        if t <= t1:
            k = ease(seg(t, t0, t1))
            if isinstance(v0, tuple): return tuple(lerp(a, b, k) for a, b in zip(v0, v1))
            return lerp(v0, v1, k)
    return kf[-1][1]

# ---------- skia helpers ----------
SAMP = skia.SamplingOptions(skia.CubicResampler.Mitchell())
SAMP_L = skia.SamplingOptions(skia.FilterMode.kLinear, skia.MipmapMode.kLinear)

def load_img(path):
    return skia.Image.open(path)

def pil_to_skia(im):
    im = im.convert('RGBA'); a = np.array(im)
    return skia.Image.fromarray(a, colorType=skia.ColorType.kRGBA_8888_ColorType)

def paint(color=None, aa=True, alpha=None, **kw):
    p = skia.Paint(AntiAlias=aa, **kw)
    if color is not None: p.setColor(hexc(color) if isinstance(color, str) else color)
    if alpha is not None: p.setAlphaf(clamp(alpha))
    return p

def blur_filter(sigma_pt):
    # filters run in the canvas's local units (pt), the 3x scale is applied by skia
    return skia.ImageFilters.Blur(sigma_pt, sigma_pt)

FONT_DIR = SRC + '/fonts'
_tf = {}
def typeface(name):
    if name not in _tf:
        _tf[name] = skia.Typeface.MakeFromFile(f'{FONT_DIR}/{name}.ttf')
    return _tf[name]
def font(name, size):
    f = skia.Font(typeface(name), size)
    f.setEdging(skia.Font.Edging.kAntiAlias); f.setSubpixel(True)
    return f
