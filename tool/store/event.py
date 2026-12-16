"""Draw the options for the January in-app event's two images.

python3 tool/store/event.py
Writes design/canvas/january-event/: per option (a, b, c) the event card
(1920x1080) and the event details page image (1080x1920), each also under
an imitation of Apple's title overlay, and contact.jpg with all of them, as JPEG
(which Apple takes too).
design/canvas/january-event.html shows them. No words in the images, so one
set serves every language; the overlays' English text is only an example.
Needs Google Chrome (headless).

Apple publishes no safe area for these images; it crops them and lays a
gradient with the badge, the event name and a description over their lower
part. So everything that matters stays in the upper middle: on the card
above y 720 and inside x 240..1680, on the details image above y 1180.
"""
import os, subprocess
from PIL import Image

S = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(os.path.dirname(S))
FIG = f'{S}/figures'
OUT = f'{APP}/design/canvas/january-event'
WORK = f'{APP}/build/store/work/event'
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
os.makedirs(OUT, exist_ok=True)
os.makedirs(WORK, exist_ok=True)

# The store creative's stage (creative.py) and the app's Slate+ parts.
BG = 'radial-gradient(70% 90% at 50% 38%,#3B4B63 0%,#1C2431 55%,#0D1117 100%)'
MAIN, SECONDARY, LINE, CARD = '#3F7D62', '#8FB3A0', '#DCE0E7', '#1F2733'
REST = 'rgba(255,255,255,.10)'
# The program's training days in a week, Monday first; 2 is today.
TRAINING, TODAY = (0, 2, 4, 6), 2


def ratio(f):
    w, h = Image.open(f'{FIG}/{f}.png').size
    return w / h


def box(x, y, w, h, style):
    return f'<div style="position:absolute;left:{x:.0f}px;top:{y:.0f}px;width:{w:.0f}px;height:{h:.0f}px;{style}"></div>'


def bars(x, y, w, h, n=3):
    """A card's lines of text as grey bars, the last one the muscle green."""
    out, lh = '', h / (n + 1.5)
    for i, f in enumerate([.62, .46, .54, .4][:n]):
        out += box(x, y + i * lh * 1.25, w * f, lh * .55, f'border-radius:{lh}px;background:{LINE}')
    return out + box(x, y + n * lh * 1.25, w * .3, lh * .55, f'border-radius:{lh}px;background:{MAIN}')


def day(x, y, w, h, i, inner=True):
    """A day of the week as the plan's day tile: white for training (with its
    exercises as bars), quiet for rest, today ringed."""
    r = min(w, h) * .2
    if i not in TRAINING:
        return box(x, y, w, h, f'border-radius:{r}px;background:{REST}') + (
            box(x + w * .35, y + h * .5, w * .3, 6, 'border-radius:3px;background:rgba(255,255,255,.22)') if inner else '')
    ring = (f'box-shadow:0 0 0 {w * .035:.0f}px {SECONDARY},0 0 {w * .5:.0f}px rgba(143,179,160,.55);'
            if i == TODAY else 'box-shadow:0 18px 40px rgba(0,0,0,.35);')
    return box(x, y, w, h, f'border-radius:{r}px;background:#fff;{ring}') + (
        bars(x + w * .18, y + h * .24, w * .7, h * .56) if inner else '')


def glow(x, y, w, h, a=.22):
    return box(x, y, w, h, f'background:radial-gradient(50% 50% at 50% 50%,rgba(170,190,215,{a}),rgba(170,190,215,0))')


def figure(f, cx, floor, h):
    w = ratio(f) * h
    return (f'<img src="file://{FIG}/{f}.png" style="position:absolute;left:{cx - w / 2:.0f}px;top:{floor - h:.0f}px;'
            f'height:{h:.0f}px;filter:drop-shadow(0 22px 26px rgba(0,0,0,.6))">')


def week_row(x, y, tile, gap, h=None, inner=True):
    return ''.join(day(x + i * (tile + gap), y, tile, h or tile, i, inner) for i in range(7))


