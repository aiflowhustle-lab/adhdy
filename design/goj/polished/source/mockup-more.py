"""Polished Home (cloud house), drawer, Focus and Quests screens."""
import sys
sys.path.insert(0, "/home/claude/polish"); sys.path.insert(0, "/home/claude/rich")
import gicons as G
from polish import CSS, tabbar, P, HEAD, NAVY, MUTED
from bedroom import LABELS
import icons as OI
from playwright.sync_api import sync_playwright

IMG = "file:///home/claude/rich/img"
DY = 30
EXTRA = """
.glass{background:rgba(255,255,255,.86);backdrop-filter:blur(10px);border-radius:22px;box-shadow:0 6px 18px rgba(20,43,77,.10)}
.tag{position:absolute;transform:translate(-50%,-100%);display:inline-flex;align-items:center;gap:5px;height:28px;padding:0 11px 0 6px;border-radius:14px;
     background:rgba(255,255,255,.92);box-shadow:0 4px 12px rgba(20,43,77,.12);font-size:12px;font-weight:700;color:#142B4D;white-space:nowrap}
.task{display:flex;align-items:center;gap:12px;padding:12px;border-radius:24px;background:#F5F9FD}
.tile{width:52px;height:52px;border-radius:18px;display:flex;align-items:center;justify-content:center;flex-shrink:0}
.pawchip{display:inline-flex;align-items:center;gap:3px;font-size:12px;font-weight:700;color:#1F6FB5;background:#E6F4FF;border-radius:10px;padding:1px 8px 1px 5px}
"""

LABEL_ICON = {"Closet": G.heart, "Mood": G.heart, "Breathe": G.wind, "Tasks": G.paw, "Wind-down": G.moon,
              "Brain dump": G.note, "Focus": G.timer, "Quests": G.star}

def top_bar():
    dots = '<span style="width:7px;height:7px;border-radius:4px;background:#1F6FB5"></span><span style="width:7px;height:7px;border-radius:4px;background:#C9D6E3"></span><span style="width:7px;height:7px;border-radius:4px;background:#C9D6E3"></span>'
    return (f'<div style="position:absolute;top:54px;left:16px;right:16px;display:flex;justify-content:space-between;align-items:center;z-index:5">'
            f'<div class="glass" style="height:44px;padding:0 14px 0 8px;display:flex;align-items:center;gap:8px;font-weight:700;font-size:15px">'
            f'<div style="width:30px;height:30px;border-radius:15px;background:linear-gradient(180deg,#8FD6FF,#3FA9F5);display:flex;align-items:center;justify-content:center">'
            f'<svg width="18" height="18" viewBox="0 0 64 64"><path d="M16 46a12 12 0 0 1 2-24 16 16 0 0 1 30 3 10 10 0 0 1 2 21z" fill="#fff"/></svg></div>'
            f'Bedroom<span style="display:inline-flex;gap:4px;margin-left:2px">{dots}</span></div>'
            f'<div style="display:flex;gap:8px">'
            f'<div class="glass" style="height:44px;padding:0 13px 0 9px;display:flex;align-items:center;gap:6px;font-weight:800;font-size:15px">{G.star(24)}12</div>'
            f'<div class="glass" style="height:44px;padding:0 13px 0 9px;display:flex;align-items:center;gap:6px;font-weight:800;font-size:15px">{G.paw(22)}340</div></div></div>')

def handle():
    dots = "".join(f'<span style="width:9px;height:9px;border-radius:5px;background:{c}"></span>' for c in ("#3FA9F5", "#D5E2EE", "#D5E2EE"))
    return (f'<div style="position:absolute;left:20px;right:20px;bottom:112px;height:62px;border-radius:24px;background:#fff;z-index:4;'
            f'box-shadow:0 10px 30px rgba(20,43,77,.14);display:flex;align-items:center;gap:12px;padding:0 14px">'
            f'<div class="tile" style="width:40px;height:40px;border-radius:14px;background:linear-gradient(180deg,#E6F4FF,#CFE9FF)">{G.paw(22)}</div>'
            f'<div style="flex:1"><div style="font-size:15.5px;font-weight:800">3 tiny things</div>'
            f'<div style="display:flex;gap:5px;margin-top:3px">{dots}</div></div>'
            f'<div style="width:36px;height:36px;border-radius:18px;background:#F1F5F9;display:flex;align-items:center;justify-content:center">'
            f'<svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="#1F6FB5" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M6 15l6-6 6 6"/></svg></div></div>')

