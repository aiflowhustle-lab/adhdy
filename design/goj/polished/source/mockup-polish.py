"""Polished Tools and Me screens for Goj (sky blue + white)."""
import sys
sys.path.insert(0, "/home/claude/polish")
import gicons as G
from playwright.sync_api import sync_playwright

P = "file:///home/claude/polish"
HEAD = "file:///home/claude/rich/img/cat_head.png"
NAVY, MUTED = "#142B4D", "#6E86A0"

CSS = f"""
*{{box-sizing:border-box}}
body{{margin:0;font-family:Poppins,sans-serif;color:{NAVY};-webkit-font-smoothing:antialiased}}
.phone{{width:390px;height:844px;position:relative;overflow:hidden;
  background:linear-gradient(180deg,#BEE6FF 0%,#DCF1FF 26%,#EDF5FC 52%,#F1F4F9 100%)}}
.card{{background:#fff;border-radius:30px;box-shadow:0 1px 0 rgba(20,43,77,.03),0 10px 30px rgba(47,143,224,.07)}}
.h1{{font-size:34px;font-weight:800;letter-spacing:-.5px;line-height:1.05}}
.lbl{{display:flex;align-items:center;gap:8px;font-size:15.5px;font-weight:600;white-space:nowrap}}
.big{{font-size:26px;font-weight:800;letter-spacing:-.3px;line-height:1.1}}
.muted{{color:{MUTED};font-weight:600}}
.plusbtn{{width:34px;height:34px;border-radius:17px;background:#F1F5F9;display:flex;align-items:center;justify-content:center}}
.tabbar{{position:absolute;left:0;right:0;bottom:0;height:96px;background:#fff;display:flex;justify-content:space-around;align-items:flex-start;padding:8px 8px 0;
  box-shadow:0 -6px 24px rgba(20,43,77,.05)}}
.tab{{width:64px;height:58px;border-radius:18px;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:2px;font-size:11px;font-weight:600;color:#A3B1C2}}
.tab.on{{background:#E6F4FF;color:#1F6FB5;font-weight:700}}
.home{{position:absolute;bottom:8px;left:50%;transform:translateX(-50%);width:134px;height:5px;border-radius:3px;background:{NAVY}}}
.row{{display:flex;align-items:center;gap:14px;height:62px;padding:0 18px;font-size:16.5px;font-weight:700}}
.row+.row{{border-top:1px solid #EEF2F6}}
"""

def tabbar(active):
    out = []
    for key, name in [("home", "Home"), ("tools", "Tools"), (None, "Focus"), ("quests", "Quests"), ("me", "Me")]:
        if key is None:
            out.append('<div style="display:flex;flex-direction:column;align-items:center;gap:4px;font-size:11px;font-weight:600;color:#A3B1C2;margin-top:-26px">'
                       '<div style="position:relative;width:62px;height:62px;border-radius:31px;overflow:hidden;border:4px solid #fff;'
                       'background:radial-gradient(circle at 50% 25%,#8FD6FF,#3FA9F5 70%);box-shadow:0 8px 18px rgba(63,169,245,.35)">'
                       f'<img src="{HEAD}" style="position:absolute;left:50%;bottom:-5px;transform:translateX(-50%);width:52px"></div>Focus</div>')
        else:
            on = key == active
            out.append(f'<div class="tab{" on" if on else ""}">{G.tab(key, on, 28)}{name}</div>')
    return f'<nav class="tabbar">{"".join(out)}</nav><div class="home"></div>'

