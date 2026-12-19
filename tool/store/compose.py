"""Compose the final 1320x2868 store screenshots of one language.

python3 tool/store/compose.py <lang> [screen...]
python3 tool/store/compose.py --ribbon <capture.png>...  (fails on a DEBUG ribbon)
Reads store/screenshots/captures/<lang>/<capture>.png (1206x2622 simulator
captures), captions.json, crops.json and tool/store/figures; writes
store/screenshots/<lang>/NN_<screen>.png (CAPS and OUT override both
folders). A screen whose cards do not fit or reach into the caption is
written too, then named, and the run fails. Needs Google Chrome (headless) and macOS's fonts for the scripts
Geist lacks. Procedure: workflow/store-screenshots.md.

Every enlarged card is centred on its source and covers it. Its box is found
in the capture (text length moves it per language); crops.json overrides a
box per language and screen (`<screen>.<n>` for the nth of several cards),
in the 720-wide status-bar-free capture space.
"""
import html, json, os, re, subprocess, sys, unicodedata
from PIL import Image

S = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(os.path.dirname(S))
FONTS = os.path.normpath(f'{APP}/../../packages/forge_ui/fonts')
FIG = f'{S}/figures'
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'

CAP_W, CAP_H, CAP_SB = 1206, 2622, 175  # iPhone 17 capture and its status bar
SB_720 = CAP_SB * 720 / CAP_W  # the status bar's height in 720 space
PAGE = (241, 243, 246)  # the app's page ground behind cards
PHONE = (62, 220, 266)  # x, y, width on the 390-wide stage

ORDER = ['benchm', 'strength', 'sets', 'calendar', 'plan', 'today', 'body', 'lock']

# capture: the file in CAPS. card: where the enlarged card's source is, as
# ('find', anchor y) for a white card found around that row, ('plan',) for the
# plan page's dark header, ('month',) and ('week',) for the calendar's month
# and this week's list, ('activity',) for the lock screen's Live Activity, or
# a fixed box; width: the card's width on the
# stage; cards: several such cards, top to bottom; figs: (figure, left, top,
# height) on the stage, drawn over the phone; title: the row under which the
# first dark line is the title of the card the figure stands on, which the
# figure leaves whole in ar and he. No line of text is left cut:
# the one the bar under the page cuts (the tab bar, the plan's buttons) is
# cleared on every screen, and with under and over the one a card's bottom
# or top edge cuts or touches, looked for between these columns of the
# capture (720 space; the plan's leave out its rows' ticks, which the
# approved drawing cuts).
SCREENS = {
    'benchm': dict(capture='exercise_bench', blank=(192, 756), glow=(590, 90, .28),
                   figs=[('bench_elbows_full', -6, 350, 291)]),
    'strength': dict(capture='strength', card=('find', 536), width=330, premium=True),
    'sets': dict(capture='volume', bare=True, glow=(610, 70, .25), figs=[('volume_front', 94, 292, 365)],
                 title=830),
    'calendar': dict(capture='calendar',
                     cards=[dict(card=('month',), width=360), dict(card=('week',), width=320, under=(60, 660))]),
    'plan': dict(capture='plan', card=('plan',), width=370, dark=True, under=(110, 660),
                 style='outline:1px solid rgba(255,255,255,.16);outline-offset:-1px'),
    'today': dict(capture='today', card=('find', 950), width=350, premium=True, foot=True,
                  over=(60, 660)),
    'body': dict(capture='progress', card=('find', 408), width=330),
    'lock': dict(capture='lock', full=True, card=('activity',), width=350, radius=40),
}

# Headlines whose breaks the owner approved, in English, the language they
# were drawn in; every other headline and every subline is balanced, so no
# line is left with one word.
OWN_BREAKS = {'benchm', 'strength', 'sets'}
RTL = {'ar', 'he'}
HTML_LANG = {'pt': 'pt-BR', 'zh-Hant': 'zh-Hant-TW', 'zh-Hans': 'zh-Hans-CN'}
# The lock screen's date and time are formatted in the capture's locale
# (capture.sh's locale_of) where the language alone formats otherwise.
DATE_LANG = {'ar': 'ar-SA-u-nu-latn-ca-gregory'}
# The lock screen's date is Intl's without its comma ("Sat Jan 1"), as iOS
# writes it. In these iOS starts it with a capital ("Sam. 1 janv."), and in
# DATE_TEXT it follows another pattern than Intl's.
DATE_UPPER = {'es', 'fr', 'pt', 'it', 'pl', 'nl', 'uk', 'ru'}
DATE_TEXT = {'vi': 'Thứ 7, 1 thg 1', 'ca': 'ds 1 gen.'}
# No line of a caption ends in a word of one or two letters (an article, a
# preposition, a conjunction: it leads into the word after it) or inside a
# compound joined by a hyphen; KEEP holds what else stays on one line. Not in
# the languages that set no spaces between words or whose short words follow
# what they belong to, and not the words in TRAILS, which do so in theirs
# (Croatian's enclitics, the verb that ends a Dutch clause).
NO_LEAD = {'ja', 'ko', 'zh-Hans', 'zh-Hant', 'th', 'hi'}
TRAILS = {'hr': {'je', 'su', 'se', 'li', 'bi'}, 'nl': {'is'}}
KEEP = {'ca': ['per a'], 'es': ['cuerpo 3D'], 'fr': ['sur un', 'corps 3D'], 'pt': ['corpo 3D'], 'it': ['corpo 3D'],
        'nl': ['klaar is'], 'ro': ['corp 3D'], 'vi': ['cơ thể 3D']}
