"""Cool cat character (fixed, approved design). draw_cat(**state) -> SVG group string.
White chibi cat with round black sunglasses (or blue eyes with white/grey lashes when they come off).
Design space: 1080 wide, cat stands with ground point at (540,1500), ~985 px tall at scale 1."""
import math

INK, LASH_W, LASH_G, LID = "#111111", "#ffffff", "#8e949b", "#c3c7cc"
FUR, PINK, PINK_D, MOUTH = "#ffffff", "#ffb3c6", "#ffc4d2", "#c95a7a"
SW = 7                     # outline width in local units (~9.6 px at scale 1)
K = 1.30                   # local design units -> frame px
CX, GY = 545, 876          # local centre x and ground y
EYES = ((440, 438), (604, 450))

def clamp(x, a=0, b=1): return max(a, min(b, x))
def sstep(x): x = clamp(x); return x*x*x*(x*(x*6-15)+10)
def back(x, s=2.2): x = clamp(x)-1; return x*x*((s+1)*x+s)+1
def keys(t, ks, ease=sstep):
    if t <= ks[0][0]: return ks[0][1]
    for (t0, v0), (t1, v1) in zip(ks, ks[1:]):
        if t <= t1: return v0 + (v1-v0)*ease((t-t0)/(t1-t0))
    return ks[-1][1]
def dip(t, c, half=0.09):
    d = abs(t-c)/half; return 1 if d >= 1 else sstep(d)

# ---------- fx (frame px coordinates) ----------
def star(x, y, s, rot=0, col="#ffd36b", stroke="#e6a23c"):
    p = []
    for i in range(8):
        a = math.radians(rot+i*45); r = s if i % 2 == 0 else s*0.28
        p.append(f"{x+r*math.sin(a):.1f},{y-r*math.cos(a):.1f}")
    return f'<polygon points="{" ".join(p)}" fill="{col}" stroke="{stroke}" stroke-width="2.5" stroke-linejoin="round"/>'
def heart(x, y, s, col=PINK, op=1):
    k = s/40
    return (f'<g transform="translate({x:.1f},{y:.1f}) scale({k:.3f})" opacity="{op:.2f}">'
            f'<path d="M0,14 C-26,-4 -30,-22 -16,-30 C-8,-35 0,-30 0,-22 C0,-30 8,-35 16,-30 C30,-22 26,-4 0,14 Z" fill="{col}" stroke="#a8546f" stroke-width="4" stroke-linejoin="round"/>'
            f'<ellipse cx="-12" cy="-22" rx="5" ry="3.5" fill="#fff"/></g>')
def sweat(x, y, s=1, op=1):
    return (f'<g transform="translate({x},{y}) scale({s})" opacity="{op:.2f}"><path d="M0,-34 Q22,0 18,14 Q10,30 0,30 Q-10,30 -18,14 Q-22,0 0,-34 Z" '
            f'fill="#bfe6ff" stroke="#4f8fc0" stroke-width="4"/><ellipse cx="-6" cy="10" rx="4" ry="7" fill="#fff"/></g>')
def qmark(x, y, s=1, op=1, rot=0):
    return (f'<g transform="translate({x},{y}) rotate({rot}) scale({s})" opacity="{op:.2f}"><path d="M-18,-20 Q-18,-48 4,-48 Q26,-48 26,-26 Q26,-10 6,-2 L6,12" fill="none" stroke="{INK}" stroke-width="10" stroke-linecap="round"/>'
            f'<circle cx="6" cy="32" r="7" fill="{INK}"/></g>')
def exclaim(x, y, s=1, op=1):
    return (f'<g transform="translate({x},{y}) scale({s})" opacity="{op:.2f}"><path d="M0,-48 L0,10" stroke="#ff5a7a" stroke-width="12" stroke-linecap="round"/>'
            f'<circle cx="0" cy="32" r="8" fill="#ff5a7a"/></g>')