def home(drawer=False):
    room = f'<img src="{IMG}/bedroom_sky.png" style="position:absolute;left:-390px;top:{DY}px;width:1170px;height:844px">'
    tags = "".join(f'<div class="tag" style="left:{x-390}px;top:{y+DY}px">{LABEL_ICON[n](18)}{n}</div>'
                   for n, x, y, ic in LABELS if 20 < x - 390 < 370)
    bubble = ('<div style="position:absolute;left:16px;top:350px;width:150px;background:#fff;border-radius:20px;border-bottom-right-radius:6px;padding:10px 13px;'
              'box-shadow:0 8px 22px rgba(20,43,77,.14);font-size:13.5px;font-weight:700;line-height:1.3">'
              '<div style="font-size:11px;color:#3FA9F5;font-weight:800;letter-spacing:.04em">GOJ</div>No rush. One thing. You got this.</div>')
    arrows = "".join(f'<div style="position:absolute;top:300px;{side}:10px;width:34px;height:34px;border-radius:17px;background:rgba(255,255,255,.9);box-shadow:0 4px 10px rgba(20,43,77,.12);display:flex;align-items:center;justify-content:center">'
                     f'<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#1F6FB5" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"><path d="{d}"/></svg></div>'
                     for side, d in (("left", "M15 5l-7 7 7 7"), ("right", "M9 5l7 7-7 7")))
    if not drawer:
        return f'<div class="phone" style="background:#D0FCFF">{room}{tags}{bubble}{arrows}{top_bar()}{handle()}{tabbar("home")}</div>'
    def task(icon, bg, title, sub, nxt=False, done=False):
        ring = "background:linear-gradient(180deg,#EAF6FF,#DDF0FF);box-shadow:inset 0 0 0 2px #7CC6F2;" if nxt else ""
        tag = '<span style="position:absolute;top:-10px;left:16px;font-size:10.5px;font-weight:800;letter-spacing:.06em;color:#fff;background:linear-gradient(180deg,#5BB8F7,#2F8FE0);border-radius:9px;padding:2px 9px">UP NEXT</span>' if nxt else ""
        btn = ('<div style="width:48px;height:48px;border-radius:24px;background:linear-gradient(180deg,#5BB8F7,#2F8FE0);box-shadow:0 6px 14px rgba(47,143,224,.35);display:flex;align-items:center;justify-content:center">'
               '<svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="3.6" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12.5l4.5 4.5L19 7.5"/></svg></div>') if done else \
              (f'<div style="width:48px;height:48px;border-radius:24px;background:#fff;box-shadow:0 2px 6px rgba(20,43,77,.08);display:flex;align-items:center;justify-content:center">{G.paw(24, "#D9E4EE", "#BFCEDC")}</div>')
        t = f'<span style="color:#9AAFC3;text-decoration:line-through">{title}</span>' if done else title
        return (f'<div class="task" style="position:relative;{ring}">{tag}<div class="tile" style="background:{bg}">{icon}</div>'
                f'<div style="flex:1"><div style="font-size:16.5px;font-weight:700;line-height:1.2">{t}</div>'
                f'<div style="display:flex;align-items:center;gap:8px;margin-top:4px"><span class="muted" style="font-size:13px">{sub}</span><span class="pawchip">{G.paw(13)}+5</span></div></div>{btn}</div>')
    w, s, c = (OI.icon(n, 34) for n in ("water", "stretch", "curtains"))
    sheet = (f'<div style="position:absolute;left:0;right:0;top:250px;bottom:0;background:#fff;border-radius:34px 34px 0 0;z-index:4;padding:10px 20px 0;box-shadow:0 -10px 30px rgba(20,43,77,.12)">'
             f'<div style="width:40px;height:5px;border-radius:3px;background:#D5E2EE;margin:0 auto 16px"></div>'
             f'<div style="display:flex;justify-content:space-between;align-items:flex-start">'
             f'<div><div style="font-size:26px;font-weight:800;letter-spacing:-.3px">3 tiny things</div><div class="muted" style="font-size:13.5px;margin-top:1px">1 done · 4 more waiting for later</div></div>'
             f'<div style="width:46px;height:46px;border-radius:23px;background:linear-gradient(180deg,#5BB8F7,#2F8FE0);box-shadow:0 8px 16px rgba(47,143,224,.35);display:flex;align-items:center;justify-content:center">{G.plus(20, "#fff")}</div></div>'
             f'<div style="height:10px;border-radius:5px;background:#EEF3F8;margin:14px 0 18px;overflow:hidden"><div style="width:33%;height:100%;border-radius:5px;background:linear-gradient(90deg,#7FD0FF,#2F8FE0)"></div></div>'
             f'<div style="display:flex;align-items:center;gap:8px;font-size:14px;font-weight:700;color:{MUTED};margin-bottom:12px">{G.spark(18)}Morning</div>'
             f'<div style="display:flex;flex-direction:column;gap:12px">'
             f'{task(w, "#DDF2FD", "Drink a glass of water", "1 min", done=True)}{task(s, "#EEE8FC", "Stretch like a cat", "2 min", nxt=True)}{task(c, "#FFF2D2", "Open the curtains", "10 sec")}</div></div>')
    dim = '<div style="position:absolute;inset:0;background:rgba(20,43,77,.22);z-index:3"></div>'
    return f'<div class="phone" style="background:#D0FCFF">{room}{top_bar()}{dim}{sheet}{tabbar("home")}</div>'

