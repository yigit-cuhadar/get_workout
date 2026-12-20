"""Compose the 1024x500 Google Play feature graphic of one language.

python3 tool/store/feature.py <lang>
The tagline is the Play listing's short description
(store/google_play_<lang>.txt); the figures are the store art's, each exercise
done right. Writes
store/screenshots/<lang>/feature_graphic.png. Needs Google Chrome (headless).
"""
import os, subprocess, sys
from PIL import Image

S = os.path.dirname(os.path.abspath(__file__))
APP = os.path.dirname(os.path.dirname(S))
FONTS = os.path.normpath(f'{APP}/../../packages/forge_ui/fonts')
LANG = sys.argv[1]
WORK = f'{APP}/build/store/work/{LANG}'
OUT = f'{APP}/store/screenshots/{LANG}/feature_graphic.png'
ICON = f'{APP}/ios/Runner/Assets.xcassets/AppIcon.appiconset/Icon-App-1024x1024@1x.png'
os.makedirs(WORK, exist_ok=True)
os.makedirs(os.path.dirname(OUT), exist_ok=True)

lines = open(f'{APP}/store/google_play_{LANG}.txt').read().splitlines()
tagline = lines[lines.index('SHORT DESCRIPTION') + 1].strip()

page = f'''<!DOCTYPE html><html lang="{ {'pt': 'pt-BR'}.get(LANG, LANG) }"><meta charset="utf-8"><style>
@font-face{{font-family:Geist;font-weight:400;src:url(file://{FONTS}/Geist-Regular.ttf)}}
@font-face{{font-family:Geist;font-weight:700;src:url(file://{FONTS}/Geist-Bold.ttf)}}
html,body{{margin:0;padding:0}}
.fg{{width:1024px;height:500px;position:relative;overflow:hidden;
  background:radial-gradient(90% 130% at 72% 60%,#3B4B63 0%,#1C2431 52%,#0D1117 100%);
  font-family:Geist,"Hiragino Sans","Apple SD Gothic Neo",-apple-system,sans-serif;-webkit-font-smoothing:antialiased;color:#fff}}
html[lang=ko] .t{{word-break:keep-all}}
html[lang=ja] .t{{word-break:auto-phrase}}
.l{{position:absolute;left:64px;top:0;bottom:0;width:420px;display:flex;flex-direction:column;justify-content:center}}
.n{{display:flex;align-items:center;gap:18px;font-size:46px;font-weight:700;letter-spacing:-.02em}}
.n img{{width:72px;height:72px;border-radius:16px}}
.t{{margin-top:22px;font-size:24px;line-height:1.34;color:#C9D1DC}}
.f{{position:absolute;filter:drop-shadow(0 22px 26px rgba(0,0,0,.6))}}
.g{{position:absolute;left:560px;top:300px;width:460px;height:150px;
  background:radial-gradient(50% 50% at 50% 50%,rgba(170,190,215,.22),rgba(170,190,215,0))}}
</style><div class="fg"><div class="g"></div>
<img class="f" src="file://{S}/figures/volume_front.png" style="left:766px;top:40px;height:430px">
<img class="f" src="file://{S}/figures/lineup_bench_press.png" style="left:496px;top:170px;width:410px">
<div class="l"><div class="n"><img src="file://{ICON}">GetWorkout</div><div class="t">{tagline}</div></div>
</div></html>'''
html = f'{WORK}/feature.html'
open(html, 'w').write(page)
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files',
                f'--user-data-dir={WORK}/chrome-feature', '--force-device-scale-factor=1', '--window-size=1024,500',
                f'--screenshot={OUT}', f'file://{html}'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=True)
Image.open(OUT).convert('RGB').crop((0, 0, 1024, 500)).save(OUT)
print(OUT)