def program_card(x, y, w):
    """The plan's dark header without its words: goal pills, the week, three
    figures."""
    h, p = w * .66, w * .06
    tile = (w - 2 * p - 6 * w * .022) / 7
    out = box(x, y, w, h, f'border-radius:{w * .045}px;background:linear-gradient(160deg,#2A3546,{CARD} 70%);'
              'box-shadow:0 40px 90px rgba(0,0,0,.55);outline:1px solid rgba(255,255,255,.10);outline-offset:-1px')
    out += box(x + p, y + p, w * .34, w * .028, 'border-radius:8px;background:rgba(255,255,255,.30)')
    out += box(x + p, y + p + w * .05, w * .62, w * .05, 'border-radius:10px;background:rgba(255,255,255,.92)')
    px = x + p
    for f in (.2, .13, .2, .15):
        out += box(px, y + p + w * .14, w * f, w * .055, f'border-radius:{w}px;background:rgba(255,255,255,.14)')
        px += w * f + w * .02
    out += week_row(x + p, y + p + w * .24, tile, w * .022, tile * 1.15, inner=False)
    sy = y + p + w * .24 + tile * 1.15 + w * .06
    for k in range(3):
        sx = x + p + k * (w - 2 * p) / 3
        out += box(sx, sy, w * .17, w * .045, 'border-radius:8px;background:rgba(255,255,255,.9)')
        out += box(sx, sy + w * .065, w * .12, w * .022, 'border-radius:6px;background:rgba(255,255,255,.3)')
    return out


def answers(x, y, w, rows=3):
    """Onboarding: ten questions answered (the progress bar full) and the
    last one's options, one picked."""
    seg = (w - 9 * 10) / 10
    out = ''.join(box(x + i * (seg + 10), y, seg, 12, f'border-radius:6px;background:{MAIN if i < 10 else REST}')
                  for i in range(10))
    rh = w * .2
    for k in range(rows):
        ry = y + 60 + k * (rh + w * .045)
        picked = k == 1
        out += box(x, ry, w, rh, f'border-radius:{rh * .28}px;background:#fff;'
                   + (f'box-shadow:0 0 0 5px {MAIN},0 18px 40px rgba(0,0,0,.35)' if picked else 'box-shadow:0 18px 40px rgba(0,0,0,.3)'))
        d = rh * .36
        out += box(x + rh * .32, ry + (rh - d) / 2, d, d,
                   f'border-radius:50%;' + (f'background:{MAIN}' if picked else f'border:4px solid {LINE};box-sizing:border-box'))
        out += box(x + rh * .32 + d + rh * .3, ry + rh * .34, w * (.5 if k != 2 else .38), rh * .14, f'border-radius:9px;background:{LINE}')
        out += box(x + rh * .32 + d + rh * .3, ry + rh * .58, w * .3, rh * .1, f'border-radius:9px;background:#EEF0F3')
    return out


C = (1920, 1080)
D = (1080, 1920)
SETS = [('lineup_back_squat', 1.0), ('lineup_overhead_press', 1.0), ('lineup_deadlift', 1.08),
        ('lineup_band_lateral_raise', .92)]


def option_a(size):
    w, h = size
    if size == C:  # the week in a row
        tile, gap = 186, 26
        x = (w - 7 * tile - 6 * gap) / 2
        return glow(x - 200, 560, 7 * tile + 6 * gap + 400, 260) + week_row(x, 230, tile, gap, 300)
    # the week as the plan's day list
    out, x, rw, rh, gap = '', 120, 840, 118, 22
    for i in range(7):
        y = 190 + i * (rh + gap)
        out += day(x, y, rh, rh, i, inner=False)
        if i in TRAINING:
            out += box(x + rh + 22, y, rw - rh - 22, rh, 'border-radius:26px;background:#fff;'
                       + (f'box-shadow:0 0 0 5px {SECONDARY},0 0 60px rgba(143,179,160,.5)' if i == TODAY else 'box-shadow:0 18px 40px rgba(0,0,0,.3)'))
            out += bars(x + rh + 60, y + 26, 560, 70, n=2)
        else:
            out += box(x + rh + 22, y, rw - rh - 22, rh, f'border-radius:26px;background:{REST}')
    return glow(0, 700, w, 700, .14) + out


def option_b(size):
    w, h = size
    if size == C:  # the answers turn into the program
        return glow(300, 560, 1320, 300) + answers(300, 210, 520) + program_card(900, 170, 720)
    return glow(0, 900, w, 500, .16) + answers(170, 170, 740) + program_card(110, 730, 860)


