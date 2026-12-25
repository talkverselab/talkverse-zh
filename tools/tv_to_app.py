#!/usr/bin/env python3
"""「토크버스 필수 회화」 밑글(data/newdlg/TV/tv_0N.json) → 앱 편 파일 assets/data/dialogues/R1/life/tv_0N.json.
  python3 tools/tv_to_app.py [--show]     뒤에 ~/.venvs/zh/bin/python tools/add_lemmas.py <만든 파일…> 로 낱말 칩을 채운다.
· 편 파일의 "series" 가 태그 — 앱이 이것만 보고 회화 목록 맨 위 묶음 줄과 「★ 필수」 뱃지를 붙인다(코드에 편 id 를 박지 않음).
· 장면 그림이 올 때까지 "draft": true 로 숨긴다. 그림이 오면 --show 로 다시 만들어 tools/script_publish.py --publish (새 빌드 불필요)."""
import glob, json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
EMOJI = {'tv_01': '🔢', 'tv_02': '⏰', 'tv_03': '📅', 'tv_04': '💰', 'tv_05': '🏠', 'tv_06': '🎵', 'tv_07': '📚', 'tv_08': '🍚', 'tv_09': '⛰️', 'tv_10': '🙋'}
show = '--show' in sys.argv
for f in sorted(glob.glob(str(ROOT / 'data/newdlg/TV/tv_*.json'))):
    e = json.load(open(f, encoding='utf-8')); p = ROOT / f"assets/data/dialogues/R1/life/{e['id']}.json"
    old = {t['num']: t for t in json.load(open(p, encoding='utf-8'))['turns']} if p.exists() else {}
    out = {'id': e['id'], 'written_by': 'c', 'free': True, **({} if show else {'draft': True}), 'series': e['series'], **({'level': e['level']} if e['level'] != 'L1' else {}), 'region': 'R1', 'island': 'life',
           'kind': 'chat' if e['register'] == 'chat' else 'short', 'title': e['title'], 'emoji': EMOJI.get(e['id'], '⭐'), 'scene': e['scene'], 'goal': e['goal'],
           'speakers': e['speakers'], 'learner_gender': 'M', 'register': e['register'], 'twist': len(e['turns']),
           'expressions': [k['zh'] for k in e['keys']], 'key_notes': e['keys'], 'dictation': [], 'variant': 'north',
           'turns': [{'num': t['num'], 'speaker': t['speaker'], 'zh': t['zh'], 'pinyin': t['pinyin'], 'ko': t['ko'], 'en': t['en'], 'emotion': t['emotion'],
                      **({'lemmas': old[t['num']]['lemmas']} if old.get(t['num'], {}).get('zh') == t['zh'] and 'lemmas' in old[t['num']] else {})} for t in e['turns']]}
    p.write_text(json.dumps(out, ensure_ascii=False, indent=1) + '\n', encoding='utf-8'); print(p.relative_to(ROOT))
