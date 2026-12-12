#!/usr/bin/env python3
"""Checks one language's translation work.

Usage (from the app worktree's root):
  python3 .l10n_work/check.py <code> ui     ARB, iOS strings, programs, split infos, store texts
  python3 .l10n_work/check.py <code> ex1    exercises part 1
  python3 .l10n_work/check.py <code> ex2    exercises part 2
Prints every problem; prints OK when there is none.
"""
import glob
import json
import os
import re
import sys

W = '.l10n_work'
PART1 = ['arms', 'back', 'calves', 'chest', 'core']
PART2 = ['full_body', 'glutes_hips', 'hamstrings', 'mobility', 'quads', 'shoulders']
ARB = {'zh-Hant': ('app_zh.arb', 'zh')}

problems = []


def bad(msg):
    problems.append(msg)


def placeholders(text):
    # Top-level ICU argument names: {name}, {name, plural, ...}.
    names = set()
    depth = 0
    i = 0
    while i < len(text):
        c = text[i]
        if c == "'" and i + 1 < len(text) and text[i + 1] in '{}':
            j = text.find("'", i + 1)
            i = j + 1 if j > 0 else i + 1
            continue
        if c == '{':
            m = re.match(r'\{\s*(\w+)\s*[,}]', text[i:])
            if m and depth % 2 == 0:
                names.add(m.group(1))
            depth += 1
        elif c == '}':
            depth -= 1
        i += 1
    return names, depth


def check_arb(code):
    file, locale = ARB.get(code, (f'app_{code}.arb', code))
    path = f'lib/l10n/{file}'
    if not os.path.exists(path):
        return bad(f'{path} missing')
    try:
        arb = json.load(open(path))
    except Exception as e:
        return bad(f'{path} is not JSON: {e}')
    en = json.load(open('lib/l10n/app_en.arb'))
    if arb.get('@@locale') != locale:
        bad(f'{path}: @@locale must be "{locale}"')
    keys = [k for k in en if not k.startswith('@')]
    for k in keys:
        if k not in arb:
            bad(f'{path}: missing {k}')
            continue
        v = arb[k]
        if not isinstance(v, str) or not v.strip():
            bad(f'{path}: {k} empty')
            continue
        want, _ = placeholders(en[k])
        got, depth = placeholders(v)
        if depth != 0:
            bad(f'{path}: {k} has unbalanced braces')
        if want != got:
            bad(f'{path}: {k} placeholders {sorted(got)} != English {sorted(want)}')
        compact = v.replace(' ', '')
        if ',plural,' in compact and 'other{' not in compact:
            bad(f'{path}: {k} plural lacks other')
    for k in arb:
        if not k.startswith('@') and k not in en:
            bad(f'{path}: unknown key {k}')
        if k.startswith('@') and k != '@@locale':
            bad(f'{path}: metadata {k} belongs only in app_en.arb')


def strings_file(path, keys):
    if not os.path.exists(path):
        return bad(f'{path} missing')
    text = open(path, encoding='utf-8').read()
    found = dict(re.findall(r'^"((?:[^"\\]|\\.)+)"\s*=\s*"((?:[^"\\]|\\.)*)";\s*$', text, re.M))
    for k in keys:
        if not found.get(k):
            bad(f'{path}: {k} missing or empty')
    lines = [l for l in text.splitlines() if l.strip() and not l.strip().startswith('/*')]
    if len(lines) != len(keys):
        bad(f'{path}: {len(lines)} entries, expected {len(keys)} (check quotes and semicolons)')


def sections(path, names):
    text = open(path, encoding='utf-8').read()
    out = {}
    pattern = '|'.join(re.escape(n) for n in names)
    parts = re.split(rf'^({pattern})$', text, flags=re.M)
    for i in range(1, len(parts), 2):
        out[parts[i]] = parts[i + 1].strip()
    return out


def words(text):
    return {w for w in re.split(r'[\s,:&·/\-–—.!?()「」、。，：]+', text.lower()) if w}


def check_store(code):
    a = f'store/app_store_{code}.txt'
    g = f'store/google_play_{code}.txt'
    asec = ['NAME', 'SUBTITLE', 'KEYWORDS', 'PROMOTIONAL TEXT', 'SUBSCRIPTION DESCRIPTION', "WHAT'S NEW", 'DESCRIPTION']
    gsec = ['TITLE', 'SHORT DESCRIPTION', 'FULL DESCRIPTION']
    limits = {'NAME': 30, 'SUBTITLE': 30, 'KEYWORDS': 100, 'PROMOTIONAL TEXT': 170,
              'SUBSCRIPTION DESCRIPTION': 55, "WHAT'S NEW": 4000, 'DESCRIPTION': 4000,
              'TITLE': 30, 'SHORT DESCRIPTION': 80, 'FULL DESCRIPTION': 4000}
    for path, names in [(a, asec), (g, gsec)]:
        if not os.path.exists(path):
            bad(f'{path} missing')
            continue
        s = sections(path, names)
        for n in names:
            if not s.get(n):
                bad(f'{path}: section {n} missing or empty')
            elif len(s[n]) > limits[n]:
                bad(f'{path}: {n} is {len(s[n])} characters, limit {limits[n]}')
        if 'https://getworkout-prod.web.app/privacy' not in open(path).read():
            bad(f'{path}: privacy link missing')
    if os.path.exists(a):
        s = sections(a, asec)
        kw = s.get('KEYWORDS', '')
        if ', ' in kw or ' ,' in kw:
            bad(f'{a}: keywords are comma-separated without spaces')
        taken = words(s.get('NAME', '') + ' ' + s.get('SUBTITLE', ''))
        for item in kw.split(','):
            for w in words(item):
                if w in taken:
                    bad(f'{a}: keyword word "{w}" repeats the name or subtitle')


