"""Scene illustrations with the cool cat. Writes SVGs + 3x PNGs into rich/img/."""
import math, os, random, subprocess, sys
sys.path.insert(0, "/home/claude")
from coolcat import draw_cat, defs

OUT = "/home/claude/rich/img"
os.makedirs(OUT, exist_ok=True)
INK = "#111111"

def cat_local(x, y, scale, inner):
    """Draw extra shapes in the cat's own design space (outfits)."""
    return f'<g transform="translate({x} {y}) scale({scale}) scale(1.3) translate(-545 -876)">{inner}</g>'

SCARF = ('<path d="M296 586 Q520 650 744 586 L746 650 Q520 716 294 650 Z" fill="#3FA9F5" stroke="#111" stroke-width="7" stroke-linejoin="round"/>'
         '<path d="M600 650 L586 800 L650 806 L668 646 Z" fill="#3FA9F5" stroke="#111" stroke-width="7" stroke-linejoin="round"/>'
         '<path d="M360 612 l20 8 M450 632 l22 4 M560 636 l22 -2 M660 616 l20 -6 M596 720 l50 4" stroke="#fff" stroke-width="10" stroke-linecap="round"/>')
BEANIE = ('<path d="M352 318 Q530 160 712 318 Z" fill="#FF9F8A" stroke="#111" stroke-width="7" stroke-linejoin="round"/>'
          '<rect x="336" y="296" width="392" height="46" rx="22" fill="#fff" stroke="#111" stroke-width="7"/>'
          '<circle cx="532" cy="196" r="34" fill="#fff" stroke="#111" stroke-width="7"/>')

def cloud(cx, cy, w, fill="#fff", op=1, stroke=None):
    h = w * 0.42
    parts = [(cx - w*0.28, cy, w*0.22), (cx, cy - h*0.35, w*0.28), (cx + w*0.28, cy, w*0.2), (cx + w*0.05, cy + h*0.1, w*0.26)]
    st = f' stroke="{stroke}" stroke-width="6"' if stroke else ""
    circ = "".join(f'<circle cx="{a:.0f}" cy="{b:.0f}" r="{r:.0f}"/>' for a, b, r in parts)
    base = f'<rect x="{cx-w*0.5:.0f}" y="{cy:.0f}" width="{w:.0f}" height="{w*0.2:.0f}" rx="{w*0.1:.0f}"/>'
    return f'<g fill="{fill}" opacity="{op}"{st}>{circ}{base}</g>'

def stars(n, w, h, seed, col="#fff"):
    rnd = random.Random(seed)
    out = []
    for _ in range(n):
        x, y, r = rnd.uniform(0, w), rnd.uniform(0, h), rnd.uniform(2, 6)
        if rnd.random() < 0.25:
            s = r * 2.4
            out.append(f'<path d="M{x:.0f} {y-s:.0f} Q{x:.0f} {y:.0f} {x+s:.0f} {y:.0f} Q{x:.0f} {y:.0f} {x:.0f} {y+s:.0f} Q{x:.0f} {y:.0f} {x-s:.0f} {y:.0f} Q{x:.0f} {y:.0f} {x:.0f} {y-s:.0f}Z" fill="{col}"/>')
        else:
            out.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="{r:.1f}" fill="{col}" opacity="{rnd.uniform(.5,1):.2f}"/>')
    return "".join(out)

def svg(w, h, body, extra_defs="", uids=("c",)):
    d = "".join(defs(u) for u in uids)
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{d}{extra_defs}</defs>{body}</svg>'

def save(name, s, w):
    p = f"{OUT}/{name}.svg"
    open(p, "w").write(s)
    subprocess.run(["rsvg-convert", "-w", str(w), p, "-o", f"{OUT}/{name}.png"], check=True)