# Fonts for the scripts Geist lacks; Geist keeps the Latin parts (3D, 1RM, digits).
SCRIPT_FONT = {
    'ja': '"Hiragino Sans"', 'ko': '"Apple SD Gothic Neo"',
    'zh-Hans': '"PingFang SC"', 'zh-Hant': '"PingFang TC"',
    'ar': '"Geeza Pro"', 'he': '"Arial Hebrew"', 'th': '"Sukhumvit Set",Thonburi',
    'hi': '"Kohinoor Devanagari"',
}


def leads(lang, word):
    """Whether [word] leads into the word after it, so that no line ends in it."""
    return lang not in NO_LEAD and len(word) <= 2 and word.isalpha() and word.lower() not in TRAILS.get(lang, ())


def joined(lang, text):
    """[text] as HTML that breaks only where a caption may: a no-break space
    after each word that leads into the next and inside KEEP's phrases, a
    compound with a hyphen kept whole."""
    text = unicodedata.normalize('NFC', text)
    for phrase in KEEP.get(lang, ()):
        text = re.sub(rf'(?<!\w){re.escape(phrase)}(?!\w)', phrase.replace(' ', '\u00a0'), text)
    words = text.split(' ')
    out = ''
    for i, word in enumerate(words):
        part = html.escape(word, quote=False)
        if re.search(r'\w-\w', word):
            part = f'<span class=nb>{part}</span>'
        end = '' if i == len(words) - 1 else '\u00a0' if leads(lang, word.split('\u00a0')[-1]) else ' '
        out += part + end
    return out


def caption_html(lang, scr, caption):
    """A screen's headline and subline. A Thai headline breaks only between
    its phrases, where the caption has a space (a phrase too long for a line
    still breaks inside); a Japanese one hides the "・" a line would end
    with (SEPARATORS)."""
    own = scr in OWN_BREAKS and lang == 'en'
    head, sub = caption[scr]
    sub = joined(lang, sub)
    if own:
        head = html.escape(head, quote=False)
    elif lang == 'th':
        head = ' '.join(f'<span class="phrase">{html.escape(phrase, quote=False)}</span>' for phrase in head.split(' '))
    else:
        head = joined(lang, head)
    if lang == 'ja':
        head = head.replace('・', '<span class="sep">・</span>')
    return (f'<div class="{"cap" if own else "cap bal"}"{" dir=rtl" if lang in RTL else ""}>'
            f'<h3>{head}</h3><div class="sub">{sub}</div>')


# A headline that takes a third line where no line may end in a short word
# is set a step smaller until it takes two, down to FIT_MIN px of its 31.
FIT_MIN = 27
FIT = ('const fit=()=>document.querySelectorAll(".cap h3").forEach(h=>{let s=31;h.style.fontSize="";'
       'const lines=()=>Math.round(h.offsetHeight/parseFloat(getComputedStyle(h).lineHeight));'
       f'while(lines()>2&&s>{FIT_MIN}){{s-=.5;h.style.fontSize=s+"px"}}}});')
SEPARATORS = (f'<script>{FIT}const seps=()=>document.querySelectorAll(".sep").forEach(s=>{{const n=s.nextSibling;if(!n)return;'
              'const r=document.createRange();r.setStart(n,0);r.setEnd(n,1);'
              's.style.visibility=r.getBoundingClientRect().top>s.getBoundingClientRect().top+4?"hidden":""});'
              'fit();seps();document.fonts.ready.then(()=>{fit();seps()})</script>')


def font_stack(lang):
    if lang == 'el':  # Geist has a few Greek capitals but no lowercase
        return 'system-ui,sans-serif'
    return ','.join(['Geist', SCRIPT_FONT.get(lang, ''), 'system-ui', 'sans-serif']).replace(',,', ',')


def geometry(x, y, w):
    """The phone frame around a screen with the capture's own aspect."""
    bz = w * .03
    sw = w - 2 * bz
    ssh = sw * CAP_H / CAP_W
    return dict(x=x, y=y, w=w, bz=bz, sw=sw, ssh=ssh, sh=ssh + 2 * bz, sbh=sw * CAP_SB / CAP_W,
                r=w * .15, ks=sw / 720)


def ribbon(im):
    """Whether a capture shows Flutter's red DEBUG ribbon in its top right
    corner (a debug build without the capture mode's banner override)."""
    px, w = im.load(), im.width
    red = sum(1 for y in range(min(220, im.height)) for x in range(w - 220, w)
              if px[x, y][0] > 100 and px[x, y][0] - max(px[x, y][1:]) > 70)
    return red > 200


