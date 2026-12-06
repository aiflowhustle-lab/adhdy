"""Glossy colour icons (no outline): 2-stop gradients + a white highlight. viewBox 0 0 64 64."""
_n = [0]

def _g(c1, c2, vertical=True):
    _n[0] += 1
    gid = f"g{_n[0]}"
    x2, y2 = ("0", "1") if vertical else ("1", "1")
    return gid, f'<linearGradient id="{gid}" x1="0" y1="0" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{c1}"/><stop offset="1" stop-color="{c2}"/></linearGradient>'

def _svg(size, defs, body):
    return f'<svg width="{size}" height="{size}" viewBox="0 0 64 64" aria-hidden="true"><defs>{defs}</defs>{body}</svg>'

HI = 'fill="#fff" opacity=".55"'

def timer(s=28):
    a, d = _g("#7FD0FF", "#2F8FE0")
    return _svg(s, d, f'<rect x="26" y="4" width="12" height="7" rx="3.5" fill="#2F8FE0"/><circle cx="32" cy="36" r="24" fill="url(#{a})"/>'
                f'<circle cx="32" cy="36" r="17" fill="#fff"/><path d="M32 24v13l8 5" fill="none" stroke="#2F8FE0" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>'
                f'<ellipse cx="20" cy="22" rx="6" ry="3.5" {HI} transform="rotate(-35 20 22)"/>')

def wind(s=28):
    a, d = _g("#9BF0CF", "#36BE8E")
    return _svg(s, d, f'<path d="M8 24h28a9 9 0 1 0-9-9" fill="none" stroke="url(#{a})" stroke-width="7" stroke-linecap="round"/>'
                f'<path d="M8 36h40a9 9 0 1 1-9 9" fill="none" stroke="url(#{a})" stroke-width="7" stroke-linecap="round"/>'
                f'<path d="M8 48h16" stroke="url(#{a})" stroke-width="7" stroke-linecap="round"/>')

def note(s=28):
    a, d = _g("#C8B5FF", "#8B6CF0")
    return _svg(s, d, f'<rect x="10" y="6" width="44" height="52" rx="12" fill="url(#{a})"/><rect x="18" y="18" width="28" height="5" rx="2.5" fill="#fff"/>'
                f'<rect x="18" y="29" width="20" height="5" rx="2.5" fill="#fff" opacity=".85"/><rect x="18" y="40" width="24" height="5" rx="2.5" fill="#fff" opacity=".7"/>'
                f'<ellipse cx="20" cy="11" rx="7" ry="2.5" {HI}/>')

def heart(s=28):
    a, d = _g("#FFB3CC", "#FF6F9C")
    return _svg(s, d, f'<path d="M32 56C10 42 5 27 11 18c6-8 16-6 21 2 5-8 15-10 21-2 6 9 1 24-21 38z" fill="url(#{a})"/>'
                f'<ellipse cx="19" cy="23" rx="6" ry="3.5" {HI} transform="rotate(-40 19 23)"/>')

def spark(s=28):
    a, d = _g("#FFE48A", "#FFB21E")
    return _svg(s, d, f'<path d="M32 4l7 19 19 7-19 7-7 19-7-19-19-7 19-7z" fill="url(#{a})"/><circle cx="51" cy="12" r="5" fill="#FFD25A"/>'
                f'<ellipse cx="27" cy="20" rx="3" ry="6" {HI} transform="rotate(25 27 20)"/>')

def moon(s=28):
    a, d = _g("#AFC0FF", "#5B6FE6")
    return _svg(s, d, f'<path d="M40 6a26 26 0 1 0 18 40A21 21 0 0 1 40 6z" fill="url(#{a})"/><circle cx="48" cy="14" r="3" fill="#FFD25A"/>'
                f'<ellipse cx="19" cy="22" rx="5" ry="3" {HI} transform="rotate(-45 19 22)"/>')

def bell(s=28):
    a, d = _g("#7FD0FF", "#2F8FE0")
    return _svg(s, d, f'<path d="M32 6c-11 0-18 8-18 19v11l-5 8h46l-5-8V25c0-11-7-19-18-19z" fill="url(#{a})"/><circle cx="32" cy="52" r="6" fill="#2F8FE0"/>'
                f'<circle cx="49" cy="12" r="7" fill="#FF7A6B"/><ellipse cx="22" cy="18" rx="5" ry="3" {HI} transform="rotate(-50 22 18)"/>')

def clock(s=28):
    a, d = _g("#FFD38A", "#FF9A3D")
    return _svg(s, d, f'<circle cx="32" cy="32" r="26" fill="url(#{a})"/><circle cx="32" cy="32" r="19" fill="#fff"/>'
                f'<path d="M32 21v12h9" fill="none" stroke="#FF9A3D" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>'
                f'<ellipse cx="19" cy="17" rx="6" ry="3" {HI} transform="rotate(-40 19 17)"/>')