def swirl(x, y, s=1, rot=0, op=1):
    pts = []
    for i in range(60):
        a = i/59*4*math.pi; r = 4+i*0.55
        pts.append(f"{r*math.cos(a):.1f},{r*math.sin(a)*0.6:.1f}")
    return f'<g transform="translate({x},{y}) rotate({rot}) scale({s})" opacity="{op:.2f}"><polyline points="{" ".join(pts)}" fill="none" stroke="#9b7bd8" stroke-width="6" stroke-linecap="round"/></g>'
def zzz(x, y, s=1, op=1):
    z = lambda dx, dy, k: f'<path transform="translate({dx},{dy}) scale({k})" d="M-12,-12 L12,-12 L-12,12 L12,12" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>'
    return f'<g transform="translate({x},{y}) scale({s})" opacity="{op:.2f}">{z(0,0,1)}{z(30,-34,0.75)}{z(54,-60,0.55)}</g>'

# ---------- shapes (local units) ----------
BODY = ("M330 340 C 380 268, 460 255, 530 256 C 610 257, 680 275, 705 330 "
        "C 720 350, 730 375, 735 400 L 760 410 L 738 428 C 742 450, 743 470, 742 490 L 765 502 L 740 515 "
        "C 742 560, 744 600, 745 640 C 748 720, 745 790, 728 840 "
        "C 724 866, 692 876, 672 871 C 662 868, 656 862, 654 856 "
        "C 600 849, 450 849, 400 856 "
        "C 396 866, 382 875, 360 875 C 338 875, 322 866, 318 852 "
        "C 298 800, 286 730, 286 660 L 285 601 L 283 560 L 255 545 L 286 530 "
        "C 288 500, 291 470, 296 450 L 265 435 L 301 420 C 309 390, 318 362, 330 340 Z")
EAR_L = "M330 345 L 380 162 Q 395 118 412 160 L 465 282 Z"
EAR_L_IN = "M362 298 L 388 196 Q 396 172 404 194 L 432 270 C 410 276, 382 288, 362 298 Z"
EAR_R = "M598 278 L 670 182 Q 696 148 698 192 L 712 345 Z"
EAR_R_IN = "M632 270 L 672 214 Q 686 196 688 218 L 694 300 C 676 286, 652 276, 632 270 Z"
TAIL = ("M735 800 C 880 780, 960 650, 940 520 C 925 440, 875 385, 820 360 "
        "C 860 420, 865 480, 845 530 L 865 540 L 835 560 C 810 620, 770 660, 735 670 Z")

def almond(cx, cy):
    return (f"M{cx-52} {cy-6} C {cx-30} {cy-34}, {cx+30} {cy-34}, {cx+52} {cy-8} "
            f"C {cx+44} {cy+52}, {cx-44} {cy+54}, {cx-52} {cy-6} Z")

def _lashes(cx, cy, outer):
    """white lashes with light-grey edge, flicking out at the outer corner (outer = -1 left eye, +1 right eye)"""
    o = outer
    d = (f"M{cx+o*50} {cy-8} l {o*20} -12 M{cx+o*44} {cy-16} l {o*16} -16 M{cx+o*30} {cy-24} l {o*8} -16 "
         f"M{cx-o*54} {cy-4} l {-o*12} 2")
    return (f'<path d="{d}" fill="none" stroke="{LASH_G}" stroke-width="11" stroke-linecap="round"/>'
            f'<path d="{d}" fill="none" stroke="{LASH_W}" stroke-width="5" stroke-linecap="round"/>')