def load(caps, capture):
    im = Image.open(f'{caps}/{capture}.png').convert('RGB')
    if ribbon(im):
        raise SystemExit(f'{caps}/{capture}.png shows the DEBUG ribbon: capture it again')
    return im


def to720(im):
    """The capture without its status bar, 720 wide: the space of the boxes."""
    im = im.crop((0, CAP_SB, CAP_W, CAP_H))
    return im.resize((720, round(im.height * 720 / CAP_W)))


def tab_top(px, h):
    """First row of the tab bar: the page ground stops at the left margin."""
    y = h - 1
    while y > h // 2 and max(abs(a - b) for a, b in zip(px[10, y], PAGE)) > 6:
        y -= 1
    return y + 1


def find_card(im, anchor):
    """The white card around [anchor] (720 space): its box with a few rows of
    ground above and below, and the white to add below it when the tab bar
    hides its bottom, so its last line keeps the card's own top padding."""
    px, h = im.load(), im.height
    white = lambda y: min(px[40, y]) >= 245
    y = anchor
    while not white(y):
        y += 1
        if y > anchor + 200:
            raise SystemExit(f'no card near y {anchor}')
    top = y
    while top > 0 and white(top - 1):
        top -= 1
    bottom, tab = y, tab_top(px, h)
    while bottom < tab - 1 and white(bottom + 1):
        bottom += 1
    ink = lambda y: any(min(px[x, y]) < 235 for x in range(60, 660, 2))
    first = next(y for y in range(top, bottom) if ink(y))
    if bottom < tab - 3:
        return [28, top - 8, 692, bottom + 8], 0
    last = next(y for y in range(bottom, top, -1) if ink(y))
    return [28, top - 8, 692, last + 2], first - top


def bands(y0, y1, test):
    """The runs of rows from y0 to y1 (both included) passing test, as
    (first, last)."""
    out, start = [], None
    for y in range(y0, y1 + 2):
        if y <= y1 and test(y):
            start = y if start is None else start
        elif start is not None:
            out.append((start, y - 1))
            start = None
    return out


def on_card(px, y):
    """Whether row y of a capture (720 space) crosses a card: at a card's
    padding it is not the page's ground."""
    return max(abs(a - b) for a, b in zip(px[40, y], PAGE)) > 6


def marks(px, y0, y1, x0, x1, pad):
    """The runs of rows from y0 to y1 with anything between columns x0 and
    x1 on the row's own ground, its colour at column [pad], in the card's
    leading padding (the trailing one can hold a chevron): lines of text,
    icons, dividers."""
    def mark(y):
        ground = px[pad, y]
        return any(max(abs(a - b) for a, b in zip(px[x, y], ground)) > 20 for x in range(x0, x1, 2))
    return bands(y0, y1, mark)


def cut_by_bar(im, pad):
    """The rows of the line that the bar under the page cuts in the card
    above it, down to the bar; None when it cuts none."""
    px = im.load()
    bar = tab_top(px, im.height)
    top = bar - 1
    if not on_card(px, top):
        return None
    while top > 0 and on_card(px, top - 1):
        top -= 1
    lines = marks(px, top, bar - 1, 60, 660, pad)
    if not lines or lines[-1][1] < bar - 5:
        return None
    # A round button starts with a rim fainter than a mark: its rows too.
    first = lines[-1][0]
    faint = lambda y: any(max(abs(a - b) for a, b in zip(px[x, y], px[pad, y])) > 5 for x in range(60, 660))
    while first > top and faint(first - 1):
        first -= 1
    return first, bar - 1


def cut_by_edge(im, edge, columns, below, pad):
    """The rows to clear where an enlarged card's edge at row [edge] cuts a
    line between [columns] of the card it covers: under a bottom edge
    ([below]) the rest of that row, to the next divider or the card's end;
    over a top edge the line's own rows. None when it cuts none."""
    px = im.load()
    edge, bar = round(edge), tab_top(px, im.height)
    if not 0 < edge < bar or not on_card(px, edge):
        return None
    top = end = edge
    while top > 0 and on_card(px, top - 1):
        top -= 1
    while end < bar - 1 and on_card(px, end + 1):
        end += 1
    near = 4 if below else 0  # a line that starts right under the edge reads as cut
    cut = [line for line in marks(px, top, end, *columns, pad) if line[0] < edge - 1 + near and line[1] > edge + 1]
    if not cut:
        return None
    # Three rows more, behind the card: its edge falls between rows.
    if not below:
        return cut[0][0], edge + 3
    divider = lambda y: sum(max(abs(a - b) for a, b in zip(px[x, y], px[pad, y])) > 12 for x in range(60, 660, 4)) > 135
    return edge - 3, next((y for y in range(cut[0][1] + 1, end + 1) if divider(y)), end + 1) - 1