# ---------- 1. Cloud garden (Brain tools header) 1170 x 780 ----------
def cloud_garden():
    W, H = 1170, 780
    g = ['<linearGradient id="sk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8FD3FF"/><stop offset="0.6" stop-color="#C8F4FF"/><stop offset="1" stop-color="#E2FEFE"/></linearGradient>']
    b = [f'<rect width="{W}" height="{H}" fill="url(#sk)"/>',
         '<circle cx="980" cy="170" r="90" fill="#FFF3B8"/><circle cx="980" cy="170" r="130" fill="#FFF3B8" opacity="0.35"/>',
         cloud(180, 200, 260, op=0.85), cloud(640, 120, 200, op=0.7), cloud(1080, 420, 240, op=0.8),
         # floating island left
         '<path d="M70 560 Q200 520 330 560 Q300 640 200 660 Q110 640 70 560Z" fill="#B8E6F5" stroke="#111" stroke-width="6"/>',
         '<path d="M60 560 Q200 500 340 560 Q200 590 60 560Z" fill="#9BE3C9" stroke="#111" stroke-width="6" stroke-linejoin="round"/>',
         '<g stroke="#111" stroke-width="5"><line x1="150" y1="545" x2="150" y2="490"/><line x1="250" y1="545" x2="250" y2="470"/></g>',
         '<circle cx="150" cy="482" r="16" fill="#FFB3C6" stroke="#111" stroke-width="5"/><circle cx="250" cy="460" r="18" fill="#FFD66B" stroke="#111" stroke-width="5"/>',
         # big cloud the cat stands on
         cloud(700, 640, 620, stroke="#111"), cloud(700, 640, 620),
         draw_cat("c", x=700, y=700, scale=0.5, glasses="on", mouth="grin", armL=70, armR=-60, tail=0.6, blush=0.9),
         cloud(500, 735, 360), cloud(930, 745, 330),
        ]
    s = svg(W, H, "".join(b), "".join(g))
    save("cloud_garden", s, W)

# ---------- 2. Focus night scene 1170 x 1200 ----------
def focus_night():
    W, H = 1170, 1200
    g = ['<linearGradient id="nt" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#1D4673"/><stop offset="1" stop-color="#3C86C9"/></linearGradient>',
         '<radialGradient id="lamp" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#FFF1B0" stop-opacity="0.45"/><stop offset="1" stop-color="#FFF1B0" stop-opacity="0"/></radialGradient>']
    b = [f'<rect width="{W}" height="{H}" fill="url(#nt)"/>',
         stars(50, W, 520, 3),
         # arched window
         '<path d="M300 760 V360 A285 285 0 0 1 870 360 V760 Z" fill="#14365C" stroke="#BFE3FF" stroke-width="22"/>',
         '<path d="M325 760 V365 A260 260 0 0 1 845 365 V760 Z" fill="#245B91"/>',
         stars(30, 500, 380, 9).replace("<circle", '<circle transform="translate(335 240)"').replace("<path", '<path transform="translate(335 240)"'),
         '<path d="M700 230 a80 80 0 1 0 50 140 a64 64 0 0 1 -50 -140z" fill="#FFE9A8"/>',
         cloud(430, 640, 200, fill="#3A74AE"), cloud(760, 690, 170, fill="#3A74AE"),
         '<line x1="585" y1="80" x2="585" y2="760" stroke="#BFE3FF" stroke-width="16"/><line x1="325" y1="470" x2="845" y2="470" stroke="#BFE3FF" stroke-width="16"/>',
         # plant on right
         '<path d="M1075 820 L1185 820 L1170 930 L1090 930Z" fill="#FFB3C6" stroke="#111" stroke-width="6" stroke-linejoin="round"/>',
         '<g fill="#9BE3C9" stroke="#111" stroke-width="5"><path d="M1130 820 Q1070 720 1080 640 Q1140 720 1130 820Z"/><path d="M1130 820 Q1180 700 1240 680 Q1220 770 1130 820Z"/><path d="M1130 820 Q1120 700 1145 610 Q1165 720 1130 820Z"/></g>',
         # cat behind desk
         draw_cat("c", x=520, y=1150, scale=0.6, glasses="off", blink=0.55, look=10, mouth="w", tail=0.3, armL=0, armR=0),
         # lamp glow + lamp
         '<circle cx="280" cy="650" r="300" fill="url(#lamp)"/>',
         '<path d="M175 900 V650 L260 580" fill="none" stroke="#111" stroke-width="12" stroke-linecap="round"/>',
         '<path d="M205 600 L300 520 L345 600 Z" fill="#FFD66B" stroke="#111" stroke-width="7" stroke-linejoin="round"/>',
         '<ellipse cx="175" cy="905" rx="60" ry="16" fill="#fff" stroke="#111" stroke-width="6"/>',
         # desk
         '<rect x="-20" y="900" width="1210" height="60" rx="20" fill="#E9F7FF" stroke="#111" stroke-width="7"/>',
         '<rect x="-20" y="955" width="1210" height="260" fill="#BFE3FF" stroke="#111" stroke-width="7"/>',
         # laptop
         '<path d="M700 905 L730 800 L900 800 L885 905 Z" fill="#DDE9F2" stroke="#111" stroke-width="7" stroke-linejoin="round"/>',
         '<rect x="670" y="895" width="250" height="22" rx="10" fill="#F4FAFF" stroke="#111" stroke-width="7"/>',
         '<path d="M565 810 a22 22 0 1 1 0.1 0" fill="none"/><circle cx="812" cy="852" r="14" fill="#3FA9F5"/><path d="M745 820 l40 0" stroke="#7CC6F2" stroke-width="8" stroke-linecap="round"/>',
         # paws on desk
         '<g fill="#fff" stroke="#111" stroke-width="6"><ellipse cx="370" cy="900" rx="44" ry="26"/><ellipse cx="640" cy="900" rx="44" ry="26"/></g>',
         '<g fill="#FFB3C6"><circle cx="356" cy="895" r="6"/><circle cx="372" cy="889" r="6"/><circle cx="388" cy="895" r="6"/><circle cx="626" cy="895" r="6"/><circle cx="642" cy="889" r="6"/><circle cx="658" cy="895" r="6"/></g>',
         '<path d="M440 905 L470 862 L610 862 L590 905Z" fill="#fff" stroke="#111" stroke-width="6" stroke-linejoin="round"/><path d="M490 880 h70 M484 892 h60" stroke="#A9D4FF" stroke-width="5" stroke-linecap="round"/>',
         # mug
         '<rect x="960" y="820" width="80" height="85" rx="12" fill="#FF9F8A" stroke="#111" stroke-width="7"/>',
         '<path d="M1040 840 q34 0 34 26 q0 26 -34 26" fill="none" stroke="#111" stroke-width="7"/>',
         '<path d="M985 800 q10 -20 0 -40 M1015 800 q10 -20 0 -40" fill="none" stroke="#fff" stroke-width="6" stroke-linecap="round" opacity="0.7"/>',
         # sticky note
         '<rect x="70" y="760" width="90" height="90" rx="6" fill="#FFE08A" stroke="#111" stroke-width="6" transform="rotate(-8 115 805)"/>',
         ]
    s = svg(W, H, "".join(b), "".join(g))
    save("focus_night", s, W)

