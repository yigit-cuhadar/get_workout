#!/usr/bin/env python3
"""Merges .l10n_work/<code>/arb_part1..6.json (key -> translated string) into
lib/l10n/app_<code>.arb (app_zh.arb for zh-Hant), in app_en.arb's key order.
Usage: python3 .l10n_work/arb_merge.py <code>"""
import json, sys, glob
code = sys.argv[1]
file, locale = {'zh-Hant': ('app_zh.arb', 'zh')}.get(code, (f'app_{code}.arb', code))
en = json.load(open('lib/l10n/app_en.arb'))
got = {}
for f in sorted(glob.glob(f'.l10n_work/{code}/arb_part*.json')):
    got.update(json.load(open(f)))
out = {'@@locale': locale}
for k in en:
    if not k.startswith('@') and k in got:
        out[k] = got[k]
missing = [k for k in en if not k.startswith('@') and k not in got]
with open(f'lib/l10n/{file}', 'w', encoding='utf-8') as fh:
    json.dump(out, fh, ensure_ascii=False, indent=2)
    fh.write('\n')
print(f'lib/l10n/{file}: {len(out) - 1} keys, {len(missing)} missing', missing[:10])
