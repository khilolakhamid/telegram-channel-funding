#!/usr/bin/env python3
"""Builds preview/index.html, the one-file web mirror of the SwiftUI screens (same numbers as the Swift code).

Usage (from the repository root):  python3 preview/build.py [out_dir]      (default: preview/)
Needs Pillow (pip install pillow). Inputs, all inside the repository:
  design/source/icons/*.svg            original icons
  design/redrawn/*.svg                 icons redrawn for this project
  PepeChannel/Resources/Lottie/*.json  the stickers (Lottie JSON, unpacked from design/source/stickers/*.tgs)
  preview/inputs/                      avatar, emoji and post photo, cropped for the web page
All coordinates are iOS points on a 393x852 screen (iPhone 15/16 Pro)."""
import base64, re, sys, os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ICONS = os.path.join(ROOT, "design", "source", "icons")
REDRAWN = os.path.join(ROOT, "design", "redrawn")
LOTTIE = os.path.join(ROOT, "PepeChannel", "Resources", "Lottie")
INPUTS = os.path.join(HERE, "inputs")
OUT = sys.argv[1] if len(sys.argv) > 1 else HERE

def svg(name):
    return open(os.path.join(ICONS, name), encoding="utf-8").read().strip()

def lottie(name):
    return open(os.path.join(LOTTIE, name + ".json"), encoding="utf-8").read().strip()

def recolor(s, color):
    s = re.sub(r'fill="(#008BFF|black|#1A1A1A)"', f'fill="{color}"', s)
    return s

def sized(s, w, h):
    s = re.sub(r'<svg width="[^"]+" height="[^"]+"', f'<svg width="{w}" height="{h}"', s, count=1)
    return s

def bold(s, color, w=0.9):
    """Thicker magnifier: same-colour stroke around the fill, viewBox grown by 0.5 so nothing clips."""
    s = s.replace('width="22" height="22" viewBox="0 0 22 22"', 'width="23" height="23" viewBox="-0.5 -0.5 23 23"')
    return s.replace(f'fill="{color}"', f'fill="{color}" stroke="{color}" stroke-width="{w}" stroke-linejoin="round"')

def b64(path, mime):
    return f"data:{mime};base64," + base64.b64encode(open(path, "rb").read()).decode()

BLUE = "#3B86F7"
avatar = b64(os.path.join(INPUTS, "avatar.jpg"), "image/jpeg")
frog = b64(os.path.join(INPUTS, "frog.png"), "image/png")

icons = {
    "live": sized(recolor(svg("live-stream.svg"), "#fff"), 19.7, 20.7),
    "mute": sized(recolor(svg("mute.svg"), "#fff"), 17.9, 20.7),
    "search": sized(bold(recolor(svg("search.svg"), "#fff"), "#fff"), 21.6, 21.6),
    "more": sized(recolor(svg("more.svg"), "#fff"), 20.7, 5.6),
    "back": sized(recolor(svg("back.svg"), "#fff"), 22.4, 22.4),
    "story": sized(recolor(svg("add-story.svg"), "#fff"), 31, 31),
    "qr": sized(recolor(svg("qr.svg"), BLUE), 25.2, 25.2),
    "verified": sized(recolor(svg("verified.svg"), BLUE).replace('fill="white" fill-opacity="0.01"', 'fill="white"'), 24, 24),   # tick painted white (user)
    "shield": sized(recolor(svg("administrators.svg"), "#fff"), 28, 28),
    "people": sized(recolor(svg("subscribers.svg"), "#fff"), 25, 13.8),
    "slider": sized(recolor(svg("channel-settings.svg"), "#fff"), 26, 25),
}
MENU_ICON = 24.4   # every menu glyph sits on the same 28-pt grid, drawn at 24.4 pt (scale 0.87)
def menu_icon(name, color, viewbox=None):
    # the Funding Goal target is redrawn for this project (design/redrawn), every other icon is an original
    m = open(os.path.join(REDRAWN, name), encoding="utf-8").read().strip() if name == "menu-funding-goal.svg" else svg(name)
    m = re.sub(r'<metadata>.*?</metadata>\s*| xmlns:c2pa="[^"]+"', '', m, flags=re.S)   # file metadata is not needed inline
    m = re.sub(r'fill="#008BFF"', f'fill="{color}"', m)
    if viewbox:   # target_1.svg fills its whole 28 box; pad it so its circle matches the timer's
        m = re.sub(r'viewBox="[^"]+"', f'viewBox="{viewbox}"', m, count=1)
        m = re.sub(r'<g clip-path="[^"]+">', '<g>', m)
    return sized(m, MENU_ICON, MENU_ICON)

menu_items = [
    ("menu-send-gift.svg", "Send a Gift", None),
    ("menu-boost.svg", "Boost Channel", None),
    ("menu-funding-goal.svg", "Funding Goal", None),   # vector redraw of the original target-with-arrow icon
    ("menu-archived-stories.svg", "Archived Stories", None),
    ("menu-auto-delete.svg", "Enable Auto-Delete", None),
    ("menu-clear-messages.svg", "Clear Messages", None),
]
MENU_FIRST, MENU_PITCH = 37.3, 42.0
menu_html = "".join(
    f'<button class="mi" type="button" style="top:{MENU_FIRST + i * MENU_PITCH - 30:.1f}px">'
    f'{menu_icon(f, "#000", vb)}<span>{t}</span></button>'
    for i, (f, t, vb) in enumerate(menu_items))
last = MENU_FIRST + (len(menu_items) - 1) * MENU_PITCH
SEP_Y, LEAVE_BASE = last + 24.5, last + 24.5 + 37.5
MENU_H = LEAVE_BASE + 25
menu_html += (f'<div class="msep" style="top:{SEP_Y:.1f}px"></div>'
              f'<button class="mi red" type="button" style="top:{LEAVE_BASE - 30:.1f}px">{menu_icon("menu-leave.svg", "#EB4D3D")}<span>Leave Channel</span></button>')

# the shield svg has a star cut-out (evenodd-less); keep it as-is, the star stays transparent

# dark profile hero (from the user's dark-header screenshot, 3x): radial gradient centred on the avatar,
# plus a faint pattern of the user's Gem.svg where the screenshot has its pattern icons (mirrored around the avatar)
HERO_H = 470                     # new Telegram look (user's video, 3x): dark top, flat bottom, then a soft fade into the page under the first card
HERO_LIGHT = 395                 # where the fade is half-way: the status bar turns dark after this scrolls under it
HERO_C = (196.5, 131)            # avatar centre
_gem_path = re.search(r'<path d="([^"]+)"', svg("gem-pattern.svg")).group(1)
HERO_PATTERN = [  # dx, dy from the avatar centre, size, white opacity (fades with distance like the original)
    (0, -126.7, 17, .06), (54, -91, 17, .08), (0, -76.7, 20, .105), (114.7, -68, 17, .066),
    (59.3, -40, 17, .08), (158, -4, 17, .043), (97.3, -4.5, 18, .07), (66, 30, 17, .07),
    (115, 56, 17, .06), (0, 65.3, 17, .06), (82, 126.5, 16, .03), (0, 123.5, 16, .04),
]
def _hero_icons():
    out = []
    for dx, dy, sz, a in HERO_PATTERN:
        for sx in ((1, -1) if dx else (1,)):
            x, y = HERO_C[0] + sx * dx - sz / 2, HERO_C[1] + dy - sz / 2
            out.append(f'<use href="#gemP" transform="translate({x:.1f} {y:.1f}) scale({sz / 28:.4f})" fill-opacity="{a}"/>')
    return "".join(out)
hero_html = (f'<div class="hero"><svg width="393" height="{HERO_H}" viewBox="0 0 393 {HERO_H}" aria-hidden="true">'
             f'<defs><path id="gemP" d="{_gem_path}" fill-rule="evenodd"/></defs><g fill="#fff">{_hero_icons()}</g></svg></div>')

actions = [("live", "live stream"), ("mute", "mute"), ("search", "search"), ("more", "more")]
rows = [("shield", "Administrators", "1", "g"), ("people", "Subscribers", "10 238", "b"), ("slider", "Channel Settings", "", "o")]

act_html = "".join(
    f'<div class="act{' more' if k == 'more' else ''}" style="left:{28.5 + i * 84:.2f}px"><i>{icons[k]}</i><span>{t}</span></div>'
    for i, (k, t) in enumerate(actions))
row_html = "".join(
    f'<div class="row" style="top:{i * 52}px"><b class="tile {c}">{icons[k]}</b><span class="rt">{t}</span>'
    f'{f"<span class=cnt>{n}</span>" if n else ""}<span class="chev"></span>'
    f'{"<hr>" if i < 2 else ""}</div>'
    for i, (k, t, n, c) in enumerate(rows))

# emoji status after the name: the user's Pepe sticker (AnimatedSticker.tgs = gzipped Lottie JSON, "_003_PEPE_elka")
# three Pepe stickers after "Gifts" in the tabs (galaxy, ice, lemon-mint), in the order the user sent them
GIFT_STICKERS = ["GiftPepeGalaxy", "GiftPepeIce", "GiftPepeLemonMint"]
gift_jsons = "[" + ",".join(lottie(f) for f in GIFT_STICKERS) + "]"
status_json = lottie("PepeStatus")
diamond_json = lottie("DiamondProgress")   # 3D gem: goal progress bar and the Withdraw card
diamond2_json = lottie("DiamondField")     # the Gram icon (Goal Amount field and every Gram amount)

