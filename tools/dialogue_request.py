#!/usr/bin/env python3
"""새 회화 요청문 만들기(편마다 하나) — 틀 tools/prompts/dialogue_common.md + 레벨 tools/prompts/dialogue_l{1,2,3}.md.
  python3 tools/dialogue_request.py <편 명세.json>...   → data/review/<편id>_write_prompt.md
명세 한 편: {"id": "l1_chat_001", "level": "L1", "title": "상황 제목", "scene": "누가·어디서·무슨 일", "speakers": {"A": "{name}", "B": "小丽(언어교류 앱에서 만난 친구)"},
            "register": "chat|casual|polite|mixed"}  — 파일 하나에 편 하나 또는 편 목록.
낱말 목록 = data/review/cliff_words_zh.csv 의 「학습」 낱말 중 그 레벨까지 누적."""
import csv, json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]; P = ROOT / 'tools/prompts'
REG = {'casual': '친구·연인 사이 반말', 'chat': '채팅(반말·줄임말)', 'polite': '처음 보는 사이·가게(존댓말)', 'mixed': '처음엔 존댓말, 가까워지며 반말'}
UPTO = {'L1': ['L0A', 'L0B', 'L1'], 'L2': ['L0A', 'L0B', 'L1', 'L2'], 'L3': ['L0A', 'L0B', 'L1', 'L2', 'L3']}
block = lambda name: re.search(r'```\n(.*?)```', (P / name).read_text(encoding='utf-8'), re.S).group(1)
TPL = block('dialogue_common.md')
WORDS = list(csv.DictReader(open(ROOT / 'data/review/cliff_words_zh.csv', encoding='utf-8-sig')))


def build(e):
    lv = e['level']; conf = dict(l.split(': ', 1) for l in block(f'dialogue_{lv.lower()}.md').strip().splitlines())
    vocab = [w['word'] for w in WORDS if w['status'] == '학습' and w['level'] in UPTO[lv]]
    roles = ' / '.join(f"{k} = {'학습자(20대, 이름 변수 {name})' if v == '{name}' else v}" for k, v in e['speakers'].items())
    t = TPL
    for k, v in {'code': f"ZW-{e['id']}", 'title': e['title'], 'scene': e['scene'], 'roles': roles, 'register': REG.get(e.get('register'), e.get('register', '')),
                 'vocab_n': str(len(vocab)), 'vocab': ' '.join(vocab), **conf}.items():
        t = t.replace('{' + k + '}', v)
    return t.replace('{{name}}', '{name}')


for f in sys.argv[1:]:
    d = json.load(open(f, encoding='utf-8'))
    for e in (d if isinstance(d, list) else [d]):
        out = ROOT / f"data/review/{e['id']}_write_prompt.md"; out.write_text(build(e), encoding='utf-8'); print(out)
