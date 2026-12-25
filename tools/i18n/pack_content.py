#!/usr/bin/env python3
"""학습 자료 뜻풀이 번역 원고 → 서버 묶음.

  python3 tools/i18n/pack_content.py            # 묶음만 만들어 수를 본다(build/i18n_content/<코드>.json)
  python3 tools/i18n/pack_content.py --upload   # 서버 script/zh/i18n_content/<코드>.json 에 올린다

원고 = data/i18n/content_tr/<코드>/c*.json {한국어: 번역}. 앱(lib/core/l10n.dart)은 고른 언어의 묶음만 받아
화면 문구 묶음 뒤에서 찾는다. 그래서 화면 문구와 같은 키는 뺀다(화면 문구가 이긴다).
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PH = re.compile(r'\{[^{}]*\}')


def phs(x):
    # {낱말|번호} 색칠 표시는 안의 낱말이 번역되므로 번호만 견준다
    return sorted('|' + m.rsplit('|', 1)[1] if '|' in m else m for m in PH.findall(x))


def main():
    ui = set(json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))['keys'])
    src = set()
    for p in (ROOT / 'data/i18n/content_src').glob('*.json'):
        src |= {r['ko'] for r in json.loads(p.read_text(encoding='utf-8')) if len(r['ko'].strip()) > 1}
    out_dir = ROOT / 'build/i18n_content'
    out_dir.mkdir(parents=True, exist_ok=True)
    for d in sorted((ROOT / 'data/i18n/content_tr').iterdir()):
        if not d.is_dir(): continue
        s, empty, han, ph = {}, 0, 0, 0
        for p in sorted(d.glob('*.json')):
            for ko, tr in json.loads(p.read_text(encoding='utf-8')).items():
                if ko in ui or len(ko.strip()) == 1: continue  # 한 음절 = 한국 한자음(소리) — 옮기지 않는다
                if not tr: empty += 1; continue
                if '|' in ko and '{' not in ko: tr = tr.removeprefix(ko.split('|', 1)[0] + '|').strip()   # 「公司|회사」 → 「公司|company」로 온 번역에서 낱말을 뗀다
                if HAN.search(tr): han += 1; continue
                if phs(ko) != phs(tr): ph += 1; continue
                s[ko] = tr
        f = out_dir / f'{d.name}.json'
        f.write_text(json.dumps({'s': s}, ensure_ascii=False, separators=(',', ':')), encoding='utf-8')
        print(f'{d.name}: 문장 {len(s)}/{len(src)} · 빠짐 {len(src - set(s))} · 빈 값 {empty} · 한글 남아 뺌 {han} · 자리표 달라 뺌 {ph} · {f.stat().st_size // 1024}KB')
        if '--upload' in sys.argv:
            r = subprocess.run(['npx', '-y', 'wrangler@4', 'r2', 'object', 'put', f'talkverse-art/script/zh/i18n_content/{d.name}.json', '--file', str(f),
                                '--content-type', 'application/json; charset=utf-8', '--remote'], cwd=ROOT, capture_output=True, text=True)
            if r.returncode != 0: sys.exit(f'올리기 실패 {d.name}\n{r.stdout[-300:]}{r.stderr[-300:]}')
            print('  올림')


if __name__ == '__main__':
    main()