# Funding Goal sheet: rate taken from the "Sell Gift" screenshot (7 Grams ~ $5,23, you receive 98 %)
USD_PER_GRAM = 2.15            # user: 1 Gram ≈ $2.something; placeholder until the live rate exists
RECEIVE_SHARE = 0.98
hands_icon = re.sub(r'fill="black" fill-opacity="0.85"', 'fill="#fff"', svg("thank-you-note.svg"))
hands_icon = re.sub(r'<g clip-path="[^"]+">', '<g>', sized(hands_icon, 20, 23.75))
_star = svg("sparkle.svg")   # user's sparkle star
SPARKS = [  # comet dust: dy from the gem centre, size, delay (s) — 1.8 s loop
    (-9, 9, 0.0, "#fff"), (8, 8, 0.6, "#fff"), (-3, 7, 1.2, "#fff"),
    (-5, 7, 0.3, "#fff"), (4, 6, 0.9, "#fff"), (1, 8, 1.5, "#fff"),   # more dust inside the bar (user)
]

sparkles_html = "".join(
    f'<span class="spk" style="margin-left:-10px;margin-top:{dy}px;animation-delay:{d}s">'
    f'{sized(_star.replace(chr(34)+"black"+chr(34), chr(34)+c+chr(34)), sz, sz)}</span>'
    for dy, sz, d, c in SPARKS)
# Posts / Gifts / Media / Links tabs + post grid (measured from the user's screenshot, 3x)
eye_icon = sized(svg("views-eye.svg").replace('fill="#008BFF"', 'fill="#fff"').replace('fill="#F2F2F2"', 'fill="none"'), 12.4, 7.9)
TABS = ["Posts", "Gifts", "Media", "Links"]
POST_VIEWS = ["8,2K"]   # user: only the first photo post stays   # placeholder view counts (user: random); 3 posts, photos only, so no durations
tabs_html = ('<div class="tabs" id="tabs" role="tablist"><span class="tab-pill" id="tabPill"></span>'
             + "".join(f'<button class="tab" type="button" role="tab" aria-selected="{str(i == 0).lower()}">{t}'
                       + ('<span class="tab-gifts">' + "".join(f'<b id="tg{j}"></b>' for j in range(3)) + '</span>' if t == "Gifts" else "")
                       + '</button>' for i, t in enumerate(TABS))
             + '</div>')
POST_PHOTOS = [b64(os.path.join(INPUTS, "post1.jpg"), "image/jpeg")]  # user's photos; third tile stays grey
posts_html = ('<div class="posts">'
              + "".join(f'<div class="post">{f"<img src={chr(34)}{ph}{chr(34)} alt={chr(34)}Post photo{chr(34)}>" if ph else ""}<span class="views">{eye_icon}{v}</span></div>'
                        for v, ph in zip(POST_VIEWS, POST_PHOTOS))
              + '</div>')
# six glass bubbles (the channel's three Pepe gifts + three hero-only Pepes) (user's video of the new Telegram profile, studied frame
# by frame): soft wobbly glass blobs that orbit the avatar clockwise on a flat ellipse, like a carousel seen from the
# front: big while they pass in front (over the avatar's lower edge and the name), small at the back, where they go
# behind the avatar. The glass refracts what is behind it: towards the rim it shows the scene from just outside the
# bubble (a copy of the hero bent through an SVG displacement map). No highlight stripe (user). Inside: the sticker
# on one still frame and the user's sparkle stars twinkling.
BUB_D = 66                       # box at the very front (the wobbly outline stays inside it: ~52 pt across)
BUB_LENS = 1.6                   # lens box = 1.6 x the bubble, so the rim can look up to 0.45 R outside it
ORBIT = dict(cx=0, cy=8, a=138, b=52, period=18.0)   # orbit kept as it was; only the bubbles got bigger (user)   # around the avatar centre; screen-clockwise
HERO_BUBBLES = [  # sticker (0 galaxy, 1 ice, 2 lemon-mint, 3 pink, 4 mint, 5 invert), size factor, extra a, extra b
    (0, 1.0, 0, 0, 0), (3, 0.88, 10, -6, 0.13), (1, 0.96, -8, 5, 0.31), (4, 0.84, 16, 3, 0.47), (2, 0.92, -12, -5, 0.63), (5, 0.86, 6, 8, 0.81),
]   # + place on the orbit: uneven spacing and sizes, a loose crowd like the video, not a symmetric ring   # six, like the video: the channel's three gifts + the user's three extra Pepes (hero only)
HERO_EXTRA = ["HeroPepePink", "HeroPepeMint", "HeroPepeInvert"]   # hero-only Pepes
hero_extra_jsons = "[" + ",".join(lottie(f) for f in HERO_EXTRA) + "]"
import math, io
from PIL import Image as _Im
def _lens_map(n=128):
    im = _Im.new("RGB", (n, n)); px = im.load(); R = n / (2 * BUB_LENS)
    for y in range(n):
        for x in range(n):
            vx, vy = (x + .5 - n / 2) / R, (y + .5 - n / 2) / R
            r = math.hypot(vx, vy)
            if 0 < r < 1.2:
                s = 0.85 * r + 0.6 * r ** 4          # sample radius: slight zoom in the middle, the outside world at the rim
                d = min(s - r, 0.49) / r
                px[x, y] = (round(255 * (0.5 + d * vx)), round(255 * (0.5 + d * vy)), 128)
            else:
                px[x, y] = (128, 128, 128)
    buf = io.BytesIO(); im.save(buf, "PNG")
    return "data:image/png;base64," + base64.b64encode(buf.getvalue()).decode()
_LB = BUB_D * BUB_LENS
lens_filter = (f'<svg width="0" height="0" style="position:absolute" aria-hidden="true"><filter id="lens" x="0" y="0" width="1" height="1" '
               f'primitiveUnits="userSpaceOnUse" color-interpolation-filters="sRGB"><feImage href="{_lens_map()}" x="0" y="0" width="{_LB}" height="{_LB}" '
               f'preserveAspectRatio="none" result="m"/><feDisplacementMap in="SourceGraphic" in2="m" scale="{BUB_D / 2}" xChannelSelector="R" yChannelSelector="G"/></filter>'
               '<radialGradient id="bubG" cx=".5" cy=".5" r=".5"><stop offset="0" stop-color="#fff" stop-opacity=".1"/><stop offset=".5" stop-color="#fff" stop-opacity=".12"/>'
               '<stop offset=".75" stop-color="#fff" stop-opacity=".17"/><stop offset=".93" stop-color="#fff" stop-opacity=".3"/><stop offset="1" stop-color="#fff" stop-opacity=".42"/></radialGradient></svg>')
def _hero_float():
    out = []
    d = BUB_D
    for n, (k, f, da, db, ph) in enumerate(HERO_BUBBLES):
        stars = ""
        for j in range(7):
            ang = j * 2 * math.pi / 7 + n
            r = d * (0.27 + 0.08 * ((j * 3) % 4) / 3)
            sz = round(d * (0.07 + 0.035 * (j % 3)), 1)
            stars += (f'<span class="hstar" style="left:{d / 2 + r * math.cos(ang) - sz / 2:.1f}px;top:{d / 2 + r * math.sin(ang) - sz / 2:.1f}px;'
                      f'animation-delay:{(j * 0.34 + n * 0.5) % 2.4:.2f}s">'
                      f'{sized(_star.replace(chr(34) + "black" + chr(34), chr(34) + "#fff" + chr(34)), sz, sz)}</span>')
        st = d * 0.58
        m = (BUB_LENS - 1) / 2 * d
        out.append(f'<div class="bub" data-o="{n},{f},{da},{db},{ph}" style="animation-delay:-{n * 1.7:.1f}s">'
                   f'<div class="bub-lens" style="left:{-m:.1f}px;top:{-m:.1f}px;width:{_LB:.1f}px;height:{_LB:.1f}px"><div class="bub-scene"></div></div>'
                   f'<svg class="bub-rim" width="{d}" height="{d}" viewBox="0 0 {d} {d}" aria-hidden="true"><path fill="url(#bubG)" stroke="rgba(255,255,255,.42)" stroke-width="1.2"/></svg>'
                   f'<b class="hgift-s" data-k="{k}" style="left:{(d - st) / 2:.1f}px;top:{(d - st) / 2:.1f}px;width:{st:.1f}px;height:{st:.1f}px"></b>'
                   f'{stars}</div>')
    return lens_filter + "".join(out)
hero_float_html = _hero_float()
# Gram Balance page (user's two screenshots, 3x), opened by tapping the goal card. Gem picture and the "Use Grams..."
# text are left out (user); every amount is 0 for now; tab capsule kept at 329 x 40 pt, only the gaps between tabs shrink.
def gem_small(w, cls=""):   # the user's Gram icon: the Goal Amount field sticker (DiamondField), used for every Gram amount
    return f'<b class="gem gem3d {cls}" style="width:{w}px;height:{w}px"><i></i></b>'