def option_c(size):
    w, h = size
    if size == C:  # a figure on each training day of the week
        tile, gap = 184, 24
        x = (w - 7 * tile - 6 * gap) / 2
        out = glow(x - 160, 560, 7 * tile + 6 * gap + 320, 200) + week_row(x, 600, tile, gap, 70, inner=False)
        for (f, k), i in zip(SETS, TRAINING):
            out += figure(f, x + i * (tile + gap) + tile / 2, 614, 420 * k)
        return out
    tile, gap = 112, 20
    x = (w - 7 * tile - 6 * gap) / 2
    out = week_row(x, 160, tile, gap, 130, inner=False)
    for row, pair in enumerate((SETS[:2], SETS[2:])):
        floor = 700 + row * 460
        for col, (f, k) in enumerate(pair):
            cx = 300 + col * 480
            out += glow(cx - 260, floor - 70, 520, 160, .2)
            out += box(cx - 190, floor - 10, 380, 54, 'border-radius:22px;background:#fff;box-shadow:0 18px 40px rgba(0,0,0,.35)')
            out += figure(f, cx, floor + 4, 400 * k)
    return out


def overlay(size):
    """Apple's title over the media, imitated: its gradient, a badge, the
    event's name and a description (example text)."""
    w, h = size
    if size == C:
        return (box(0, 0, w, h, 'background:linear-gradient(180deg,rgba(0,0,0,0) 48%,rgba(0,0,0,.78) 100%)')
                + '<div style="position:absolute;left:90px;bottom:80px;color:#fff;font-family:-apple-system,sans-serif">'
                  '<div style="font-size:30px;font-weight:600;letter-spacing:.06em;opacity:.75">SPECIAL EVENT</div>'
                  '<div style="font-size:76px;font-weight:700;margin-top:8px">A program that fits your week</div>'
                  '<div style="font-size:42px;opacity:.75;margin-top:10px">Ten questions, a plan for your days</div></div>')
    return (box(0, 0, w, h, 'background:linear-gradient(180deg,rgba(0,0,0,0) 52%,rgba(13,17,23,.92) 78%,#0D1117 100%)')
            + '<div style="position:absolute;left:70px;right:70px;bottom:150px;color:#fff;font-family:-apple-system,sans-serif">'
              '<div style="font-size:32px;font-weight:600;letter-spacing:.06em;opacity:.75">SPECIAL EVENT</div>'
              '<div style="font-size:84px;font-weight:700;line-height:1.05;margin-top:10px">A program that fits your week</div>'
              '<div style="font-size:42px;opacity:.75;margin-top:22px;line-height:1.3">Answer ten questions and get a '
              'program built around your goal, days and equipment.</div></div>')


def shoot(name, size, body):
    w, h = size
    html = f'{WORK}/{name}.html'
    png = f'{WORK}/{name}.png'
    jpg = f'{OUT}/{name}.jpg'
    open(html, 'w').write(f'<!DOCTYPE html><html><meta charset="utf-8"><style>html,body{{margin:0}}'
                          f'.c{{width:{w}px;height:{h}px;position:relative;overflow:hidden;background:{BG}}}</style>'
                          f'<div class="c">{body}</div></html>')
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                    f'--user-data-dir={WORK}/chrome', '--force-device-scale-factor=1', f'--window-size={w},{h}',
                    f'--screenshot={png}', f'file://{html}'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                   check=True)
    Image.open(png).convert('RGB').crop((0, 0, w, h)).save(jpg, quality=90)
    return jpg


sheet = Image.new('RGB', (3 * 1300, 2 * 760 + 1180), '#0D1117')
for col, (key, draw) in enumerate([('a', option_a), ('b', option_b), ('c', option_c)]):
    card = shoot(f'{key}_card', C, draw(C))
    detail = shoot(f'{key}_detail', D, draw(D))
    card_o = shoot(f'{key}_card_title', C, draw(C) + overlay(C))
    detail_o = shoot(f'{key}_detail_title', D, draw(D) + overlay(D))
    x = col * 1300 + 20
    sheet.paste(Image.open(card).resize((1260, 709)), (x, 20))
    sheet.paste(Image.open(card_o).resize((1260, 709)), (x, 760))
    sheet.paste(Image.open(detail).resize((600, 1067)), (x, 1500))
    sheet.paste(Image.open(detail_o).resize((600, 1067)), (x + 640, 1500))
    print(key)
sheet.save(f'{OUT}/contact.jpg', quality=88)