def rest_under_minute(im, box, rtl):
    """Whether the Live Activity in [box] (720 space) of lock capture [im]
    counts under a minute: its timer's minutes, the fourth glyph from the
    card's outer side ("0:55", "0.55"), is a zero, a ring empty over more
    than half its height. The lock screen can draw the rest as it was before
    the capture shortened it."""
    k, px = CAP_W / 720, im.load()
    x0, x1 = round(box[0] * k) + 40, round(box[2] * k) - 40
    top, height = round(box[1] * k) + CAP_SB, (box[3] - box[1]) * k
    rows = range(top + round(height * .10), top + round(height * .36))
    lit = lambda x, y: min(px[x, y]) > 160
    runs, start = [], None
    for x in list(range(x0, x1)) + [x1]:
        if x < x1 and any(lit(x, y) for y in rows):
            start = x if start is None else start
        elif start is not None:
            runs.append((start, x - 1))
            start = None
    if len(runs) < 4:
        return False
    a, b = runs[0] if rtl else runs[-4]
    ys = [y for y in rows if any(lit(x, y) for x in range(a, b + 1))]
    cx, cy = (a + b) // 2, (ys[0] + ys[-1]) // 2
    empty = best = 0
    for y in range(ys[0], ys[-1] + 1):
        empty = empty + 1 if max(px[cx, y]) < 110 else 0
        best = max(best, empty)
    return (best > .55 * (ys[-1] - ys[0] + 1) and any(lit(x, cy) for x in range(a, cx))
            and any(lit(x, cy) for x in range(cx + 1, b + 1)))


def calendar_boxes(im):
    """The calendar's month card without its legend (which names the missed
    mark), and this week's list cut under its last whole row above the tab
    bar, at most three; both found whichever day starts the week and in
    either direction."""
    px, tab = im.load(), tab_top(im.load(), im.height)
    white = lambda y: min(px[40, y]) >= 245
    ink = lambda y: any(min(px[x, y]) < 235 for x in range(60, 660, 2))
    # A divider crosses the card; no line of text does.
    line = lambda y: sum(min(px[x, y]) < 240 for x in range(60, 660, 4)) > 135
    month = None
    for top, bottom in bands(0, tab - 1, white):
        if bottom - top > 300:  # the month selector above it is a short card
            month = top, bottom
            break
    if month is None:
        raise SystemExit('no month card')
    rows = []
    for row in bands(*month, ink):
        # A planned day's dashes leave a row or two bare inside its circle.
        if rows and row[0] - rows[-1][1] <= 4:
            rows[-1] = rows[-1][0], row[1]
        else:
            rows.append(row)
    weeks = [b for b in rows if b[1] - b[0] >= 40]  # day circles; the legend is short
    after = [b for b in rows if b[0] > weeks[-1][1]]
    cut = (weeks[-1][1] + after[0][0]) // 2 if after else month[1] + 8
    month_box = [28, month[0] - 8, 692, cut]
    # The list: the first tall white stretch below the filter and the
    # section label, dividers and all.
    on_card = lambda y: white(y) or line(y)
    cards = []
    for band in bands(month[1] + 1, tab - 1, on_card):
        # A divider between two pixel rows leaves a grey row on each side.
        if cards and band[0] - cards[-1][1] <= 3:
            cards[-1] = cards[-1][0], band[1]
        else:
            cards.append(band)
    for top, bottom in cards:
        if bottom - top >= 75:
            break
    else:
        raise SystemExit('no list under the month')
    dividers = [a for a, _ in bands(top, bottom, line)]
    ends = [d for d in dividers if d < tab - 3][:3]
    if bottom < tab - 3 and len(ends) < 3:
        return month_box, [28, top - 8, 692, bottom + 8]
    if not ends:
        raise SystemExit('no whole row of the list above the tab bar')
    return month_box, [28, top - 8, 692, ends[-1]]


