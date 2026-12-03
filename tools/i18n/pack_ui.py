#!/usr/bin/env python3
"""화면 문구 번역 묶음 만들기 — data/i18n/tr/<코드>.json(번역 원고) → assets/data/i18n/<코드>.json(앱·서버 원고).

  python3 tools/i18n/pack_ui.py

검사: 원본(data/i18n/ui_src.json)에 없는 키는 버리고, 자리표가 원문과 다른 것·한글이 남은 것·빈 값은 뺀다(앱에서는 영어, 없으면 한국어로 나온다).
앱 안 사전이 있는 en·ja·zh 는 앱 안 사전과 같은 값을 빼고 다른 것만 싣는다(묶음이 사전을 덮는다).
묶음 형식 {"s": {한국어: 번역}}.
"""
import glob
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣]')
PH = re.compile(r'\{\d+\}')


def main():
    src = json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))
    builtin = json.loads((ROOT / 'data/i18n/builtin.json').read_text(encoding='utf-8'))
    K = set(src['keys'])
    out_dir = ROOT / 'assets/data/i18n'
    out_dir.mkdir(parents=True, exist_ok=True)
    for p in sorted(glob.glob(str(ROOT / 'data/i18n/tr/*.json'))):
        code = Path(p).stem
        d = json.loads(Path(p).read_text(encoding='utf-8')).get('s', {})
        base = builtin.get(code, {})
        s, bad, han = {}, 0, 0
        for k, v in d.items():
            if k not in K or not v or v == k or base.get(k) == v: continue
            if sorted(PH.findall(k)) != sorted(PH.findall(v)): bad += 1; continue
            if HAN.search(v): han += 1; continue
            s[k] = v
        (out_dir / f'{code}.json').write_text(json.dumps({'s': s}, ensure_ascii=False, separators=(',', ':'), sort_keys=True) + '\n', encoding='utf-8')
        have = sum(1 for k in K if k in s or k in base)
        print(f'{code}: 묶음 {len(s)} · 앱 안 사전 포함 {have}/{len(K)} · 자리표 어긋나 뺌 {bad} · 한글 남아 뺌 {han}')


if __name__ == '__main__':
    main()