def _eye(uid, i, look, b, mode, pupil, brow):
    cx, cy = EYES[i]; o = -1 if i == 0 else 1
    g = []
    if mode == "happy":
        g.append(f'<path d="M{cx-44} {cy+14} Q {cx} {cy-34} {cx+44} {cy+14}" fill="none" stroke="{INK}" stroke-width="8" stroke-linecap="round"/>')
        g.append(_lashes(cx, cy+6, o))
    elif mode == "squeeze":
        g.append(f'<path d="M{cx-o*34} {cy-22} L {cx+o*30} {cy+4} L {cx-o*34} {cy+30}" fill="none" stroke="{INK}" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>')
    else:
        k = 1-clamp(b)
        top = cy-24 + k*58          # lid edge y at centre
        if b < 0.06:
            g.append(f'<path d="M{cx-52} {cy+20} Q {cx} {cy+40} {cx+52} {cy+18}" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round"/>')
            g.append(_lashes(cx, cy+26, o))
        else:
            lx = cx + look*0.7
            g.append(f'<path d="{almond(cx,cy)}" fill="#fff"/>')
            g.append(f'<g clip-path="url(#{uid}e{i})">')
            g.append(f'<circle cx="{lx:.1f}" cy="{cy+14}" r="42" fill="url(#{uid}iris)"/>')
            g.append(f'<circle cx="{lx:.1f}" cy="{cy+16}" r="{18*pupil:.1f}" fill="#0d2a5c"/>')
            g.append(f'<circle cx="{lx-12:.1f}" cy="{cy-2}" r="10" fill="#fff"/><circle cx="{lx+12:.1f}" cy="{cy+24}" r="4" fill="#fff" opacity="0.9"/>')
            if k > 0.01:
                g.append(f'<path d="M{cx-70} {cy-60} L {cx+70} {cy-60} L {cx+70} {top+4:.1f} Q {cx} {top-20:.1f} {cx-70} {top+4:.1f} Z" fill="{FUR}"/>')
            g.append('</g>')
            lid = f"M{cx-56} {top+20-24*(1-k):.1f} C {cx-30} {top-12*(1-k):.1f}, {cx+30} {top-12*(1-k):.1f}, {cx+56} {top+14-24*(1-k):.1f}"
            g.append(f'<path d="{lid}" fill="none" stroke="{LID}" stroke-width="9" stroke-linecap="round"/>')
            g.append(_lashes(cx, top+16-16*(1-k), o))
            if k < 0.5:
                g.append(f'<path d="M{cx-38} {cy+46} C {cx-18} {cy+56}, {cx+18} {cy+56}, {cx+38} {cy+44}" fill="none" stroke="{INK}" stroke-width="3" opacity="0.5"/>')
    # brow: 0 neutral, +1 worried (inner up), -1 determined (inner down)
    inner, outer = cy-50-10*brow, cy-46+6*brow
    g.append(f'<path d="M{cx-o*28} {inner:.1f} Q {cx} {min(inner,outer)-6:.1f} {cx+o*34} {outer:.1f}" fill="none" stroke="{LID}" stroke-width="4" stroke-linecap="round" opacity="0.7"/>')
    return "".join(g)

def _glasses(uid, cx1, cy1, cx2, cy2, r=64, lashes=True):
    g = []
    if lashes:
        d = ""
        for (cx, cy), angs in (((cx1, cy1), (160, 142, 124)), ((cx2, cy2), (20, 38, 56))):
            for a in angs:
                ra = math.radians(a)
                d += f"M{cx+55*math.cos(ra):.0f} {cy-55*math.sin(ra):.0f} L {cx+92*math.cos(ra):.0f} {cy-92*math.sin(ra):.0f} "
        g.append(f'<path d="{d}" fill="none" stroke="{LASH_G}" stroke-width="11" stroke-linecap="round"/>'
                 f'<path d="{d}" fill="none" stroke="{LASH_W}" stroke-width="5" stroke-linecap="round"/>')
    mx, my = (cx1+cx2)/2, (cy1+cy2)/2
    g.append(f'<path d="M{cx1+r-4} {cy1+8} Q {mx} {my-18} {cx2-r+4} {cy2+4}" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>')
    for cx, cy in ((cx1, cy1), (cx2, cy2)):
        g.append(f'<circle cx="{cx}" cy="{cy}" r="{r}" fill="url(#{uid}lens)" stroke="{INK}" stroke-width="8"/>')
        g.append(f'<path d="M{cx-36} {cy-32} C {cx-24} {cy-48}, {cx-4} {cy-55}, {cx+12} {cy-52} C {cx-4} {cy-44}, {cx-20} {cy-34}, {cx-28} {cy-17} Z" fill="#fff" opacity="0.35"/>')
    return "".join(g)

