"""Render the App Store creative assets, the same for every language.

python3 tool/store/creative.py
Writes store/creative/: header.png (product page header, 3840x1646),
search.png (search results, 3840x2560) and promo_monthly.png /
promo_yearly.png (the subscriptions' promotion images, 1024x1024). No text,
so one set serves all languages; the key art stays inside Apple's art safe
area. Needs Google Chrome (headless).
"""
import os, subprocess
from PIL import Image

S = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(os.path.dirname(S))
WORK = f'{APP}/build/store/work/creative'
OUT = f'{APP}/store/creative'
FIG = f'file://{S}/figures'
os.makedirs(WORK, exist_ok=True)
os.makedirs(OUT, exist_ok=True)

BG = 'radial-gradient(70% 120% at 55% 58%,#3B4B63 0%,#1C2431 55%,#0D1117 100%)'

# (name, width, height, safe area (x, y, w, h), art, ghosts). Art is placed in the
# safe area's coordinates: (figure, left, top, height) as fractions of the safe area.
ASSETS = [
    ('header', 3840, 1646, (1097, 493, 1646, 661),
     [('volume_front', .60, 0, 1.0), ('bench_elbows_full', .10, .16, .80)], True),
    ('search', 3840, 2560, (836, 765, 2168, 1030),
     [('volume_front', .64, 0, 1.0), ('bench_elbows_full', .07, .18, .78)], True),
    ('promo_monthly', 1024, 1024, (112, 72, 800, 880), [('volume_front', .275, 0, 1.0)], False),
    ('promo_yearly', 1024, 1024, (72, 112, 880, 800), [('bench_elbows_full', .03, .12, .74)], False),
]
# Faint, larger figures in the auxiliary area beyond the safe area, for wide displays.
GHOSTS = [('bench_elbows_full', -.62, -.05, 1.25), ('volume_front', 1.12, -.55, 2.1)]


def page(w, h, safe, art, ghosts):
    sx, sy, sw, sh = safe
    ghost = ''.join(
        f'<img class="x" src="{FIG}/{f}.png" style="left:{sx + l * sw:.0f}px;top:{sy + t * sh:.0f}px;height:{hh * sh:.0f}px">'
        for f, l, t, hh in (GHOSTS if ghosts else []))
    imgs = ''.join(
        f'<img src="{FIG}/{f}.png" style="left:{sx + l * sw:.0f}px;top:{sy + t * sh:.0f}px;height:{hh * sh:.0f}px">'
        for f, l, t, hh in art)
    glow = (f'left:{sx - sw * .1:.0f}px;top:{sy + sh * .72:.0f}px;width:{sw * 1.2:.0f}px;height:{sh * .42:.0f}px')
    return f'''<!DOCTYPE html><html><meta charset="utf-8"><style>
html,body{{margin:0;padding:0}}
.c{{width:{w}px;height:{h}px;position:relative;overflow:hidden;background:{BG}}}
.c img{{position:absolute;filter:drop-shadow(0 {h * .02:.0f}px {h * .025:.0f}px rgba(0,0,0,.6))}}
.c img.x{{opacity:.13;filter:blur({h * .004:.0f}px)}}
.g{{position:absolute;{glow};background:radial-gradient(50% 50% at 50% 50%,rgba(170,190,215,.20),rgba(170,190,215,0))}}
</style><div class="c">{ghost}<div class="g"></div>{imgs}</div></html>'''


CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
for name, w, h, safe, art, ghosts in ASSETS:
    html = f'{WORK}/{name}.html'
    png = f'{OUT}/{name}.png'
    open(html, 'w').write(page(w, h, safe, art, ghosts))
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                    f'--user-data-dir={WORK}/chrome', '--force-device-scale-factor=1', f'--window-size={w},{h}',
                    f'--screenshot={png}', f'file://{html}'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                   check=True)
    Image.open(png).convert('RGB').crop((0, 0, w, h)).save(png)
    print(png)
