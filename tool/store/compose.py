"""Compose the final 1320x2868 store screenshots of one language.

python3 tool/store/compose.py <lang> [screen...]
Reads store/screenshots/captures/<lang>/<capture>.png (1206x2622 simulator
captures), captions.json, crops.json and the two figures; writes
store/screenshots/<lang>/NN_<screen>.png. Needs Google Chrome (headless).
Procedure: workflow/store-screenshots.md.
"""
import json, os, subprocess, sys
from PIL import Image

S = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(os.path.dirname(S))
FONTS = os.path.normpath(f'{APP}/../../packages/forge_ui/fonts')
LANG = sys.argv[1]
ONLY = sys.argv[2:]  # optional screen keys
CAPS = os.environ.get('CAPS') or f'{APP}/store/screenshots/captures/{LANG}'
WORK = f'{APP}/build/store/work/{LANG}'
OUT = os.environ.get('OUT') or f'{APP}/store/screenshots/{LANG}'
for d in (WORK, OUT):
    os.makedirs(d, exist_ok=True)

FIG_BENCH = f'{S}/figures/bench_elbows_full.png'
FIG_BODY = f'{S}/figures/volume_front.png'
CAP = json.load(open(f'{S}/captions.json'))[LANG]
OVR = json.load(open(f'{S}/crops.json')).get(LANG, {}) if os.path.exists(f'{S}/crops.json') else {}

# screen: (capture, crop box in the 720-wide status-bar-free capture, premium)
SCREENS = {
    'benchm': ('exercise_bench', None, False),
    'strength': ('strength', [29, 315, 691, 758], True),
    'sets': ('volume', None, False),
    'logger': ('logger', [30, 1029, 690, 1254], True),
    'plan': ('plan', [29, 476, 691, 989], False),
    'today': ('today', [30, 624, 690, 1245], True),
    'body': ('body', [29, 214, 691, 341], False),
    'lock': ('lock', [35, 947, 686, 1214], False),
}
ORDER = ['benchm', 'strength', 'sets', 'logger', 'plan', 'today', 'body', 'lock']
DARK = {'plan', 'lock'}


def screen_image(cap, bare=False):
    """The capture without its status bar (the phone draws its own)."""
    im = Image.open(f'{CAPS}/{cap}.png').convert('RGB')
    top = im.getpixel((30, 185))
    im = im.crop((0, 175, 1206, 2622))
    if cap == 'exercise_bench':  # the app's own model would show behind the figure
        k = 1206 / 720
        im.paste(im.getpixel((round(20 * k), round(196 * k))),
                 (0, round(192 * k), 1206, round(756 * k)))
    if bare:  # the volume page without its own model: the figure stands there
        px = im.load()
        k = 1206 / 720
        x0, x1, y0, y1 = round(190 * k), round(530 * k), round(255 * k), round(815 * k)
        for y in range(y0, y1):
            a, b = px[x0, y], px[x1, y]
            for x in range(x0 + 1, x1):
                f = (x - x0) / (x1 - x0)
                px[x, y] = tuple(round(a[i] * (1 - f) + b[i] * f) for i in range(3))
        # the week label, which longer languages widen past the figure's head
        bg = px[round(150 * k), round(146 * k)]
        for y in range(round(128 * k), round(166 * k)):
            for x in range(round(150 * k), round(570 * k)):
                px[x, y] = bg
    path = f'{WORK}/{cap}{"_bare" if bare else ""}.png'
    im.save(path)
    return path, '#%02x%02x%02x' % top


def phone(src, top, dark, x, y, w):
    sh = w * 2622 / 1206
    bz, r = w * .03, w * .15
    sw, ssh = w - 2 * bz, sh - 2 * bz
    sbh = ssh * 175 / 2622
    ink = '#fff' if dark else '#111'
    icons = ('<svg width="%.2f" height="%.2f" viewBox="0 0 50 10" fill="currentColor"><rect x="0" y="6" width="3" height="4" rx="1"/><rect x="5" y="4" width="3" height="6" rx="1"/><rect x="10" y="2" width="3" height="8" rx="1"/><rect x="15" y="0" width="3" height="10" rx="1"/><path d="M22 3.5a8 8 0 0 1 11 0l-1.4 1.5a6 6 0 0 0-8.2 0zM24.6 6.3a4.3 4.3 0 0 1 5.8 0L27.5 9.5z"/><rect x="36" y="1" width="12" height="8" rx="2.2" fill="none" stroke="currentColor" stroke-width="1"/><rect x="37.6" y="2.6" width="8.8" height="4.8" rx="1.2"/><rect x="48.6" y="3.6" width="1.2" height="2.8" rx=".5"/></svg>' % (sw * .2, sw * .04))
    return (f'<div class="ph" style="left:{x}px;top:{y}px;width:{w}px;height:{sh}px;border-radius:{r}px;box-shadow:0 30px 60px rgba(0,0,0,.28)">'
            f'<div class="scr" style="left:{bz}px;top:{bz}px;width:{sw}px;height:{ssh}px;border-radius:{r - bz}px">'
            f'<div class="sb" style="height:{sbh}px;background:{top};color:{ink};font-size:{sw * .042}px;padding:0 {sw * .12}px 0 {sw * .13}px"><span>9:41</span>{icons}</div>'
            f'<div class="isl" style="width:{sw * .3}px;height:{sbh * .62}px;top:{sbh * .2}px"></div>'
            f'<img class="s" src="file://{src}" style="top:{sbh}px"></div></div>')


