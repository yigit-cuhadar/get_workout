"""Render the App Store creative assets, the same for every language.

python3 tool/store/creative.py
Writes store/creative/: header.png (product page header, 3840x1646),
search.png (search results, 3840x2560) and promo_monthly.png /
promo_yearly.png (the subscriptions' promotion images, 1024x1024). No text
and no alpha, so one set serves all languages. Needs Google Chrome
(headless). The figures come from tool/store/render_*_test.dart.

Header and search show a lineup of exercises standing on one floor: three
whole figures inside Apple's art safe area, the bench press mistake in the
middle and largest, and two more out in the auxiliary area. The gaps
around the safe area are wide, so a device that crops the asset to about
the safe area cuts between figures, never through one.
"""
import os, subprocess
from PIL import Image

S = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(os.path.dirname(S))
WORK = f'{APP}/build/store/work/creative'
OUT = f'{APP}/store/creative'
FIG = f'{S}/figures'
os.makedirs(WORK, exist_ok=True)
os.makedirs(OUT, exist_ok=True)

BG = 'radial-gradient(70% 120% at 55% 58%,#3B4B63 0%,#1C2431 55%,#0D1117 100%)'


def ratio(f):
    w, h = Image.open(f'{FIG}/{f}.png').size
    return w / h


def lineup(safe, inner, outer, gap, out_gap):
    """Figures as (name, left, top, height): [inner] packed side by side and
    centred in the safe area, standing on its bottom edge; [outer] (left,
    right) [out_gap] beyond its sides."""
    sx, sy, sw, sh = safe
    floor = sy + sh
    widths = [ratio(f) * h for f, h in inner]
    x = sx + (sw - sum(widths) - gap * (len(inner) - 1)) / 2
    assert x >= sx, 'the inner figures are wider than the safe area'
    art = []
    for (f, h), w in zip(inner, widths):
        art.append((f, x, floor - h, h))
        x += w + gap
    (lf, lh), (rf, rh) = outer
    art.append((lf, sx - out_gap - ratio(lf) * lh, floor - lh, lh))
    art.append((rf, sx + sw + out_gap, floor - rh, rh))
    return art


def place(safe, art):
    """Art given as (name, left, top, height) in fractions of the safe area."""
    sx, sy, sw, sh = safe
    return [(f, sx + l * sw, sy + t * sh, h * sh) for f, l, t, h in art]


HEADER = (1097, 493, 1646, 661)
SEARCH = (836, 765, 2168, 1030)
# (name, width, height, safe area (x, y, w, h), art as (figure, left, top, height) in pixels)
ASSETS = [
    ('header', 3840, 1646, HEADER, lineup(
        HEADER, [('lineup_back_squat', 500), ('bench_elbows_full', 560), ('lineup_deadlift', 620)],
        [('lineup_overhead_press', 560), ('lineup_band_lateral_raise', 540)], 30, 220)),
    ('search', 3840, 2560, SEARCH, lineup(
        SEARCH, [('lineup_back_squat', 700), ('bench_elbows_full', 760), ('lineup_deadlift', 820)],
        [('lineup_overhead_press', 640), ('lineup_band_lateral_raise', 560)], 30, 300)),
    ('promo_monthly', 1024, 1024, (112, 72, 800, 880),
     place((112, 72, 800, 880), [('volume_front', .275, 0, 1.0)])),
    ('promo_yearly', 1024, 1024, (72, 112, 880, 800),
     place((72, 112, 880, 800), [('bench_elbows_full', .03, .12, .74)])),
]


def page(w, h, safe, art):
    sx, sy, sw, sh = safe
    imgs = ''.join(
        f'<img src="file://{FIG}/{f}.png" style="left:{l:.0f}px;top:{t:.0f}px;height:{hh:.0f}px">'
        for f, l, t, hh in art)
    left = min([sx] + [l for _, l, _, _ in art]) - sw * .1
    right = max([sx + sw] + [l + ratio(f) * hh for f, l, _, hh in art]) + sw * .1
    glow = f'left:{left:.0f}px;top:{sy + sh * .72:.0f}px;width:{right - left:.0f}px;height:{sh * .42:.0f}px'
    return f'''<!DOCTYPE html><html><meta charset="utf-8"><style>
html,body{{margin:0;padding:0}}
.c{{width:{w}px;height:{h}px;position:relative;overflow:hidden;background:{BG}}}
.c img{{position:absolute;filter:drop-shadow(0 {h * .02:.0f}px {h * .025:.0f}px rgba(0,0,0,.6))}}
.g{{position:absolute;{glow};background:radial-gradient(50% 50% at 50% 50%,rgba(170,190,215,.20),rgba(170,190,215,0))}}
</style><div class="c"><div class="g"></div>{imgs}</div></html>'''


CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
for name, w, h, safe, art in ASSETS:
    for f, l, _, hh in art:
        assert 0 <= l and l + ratio(f) * hh <= w, f'{name}: {f} leaves the canvas'
    html = f'{WORK}/{name}.html'
    png = f'{OUT}/{name}.png'
    open(html, 'w').write(page(w, h, safe, art))
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                    f'--user-data-dir={WORK}/chrome', '--force-device-scale-factor=1', f'--window-size={w},{h}',
                    f'--screenshot={png}', f'file://{html}'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                   check=True)
    Image.open(png).convert('RGB').crop((0, 0, w, h)).save(png)
    print(png)
