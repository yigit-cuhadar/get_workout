"""Check every language's store captions against the screenshots' layout.

python3 tool/store/check_captions.py [lang...]
Sets each caption as compose.py does (same fonts, width and wrapping) in
headless Chrome and fails when a language lacks a caption of a screen in
compose.py's SCREENS, a headline or a subline takes more than two lines, or
the last line of a balanced headline or of a subline is under a quarter of
its longest (a lone word).
Prints each failure; exits 1 if there is one.
"""
import json, os, re, shutil, subprocess, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import compose  # noqa: E402

LINES = 2
# Three parts with a short last one balance no better than .28 (fi benchm).
SHORTEST = 1 / 4


def page(lang, caption):
    blocks = ''.join(
        f'<div class="ss" style="position:relative;transform:none;height:auto;margin-bottom:8px" data-key="{key}">'
        f'{compose.caption_html(lang, key, caption)}</div></div>'
        for key in compose.SCREENS)
    # Per headline: its lines, its subline's lines and its last line's width
    # over its longest's.
    script = '''<script>document.fonts.ready.then(()=>{const r=[];
const lines=e=>Math.round(e.getBoundingClientRect().height/parseFloat(getComputedStyle(e).lineHeight));
const last=e=>{const range=document.createRange();range.selectNodeContents(e);const rows={};
for(const x of range.getClientRects()){const y=Math.round(x.top);rows[y]=(rows[y]||0)+x.width}
const ys=Object.keys(rows).map(Number).sort((a,b)=>a-b);return (rows[ys[ys.length-1]]/Math.max(...Object.values(rows))).toFixed(2)};
document.querySelectorAll('[data-key]').forEach(b=>{const h=b.querySelector('h3');
const s=b.querySelector('.sub');r.push(b.dataset.key+' '+lines(h)+' '+lines(s)+' '+last(h)+' '+last(s))});
document.getElementById('r').textContent='RESULT['+r.join(';')+']'})</script>'''
    return (f'<!DOCTYPE html><html lang="{compose.HTML_LANG.get(lang, lang)}"><meta charset="utf-8">'
            f'<style>{compose.css(lang)}.cap{{position:relative;top:0;left:0;right:0;margin:0 28px}}</style><body>{blocks}<pre id="r"></pre>{script}</body></html>')


def main(langs):
    captions = json.load(open(f'{compose.S}/captions.json'))
    work = f'{compose.APP}/build/store/work/check'
    os.makedirs(work, exist_ok=True)
    failures = []
    for lang in langs or list(captions):
        caption = captions[lang]
        missing = [k for k in list(compose.SCREENS) + ['premium'] if k not in caption]
        if missing:
            failures.append(f'{lang}: no caption for {", ".join(missing)}')
            continue
        path = f'{work}/{lang}.html'
        open(path, 'w').write(page(lang, caption))
        dom = subprocess.run([compose.CHROME, '--headless=new', '--disable-gpu', '--allow-file-access-from-files',
                              f'--user-data-dir={work}/chrome-{lang}', '--virtual-time-budget=5000', '--dump-dom',
                              f'file://{path}'], capture_output=True, text=True, check=True).stdout
        shutil.rmtree(f'{work}/chrome-{lang}', ignore_errors=True)
        found = re.search(r'RESULT\[(.*?)\]', dom)
        if not found:
            failures.append(f'{lang}: the page did not measure')
            continue
        for row in found.group(1).split(';'):
            key, head, sub, last, sub_last = row.split()
            own = key in compose.OWN_BREAKS and lang == 'en'
            if int(head) > LINES or int(sub) > LINES:
                failures.append(f'{lang} {key}: headline {head} lines, subline {sub} lines: {caption[key][0]}')
            elif not own and int(head) > 1 and float(last) < SHORTEST:
                failures.append(f'{lang} {key}: last line {last} of the longest: {caption[key][0]}')
            elif int(sub) > 1 and float(sub_last) < SHORTEST:
                failures.append(f'{lang} {key}: subline\'s last line {sub_last} of the longest: {caption[key][1]}')
    print('\n'.join(failures) or f'All captions fit in {LINES} lines.')
    return 1 if failures else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