BAL_TABS = ["All Transactions", "Incoming", "Outgoing"]
back_dark = '<svg width="11" height="19.5" viewBox="0 0 11 19.5" aria-hidden="true"><path d="M9.6 1.4 1.5 9.75l8.1 8.35" fill="none" stroke="#000" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"/></svg>'
bal_html = f'''
 <div class="bal" id="bal" role="dialog" aria-label="Gram Balance">
  <div class="bal-scroll" id="balScroll">
   <div class="bal-inner">
   <div class="bal-sec">Proceeds overview</div>
   <div class="bal-card bal-over">
    <div class="po" style="top:8px">{gem_small(17)}<b>0</b><span>~$0</span></div><div class="po-l" style="top:30px">Balance Available to Withdraw</div>
    <div class="po" style="top:68px">{gem_small(17)}<b>0</b><span>~$0</span></div><div class="po-l" style="top:90px">Total Raised All Time</div>
   </div>
   <div class="bal-card bal-wd">
    <div class="wd-amt"><b class="wd-gem" id="wdGem"></b><span class="wd-n">0</span></div>
    <div class="wd-usd">~$0</div>
    <button class="wd-btn" type="button">Withdraw</button>
   </div>
   <div class="bal-tabs" id="balTabs" role="tablist"><span class="bal-pill" id="balPill"></span>{''.join(f'<button class="btab" type="button" role="tab" aria-selected="{str(i == 0).lower()}">{t}</button>' for i, t in enumerate(BAL_TABS))}</div>
   <div class="bal-card bal-list"><div class="bal-empty">No transactions yet</div></div>
   </div>
  </div>
  <div class="bal-nav"><button class="bal-back" id="balBack" type="button" aria-label="Back">{back_dark}</button>
   <div class="bal-nt">Gram Balance</div><div class="bal-nb"><span>Balance</span><b>{gem_small(14)}0</b></div></div>
 </div>'''
check_icon = '<svg class="ck" width="13" height="10.5" viewBox="0 0 13 10.5" aria-hidden="true"><path d="M1.3 5.6l3.6 3.6L11.7 1.3" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/></svg>'
x_icon = '<svg width="16.3" height="16.3" viewBox="0 0 16 16"><path d="M1.5 1.5l13 13M14.5 1.5l-13 13" stroke="#000" stroke-width="1.9" stroke-linecap="round"/></svg>'
sheet_html = f"""
 <div class="sheet" id="sheet" role="dialog" aria-label="Funding Goal">
  <div class="sh-scroll">
   <div class="sh-head"><button class="glass sh-x" id="shx" type="button" aria-label="Close">{x_icon}</button><div class="sh-title">Funding Goal</div></div>
   <div class="fcard first"><textarea id="goal" rows="1" maxlength="120" placeholder="Your Goal" aria-label="Your goal"></textarea></div>
   <div class="sec-f">Describe your goal so subscribers know what their donations will be used for.</div>

   <div class="sec-h">Goal amount</div>
   <div class="fcard amt"><div id="dmd" class="dmd"></div><input id="amt" inputmode="decimal" autocomplete="off" placeholder="Enter Amount" aria-label="Goal amount in Grams"></div>
   <div class="sec-f row2"><span id="recv">You will receive <b>98%</b>.</span><span id="usd"></span></div>

   <div class="tcard"><span>Allow Comments</span><button class="tgl on" id="cmt" type="button" role="switch" aria-checked="true" aria-label="Allow Comments"><i></i></button></div>
   <div class="sec-f">Allow subscribers to leave a comment when they send a donation.</div>

   <div class="sec-h">Who can send money</div>
   <div class="ocard" id="donors" role="radiogroup" aria-label="Who can send money">
    <button class="opt on" type="button" role="radio" aria-checked="true" data-v="everybody">{check_icon}<span>Everybody</span></button>
    <button class="opt" type="button" role="radio" aria-checked="false" data-v="subscribers">{check_icon}<span>Subscribers</span></button>
   </div>

   <button class="ncard" id="thx" type="button"><b class="tile p">{hands_icon}</b><span class="rt">Thank You Note</span><span class="cnt">Off</span><span class="chev"></span></button>
   <div style="height:120px"></div>
  </div>
  <div class="sh-fade"></div>
  <button class="cta" id="cta" type="button" disabled>Create Goal</button>
 </div>"""

html = f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Pepe channel preview</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Nunito:wght@500;700&display=swap">
<meta name="claude:search" content="Live preview of an iOS Telegram-style channel info screen for a channel called Pepe. Shows a phone frame with the avatar, verified badge, subscriber count, quick actions, share link, description and admin rows, a more menu, a Funding Goal bottom sheet that converts Grams to dollars, and a goal card with a comet-style progress bar. A pixel mirror of a SwiftUI screen, like an iPhone mock-up.">
<style>
/* VOICE: a shipped iOS screen, nothing added around it
   IDEA: the phone itself, 393x852 pt, mirrored 1:1 from ChannelInfoView.swift
   PICTURE: the screen, scaled to fit the viewer
   COLOUR and TYPE: iOS grouped background, Telegram blue #3B86F7, SF Pro (Inter fallback)
   LAYOUT: one centered device; everything absolutely placed in points */
:root,:root[data-theme]{{color-scheme:light}}
*{{box-sizing:border-box;margin:0;padding:0}}
html,body{{height:100%}}
body{{background:#d9d9de;display:grid;place-items:center;overflow:hidden;
 font-family:-apple-system,BlinkMacSystemFont,"SF Pro Text","SF Pro Display","Inter",system-ui,sans-serif;
 -webkit-font-smoothing:antialiased}}