def plan_header(im):
    """The plan page's dark header: its height follows how each language wraps."""
    px = im.load()
    end = max(i for i in range(im.height * 2 // 3) if sum(px[12, i]) < 300) + 1
    return [0, 0, 720, end]


def activity(im):
    """The lock screen's Live Activity with its rim: the rows dark from side
    to side, which the wallpaper's never are. The system insets it the same
    in every language."""
    px, h = im.load(), im.height
    dark = lambda y: all(max(px[x, y]) < 52 for x in (60, 200, 360, 520, 660))
    runs = [b for b in bands(h // 2, h - 40, dark) if b[1] - b[0] > 12]
    if not runs:
        raise SystemExit('no Live Activity on the lock screen')
    top, bottom = runs[0][0] - 2, runs[-1][1] + 3
    if bottom - top > 400:
        raise SystemExit('the lock screen asks to allow Live Activities: tap Allow and capture it again')
    return [24, top, 696, bottom]


def shade(g, name, fx, fy, fh, flip):
    """Whether the figure [name], drawn at (fx, fy) on the stage fh high
    (mirrored with [flip]), covers a point of the capture's 720 space, and
    the rows it reaches."""
    alpha = Image.open(f'{FIG}/{name}.png').getchannel('A')
    px, k = alpha.load(), alpha.height / fh
    left, top = g['x'] + g['bz'], g['y'] + g['bz'] + g['sbh']

    def at(x, y):
        u, v = (left + x * g['ks'] - fx) * k, (top + y * g['ks'] - fy) * k
        u = alpha.width - 1 - u if flip else u
        return 0 <= u < alpha.width and 0 <= v < alpha.height and px[int(u), int(v)] > 100
    return at, max(0, int((fy - top) / g['ks'])), int((fy + fh - top) / g['ks'])


def aside(im, at, under):
    """How far left (720 space) a figure must stand for the first dark line
    under row [under] to show whole from its left end: the title of the card
    under it in ar and he, where a word cut in its joined letters reads as a
    broken one. Nothing when the figure crosses the line further in."""
    px = im.load()
    dark = lambda y: [x for x in range(40, 680) if max(px[x, y]) < 90]
    y = under
    while min(px[40, y]) < 245:
        y += 1
    while not dark(y):
        y += 1
    rows = [y]
    while dark(rows[-1] + 1):
        rows.append(rows[-1] + 1)
    xs = sorted({x for y in rows for x in dark(y)})
    start = next(x for i, x in enumerate(xs) if all(b - a <= 40 for a, b in zip(xs[i:], xs[i + 1:])))
    hidden = [x for x in xs if x >= start and any(at(x, y) for y in rows)]
    if not hidden or max(hidden) - start > 40:
        return 0
    return max(hidden) - start + 9


def stubs(im, at, y0, y1, pad):
    """The boxes (720 space) of what a figure leaves as a stub beside it, of
    each line of screen [im] it crosses between rows y0 and y1: a part still
    in view, next to one it hides, that is narrower than the line is high. A
    word going under a leg reads on; a letter or a sliver of one beside it
    reads as dirt, and a number's first digit as another number."""
    px = im.load()
    ink = lambda x, y: max(abs(a - b) for a, b in zip(px[x, y], px[pad, y])) > 20
    boxes = []
    for a, b in bands(y0, min(y1, tab_top(px, im.height) - 1), lambda y: any(ink(x, y) for x in range(60, 660))):
        high = min(b - a + 1, 26)
        # Per column with ink: whether any of it is in view.
        seen = {x: any(not at(x, y) for y in ys) for x in range(60, 660) if (ys := [y for y in range(a, b + 1) if ink(x, y)])}
        part, cut, last = [], False, None  # the columns in view, whether hidden ink is before them, the last column

        def close(hidden_after):
            if part and (cut or hidden_after) and part[-1] - part[0] + 1 < high:
                boxes.append((part[0] - 1, a - 1, part[-1] + 2, b + 2))
            part.clear()
        for x in sorted(seen):
            if last is not None and x - last > 1.2 * high:  # another phrase
                close(False)
                cut = False
            if seen[x]:
                part.append(x)
            else:
                close(True)
                cut = True
            last = x
        close(False)
    return boxes


def screen_image(caps, path, spec, clear, pad, shades):
    """The phone's screen image, written to [path]: the capture without its
    status bar (the phone draws its own), or whole for the lock screen. The
    rows in [clear] (first and last, 720 space) are painted with their
    card's own ground, its colour at column [pad], and so is what each of
    the figures in [shades] leaves as a stub. Returns the colour under the
    status bar."""
    im = load(caps, spec['capture'])
    top = im.getpixel((30, 185))
    if not spec.get('full'):
        im = im.crop((0, CAP_SB, CAP_W, CAP_H))
    k = CAP_W / 720
    for first, last in clear:
        for y in range(round(first * k), min(round((last + 1) * k), im.height)):
            im.paste(im.getpixel((round(pad * k), y)), (round(34 * k), y, round(686 * k), y + 1))
    if 'blank' in spec:  # the app's own model would show behind the figure
        y0, y1 = spec['blank']
        im.paste(im.getpixel((round(20 * k), round(196 * k))), (0, round(y0 * k), CAP_W, round(y1 * k)))
    if spec.get('bare'):  # the volume page without its own model: the figure stands there
        px = im.load()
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
    for at, y0, y1 in shades:
        small = im.resize((720, round(im.height * 720 / CAP_W)))
        for x0, top_, x1, bottom in stubs(small, at, y0, y1, pad):
            for y in range(round(top_ * k), min(round(bottom * k), im.height)):
                im.paste(im.getpixel((round(pad * k), y)), (round(x0 * k), y, round(x1 * k), y + 1))
    im.save(path)
    return '#%02x%02x%02x' % top


ICONS = ('<svg width="{w:.2f}" height="{h:.2f}" style="{flip}" viewBox="0 0 50 10" fill="currentColor"><rect x="0" y="6" width="3" height="4" rx="1"/>'
         '<rect x="5" y="4" width="3" height="6" rx="1"/><rect x="10" y="2" width="3" height="8" rx="1"/><rect x="15" y="0" width="3" height="10" rx="1"/>'
         '<path d="M22 3.5a8 8 0 0 1 11 0l-1.4 1.5a6 6 0 0 0-8.2 0zM24.6 6.3a4.3 4.3 0 0 1 5.8 0L27.5 9.5z"/>'
         '<rect x="36" y="1" width="12" height="8" rx="2.2" fill="none" stroke="currentColor" stroke-width="1"/>'
         '<rect x="37.6" y="2.6" width="8.8" height="4.8" rx="1.2"/><rect x="48.6" y="3.6" width="1.2" height="2.8" rx=".5"/></svg>')


def lock_screen(g, src, box, lang):
    """A lock screen drawn here, on a dark wallpaper the simulator cannot
    be given: the date and the time of the status bar's override in the
    language's own format, and the capture's Live Activity in its place."""
    k, (cx, cy, cx2, cy2) = g['ks'], box
    date = 'new Intl.DateTimeFormat(tag,{weekday:"short",month:"short",day:"numeric"}).format(at).replace(/[,،]/g,"")'
    if lang in DATE_UPPER:
        date += '.replace(/^./,c=>c.toLocaleUpperCase(tag))'
    if lang in DATE_TEXT:
        date = json.dumps(DATE_TEXT[lang])
    text = 'position:absolute;left:0;right:0;text-align:center;font-family:-apple-system,sans-serif'
    return (f'<div style="position:absolute;inset:0;background:linear-gradient(180deg,#3A4860 0%,#1E2735 52%,#10151D 100%)"></div>'
            f'<div id="date" style="{text};top:{172 * k}px;font-weight:600;font-size:{36 * k}px;line-height:1;color:rgba(255,255,255,.86)"></div>'
            f'<div id="time" style="{text};top:{194 * k}px;font-weight:500;font-size:{214 * k}px;line-height:1;letter-spacing:-.01em;'
            f'color:rgba(255,255,255,.9);transform:scaleX(.9)"></div>'
            f'<script>const at=new Date(2000,0,1,9,41),tag="{DATE_LANG.get(lang, HTML_LANG.get(lang, lang))}";'
            f'date.textContent={date};'
            f'time.textContent=new Intl.DateTimeFormat(tag,{{timeStyle:"short"}}).formatToParts(at)'
            f'.filter(p=>p.type!="dayPeriod").map(p=>p.value).join("").trim();</script>'
            f'<div style="position:absolute;left:{cx * k}px;top:{(cy + SB_720) * k}px;width:{(cx2 - cx) * k}px;height:{(cy2 - cy) * k}px;'
            f'border-radius:{40 * k}px;background:url(file://{src}) {-cx * k}px {-(cy + SB_720) * k}px/{720 * k}px auto no-repeat"></div>')


def phone(g, src, top, spec, rtl, lock=''):
    if spec.get('full'):
        inner = lock
        fill = '#1d2431'
    else:
        ink = '#fff' if spec.get('dark') else '#111'
        bar = (f'<div class="sb" style="height:{g["sbh"]}px;background:{top};color:{ink};font-size:{g["sw"] * .042}px;'
               f'padding:0 {g["sw"] * .12}px 0 {g["sw"] * .13}px;flex-direction:{"row-reverse" if rtl else "row"}">'
               f'<span>9:41</span>'
               # iOS mirrors the icons with the bar: battery, Wi-Fi, signal.
               f'{ICONS.format(w=g["sw"] * .2, h=g["sw"] * .04, flip="transform:scaleX(-1)" if rtl else "")}</div>')
        inner = bar + f'<img class="s" src="file://{src}" style="top:{g["sbh"]}px">'
        fill = top
    return (f'<div class="ph" style="left:{g["x"]}px;top:{g["y"]}px;width:{g["w"]}px;height:{g["sh"]}px;border-radius:{g["r"]}px">'
            f'<div class="scr" style="left:{g["bz"]}px;top:{g["bz"]}px;width:{g["sw"]}px;height:{g["ssh"]}px;'
            f'border-radius:{g["r"] - g["bz"]}px;background:{fill}">{inner}'
            f'<div class="isl" style="width:{g["sw"] * .3}px;height:{g["sbh"] * .62}px;top:{g["sbh"] * .2}px"></div></div></div>')


def card(g, src, box, extra, spec):
    """The enlarged card, centred on its source both ways, or with foot down
    over the tab bar to the phone's end, as Today's is drawn; [extra] rows
    of white continue it below the box (720 space)."""
    cx, cy, cx2, cy2 = box
    w = spec['width']
    k = w / (cx2 - cx)
    h = (cy2 - cy + extra) * k
    off = SB_720 if spec.get('full') else 0  # the lock image keeps its status bar
    origin = g['y'] + g['bz'] + (0 if spec.get('full') else g['sbh'])
    sx = g['x'] + g['bz'] + cx * g['ks']
    sy = origin + (cy + off) * g['ks']
    left = sx + (cx2 - cx) * g['ks'] / 2 - w / 2
    top = g['y'] + g['sh'] - 12 - h if spec.get('foot') else sy + (cy2 - cy + extra) * g['ks'] / 2 - h / 2
    r = spec.get('radius', 36) * k
    return top, top + h, (f'<div class="crop" style="left:{left}px;top:{top}px;width:{w}px;height:{h}px;border-radius:{r}px;{spec.get("style", "")}">'
                 f'<div style="height:{(cy2 - cy) * k}px;background:url(file://{src}) {-cx * k}px {-(cy + off) * k}px/{720 * k}px auto no-repeat">'
                 f'</div></div>')


def stage(lang, scr, caps, work, caption, overrides):
    """The stage's HTML of [scr], where its content starts, and what is
    wrong with it, if anything."""
    spec = SCREENS[scr]
    wrong = []
    rtl = lang in RTL
    pill = f'<span class="pill">{caption["premium"]}</span>' if spec.get('premium') else ''
    x, y, w = spec.get('phone', PHONE)
    if rtl:
        x = 390 - x - w
    g = geometry(x, y, w)
    src = f'{work}/{scr}.png'
    tops = [g['y']]
    cards = spec.get('cards') or ([spec] if 'card' in spec else [])
    im720 = to720(load(caps, spec['capture']))
    found = []
    for i, c in enumerate(cards):
        box, extra = c['card'], 0
        key = scr if len(cards) == 1 else f'{scr}.{i}'
        if key in overrides:
            box = overrides[key]
        elif box[0] == 'plan':
            box = plan_header(im720)
        elif box[0] == 'find':
            box, extra = find_card(im720, box[1])
        elif box[0] in ('month', 'week'):
            box = calendar_boxes(im720)[box[0] == 'week']
        elif box[0] == 'activity':
            box = activity(im720)
            if not rest_under_minute(load(caps, spec['capture']), box, rtl):
                raise SystemExit('the lock screen shows a minute or more of rest: capture it again (--shots lock)')
        found.append((box, extra, {**spec, **c}))
    pad = 680 if rtl else 40
    row = lambda y: (y - g['y'] - g['bz'] - g['sbh']) / g['ks']  # a stage y in the capture's 720 space
    mirror = lambda columns: (720 - columns[1], 720 - columns[0]) if rtl else columns
    over = lambda t, c, up=0: cut_by_edge(im720, row(t) - up, mirror(c['over']), False, pad) if 'over' in c else None
    # Cards a step narrower until each clears the one above it, and the one
    # that ends at the phone's foot until its top edge neither cuts a line nor
    # touches one: a longer text makes it taller, up into the button above it.
    for shrink in [1 - i / 100 for i in range(0, 16)]:
        made = [card(g, src, box, extra, {**c, 'width': c['width'] * shrink}) for box, extra, c in found]
        if (all(b[0] >= a[1] + 8 for a, b in zip(made, made[1:]))
                and not any(c.get('foot') and (over(t, c) or over(t, c, 10)) for (t, _, _), (_, _, c) in zip(made, found))):
            break
    else:
        wrong.append('its cards do not fit')
    clear = [] if spec.get('full') else [cut_by_bar(im720, pad)]
    for (t, b, _), (_, _, c) in zip(made, found):
        if 'over' in c:
            clear.append(over(t, c))
        if 'under' in c:
            clear.append(cut_by_edge(im720, row(b), mirror(c['under']), True, pad))
    figs, shades = [], []
    for f, fx, fy, fh in spec.get('figs', []):
        fw = fh * Image.open(f'{FIG}/{f}.png').width / Image.open(f'{FIG}/{f}.png').height
        flip = rtl and spec.get('phone')  # a figure beside a moved phone turns to face it
        if rtl:
            fx = 390 - fx - fw
            if 'title' in spec:
                fx -= aside(im720, shade(g, f, fx, fy, fh, flip)[0], spec['title']) * g['ks']
        figs.append((f, fx, fy, fh, flip))
        shades.append(shade(g, f, fx, fy, fh, flip))
    top = screen_image(caps, src, spec, [rows for rows in clear if rows], pad, shades)
    html = caption_html(lang, scr, caption) + pill + '</div>'
    html += phone(g, src, top, spec, rtl, lock_screen(g, src, found[0][0], lang) if spec.get('full') else '')
    for t, _, h in made:
        tops.append(t)
        html += h
    if 'glow' in spec:
        gt, gh, a = spec['glow']
        html += (f'<div style="position:absolute;z-index:4;left:-10px;top:{gt}px;width:410px;height:{gh}px;'
                 f'background:radial-gradient(50% 50% at 50% 50%,rgba(170,190,215,{a}),rgba(170,190,215,0))"></div>')
    for f, fx, fy, fh, flip in figs:
        html += (f'<img src="file://{FIG}/{f}.png" style="position:absolute;z-index:5;left:{fx}px;top:{fy}px;height:{fh}px;'
                 f'{"transform:scaleX(-1);" if flip else ""}filter:drop-shadow(0 22px 26px rgba(0,0,0,.6))">')
        tops.append(fy)
    if min(tops) < 200:  # two caption lines, two sublines and the pill end at 184
        wrong.append(f'it starts at y {min(tops):.0f}, into the caption')
    return html + SEPARATORS, wrong


def css(lang):
    return f"""
@font-face{{font-family:Geist;font-weight:400;src:url(file://{FONTS}/Geist-Regular.ttf)}}
@font-face{{font-family:Geist;font-weight:600;src:url(file://{FONTS}/Geist-SemiBold.ttf)}}
@font-face{{font-family:Geist;font-weight:700;src:url(file://{FONTS}/Geist-Bold.ttf)}}
html,body{{margin:0;padding:0;background:#0D1117}}
.out{{width:1320px;height:2868px;overflow:hidden;position:relative}}
.ss{{width:390px;height:847.4px;position:absolute;left:0;top:0;transform-origin:0 0;transform:scale(3.384615);overflow:hidden;
  background:radial-gradient(130% 75% at 50% 70%,#3B4B63 0%,#1C2431 48%,#0D1117 100%);
  font-family:{font_stack(lang)};-webkit-font-smoothing:antialiased}}
html[lang=ko] .cap{{word-break:keep-all}}
html[lang=ja] .cap{{word-break:auto-phrase}}
.cap{{position:absolute;left:28px;right:28px;top:40px;z-index:6;color:#fff}}
.cap[dir=rtl]{{text-align:right}}
.cap h3{{margin:0;font-size:31px;line-height:1.08;letter-spacing:-.02em;font-weight:700}}
.cap.bal h3,.cap .sub{{text-wrap:balance}}
.cap .phrase{{display:inline-block}}
.cap .nb{{white-space:nowrap}}
.cap[dir=rtl] h3,html[lang=th] .cap h3,html[lang=hi] .cap h3{{letter-spacing:0;line-height:1.2}}
.cap .sub{{margin-top:8px;font-size:15px;line-height:1.3;color:#AEB8C6}}
.pill{{display:inline-block;margin-top:10px;font-size:12px;font-weight:600;padding:3px 10px;border-radius:999px;border:1px solid #AEB8C6;color:#AEB8C6}}
.ph{{position:absolute;background:#0b0d10;z-index:1;box-shadow:0 30px 60px rgba(0,0,0,.28)}}
.ph .scr{{position:absolute;overflow:hidden}}
.ph .sb{{position:absolute;left:0;right:0;top:0;display:flex;align-items:center;justify-content:space-between;font-weight:600;box-sizing:border-box;font-family:-apple-system,sans-serif}}
.ph .isl{{position:absolute;left:50%;transform:translateX(-50%);background:#000;border-radius:999px}}
.ph img.s{{position:absolute;left:0;width:100%}}
.crop{{position:absolute;overflow:hidden;z-index:2;background:#fff;box-shadow:0 26px 60px rgba(0,0,0,.55)}}
"""


def page(lang, body):
    return (f'<!DOCTYPE html><html lang="{HTML_LANG.get(lang, lang)}"><meta charset="utf-8"><style>{css(lang)}</style>'
            f'<div class="out"><div class="ss">{body}</div></div></html>')


def shoot(html_path, png, w, h, work):
    if os.path.exists(png):
        os.remove(png)
    # No check of how Chrome ends: on a busy machine its teardown watchdog
    # fails it after the picture is written. The file tells.
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                    f'--user-data-dir={work}/chrome', '--force-device-scale-factor=1', f'--window-size={w},{h}',
                    f'--screenshot={png}', f'file://{html_path}'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if not os.path.exists(png):
        raise SystemExit(f'Chrome wrote no {png}')
    im = Image.open(png)
    if im.size != (w, h) or im.mode != 'RGB':
        im.convert('RGB').crop((0, 0, w, h)).save(png)


def main(lang, only):
    if unknown := set(only) - set(ORDER):
        raise SystemExit(f'No screen {", ".join(sorted(unknown))}: {" ".join(ORDER)}')
    caps = os.environ.get('CAPS') or f'{APP}/store/screenshots/captures/{lang}'
    out = os.environ.get('OUT') or f'{APP}/store/screenshots/{lang}'
    work = f'{APP}/build/store/work/{lang}'
    for d in (work, out):
        os.makedirs(d, exist_ok=True)
    caption = json.load(open(f'{S}/captions.json'))[lang]
    overrides = json.load(open(f'{S}/crops.json')).get(lang, {})
    names, failed = [], []
    for i, scr in enumerate(ORDER):
        name = f'{i + 1:02d}_{scr}.png'
        names.append(name)
        if only and scr not in only:
            continue
        body, wrong = stage(lang, scr, caps, work, caption, overrides)
        failed += [f'{out}/{name}: {what}' for what in wrong]
        html_path = f'{work}/{name[:-4]}.html'
        open(html_path, 'w').write(page(lang, body))
        shoot(html_path, f'{out}/{name}', 1320, 2868, work)
        print(f'{out}/{name}')
    if not only:  # a set from an older order would otherwise stay beside this one
        for f in os.listdir(out):
            if re.fullmatch(r'\d\d_\w+\.png', f) and f not in names:
                os.remove(f'{out}/{f}')
    if failed:
        raise SystemExit('\n'.join(failed))


if __name__ == '__main__':
    if sys.argv[1] == '--ribbon':
        shown = [p for p in sys.argv[2:] if ribbon(Image.open(p).convert('RGB'))]
        for p in shown:
            print(f'{p} shows the DEBUG ribbon', file=sys.stderr)
        sys.exit(1 if shown else 0)
    main(sys.argv[1], sys.argv[2:])
