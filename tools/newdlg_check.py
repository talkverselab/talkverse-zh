#!/usr/bin/env python3
"""새 회화(따라 말하기 형식, tools/prompts/dialogue_*.md) 검사 — 저장 폴더 data/review/new_dialogues/<편id>.json.
  ~/.venvs/zh/bin/python tools/newdlg_check.py [파일...]   (없으면 폴더 전체)   오류가 있으면 종료 코드 1, 낱말은 참고로만 센다.
편 꼴: {id, level L1|L2|L3, part, title, scene, speakers{A:"{name}",B}, learner_gender M|F, register, turns[{num,speaker,zh,pinyin,ko,emotion}],
        keys[{zh,pinyin,ko,when}], dictation[줄 번호 2], outside[{zh,ko}], variants{줄 번호:[바꿔 말한 문장…]}(나중에 붙음)}"""
import csv, glob, json, re, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]; D = ROOT / 'data/review/new_dialogues'
HAN = re.compile(r'[一-鿿]'); EMO = set('neutral polite stiff cheerful amused teasing excited surprised shout tsukkomi annoyed sad worried flustered shy gentle'.split())
RULE = {'L1': ((8, 8), (2, 12), (3, 3), 2), 'L2': ((8, 12), (2, 16), (4, 5), 3), 'L3': ((12, 16), (2, 22), (5, 7), 4)}
UPTO = {'L1': ['L0A', 'L0B', 'L1'], 'L2': ['L0A', 'L0B', 'L1', 'L2'], 'L3': ['L0A', 'L0B', 'L1', 'L2', 'L3']}
W = list(csv.DictReader(open(ROOT / 'data/review/cliff_words_zh.csv', encoding='utf-8-sig')))
BAD = re.compile(r'[A-Za-z0-9（）()\[\]]|한국|韩国|민준|지민')
try:
    import jieba; jieba.setLogLevel(60)
except ImportError:
    jieba = None
SYL = re.compile(r"[a-zA-ZüāáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜĀÁǍÀĒÉĚÈŌÓǑÒ]+")
VOW = 'aeiouüāáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜ'


def syllables(p):
    """병음 음절 수(어림): 모음 덩어리 수 — 붙여 쓴 낱말도 센다."""
    n = 0
    for w in SYL.findall(p.replace("'", ' ')):
        n += len(re.findall(f'[{VOW}]+(?:ng|n(?![{VOW}])|r(?![{VOW}]))?', w.lower()))
    return n


def check(f):
    e = json.load(open(f, encoding='utf-8')); err = []; lv = e.get('level')
    if lv not in RULE: return [f'level {lv}'], 0, 0
    (t0, t1), (h0, h1), (k0, k1), omax = RULE[lv]; T = e.get('turns', [])
    if not t0 <= len(T) <= t1: err.append(f'줄 수 {len(T)}')
    for k in ('id', 'title', 'scene', 'speakers', 'register', 'learner_gender', 'part'):
        if not e.get(k): err.append(f'{k} 없음')
    if Path(f).stem != e.get('id'): err.append('파일 이름 ≠ id')
    if e.get('learner_gender') not in ('M', 'F'): err.append(f"learner_gender {e.get('learner_gender')!r}")
    sp = [t['speaker'] for t in T]
    if any(a == b for a, b in zip(sp, sp[1:])): err.append('같은 화자가 잇달아 말함')
    cnt = {s: sum(len(HAN.findall(t['zh'])) for t in T if t['speaker'] == s) for s in set(sp)}
    if len(cnt) == 2 and min(cnt.values()) < 0.6 * max(cnt.values()): err.append(f'말 분량 치우침 {cnt}')
    for i, t in enumerate(T, 1):
        z = re.sub(r'\{name\}', '', t.get('zh', '')); n = len(HAN.findall(z)) + (2 if '{name}' in t.get('zh', '') else 0)
        if t.get('num') != i: err.append(f'{i}: num')
        if not h0 <= n <= h1: err.append(f'{i}: 한자 {n}자')
        if BAD.search(z): err.append(f'{i}: 쓰면 안 되는 글자 {BAD.search(z).group(0)}')
        if re.search(r'[,.?!]', z): err.append(f'{i}: 반각 문장부호')
        em = t.get('emotion', '')
        parts = [x.split(':', 1) for x in em.split('|')] if '|' in em or ':' in em else [[em]]
        if any(p[0] not in EMO for p in parts): err.append(f'{i}: 감정 {em}')
        if len(parts) > 1 and ''.join(p[1] for p in parts if len(p) > 1) != t['zh']: err.append(f'{i}: 감정 조각을 이으면 본문과 다름')
        p = re.sub(r'\{name\}', '', t.get('pinyin', '')); s = syllables(p); hz = len(HAN.findall(z))
        er = z.count('儿') - len(re.findall(r'儿[子童女]|女儿', z))
        if not (hz - max(er, 0) <= s <= hz): err.append(f'{i}: 병음 음절 {s} ≠ 한자 {hz}')
        if not t.get('ko'): err.append(f'{i}: 뜻 없음')
    K = e.get('keys', [])
    if not k0 <= len(K) <= k1: err.append(f'핵심 표현 {len(K)}개')
    body = ''.join(HAN.findall(''.join(t['zh'] for t in T)))
    for k in K:
        if ''.join(HAN.findall(k['zh'])) not in body and not all(''.join(HAN.findall(x)) in body for x in re.split(r'[…~]+', k['zh']) if x): err.append(f"핵심 표현이 대사에 없음 {k['zh']}")
        if not (k.get('pinyin') and k.get('ko') and k.get('when')): err.append(f"핵심 표현 칸 빠짐 {k['zh']}")
    dc = e.get('dictation', [])
    if len(dc) != 2 or any(not 1 <= d <= len(T) for d in dc): err.append(f'받아쓰기 {dc}')
    out = tot = 0
    if jieba:
        ok = {w['word'] for w in W if w['status'] == '학습' and w['level'] in UPTO[lv]}
        ws = [w for t in T for w in jieba.lcut(re.sub(r'\{name\}', '', t['zh'])) if HAN.search(w)]
        outs = sorted({w for w in ws if w not in ok and not all(c in ok for c in w)}); tot = len(ws); out = sum(w in outs for w in ws)
        e['_outside'] = outs
    for v in (e.get('variants') or {}).values():
        for x in v:
            if BAD.search(re.sub(r'\{name\}', '', x)): err.append(f'변형에 쓰면 안 되는 글자: {x}')
    return err, tot, out


fs = sys.argv[1:] or sorted(glob.glob(str(D / 'l*_new_*.json'))); bad = 0; T = O = 0; titles = {}
for f in fs:
    err, tot, out = check(f); T += tot; O += out
    t = json.load(open(f, encoding='utf-8')).get('title'); 
    if t in titles: err.append(f'제목 겹침 {titles[t]}')
    titles[t] = Path(f).stem
    if err: bad += 1; print(Path(f).stem, ' | '.join(err))
print(f'편 {len(fs)} · 오류 있는 편 {bad} · 목록 안 낱말 비율 {100 * (T - O) / max(T, 1):.1f}%(참고)')
sys.exit(1 if bad else 0)