def sound(s=28):
    a, d = _g("#9BF0CF", "#36BE8E")
    return _svg(s, d, f'<path d="M8 24h10l14-12v40L18 40H8z" fill="url(#{a})"/><path d="M42 22a14 14 0 0 1 0 20M48 15a24 24 0 0 1 0 34" fill="none" stroke="#36BE8E" stroke-width="5" stroke-linecap="round"/>')

def globe(s=28):
    a, d = _g("#C8B5FF", "#8B6CF0")
    return _svg(s, d, f'<circle cx="32" cy="32" r="26" fill="url(#{a})"/><path d="M6 32h52M32 6c-9 9-9 43 0 52M32 6c9 9 9 43 0 52" fill="none" stroke="#fff" stroke-width="3.5" opacity=".85"/>'
                f'<ellipse cx="19" cy="17" rx="6" ry="3" {HI} transform="rotate(-40 19 17)"/>')

def chat(s=28):
    a, d = _g("#7FD0FF", "#2F8FE0")
    return _svg(s, d, f'<path d="M8 14a8 8 0 0 1 8-8h32a8 8 0 0 1 8 8v22a8 8 0 0 1-8 8H26l-12 10v-10h-0a8 8 0 0 1-6-8z" fill="url(#{a})"/>'
                f'<circle cx="22" cy="25" r="4" fill="#fff"/><circle cx="32" cy="25" r="4" fill="#fff"/><circle cx="42" cy="25" r="4" fill="#fff"/>')

def shield(s=28):
    a, d = _g("#9BF0CF", "#36BE8E")
    return _svg(s, d, f'<path d="M32 4l22 8v16c0 15-9 26-22 32C19 54 10 43 10 28V12z" fill="url(#{a})"/><path d="M22 31l7 7 13-14" fill="none" stroke="#fff" stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"/>')

def help_(s=28):
    a, d = _g("#FFD38A", "#FF9A3D")
    return _svg(s, d, f'<circle cx="32" cy="32" r="26" fill="url(#{a})"/><path d="M24 24a8 8 0 1 1 11 7c-2 1-3 3-3 5v2" fill="none" stroke="#fff" stroke-width="5.5" stroke-linecap="round"/><circle cx="32" cy="47" r="3.5" fill="#fff"/>')

def star(s=28):
    a, d = _g("#FFE48A", "#FFB21E")
    return _svg(s, d, f'<path d="M32 5l8 17 18 2-13 13 3 19-16-9-16 9 3-19L6 24l18-2z" fill="url(#{a})"/><ellipse cx="25" cy="20" rx="3" ry="5" {HI} transform="rotate(30 25 20)"/>')

def paw(s=28, c1="#7FD0FF", c2="#2F8FE0"):
    a, d = _g(c1, c2)
    return _svg(s, d, f'<g fill="url(#{a})"><ellipse cx="32" cy="42" rx="14" ry="12"/><circle cx="13" cy="27" r="7"/><circle cx="24" cy="15" r="7"/><circle cx="40" cy="15" r="7"/><circle cx="51" cy="27" r="7"/></g>')

def plus(s=18, col="#7F97AE"):
    return f'<svg width="{s}" height="{s}" viewBox="0 0 24 24"><path d="M12 5v14M5 12h14" stroke="{col}" stroke-width="3" stroke-linecap="round"/></svg>'

def chevron(s=16, col="#A9B6C6"):
    return f'<svg width="{s}" height="{s}" viewBox="0 0 24 24" fill="none" stroke="{col}" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"><path d="M9 5l7 7-7 7"/></svg>'

# solid tab glyphs: active = navy/sky gradient, inactive = soft grey
def tab(kind, active, s=30):
    c1, c2 = ("#5BB8F7", "#1F6FB5") if active else ("#C9D3DE", "#B3BFCC")
    a, d = _g(c1, c2)
    shapes = {
        "home": f'<path d="M8 30L32 9l24 21v22a6 6 0 0 1-6 6H40V42H24v16H14a6 6 0 0 1-6-6z" fill="url(#{a})"/>',
        "tools": f'<rect x="7" y="20" width="50" height="36" rx="10" fill="url(#{a})"/><path d="M23 20v-5a4 4 0 0 1 4-4h10a4 4 0 0 1 4 4v5" fill="none" stroke="url(#{a})" stroke-width="5"/><rect x="27" y="31" width="10" height="8" rx="3" fill="#fff"/>',
        "quests": f'<path d="M7 14l16-6 18 6 16-6v42l-16 6-18-6-16 6z" fill="url(#{a})"/><path d="M14 40c7-9 13 2 19-6s9-10 13-13" fill="none" stroke="#fff" stroke-width="4" stroke-dasharray="1 7" stroke-linecap="round"/>',
        "me": f'<circle cx="32" cy="22" r="13" fill="url(#{a})"/><path d="M8 58c2-14 12-21 24-21s22 7 24 21z" fill="url(#{a})"/>',
    }
    return _svg(s, d, shapes[kind])
