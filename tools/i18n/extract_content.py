#!/usr/bin/env python3
"""학습 자료 뜻풀이 뽑기 — 앱에 싣는 자료(pubspec 의 assets/data·커리큘럼)의 한국어 뜻풀이·설명을
번역 원본 `data/i18n/content_src/<갈래>.json` 과 번역 묶음 `data/i18n/content_chunks/c<번호>.json` 으로.

  python3 tools/i18n/extract_content.py

· 갈래 차례 = 배우는 차례(L0 문장 → 문법 → 성조 → 한자 → 낱말 → 커리큘럼 → 회화). 앞 갈래에 나온 문장은 뒤에서 뺀다.
· 한글 독음(rd)·도구 메모(_meta)·낱말 칩(lemmas)·꼬리표(tags)는 뽑지 않는다. 화면 문구(ui_src)와 같은 것도 뺀다.
· 항목 = {"ko": 한국어, "zh": 같은 칸의 중국어(있으면 — 번역할 때 뜻을 잡는 데 쓴다)}.
· 번역 원고 data/i18n/content_tr/<코드>/c<번호>.json {한국어: 번역} → tools/i18n/pack_content.py 가 서버 묶음으로.
"""
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣]')
CJK = re.compile('[一-鿿]')
SKIP = {'rd', 'rd_n', 'rd_f', 'read', 'reading', '_meta', 'lemmas', 'tags', 'x', 'id', 'emotion', 'speaker_label_rd'}
CTX = ('zh', 'hanzi', 'char', 'word', 'text', 'simp', 'q', 'a', 'example', 'ex')
AREAS = ['sentences', 'grammar', 'tone_drill', 'topics', 'hanzi', 'vocab', 'freq', 'curriculum', 'dialogues']
CHUNK = 350
# 한국어 뜻의 글자가 다른 낱말과 같아 그 낱말의 번역이 나오던 것(桥 다리 → leg, 市场 시장 → mayor) — 「낱말|뜻」 열쇠로 갈라 싣는다(2026-12-26).
# 새 낱말을 넣을 때 같은 뜻 글자가 이미 다른 말로 쓰이면 여기에 더한다.
SPLIT = [('市场', '시장'), ('桥', '다리'), ('距离', '거리'), ('苦', '쓰다'), ('票价', '가격'),
         ('窗', '창 창'), ('瓶', '병 병'), ('限', '한할 한'), ('敲', '두드릴 고'), ('挣', '다툴 쟁'), ('倡', '부를 창'), ('份', '나눌 분'),
         ('返', '돌이킬 반'), ('辑', '모을 집'), ('押', '누를 압'), ('豫', '미리 예'), ('厘', '다스릴 리'), ('恭喜', '축하하다'), ('周到', '세심하다·꼼꼼하다')]


def walk(o, out):
    if isinstance(o, dict):
        ctx = next((o[k] for k in CTX if isinstance(o.get(k), str) and CJK.search(o[k]) and not HAN.search(o[k])), '')
        for k, v in o.items():
            if k in SKIP: continue
            if isinstance(v, str):
                if HAN.search(v): out.append((v, ctx))
            else:
                walk(v, out)
    elif isinstance(o, list):
        for v in o:
            if isinstance(v, str):
                if HAN.search(v): out.append((v, ''))
            else:
                walk(v, out)


def bundled():
    """pubspec 에 실린 json 파일(폴더는 바로 아래 것만 — 플러터 규칙)."""
    files = []
    for m in re.finditer(r'^\s+- (assets/[^\s#]+)', (ROOT / 'pubspec.yaml').read_text(encoding='utf-8'), re.M):
        p = ROOT / m.group(1)
        if p.is_dir(): files += sorted(p.glob('*.json'))
        elif p.suffix == '.json' and p.exists(): files.append(p)
    return [p for p in files if '/i18n/' not in str(p) and p.name not in ('script_rev.json', 'version.json', 'audio_manifest.json')]


