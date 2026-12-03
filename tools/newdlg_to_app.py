#!/usr/bin/env python3
"""확정한 새 회화(data/review/new_dialogues/l*_new_*.json)를 앱 편 파일로 — assets/data/dialogues/R<n>/<주제>/<id>.json.
  python3 tools/newdlg_to_app.py     뒤에 ~/.venvs/zh/bin/python tools/add_lemmas.py <만든 파일…> 로 낱말 칩을 채운다.
· 구간 L1·L2·L3 → R1·R2·R3, 주제는 다섯 갈래(travel life love friends work)로 모은다. id = r<n>_<주제>_n<번호>(구간 안 차례).
· {name} 은 대사에서는 그대로(앱이 이름으로 채움), 장면 설명에서는 「학습자」로(앱이 이름·조사를 맞춤).
· 핵심 표현 keys → expressions(중국어) + key_notes(뜻·쓰는 때), 받아쓰기 줄 dictation 은 그대로 싣는다. 한글 독음 rd 는 비워 둔다(앱이 병음에서 만든다).
· 무료: L1 은 앞 17편에 free(전체의 절반이 되게), L2·L3 는 옛 다섯 편 그대로라 새 편은 이용권.
· 대응표 data/review/new_dialogues/_app_ids.json {밑글 id: 앱 id}."""
import glob, json, os, re
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]; D = ROOT / 'data/review/new_dialogues'
PART = {'친구·문화': 'friends', '친구': 'friends', '인사·만남': 'friends', '연애': 'love', '생활': 'life', '쇼핑·맛집': 'life', '취미·관심': 'life',
        '여행': 'travel', '일·공부': 'work', '학교·직장': 'work'}
EMO = {'friends': '👋', 'love': '💗', 'life': '🏠', 'travel': '✈️', 'work': '💼'}
FREE_L1 = 17   # 무료 범위 「L1 절반」 — 옛 91편 중 48 + 새 39편 중 앞 17 = 65/130
ids, n, made = {}, {}, []
for f in sorted(glob.glob(str(D / 'l*_new_*.json'))):
    e = json.load(open(f, encoding='utf-8')); r = 'R' + e['level'][1]; isl = PART[e['part']]
    n[r] = n.get(r, 0) + 1; i = f"{r.lower()}_{isl}_n{n[r]:02d}"; ids[e['id']] = i
    out = {'id': i, 'written_by': e.get('written_by', 'c'), **({'free': True} if r == 'R1' and n[r] <= FREE_L1 else {}), 'region': r, 'island': isl, 'kind': 'chat' if e['register'] == 'chat' else 'long',
           'title': e['title'], 'emoji': EMO[isl], 'scene': e['scene'].replace('{name}', '학습자'),
           'speakers': {k: re.sub(r'\(.*\)$', '', v) for k, v in e['speakers'].items()}, 'learner_gender': e['learner_gender'], 'register': e['register'],
           'twist': 0, 'expressions': [k['zh'] for k in e.get('keys', [])], 'key_notes': e.get('keys', []), 'dictation': e.get('dictation', []), 'variant': 'north',
           'turns': [{'num': t['num'], 'speaker': t['speaker'], 'zh': t['zh'], 'pinyin': t['pinyin'], 'ko': t['ko'], 'emotion': t.get('emotion', 'neutral')} for t in e['turns']]}
    p = ROOT / f'assets/data/dialogues/{r}/{isl}/{i}.json'; p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n', encoding='utf-8'); made.append(str(p.relative_to(ROOT)))
(D / '_app_ids.json').write_text(json.dumps(ids, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
print(len(made), '편', sorted({os.path.dirname(m) for m in made}))
