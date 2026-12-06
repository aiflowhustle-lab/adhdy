"""Simple Home: '< Today >' day switcher, Goj in a dreamy sky scene, then cards."""
import sys
sys.path.insert(0, "/home/claude/polish"); sys.path.insert(0, "/home/claude/rich")
import gicons as G
import icons as OI
from polish import CSS, tabbar, P, HEAD, NAVY, MUTED
from playwright.sync_api import sync_playwright

EXTRA = """
.cloud{position:absolute;height:30px;border-radius:15px;background:rgba(255,255,255,.75);filter:blur(1.5px)}
.spk{position:absolute}
.task{display:flex;align-items:center;gap:12px;padding:10px 0}
.task+.task{border-top:1px solid #EEF2F6}
.tile{width:48px;height:48px;border-radius:16px;display:flex;align-items:center;justify-content:center;flex-shrink:0}
"""

_PARTS = {}

def sparkle(x, y, s, op=.9, c="#9FD2FF"):
    return (f'<svg class="spk" style="left:{x}px;top:{y}px;opacity:{op}" width="{s}" height="{s}" viewBox="0 0 24 24">'
            f'<path d="M12 0C13 8 16 11 24 12C16 13 13 16 12 24C11 16 8 13 0 12C8 11 11 8 12 0Z" fill="{c}"/></svg>')

def dot(x, y, r, op=.9):
    return f'<span style="position:absolute;left:{x}px;top:{y}px;width:{r*2}px;height:{r*2}px;border-radius:{r}px;background:#fff;opacity:{op}"></span>'

PLANT = ('<svg width="70" height="96" viewBox="0 0 70 96" style="position:absolute;left:36px;top:306px">'
         '<defs><linearGradient id="pot" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#FFFFFF"/><stop offset="1" stop-color="#DCEFFF"/></linearGradient>'
         '<linearGradient id="lf" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#9BF0CF"/><stop offset="1" stop-color="#46C79A"/></linearGradient></defs>'
         '<path d="M35 60 C30 40 22 30 12 24 C24 22 34 30 35 46" fill="url(#lf)"/><path d="M35 60 C38 38 48 26 60 20 C58 36 48 46 36 52" fill="url(#lf)"/>'
         '<path d="M35 62 V36" stroke="#46C79A" stroke-width="3" stroke-linecap="round"/><circle cx="35" cy="30" r="9" fill="#FFB3CC"/><circle cx="32" cy="27" r="3" fill="#fff" opacity=".6"/>'
         '<path d="M14 60 h42 l-5 32 a4 4 0 0 1-4 4 H23 a4 4 0 0 1-4-4z" fill="url(#pot)"/><rect x="11" y="56" width="48" height="10" rx="5" fill="#fff"/></svg>')

