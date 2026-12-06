"""Flat ink icon set for the cool cat app (viewBox 0 0 64 64)."""
INK = "#1F3A5C"
S = f'stroke="{INK}" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"'

ICONS = {
"water": f'''<path d="M18 12h28l-4 40a4 4 0 0 1-4 4H26a4 4 0 0 1-4-4z" fill="#fff" {S}/>
<path d="M21 30c6 3 16-3 22 0l-2.3 22a2.5 2.5 0 0 1-2.5 2.2H25.8a2.5 2.5 0 0 1-2.5-2.2z" fill="#7CC6F2"/>
<path d="M18 12h28l-4 40a4 4 0 0 1-4 4H26a4 4 0 0 1-4-4z" fill="none" {S}/>
<path d="M25 18l2 26" stroke="#fff" stroke-width="3" stroke-linecap="round"/><circle cx="36" cy="40" r="2.5" fill="#fff"/>''',
"curtains": f'''<rect x="12" y="10" width="40" height="44" rx="4" fill="#BDE7FF" {S}/>
<circle cx="38" cy="26" r="7" fill="#FFD66B"/><path d="M12 44c10-6 22-6 40 2v8H12z" fill="#9BE3C9"/>
<path d="M8 8h48" {S}/><path d="M12 10c2 14 2 30-2 46h10c-4-16-2-32 0-46z" fill="#FFB8C9" {S}/>
<path d="M52 10c-2 14-2 30 2 46H44c4-16 2-32 0-46z" fill="#FFB8C9" {S}/>''',
"stretch": f'''<rect x="8" y="34" width="40" height="16" rx="8" fill="#C9B6F0" {S}/>
<circle cx="46" cy="42" r="10" fill="#B39DEB" {S}/><circle cx="46" cy="42" r="5" fill="#C9B6F0" {S}/>
<path d="M14 38h22" stroke="#fff" stroke-width="3" stroke-linecap="round"/>
<path d="M22 22l6-10 6 10" fill="none" {S}/><circle cx="28" cy="9" r="0" />''',
"pills": f'''<rect x="18" y="20" width="28" height="36" rx="6" fill="#fff" {S}/>
<rect x="15" y="10" width="34" height="12" rx="4" fill="#9BE3C9" {S}/>
<rect x="18" y="30" width="28" height="14" fill="#A9D4FF" stroke="{INK}" stroke-width="3"/>
<path d="M28 37h8M32 33v8" stroke="#fff" stroke-width="3" stroke-linecap="round"/>''',
"sneaker": f'''<path d="M8 40c0-8 4-18 10-22l6 6c4 0 8-2 10-6 6 4 10 10 18 12 4 1 6 4 6 8v4H8z" fill="#FF9F8A" {S}/>
<path d="M8 42h50v6a4 4 0 0 1-4 4H12a4 4 0 0 1-4-4z" fill="#fff" {S}/>
<path d="M26 28l4 4M31 25l4 4" stroke="#fff" stroke-width="3" stroke-linecap="round"/>''',
"phone": f'''<rect x="18" y="8" width="28" height="48" rx="6" fill="#3A4F7A" {S}/>
<rect x="22" y="14" width="20" height="34" rx="2" fill="#7FA6E8"/>
<path d="M36 24a7 7 0 1 1-6 10 6 6 0 0 0 6-10z" fill="#FFE08A"/>
<text x="38" y="20" font-size="9" font-weight="800" fill="#fff" font-family="Poppins">z</text>''',
"notebook": f'''<rect x="14" y="8" width="36" height="48" rx="4" fill="#fff" {S}/>
<path d="M14 8h8v48h-8a0 0 0 0 1 0 0z" fill="#C9B6F0" {S}/><path d="M28 20h16M28 28h16M28 36h10" stroke="#A9D4FF" stroke-width="3" stroke-linecap="round"/>
<path d="M40 44l8-8 4 4-8 8h-4z" fill="#FFE08A" {S}/>''',
"bolt": f'''<path d="M36 4L12 36h16l-4 24 26-34H34z" fill="#FFD66B" {S}/>''',
"star": f'''<path d="M32 6l7.6 16 17.4 2.2-12.8 12 3.3 17.3L32 45l-15.5 8.5 3.3-17.3L7 24.2l17.4-2.2z" fill="#FFD66B" {S}/>''',
"sun": f'''<circle cx="32" cy="32" r="12" fill="#FFD66B" {S}/><path d="M32 6v7M32 51v7M6 32h7M51 32h7M13.6 13.6l5 5M45.4 45.4l5 5M13.6 50.4l5-5M45.4 18.6l5-5" {S}/>''',
"moon": f'''<path d="M42 8a24 24 0 1 0 16 34A20 20 0 0 1 42 8z" fill="#FFE08A" {S}/>''',
"cloudsun": f'''<circle cx="40" cy="22" r="11" fill="#FFD66B" {S}/><path d="M14 50a10 10 0 0 1 2-20 13 13 0 0 1 25 2 9 9 0 0 1 3 18z" fill="#fff" {S}/>''',
"heart": f'''<path d="M32 54C10 40 6 26 12 18c6-7 15-5 20 3 5-8 14-10 20-3 6 8 2 22-20 36z" fill="#FFB3C6" {S}/>''',
"wind": f'''<path d="M8 24h30a8 8 0 1 0-8-8M8 34h42a8 8 0 1 1-8 8M8 44h20" fill="none" {S}/>''',
"thoughts": f'''<path d="M12 36a12 12 0 0 1 4-23 15 15 0 0 1 28 1 11 11 0 0 1 4 22z" fill="#fff" {S}/><circle cx="18" cy="46" r="4" fill="#fff" {S}/><circle cx="11" cy="54" r="2.5" fill="#fff" {S}/>
<path d="M22 24h16M22 30h10" stroke="#C9B6F0" stroke-width="3" stroke-linecap="round"/>''',
"boxes": f'''<rect x="8" y="34" width="22" height="20" rx="3" fill="#FFE08A" {S}/><rect x="34" y="34" width="22" height="20" rx="3" fill="#9BE3C9" {S}/><rect x="20" y="12" width="24" height="22" rx="3" fill="#FF9F8A" {S}/>''',
"clock": f'''<circle cx="32" cy="34" r="22" fill="#fff" {S}/><path d="M32 22v12l8 6" fill="none" {S}/><path d="M26 6h12M32 6v6" {S}/>''',
"gift": f'''<rect x="10" y="26" width="44" height="30" rx="3" fill="#A9D4FF" {S}/><rect x="6" y="18" width="52" height="10" rx="3" fill="#7CC6F2" {S}/>
<path d="M32 18v38" stroke="#FFB3C6" stroke-width="6"/><path d="M32 18c-6-12-18-10-14-2 2 3 8 2 14 2 6 0 12 1 14-2 4-8-8-10-14 2z" fill="#FFB3C6" {S}/>''',
"trophy": f'''<path d="M20 8h24v16a12 12 0 0 1-24 0z" fill="#FFD66B" {S}/><path d="M20 12h-8a8 8 0 0 0 10 12M44 12h8a8 8 0 0 1-10 12" fill="none" {S}/>
<path d="M28 36h8v8h-8z" fill="#FFD66B" {S}/><rect x="20" y="44" width="24" height="10" rx="2" fill="#A9D4FF" {S}/>''',
"scarf": f'''<path d="M8 22c16 8 32 8 48 0v12c-16 8-32 8-48 0z" fill="#3FA9F5" {S}/><path d="M36 32l2 24 10-2-4-22" fill="#3FA9F5" {S}/>
<path d="M16 28l4 2M26 31l4 1M38 31l4-1M48 27l4-2" stroke="#fff" stroke-width="3" stroke-linecap="round"/>''',
"beanie": f'''<path d="M10 42a22 22 0 0 1 44 0z" fill="#FF9F8A" {S}/><rect x="8" y="40" width="48" height="12" rx="5" fill="#fff" {S}/><circle cx="32" cy="16" r="7" fill="#fff" {S}/>''',
"bow": f'''<path d="M32 32L8 18v28zM32 32l24-14v28z" fill="#C9B6F0" {S}/><rect x="26" y="25" width="12" height="14" rx="4" fill="#B39DEB" {S}/>''',
"rug": f'''<ellipse cx="32" cy="36" rx="26" ry="14" fill="#9BE3C9" {S}/><ellipse cx="32" cy="36" rx="16" ry="7" fill="none" stroke="#fff" stroke-width="3" stroke-dasharray="4 4"/>''',
"paw": f'''<ellipse cx="32" cy="40" rx="12" ry="10" fill="#FFB3C6" {S}/><circle cx="16" cy="26" r="6" fill="#FFB3C6" {S}/><circle cx="26" cy="16" r="6" fill="#FFB3C6" {S}/><circle cx="38" cy="16" r="6" fill="#FFB3C6" {S}/><circle cx="48" cy="26" r="6" fill="#FFB3C6" {S}/>''',
"rain": f'''<path d="M14 36a10 10 0 0 1 2-20 13 13 0 0 1 25 2 9 9 0 0 1 3 18z" fill="#fff" {S}/><path d="M22 44l-3 8M32 44l-3 8M42 44l-3 8" stroke="#7CC6F2" stroke-width="4" stroke-linecap="round"/>''',
"lock": f'''<rect x="14" y="28" width="36" height="28" rx="6" fill="#CFE3F0" {S}/><path d="M22 28v-8a10 10 0 0 1 20 0v8" fill="none" {S}/><circle cx="32" cy="42" r="4" fill="{INK}"/>''',
"map": f'''<path d="M8 14l16-6 16 6 16-6v42l-16 6-16-6-16 6z" fill="#E0F7EE" {S}/><path d="M24 8v42M40 14v42" {S}/><path d="M14 40c6-10 16 0 22-10s12-8 14-12" fill="none" stroke="#FF9F8A" stroke-width="3" stroke-dasharray="3 4" stroke-linecap="round"/>''',
"telescope": f'''<path d="M12 30l34-14 4 10-34 14z" fill="#A9D4FF" {S}/><path d="M28 34l-8 22M32 33l8 23" {S}/>''',
}

def icon(name, size=40, extra=""):
    return f'<svg width="{size}" height="{size}" viewBox="0 0 64 64" aria-hidden="true" {extra}>{ICONS[name]}</svg>'
