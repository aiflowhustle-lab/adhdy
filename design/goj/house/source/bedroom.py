"""Goj's cloud-house bedroom: a 3-screen-wide panorama in the cozy outline style.
Units are iPhone points (1170 x 844); rendered at 3x."""
import sys, subprocess, random
sys.path.insert(0, "/home/claude")
from coolcat import draw_cat, defs

W, H = 1170, 844
INK = "#3B2C35"
SW = 3
OUT = "/home/claude/rich/img"

def o(sw=SW):
    return f'stroke="{INK}" stroke-width="{sw}" stroke-linejoin="round" stroke-linecap="round"'

def cloud(cx, cy, w, fill="#fff", stroke=True):
    h = w * 0.42
    parts = [(cx - w*0.28, cy, w*0.22), (cx, cy - h*0.35, w*0.28), (cx + w*0.28, cy, w*0.2)]
    st = o() if stroke else ""
    body = "".join(f'<circle cx="{a:.1f}" cy="{b:.1f}" r="{r:.1f}"/>' for a, b, r in parts)
    base = f'<rect x="{cx-w*0.5:.1f}" y="{cy:.1f}" width="{w:.1f}" height="{w*0.2:.1f}" rx="{w*0.1:.1f}"/>'
    if stroke:   # outline then fill on top so inner seams vanish
        return f'<g fill="{fill}" {st}>{body}{base}</g><g fill="{fill}">{body}{base}</g>'
    return f'<g fill="{fill}">{body}{base}</g>'

def sky(x, y, w, h, clip_id, shape):
    """Sky view through a window: gradient, sun, clouds; clipped to the window shape."""
    rnd = random.Random(x)
    clouds = "".join(cloud(x + rnd.uniform(0.1, 0.9) * w, y + rnd.uniform(0.35, 0.95) * h, rnd.uniform(0.35, 0.6) * w, stroke=False) for _ in range(3))
    return (f'<clipPath id="{clip_id}">{shape}</clipPath>'
            f'<g clip-path="url(#{clip_id})"><rect x="{x}" y="{y}" width="{w}" height="{h}" fill="url(#skyg)"/>'
            f'<circle cx="{x + w*0.75}" cy="{y + h*0.25}" r="{w*0.1}" fill="#FFE7A8"/>{clouds}'
            f'{cloud(x + w*0.5, y + h*1.08, w*0.9, stroke=False)}</g>')

def books(x, y, n, seed):
    rnd = random.Random(seed)
    cols = ["#FFB8C9", "#9FD8FF", "#C9F0DA", "#FFE7A8", "#E4DAFB", "#FF9F8A"]
    out, cx = [], x
    for i in range(n):
        w, h = rnd.uniform(9, 14), rnd.uniform(34, 46)
        tilt = 'transform="rotate(-12 %0.1f %0.1f)"' % (cx, y) if i == n - 1 else ""
        out.append(f'<rect x="{cx:.1f}" y="{y-h:.1f}" width="{w:.1f}" height="{h:.1f}" rx="2" fill="{rnd.choice(cols)}" {o()} {tilt}/>')
        cx += w + 2
    return "".join(out)