def focus():
    import math
    r = 92; circ = 2 * math.pi * r; prog = 760 / 1200
    return f'''<div class="phone" style="background:#1D4673">
<img src="{IMG}/focus_night.png" style="position:absolute;left:0;top:0;width:390px">
<div style="position:absolute;top:54px;left:16px;right:16px;display:flex;justify-content:space-between;align-items:center">
  <div style="width:44px;height:44px;border-radius:22px;background:rgba(255,255,255,.18);backdrop-filter:blur(8px);display:flex;align-items:center;justify-content:center">
    <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M15 5l-7 7 7 7"/></svg></div>
  <div style="color:#fff;font-weight:700;font-size:15px;background:rgba(255,255,255,.16);backdrop-filter:blur(8px);padding:9px 16px;border-radius:20px">Focus with Goj</div>
  <div style="height:44px;padding:0 13px 0 9px;border-radius:22px;background:rgba(255,255,255,.18);backdrop-filter:blur(8px);display:flex;align-items:center;gap:6px;color:#fff;font-weight:700;font-size:13px">{G.sound(22)}Rain</div>
</div>
<div style="position:absolute;left:0;right:0;top:330px;bottom:0;background:#fff;border-radius:34px 34px 0 0;padding:20px 20px 0">
  <div style="display:flex;align-items:center;gap:12px;background:#F5F9FD;border-radius:20px;padding:10px 14px">
    {G.note(30)}<div style="flex:1"><div class="muted" style="font-size:11px;letter-spacing:.08em">WORKING ON</div><div style="font-size:16.5px;font-weight:700">Answer 3 emails</div></div>
    <span style="font-size:13px;font-weight:700;color:#1F6FB5">Change</span></div>
  <div style="position:relative;width:210px;height:210px;margin:18px auto 10px">
    <svg width="210" height="210" viewBox="0 0 210 210"><defs><linearGradient id="tg" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#8FD6FF"/><stop offset="1" stop-color="#2F8FE0"/></linearGradient></defs>
      <circle cx="105" cy="105" r="{r}" fill="none" stroke="#EEF3F8" stroke-width="18"/>
      <circle cx="105" cy="105" r="{r}" fill="none" stroke="url(#tg)" stroke-width="18" stroke-linecap="round" stroke-dasharray="{circ*prog:.0f} {circ:.0f}" transform="rotate(-90 105 105)"/></svg>
    <div style="position:absolute;inset:0;display:flex;flex-direction:column;align-items:center;justify-content:center">
      <div style="font-size:50px;font-weight:800;letter-spacing:-1px;line-height:1">12:40</div><div class="muted" style="font-size:13px;margin-top:4px">of 20 minutes</div></div>
  </div>
  <div style="display:flex;gap:12px">
    <div style="flex:1;height:56px;border-radius:28px;background:#EEF3F8;display:flex;align-items:center;justify-content:center;font-weight:700;font-size:16px">Pause</div>
    <div style="flex:1.5;height:56px;border-radius:28px;background:linear-gradient(180deg,#5BB8F7,#2F8FE0);box-shadow:0 10px 20px rgba(47,143,224,.35);color:#fff;display:flex;align-items:center;justify-content:center;gap:8px;font-weight:800;font-size:16px">I did it! {G.paw(20, "#fff", "#E6F4FF")}</div>
  </div>
  <div style="margin-top:16px;background:#FFF8E6;border-radius:22px;padding:12px 14px">
    <div style="display:flex;align-items:center;gap:8px;font-weight:700;font-size:14.5px">{G.spark(20)}Parked thoughts<span class="muted" style="margin-left:auto;font-size:12px">for later</span></div>
    <div style="display:flex;gap:6px;margin-top:8px"><span style="background:#fff;border-radius:12px;padding:5px 10px;font-size:12.5px;font-weight:600">Buy cat food</span><span style="background:#fff;border-radius:12px;padding:5px 10px;font-size:12.5px;font-weight:600">Text Sam back</span></div>
  </div>
</div><div class="home"></div></div>'''

