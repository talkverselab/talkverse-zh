#!/usr/bin/env python3
"""uk 의 화면 문구 번역표(~/talkverse/_shared/menu)를 data/i18n/tr/<code>.json 에 맞춘다: shared 먼저, app/zh 가 우선.
값이 "" 인 문구와 표에 없는 문구는 지금 번역 그대로. 자리표·줄바꿈 수가 원문과 다르거나 한글이 남는 값은 넣지 않고 알려 준다.
  python3 tools/i18n/apply_menu.py   → 뒤에 pack_ui.py"""
import json, os, re
M = os.path.expanduser('~/talkverse/_shared/menu')
keys = json.load(open('data/i18n/ui_src.json', encoding='utf-8'))['keys']
CODES = 'en ja vi th id ms fil my km lo hi uz kk mn es pt de fr it nl'.split()   # 가르치는 말(중국어 간체·번체) 화면은 표에서 가져오지 않음
KEEP = {'그림 준비 중'}  # 공용 표의 영어가 「Pictures coming soon」(곧 나옴)이라 내려받기 화면 뜻과 다름 — uk 가 표를 고치면 비운다(12-08)   # 표의 뜻이 이 앱과 다른 문구가 생기면 여기에 넣고 uk 에 알린다
ph = lambda s: sorted(re.findall(r'\{\d+\}', s))
bad = []
for c in CODES:
    t = {}
    for p in (f'{M}/shared/{c}.json', f'{M}/app/zh/{c}.json'):
        d = json.load(open(p, encoding='utf-8')); t.update(d.get('s', d))
    q = f'data/i18n/tr/{c}.json'; cur = json.load(open(q, encoding='utf-8'))['s']
    n = empty = miss = 0
    for k in keys:
        if k not in t: miss += 1; continue
        if k in KEEP: continue
        v = t[k]
        if not v: empty += 1; continue
        old = cur.get(k, '')
        if old[:1] == ' ' and v[:1] != ' ': v = ' ' + v   # 숫자 뒤에 붙는 단위의 앞 공백
        why = '자리표' if ph(v) != ph(k) else '줄바꿈' if v.count('\n') != k.count('\n') else '한글' if re.search('[가-힣]', v) else ''
        if why: bad.append((c, why, k, v)); continue
        if old != v: cur[k] = v; n += 1
    json.dump({'s': cur}, open(q, 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
    print(f'{c}: 바꿈 {n} · 비운 값 {empty} · 표에 없음 {miss} · 번역 {sum(k in cur for k in keys)}/{len(keys)}')
print('안 넣은 것', len(bad))
for b in bad[:40]: print(' ', b)
t = json.load(open(f'{M}/app/zh/en.json', encoding='utf-8')); t = {**json.load(open(f'{M}/shared/en.json', encoding='utf-8')), **t}
print('표에 없는 문구', [k for k in keys if k not in t]); print('비운 문구', [k for k in keys if t.get(k) == ''])