def bedroom():
    g = []
    d = ['<linearGradient id="skyg" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#8FD0FF"/><stop offset="1" stop-color="#DDF3FF"/></linearGradient>',
         '<linearGradient id="lampglow" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFF2C2" stop-opacity=".9"/><stop offset="1" stop-color="#FFF2C2" stop-opacity="0"/></linearGradient>',
         '<pattern id="wallp" width="44" height="44" patternUnits="userSpaceOnUse"><rect width="44" height="44" fill="#FFF3E6"/>'
         '<circle cx="11" cy="11" r="2.2" fill="#FFD9C2"/><circle cx="33" cy="33" r="2.2" fill="#FFE3B8"/></pattern>',
         defs("c")]

    # ---- wall, ceiling trim, floor ----
    g.append(f'<rect width="{W}" height="{H}" fill="url(#wallp)"/>')
    g.append(f'<rect y="0" width="{W}" height="30" fill="#FFE2CC"/><path d="M0 30 H{W}" {o()}/>')
    # scalloped trim under the ceiling
    g.append('<path d="' + "".join(f"M{x} 30 q13 16 26 0 " for x in range(0, W, 26)) + f'" fill="#FFD9E2" {o()}/>')
    g.append(f'<rect y="548" width="{W}" height="18" fill="#FFFDF8" {o()}/>')     # skirting
    g.append(f'<rect y="566" width="{W}" height="{H-566}" fill="#FFD9E2"/>')
    for y in range(600, H, 38):
        g.append(f'<path d="M0 {y} H{W}" stroke="#F3BCCB" stroke-width="2.5"/>')
    rnd = random.Random(4)
    for y in range(566, H, 38):
        for _ in range(4):
            x = rnd.uniform(0, W)
            g.append(f'<path d="M{x:.0f} {y} v38" stroke="#F3BCCB" stroke-width="2.5"/>')
    g.append(f'<path d="M0 566 H{W}" {o()}/>')

    # string lights across the whole room
    pts = []
    for i in range(0, W + 1, 10):
        import math
        pts.append(f"{i},{70 + 14*math.sin(i/62):.1f}")
    g.append(f'<polyline points="{" ".join(pts)}" fill="none" stroke="{INK}" stroke-width="2"/>')
    bulbs = ["#FFE7A8", "#FFB8C9", "#9FD8FF", "#C9F0DA"]
    import math
    for k, x in enumerate(range(30, W, 58)):
        y = 70 + 14 * math.sin(x / 62)
        g.append(f'<ellipse cx="{x}" cy="{y+10:.1f}" rx="6" ry="8" fill="{bulbs[k % 4]}" {o(2)}/>')

    # ================= LEFT SCREEN (0-390): closet, mood window, breathe plant =================
    # wardrobe
    g.append(f'<rect x="26" y="236" width="150" height="320" rx="16" fill="#E4DAFB" {o()}/>')
    g.append(f'<path d="M101 252 V540" {o()}/>')
    g.append(f'<rect x="38" y="250" width="54" height="290" rx="10" fill="#EDE6FC" {o()}/><rect x="110" y="250" width="54" height="290" rx="10" fill="#EDE6FC" {o()}/>')
    g.append(f'<circle cx="90" cy="400" r="5" fill="#FFE7A8" {o()}/><circle cx="112" cy="400" r="5" fill="#FFE7A8" {o()}/>')
    g.append(f'<path d="M30 556 v14 M172 556 v14" {o()}/>')
    # scarf peeking out of the door gap
    g.append(f'<path d="M96 430 q14 30 0 70 l14 6 q16-40 0-78z" fill="#4DB2F7" {o()}/><path d="M100 452 l10 4 M100 476 l10 4" stroke="#fff" stroke-width="3" stroke-linecap="round"/>')
    # hat box + beanie on top
    g.append(f'<rect x="46" y="198" width="70" height="38" rx="8" fill="#FFD9E2" {o()}/><path d="M46 212 h70" {o()}/>')
    g.append(f'<path d="M128 236 a26 26 0 0 1 52 0z" fill="#FF9F8A" {o()}/><rect x="124" y="228" width="60" height="12" rx="6" fill="#fff" {o()}/><circle cx="154" cy="206" r="8" fill="#fff" {o()}/>')

    # round mood window
    win = '<circle cx="290" cy="250" r="88"/>'
    g.append(f'<circle cx="290" cy="250" r="100" fill="#FFFDF8" {o()}/>')
    g.append(sky(190, 150, 200, 200, "w1", win))
    g.append(f'<circle cx="290" cy="250" r="88" fill="none" {o()}/>')
    g.append(f'<path d="M290 162 V338 M202 250 H378" stroke="#FFFDF8" stroke-width="10"/><path d="M290 162 V338 M202 250 H378" fill="none" {o(2)}/>')
    # sill + breathe plant
    g.append(f'<rect x="200" y="350" width="180" height="16" rx="6" fill="#FFE7A8" {o()}/>')
    g.append(f'<path d="M312 350 l6-40 h44 l6 40z" fill="#FFB8C9" {o()}/>')
    g.append(f'<g fill="#C9F0DA" {o()}><path d="M340 312 q-40-30-30-70 q30 20 30 70z"/><path d="M340 312 q10-50 40-62 q0 40-40 62z"/><path d="M340 312 q-6-40 6-80 q14 40-6 80z"/></g>')
    # small floor cushion
    g.append(cloud(290, 600, 130, fill="#DDF7E8"))   # cloud-shaped floor cushion

    # ================= MIDDLE SCREEN (390-780): tasks board, bed, Goj =================
    # tasks board
    g.append(f'<rect x="420" y="128" width="150" height="120" rx="12" fill="#FFE7A8" {o()}/><rect x="430" y="138" width="130" height="100" rx="8" fill="#F6D59A" {o(2)}/>')
    for i, (x, y, c, r) in enumerate([(438, 146, "#C9F0DA", -6), (484, 150, "#FFB8C9", 4), (528, 146, "#9FD8FF", -3)]):
        g.append(f'<g transform="rotate({r} {x+20} {y+40})"><rect x="{x}" y="{y}" width="40" height="44" rx="3" fill="{c}" {o(2)}/>'
                 f'<path d="M{x+7} {y+16} h26 M{x+7} {y+26} h18" stroke="{INK}" stroke-width="2" stroke-linecap="round" opacity=".6"/>'
                 f'<circle cx="{x+20}" cy="{y+4}" r="4" fill="#FF7A6B" {o(1.5)}/></g>')
    g.append(f'<path d="M452 210 l8 8 l14 -16" fill="none" stroke="#2E9B6A" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"/>')

    # bed (headboard against wall, side view-ish front)
    g.append(f'<path d="M600 300 q0-56 56-56 h56 q56 0 56 56 v220 h-168z" fill="#F6D59A" {o()}/>')
    g.append(f'<path d="M618 300 q0-40 40-40 h52 q40 0 40 40" fill="none" stroke="#E8BF73" stroke-width="6"/>')
    g.append(f'<rect x="586" y="390" width="196" height="120" rx="20" fill="#FFFDF8" {o()}/>')
    g.append(f'<rect x="612" y="342" width="70" height="44" rx="18" fill="#FFD9E2" {o()}/><rect x="690" y="342" width="70" height="44" rx="18" fill="#FFD9E2" {o()}/>')
    g.append(f'<path d="M586 420 h196 v70 a20 20 0 0 1-20 20 h-156 a20 20 0 0 1-20-20z" fill="#BFE3FF" {o()}/>')
    for x in range(604, 780, 30):
        g.append(f'<path d="M{x} 446 l6 6 l6-6" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round"/><circle cx="{x+15}" cy="476" r="3" fill="#fff"/>')
    g.append(f'<rect x="594" y="510" width="180" height="40" rx="8" fill="#F6D59A" {o()}/><path d="M604 550 v18 M764 550 v18" {o()}/>')
    # nightstand + lamp
    g.append(f'<rect x="460" y="430" width="96" height="120" rx="10" fill="#FFE7A8" {o()}/><path d="M460 488 h96" {o()}/><circle cx="508" cy="460" r="4" fill="{INK}"/><circle cx="508" cy="518" r="4" fill="{INK}"/>')
    g.append(f'<path d="M466 550 v16 M550 550 v16" {o()}/>')
    g.append('<path d="M508 380 L438 540 L578 540 Z" fill="url(#lampglow)" opacity=".7"/>')
    g.append(f'<path d="M508 430 v-40" {o()}/><path d="M480 392 l10-40 h36 l10 40z" fill="#FFF2C2" {o()}/>')
    g.append(f'<rect x="522" y="414" width="22" height="16" rx="4" fill="#9FD8FF" {o(2)}/>')   # tiny clock
    # rug + Goj
    g.append(f'<ellipse cx="585" cy="598" rx="130" ry="30" fill="#FFE7A8" {o()}/><ellipse cx="585" cy="598" rx="108" ry="20" fill="none" stroke="#fff" stroke-width="3" stroke-dasharray="8 8"/>')
    g.append(draw_cat("c", x=585, y=606, scale=0.21, glasses="on", mouth="big", armR=-100, tail=0.4))

    # ================= RIGHT SCREEN (780-1170): bookshelf, desk, balcony door =================
    # shelves (brain dump)
    for y in (180, 260):
        g.append(f'<rect x="812" y="{y}" width="170" height="12" rx="4" fill="#F6D59A" {o()}/>')
    g.append(books(820, 180, 6, 1) + books(820, 260, 4, 2))
    g.append(f'<rect x="900" y="214" width="34" height="30" rx="4" fill="#FFFDF8" {o(2)}/><path d="M906 224 h22 M906 232 h14" stroke="{INK}" stroke-width="2" stroke-linecap="round" opacity=".6"/>')
    g.append(f'<path d="M944 260 l6-30 h26 l6 30z" fill="#C9F0DA" {o()}/><path d="M963 230 q-6-20 4-30 q6 16-4 30" fill="#9BE3C9" {o()}/>')
    # desk
    g.append(f'<rect x="800" y="420" width="200" height="22" rx="8" fill="#F6D59A" {o()}/>')
    g.append(f'<rect x="900" y="442" width="90" height="106" rx="8" fill="#FFE7A8" {o()}/><path d="M900 494 h90" {o()}/><path d="M930 468 h30 M930 520 h30" {o()}/>')
    g.append(f'<path d="M812 442 v124" {o()}/>')
    # laptop
    g.append(f'<path d="M842 420 l8-58 h84 l-6 58z" fill="#FFFDF8" {o()}/><path d="M852 412 l6-42 h68 l-4 42z" fill="#9FD8FF"/><circle cx="890" cy="392" r="7" fill="#fff"/>')
    g.append(f'<rect x="826" y="416" width="120" height="8" rx="4" fill="#FFFDF8" {o()}/>')
    # desk lamp + mug
    g.append(f'<path d="M972 420 v-60 l-22-24" fill="none" {o()}/><path d="M934 330 l28-22 l14 26z" fill="#FFB8C9" {o()}/>')
    g.append(f'<rect x="952" y="392" width="24" height="28" rx="5" fill="#9FD8FF" {o()}/>')
    # chair
    g.append(f'<rect x="828" y="468" width="60" height="60" rx="14" fill="#C9F0DA" {o()}/><rect x="826" y="520" width="66" height="16" rx="6" fill="#B5E6CB" {o()}/><path d="M836 536 v30 M882 536 v30" {o()}/>')

    # balcony glass door
    door = '<rect x="1032" y="132" width="116" height="412" rx="58"/>'
    g.append(f'<rect x="1022" y="122" width="136" height="430" rx="68" fill="#FFFDF8" {o()}/>')
    g.append(sky(1032, 132, 116, 412, "w2", door))
    g.append(f'<rect x="1032" y="132" width="116" height="412" rx="58" fill="none" {o()}/>')
    g.append(f'<path d="M1090 132 V544" stroke="#FFFDF8" stroke-width="8"/><path d="M1090 132 V544" {o(2)}/>')
    # balcony rail + telescope outside (inside the clip area visually)
    g.append(f'<path d="M1036 452 H1144 M1036 482 H1144" stroke="#FFFDF8" stroke-width="6"/><path d="M1036 452 H1144 M1036 482 H1144" {o(2)}/>')
    g.append(f'<path d="M1050 420 l52-26 l8 16 l-52 26z" fill="#FFE7A8" {o()}/><path d="M1072 430 l-12 46 M1078 428 l14 48" {o()}/>')
    g.append(f'<circle cx="1110" cy="398" r="9" fill="#FFB8C9" {o(2)}/>')
    # door knob + mat
    g.append(f'<circle cx="1100" cy="360" r="5" fill="#FFE7A8" {o()}/>')
    g.append(cloud(1090, 590, 100, fill="#E4DAFB"))

    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" viewBox="0 0 {W} {H}"><defs>{"".join(d)}</defs>{"".join(g)}</svg>'
    p = f"{OUT}/bedroom.svg"
    open(p, "w").write(svg)
    subprocess.run(["rsvg-convert", "-w", str(W * 3), p, "-o", f"{OUT}/bedroom.png"], check=True)

# label anchor points (pt) for the HTML overlay: name, x, y, icon
LABELS = [
    ("Closet", 101, 222, "scarf"), ("Mood", 290, 132, "heart"), ("Breathe", 350, 232, "wind"),
    ("Tasks", 495, 112, "paw"), ("Wind-down", 684, 228, "moon"),
    ("Brain dump", 897, 150, "notebook"), ("Focus", 885, 336, "clock"), ("Quests", 1090, 112, "star"),
]

if __name__ == "__main__":
    bedroom()
    print("ok")
