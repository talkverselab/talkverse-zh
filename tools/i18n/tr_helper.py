#!/usr/bin/env python3
"""번역 담당용 도우미 — 키를 직접 타이핑하지 않게 번호로 짝짓는다.

  python3 tools/i18n/tr_helper.py dump [시작 끝]          # 번호\\t한국어\\t영어(있으면) — 줄바꿈은 \\n 으로 보임
  python3 tools/i18n/tr_helper.py missing <코드>           # 그 언어 번역 원고에 아직 없는 번호만
  python3 tools/i18n/tr_helper.py merge <코드> <파일>      # 파일 = 「번호\\t번역」 줄들(줄바꿈은 \\n 으로 적음) → data/i18n/tr/<코드>.json 에 더함
  python3 tools/i18n/tr_helper.py check <코드>             # 스스로 검사: 빠진 키·자리표·한글 남음
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))
KEYS, EN = SRC['keys'], SRC['en']
HAN = re.compile('[가-힣]')
PH = re.compile(r'\{\d+\}')
esc = lambda s: s.replace('\\', '\\\\').replace('\n', '\\n').replace('\t', '\\t')
unesc = lambda s: re.sub(r'\\(.)', lambda m: {'n': '\n', 't': '\t'}.get(m.group(1), m.group(1)), s)
path = lambda c: ROOT / f'data/i18n/tr/{c}.json'
load = lambda c: json.loads(path(c).read_text(encoding='utf-8'))['s'] if path(c).exists() else {}


def check(code):
    d = load(code)
    miss = [i for i, k in enumerate(KEYS) if k not in d]
    ph = [i for i, k in enumerate(KEYS) if d.get(k) and sorted(PH.findall(k)) != sorted(PH.findall(d[k]))]
    han = [i for i, k in enumerate(KEYS) if d.get(k) and HAN.search(d[k])]
    empty = sum(1 for k in KEYS if k in d and not d[k])
    print(f'{code}: 전체 {len(KEYS)} · 번역 {sum(1 for k in KEYS if d.get(k))} · 빈 값 {empty} · 빠짐 {len(miss)} · 자리표 어긋남 {len(ph)} · 한글 남음 {len(han)}')
    for name, l in (('빠짐', miss), ('자리표', ph), ('한글', han)):
        if l: print(f'  {name}: {l[:40]}')
    return not (miss or ph or han)


def main():
    cmd = sys.argv[1]
    if cmd == 'dump':
        a, b = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, len(KEYS))
        for i in range(a, min(b, len(KEYS))):
            print(f'{i}\t{esc(KEYS[i])}\t{esc(EN.get(KEYS[i], ""))}')
    elif cmd == 'missing':
        d = load(sys.argv[2])
        for i, k in enumerate(KEYS):
            if k not in d: print(f'{i}\t{esc(k)}\t{esc(EN.get(k, ""))}')
    elif cmd == 'merge':
        code = sys.argv[2]; d = load(code); n = 0
        for line in Path(sys.argv[3]).read_text(encoding='utf-8').splitlines():
            if '\t' not in line: continue
            i, v = line.split('\t', 1)
            if not i.strip().isdigit() or int(i) >= len(KEYS): continue
            d[KEYS[int(i)]] = unesc(v.strip()); n += 1
        path(code).parent.mkdir(parents=True, exist_ok=True)
        path(code).write_text(json.dumps({'s': d}, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
        print(f'{code}: {n}줄 더함'); check(code)
    elif cmd == 'check':
        sys.exit(0 if check(sys.argv[2]) else 1)


if __name__ == '__main__':
    main()