def crop(src, box, x, y, w):
    cx, cy, cx2, cy2 = box
    k = w / (cx2 - cx)
    h = (cy2 - cy) * k
    return (f'<div class="crop" style="left:{x}px;top:{y}px;width:{w}px;height:{h}px;background-image:url(file://{src});'
            f'background-size:{720 * k}px auto;background-position:{-cx * k}px {-cy * k}px;box-shadow:0 26px 60px rgba(0,0,0,.55);border-radius:18px"></div>')


def plan_card():
    """The plan page's first card, found below the dark header: its height
    changes with how each language wraps the header and the card's lines."""
    im = Image.open(f'{CAPS}/plan.png').convert('RGB').crop((0, 175, 1206, 2622))
    im = im.resize((720, round(im.height * 720 / 1206)))
    px = im.load()
    y = max(i for i in range(im.height * 2 // 3) if sum(px[12, i]) < 300) + 1
    while min(px[40, y]) < 252:
        y += 1
    top = y
    while min(px[40, y]) >= 252:
        y += 1
    return [29, top - 7, 691, y + 11]


def glow(top, h, a):
    return (f'<div style="position:absolute;z-index:4;left:-10px;top:{top}px;width:410px;height:{h}px;'
            f'background:radial-gradient(50% 50% at 50% 50%,rgba(170,190,215,{a}),rgba(170,190,215,0))"></div>')


def fig(src, style):
    return f'<img src="file://{src}" style="position:absolute;z-index:5;{style};filter:drop-shadow(0 22px 26px rgba(0,0,0,.6))">'


def stage(scr, i):
    cap, box, prem = SCREENS[scr]
    if scr == 'plan' and scr not in OVR:
        box = plan_card()
    box = OVR.get(scr, box)
    head, sub = CAP[scr]
    pill = f'<span class="pill">{CAP["premium"]}</span>' if prem else ''
    html = f'<div class="cap"><h3>{head}</h3><div class="sub">{sub}</div>{pill}</div>'
    if scr == 'benchm':
        src, top = screen_image(cap)
        html += phone(src, top, False, 62, 220, 266) + glow(590, 90, .28) + fig(FIG_BENCH, 'left:-6px;top:350px;width:402px')
    elif scr == 'sets':
        src, top = screen_image(cap, bare=True)
        html += phone(src, top, False, 62, 220, 266) + glow(610, 70, .25) + fig(FIG_BODY, 'left:94px;top:292px;height:365px')
    else:
        src, top = screen_image(cap)
        side = 1 if i % 2 == 0 else -1
        cw = 350 if scr == 'body' else 330
        cx = 40 if side > 0 else 20
        cy = {'lock': 560, 'body': 430, 'plan': 470}.get(scr, 500)
        html += phone(src, top, scr in DARK, 62, 220, 266) + crop(src, box, cx, cy, cw)
    return html


CSS = f"""
@font-face{{font-family:Geist;font-weight:400;src:url(file://{FONTS}/Geist-Regular.ttf)}}
@font-face{{font-family:Geist;font-weight:600;src:url(file://{FONTS}/Geist-SemiBold.ttf)}}
@font-face{{font-family:Geist;font-weight:700;src:url(file://{FONTS}/Geist-Bold.ttf)}}
html,body{{margin:0;padding:0;background:#0D1117}}
.out{{width:1320px;height:2868px;overflow:hidden;position:relative}}
.ss{{width:390px;height:847.4px;position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(3.384615);overflow:hidden;
  background:radial-gradient(130% 75% at 50% 70%,#3B4B63 0%,#1C2431 48%,#0D1117 100%);
  font-family:Geist,"Hiragino Sans","Apple SD Gothic Neo",-apple-system,sans-serif;-webkit-font-smoothing:antialiased}}
html[lang=ko] .cap{{word-break:keep-all}}
html[lang=ja] .cap{{word-break:auto-phrase}}
.cap{{position:absolute;left:28px;right:28px;top:40px;z-index:3;color:#fff}}
.cap h3{{margin:0;font-size:31px;line-height:1.08;letter-spacing:-.02em;font-weight:700}}
.cap .sub{{margin-top:8px;font-size:15px;line-height:1.3;color:#AEB8C6}}
.pill{{display:inline-block;margin-top:10px;font-size:12px;font-weight:600;padding:3px 10px;border-radius:999px;border:1px solid #AEB8C6;color:#AEB8C6}}
.ph{{position:absolute;background:#0b0d10;z-index:1}}
.ph .scr{{position:absolute;overflow:hidden;background:#fff}}
.ph .sb{{position:absolute;left:0;right:0;top:0;display:flex;align-items:center;justify-content:space-between;font-weight:600;box-sizing:border-box;font-family:-apple-system,sans-serif}}
.ph .isl{{position:absolute;left:50%;transform:translateX(-50%);background:#000;border-radius:999px}}
.ph img.s{{position:absolute;left:0;width:100%}}
.crop{{position:absolute;overflow:hidden;z-index:2;background-repeat:no-repeat}}
"""
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
for i, scr in enumerate(ORDER):
    if ONLY and scr not in ONLY:
        continue
    page = f'{WORK}/{i + 1:02d}_{scr}.html'
    lang_attr = {'pt': 'pt-BR'}.get(LANG, LANG)
    open(page, 'w').write(f'<!DOCTYPE html><html lang="{lang_attr}"><meta charset="utf-8"><style>{CSS}</style>'
                          f'<div class="out"><div class="ss">{stage(scr, i)}</div></div></html>')
    out = f'{OUT}/{i + 1:02d}_{scr}.png'
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                    f'--user-data-dir={WORK}/chrome', '--force-device-scale-factor=1', '--window-size=1320,2868', f'--screenshot={out}', f'file://{page}'],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    im = Image.open(out)
    if im.size != (1320, 2868) or im.mode != 'RGB':
        im.convert('RGB').crop((0, 0, 1320, 2868)).save(out)
    print(out, Image.open(out).size)
