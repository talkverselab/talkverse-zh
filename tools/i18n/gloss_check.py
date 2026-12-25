#!/usr/bin/env python3
"""낱말·한자 뜻이 화면 언어마다 맞는지 Opus 5.6(claude -p)에게 틀린 것만 뽑게 한다(2026-12-26, uk 「모든 화면 언어에서 확인」).

  WORK=<작업 폴더> python3 tools/i18n/gloss_check.py check <코드…> [--jobs 4]   # 묶음마다 <WORK>/<코드>_<번호>.tsv
  WORK=… python3 tools/i18n/gloss_check.py list <코드…>                         # 뽑힌 것 보기
  WORK=… python3 tools/i18n/gloss_check.py apply <코드…>                        # 고침(WORK/skip.txt 의 「코드<TAB>낱말|뜻」은 건너뜀)

표의 번역은 앱이 찾는 순서(lib/core/l10n.dart trw) 그대로: 낱말|뜻 열쇠 → 영어 낱말 열쇠 → 화면 문구 → 뜻풀이 → 영어.
고칠 때: 그 한국어 뜻을 한 낱말만 쓰면 뜻 열쇠의 값을, 여러 낱말이 나눠 쓰거나 화면 문구와 같으면 「낱말|뜻」 열쇠를 둔다(content_tr/<코드>/old.json).
앱은 그 언어 다음에 영어의 「낱말|뜻」 열쇠를 먼저 보므로, 영어에 새로 둔 열쇠는 나머지 언어에도 함께 둔다(안 그러면 영어 뜻이 나온다).
"""
import json, os, re, subprocess, sys
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from content_run56 import MODEL, NAMES

ROOT = Path(__file__).resolve().parents[2]
A = ROOT / 'assets/data'
WORK = Path(os.environ.get('WORK', '/tmp/zh_gloss'))
SIZE = 1000
J = lambda p: json.loads(Path(p).read_text(encoding='utf-8'))


def rows():
    out = []
    for t in J(A / 'vocab/hsk_words.json')['themes']:
        for s in t['sections']: out += [(w['zh'], w['ko'], w['rd']) for w in s['words']]
    out += [(w['zh'], w['ko'], w.get('pinyin', '')) for w in J(A / 'vocab/conv_extra.json')['words']]
    for f in ('hanzi_stages', 'hanzi_hsk1500'):
        for s in J(A / f'hanzi/{f}.json')['stages']: out += [(c['char'], c['meaning'], c.get('pinyin_raw') or '') for c in s['chars'] if c.get('meaning')]
    out += [(h, v, '') for h, v in J(A / 'hanzi/hanzi_ko.json').items() if h != '_meta' and isinstance(v, str)]
    for f in sorted((A / 'dialogues').glob('R*/*/*.json')):   # 회화 칩의 「이 문장에서의 뜻」
        out += [(l[1], l[3], l[2]) for t in J(f).get('turns', []) for l in t.get('lemmas') or [] if len(l) > 3]
    if os.environ.get('SEEN'):   # 이미 본 것(「낱말|뜻」 목록 json)은 빼고 새 뜻만
        old = set(J(os.environ['SEEN']))
        out = [x for x in out if f'{x[0]}|{x[1]}' not in old]
    seen, r = set(), []
    for z, k, p in out:
        if k and (z, k) not in seen and len(k.strip()) > 0: seen.add((z, k)); r.append((z, k, p))
    return r


def effective(code):
    c, e = J(ROOT / f'build/i18n_content/{code}.json')['s'], J(ROOT / 'build/i18n_content/en.json')['s']
    b = J(A / f'i18n/{code}.json'); b = b.get('s', b)
    bi = J(ROOT / 'data/i18n/builtin.json').get(code, {})
    def f(z, k):
        w = f'{z}|{k}'
        for d in (c, e):
            if w in d: return d[w]
        for d in (b, c, bi, e):
            if k in d: return d[k]
        return k
    return f


def prompt(code, part):
    n = NAMES[code]
    t = '\n'.join(f'{i}\t{z}\t{p}\t{k}\t{tr}' for i, z, p, k, tr in part)
    return f"""You are checking word glosses in an app that teaches Mandarin Chinese (simplified) to speakers of {n}.
Each line: ID<TAB>Chinese word<TAB>pinyin (may be numbered or empty)<TAB>Korean gloss (the source)<TAB>{n} translation shown to the learner.
The translations were looked up by the Korean text, so homographs in Korean can give the translation of a completely different word (e.g. 桥 다리 "bridge" shown as "leg"; 约 약 "about" shown as "medicine").

List ONLY lines where the {n} translation is really WRONG for that Chinese word: a different meaning, clearly the wrong part of speech so that it misleads, a swapped neighbour line, leftover Chinese/Korean/English text that does not belong, or a mistranslation of the Korean homograph.
Do NOT list: mere wording or style preferences, a gloss that is narrower or broader but still right, one of several senses missing, formatting, separators, capitalisation, or register notes.
Korean glosses of single characters like 「쓸 고」 are "meaning + Sino-Korean sound"; only the meaning is translated, that is fine. A translation that fits the Chinese word is right even if the Korean gloss is odd.
Check every line; think about each word on its own.

Output one line per wrong entry, nothing else: ID<TAB>corrected {n} translation (short dictionary style, no Korean, parts joined with " · " like the others)<TAB>short reason in English
If nothing is wrong, output exactly: NONE

{t}
"""