def quests():
    def q(icon, title, prog, total, reward):
        pct = int(100 * prog / total)
        return (f'<div class="card" style="display:flex;align-items:center;gap:12px;padding:14px;border-radius:26px">'
                f'<div class="tile" style="background:#F5F9FD">{icon}</div>'
                f'<div style="flex:1"><div style="font-size:15.5px;font-weight:700;line-height:1.25">{title}</div>'
                f'<div style="display:flex;align-items:center;gap:8px;margin-top:7px"><div style="flex:1;height:8px;border-radius:4px;background:#EEF3F8;overflow:hidden"><div style="width:{pct}%;height:100%;border-radius:4px;background:linear-gradient(90deg,#7FD0FF,#2F8FE0)"></div></div>'
                f'<span class="muted" style="font-size:12px">{prog}/{total}</span></div></div>'
                f'<div style="display:flex;flex-direction:column;align-items:center;gap:1px;min-width:44px;font-size:12px;font-weight:800;color:#1F6FB5">{G.paw(22)}+{reward}</div></div>')
    def item(ic, name, state, bg):
        tag = {"wear": '<span style="font-size:11px;font-weight:700;color:#fff;background:linear-gradient(180deg,#5BB8F7,#2F8FE0);border-radius:9px;padding:2px 8px">Wearing</span>',
               "own": '<span style="font-size:11px;font-weight:700;color:#1F6FB5">Owned</span>'}.get(state, f'<span style="display:inline-flex;align-items:center;gap:2px;font-size:12px;font-weight:800">{G.star(14)}{state}</span>')
        return (f'<div class="card" style="flex-shrink:0;width:104px;padding:12px 8px;border-radius:24px;display:flex;flex-direction:column;align-items:center;gap:6px">'
                f'<div style="width:64px;height:64px;border-radius:20px;background:{bg};display:flex;align-items:center;justify-content:center">{OI.icon(ic, 44)}</div>'
                f'<span style="font-size:13px;font-weight:700">{name}</span>{tag}</div>')
    return f'''<div class="phone">
<div style="padding:62px 20px 0;display:flex;justify-content:space-between;align-items:center"><div class="h1">Quests</div>
  <div class="glass" style="height:42px;padding:0 13px 0 9px;display:flex;align-items:center;gap:6px;font-weight:800;font-size:15px">{G.star(24)}120</div></div>
<div style="position:relative;margin:16px 20px 0;height:200px;border-radius:30px;overflow:hidden;background:linear-gradient(180deg,#2A4F86,#5E9EE0 60%,#BFE8FF);box-shadow:0 14px 30px rgba(30,70,130,.25)">
  <div style="position:absolute;left:-60px;bottom:-70px;width:260px;height:130px;border-radius:50%;background:#EFFAFF"></div><img src="{IMG}/stargazing.png" style="position:absolute;left:84px;top:-4px;width:330px;-webkit-mask-image:linear-gradient(90deg,transparent 0,#000 46px)">
  
  <div style="position:absolute;left:16px;top:14px;font-size:11px;font-weight:800;letter-spacing:.1em;color:#fff;background:rgba(255,255,255,.2);backdrop-filter:blur(6px);border-radius:10px;padding:4px 10px">WINTER EVENT · 6 DAYS LEFT</div>
  <div style="position:absolute;left:18px;top:48px;color:#fff;text-shadow:0 2px 8px rgba(10,30,70,.35)"><div style="font-size:22px;font-weight:800">Stargazing Week</div><div style="font-size:12.5px;font-weight:600;opacity:.95">Win Goj's star scarf</div></div>
  <div style="position:absolute;right:16px;bottom:18px;height:40px;padding:0 18px;border-radius:20px;background:#fff;color:#1F6FB5;font-weight:800;font-size:14px;display:flex;align-items:center">Join</div>
</div>
<div style="display:flex;justify-content:space-between;align-items:baseline;padding:22px 22px 10px"><span style="font-size:20px;font-weight:800">Today</span><span class="muted" style="font-size:12.5px">New in 9h</span></div>
<div style="display:flex;flex-direction:column;gap:10px;padding:0 20px">
  {q(G.paw(30), "Tick 3 tiny things", 2, 3, 10)}{q(G.timer(30), "Focus with Goj for 10 min", 0, 1, 15)}{q(G.heart(30), "Check in with your mood", 1, 1, 5)}
</div>
<div style="display:flex;justify-content:space-between;align-items:baseline;padding:22px 22px 10px"><span style="font-size:20px;font-weight:800">Goj's closet</span><span style="font-size:13px;font-weight:700;color:#1F6FB5">See all</span></div>
<div style="display:flex;gap:10px;padding:0 20px">{item("scarf","Scarf","wear","#E6F4FF")}{item("beanie","Beanie","own","#FFEDE8")}{item("bow","Bow tie","40","#F1ECFF")}</div>
{tabbar("quests")}</div>'''

if __name__ == "__main__":
    css = CSS + EXTRA
    with sync_playwright() as p:
        b = p.chromium.launch()
        pg = b.new_page(viewport={"width": 390, "height": 844}, device_scale_factor=3)
        for name, fn in [("Goj-Home", lambda: home(False)), ("Goj-Home-drawer", lambda: home(True)), ("Goj-Focus", focus), ("Goj-Quests", quests)]:
            html = f"<!doctype html><html><head><meta charset='utf-8'><style>{css}</style></head><body>{fn()}</body></html>"
            open(f"/home/claude/polish/{name}.html", "w").write(html)
            pg.goto(f"file:///home/claude/polish/{name}.html"); pg.wait_for_timeout(300)
            pg.screenshot(path=f"/home/claude/polish/{name}.png", clip={"x": 0, "y": 0, "width": 390, "height": 844})
        b.close()
    print("ok")