#stage{{width:393px;height:852px;transform-origin:center;flex:none}}
.phone{{position:relative;width:393px;height:852px;overflow:hidden;border-radius:55px;
 background:linear-gradient(#FBFBFC 0,#FBFBFC 78px,#EFEFF3 124px);box-shadow:0 0 0 10px #111,0 30px 60px rgba(0,0,0,.25)}}
.phone{{background:#000;color:#000}}
.screen{{position:absolute;inset:0;background:linear-gradient(#FBFBFC 0,#FBFBFC 78px,#EFEFF3 124px);transform-origin:50% 0;
 transition:transform .42s cubic-bezier(.32,.72,0,1),border-radius .42s,filter .42s}}
.time,.island,.sbar,.home{{z-index:5}} .time,.sbar{{color:#fff;transition:color .3s}}
.lightbar .time,.lightbar .sbar{{color:#000}}   /* status bar turns dark once the dark hero scrolls away */
.goal .time,.goal .sbar{{color:#fff}}
.goal .screen{{transform:translateY(54px) scale(.873);border-radius:38px;overflow:hidden;filter:brightness(.72)}}
/* Funding Goal sheet: iOS 26 large-detent sheet, measured from the "Boosts via Gifts" screenshot */
.sheet{{position:absolute;left:0;right:0;top:64px;bottom:0;z-index:4;background:#EFEFF4;color:#000;border-radius:40px 40px 0 0;overflow:hidden;
 transform:translateY(100%);transition:transform .42s cubic-bezier(.32,.72,0,1)}}
.goal .sheet{{transform:none}}
.sh-scroll{{position:absolute;inset:0;overflow-y:auto;scrollbar-width:none}}
.sh-scroll::-webkit-scrollbar{{display:none}}
.sh-head{{position:relative;height:61px}}
.sheet .sh-x{{z-index:2;left:15.3px;top:16px;width:44px;cursor:pointer;border:0}}
/* the sheet keeps the light glass X (only the profile header buttons went dark) */
.sheet .sh-x{{background:rgba(255,255,255,.92);box-shadow:0 0 0 .33px rgba(0,0,0,.12),0 2px 8px rgba(0,0,0,.04)}}
.sh-title{{pointer-events:none;position:absolute;left:0;right:0;top:31.4px;text-align:center;font-size:17px;font-weight:600;line-height:1;letter-spacing:-.4px}}
.sec-h{{margin:25px 32px 7px;font-size:13px;line-height:16px;color:#6D6D72;text-transform:uppercase;letter-spacing:-.05px}}
.fcard,.tcard{{margin:0 16px;background:#fff;border-radius:26px;min-height:52px;position:relative}}
.fcard textarea,.fcard input{{display:block;width:100%;border:0;outline:0;background:none;resize:none;font:inherit;font-size:17px;line-height:22px;
 letter-spacing:-.4px;color:#000;padding:15px 17px;caret-color:{BLUE};overflow:hidden}}
.fcard ::placeholder{{color:#C4C4C7}}
.fcard.amt input{{padding-left:46px;height:52px}}
.fcard.first{{margin-top:20px}}
.dmd{{position:absolute;left:17px;top:16px;width:20px;height:20px;pointer-events:none}}
.sec-f{{margin:7px 32px 0;font-size:15px;line-height:18px;color:#6D6D72;letter-spacing:-.2px}}
.sec-f b{{font-weight:600}}
.sec-f.row2{{display:flex;justify-content:space-between;gap:12px}}
.tcard{{display:flex;align-items:center;justify-content:space-between;padding:0 15.3px 0 17px;margin-top:25px;font-size:17px;letter-spacing:-.4px}}
/* "Who can send donations": iOS checkmark list, measured from the user's "Who can see my phone number" screenshot */
.ocard{{margin:0 16px;background:#fff;border-radius:26px;overflow:hidden}}
.opt{{display:block;position:relative;width:100%;height:52px;border:0;background:none;font:inherit;font-size:17px;letter-spacing:-.4px;color:#000;text-align:left;padding:0 15px 0 62px;cursor:pointer}}
.opt+.opt::before{{content:"";position:absolute;left:62px;right:15px;top:0;height:.33px;background:#C8C7CB}}
.opt .ck{{position:absolute;left:23.5px;top:21px;color:{BLUE};opacity:0}} .opt.on .ck{{opacity:1}}
.ncard{{display:block;position:relative;width:auto;margin:25px 16px 0;height:52px;background:#fff;border:0;border-radius:26px;font:inherit;color:#000;text-align:left;cursor:pointer;width:calc(100% - 32px)}}
.tile.p{{background:linear-gradient(#7B78FF,#6564EB)}}
.tile.p svg{{margin-top:-1px}}
.tgl{{position:relative;width:62.7px;height:27.7px;border-radius:14px;border:0;background:#E9E9EB;cursor:pointer;transition:background .25s}}
.tgl i{{position:absolute;left:2px;top:2px;width:37px;height:23.7px;border-radius:12px;background:#fff;box-shadow:0 1px 3px rgba(0,0,0,.15),0 0 0 .5px rgba(0,0,0,.04);transition:left .25s}}
.tgl.on{{background:#65C466}} .tgl.on i{{left:23.7px}}
.sh-fade{{position:absolute;left:0;right:0;bottom:0;height:120px;background:linear-gradient(rgba(239,239,244,0),#EFEFF4 45%,#F7F7F9);pointer-events:none}}
.cta{{position:absolute;left:30px;right:30.3px;bottom:30.3px;height:52px;border:0;border-radius:26px;background:{BLUE};color:#fff;
 font:inherit;font-size:19px;font-weight:600;letter-spacing:-.3px;cursor:pointer;box-shadow:0 8px 24px rgba(59,134,247,.25)}}
.cta:disabled{{cursor:default;color:rgba(255,255,255,.6)}}
.cta:not(:disabled):active{{filter:brightness(.92)}}
@media (prefers-reduced-motion:reduce){{.screen,.sheet{{transition:none}}}}
body.bare{{background:#EFEFF3}} body.bare .phone{{border-radius:0;box-shadow:none}}
.abs{{position:absolute}}
.t{{position:absolute;white-space:nowrap;line-height:1}}
/* Gram Balance page: pushed in from the right like a navigation push */
.bal{{position:absolute;inset:0;z-index:4;background:#EFEFF3;transform:translateX(100%);transition:transform .42s cubic-bezier(.32,.72,0,1);visibility:hidden}}
.balopen .bal{{transform:none;visibility:visible}} .balopen .screen{{transform:translateX(-28%)}}
.bal .screen{{}} .balopen .time,.balopen .sbar{{color:#000}}
.bal-scroll{{position:absolute;inset:0;overflow-y:auto;scrollbar-width:none}} .bal-inner{{padding:124px 0 34px}}   /* wrapper: lets the tabs stay pinned for the whole list */ .bal-scroll::-webkit-scrollbar{{display:none}}
.bal-title{{margin:0;text-align:center;font-size:28px;line-height:34px;font-weight:700;letter-spacing:.35px;transition:opacity .2s}}
.bal-sec{{margin:6px 0 0 32px;font-size:13px;line-height:16px;color:#6D6D71;text-transform:uppercase;letter-spacing:-.08px}}
.bal-card{{position:relative;margin:7px 16px 0;background:#fff;border-radius:26px}}
.bal-over{{height:118px}}
.po{{position:absolute;left:16.7px;display:flex;align-items:center;height:22px;white-space:nowrap}}
.po .gem{{margin-right:7px}} .po b{{font-size:18px;font-weight:600;letter-spacing:-.2px}} .po span{{font-size:13px;color:#8E8E92;margin-left:5px;margin-top:3px}}
.po-l{{position:absolute;left:16.3px;font-size:13px;line-height:17px;color:#8E8E92;letter-spacing:-.1px}}
.bal-wd{{margin-top:31px;height:172px}}
.wd-amt{{position:absolute;left:0;right:0;top:20px;display:flex;justify-content:center;align-items:center;gap:10px;height:46px}}
.wd-gem{{display:block;width:60px;height:60px;margin:-7px -4px -7px -7px}}   /* user: the 3D gem sticker stays here only */
.wd-n{{font-size:52px;font-weight:600;line-height:46px;letter-spacing:-.5px}}
.wd-usd{{position:absolute;left:0;right:0;top:70px;text-align:center;font-size:18px;color:#8E8E92;line-height:22px}}
.wd-btn{{position:absolute;left:16px;right:16px;top:106px;height:50px;border:0;border-radius:25px;background:{BLUE};color:#fff;font:inherit;
 font-size:17px;font-weight:600;letter-spacing:-.4px;cursor:pointer;box-shadow:0 6px 16px rgba(59,134,247,.2)}}
.wd-btn:active{{filter:brightness(.92)}}
.bal-tabs{{position:sticky;top:124px;z-index:2;margin:33px 32px 0;height:40px;box-sizing:border-box;border-radius:20px;padding:3px;display:flex;
 background:rgba(250,250,254,.85);-webkit-backdrop-filter:blur(12px);backdrop-filter:blur(12px);box-shadow:inset 0 0 0 1px #DCDCE0,0 4px 14px rgba(0,0,0,.04)}}
.btab{{position:relative;z-index:1;flex:auto;padding:0;border:0;background:none;font:inherit;font-size:15px;font-weight:500;letter-spacing:-.2px;color:#000;cursor:pointer;white-space:nowrap}}
.bal-pill{{position:absolute;top:3px;bottom:3px;border-radius:17px;background:#E5E5EA;transition:left .3s cubic-bezier(.32,.72,0,1),width .3s cubic-bezier(.32,.72,0,1)}}
.bal-list{{margin-top:16px;min-height:120px;display:grid;place-items:center}}
.bal-empty{{font-size:15px;color:#8E8E92}}
.gem3d{{display:block;flex:none;position:relative}} .gem3d i{{display:block;position:absolute;inset:0}}
.bal-list.has-tx{{display:block;place-items:normal;min-height:0;overflow:hidden}}
/* TransactionRow: avatar initial on a gradient, title, date, signed amount with a coloured gem (green in, red out) */
.tx{{position:relative;height:64px;display:flex;align-items:center}}
.tx-av{{flex:none;margin-left:11px;width:40px;height:40px;border-radius:50%;display:grid;place-items:center;color:#fff;font-family:ui-rounded,'SF Pro Rounded',system-ui,sans-serif;font-size:18px;font-weight:700}}
.tx-tx{{margin-left:11.7px;flex:1;min-width:0}}
.tx-t{{font-size:17px;font-weight:600;line-height:22px;letter-spacing:-.4px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}}
.tx-d{{font-size:15px;line-height:20px;color:#8E8E92;letter-spacing:-.2px}}
.tx-a{{flex:none;margin-right:18px;display:flex;align-items:center;gap:3px;font-size:17px;font-weight:500;letter-spacing:-.3px}}
.tx-a small{{font-size:14px}}
.tx.cm{{height:auto;align-items:flex-start;padding:11px 0}}
.tx.cm .tx-a{{position:absolute;top:11px;right:0;height:22px}}
.tx.cm .tx-tx{{margin-right:18px}} .tx.cm .tx-t{{margin-right:64px}}   /* the field may run under the amount, up to the row's right margin */
/* comment that came with the Grams: only the grey field from the user's screenshot (3x), text only (+ emoji) */
.tx-c{{width:fit-content;max-width:100%;box-sizing:border-box;margin:6px 0 2px;padding:7px 12px 7px 10px;background:#F6F6F6;border-radius:9px;font-size:16px;font-weight:400;line-height:20px;letter-spacing:-.3px;color:#000;white-space:pre-wrap;overflow-wrap:anywhere}}
.tx.in .tx-a{{color:#5BC63A}} .tx.out .tx-a{{color:#EB4F3F}}
.tx:not(:last-child)::after{{content:"";position:absolute;left:62px;right:0;bottom:0;height:.33px;background:#C8C7CB}}
.bal-nav{{position:absolute;left:0;right:0;top:0;height:120px;z-index:3;pointer-events:none;background:linear-gradient(#EFEFF3 0,#EFEFF3 104px,rgba(239,239,243,.85) 116px,rgba(239,239,243,0) 140px);height:140px}}
.bal-back{{position:absolute;left:16px;top:64px;width:44px;height:44px;border:0;border-radius:22px;pointer-events:auto;cursor:pointer;display:grid;place-items:center;
 background:rgba(255,255,255,.85);box-shadow:0 0 0 .5px rgba(0,0,0,.08),0 2px 8px rgba(0,0,0,.06)}}
.bal-back svg{{margin-left:-2px}}
.bal-nb{{opacity:0;transition:opacity .2s}}   /* the balance shows up on the right as soon as the page scrolls */
.bal-nt{{position:absolute;left:0;right:0;top:74px;text-align:center;font-size:17px;font-weight:600;letter-spacing:-.4px;line-height:20px}}
.bal-nb{{position:absolute;right:18px;top:67px;text-align:right;line-height:16px}}
.bal-nb span{{display:block;font-size:14px;line-height:17px}} .bal-nb b{{display:flex;align-items:center;justify-content:flex-end;gap:2px;font-size:14px;line-height:17px;font-weight:600}}
.balscrolled .bal-nb{{opacity:1}}
.gcard{{cursor:pointer}}
/* status bar */
.time{{left:0;width:111px;text-align:center;top:21.6px;font-size:17px;font-weight:600;letter-spacing:-.4px}}
.island{{left:133.5px;top:11px;width:126px;height:37px;border-radius:20px;background:#000}}
/* header glass buttons */
/* dark hero */
.hero{{position:absolute;left:0;top:0;width:393px;height:{HERO_H}px;
 background:linear-gradient(180deg,#2C2B2D 0,#292929 45px,#252525 95px,#212121 145px,#1E1E1E 195px,#1A1A1A 245px,#171717 290px,#171717 340px,
 #1C1C1C 349px,#232323 357px,#2F2F2F 366px,#3F3E40 374px,#555456 382px,#727173 391px,#8F8E92 399px,#ABAAAE 408px,#C2C1C5 416px,
 #D4D3D7 424px,#E0DFE3 432px,#E7E6EC 441px,#EAE9EF 449px,#EFEFF3 470px)}}
.hero svg{{display:block}}
.bub{{position:absolute;left:0;top:0;width:{BUB_D}px;height:{BUB_D}px;pointer-events:none;will-change:transform,clip-path;isolation:isolate}}   /* outline: JS blob path */
.bub-rim{{position:absolute;left:0;top:0;display:block}}

.bub-lens{{position:absolute;overflow:hidden;filter:url(#lens)}}
.bub-scene{{position:absolute;left:0;top:0;width:393px;height:{HERO_H}px;transform-origin:0 0}}
.bub-scene .hgift-s,.bub-scene .bub{{display:none}}
.bub-glass{{position:absolute;inset:0;border-radius:inherit;
 background:radial-gradient(circle at 50% 50%,rgba(255,255,255,.1) 0,rgba(255,255,255,.12) 50%,rgba(255,255,255,.17) 75%,rgba(255,255,255,.3) 93%,rgba(255,255,255,.42) 100%);
 box-shadow:inset 0 0 0 .6px rgba(255,255,255,.4)}}
.bub .hgift-s{{position:absolute;display:block}}
.hstar{{position:absolute;opacity:0;animation:twinkle 2.4s ease-in-out infinite}} .hstar svg{{display:block}}
@keyframes twinkle{{0%,100%{{opacity:0;transform:scale(.4)}}50%{{opacity:.85;transform:scale(1)}}}}
@media (prefers-reduced-motion:reduce){{.bub,.hstar{{animation:none}} .hstar{{opacity:.5}}}}
.glass{{z-index:30;position:absolute;top:64px;height:44px;border-radius:22px;background:rgba(255,255,255,.22);
 box-shadow:inset 0 1px .5px rgba(255,255,255,.22),inset 0 -1px .5px rgba(255,255,255,.08);-webkit-backdrop-filter:blur(8px);backdrop-filter:blur(8px);display:grid;place-items:center}}
.glass svg{{display:block}}
.edit{{font-size:17px;font-weight:500;color:#fff;letter-spacing:-.4px}}
.avatar{{z-index:2;left:141.5px;top:76px;width:110px;height:110px;border-radius:50%;overflow:hidden;background:#C7FA69}}
.avatar img{{width:100%;height:100%;object-fit:cover;transform:translateY(7px) scale(1.08);display:block}}
.name{{z-index:2;left:0;right:0;top:194.5px;display:flex;justify-content:center;align-items:center;gap:4px}}
.name span{{font-size:28px;font-weight:600;letter-spacing:.35px;color:#fff;line-height:34px}}
.name>svg{{margin-top:1px}}
.estatus{{display:block;width:28px;height:28px;flex:none}}   /* animated emoji status between the name and the badge */
.subs{{z-index:2;left:0;right:0;text-align:center;top:229.5px;font-size:17px;color:#B8B9BB;letter-spacing:-.4px}}
.act{{position:absolute;top:272px;width:84px;height:72px}}   /* round liquid-glass buttons, labels under them (user's video) */
.act::before{{content:"";position:absolute;left:15px;top:0;width:54px;height:54px;border-radius:50%;background:rgba(255,255,255,.22);
 box-shadow:inset 0 1.5px .5px rgba(255,255,255,.28),inset 0 -1.5px .5px rgba(255,255,255,.1);-webkit-backdrop-filter:blur(8px);backdrop-filter:blur(8px)}}
.act i{{position:absolute;left:0;right:0;top:27px;transform:translateY(-50%);display:flex;justify-content:center}}
.act span{{position:absolute;left:-6px;right:-6px;text-align:center;font-size:12px;color:#fff;line-height:1;top:62px;letter-spacing:-.1px}}
.card{{position:absolute;left:16px;width:361px;background:#fff;border-radius:26px;overflow:hidden;transform:translateY(var(--shift,0px));transition:transform .35s cubic-bezier(.32,.72,0,1)}}
.screen{{overflow-y:auto;scrollbar-width:none}} .screen::-webkit-scrollbar{{display:none}}
.spacer{{position:absolute;left:0;width:1px;height:1px;top:calc(966px + var(--shift,0px))}}   /* grid ends at 932 + 34 pt home-indicator room */
/* Posts / Gifts / Media / Links: liquid-glass segmented tabs, 24 pt under the last card.
   The capsule hugs the tabs and is centred; 21 pt on each side of a label (42 pt between labels), as in the user's Members/Media/Files example */
.tabs{{position:absolute;left:50%;width:max-content;max-width:361px;top:716px;height:40px;padding:3px;border-radius:20px;display:flex;justify-content:flex-start;overflow-x:auto;scrollbar-width:none;
 background:linear-gradient(#fff,#F6F5FA 30%,#F6F5FA 70%,#fff);box-shadow:0 0 0 .5px rgba(0,0,0,.16),0 1px 4px rgba(0,0,0,.03);
 transform:translate(-50%,var(--shift,0px));transition:transform .35s cubic-bezier(.32,.72,0,1)}}
.tab{{position:relative;z-index:1;flex:none;height:34px;padding:0 21px;border:0;background:none;font:inherit;font-size:15px;font-weight:590;letter-spacing:-.25px;color:#000;cursor:pointer;border-radius:17px}}
.tab{{display:flex;align-items:center}}
.tab-gifts{{display:flex;margin-left:4px}} .tab-gifts b{{display:block;width:20px;height:20px}}   /* animated stickers after "Gifts" */
.tab-pill{{position:absolute;top:3px;left:3px;height:34px;border-radius:17px;background:#E4E3E8;transition:left .3s cubic-bezier(.32,.72,0,1),width .3s cubic-bezier(.32,.72,0,1)}}
/* post grid: edge to edge, 3 columns, 1 pt gaps, 16 pt under the tabs; placeholder tiles stay grey */
.posts{{position:absolute;left:0;width:393px;top:772px;display:grid;grid-template-columns:repeat(3,1fr);gap:1px;
 transform:translateY(var(--shift,0px));transition:transform .35s cubic-bezier(.32,.72,0,1)}}
.post{{position:relative;height:160px;background:#C7C7CC;overflow:hidden}}
.post img{{position:absolute;inset:0;width:100%;height:100%;object-fit:cover;display:block}}
.views{{position:absolute;left:7.3px;bottom:9px;display:flex;align-items:center;gap:4.6px;color:#fff;font-size:11px;font-weight:600;line-height:8px;
 text-shadow:0 0 4px rgba(0,0,0,.3)}}
.views svg{{display:block;filter:drop-shadow(0 0 2px rgba(0,0,0,.28))}}
/* funding goal card on the channel screen (designer's mock-up) */
.gcard{{position:absolute;left:16px;width:361px;top:374px;background:#fff;border-radius:26px;padding:17px 17px 17px}}
.gcard[hidden]{{display:none}}
.g-title{{font-size:17px;line-height:21px;letter-spacing:-.4px;color:#000;overflow-wrap:anywhere}}
.g-amt{{margin-top:5px;display:flex;align-items:baseline;gap:3px;white-space:nowrap;font-family:ui-rounded,"SF Pro Rounded","Nunito",-apple-system,system-ui,sans-serif}}
.g-raised{{font-size:26px;font-weight:700;color:{BLUE};letter-spacing:-.3px;
 /* glossy shine: a soft light band sweeps across the number now and then (0.9 s sweep, every 4.5 s) */
 background:linear-gradient(105deg,{BLUE} 0 42%,#CFE3FF 50%,{BLUE} 58% 100%);background-size:300% 100%;background-position:100% 0;
 -webkit-background-clip:text;background-clip:text;-webkit-text-fill-color:transparent;animation:gloss 4.5s ease-in-out 1s infinite}}
@keyframes gloss{{0%{{background-position:100% 0}}20%,100%{{background-position:0 0}}}}
@media (prefers-reduced-motion:reduce){{.g-raised{{animation:none;-webkit-text-fill-color:{BLUE}}}}}
.g-of{{font-size:20px;font-weight:500;color:#A9A9AE;letter-spacing:0;text-transform:uppercase}}
.g-bar{{position:relative;margin:12px 0 0;height:16px;border-radius:8px;background:#F2F2F4}}
/* fill = comet tail: pale where it started, main blue at the gem */
.g-bar i{{position:absolute;left:0;top:0;bottom:0;border-radius:8px;overflow:hidden;width:0;transition:width .7s cubic-bezier(.25,.8,.25,1);
 background:linear-gradient(90deg,#91C4F9,#63A9F8 50%,#4290F7)}}   /* colours picked from the designer's sample */
/* shimmer: continuous wave light (white) -> deeper blue -> light, 160 px, 40 px/s; light and dark balance so the sample colour stays true */
.g-bar i::after{{content:"";position:absolute;inset:0;
 background:linear-gradient(90deg,rgba(30,110,240,.16) 0,rgba(255,255,255,.24) 80px,rgba(30,110,240,.16) 160px);
 background-size:160px 100%;animation:waves 4s linear infinite}}
@keyframes waves{{to{{background-position:-160px 0}}}}
@media (prefers-reduced-motion:reduce){{.g-bar i::after{{animation:none}}}}

.g-gem{{position:absolute;z-index:0;top:50%;width:38px;height:38px;margin:-19px 0 0 -19px;left:0;transition:left .7s cubic-bezier(.25,.8,.25,1);pointer-events:none}}
.g-gem>div{{position:absolute;inset:0;z-index:1}}
/* money just came in and the bar fills (user): JS speeds up and enlarges the SAME stars and grows the gem,
   easing in and out in ~0.15 s, so nothing pops in or out. At rest nothing changes. */
.g-gem.js .spk{{animation:none}}
/* twinkling sparkles around the gem (user's Vector.svg star) */
.spk{{position:absolute;z-index:0;left:50%;top:50%;opacity:0;transform:translate(-50%,-50%) scale(.8);animation:dust 1.8s linear infinite}}
.spk svg{{display:block}}
/* constant speed, no ease: the sparkles drift back smoothly and never seem to stop */
@keyframes dust{{0%{{opacity:0;transform:translate(calc(-50% - 6px),-50%) scale(.8) rotate(0)}}15%{{opacity:.4}}75%{{opacity:.4}}100%{{opacity:0;transform:translate(calc(-50% - var(--run,64px)),-50%) scale(.6) rotate(90deg)}}}}
@media (prefers-reduced-motion:reduce){{.spk{{display:none}}}}
.g-send{{display:block;width:100%;margin-top:22px;height:52px;border:0;border-radius:26px;background:{BLUE};color:#fff;font:inherit;font-size:17px;font-weight:600;letter-spacing:-.4px;cursor:pointer}}
.g-send:active{{filter:brightness(.92)}}
#bar label{{display:none;align-items:center;gap:6px;padding:0 10px;border-radius:10px;background:#fff;color:#111;box-shadow:0 1px 3px rgba(0,0,0,.15)}}
#bar label.on{{display:flex}}
#bar input[type=range]{{width:110px;accent-color:{BLUE}}}
.lbl{{font-size:14px;color:#000;letter-spacing:-.15px}}
.val{{font-size:17px;letter-spacing:-.4px}}
.sep{{position:absolute;height:.33px;background:#C8C7CB;right:16px}}
.row{{position:absolute;left:0;right:0;height:52px}}
.tile{{position:absolute;left:16px;top:11px;width:30px;height:30px;border-radius:7.5px;display:grid;place-items:center}}
.tile.g{{background:linear-gradient(#89E78A,#66C567)}}
.tile.b{{background:linear-gradient(#5EA5F8,#3C83F7)}}
.tile.o{{background:linear-gradient(#F8C566,#F2A53B)}}
.rt{{position:absolute;left:61.7px;top:17.5px;font-size:17px;letter-spacing:-.4px;line-height:1;color:#000}}
.cnt{{position:absolute;right:36.7px;top:17.5px;font-size:17px;line-height:1;color:#8E8E92;letter-spacing:-.4px}}
.chev{{position:absolute;right:17.2px;top:21.6px;width:8.6px;height:8.6px;border:solid #BAB9BD;border-width:2px 2px 0 0;transform:rotate(45deg);border-radius:1px;margin-top:-1px}}
.row hr{{position:absolute;border:0;left:60px;right:16px;bottom:0;height:.33px;background:#C8C7CB}}
/* "more" menu: measured from the menu screenshot, top-right corner pinned under the button */
.act i,.act span{{transition:opacity .2s}}
.act.more{{cursor:pointer}}
.menu .act:not(.more) i,.menu .act:not(.more) span{{opacity:.35}}
.pop{{position:absolute;z-index:10;left:150.7px;top:348.7px;width:226.6px;height:{MENU_H:.1f}px;background:#fff;border-radius:32px;
 box-shadow:0 0 0 .33px rgba(0,0,0,.08),0 12px 48px rgba(0,0,0,.12),0 2px 10px rgba(0,0,0,.05);
 transform-origin:85% 0;transform:scale(.25);opacity:0;pointer-events:none;transition:transform .32s cubic-bezier(.3,1.35,.5,1),opacity .18s}}
.menu .pop{{transform:none;opacity:1;pointer-events:auto}}
.mi{{position:absolute;left:0;right:0;height:42px;border:0;background:none;font:inherit;color:#000;text-align:left;cursor:pointer}}
.mi svg{{position:absolute;left:23.8px;top:11.6px}}
.mi span{{position:absolute;left:61.3px;top:16.7px;font-size:17px;line-height:1;letter-spacing:-.4px;white-space:nowrap}}
.mi.red{{color:#EB4D3D}}
.msep{{position:absolute;left:18.3px;right:18.6px;height:.66px;background:#D8D8DA}}
@media (prefers-reduced-motion:reduce){{.pop{{transition:none}}}}
.home{{left:126.5px;top:839px;width:140px;height:5px;border-radius:3px;background:#000}}
#bar{{position:fixed;top:10px;left:12px;right:12px;z-index:100;font:13px/1 Inter,system-ui,sans-serif;display:flex;flex-wrap:wrap;justify-content:flex-end;gap:6px}}   /* above the phone, which is fitted below it */
#bar button{{font:inherit;padding:8px 12px;border-radius:10px;border:0;background:#fff;color:#111;cursor:pointer;box-shadow:0 1px 3px rgba(0,0,0,.15)}}
#bar button:focus-visible{{outline:2px solid {BLUE}}}
</style></head><body>
<div id="bar"><label id="rsl" for="rsv">Raised <input id="rsv" type="range" min="0" max="100" value="20"><span id="rsn">20</span></label><button id="rmg" type="button" hidden>Remove goal</button><button id="gl" type="button">Funding Goal</button><button id="txs" type="button">Sample transactions</button><button id="mnu" type="button">Open menu</button><button id="tgl" type="button">Without frame</button></div>
<div id="stage"><div class="phone">
 <div class="t time">9:41</div>
 <div class="abs island"></div>
 <svg class="abs sbar" style="left:0;top:0" width="393" height="54" viewBox="0 0 393 54" aria-hidden="true">
  <g fill="currentColor">
   <rect x="291" y="30.8" width="3.4" height="3.9" rx="1.1"/><rect x="296.3" y="27.9" width="3.4" height="6.8" rx="1.1"/>
   <rect x="301.6" y="25.5" width="3.4" height="9.2" rx="1.1"/><rect x="306.9" y="23.1" width="3.4" height="11.6" rx="1.1"/>
  </g>
  <g fill="none" stroke="currentColor" stroke-width="2.3" stroke-linecap="round">
   <path d="M318.6 28.2a10.6 10.6 0 0 1 15 0"/><path d="M321.5 31.1a6.5 6.5 0 0 1 9.2 0"/>
  </g>
  <path d="M324.3 33.6a2.6 2.6 0 0 1 3.6 0l-1.5 1.5a.4.4 0 0 1-.6 0Z" fill="currentColor" stroke="currentColor" stroke-width="1.6" stroke-linejoin="round"/>
  <rect x="342.8" y="23.1" width="23" height="11.6" rx="3.9" fill="none" stroke="currentColor" stroke-opacity=".38" stroke-width="1"/>
  <rect x="344.4" y="24.7" width="19.8" height="8.4" rx="2.5" fill="currentColor"/>
  <path d="M367.6 26.7v4.2a2.3 2.3 0 0 0 0-4.2Z" fill="currentColor" fill-opacity=".38"/>
 </svg>
 <div class="screen">
 {hero_html}
 <div class="glass" style="left:16px;width:44px"><span style="margin-left:-3px;margin-top:-1px">{icons['back']}</span></div>
 <div class="glass" style="left:266px;width:44px">{icons['story']}</div>
 <div class="glass edit" style="left:322px;width:56px">Edit</div>
 <div class="abs avatar"><img src="{avatar}" alt="Pepe avatar"></div>
 <div class="abs name"><span>Pepe</span><b class="estatus" id="eStatus"></b>{icons['verified']}</div>
 <div class="t subs">10 238 subscribers</div>
 {hero_float_html}
 {act_html}
 <div class="gcard" id="gcard" hidden>
  <div class="g-title" id="gTitle"></div>
  <div class="g-amt"><span class="g-raised" id="gRaised">0</span><span class="g-of" id="gOf">/ 0 GRAM</span></div>
  <div class="g-bar"><i id="gFill"></i><div class="g-gem" id="gGemW"><div id="gGem"></div>{sparkles_html}</div></div>
  <button class="g-send" id="gSend" type="button">Send Money</button>
 </div>
 <div class="spacer"></div>
 <div class="card" style="top:374px;height:138px">
  <div class="t lbl" style="left:17px;top:16.5px">share link</div>
  <div class="t val" style="left:17px;top:35.5px;color:{BLUE}">https://t.me/pepe</div>
  <div class="abs" style="left:322px;top:21.6px">{icons['qr']}</div>
  <div class="sep" style="left:16px;top:68.5px"></div>
  <div class="t lbl" style="left:16.7px;top:85.5px">description</div>
  <div class="t val" style="left:16.7px;top:101.2px;color:#000">The GOAT of frogs <img src="{frog}" alt="" style="width:23px;height:23px;vertical-align:-5px;margin-left:1px"></div>
 </div>
 <div class="card" style="top:536px;height:156px">{row_html}</div>
 {tabs_html}
 {posts_html}
 <div class="pop" id="pop" role="menu">{menu_html}</div>
 </div>{sheet_html}{bal_html}
 <div class="abs home"></div>
</div></div>
<script>{{
const st=document.getElementById('stage'),b=document.body,t=document.getElementById('tgl');
{{const sc=document.querySelector('.screen'),ph=document.querySelector('.phone');const lb=()=>ph.classList.toggle('lightbar',sc.scrollTop>{HERO_LIGHT}-54);sc.addEventListener('scroll',lb,{{passive:true}});lb();}}
// tabs: the grey pill slides under the tapped tab (content stays the post grid for now)
const tabs=[...document.querySelectorAll('.tab')],pill=document.getElementById('tabPill');
function pickTab(i){{tabs.forEach((x,j)=>x.setAttribute('aria-selected',j===i));pill.style.left=tabs[i].offsetLeft+'px';pill.style.width=tabs[i].offsetWidth+'px'}}
tabs.forEach((x,i)=>x.addEventListener('click',()=>pickTab(i)));pickTab(0);
const fit=()=>{{const pad=b.classList.contains('bare')?0:48,bh=document.getElementById('bar').offsetHeight+18;const s=Math.min((innerWidth-pad)/393,(innerHeight-pad-bh)/852);st.style.cssText='position:fixed;transform-origin:0 0;left:'+(innerWidth-393*s)/2+'px;top:'+(bh+(innerHeight-bh-852*s)/2)+'px;transform:scale('+s+')'}};   // phone sits under the control bar, never under its buttons
addEventListener('resize',fit);new ResizeObserver(fit).observe(document.getElementById('bar'));
t.addEventListener('click',()=>{{b.classList.toggle('bare');t.textContent=b.classList.contains('bare')?'With frame':'Without frame';fit()}});
const ph=document.querySelector('.phone'),mb=document.getElementById('mnu');
const setMenu=o=>{{ph.classList.toggle('menu',o);mb.textContent=o?'Close menu':'Open menu'}};
document.querySelector('.act.more').addEventListener('click',e=>{{e.stopPropagation();setMenu(!ph.classList.contains('menu'))}});
document.getElementById('pop').addEventListener('click',e=>{{e.stopPropagation();setMenu(false)}});
ph.addEventListener('click',()=>setMenu(false));
mb.addEventListener('click',()=>setMenu(!ph.classList.contains('menu')));
addEventListener('keydown',e=>{{if(e.key==='Escape')setMenu(false)}});
if(location.hash.includes('menu'))setMenu(true);
/* Funding Goal sheet */
const gb=document.getElementById('gl');
const setGoal=o=>{{ph.classList.toggle('goal',o);gb.textContent=o?'Close sheet':'Funding Goal';if(o)setMenu(false)}};
document.querySelectorAll('.mi').forEach(m=>{{if(m.textContent.trim()==='Funding Goal')m.addEventListener('click',()=>setTimeout(()=>setGoal(true),120))}});
gb.addEventListener('click',()=>setGoal(!ph.classList.contains('goal')));
document.getElementById('shx').addEventListener('click',()=>setGoal(false));
document.getElementById('sheet').addEventListener('click',e=>e.stopPropagation());
addEventListener('keydown',e=>{{if(e.key==='Escape')setGoal(false)}});
const USD={USD_PER_GRAM!r},SHARE={RECEIVE_SHARE!r};
const fmt=(v,d)=>v.toLocaleString('ru-RU',{{minimumFractionDigits:d,maximumFractionDigits:d}}).replace(/[\\u00a0\\u202f]/g,' ');
const amt=document.getElementById('amt'),recv=document.getElementById('recv'),usd=document.getElementById('usd'),goal=document.getElementById('goal'),cta=document.getElementById('cta');
const num=()=>{{const v=parseFloat(amt.value.replace(/\\s/g,'').replace(',','.'));return isFinite(v)&&v>0?v:0}};
const upd=()=>{{
 const v=num();
 if(v){{const g=v*SHARE;recv.innerHTML='You will receive <b>'+fmt(g,Number.isInteger(g)?0:2)+' Grams</b>.';usd.textContent='~$'+fmt(v*USD,2)}}
 else{{recv.innerHTML='You will receive <b>98%</b>.';usd.textContent=''}}
 cta.disabled=!(v&&goal.value.trim());
}};
amt.addEventListener('input',()=>{{amt.value=amt.value.replace(/[^0-9.,]/g,'').replace(/([.,].*)[.,]/,'$1');upd()}});
const grow=t=>{{t.style.height='auto';t.style.height=t.scrollHeight+'px'}};
[goal].forEach(t=>t.addEventListener('input',()=>{{grow(t);upd()}}));
const dn=[...document.querySelectorAll('#donors .opt')];dn.forEach(o=>o.addEventListener('click',()=>dn.forEach(x=>{{x.classList.toggle('on',x===o);x.setAttribute('aria-checked',x===o)}})));
const tg=document.getElementById('cmt');tg.addEventListener('click',()=>{{const on=tg.classList.toggle('on');tg.setAttribute('aria-checked',on)}});
/* saved goal → card on the channel screen */
const KEY='pepe.fundingGoal';
let saved=null;try{{saved=JSON.parse(localStorage.getItem(KEY)||'null')}}catch(e){{}}
const scr=document.querySelector('.screen'),gc=document.getElementById('gcard'),rs=document.getElementById('rsv'),rsl=document.getElementById('rsl'),rsn=document.getElementById('rsn'),rmg=document.getElementById('rmg');
const store=()=>{{try{{saved?localStorage.setItem(KEY,JSON.stringify(saved)):localStorage.removeItem(KEY)}}catch(e){{}}}};
const gnum=v=>fmt(v,Number.isInteger(v)?0:2);
let lastRaised=null,fillT=0,boostTarget=0;
// gem stars driven by one clock: each star keeps its own phase, the boost only changes speed, size and brightness
{{const gw=document.getElementById('gGemW'),gem=document.getElementById('gGem'),sp=[...gw.querySelectorAll('.spk')];
 if(!matchMedia('(prefers-reduced-motion: reduce)').matches){{gw.classList.add('js');
  const ph=sp.map(e=>(1-parseFloat(e.style.animationDelay||0)/1.8)%1);let b=0,last=0;
  const tick=ts=>{{const dt=last?Math.min(.05,(ts-last)/1000):0;last=ts;
   b+=(boostTarget-b)*Math.min(1,dt*14);                       // ~0.15 s ease in and out
   const period=1.8-1.2*b,run=parseFloat(gw.style.getPropertyValue('--run'))||64,peak=.4;   // opacity stays the same while boosted (user)
   sp.forEach((e,i)=>{{ph[i]=(ph[i]+dt/period)%1;const p=ph[i];
    const a=p<.15?p/.15*peak:(p<.75?peak:peak*(1-(p-.75)/.25));
    e.style.opacity=a.toFixed(3);
    e.style.transform='translate(calc(-50% - '+(6+(run-6)*p).toFixed(2)+'px),-50%) scale('+((.8-.2*p)*(1+.75*b)).toFixed(3)+') rotate('+(90*p).toFixed(1)+'deg)'}});
   gem.style.transform='scale('+(1+.2*b).toFixed(3)+')';
   requestAnimationFrame(tick)}};
  requestAnimationFrame(tick)}}}}
const renderGoal=()=>{{
 if(!saved){{gc.hidden=true;scr.style.setProperty('--shift','0px');rsl.classList.remove('on');rmg.hidden=true;return}}
 gc.hidden=false;rsl.classList.add('on');rmg.hidden=false;
 document.getElementById('gTitle').textContent=saved.title;
 document.getElementById('gRaised').textContent=gnum(saved.raised);
 document.getElementById('gOf').textContent='/ '+gnum(saved.amount)+' GRAM';
 const pct=Math.max(0,Math.min(1,saved.raised/saved.amount));
 const bw=gc.querySelector('.g-bar').clientWidth;
 const gx=Math.max(19,Math.min(bw-19,pct*bw-6));
 // the fill ends 4 px past the gem centre, so its rounded end stays hidden under the diamond (it tapers at the bottom)
 const fillW=pct?(pct>=1?bw:gx+4):0;
 document.getElementById('gFill').style.width=fillW+'px';
 const gw=document.getElementById('gGemW');gw.style.left=gx+'px';
 if(lastRaised!==null&&saved.raised>lastRaised){{boostTarget=1;clearTimeout(fillT);fillT=setTimeout(()=>boostTarget=0,600)}}   // boost while the bar moves forward
 lastRaised=saved.raised;
 gw.style.setProperty('--run',Math.max(0,Math.min(90,gx-12))+'px');   // sparkles never drift past the start of the bar
 rs.max=String(saved.amount);rs.step=saved.amount>200?'1':'0.5';rs.value=String(saved.raised);rsn.textContent=gnum(saved.raised);
 scr.style.setProperty('--shift',(gc.offsetHeight+24)+'px');   // card sits 32 pt under the buttons (16 below the dark hero), 24 pt above the next card
}};
rs.addEventListener('input',()=>{{if(!saved)return;saved.raised=+rs.value;store();renderGoal()}});
rmg.addEventListener('click',()=>{{saved=null;store();renderGoal()}});
document.getElementById('gSend').addEventListener('click',e=>{{e.stopPropagation();if(!saved)return;saved.raised=Math.min(saved.amount,saved.raised+5);store();renderGoal()}});
cta.addEventListener('click',()=>{{
 const v=num();if(!v||!goal.value.trim())return;
 saved={{title:goal.value.trim(),amount:v,raised:Math.min(20,v),comments:tg.classList.contains('on'),donors:document.querySelector('#donors .opt.on').dataset.v}};
 store();setGoal(false);scr.scrollTo({{top:0,behavior:'smooth'}});
 setTimeout(renderGoal,60);
 goal.value='';amt.value='';grow(goal);upd();
}});
renderGoal();
// TransactionRow, same parameters as the Swift component: title, date, amount (Grams), kind 'incoming' | 'outgoing'.
const AVATAR_GRADIENTS=[['#9DDE76','#56CD69'],['#FBC974','#FFA45B'],['#84ADFF','#6863FE'],['#DC9EF1','#D76EEE']];   // user's four samples (green, orange, blue, purple)
const avatarIndex=(name,seed)=>seed??[...name].reduce((a,c)=>a+c.codePointAt(0),0)%AVATAR_GRADIENTS.length;   // stable: same name, same colour
const fmtGrams=v=>{{const [i,f]=Math.abs(v).toFixed(2).replace(/0+$/,'').replace(/\\.$/,'').split('.');return [i.replace(/\\B(?=(\\d{{3}})+(?!\\d))/g,' '),f]}};
// Gram icons: the user's Goal Amount field sticker, playing like in the field (loaded once lottie is there)
const loadGems=root=>{{if(!window.lottie)return;root.querySelectorAll('.gem3d i:empty').forEach(el=>{{lottie.loadAnimation({{container:el,renderer:'svg',loop:true,autoplay:true,animationData:JSON.parse(JSON.stringify(dmdField))}})}})}};
function txRow(t){{const g=AVATAR_GRADIENTS[avatarIndex(t.title,t.colorSeed)],inc=t.kind==='incoming',[i,f]=fmtGrams(t.amount);
 const ini=(t.title.trim()[0]||'?').toUpperCase();
 return '<div class="tx '+(inc?'in':'out')+(t.comment?' cm':'')+'"><span class="tx-av" style="background:linear-gradient('+g[0]+','+g[1]+')">'+ini+'</span>'
  +'<div class="tx-tx"><div class="tx-t"></div>'+(t.comment?'<div class="tx-c"></div>':'')+'<div class="tx-d"></div></div>'
  +'<span class="tx-a">'+(inc?'+':'-')+i+(f?'<small>,'+f+'</small>':'')+'<b class="gem gem3d" style="width:16px;height:16px"><i></i></b></span></div>'}}
// Gram Balance page: tap the goal card to open it, back button closes it
{{const bal=document.getElementById('bal'),bs=document.getElementById('balScroll'),bt=[...document.querySelectorAll('.btab')],bp=document.getElementById('balPill');
 const pick=i=>{{bt.forEach((x,j)=>x.setAttribute('aria-selected',j===i));bp.style.left=bt[i].offsetLeft+'px';bp.style.width=bt[i].offsetWidth+'px'}};
 bt.forEach((x,i)=>x.addEventListener('click',()=>pick(i)));
 const setBal=o=>{{ph.classList.toggle('balopen',o);if(o){{setMenu(false);requestAnimationFrame(()=>pick(bt.findIndex(x=>x.getAttribute('aria-selected')==='true')))}}}};
 gc.addEventListener('click',()=>setBal(true));
 document.getElementById('balBack').addEventListener('click',()=>setBal(false));
 bs.addEventListener('scroll',()=>ph.classList.toggle('balscrolled',bs.scrollTop>4),{{passive:true}});
 // "Sample transactions" (control bar): bare components with placeholder text, one per avatar gradient, in and out
 const SAMPLE_COMMENTS={{0:'Love this channel, keep it up! 🐸',2:'Pepe is the best thing in my feed every morning. A little support for the next posts 💙'}};   // sample comments to show the grey field
 const SAMPLE_TX=[...Array(12).keys()].map(k=>({{title:'Title',date:'Date',amount:0,kind:k%2?'outgoing':'incoming',colorSeed:k%4,comment:SAMPLE_COMMENTS[k]}}));
 const list=document.querySelector('.bal-list'),txb=document.getElementById('txs');let txOn=false;
 const renderTx=()=>{{const tab=bt.findIndex(x=>x.getAttribute('aria-selected')==='true');
  const rows=txOn?SAMPLE_TX.filter(t=>tab===0||(tab===1?t.kind==='incoming':t.kind==='outgoing')):[];
  list.classList.toggle('has-tx',rows.length>0);
  if(!rows.length){{list.innerHTML='<div class="bal-empty">No transactions yet</div>';return}}
  list.innerHTML=rows.map(txRow).join('');
  list.querySelectorAll('.tx').forEach((el,j)=>{{el.querySelector('.tx-t').textContent=rows[j].title;el.querySelector('.tx-d').textContent=rows[j].date;const c=el.querySelector('.tx-c');if(c)c.textContent=rows[j].comment}});loadGems(list)}};
 bt.forEach(x=>x.addEventListener('click',renderTx));
 txb.addEventListener('click',()=>{{txOn=!txOn;txb.textContent=txOn?'Hide transactions':'Sample transactions';renderTx();if(txOn)setBal(true)}});
 if(location.hash.includes('balance'))setBal(true);
 if(location.hash.includes('tx'))txb.click();}}
upd();
if(location.hash.includes('goal'))setGoal(true);
const dmdData={diamond_json};
const dmdField={diamond2_json};
const statusData={status_json};
const giftData={gift_jsons};
const heroGiftData=[...giftData,...{hero_extra_jsons}];   // hero bubbles: three channel gifts + three extra Pepes
window.startDiamond=()=>{{if(!window.lottie)return;for(const [id,data] of [['dmd',dmdField],['wdGem',dmdData],['gGem',dmdData],['eStatus',statusData],...giftData.map((g,j)=>['tg'+j,g])])lottie.loadAnimation({{container:document.getElementById(id),renderer:'svg',loop:true,autoplay:true,animationData:JSON.parse(JSON.stringify(data))}});
 // hero gifts: one still frame each, no playback
 loadGems(document);
 document.querySelectorAll('.hgift-s').forEach(el=>{{const a=lottie.loadAnimation({{container:el,renderer:'svg',loop:false,autoplay:false,animationData:JSON.parse(JSON.stringify(heroGiftData[+el.dataset.k]))}});a.addEventListener('DOMLoaded',()=>a.goToAndStop(GIFT_FRAME,true))}})}};
const GIFT_FRAME=90;
{{const O={{cx:{HERO_C[0]+ORBIT['cx']},cy:{HERO_C[1]+ORBIT['cy']},a:{ORBIT['a']},b:{ORBIT['b']},T:{ORBIT['period']}}},D={BUB_D},M={(BUB_LENS-1)/2*BUB_D};
 const src=['.hero','.avatar','.name','.subs'].map(q=>document.querySelector(q));
 const bs=[...document.querySelectorAll('.bub')].map(el=>{{const [n,f,da,db,ph]=el.dataset.o.split(',').map(Number);const sc=el.querySelector('.bub-scene');
  for(const s of src){{const c=s.cloneNode(true);c.removeAttribute('id');c.querySelectorAll('[id]').forEach(x=>x.removeAttribute('id'));c.querySelectorAll('defs').forEach(x=>x.remove());sc.appendChild(c)}}
  return {{el,sc,n,f,da,db,ph,rim:el.querySelector('.bub-rim path')}}}});
 // wobbly outline like the video: an egg-shaped, slowly turning soft blob (same formula as BlobShape in Swift)
 const blob=(t,n)=>{{const R=D/2,a2=.075+.025*Math.sin(t/2.3+n),a3=.035+.015*Math.sin(t/1.7+n*2),p2=t*2*Math.PI/7+n,p3=-t*2*Math.PI/5.3+n*2,k=R/(1+a2+a3)-.7;let d='';
  for(let j=0;j<=40;j++){{const a=j/40*2*Math.PI,r=k*(1+a2*Math.cos(2*(a-p2))+a3*Math.cos(3*(a-p3)));d+=(j?'L':'M')+(R+r*Math.cos(a)).toFixed(2)+' '+(R+r*Math.sin(a)).toFixed(2)}}return d+'Z'}};
 const place=t=>{{for(const q of bs){{const th=2*Math.PI*(t/O.T+q.ph)+Math.PI/2,z=Math.sin(th);   // z = 1 in front (bottom), -1 at the back (top)
  const X=O.cx+(O.a+q.da)*Math.cos(th),Y=O.cy+(O.b+q.db)*z+3*Math.sin(2*Math.PI*t/4.3+q.n*2);
  const k=q.f*(0.62+0.38*(z+1)/2);   // big in front, still well visible at the back
  const w=0.035*Math.sin(2*Math.PI*t/2.9+q.n*1.9);   // soft-body squash, like the video
  q.el.style.transform='translate('+(X-D/2).toFixed(2)+'px,'+(Y-D/2).toFixed(2)+'px) scale('+(k*(1+w)).toFixed(4)+','+(k*(1-w)).toFixed(4)+')';
  q.el.style.zIndex=z>-0.2?3+Math.round((z+1)*10):1;   // behind the avatar and the name while at the back
  const P=blob(t,q.n);q.el.style.clipPath="path('"+P+"')";q.rim.setAttribute('d',P);
  q.sc.style.transform='translate('+(M+D/2-X/k).toFixed(2)+'px,'+(M+D/2-Y/k).toFixed(2)+'px) scale('+(1/k).toFixed(4)+')'}}}};
 const T0=+((location.hash.match(/t=([0-9.]+)/)||[])[1]||0);
 if(matchMedia('(prefers-reduced-motion: reduce)').matches)place(2);else{{const f=t=>{{place(T0+t/1000);requestAnimationFrame(f)}};requestAnimationFrame(f)}}}}
if(location.hash.includes('bare')){{b.classList.add('bare');t.textContent='With frame'}}
fit();
}}</script>
<script src="https://cdnjs.cloudflare.com/ajax/libs/lottie-web/5.12.2/lottie_light.min.js" onload="startDiamond()"></script>
</body></html>
"""
os.makedirs(OUT, exist_ok=True)
open(os.path.join(OUT, "index.html"), "w", encoding="utf-8").write(html)
print("ok", len(html))
