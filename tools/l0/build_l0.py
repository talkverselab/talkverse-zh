#!/usr/bin/env python3
"""L0 「자주 쓰는 문장」 자료 만들기: tools/l0/l0_src.txt → assets/data/sentences/zh_l0_sentences.json, 그리고 L0 낱말 커버를 잰다.
  ~/.venvs/zh/bin/python tools/l0/build_l0.py
원칙(사용자 12-02): 화자가 정말 많이 쓰는 문장 · 길이에 얽매이지 않음 · L0 낱말이 여러 문장에 겹쳐도 됨. 하루 20문장."""
import csv, json, os, re, collections
import jieba
jieba.setLogLevel(60)
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
HAN = re.compile(r'[一-鿿]')
rows = [l.strip().split('|') for l in open('tools/l0/l0_src.txt', encoding='utf-8') if l.strip() and not l.startswith('#')]
assert all(len(r) == 3 for r in rows), [r for r in rows if len(r) != 3]
dup = [k for k, v in collections.Counter(r[0] for r in rows).items() if v > 1]
assert not dup, dup
out = {'written_by': 'c', '_meta': 'L0 자주 쓰는 문장 — 하루 20문장. 원고 tools/l0/l0_src.txt(자체 작성 2026-12-02), 만들기 tools/l0/build_l0.py. id 는 다시 매기지 않는다(음성 파일 이름).',
       'sets': [{'id': 'l0', 'title': '자주 쓰는 문장', 'sentences': [{'id': f's{i + 1:03d}', 'zh': z, 'pinyin': p, 'ko': k} for i, (z, p, k) in enumerate(rows)]}]}
os.makedirs('assets/data/sentences', exist_ok=True)
with open('assets/data/sentences/zh_l0_sentences.json', 'w', encoding='utf-8') as f:
    json.dump(out, f, ensure_ascii=False, indent=1); f.write('\n')
lv = {x['word']: x['level'] for x in csv.DictReader(open('data/review/cliff_words_zh.csv', encoding='utf-8-sig')) if x['status'] == '학습'}
seen = {w for r in rows for w in jieba.lcut(r[0]) if HAN.search(w)}
l0 = [w for w, l in lv.items() if l == 'L0']
print(f'문장 {len(rows)}개 · {len(rows) // 20}일 · L0 낱말 {sum(w in seen for w in l0)}/{len(l0)} ({sum(w in seen for w in l0) / len(l0) * 100:.0f}%) · 빠진 {[w for w in l0 if w not in seen]}')