# ---------------- Tools ----------------
def tools():
    rings = ('<svg width="74" height="74" viewBox="0 0 74 74" style="position:absolute;right:14px;bottom:14px">'
             '<circle cx="37" cy="37" r="34" fill="#E6FAF2"/><circle cx="37" cy="37" r="24" fill="#C9F3E2"/><circle cx="37" cy="37" r="13" fill="#7EDFB9"/></svg>')
    focus_ring = ('<svg width="70" height="70" viewBox="0 0 70 70" style="position:absolute;right:16px;bottom:16px">'
                  '<circle cx="35" cy="35" r="28" fill="none" stroke="#EAF2FA" stroke-width="10"/>'
                  '<circle cx="35" cy="35" r="28" fill="none" stroke="url(#fr)" stroke-width="10" stroke-linecap="round" stroke-dasharray="110 176" transform="rotate(-90 35 35)"/>'
                  '<defs><linearGradient id="fr"><stop offset="0" stop-color="#7FD0FF"/><stop offset="1" stop-color="#2F8FE0"/></linearGradient></defs></svg>')
    chips = ''.join(f'<span style="display:block;background:{c};border-radius:10px;padding:4px 9px;font-size:11.5px;font-weight:600;color:{t};margin-top:6px;width:max-content">{x}</span>'
                    for x, c, t in [("Buy cat food", "#F1ECFF", "#5B45B8"), ("Text Sam", "#EAF6FF", "#1F6FB5")])
    def cell(icon, title, inner, plus=False, h=176):
        pb = f'<div class="plusbtn">{G.plus()}</div>' if plus else ""
        return (f'<div class="card" style="position:relative;height:{h}px;padding:16px 16px 16px 18px;overflow:hidden">'
                f'<div style="display:flex;justify-content:space-between;align-items:center"><div class="lbl">{icon}{title}</div>{pb}</div>{inner}</div>')
    grid = "".join([
        cell(G.heart(24), "Mood", f'<div class="big" style="margin-top:12px">Not yet</div><div class="muted" style="font-size:13px;margin-top:2px">--:--</div>'
             f'<img src="{P}/face_grey.png" style="position:absolute;right:6px;bottom:-4px;width:86px;opacity:.75">', plus=True),
        cell(G.wind(24), "Breathe", f'<div class="big" style="margin-top:12px">1 min</div><div class="muted" style="font-size:13px;margin-top:2px">With Goj</div>{rings}'),
        cell(G.note(24), "Brain dump", f'<div class="big" style="margin-top:12px">2 <span style="font-size:15px;color:{MUTED};font-weight:600">thoughts</span></div>{chips}', plus=True),
        cell(G.timer(24), "Focus", f'<div class="big" style="margin-top:12px">25 <span style="font-size:15px;color:{MUTED};font-weight:600">min</span></div><div class="muted" style="font-size:13px;margin-top:2px">Today</div>{focus_ring}'),
        cell(G.spark(24), "Fun menu", f'<div class="big" style="margin-top:12px">Bored?</div>'
             f'<div style="position:absolute;left:18px;right:16px;bottom:16px;height:44px;border-radius:22px;background:linear-gradient(180deg,#FFD866,#FFB21E);color:#fff;font-weight:700;font-size:15px;display:flex;align-items:center;justify-content:center;text-shadow:0 1px 1px rgba(160,90,0,.3)">Pick for me</div>'),
        cell(G.moon(24), "Wind-down", f'<div class="big" style="margin-top:12px">9:30 <span style="font-size:15px;color:{MUTED};font-weight:600">pm</span></div><div class="muted" style="font-size:13px;margin-top:2px">In 2 hours</div>'
             f'<div style="position:absolute;right:16px;bottom:16px;width:54px;height:54px;border-radius:27px;background:#EEF0FF;display:flex;align-items:center;justify-content:center">{G.moon(30)}</div>'),
    ])
    return f'''<div class="phone">
<div style="padding:62px 20px 0">
  <div class="h1">Brain tools</div>
  <div class="muted" style="font-size:15px;margin-top:4px">How's your brain right now?</div>
</div>
<div style="position:relative;margin:34px 20px 0">
  <img src="{P}/goj_point.png" style="position:absolute;right:6px;top:-92px;width:118px;z-index:0">
  <div style="position:relative;z-index:1;border-radius:30px;padding:20px 20px;color:#fff;overflow:hidden;
       background:radial-gradient(circle at 85% 0%,#9FDCFF 0%,rgba(159,220,255,0) 55%),linear-gradient(135deg,#3FA9F5,#2F8FE0);box-shadow:0 14px 30px rgba(47,143,224,.35)">
    <div style="font-size:12px;font-weight:700;letter-spacing:.12em;opacity:.85">STUCK?</div>
    <div style="font-size:22px;font-weight:800;line-height:1.15;margin:4px 0 14px;max-width:220px">Start with Goj for 2 minutes</div>
    <div style="display:inline-flex;align-items:center;gap:8px;height:42px;padding:0 18px 0 14px;border-radius:21px;background:#fff;color:#1F6FB5;font-weight:700;font-size:15px">
      <svg width="16" height="16" viewBox="0 0 24 24" fill="#2F8FE0"><path d="M7 4.5v15l12.5-7.5z"/></svg>Start</div>
    <div style="position:absolute;right:-30px;bottom:-40px;width:150px;height:150px;border-radius:75px;background:rgba(255,255,255,.12)"></div>
  </div>
</div>
<div style="padding:26px 20px 12px;font-size:20px;font-weight:800">Pick a tool</div>
<div style="display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px;padding:0 20px">{grid}</div>
{tabbar("tools")}</div>'''