# ---------- 3. Stargazing event banner 1170 x 900 ----------
def stargazing():
    W, H = 1170, 900
    g = ['<linearGradient id="dk" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#2A4F86"/><stop offset="0.55" stop-color="#5E9EE0"/><stop offset="1" stop-color="#BFE8FF"/></linearGradient>']
    b = [f'<rect width="{W}" height="{H}" fill="url(#dk)"/>', stars(70, W, 520, 21),
         '<path d="M700 150 a80 80 0 1 0 54 142 a64 64 0 0 1 -54 -142z" fill="#FFE9A8"/>',
         # shooting star
         '',
         # hills
         '<path d="M-20 720 Q300 560 640 680 Q900 770 1190 640 L1190 920 L-20 920Z" fill="#E8F8FF" stroke="#111" stroke-width="7"/>',
         '<path d="M-20 800 Q400 700 760 790 Q1000 850 1190 780 L1190 920 L-20 920Z" fill="#fff"/>',
         # pine trees
         ''.join(f'<path d="M{x} {y} l-40 70 h20 l-30 50 h100 l-30 -50 h20 z" fill="#9BE3C9" stroke="#111" stroke-width="6" stroke-linejoin="round"/>' for x, y in [(120, 560), (1040, 520), (980, 580)]),
         # telescope
         '<path d="M780 520 L960 430 L985 480 L805 570 Z" fill="#A9D4FF" stroke="#111" stroke-width="7" stroke-linejoin="round"/>',
         '<rect x="955" y="415" width="40" height="80" rx="10" fill="#FFD66B" stroke="#111" stroke-width="7" transform="rotate(-27 975 455)"/>',
         '<path d="M860 545 L820 700 M880 540 L930 700 M870 545 L870 705" stroke="#111" stroke-width="8" stroke-linecap="round"/>',
         # cat with scarf + beanie
         draw_cat("c", x=520, y=790, scale=0.52, glasses="on", mouth="big", armR=-95, tail=0.5),
         cat_local(520, 790, 0.52, SCARF + BEANIE),
         # snowflakes
         stars(25, W, H, 7, "#ffffff"),
        ]
    s = svg(W, H, "".join(b), "".join(g))
    save("stargazing", s, W)

