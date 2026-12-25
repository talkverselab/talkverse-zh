#!/usr/bin/env python3
"""뜻풀이 남은 줄을 Opus 5.6 새 프로세스(claude -p)로 번역해 합친다 — 세션마다 한 번에 하나(NOTICES 12-25 덧붙임).

  python3 tools/i18n/content_run56.py <코드…> [--batch 150] [--max N]

· 원문은 data/i18n/content_chunks(extract_content.py 로 먼저 갱신). 아직 번역 없는 줄만 모아 묶음을 만든다.
· 프롬프트 = TRANSLATE_CONTENT_BRIEF.md 규칙 + 대상 언어 + 「묶음:번호<TAB>한국어<TAB>중국어」. 도구 없이 글만 받는다.
· 결과의 modelUsage 에 claude-opus-5-6 이 없으면 합치지 않고 멈춘다(다른 모델로 대신하지 않음).
· 합친 뒤 content_helper.py check 로 빠짐·한글 남음·자리표 어긋남을 본다. 기록 data/i18n/run56.log.
"""
import json, os, subprocess, sys, time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CH = ROOT / 'data/i18n/content_chunks'
TR = ROOT / 'data/i18n/content_tr'
LOG = ROOT / 'data/i18n/run56.log'
WORK = Path(os.environ.get('RUN56_WORK', '/tmp/zh_run56'))
MODEL = 'claude-opus-5-6'
NAMES = dict(en='English', ja='Japanese', es='Spanish (neutral Latin American)', vi='Vietnamese', th='Thai', id='Indonesian',
             ms='Malay', fil='Filipino (Tagalog)', my='Burmese', km='Khmer', lo='Lao', hi='Hindi', uz='Uzbek (Latin script)',
             kk='Kazakh (Cyrillic)', mn='Mongolian (Cyrillic)', pt='Portuguese (Brazilian)', de='German', fr='French',
             it='Italian', nl='Dutch')
BRIEF = (ROOT / 'data/i18n/TRANSLATE_CONTENT_BRIEF.md').read_text(encoding='utf-8')
BRIEF = BRIEF.split('## 규칙', 1)[1].split('## 끝나면', 1)[0]


def log(s):
    line = time.strftime('%m-%d %H:%M ') + s
    print(line, flush=True)
    with LOG.open('a', encoding='utf-8') as f: f.write(line + '\n')


def todo(code):
    out = []
    for p in sorted(CH.glob('c*.json')):
        c = p.stem; rs = json.loads(p.read_text(encoding='utf-8'))
        tp = TR / code / f'{c}.json'; d = json.loads(tp.read_text(encoding='utf-8')) if tp.exists() else {}
        out += [(c, i, r) for i, r in enumerate(rs) if r['ko'] not in d]
    return out


def prompt(code, items):
    rows = '\n'.join(f"{c}:{i}\t{r['ko']}\t{r.get('zh', '')}".replace('\n', '\\n') for c, i, r in items)
    return f"""You are translating glosses for a Chinese (Mandarin, simplified) learning app. The source glosses are written in Korean.
Translate each Korean gloss into {NAMES[code]} for learners whose language is {NAMES[code]}.
When a Chinese column is present, it is the original text and the Korean is its gloss: translate the meaning of the Chinese directly, but follow the Korean for tone and length.

Rules (originally written in Korean — follow them exactly):
{BRIEF}
Output format: one line per input line, exactly `ID<TAB>translation`, using the same ID (like c004:12) as the input, in the same order. Keep line breaks inside a translation as the two characters \\n. No other text, no code fences, no commentary. Never leave Korean (Hangul) in a translation.

Input lines (ID<TAB>Korean<TAB>Chinese):
{rows}
"""


def run(code, items):
    WORK.mkdir(parents=True, exist_ok=True)
    pf = WORK / f'{code}_prompt.txt'; pf.write_text(prompt(code, items), encoding='utf-8')
    env = dict(os.environ, CLAUDE_CONFIG_DIR=str(Path.home() / '.claude-debug'))
    with pf.open() as fin:
        r = subprocess.run([str(Path.home() / '.local/bin/claude'), '-p', '--model', MODEL, '--output-format', 'json'],
                           stdin=fin, capture_output=True, text=True, cwd=WORK, env=env, timeout=1800)
    try:
        j = json.loads(r.stdout)
    except Exception:
        raise SystemExit(f'claude 출력이 JSON 이 아님(rc {r.returncode}): {r.stdout[:300]} {r.stderr[:300]}')
    used = list((j.get('modelUsage') or {}).keys())
    if not any(MODEL in u for u in used):
        raise SystemExit(f'모델 확인 실패 — modelUsage {used}. 합치지 않고 멈춤.')
    if j.get('is_error'):
        raise SystemExit(f'claude 오류: {str(j.get("result"))[:300]}')
    return j.get('result', ''), j.get('total_cost_usd')


def merge(code, items, text):
    want = {f'{c}:{i}' for c, i, _ in items}
    per = {}
    for line in text.splitlines():
        if '\t' not in line: continue
        k, tr = line.split('\t', 1); k = k.strip()
        if k in want and tr.strip():
            c, i = k.split(':'); per.setdefault(c, []).append(f'{i}\t{tr.strip()}')
    got = sum(len(v) for v in per.values())
    for c, lines in per.items():
        f = WORK / f'{code}_{c}.tsv'; f.write_text('\n'.join(lines) + '\n', encoding='utf-8')
        subprocess.run([sys.executable, str(ROOT / 'tools/i18n/content_helper.py'), 'merge', code, c, str(f)],
                       cwd=ROOT, capture_output=True, text=True)
    return got


def main():
    a = sys.argv[1:]; batch = 150; mx = 10 ** 9
    if '--batch' in a: i = a.index('--batch'); batch = int(a[i + 1]); del a[i:i + 2]
    if '--max' in a: i = a.index('--max'); mx = int(a[i + 1]); del a[i:i + 2]
    n = 0
    for code in a:
        while n < mx:
            items = todo(code)
            if not items: log(f'{code}: 남은 줄 없음'); break
            part = items[:batch]
            text, cost = run(code, part); n += 1
            got = merge(code, part, text)
            log(f'{code}: {got}/{len(part)} 합침 · 남은 {len(items) - got} · ${cost}')
            if got == 0: raise SystemExit(f'{code}: 한 줄도 못 받음 — 멈춤')
    # 검사
    for code in a:
        for p in sorted(CH.glob('c*.json')):
            r = subprocess.run([sys.executable, str(ROOT / 'tools/i18n/content_helper.py'), 'check', code, p.stem],
                               cwd=ROOT, capture_output=True, text=True).stdout.strip()
            if '빠짐 0 ' not in r or '한글 남음 0 ' not in r or '자리표 어긋남 0 ' not in r:
                log('검사 ' + r)


if __name__ == '__main__':
    main()