def area_of(p):
    rel = p.relative_to(ROOT / 'assets').parts
    if rel[0] != 'data': return 'curriculum'
    return rel[1].replace('.json', '')


def main():
    ui = set(json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))['keys'])
    by = {a: [] for a in AREAS}
    for p in bundled():
        walk(json.loads(p.read_text(encoding='utf-8')), by.setdefault(area_of(p), []))
    seen, rows_all = set(ui), []
    # 한자 훈음(「윗 상」)은 한자 없이 넘기면 틀리게 옮겨진다 — 훈음 표(hanzi_ko.json)에서 한자를 찾아 붙인다(2026-12-08)
    hun = {}
    try:
        for h, v in json.loads((ROOT / 'assets/data/hanzi/hanzi_ko.json').read_text(encoding='utf-8')).items():
            if h != '_meta': hun.setdefault(v, []).append(h)
    except Exception:
        pass
    dst = ROOT / 'data/i18n/content_src'
    dst.mkdir(parents=True, exist_ok=True)
    for a, out in by.items():
        rows = []
        for ko, zh in out:
            if ko in seen or len(ko.strip()) == 1: continue  # 한 음절 = 한국 한자음(소리)
            if not zh and ko in hun: zh = ' / '.join(hun[ko])
            seen.add(ko); rows.append({'ko': ko, 'zh': zh} if zh else {'ko': ko})
        (dst / f'{a}.json').write_text(json.dumps(rows, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
        rows_all += rows
        print(f'{a}: {len(rows)}문장 · {sum(len(r["ko"]) for r in rows):,}글자 · 중국어 짝 {sum("zh" in r for r in rows)}')
    # 낱말 뜻 가운데 한국어만으로는 못 옮기는 것 — 한 음절(「비」: 한자음과 구별 안 됨)·화면 문구와 같은 말(「친구」→ 메뉴 이름으로 옮겨짐)은
    # 「낱말|뜻」 열쇠로 따로 싣는다. 앱은 trw(zh, ko) 로 이 열쇠를 먼저 찾는다(2026-12-09, NOTICES 06:50).
    wk, wseen = [], set()
    for a in ('vocab', 'freq', 'tone_drill'):
        for ko, zh in by.get(a, []):
            if not zh or len(zh) > 6 or '{' in zh: continue
            if len(ko.strip()) == 1 or ko in ui:
                k = f'{zh}|{ko}'
                if k not in wseen: wseen.add(k); wk.append({'ko': k, 'zh': zh})
    # 회화 칩의 「이 문장에서의 뜻」(lemmas 넷째 칸) — 뜻이 여럿인 말이라 늘 「낱말|뜻」 열쇠로(2026-12-26)
    senses = {(l[1], l[3]) for p in (ROOT / 'assets/data/dialogues').glob('R*/*/*.json')
              for t in json.loads(p.read_text(encoding='utf-8')).get('turns', []) for l in t.get('lemmas') or [] if len(l) > 3}
    for zh, ko in SPLIT + sorted(senses):
        k = f'{zh}|{ko}'
        if k not in wseen: wseen.add(k); wk.append({'ko': k, 'zh': zh})
    (dst / 'word_keys.json').write_text(json.dumps(wk, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
    rows_all += wk
    print(f'word_keys: {len(wk)}줄(낱말|뜻 열쇠)')
    cd = ROOT / 'data/i18n/content_chunks'
    cd.mkdir(parents=True, exist_ok=True)
    for f in cd.glob('c*.json'): f.unlink()
    n = 0
    for i in range(0, len(rows_all), CHUNK):
        n += 1
        (cd / f'c{n:03d}.json').write_text(json.dumps(rows_all[i:i + CHUNK], ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
    print(f'모두 {len(rows_all)}문장 · {sum(len(r["ko"]) for r in rows_all):,}글자 · 묶음 {n}개')
    subprocess.run([sys.executable, str(ROOT / 'tools/i18n/content_rebucket.py')], check=True)   # 묶음 경계가 밀려도 있는 번역을 다시 옮기지 않게


if __name__ == '__main__':
    main()
