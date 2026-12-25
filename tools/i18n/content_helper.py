#!/usr/bin/env python3
"""뜻풀이 번역 도우미(번역 담당용) — 키를 타이핑하지 않고 번호로 짝짓는다.

  python3 tools/i18n/content_helper.py dump c001            # 「번호<TAB>한국어<TAB>중국어」 (줄바꿈은 \\n)
  python3 tools/i18n/content_helper.py merge en c001 <파일>  # 「번호<TAB>번역」 줄 파일 → data/i18n/content_tr/en/c001.json
  python3 tools/i18n/content_helper.py todo en c001             # 아직 번역이 없는 줄만
  python3 tools/i18n/content_helper.py check en c001        # 빠짐·한글 남음·자리표 어긋남
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]')
PH = re.compile(r'\{[^{}]*\}')


def phs(x):
    # {낱말|번호} 색칠 표시는 안의 낱말이 번역되므로 번호만 견준다
    return sorted('|' + m.rsplit('|', 1)[1] if '|' in m else m for m in PH.findall(x))


def rows(c): return json.loads((ROOT / f'data/i18n/content_chunks/{c}.json').read_text(encoding='utf-8'))


def out(code, c): return ROOT / f'data/i18n/content_tr/{code}/{c}.json'


def main():
    cmd = sys.argv[1]
    if cmd == 'dump':
        for i, r in enumerate(rows(sys.argv[2])):
            print(f"{i}\t{r['ko']}\t{r.get('zh', '')}".replace('\n', '\\n'))
    elif cmd == 'todo':  # todo <코드> c001 — 아직 번역이 없는 줄만
        code, c = sys.argv[2:4]; p = out(code, c); d = json.loads(p.read_text(encoding='utf-8')) if p.exists() else {}
        for i, r in enumerate(rows(c)):
            if r['ko'] not in d: print('\t'.join([str(i), r['ko'].replace('\n', '\\n'), r.get('zh', '').replace('\n', '\\n')]))
    elif cmd == 'merge':
        code, c, f = sys.argv[2:5]
        rs = rows(c); p = out(code, c); p.parent.mkdir(parents=True, exist_ok=True)
        d = json.loads(p.read_text(encoding='utf-8')) if p.exists() else {}
        for line in Path(f).read_text(encoding='utf-8').splitlines():
            if '\t' not in line: continue
            n, tr = line.split('\t', 1)
            if n.strip().isdigit() and int(n) < len(rs):
                k, tr = rs[int(n)]['ko'], tr.replace('\\n', '\n').strip()
                if '|' in k and '{' not in k: tr = tr.removeprefix(k.split('|', 1)[0] + '|').strip()   # 「公司|회사」 → 「公司|company」로 온 답에서 낱말을 뗀다
                d[k] = tr
        p.write_text(json.dumps(d, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
        print(f'{code}/{c}: {len(d)}/{len(rs)}')
    if cmd in ('check', 'merge'):
        code, c = sys.argv[2:4]
        rs = rows(c); p = out(code, c); d = json.loads(p.read_text(encoding='utf-8')) if p.exists() else {}
        miss = [i for i, r in enumerate(rs) if r['ko'] not in d]
        han = [i for i, r in enumerate(rs) if HAN.search(d.get(r['ko'], ''))]
        ph = [i for i, r in enumerate(rs) if d.get(r['ko']) and phs(r['ko']) != phs(d[r['ko']])]
        print(f'{code}/{c}: 전체 {len(rs)} · 빠짐 {len(miss)} {miss[:15]} · 한글 남음 {len(han)} {han[:15]} · 자리표 어긋남 {len(ph)} {ph[:15]}')


if __name__ == '__main__':
    main()