def _mouth(kind):
    m = []
    if kind == "big":
        p = "M498 494 C 510 508, 536 510, 548 497 C 548 537, 536 563, 523 564 C 507 564, 496 536, 498 494 Z"
        m.append(f'<path d="{p}" fill="{MOUTH}"/>')
        m.append('<path d="M503 531 C 512 521, 536 521, 545 532 C 542 552, 534 563, 523 563 C 511 563, 505 550, 503 531 Z" fill="#ffb3c6"/>')
        m.append(f'<path d="{p}" fill="none" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    elif kind == "grin":
        p = "M492 500 Q 522 508 552 500 Q 548 546 522 549 Q 496 546 492 500 Z"
        m.append(f'<path d="{p}" fill="{MOUTH}"/><path d="M502 530 Q 522 520 542 530 Q 536 547 522 548 Q 508 547 502 530 Z" fill="#ffb3c6"/>')
        m.append(f'<path d="{p}" fill="none" stroke="{INK}" stroke-width="5" stroke-linejoin="round"/>')
    elif kind == "o":
        m.append(f'<ellipse cx="522" cy="522" rx="11" ry="14" fill="{MOUTH}" stroke="{INK}" stroke-width="4"/>')
    elif kind == "worry":
        m.append(f'<path d="M500 518 Q 507 508 514 518 Q 522 528 530 518 Q 537 508 544 518" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>')
    elif kind == "flat":
        m.append(f'<path d="M504 514 L 540 514" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>')
    else:  # smile (small open :3) or w (closed :3)
        if kind == "smile":
            m.append(f'<path d="M506 508 C 510 530, 534 530, 538 508 C 530 514, 514 514, 506 508 Z" fill="{MOUTH}" stroke="{INK}" stroke-width="4" stroke-linejoin="round"/>')
            m.append('<path d="M512 520 C 518 514, 528 514, 532 520 C 528 527, 516 527, 512 520 Z" fill="#ffb3c6"/>')
        m.append(f'<path d="M500 500 C 506 512, 518 512, 522 502 C 526 512, 538 512, 544 500" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>')
    return "".join(m)

def _arm(side, ang, front):
    """side -1 = screen-left arm, +1 = screen-right arm. ang in degrees, 0 = hanging.
    screen-left: positive raises outward; screen-right: negative raises outward."""
    X = (lambda v: v) if side < 0 else (lambda v: 1031-v)
    px, py = X(282), 590
    r = clamp(abs(ang)/120)
    cap = (f"M{X(304)} 604 C {X(302)} 586, {X(284)} 580, {X(268)} 583 C {X(248)} 587, {X(240)} 608, {X(242)} 630 "
           f"C {X(244)} 658, {X(256)} 676, {X(273)} 676 C {X(292)} 676, {X(302)} 660, {X(303)} 640 Z")
    g = [f'<g transform="rotate({ang:.2f} {px} {py})">',
         f'<path d="{cap}" fill="{FUR}" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>',
         f'<path d="M{X(248)} 648 Q {X(254)} 670 {X(274)} 672" fill="none" stroke="{PINK}" stroke-width="12" stroke-linecap="round" opacity="0.9"/>']
    if front and r > 0.02:
        g.append(f'<g opacity="{r:.2f}" fill="{PINK}"><ellipse cx="{X(270)}" cy="656" rx="12" ry="9"/>'
                 + "".join(f'<circle cx="{X(270)+dx}" cy="{y}" r="5"/>' for dx, y in ((-14, 638), (0, 632), (14, 638)))
                 + '</g>')
    g.append(f'<path d="{cap}" fill="none" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>')
    g.append('</g>')
    return "".join(g)

def _held_glasses(uid):
    """Sunglasses held at the chest by the screen-right paw (use with glasses="hand")."""
    return (f'<g transform="rotate(-22 570 650)">{_glasses(uid, 510, 650, 636, 650, r=48, lashes=False)}</g>'
            '<path d="M748 592 C 730 614, 712 636, 690 652 L 700 712 C 718 700, 734 684, 746 664 Z" fill="#fff"/>'
            f'<path d="M748 592 C 730 614, 712 636, 690 652 M700 712 C 718 700, 734 684, 746 664" fill="none" stroke="{INK}" stroke-width="6" stroke-linecap="round"/>'
            f'<path d="M640 690 C 640 660, 662 648, 682 652 C 704 656, 712 680, 702 700 C 692 716, 660 716, 640 690 Z" fill="#fff" stroke="{INK}" stroke-width="6" stroke-linejoin="round"/>'
            f'<g fill="{PINK}"><ellipse cx="672" cy="690" rx="12" ry="9"/><circle cx="656" cy="672" r="5"/><circle cx="670" cy="664" r="5"/><circle cx="686" cy="668" r="5"/></g>')

def defs(uid="c"):
    return (f'<radialGradient id="{uid}lens" cx="35%" cy="30%" r="75%"><stop offset="0" stop-color="#5a5a5e"/><stop offset="0.55" stop-color="#1c1c20"/><stop offset="1" stop-color="#0b0b0d"/></radialGradient>'
            f'<radialGradient id="{uid}iris" cx="50%" cy="60%" r="60%"><stop offset="0" stop-color="#9fe3ff"/><stop offset="0.55" stop-color="#3fa9f5"/><stop offset="1" stop-color="#1b5fc4"/></radialGradient>'
            f'<radialGradient id="{uid}blush" cx="50%" cy="50%" r="50%"><stop offset="0" stop-color="#ff9aa8" stop-opacity="0.7"/><stop offset="1" stop-color="#ff9aa8" stop-opacity="0"/></radialGradient>'
            f'<linearGradient id="{uid}tail" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffd9cf"/><stop offset="0.6" stop-color="#ffffff"/></linearGradient>'
            f'<radialGradient id="{uid}shadow"><stop offset="0" stop-color="#d9d2e0" stop-opacity="0.9"/><stop offset="1" stop-color="#d9d2e0" stop-opacity="0"/></radialGradient>'
            f'<clipPath id="{uid}e0"><path d="{almond(*EYES[0])}"/></clipPath><clipPath id="{uid}e1"><path d="{almond(*EYES[1])}"/></clipPath>')

def draw_cat(uid="c", x=540, y=1500, scale=1.0, sway=0.0, breath=0.0, tilt=0.0, bob=0.0,
             look=0.0, blink=1.0, eyes="open", mouth="big", pupil=1.0, brow=0.0,
             armR=0.0, armL=0.0, earL=0.0, earR=0.0, tail=0.0, tag=0.0, blush=0.8, squash=0.0,
             glasses="on"):
    """glasses: on (signature look, eyes hidden) | off (blue eyes) | hand (off, held at chest by screen-right paw).
    eyes: open | happy | squeeze (used when glasses are off/hand).
    mouth: big | smile | grin | o | w | worry | flat.
    armR: screen-right arm (negative = raise outward, -120 = wave height; ignored with glasses="hand").
    armL: screen-left arm (positive = raise outward). squash: -0.1..0.1. tag is accepted and ignored."""
    sx, sy = scale*(1+squash*0.6), scale*(1-squash+breath)
    s = [f'<g transform="translate({x:.1f} {y:.1f}) rotate({sway:.2f}) scale({sx:.4f} {sy:.4f}) scale({K}) translate({-CX} {-GY})">']
    s.append(f'<ellipse cx="{CX}" cy="{GY+4}" rx="250" ry="30" fill="url(#{uid}shadow)"/>')
    # tail (behind)
    s.append(f'<g transform="rotate({tail*7:.2f} 740 760)"><path d="{TAIL}" fill="url(#{uid}tail)" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>'
             f'<path d="M895 690 l 28 -8 M922 610 l 24 -3" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/></g>')
    # ears (behind body, move with head)
    hb = bob/K
    s.append(f'<g transform="translate(0 {hb:.1f}) rotate({tilt:.2f} 520 470)">')
    for path, inner, rot, pv in ((EAR_L, EAR_L_IN, -earL, (420, 300)), (EAR_R, EAR_R_IN, earR, (650, 300))):
        s.append(f'<g transform="rotate({rot:.2f} {pv[0]} {pv[1]})"><path d="{path}" fill="{FUR}" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>'
                 f'<path d="{inner}" fill="{PINK_D}"/></g>')
    s.append('</g>')
    # hanging arms behind the body
    hand = glasses == "hand"
    if abs(armL) < 30: s.append(_arm(-1, armL, False))
    if not hand and abs(armR) < 30: s.append(_arm(1, armR, False))
    # body
    s.append(f'<path d="{BODY}" fill="{FUR}" stroke="{INK}" stroke-width="{SW}" stroke-linejoin="round"/>')
    # feet: pink tips + toe lines
    s.append(f'<path d="M328 856 C 342 866, 372 867, 392 856" fill="none" stroke="{PINK}" stroke-width="16" stroke-linecap="round" opacity="0.9"/>'
             f'<path d="M662 858 C 678 866, 705 866, 720 850" fill="none" stroke="{PINK}" stroke-width="16" stroke-linecap="round" opacity="0.9"/>'
             f'<path d="M728 840 C 724 866, 692 876, 672 871 C 662 868, 656 862, 654 856 M400 856 C 396 866, 382 875, 360 875 C 338 875, 322 866, 318 852" fill="none" stroke="{INK}" stroke-width="{SW}" stroke-linecap="round"/>'
             f'<path d="M350 874 l 0 -10 M368 873 l 0 -10 M684 871 l 1 -10 M702 868 l 2 -10" fill="none" stroke="{INK}" stroke-width="4" stroke-linecap="round"/>')
    # face (moves with head bob / tilt)
    s.append(f'<g transform="translate(0 {hb:.1f}) rotate({tilt:.2f} 520 470)">')
    for bx, by in ((400, 510), (642, 522)):
        s.append(f'<ellipse cx="{bx}" cy="{by}" rx="46" ry="26" fill="url(#{uid}blush)" opacity="{clamp(blush/0.8):.2f}"/>')
        s.append(f'<path d="M{bx-24} {by+4} l 18 -18 M{bx-12} {by+7} l 18 -18 M{bx} {by+10} l 18 -18 M{bx+12} {by+11} l 16 -16" stroke="#e0566c" stroke-width="3" stroke-linecap="round" opacity="{0.8*clamp(blush/0.8):.2f}"/>')
    if glasses == "on":
        s.append(_glasses(uid, 440, 430, 604, 446))
    else:
        s.append(_eye(uid, 0, look, blink, eyes, pupil, brow))
        s.append(_eye(uid, 1, look, blink, eyes, pupil, brow))
    s.append(_mouth(mouth))
    s.append('</g>')
    # raised arms / held glasses in front
    if abs(armL) >= 30: s.append(_arm(-1, armL, True))
    if hand: s.append(_held_glasses(uid))
    elif abs(armR) >= 30: s.append(_arm(1, armR, True))
    s.append('</g>')
    return "".join(s)

def idle(t, seed=0):
    """Always-on life: returns dict of sway/breath/bob/tail/tag to merge into a state."""
    return dict(sway=1.4*math.sin(2*math.pi*(t+seed)/2.5), breath=0.012*math.sin(2*math.pi*(t+seed)/1.6),
                bob=6*math.sin(2*math.pi*(t+seed)/1.25), tail=math.sin(2*math.pi*(t+seed)/1.8),
                tag=4*math.sin(2*math.pi*(t+seed-0.15)/1.25))

def svg_frame(body, defs_extra="", w=1080, h=1920, bg="#ffffff", uids=("c",)):
    d = "".join(defs(u) for u in uids)
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}"><defs>{d}{defs_extra}</defs>'
            + (f'<rect width="{w}" height="{h}" fill="{bg}"/>' if bg else "") + body + '</svg>')
