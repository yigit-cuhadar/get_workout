"""Compose the iPhone Duo store screenshots (2853x2007, the unfolded inner
screen in landscape) of one language.

python3 tool/store/compose_duo.py <lang> [screen...]
Reads store/screenshots/captures_duo/<lang>/<capture>.png (2853x2007
captures of the open iPhone Duo) and captions.json; writes
store/screenshots/<lang>/duo/NN_<screen>.png. Needs Google Chrome
(headless). Procedure: workflow/store-screenshots.md › iPhone Duo.
"""
import json, os, subprocess, sys
from PIL import Image

S = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(os.path.dirname(S))
FONTS = os.path.normpath(f'{APP}/../../packages/forge_ui/fonts')
LANG = sys.argv[1]
ONLY = sys.argv[2:]
CAPS = os.environ.get('CAPS') or f'{APP}/store/screenshots/captures_duo/{LANG}'
WORK = f'{APP}/build/store/work_duo/{LANG}'
OUT = os.environ.get('OUT') or f'{APP}/store/screenshots/{LANG}/duo'
for d in (WORK, OUT):
    os.makedirs(d, exist_ok=True)

CAP = json.load(open(f'{S}/captions.json'))[LANG]

# screen: (capture, premium); captions are the iPhone set's of the same key.
SCREENS = {
    'today': ('today', True),
    'benchm': ('exercise_bench', False),
    'logger': ('logger', True),
    'plan': ('program', False),
    'strength': ('progress', True),
}
ORDER = ['today', 'benchm', 'logger', 'plan', 'strength']

W, H = 2853, 2007  # the open screen, landscape, at 3x
SIDE = 84 * 3  # the system's status column at the screen's right edge


def screen_image(cap):
    """The capture with its status column (and the debug banner in it)
    filled with the page's ground beside it; the frame draws the status."""
    im = Image.open(f'{CAPS}/{cap}.png').convert('RGB')
    assert im.size == (W, H), (cap, im.size)
    px = im.load()
    for y in range(H):
        c = px[W - SIDE - 1, y]
        for x in range(W - SIDE, W):
            px[x, y] = c
    path = f'{WORK}/{cap}.png'
    im.save(path)
    return path, px[W - SIDE - 1, 30]


def device(src, ground, x, y, w):
    """The unfolded phone: the screen in a thin bezel, the status pill at
    its top right as the system draws it."""
    sh = w * H / W
    bz = w * .018
    r = w * .045
    k = w / (W / 3)  # css px per screen point
    dark = sum(ground) < 300
    ink = '#fff' if dark else '#111'
    pill = '#000' if not dark else '#fff'
    status = (f'<div class="st" style="right:{14 * k}px;top:{12 * k}px;width:{44 * k}px;padding:{8 * k}px 0;'
              f'border-radius:{22 * k}px;color:{ink};background:{pill}1a;font-size:{14 * k}px">'
              f'<b>9:41</b><i style="width:{20 * k}px;height:{9 * k}px;border-radius:{2.5 * k}px;border:{1.2 * k}px solid {ink}"></i></div>')
    return (f'<div class="dv" style="left:{x}px;top:{y}px;width:{w + 2 * bz}px;height:{sh + 2 * bz}px;border-radius:{r + bz}px">'
            f'<div class="scr" style="left:{bz}px;top:{bz}px;width:{w}px;height:{sh}px;border-radius:{r}px">'
            f'<img src="file://{src}">{status}</div></div>')


def stage(scr):
    cap, prem = SCREENS[scr]
    head, sub = CAP[scr]
    pill = f'<span class="pill">{CAP["premium"]}</span>' if prem else ''
    src, ground = screen_image(cap)
    return (f'<div class="cap"><h3>{head}</h3><div class="sub">{sub}</div>{pill}</div>'
            + device(src, ground, 300, 128, 620))


CSS = f"""
@font-face{{font-family:Geist;font-weight:400;src:url(file://{FONTS}/Geist-Regular.ttf)}}
@font-face{{font-family:Geist;font-weight:600;src:url(file://{FONTS}/Geist-SemiBold.ttf)}}
@font-face{{font-family:Geist;font-weight:700;src:url(file://{FONTS}/Geist-Bold.ttf)}}
html,body{{margin:0;padding:0;background:#0D1117}}
.out{{width:{W}px;height:{H}px;overflow:hidden;position:relative}}
.ss{{width:951px;height:669px;position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(3);overflow:hidden;
  background:radial-gradient(90% 110% at 68% 60%,#3B4B63 0%,#1C2431 52%,#0D1117 100%);
  font-family:Geist,"Hiragino Sans","Apple SD Gothic Neo",-apple-system,sans-serif;-webkit-font-smoothing:antialiased}}
html[lang=ko] .cap{{word-break:keep-all}}
html[lang=ja] .cap{{word-break:auto-phrase}}
.cap{{position:absolute;left:36px;width:236px;top:50%;transform:translateY(-50%);z-index:3;color:#fff}}
.cap h3{{margin:0;font-size:31px;line-height:1.08;letter-spacing:-.02em;font-weight:700}}
.cap .sub{{margin-top:10px;font-size:15px;line-height:1.3;color:#AEB8C6}}
.pill{{display:inline-block;margin-top:12px;font-size:12px;font-weight:600;padding:3px 10px;border-radius:999px;border:1px solid #AEB8C6;color:#AEB8C6}}
.dv{{position:absolute;background:#0b0d10;z-index:1;box-shadow:0 30px 70px rgba(0,0,0,.45)}}
.dv .scr{{position:absolute;overflow:hidden;background:#fff}}
.dv .scr img{{position:absolute;left:0;top:0;width:100%;height:100%}}
.st{{position:absolute;display:flex;flex-direction:column;align-items:center;gap:4px;font-family:-apple-system,sans-serif;box-sizing:border-box}}
.st i{{display:block;box-sizing:border-box}}
"""
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
for i, scr in enumerate(ORDER):
    if ONLY and scr not in ONLY:
        continue
    page = f'{WORK}/{i + 1:02d}_{scr}.html'
    lang_attr = {'pt': 'pt-BR'}.get(LANG, LANG)
    open(page, 'w').write(f'<!DOCTYPE html><html lang="{lang_attr}"><meta charset="utf-8"><style>{CSS}</style>'
                          f'<div class="out"><div class="ss">{stage(scr)}</div></div></html>')
    out = f'{OUT}/{i + 1:02d}_{scr}.png'
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                    f'--user-data-dir={WORK}/chrome', '--force-device-scale-factor=1', f'--window-size={W},{H}', f'--screenshot={out}', f'file://{page}'],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
    im = Image.open(out)
    if im.size != (W, H) or im.mode != 'RGB':
        im.convert('RGB').crop((0, 0, W, H)).save(out)
    print(out, Image.open(out).size)