# ---------------- Me ----------------
def me():
    def stat(icon, val, lbl):
        return (f'<div style="flex:1;background:#F5F9FD;border-radius:18px;padding:10px 10px;display:flex;align-items:center;gap:8px">{icon}'
                f'<div><div style="font-size:16px;font-weight:800;line-height:1.1">{val}</div><div class="muted" style="font-size:11px">{lbl}</div></div></div>')
    def widget(title, art):
        return (f'<div style="flex:1;height:118px;border-radius:24px;position:relative;overflow:hidden;padding:12px;'
                f'background:linear-gradient(160deg,#EAF6FF,#D3ECFF)">{art}'
                f'<div style="position:absolute;left:12px;bottom:12px;font-size:13px;font-weight:700;color:#1F6FB5;line-height:1.2">{title}</div></div>')
    phone_art = lambda inner: (f'<div style="position:absolute;right:12px;top:10px;width:38px;height:62px;border-radius:9px;background:linear-gradient(180deg,#5BB8F7,#2F8FE0);'
                               f'box-shadow:0 6px 12px rgba(47,143,224,.3);transform:rotate(8deg);display:flex;align-items:center;justify-content:center">{inner}</div>')
    head_small = f'<img src="{HEAD}" style="width:26px">'
    rows = "".join(f'<div class="row">{ic}<span style="flex:1">{t}</span>{("<span class=muted style=font-size:14px>" + v + "</span>") if v else ""}{G.chevron()}</div>'
                   for ic, t, v in [(G.bell(30), "Notifications", ""), (G.clock(30), "Reminder times", "3"), (G.sound(30), "Sounds and haptics", ""),
                                    (G.globe(30), "Language", "English")])
    return f'''<div class="phone">
<div style="padding:62px 20px 0"><div class="h1">Me</div></div>
<div style="position:relative;margin:40px 20px 0">
  <img src="{P}/goj_peek.png" style="position:absolute;right:18px;top:-96px;width:112px;z-index:0">
  <div class="card" style="position:relative;z-index:1;padding:18px">
    <div style="display:flex;align-items:center;gap:14px">
      <div style="position:relative;width:62px;height:62px;border-radius:31px;overflow:hidden;background:radial-gradient(circle at 50% 25%,#BFE6FF,#7CC6F2 75%)">
        <img src="{HEAD}" style="position:absolute;left:50%;bottom:-5px;transform:translateX(-50%);width:54px"></div>
      <div style="flex:1"><div style="font-size:22px;font-weight:800;line-height:1.1">Alex</div>
        <span style="display:inline-block;margin-top:4px;font-size:11.5px;font-weight:700;color:#1F6FB5;background:#E6F4FF;border-radius:10px;padding:2px 9px">Level 3 · Cloud explorer</span></div>
      {G.chevron(18)}
    </div>
    <div style="display:flex;gap:8px;margin-top:14px">{stat(G.star(24), "12", "streak")}{stat(G.paw(24), "340", "paws")}{stat(G.heart(24), "6", "outfits")}</div>
  </div>
</div>
<div style="position:relative;margin:14px 20px 0;height:112px;border-radius:30px;overflow:hidden;color:#fff;
     background:radial-gradient(circle at 15% 120%,#9FDCFF 0%,rgba(159,220,255,0) 60%),linear-gradient(120deg,#2F8FE0,#4DB2F7 60%,#7CC6F2);box-shadow:0 14px 30px rgba(47,143,224,.3)">
  <img src="{P}/goj_plus.png" style="position:absolute;left:4px;top:8px;width:116px">
  <div style="position:absolute;left:128px;top:24px;right:60px"><div style="font-size:22px;font-weight:800;line-height:1.1">Goj Plus</div>
    <div style="font-size:13px;font-weight:600;opacity:.95;margin-top:3px">Every room, every outfit, cozy sounds</div></div>
  <div style="position:absolute;right:16px;top:36px;width:38px;height:38px;border-radius:19px;background:rgba(255,255,255,.25);display:flex;align-items:center;justify-content:center">{G.chevron(18, "#fff")}</div>
</div>
<div style="display:flex;gap:10px;margin:14px 20px 0">
  {widget("Home Screen<br>widget", phone_art(head_small))}
  {widget("Lock Screen<br>widget", phone_art('<div style="color:#fff;font-size:10px;font-weight:800">9:41</div>'))}
  {widget("Focus Live<br>Activity", phone_art(G.timer(20)))}
</div>
<div style="padding:22px 24px 10px;font-size:15px;font-weight:700;color:{MUTED}">Settings</div>
<div class="card" style="margin:0 20px">{rows}</div>
{tabbar("me")}</div>'''

if __name__ == "__main__":
    with sync_playwright() as p:
        b = p.chromium.launch()
        pg = b.new_page(viewport={"width": 390, "height": 844}, device_scale_factor=3)
        for name, fn in [("Goj-Tools", tools), ("Goj-Me", me)]:
            html = f"<!doctype html><html><head><meta charset='utf-8'><style>{CSS}</style></head><body>{fn()}</body></html>"
            open(f"/home/claude/polish/{name}.html", "w").write(html)
            pg.goto(f"file:///home/claude/polish/{name}.html"); pg.wait_for_timeout(250)
            pg.screenshot(path=f"/home/claude/polish/{name}.png", clip={"x": 0, "y": 0, "width": 390, "height": 844})
        b.close()
    print("ok")
