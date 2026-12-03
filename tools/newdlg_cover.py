#!/usr/bin/env python3
"""새 회화의 절벽구간 낱말 커버률 — 구간 낱말 중 회화(본문 zh)에 나온 수 ÷ 구간 낱말 수.
  ~/.venvs/zh/bin/python tools/newdlg_cover.py [--missing 구간]   → 표 + data/review/new_dialogues/_cover.json
낱말 세기: jieba 분절 + 목록 낱말이 문장에 글자 그대로 들어 있으면 나온 것으로 본다(분절기가 묶어 버린 上来·里面 속 한 글자 낱말 포함)."""
import csv, glob, json, re, sys
from pathlib import Path
import jieba; jieba.setLogLevel(60)
ROOT = Path(__file__).resolve().parents[1]; D = ROOT / 'data/review/new_dialogues'
W = [w for w in csv.DictReader(open(ROOT / 'data/review/cliff_words_zh.csv', encoding='utf-8-sig')) if w['status'] == '학습']
SEC = ['L0A', 'L0B', 'L1', 'L2', 'L3', 'L4']
eps = [json.load(open(f, encoding='utf-8')) for f in sorted(glob.glob(str(D / 'l*_new_*.json')))]
text = {lv: ''.join(t['zh'] for e in eps if e['level'] == lv for t in e['turns']) for lv in ('L1', 'L2', 'L3')}
allt = ''.join(text.values()); toks = set(jieba.lcut(allt))
seen = lambda w: w in toks or w in allt
out = {'episodes': {lv: sum(e['level'] == lv for e in eps) for lv in text}, 'sections': []}
for s in SEC:
    ws = [w['word'] for w in W if w['level'] == s]; hit = [w for w in ws if seen(w)]; strict = [w for w in ws if w in toks]
    out['sections'].append({'section': s, 'words': len(ws), 'seen': len(hit), 'pct': round(100 * len(hit) / len(ws), 1), 'seen_strict': len(strict), 'pct_strict': round(100 * len(strict) / len(ws), 1)})
    print(f"{s}\t{len(ws)}\t글자 포함 {len(hit)} {100 * len(hit) / len(ws):.1f}%\t낱말 단위 {len(strict)} {100 * len(strict) / len(ws):.1f}%")
    if '--missing' in sys.argv and sys.argv[sys.argv.index('--missing') + 1] == s:
        print(' '.join(w for w in ws if not seen(w)))
json.dump(out, open(D / '_cover.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