# ---------- 4. Progress header 1170 x 720 ----------
def progress_head():
    W, H = 1170, 720
    g = ['<linearGradient id="pg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#B5ECFF"/><stop offset="1" stop-color="#E2FEFE"/></linearGradient>']
    rnd = random.Random(5)
    conf = "".join(
        f'<rect x="{rnd.uniform(560,1150):.0f}" y="{rnd.uniform(40,420):.0f}" width="18" height="10" rx="3" fill="{rnd.choice(["#FFD66B","#FF9F8A","#9BE3C9","#C9B6F0","#3FA9F5"])}" transform="rotate({rnd.uniform(0,180):.0f} {rnd.uniform(560,1150):.0f} {rnd.uniform(40,420):.0f})"/>'
        for _ in range(40))
    b = [f'<rect width="{W}" height="{H}" fill="url(#pg)"/>', cloud(160, 160, 220, op=0.8), cloud(520, 90, 160, op=0.6), conf,
         # podium cloud
         cloud(860, 660, 560, stroke="#111"), cloud(860, 660, 560),
         draw_cat("c", x=860, y=690, scale=0.5, glasses="hand", eyes="happy", mouth="smile", armL=60, tail=-0.4, blush=1),
         # trophy left of cat
         '<g transform="translate(560 470) scale(2.6)"><path d="M20 8h24v16a12 12 0 0 1-24 0z" fill="#FFD66B" stroke="#111" stroke-width="2.6" stroke-linejoin="round"/>'
         '<path d="M20 12h-8a8 8 0 0 0 10 12M44 12h8a8 8 0 0 1-10 12" fill="none" stroke="#111" stroke-width="2.6"/>'
         '<path d="M28 36h8v8h-8z" fill="#FFD66B" stroke="#111" stroke-width="2.6"/><rect x="20" y="44" width="24" height="10" rx="2" fill="#A9D4FF" stroke="#111" stroke-width="2.6"/>'
         '<path d="M32 12l2 4 4.5.6-3.3 3 .8 4.4-4-2.2-4 2.2.8-4.4-3.3-3 4.5-.6z" fill="#fff"/></g>',
         cloud(640, 720, 300), cloud(1090, 720, 260)]
    s = svg(W, H, "".join(b), "".join(g))
    save("progress_head", s, W)

# ---------- 5. Cat poses as cut-outs (for cards) ----------
def poses():
    P = {
        "pose_wave": dict(glasses="on", mouth="big", armR=-110, tail=0.4),
        "pose_happy": dict(glasses="hand", eyes="happy", mouth="smile", tail=-0.3),
        "pose_calm": dict(glasses="off", blink=0.4, mouth="w", tail=0.2),
        "pose_dizzy": dict(glasses="off", eyes="squeeze", mouth="worry", brow=1, tail=1),
        "pose_think": dict(glasses="off", look=10, mouth="o", tilt=-8, armL=40, tail=0.6),
        "pose_cheer": dict(glasses="on", mouth="grin", armL=80, armR=-120, tail=0.7),
        "pose_sleepy": dict(glasses="off", blink=0.0, mouth="w", tilt=6, tail=-0.5),
        "pose_wow": dict(glasses="off", pupil=1.3, mouth="o", armL=50, armR=-50, tail=0.9),
    }
    for n, kw in P.items():
        body = draw_cat("c", x=540, y=1500, scale=1.0, **kw)
        extra = ""
        if n == "pose_sleepy":
            extra = '<g transform="translate(760 520)"><text font-family="Poppins" font-weight="800" fill="#3FA9F5" font-size="80">z</text><text x="56" y="-60" font-family="Poppins" font-weight="800" fill="#3FA9F5" font-size="60">z</text></g>'
        if n == "pose_dizzy":
            extra = ''
        s = svg(1080, 1700, body + extra)
        save(n, s, 1080)
        subprocess.run(["python3", "-c", f"""
from PIL import Image
im=Image.open('{OUT}/{n}.png'); im=im.crop(im.getbbox()); im.thumbnail((700,700)); im.save('{OUT}/{n}.png')"""], check=True)

# ---------- 6. Cat head for small badges ----------
def cat_head():
    body = draw_cat("c", x=540, y=1500, scale=1.0, glasses="on", mouth="w")
    s = f'<svg xmlns="http://www.w3.org/2000/svg" width="600" height="560" viewBox="230 520 620 560"><defs>{defs("c")}</defs>{body}</svg>'
    save("cat_head", s, 600)

if __name__ == "__main__":
    cloud_garden(); focus_night(); stargazing(); progress_head(); poses(); cat_head()
    print("ok")