def check_ui(code):
    check_arb(code)
    strings_file(f'ios/Runner/{code}.lproj/InfoPlist.strings',
                 ['NSCameraUsageDescription', 'NSHealthShareUsageDescription', 'NSHealthUpdateUsageDescription'])
    strings_file(f'ios/RestTimer/{code}.lproj/Localizable.strings',
                 ['Shorten rest', 'Extend rest', 'Skip rest', 'Pause timed set', 'Resume timed set', 'Stop timed set'])
    src = json.load(open(f'{W}/src/programs.json'))
    path = f'{W}/{code}/programs.json'
    if not os.path.exists(path):
        bad(f'{path} missing')
    else:
        got = json.load(open(path))
        for pid in src:
            t = got.get(pid)
            if not isinstance(t, dict) or not t.get('name') or not t.get('summary'):
                bad(f'{path}: {pid} needs name and summary')
        for pid in got:
            if pid not in src:
                bad(f'{path}: unknown program {pid}')
    src = json.load(open(f'{W}/src/split_infos.json'))
    path = f'{W}/{code}/split_infos.json'
    if not os.path.exists(path):
        bad(f'{path} missing')
    else:
        got = json.load(open(path))
        for sid in src:
            if not isinstance(got.get(sid), str) or not got[sid].strip():
                bad(f'{path}: {sid} needs its info as a string')
    check_store(code)


def clean(s):
    return isinstance(s, str) and s and s.strip() == s and '  ' not in s


def check_ex(code, files):
    en_names = {}
    for f in glob.glob(f'{W}/src/exercises/*.json'):
        for eid, t in json.load(open(f)).items():
            en_names[t['name'].lower()] = eid
    for name in files:
        src = json.load(open(f'{W}/src/exercises/{name}.json'))
        path = f'{W}/{code}/exercises/{name}.json'
        if not os.path.exists(path):
            bad(f'{path} missing')
            continue
        try:
            got = json.load(open(path))
        except Exception as e:
            bad(f'{path} is not JSON: {e}')
            continue
        for eid, en in src.items():
            t = got.get(eid)
            where = f'{path} [{eid}]'
            if not isinstance(t, dict):
                bad(f'{where} missing')
                continue
            if t.get('name') != en['name']:
                bad(f'{where}: name must stay the English "{en["name"]}"')
            al = t.get('aliases', [])
            if al[:len(en['aliases'])] != en['aliases']:
                bad(f'{where}: aliases must start with the English ones {en["aliases"]}')
            if len(al) > 8:
                bad(f'{where}: {len(al)} aliases, at most 8')
            if len({a.lower() for a in al}) != len(al):
                bad(f'{where}: duplicate aliases')
            if any(a.lower() == en['name'].lower() for a in al):
                bad(f'{where}: an alias repeats the name')
            for a in al[len(en['aliases']):]:
                if not clean(a):
                    bad(f'{where}: alias "{a}" empty or stray spaces')
                elif a.lower() in en_names:
                    bad(f'{where}: alias "{a}" is the name of {en_names[a.lower()]}')
            for key in ['setup', 'execution', 'mistakes', 'cues']:
                v = t.get(key)
                if not isinstance(v, list) or len(v) != len(en[key]):
                    bad(f'{where}: {key} must have {len(en[key])} lines like the English')
                    continue
                for line in v:
                    if not clean(line):
                        bad(f'{where}: {key} line empty or stray spaces: "{line}"')
                if len(set(v)) != len(v):
                    bad(f'{where}: {key} has duplicates')
            if ('safety' in en) != ('safety' in t):
                bad(f'{where}: safety must be present exactly when the English has it')
            elif 'safety' in t and not clean(t['safety']):
                bad(f'{where}: safety empty or stray spaces')
            extra = set(t) - {'name', 'aliases', 'setup', 'execution', 'mistakes', 'cues', 'safety'}
            if extra:
                bad(f'{where}: unknown fields {sorted(extra)}')
        for eid in got:
            if eid not in src:
                bad(f'{path}: unknown exercise {eid}')


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    code, part = sys.argv[1], sys.argv[2]
    if part == 'ui':
        check_ui(code)
    elif part == 'ex1':
        check_ex(code, PART1)
    elif part == 'ex2':
        check_ex(code, PART2)
    else:
        sys.exit(__doc__)
    for p in problems:
        print(p)
    print('OK' if not problems else f'{len(problems)} problems')
    sys.exit(1 if problems else 0)


main()
