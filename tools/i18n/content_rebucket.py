#!/usr/bin/env python3
"""묶음 번호가 바뀐 뒤 이미 있는 번역을 새 번호 자리로 옮긴다 — python3 tools/i18n/content_rebucket.py

extract_content.py 가 끝에 부른다. 새 글이 끼면 묶음(c001…) 경계가 밀려, 번역이 다른 번호 파일에 있는 줄이 「없음」으로 세어지고
다시 번역된다(2026-12-25 에 언어마다 약 1,300줄을 헛되이 다시 옮긴 까닭). 한국어 열쇠는 전체에서 하나뿐이라 열쇠로만 찾는다.
지금 원문에 없는 옛 줄은 old.json 에 남긴다(이미 깔린 앱이 옛 글을 들고 있을 수 있어 서버 묶음에서 빼지 않음)."""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]


def dump(p, d): p.write_text(json.dumps(d, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')


def main():
    ch = {p.stem: [r['ko'] for r in json.loads(p.read_text(encoding='utf-8'))] for p in sorted((ROOT / 'data/i18n/content_chunks').glob('c*.json'))}
    for d in sorted((ROOT / 'data/i18n/content_tr').iterdir()):
        if not d.is_dir(): continue
        have, clash = {}, 0
        for p in sorted(d.glob('*.json')):
            for k, v in json.loads(p.read_text(encoding='utf-8')).items():
                clash += k in have and have[k] != v
                have[k] = v
        if clash: raise SystemExit(f'{d.name}: 같은 열쇠에 번역이 둘인 줄 {clash} — 어느 쪽을 쓸지 먼저 정할 것(아무것도 안 바꿈)')
        used = set()
        for c, kos in ch.items():
            dump(d / f'{c}.json', {k: have[k] for k in kos if k in have}); used.update(kos)
        dump(d / 'old.json', {k: v for k, v in have.items() if k not in used})
        for p in d.glob('c*.json'):
            if p.stem not in ch: p.unlink()   # 내용은 위에서 새 번호나 old.json 으로 옮겼다


if __name__ == '__main__':
    main()