def home():
    sky = ('<div style="position:absolute;left:0;right:0;top:0;height:470px;'
           'background:radial-gradient(ellipse 70% 45% at 50% 62%,rgba(255,255,255,.85),rgba(255,255,255,0) 70%),'
           'radial-gradient(circle at 20% 30%,rgba(143,214,255,.45),rgba(143,214,255,0) 40%),'
           'linear-gradient(180deg,#BCE5FF 0%,#D6F0FF 45%,#EAF6FD 100%)"></div>')
    clouds = "".join(f'<div class="cloud" style="left:{x}px;top:{y}px;width:{w}px;opacity:{o}"></div>'
                     for x, y, w, o in [(-20, 214, 70, .8), (48, 246, 150, .85), (220, 196, 110, .8), (262, 234, 130, .75), (300, 270, 90, .7), (120, 278, 70, .6)])
    sparks = (sparkle(78, 178, 24) + sparkle(276, 160, 22, .8) + sparkle(330, 300, 14, .7) + sparkle(40, 330, 12, .6, "#B9E2FF")
              + dot(130, 160, 4) + dot(240, 140, 3.5, .8) + dot(360, 170, 3, .7) + dot(18, 270, 3, .7) + dot(290, 218, 4, .8))
    island = ('<div style="position:absolute;left:30px;right:30px;top:372px;height:70px;border-radius:50%;'
              'background:radial-gradient(ellipse at 50% 40%,#FFFFFF 0%,#F1F9FF 55%,rgba(241,249,255,0) 72%)"></div>')
    goj = f'<img src="{P}/goj_peek.png" style="position:absolute;left:50%;top:244px;transform:translateX(-50%);width:150px">'
    paws = (f'<div style="position:absolute;right:22px;top:336px;display:flex;align-items:center;gap:4px">'
            f'<div style="width:50px;height:50px;border-radius:25px;background:rgba(255,255,255,.8);box-shadow:0 6px 14px rgba(47,143,224,.15);display:flex;align-items:center;justify-content:center">{G.paw(28)}</div>'
            f'<span style="font-size:28px;font-weight:800;color:#142B4D">15</span></div>')
    arrow = lambda d, c: (f'<svg width="22" height="26" viewBox="0 0 22 26"><path d="{d}" fill="{c}"/></svg>')
    header = (f'<div style="position:absolute;top:60px;left:20px;right:20px;display:flex;align-items:center;gap:14px">'
              f'{arrow("M18 3 L4 13 L18 23 Q20 24 20 21 V5 Q20 2 18 3Z", NAVY)}'
              f'<span style="font-size:44px;font-weight:800;letter-spacing:-1px;line-height:1">Today</span>'
              f'{arrow("M4 3 L18 13 L4 23 Q2 24 2 21 V5 Q2 2 4 3Z", "#9FB3C8")}</div>'
              f'<div style="position:absolute;top:124px;right:20px;display:flex;gap:10px;align-items:center">'
              f'<div style="height:44px;padding:0 16px 0 12px;border-radius:22px;background:rgba(255,255,255,.9);box-shadow:0 6px 16px rgba(47,143,224,.12);display:flex;align-items:center;gap:8px;font-weight:700;font-size:15px">'
              f'<span style="width:24px;height:24px;border-radius:12px;background:linear-gradient(180deg,#5BB8F7,#2F8FE0);display:flex;align-items:center;justify-content:center">{G.plus(14, "#fff")}</span>Add habit</div>'
              f'<div style="position:relative;width:44px;height:44px;border-radius:22px;background:rgba(255,255,255,.9);box-shadow:0 6px 16px rgba(47,143,224,.12);display:flex;align-items:center;justify-content:center">'
              f'<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="{NAVY}" stroke-width="2.4" stroke-linejoin="round"><rect x="3.5" y="5" width="17" height="15.5" rx="4"/><path d="M3.5 10h17M8 3v4M16 3v4" stroke-linecap="round"/></svg>'
              f'<span style="position:absolute;top:8px;right:8px;width:8px;height:8px;border-radius:4px;background:#FF7A6B"></span></div></div>')
    line = (f'<div style="position:absolute;top:446px;left:0;right:0;text-align:center;font-size:15px;font-weight:700;color:{NAVY}">'
            f'No rush. One thing. You got this.</div>')
    def task(ic, bg, title, sub, nxt=False):
        btn = (f'<div style="width:44px;height:44px;border-radius:22px;background:{"linear-gradient(180deg,#5BB8F7,#2F8FE0)" if nxt else "#F1F5F9"};'
               f'display:flex;align-items:center;justify-content:center">{G.paw(22, "#fff", "#E6F4FF") if nxt else G.paw(22, "#D9E4EE", "#BFCEDC")}</div>')
        return (f'<div class="task"><div class="tile" style="background:{bg}">{OI.icon(ic, 32)}</div>'
                f'<div style="flex:1"><div style="font-size:16px;font-weight:700">{title}</div><div class="muted" style="font-size:12.5px">{sub}</div></div>{btn}</div>')
    tasks = (f'<div class="card" style="position:absolute;left:20px;right:20px;top:488px;padding:16px 16px 8px">'
             f'<div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:4px">'
             f'<div class="lbl" style="font-size:16px;font-weight:700">{G.paw(22)}3 tiny things</div><span class="muted" style="font-size:13px">0 of 3</span></div>'
             f'{task("water", "#DDF2FD", "Drink a glass of water", "Up next · 1 min", True)}{task("stretch", "#EEE8FC", "Stretch like a cat", "2 min")}{task("curtains", "#FFF2D2", "Open the curtains", "10 sec")}'
             f'</div>')
    _PARTS.update(sky=sky, scene=clouds+sparks+island+PLANT+goj+paws, header=header)
    return f'<div class="phone">{sky}{clouds}{sparks}{island}{PLANT}{goj}{paws}{header}{line}{tasks}{tabbar("home")}</div>'

def sky_only():
    home(); return _PARTS["sky"]
def home_parts():
    home(); return _PARTS["scene"]
def header_only():
    home(); return _PARTS["header"]


if __name__ == "__main__":
    with sync_playwright() as p:
        b = p.chromium.launch(); pg = b.new_page(viewport={"width": 390, "height": 844}, device_scale_factor=3)
        html = f"<!doctype html><html><head><meta charset='utf-8'><style>{CSS + EXTRA}</style></head><body>{home()}</body></html>"
        open("/home/claude/polish/Goj-Home-simple.html", "w").write(html)
        pg.goto("file:///home/claude/polish/Goj-Home-simple.html"); pg.wait_for_timeout(300)
        pg.screenshot(path="/home/claude/polish/Goj-Home-simple.png", clip={"x": 0, "y": 0, "width": 390, "height": 844}); b.close()
    print("ok")
