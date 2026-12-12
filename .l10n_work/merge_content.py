#!/usr/bin/env python3
"""Merges the agents' content translations into content/.

Usage: python3 .l10n_work/merge_content.py <code> [<code> ...]
Writes l10n.<code> of exercises (both parts must be there), programs and the
generator rules' splits and day names.
"""
import glob
import json
import os
import sys

W = '.l10n_work'
ORDER = ['en', 'tr', 'es', 'de', 'fr', 'pt', 'it', 'ja', 'ko', 'zh-Hant', 'pl', 'nl', 'ar',
         'he', 'id', 'vi', 'th', 'sv', 'da', 'nb', 'cs', 'ro', 'uk', 'hu']

# The body part split's name and its days, the only split terms translated.
BODY_PART = {
    #          split name, Chest, Back, Legs, Shoulders, Arms
    'zh-Hant': ['部位分化', '胸', '背', '腿', '肩', '手臂'],
    'pl': ['Split na partie', 'Klatka', 'Plecy', 'Nogi', 'Barki', 'Ręce'],
    'nl': ['Body Part Split', 'Borst', 'Rug', 'Benen', 'Schouders', 'Armen'],
    'ar': ['تقسيم حسب العضلات', 'الصدر', 'الظهر', 'الأرجل', 'الأكتاف', 'الذراعان'],
    'he': ['פיצול לפי קבוצות שרירים', 'חזה', 'גב', 'רגליים', 'כתפיים', 'ידיים'],
    'id': ['Split per bagian tubuh', 'Dada', 'Punggung', 'Kaki', 'Bahu', 'Lengan'],
    'vi': ['Chia theo nhóm cơ', 'Ngực', 'Lưng', 'Chân', 'Vai', 'Tay'],
    'th': ['แยกตามส่วนกล้ามเนื้อ', 'อก', 'หลัง', 'ขา', 'ไหล่', 'แขน'],
    'sv': ['Kroppsdelssplit', 'Bröst', 'Rygg', 'Ben', 'Axlar', 'Armar'],
    'da': ['Kropsdelssplit', 'Bryst', 'Ryg', 'Ben', 'Skuldre', 'Arme'],
    'nb': ['Kroppsdelsplitt', 'Bryst', 'Rygg', 'Bein', 'Skuldre', 'Armer'],
    'cs': ['Split podle partií', 'Prsa', 'Záda', 'Nohy', 'Ramena', 'Ruce'],
    'ro': ['Split pe grupe musculare', 'Piept', 'Spate', 'Picioare', 'Umeri', 'Brațe'],
    'uk': ['Спліт за групами мʼязів', 'Груди', 'Спина', 'Ноги', 'Плечі', 'Руки'],
    'hu': ['Izomcsoport split', 'Mell', 'Hát', 'Láb', 'Váll', 'Kar'],
}
BODY_DAYS = ['Chest', 'Back', 'Legs', 'Shoulders', 'Arms']


def ordered(l10n):
    return {k: l10n[k] for k in ORDER if k in l10n}


def dump(path, data):
    with open(path, 'w', encoding='utf-8') as fh:
        fh.write(json.dumps(data, ensure_ascii=False, indent=2) + '\n')


def merge(code):
    done = []
    parts = sorted(glob.glob(f'{W}/{code}/exercises/*.json'))
    if len(parts) == len(glob.glob(f'{W}/src/exercises/*.json')):
        for part in parts:
            path = f'content/exercises/{os.path.basename(part)}'
            texts = json.load(open(part))
            data = json.load(open(path))
            for entry in data:
                entry['l10n'][code] = texts[entry['id']]
                entry['l10n'] = ordered(entry['l10n'])
            dump(path, data)
        done.append('exercises')
    path = f'{W}/{code}/programs.json'
    if os.path.exists(path):
        texts = json.load(open(path))
        for f in glob.glob('content/programs/*.json'):
            data = json.load(open(f))
            t = texts[data['id']]
            data['l10n'][code] = {'name': t['name'], 'summary': t['summary']}
            data['l10n'] = ordered(data['l10n'])
            dump(f, data)
        done.append('programs')
    path = f'{W}/{code}/split_infos.json'
    if os.path.exists(path):
        infos = json.load(open(path))
        rules_path = 'content/generator/rules.json'
        rules = json.load(open(rules_path))
        body = BODY_PART[code]
        for split in rules['splits']:
            en = split['l10n']['en']
            name = body[0] if split['id'] == 'body_part' else split['l10n']['tr']['name']
            split['l10n'][code] = {'name': name, 'info': infos[split['id']]}
            split['l10n'] = ordered(split['l10n'])
        for template in rules['templates']:
            for day in template['dayList']:
                en = day['l10n']['en']['name']
                name = body[1 + BODY_DAYS.index(en)] if en in BODY_DAYS else en
                day['l10n'][code] = {'name': name}
                day['l10n'] = ordered(day['l10n'])
        dump(rules_path, rules)
        done.append('rules')
    print(code, done)


for code in sys.argv[1:]:
    merge(code)