def run(code, i, part):
    out = WORK / f'{code}_{i:02d}.tsv'
    if out.exists(): return f'{code} {i} 있음'
    env = dict(os.environ, CLAUDE_CONFIG_DIR=str(Path.home() / '.claude-debug'))
    r = subprocess.run([str(Path.home() / '.local/bin/claude'), '-p', '--model', MODEL, '--output-format', 'json'],
                       input=prompt(code, part), capture_output=True, text=True, cwd=WORK, env=env, timeout=1800)
    try: j = json.loads(r.stdout)
    except Exception: return f'{code} {i} 실패: {r.stdout[:200]} {r.stderr[:200]}'
    if j.get('is_error') or not any(MODEL in u for u in (j.get('modelUsage') or {})): return f'{code} {i} 실패: {str(j.get("result"))[:200]}'
    by = {str(x[0]): x for x in part}; L = []
    txt = j['result'].strip()
    for line in txt.splitlines():
        p = line.split('\t')
        if len(p) >= 2 and p[0].strip() in by:
            x = by[p[0].strip()]; L.append('\t'.join([x[1], x[3], x[4], p[1].strip(), p[2].strip() if len(p) > 2 else '']))
    if not L and txt != 'NONE': return f'{code} {i} 답 형식 이상: {txt[:200]}'
    out.write_text('\n'.join(L) + ('\n' if L else ''), encoding='utf-8')
    return f'{code} {i} 틀림 {len(L)}/{len(part)} ${j.get("total_cost_usd", 0):.2f}'


def found(code):
    return [l.split('\t') for p in sorted(WORK.glob(f'{code}_*.tsv')) for l in p.read_text(encoding='utf-8').splitlines() if l]


def main():
    a = sys.argv[1:]; cmd = a.pop(0); jobs = 4
    if '--jobs' in a: i = a.index('--jobs'); jobs = min(4, int(a[i + 1])); del a[i:i + 2]
    WORK.mkdir(parents=True, exist_ok=True); R = rows()
    if cmd == 'check':
        T = []
        for code in a:
            f = effective(code); all_ = [(n, z, p, k, f(z, k)) for n, (z, k, p) in enumerate(R)]
            T += [(code, i // SIZE, all_[i:i + SIZE]) for i in range(0, len(all_), SIZE)]
        print(f'낱말·한자 {len(R)}줄 · 묶음 {len(T)}', flush=True)
        with ThreadPoolExecutor(jobs) as ex:
            for m in ex.map(lambda t: run(*t), T): print(m, flush=True)
    elif cmd == 'list':
        for code in a:
            print('##', code)
            for x in found(code): print('\t'.join(x))
    elif cmd == 'apply':
        ui = set(J(ROOT / 'data/i18n/ui_src.json')['keys']); users = defaultdict(set)
        for p in (ROOT / 'data/i18n/content_src').glob('*.json'):
            for r in J(p): users[r['ko']].add(r.get('zh', ''))
        for z, k, _ in R: users[k].add(z)
        sk = WORK / 'skip.txt'; skip = set(sk.read_text(encoding='utf-8').splitlines()) if sk.exists() else set()
        new_en = set()
        for code in a:
            d = ROOT / f'data/i18n/content_tr/{code}'; files = {p: J(p) for p in sorted(d.glob('*.json'))}
            w = d / 'old.json'; files.setdefault(w, {}); n = m = 0
            for z, k, old, new, _ in found(code):
                key = f'{z}|{k}'
                if f'{code}\t{key}' in skip or re.search('[가-힣]', new) or not new: continue
                hit = [p for p in files if key in files[p]]
                if hit: tgt = key
                elif len(k.strip()) > 1 and k not in ui and users[k] == {z}: tgt = k; hit = [p for p in files if k in files[p]]
                else: tgt = key; m += 1; new_en |= {(z, k)} if code == 'en' else set()
                for p in hit or [w]: files[p][tgt] = new
                n += 1
            for p, v in files.items():
                if v or p.exists(): p.write_text(json.dumps(v, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
            print(code, '고침', n, '· 새로 가른 열쇠', m)
        for code in NAMES:
            if code == 'en' or not new_en: continue
            d = ROOT / f'data/i18n/content_tr/{code}'; have = {}; f = effective(code); add = 0
            for p in d.glob('*.json'): have.update(J(p))
            o = J(d / 'old.json')
            for z, k in new_en:
                if f'{z}|{k}' not in have: o[f'{z}|{k}'] = have.get(k) or f(z, k); add += 1
            (d / 'old.json').write_text(json.dumps(o, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
            print(code, '영어에 새로 둔 열쇠를 함께 둠', add)


if __name__ == '__main__':
    main()
