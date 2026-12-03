#!/usr/bin/env python3
"""한 페이지 「중국어 절벽구간과 진행률」을 만든다 → 인자로 준 HTML(아티팩트로 올린다). 틀은 베트남어 페이지와 같게(uk 공지 12-02).
  ~/.venvs/zh/bin/python tools/cliff/cliff_levels_zh.py <폴더>     # data/review/cliff_words_zh.csv · <폴더>/meta.json(모집단별 값)
  ~/.venvs/zh/bin/python tools/review/progress_zh.py <폴더>/page_zh.html [<폴더>/meta.json]
차례: ①레벨의 뜻과 회화 목표 ②레벨별 낱말 목표 ③구간 표·구간별 특징·끊는 법 ④그래프 3개 ⑤낱말 목록, 그 뒤에 중국어에만 있는 한자 구간.
회화별 커버율은 페이지에 넣지 않는다(사용자 12-02) — 분류 자료 data/review/cliff_classify_zh.csv 는 그대로 만든다."""
import csv, json, glob, re, os, sys, html, collections, datetime
import jieba
jieba.setLogLevel(60)
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
e = html.escape
N = lambda n: f'{n:,}'
HAN = re.compile(r'[一-鿿]')
LV = ['L0', 'L1', 'L2', 'L3', 'L4']; RK = {l: i for i, l in enumerate(LV)}
LV6 = LV   # 12-03: L0A·L0B 를 L0 하나로 합침 — 구간은 어디서나 다섯
COL = {'L0': 'c0', 'L1': 'c2', 'L2': 'c3', 'L3': 'c5', 'L4': 'c6', '밖': 'c4'}
GOAL = {'L0': ('화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', None), 'L1': ('챗으로 갈 수 있는 교두보', '짧은 채팅(8줄)', 40), 'L2': ('친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(8~12줄)', 30),
        'L3': ('일상 회화 가능', '장면 회화', 40), 'L4': ('원하는 분야의 이야기 가능', '다섯 주제로 나눔', None)}  # 사용자 12-02 확정 문구·목표 편 수(기준일 뿐)
KEEP_COV, KEEP_OUT, BAND = 90, 4, {'L1': 0, 'L2': 3, 'L3': 4}   # 베트남어의 「남길 기준」
PCT = 95
TOPIC = {'travel': '여행', 'survival': '생활', 'life': '생활', 'love': '연애', 'friends': '친구·문화', 'culture': '친구·문화', 'work': '일·공부', 'study': '일·공부'}
TOPICS = ['여행', '생활', '연애', '친구·문화', '일·공부']

# ── 낱말 목록(모집단 3,000 + 제외) ──
W = list(csv.DictReader(open('data/review/cliff_words_zh.csv', encoding='utf-8-sig')))
FQ = {r['word']: int(r['freq']) for r in csv.DictReader(open('data/cliff/zh_word_all_top40000.tsv', encoding='utf-8'), delimiter='\t')}
pop = sorted([r for r in W if r['rank']], key=lambda r: int(r['rank']))           # 뺀 뒤 다시 매긴 순위 1~3,000
f = [FQ[r['word']] for r in pop]; T = sum(f)
lv5 = lambda r: r['level']
lvof = {r['word']: lv5(r) for r in pop if r['status'] == '학습'}
learn = {l: [w for w, x in lvof.items() if x == l] for l in LV}
END = {l: max(int(r['rank']) for r in pop if r['level'] == l) for l in LV6}        # 구간 끝 순위
LAST = END['L4']
# 제외 낱말은 순위가 없으므로 원래 빈도 순위로 어느 구간 자리인지 본다
span = {l: (min(int(r['freq_rank']) for r in pop if r['level'] == l), max(int(r['freq_rank']) for r in pop if r['level'] == l)) for l in LV6}
def lv_of_fr(fr):
    return next((l for l in LV6 if fr <= span[l][1]), '밖')
excl = collections.defaultdict(list)
for r in W:
    if r['status'].startswith('제외'): excl[lv_of_fr(int(r['freq_rank']))].append(r)


def toks(t):
    return [''.join(HAN.findall(w)) for w in jieba.lcut(re.sub(r'\{[^}]*\}', '', t)) if HAN.search(w)]


# ── 옛 회화 분류 ──
eps = []; seen = {l: set() for l in LV}; alltok = []; allhz = []
for fn in sorted(glob.glob('assets/data/dialogues/R[1-4]/*/*.json')):
    d = json.load(open(fn)); old = 'L' + fn.split('/')[3][1]
    tk = [w for t in d['turns'] for w in toks(t.get('zh', ''))]
    if not tk: continue
    alltok += tk; allhz += [c for t in d['turns'] for c in HAN.findall(re.sub(r'\{[^}]*\}', '', t.get('zh', '')))]
    lv = [RK.get(lvof.get(w), 9) for w in tk]; types = {w: RK.get(lvof.get(w), 9) for w in tk}
    cov = {l: sum(x <= RK[l] for x in lv) / len(lv) * 100 for l in LV}
    out = {l: sum(x > RK[l] for x in types.values()) for l in LV}
    band = {l: sum(x == RK[l] for x in types.values()) for l in LV}
    cls = next((l for l in ('L1', 'L2', 'L3') if cov[l] >= KEEP_COV and out[l] <= KEEP_OUT and band[l] >= BAND[l]), 'L4')
    if re.search(r'_n\d\d$', d['id']): cls = old   # 새 회화는 그 구간 낱말로 쓴 것이라 쓴 구간 그대로
    seen[cls] |= {w for w in types if w in lvof}
    eps.append(dict(id=d['id'], old=old, cls=cls, turns=len(d['turns']), n=len(tk), cov=cov, out=out, kind=d.get('kind') or '', topic=TOPIC.get(fn.split('/')[4], '생활')))
with open('data/review/cliff_classify_zh.csv', 'w', encoding='utf-8-sig', newline='') as fo:
    cw = csv.writer(fo); cw.writerow(['id', 'old_level', 'class', 'turns', 'tokens'] + [f'cov_{l}' for l in LV] + ['out_types_L4', 'kind', 'topic'])
    for x in eps: cw.writerow([x['id'], x['old'], x['cls'], x['turns'], x['n']] + [f"{x['cov'][l]:.1f}" for l in LV] + [x['out']['L4'], x['kind'], x['topic']])
cnt = collections.Counter(x['cls'] for x in eps)
L0S = [x for st in json.load(open('assets/data/sentences/zh_l0_sentences.json'))['sets'] for x in st['sentences']]   # L0 자주 쓰는 문장(tools/l0/build_l0.py)
l0seen = {w for x in L0S for w in toks(x['zh'])}
allseen = set().union(*seen.values()) | l0seen; cum = set(l0seen); WS = {}
for l in LV:
    cum |= seen[l]; ws = learn[l]
    WS[l] = dict(learn=len(ws), upto=sum(w in cum for w in ws), any=sum(w in allseen for w in ws), ex=sum(len(excl[x]) for x in LV6 if (x[:2] == l)))
dot = lambda l: f'<span class="dot {COL[l]}"></span>'
meter = lambda a, b, c: f'<div class="mt"><span class="{c}" style="width:{min(100, a / b * 100 if b else 0):.0f}%"></span></div><span class="mv">{N(a)}/{N(b)} · {(a / b * 100 if b else 0):.0f}%</span>'

# ① 레벨의 뜻과 회화 목표
import glob as _g
NEWN = {l: len(_g.glob(f'assets/data/dialogues/R{l[1]}/*/r{l[1]}_*_n[0-9][0-9].json')) for l in LV}
r1 = ''
for l in LV:
    g = GOAL[l]
    if l == 'L0':
        r1 += f'<tr><th>{dot(l)}L0</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>문장 {len(L0S)}개</td><td class="m">—</td><td class="tx">앱에 넣음(하루 20문장 · {len(L0S) // 20}일). 녹음은 만드는 중, 그 전에는 기기 음성</td></tr>'
    elif l == 'L4':
        r1 += f'<tr><th>{dot(l)}L4</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>{cnt[l]}편<span class="sub">옛 {cnt[l]} · 새 0</span></td><td class="m">—</td><td class="tx">{" · ".join(f"{t} {sum(x['cls'] == 'L4' and x['topic'] == t for x in eps)}" for t in TOPICS)}</td></tr>'
    else:
        r1 += f'<tr><th>{dot(l)}{l}</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>{cnt[l]}편<span class="sub">옛 {cnt[l] - NEWN[l]} · 새 {NEWN[l]}</span></td><td class="m">{meter(NEWN[l], g[2], COL[l])}</td><td class="tx">{"새 회화 " + str(NEWN[l]) + "편을 앱에 넣음 — 음성은 기기 음성, 리뷰 전" if NEWN[l] else "새 회화는 아직 쓰지 않음"}</td></tr>'
# ② 레벨별 낱말 목표
r2 = ''
for l in LV:
    w = WS[l]; goal = round(w['learn'] * PCT / 100)
    now = f'문장 {len(L0S)}개' if l == 'L0' else f'{cnt[l]}편'
    plan = now if l in ('L0', 'L4') else f'{cnt[l] - NEWN[l] + GOAL[l][2]}편<span class="sub">옛 {cnt[l] - NEWN[l]} + 새 {GOAL[l][2]}</span>'
    if l == 'L4':
        r2 += f'<tr><th>{dot(l)}{l}</th><td>{now}</td><td>{plan}</td><td>{N(w["learn"])}</td><td>{w["ex"]}</td><td>—</td><td class="m"><span class="mv">{N(w["upto"])}개 · 목표 없음</span></td><td>—</td><td class="m">{meter(w["any"], w["learn"], COL[l])}</td></tr>'
    else:
        r2 += f'<tr><th>{dot(l)}{l}</th><td>{now}</td><td>{plan}</td><td>{N(w["learn"])}</td><td>{w["ex"]}</td><td>{N(goal)}</td><td class="m">{meter(w["upto"], goal, COL[l])}</td><td>{N(max(goal - w["upto"], 0))}</td><td class="m">{meter(w["any"], w["learn"], COL[l])}</td></tr>'


# ── 구간 표·그래프(낱말·한자 공용) ──
def cliff_rows(freq, total, ends, known, unit):
    out = ''; prev = 0; rows = []
    for l in LV6:
        en = ends[l]; sh = sum(freq[prev:en]) / total * 100
        rows.append((l, prev + 1, en, en - prev, sh, sum(freq[:en]) / total * 100)); prev = en
    for l, a, b, n, sh, cu in rows:
        out += f'<tr><th>{dot(l)}{l}</th><td>{N(a)}~{N(b)}위</td><td>{N(n)}</td><td>{sh:.1f}%p</td><td>{cu:.1f}%</td><td>{sh / n * 100:.1f}</td><td class="grp">{known(b):.1f}%</td></tr>'
    return out, rows


def bars(rows, rest):
    a = ''.join(f'<span class="{COL[l]}" style="flex:{n}" title="{l}"></span>' for l, _, _, n, _, _ in rows)
    b = ''.join(f'<span class="{COL[l]}" style="flex:{sh:.1f}" title="{l}"><b>{l}</b></span>' for l, _, _, _, sh, _ in rows)
    return f'<div class="bars" style="margin-top:6px"><span class="lab">{rest[0]}</span><div class="bar">{a}</div><span class="lab">덮는 몫</span><div class="bar">{b}<span class="rest" style="flex:{rest[1]:.1f}"></span></div></div>'


def graph(freq, start, segs, xmax, label, tail):
    """start(0부터) 뒤의 빈도 합을 100%로 놓은 누적 그래프. segs = [(이름, 끝 순위)], 그 뒤는 tail 이름(회색)."""
    X0, X1, Y0, Y1 = 44, 706, 266, 16
    base = sum(freq[start:]); n = xmax - start
    X = lambda r: X0 + (r - start) / n * (X1 - X0); Y = lambda p: Y0 - p / 100 * (Y0 - Y1)
    cumv = [0.0]; s = 0
    for i in range(start, xmax): s += freq[i]; cumv.append(s / base * 100)
    step = max(1, n // 1400)
    pts = lambda a, b: ' '.join(f'{X(start + i):.1f},{Y(cumv[i]):.1f}' for i in list(range(a, b, step)) + [b])
    o = ''.join(f'<line x1="{X0}" x2="{X1}" y1="{Y(p):.1f}" y2="{Y(p):.1f}" class="g"/><text x="{X0 - 6}" y="{Y(p) + 4:.1f}" class="ax" text-anchor="end">{p}%</text>' for p in (0, 20, 40, 60, 80, 100))
    prev = 0
    for name, end in segs + [(tail, xmax)]:
        b = end - start
        o += f'<polygon points="{X(start + prev):.1f},{Y0:.1f} {pts(prev, b)} {X(end):.1f},{Y0:.1f}" fill="var(--{COL.get(name, "c4")})" opacity=".8"/>'
        if name != tail:
            anc = 'end' if X(end) > X1 - 60 else 'middle'
            o += f'<line x1="{X(end):.1f}" x2="{X(end):.1f}" y1="{Y(cumv[b]) - 22:.1f}" y2="{Y0:.1f}" class="cut"/><text x="{X(end):.1f}" y="{Y(cumv[b]) - 26:.1f}" class="ax" text-anchor="{anc}">{N(end)}위 · {cumv[b]:.0f}%</text>'
        prev = b
    o += f'<polyline points="{pts(0, n)}" fill="none" stroke="var(--fg)" stroke-width="1.6"/>'
    ticks = [start + 1] + [t for t in (500, 1000, 1500, 2000, 2500, 3000) if start + n * 0.08 < t <= xmax and (xmax <= 2000 or t % 1000 == 0)]
    o += ''.join(f'<text x="{X(t if t != start + 1 else start):.1f}" y="288" class="ax" text-anchor="{"end" if X(t) > X1 - 20 else "middle"}">{N(t)}위</text>' for t in ticks)
    leg = ''.join(f'<span>{dot(nm)}{nm}</span>' for nm, _ in segs) + f'<span><span class="dot c4"></span>{tail}</span>'
    return f'<div class="fig"><svg viewBox="0 0 720 300" role="img" aria-label="{label}">{o}</svg><div class="leg">{leg}</div></div>', cumv


wrank = {r['word']: int(r['rank']) for r in pop}
wk = [wrank.get(w, 10**9) for w in alltok]
known_w = lambda en: sum(r <= en for r in wk) / len(wk) * 100
crow, rows = cliff_rows(f, T, END, known_w, '낱말')
multi = {l: sum(len(r['word']) > 1 for r in pop if r['level'] == l) / sum(r['level'] == l for r in pop) * 100 for l in LV6}
fr = {l: (max(FQ[r['word']] for r in pop if r['level'] == l), min(FQ[r['word']] for r in pop if r['level'] == l)) for l in LV6}
TOTTOK = json.load(open('data/cliff/zh_cliff_all_summary.json'))
perm = lambda l: f'{fr[l][0] / TOTTOK["tokens"] * 1e6:,.0f}~{fr[l][1] / TOTTOK["tokens"] * 1e6:,.0f}번'
FEAT = [('L0', '말의 뼈대', f'나·너 같은 대명사, 的·了·吗 같은 조사, 이다·아니다·있다와 묻는 말, 이유·가정·금지·때를 말하는 틀과 인사. 대부분 한 글자입니다(두 글자 이상 {multi["L0"]:.0f}%). 「자주 쓰는 문장」으로 배우는 범위이고, 대사 100만 낱말에 {perm("L0")} 나옵니다.', '的 · 我 · 你 · 了 · 是 · 不 · 吗 · 什么 · 因为 · 所以 · 别 · 谢谢'),
        ('L1', '기본 동사·형용사', f'날마다 하는 동작, 가족·시간·일, 생각과 느낌을 말하는 낱말. 두 글자 낱말이 절반쯤입니다({multi["L1"]:.0f}%). {perm("L1")}.', '觉得 · 东西 · 应该 · 一起 · 孩子 · 问题 · 工作 · 时间'),
        ('L2', '생활 낱말', f'사람 사이·학교·병원·가게에서 쓰는 낱말과 감정을 말하는 낱말. 두 글자 이상이 {multi["L2"]:.0f}%. {perm("L2")}.', '帮忙 · 参加 · 照片 · 老师 · 医院 · 讨厌 · 照顾 · 不好意思'),
        ('L3', '장면 낱말', f'장면마다 달라지는 일·물건·상태 이름. 두 글자 이상이 {multi["L3"]:.0f}%. {perm("L3")}이라 한 편에 한두 번만 나옵니다.', '周末 · 离婚 · 惊喜 · 困难 · 兴奋 · 厕所 · 运动 · 速度'),
        ('L4', '분야 낱말', f'예술·일·사회 같은 분야에 들어가야 쓰는 낱말. 두 글자 이상이 {multi["L4"]:.0f}%. {perm("L4")}뿐이라 순위가 우연에 가깝습니다.', '投票 · 艺术 · 唱歌 · 关键 · 挑战 · 红色 · 实现 · 工厂')]
feat = ''.join(f'<tr><th>{dot(l)}{l}</th><td class="tx"><b>{a}</b></td><td class="tx">{b}</td><td class="tx zh" lang="zh">{c}</td></tr>' for l, a, b, c in FEAT)
g1, c1 = graph(f, 0, [('L0', END['L0'])], len(f), 'L0 포함', '그 뒤')
g2, c2 = graph(f, END['L0'], [('L1', END['L1'])], len(f), 'L0 제외', '그 뒤')
g3, c3 = graph(f, END['L1'], [('L2', END['L2']), ('L3', END['L3']), ('L4', END['L4'])], len(f), 'L0·L1 제외', '학습범위 밖')
cumT = lambda en: sum(f[:en]) / T * 100


# ⑤ 낱말 목록
def tile(r, k):
    if r['status'].startswith('제외'):
        return f'<li class="x"><span class="rk">—</span><span class="vi" lang="zh">{e(r["word"])}</span><span class="ko">{e(r["status"].replace("제외 — ", ""))}(으)로 제외</span></li>'
    return f'<li><span class="rk">{r["rank"]}</span><span class="vi" lang="zh">{e(r["word"])}</span><span class="rd">{e(r["pinyin"])}</span><span class="ko">{e(r["ko"])}</span></li>'
lists = ''
for l in LV6:
    ws = [r for r in pop if r['level'] == l]; ex = excl[l]
    items = sorted(ws + ex, key=lambda r: int(r['freq_rank']))
    sm = f'{N(int(ws[0]["rank"]))}~{N(int(ws[-1]["rank"]))}위 · 학습 {N(len(ws))}개' + (f' · 제외 {len(ex)}개' if ex else '')
    lists += f'<details class="lv"><summary>{dot(l)}<b>{l}</b><span class="sm">{sm}</span></summary><ul class="tiles">{"".join(tile(r, 0) for r in items)}</ul></details>'
outw = sorted([r for r in pop if r['status'] == '학습범위 밖'] + excl['밖'], key=lambda r: int(r['freq_rank']))
lists += f'<details class="lv"><summary>{dot("밖")}<b>학습범위 밖</b><span class="sm">{N(LAST + 1)}위~ · {N(sum(r["status"] == "학습범위 밖" for r in outw))}개 · 지우지 않고 둠</span></summary><ul class="tiles">{"".join(tile(r, 0) for r in outw)}</ul></details>'
nex = sum(len(v) for v in excl.values())

# ── 중국어에만 있는 것: 한자 구간 ──
HZ = list(csv.DictReader(open('data/cliff/zh_hanzi_all.tsv', encoding='utf-8'), delimiter='\t'))
hf = [int(r['freq']) for r in HZ]; HT = TOTTOK['hanzi_tokens']
def ends_of(freq, start, targets, base):
    s = 0; out = []; ti = 0
    for i in range(start, len(freq)):
        s += freq[i]
        while ti < len(targets) and s / base * 100 >= targets[ti]: out.append(i); ti += 1
    return out
(hb,) = ends_of(hf, 0, [60], HT); (h1,) = ends_of(hf, hb, [55], HT - sum(hf[:hb])); h2, h3, h4 = ends_of(hf, h1, [60, 70, 80], HT - sum(hf[:h1]))
HEND = dict(zip(LV6, [hb, h1, h2, h3, h4]))
hrank = {r['char']: i + 1 for i, r in enumerate(HZ)}
hk = [hrank.get(c, 10**9) for c in allhz]
hrow, hrows = cliff_rows(hf, HT, HEND, lambda en: sum(r <= en for r in hk) / len(hk) * 100, '글자')
HX = 2500; hfx = hf[:HX] + [HT - sum(hf[:HX])]   # 그래프는 2,500자까지, 그 뒤 몫은 분모에만
hg1, _ = graph(hfx, 0, [('L0', hb)], HX, '한자 L0 포함', '그 뒤')
hg2, _ = graph(hfx, hb, [('L1', h1)], HX, '한자 L0 제외', '그 뒤')
hg3, _ = graph(hfx, h1, [('L2', h2), ('L3', h3), ('L4', h4)], HX, '한자 L0·L1 제외', '학습범위 밖')
hko = json.load(open('assets/data/hanzi/hanzi_ko.json'))
hlists = ''; prev = 0
for l in LV6:
    en = HEND[l]
    hlists += f'<details class="lv"><summary>{dot(l)}<b>{l}</b><span class="sm">{N(prev + 1)}~{N(en)}위 · {N(en - prev)}자</span></summary><ul class="tiles">' + ''.join(f'<li><span class="rk">{i + 1}</span><span class="vi" lang="zh">{HZ[i]["char"]}</span><span class="ko">{e(hko.get(HZ[i]["char"], ""))}</span></li>' for i in range(prev, en)) + '</ul></details>'
    prev = en
# 한자를 그 레벨까지 알면 읽을 수 있는 낱말(낱말의 글자를 모두 알 때만 읽는 것으로 셈)
need = {r['word']: max(hrank.get(c, 10**9) for c in r['word']) for r in pop}
lw = [r for r in pop if r['level']]
r_a = r_b = ''
for i, l in enumerate(LV6):
    he = HEND[l]; upto = [r for r in lw if LV6.index(r['level']) <= i]
    r_a += (f'<tr><th>{dot(l)}{l}</th><td>{N(he)}</td><td>{sum(need[r["word"]] <= he for r in lw) / len(lw) * 100:.1f}%</td>'
            f'<td>{sum(FQ[r["word"]] for r in pop if need[r["word"]] <= he) / T * 100:.1f}%</td><td class="grp">{sum(need[r["word"]] <= he for r in upto) / len(upto) * 100:.1f}%<span class="sub">{N(sum(need[r["word"]] <= he for r in upto))}/{N(len(upto))}</span></td></tr>')
    r_b += f'<tr><th>{dot(l)}{l}</th>' + ''.join(f'<td>{sum(need[r["word"]] <= he for r in lw if r["level"] == wl) / sum(r["level"] == wl for r in lw) * 100:.0f}%</td>' for wl in LV6) + '</tr>'
wchars = {c for r in lw for c in r['word']}; wout = sum(hrank.get(c, 10**9) > h4 for c in wchars); wmiss = sum(need[r['word']] > h4 for r in lw)
hread = f'''<section><h2>한자로 읽을 수 있는 낱말</h2>
<p class="mut">한자를 그 레벨까지 다 알 때 읽을 수 있는 낱말의 비율입니다. 낱말을 이루는 글자를 모두 알 때만 읽는 것으로 셌고, 낱말은 모집단 3,000개 기준입니다.</p>
<div class="tw" style="margin-top:14px"><table><thead><tr><th>한자를 여기까지 알면</th><th>아는 글자 수</th><th>학습 낱말 {N(len(lw))}개 중</th><th>대사에 나오는 횟수로 치면</th><th class="grp">같은 레벨까지의 낱말 중</th></tr></thead><tbody>{r_a}</tbody></table></div>
<h2 style="margin-top:22px">낱말 구간별로 나눠 보면</h2>
<div class="tw"><table><thead><tr><th>한자 \\ 낱말</th>{"".join(f"<th>{wl} ({N(sum(r['level'] == wl for r in lw))})</th>" for wl in LV6)}</tr></thead><tbody>{r_b}</tbody></table></div>
<p class="mut" style="margin-top:10px">자주 나오는 낱말일수록 쉬운 글자로 되어 있어서, 횟수로 치면 비율이 훨씬 높습니다. 학습 낱말에 든 한자는 모두 {N(len(wchars))}자이고 그중 {wout}자가 한자 L4({N(h4)}위) 밖이라, L4까지 다 알아도 낱말 {wmiss}개는 읽지 못합니다.</p></section>
'''
pops = ''
if len(sys.argv) > 2 and os.path.exists(sys.argv[2]):
    M = json.load(open(sys.argv[2]))
    pops = '<h2 style="margin-top:22px">모집단 크기별 낱말 끝 순위</h2><div class="tw"><table><thead><tr><th>모집단</th>' + ''.join(f'<th>{l} 끝</th>' for l in LV6) + '<th>전체 대사에서 차지</th></tr></thead><tbody>' + \
        ''.join(f'<tr><th>상위 {N(p["n"])}개{" (정함)" if p["n"] == M.get("pop") else ""}</th>' + ''.join(f'<td>{N(x)}</td>' for x in p['ends'][-5:]) + f'<td>{p["share_all"]:.1f}%</td></tr>' for p in M['pops']) + \
        '<tr><th>전체(뺀 것 없음)</th>' + ''.join(f'<td>{N(x)}</td>' for x in M['word']['ends'][-5:]) + '<td>100.0%</td></tr></tbody></table></div>' + \
        '<p class="mut" style="margin-top:10px">사람 이름과 사전에 없는 말을 뺀 뒤 상위 N개를 100%로 놓고 같은 법으로 끊은 값입니다. 12월 1일에 3,000개로 정했습니다.</p>'

# 새 회화 리뷰 진행(uk 공지 12-02 저녁) — 새 회화를 쓰면 data/review/new_dialogues_zh.json 에 편마다 {id, level, reviewed, in_app} 를 적는다.
NEWF = 'data/review/new_dialogues_zh.json'
NEW = json.load(open(NEWF)) if os.path.exists(NEWF) else {'review_url': '', 'items': []}
rv = ''
for l in ('L1', 'L2', 'L3'):
    xs = [x for x in NEW['items'] if x.get('level') == l]
    rv += f'<tr><th>{dot(l)}{l}</th><td class="m">{meter(len(xs), GOAL[l][2], COL[l])}</td><td>{sum(bool(x.get("reviewed")) for x in xs)}편</td><td>{sum(bool(x.get("in_app")) for x in xs)}편</td></tr>'
rvlink = (f'<a href="{e(NEW["review_url"])}">{e(NEW["review_url"])}</a>' if NEW.get('review_url') else f'없음 — 초안 {len(NEW["items"])}편')
now = datetime.datetime.now()
# ── 지금 상태(uk 12-03 「진행률 아티팩트 모두 업데이트」): 무료 범위·화면 언어·음성·그림·빌드
import glob as _g, urllib.request as _u
def _get(url):
    try:
        return json.load(_u.urlopen(_u.Request(url, headers={'User-Agent': 'curl/8'}), timeout=20))
    except Exception:
        return None
NDRAFT = len(_g.glob('data/review/new_dialogues/l*_new_*.json'))
NPARA = len([f for f in _g.glob('data/review/new_dialogues/_para/*.json')])
CAT = json.load(open('tool/usage_catalog.json'))['pages']
conv = [x for x in CAT if x['page'].startswith('conv/')]
AUD = json.load(open('data/tts/audio_zh.json'))
a_l0 = sum(len(v) for k, v in AUD.items() if k.startswith('l0')); a_cv = sum(len(v) for k, v in AUD.items() if not k.startswith('l0'))
a_min = sum(x['ms'] for v in AUD.values() for x in v) // 60000
UI = json.load(open('data/i18n/ui_src.json'))['keys']
ui_langs = len(_g.glob('assets/data/i18n/*.json')) + 1
ct = {os.path.basename(d): sum(sum(len(k.strip()) > 1 for k in json.load(open(f))) for f in _g.glob(d + '/c*.json')) for d in _g.glob('data/i18n/content_tr/*')}
ct_src = sum(sum(len(r['ko'].strip()) > 1 for r in json.load(open(f))) for f in _g.glob('data/i18n/content_src/*.json'))
art = _get('https://auth.talkverse.uk/art/zh/manifest'); sc = _get('https://auth.talkverse.uk/art/zh/scene/manifest'); lj = _get('https://github.com/talkverselab/talkverse-zh/releases/download/latest/latest.json')
aw = {x['word'] for x in (art or {}).get('items', []) if x.get('key_512') or x.get('key_1024')}
artrow = ''.join(f'<tr><th>{dot(l)}{l}</th><td>{N(sum(1 for r in W if r["level"] == l))}</td><td>{N(sum(1 for r in W if r["level"] == l and r["word"] in aw))}</td><td>{N(sum(1 for r in W if r["level"] == l and r["word"] not in aw))}</td></tr>' for l in LV) if art else '<tr><td colspan="4">서버 목록을 읽지 못했습니다</td></tr>'
scn = f'{N(len(sc["items"]))}장({len({x["episode"] for x in sc["items"]})}편)' if sc else '확인 못 함'
bld = f'안드로이드 빌드 {lj["build"]}({lj["date"][:10]}) — 앱 안 「앱 업데이트」로 받음' if lj else '확인 못 함'
TOPF = 'data/review/status_top.json'   # {"conv": "다 씀 99편", "build": "76 끝(https://…)"} — 바뀔 때마다 고쳐 다시 올린다
TOP = json.load(open(TOPF)) if os.path.exists(TOPF) else {'conv': '', 'build': '아직'}
top2 = f'<section style="border:1px solid var(--line);border-radius:8px;padding:12px 14px;background:var(--card)"><p><b>회화:</b> {e(TOP["conv"])}</p><p><b>빌드:</b> {e(TOP["build"])}</p></section>'
status = f'''<section><h2>지금 상태 — 무료 범위 · 화면 언어 · 음성 · 그림 · 빌드</h2>
<div class="tw"><table><thead><tr><th style="text-align:left">갈래</th><th style="text-align:left">지금</th><th style="text-align:left">남은 것</th></tr></thead><tbody>
<tr><th>무료 범위</th><td class="tx">L0 전부 · L1 절반 · L2~L4 다섯 편씩 — 회화 무료 {sum(x["tier"] == "free" for x in conv)}편 · 이용권 {sum(x["tier"] != "free" for x in conv)}편. 화면 목록 {N(len(CAT))}쪽(무료 {sum(x["tier"] == "free" for x in CAT)}쪽)</td><td class="tx">어느 편을 무료로 둘지는 주제·번호 차례로 골랐습니다. 바꾸려면 말씀해 주세요.</td></tr>
<tr><th>화면 언어 — 문구</th><td class="tx">{ui_langs}개 언어 · 문구 {N(len(UI))}개 모두 번역(서버 반영). 처음 켤 때 고르고 프로필에서 바꿉니다.</td><td class="tx">원어민 검수 없음. 가르치는 말인 중국어(간체) 화면을 목록에서 뺄지 결정 대기.</td></tr>
<tr><th>화면 언어 — 뜻풀이</th><td class="tx">영어 {N(ct.get("en", 0))} / {N(ct_src)}문장(회화 뜻·낱말 뜻·한자 뜻·문법 설명, 서버 반영)</td><td class="tx">영어 밖 20개 언어는 차례 대기. 뜻풀이가 없는 언어는 영어 뜻풀이로 보입니다(다음 빌드부터). 한글 독음은 한국어 화면에서만 보입니다.</td></tr>
<tr><th>음성</th><td class="tx">녹음 {N(a_l0 + a_cv)}줄(약 {a_min}분) — L0 문장 {N(a_l0)}줄 · 회화 {N(a_cv)}줄(남·여 판). 지금 본문과 녹음 본문이 다른 줄 0.</td><td class="tx">기기 음성: 받아쓰기 미달로 뺀 9턴, 언어감각 문장, 회화 앞 「새 단어」 낱말. 대기: 새 회화 {NDRAFT}편(앱에 넣은 뒤).</td></tr>
<tr><th>장면 그림</th><td class="tx">{scn}</td><td class="tx">나머지 편은 그림 작업이 멈춰 있습니다(첫 출시 준비로 보류).</td></tr>
<tr><th>빌드</th><td class="tx">{bld}</td><td class="tx">무선 설치 페이지와 아이폰(TestFlight)은 맥 디스크 여유가 모자라 아직 — 정리 뒤 함께 냅니다.</td></tr>
</tbody></table></div>
<h2 style="margin-top:22px">낱말 그림 — 구간별</h2>
<div class="tw"><table><thead><tr><th>구간</th><th>낱말 수</th><th>그림 있음</th><th>그림 없음</th></tr></thead><tbody>{artrow}</tbody></table></div>
<h2 style="margin-top:22px">사용자가 정할 것</h2>
<p>① 맥 디스크 정리(지금 여유가 기준 30GB에 못 미쳐 아이폰 빌드가 막힘) ② 중국어(간체) 화면을 화면 언어 목록에서 뺄지 ③ 화면 문구 다시 옮기기는 영어·일본어·베트남어까지 끝, 나머지 17개 언어는 사용량 한도가 풀리는 12월 8일 뒤 ④ 시험 대비 메뉴의 이름과 범위 ⑤ L0 문장 12개 묶음·지도 핀을 넣을지 ⑥ 부록에 넣을 내용 ⑦ 언어감각 문장·새 단어 낱말도 녹음으로 구울지</p></section>
"""'''.replace('\"\"\"', '')
page = f'''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
<title>중국어 절벽구간과 진행률</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans+KR:wght@400;500;700;900&family=Noto+Sans+SC:wght@500;700&display=swap">
<style>
/* 배치: 위에 진행률 표 둘, 그 아래 「낱말 수 대 커버율」 두 줄 막대로 절벽을 보여 주고 구간 표·그래프·구간별 낱말 타일(베트남어 페이지와 같은 틀) */
:root{{--bg:#f6f8f7;--card:#fff;--fg:#17211e;--mut:#5d6b66;--line:#dbe3df;
--c0:#d9363e;--c1:#e07a1c;--c2:#b58a00;--c3:#1f8a6b;--c4:#7d8a94;--c5:#2f6fb5;--c6:#7a55b8;--rest:#cfd6d3;
--kr:"Noto Sans KR",system-ui,sans-serif;--vi:"Noto Sans SC","PingFang SC","Noto Sans KR",system-ui,sans-serif}}
@media (prefers-color-scheme:dark){{:root:not([data-theme="light"]){{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--c0:#f0646b;--c1:#f09a4a;--c2:#d9b23a;--c3:#4fc3a0;--c4:#93a1ab;--c5:#6aa5e6;--c6:#ab8be6;--rest:#3a4541;color-scheme:dark}}}}
:root[data-theme="dark"]{{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--c0:#f0646b;--c1:#f09a4a;--c2:#d9b23a;--c3:#4fc3a0;--c4:#93a1ab;--c5:#6aa5e6;--c6:#ab8be6;--rest:#3a4541;color-scheme:dark}}
body{{background:var(--bg);color:var(--fg);font-family:var(--kr);font-size:15px;line-height:1.65;padding-block:28px 56px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}}
main{{max-width:920px;margin:0 auto;display:flex;flex-direction:column;gap:28px}}
h1{{font-size:28px;font-weight:900;margin:0;text-wrap:balance}}
h2{{font-size:18px;font-weight:700;margin:0 0 10px}}
p{{margin:0;max-width:62ch}} .mut{{color:var(--mut)}}
.c0{{background:var(--c0)}}.c1{{background:var(--c1)}}.c2{{background:var(--c2)}}.c3{{background:var(--c3)}}.c4{{background:var(--c4)}}.c5{{background:var(--c5)}}.c6{{background:var(--c6)}}.rest{{background:var(--rest)}}
.bars{{display:grid;grid-template-columns:auto 1fr;gap:10px 12px;align-items:center}}
.bars .lab{{font-size:13px;color:var(--mut);white-space:nowrap}}
.bar{{display:flex;height:34px;border-radius:6px;overflow:hidden;gap:2px;min-width:0}}
.bar span{{display:flex;align-items:center;justify-content:center;min-width:3px}}
.bar b{{color:#fff;font-size:12px;font-weight:700}}
.dot{{display:inline-block;width:10px;height:10px;border-radius:50%;margin-right:7px}}
.tw{{overflow-x:auto}}
table{{border-collapse:collapse;width:100%;min-width:640px;font-variant-numeric:tabular-nums}}
th,td{{padding:8px 10px;border-bottom:1px solid var(--line);text-align:right;white-space:nowrap}}
thead th{{font-size:12px;color:var(--mut);font-weight:500;vertical-align:bottom;white-space:normal}}
tbody th,th:first-child{{text-align:left}} tbody th{{font-weight:700}}
.grp{{border-left:1px solid var(--line)}}
.lv{{border-top:1px solid var(--line);padding:10px 0}}
summary{{cursor:pointer;display:flex;flex-wrap:wrap;align-items:center;gap:4px 10px;font-size:16px}}
summary:focus-visible{{outline:2px solid var(--c3);outline-offset:3px}}
.sm{{font-size:13px;color:var(--mut)}}
.tiles{{list-style:none;margin:12px 0 4px;padding:0;display:grid;grid-template-columns:repeat(auto-fill,minmax(104px,1fr));gap:8px}}
.tiles li{{background:var(--card);border:1px solid var(--line);border-radius:6px;padding:7px 8px;display:flex;flex-direction:column;min-width:0}}
.rk{{font-size:10px;color:var(--mut);font-variant-numeric:tabular-nums}}
.vi,.zh{{font-family:var(--vi)}}.vi{{font-weight:600;font-size:17px;line-height:1.3}}
.rd{{font-size:12px;color:var(--mut)}} .ko{{font-size:12px;overflow-wrap:anywhere}}
svg{{width:100%;height:auto;display:block}}.g{{stroke:var(--line);stroke-width:1}}.cut{{stroke:var(--fg);stroke-width:1;stroke-dasharray:3 3}}.ax{{fill:var(--mut);font-size:11px;font-family:var(--kr)}}.leg{{display:flex;flex-wrap:wrap;gap:4px 14px;font-size:13px;margin:8px 0 0}}.fig{{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:12px}}.tiles li.x{{opacity:.55;border-style:dashed}}.tiles li.x .vi{{text-decoration:line-through;text-decoration-thickness:1px}}
.mt{{display:inline-block;width:70px;height:8px;border-radius:4px;background:var(--line);overflow:hidden;vertical-align:middle;margin-right:6px}}.mt span{{display:block;height:100%}}.mv{{font-size:12px;color:var(--mut)}}td.m{{white-space:nowrap;text-align:left}}
.sub{{display:block;font-size:11px;color:var(--mut);font-weight:400}}td.tx{{text-align:left;white-space:normal;min-width:120px}}
</style></head><body>
<main>
<header><h1>중국어 절벽구간과 진행률</h1>
<p class="mut">{now.year}년 {now.month}월 {now.day}일 {now:%H:%M} 기준입니다. 확정한 절벽구간 다섯 단계(L0 1~{N(END["L0"])}위 · L1 ~{N(END["L1"])} · L2 ~{N(END["L2"])} · L3 ~{N(END["L3"])} · L4 ~{N(END["L4"])}위, 낱말 단위 · 모집단 3,000개)로 회화와 낱말이 어디까지 됐는지 정리했고, 아래쪽에 구간을 끊은 방법과 그래프, 낱말 목록을 붙였습니다. 회화는 {len(eps)}편입니다. 맨 아래에 중국어에만 있는 한자 구간을 따로 붙였습니다.</p></header>
{top2}
<section><h2>레벨의 뜻과 회화 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">뜻</th><th style="text-align:left">형식</th><th>지금 있는 것</th><th style="text-align:left">새로 쓰는 회화 / 목표</th><th style="text-align:left">상태</th></tr></thead><tbody>{r1}</tbody></table></div>
<p class="mut" style="margin-top:10px">옛 회화 {len(eps)}편은 장면(여행·생활·연애 등)을 먼저 정하고 쓴 것이라 대부분 L4에 두고 주제별로 나눴습니다. 그중 쓸 만한 편만 L1~L3에 남겼습니다. 낱말의 {KEEP_COV}% 이상을 알고 그 레벨 밖 낱말이 {KEEP_OUT}종류 이하이면서, 그 레벨 구간의 낱말을 L2는 3종류 이상, L3는 4종류 이상 쓰는 편입니다. L1~L3의 나머지는 절벽구간 낱말에 맞춰 새로 씁니다. 「새로 쓰는 회화 / 목표」는 절벽구간 낱말에 맞춰 새로 쓴 편 수와 목표 편 수입니다. 목표 편 수(L1 40 · L2 30 · L3 40)는 기준일 뿐이라 조금 적거나 많아도 됩니다. L0 문장 {len(L0S)}개는 검수 없이 바로 앱에 넣은 판입니다.</p></section>
<section><h2>레벨별 낱말 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수(지금)</th><th>회화 편 수(예정)</th><th>학습 낱말</th><th>제외</th><th>목표({PCT}%)</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말 / 목표</th><th>더 넣을 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>{r2}</tbody></table></div>
<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은 이런 뜻입니다. 예를 들어 L1 줄은, L0 문장과 L1 회화를 모두 공부한 사람이 L1 낱말 {N(WS["L1"]["learn"])}개 가운데 실제로 한 번이라도 본 낱말 수입니다. 목표는 학습 낱말의 {PCT}%입니다. 「더 넣을 낱말」이 목표까지 남은 수이고, 새 회화로 채웁니다. L4는 주제별로 골라 배우는 단계라 낱말 목표를 두지 않습니다. 오른쪽 칸은 레벨과 상관없이 앱의 어느 회화·문장에든 나오는 낱말 수입니다. 「제외」는 그 구간 자리에 있던 사람 이름과 사전에 없는 말입니다. 뜻풀이와 병음은 앱 단어장에 있는 낱말에만 붙어 있습니다.</p></section>
<section><h2>새 회화 리뷰 진행</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">쓴 편 / 목표</th><th>사용자 리뷰를 마친 편</th><th>앱에 넣은 편</th></tr></thead><tbody>{rv}</tbody></table></div>
<p class="mut" style="margin-top:10px">리뷰 페이지: {rvlink}. 새 회화 밑글 확정 {NDRAFT}/{NDRAFT}편 — 밑글을 그대로 본문으로 씁니다(12월 3일 정함). 전편을 한 번 더 읽어 어색한 줄만 고쳐 앱에 넣었습니다(빌드 78). 사용자 리뷰·음성은 아직입니다.</p>
<p class="mut" style="margin-top:6px">L0 「자주 쓰는 문장」 {len(L0S)}개는 검수·리뷰 없이 바로 앱에 넣었습니다(사용자 12-02 「L0는 리뷰없이 바로 게시」). 리뷰 페이지는 없습니다.</p></section>
{status}
<h1 style="margin-top:14px">절벽구간</h1>
<section><h2>구간 — L0 · L1 · L2 · L3 · L4</h2>
{bars(rows, ("낱말 수", 100 - cumT(LAST)))}
<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>덮는 몫</th><th>전체 누적</th><th>낱말 100개당 %p</th><th class="grp">지금 회화 {len(eps)}편에서 아는 낱말(누적)</th></tr></thead><tbody>{crow}</tbody></table></div><h2 style="margin-top:22px">구간별 특징</h2><div class="tw"><table><thead><tr><th>구간</th><th style="text-align:left">성격</th><th style="text-align:left">어떤 낱말인가</th><th style="text-align:left">보기</th></tr></thead><tbody>{feat}</tbody></table></div>
<p class="mut" style="margin-top:10px">학습 범위는 1~{N(LAST)}위이고, 그 뒤는 학습범위 밖입니다. 순위는 사람 이름과 사전에 없는 말을 뺀 뒤 다시 매긴 것이고, 그 상위 3,000개를 100%로 놓았습니다.</p>
<p class="mut" style="margin-top:6px">끊는 법: L0는 전체의 60%. L1은 L0를 뺀 나머지의 55%. L2 · L3 · L4는 L0 · L1을 뺀 나머지의 60 · 70 · 80%. 끝 순위는 그 문턱을 넘기 직전 순위입니다.</p></section>
<section><h2>그래프 1 — L0 포함, 전체 낱말로</h2>{g1}
<p class="mut" style="margin-top:8px">세로는 모집단 3,000개에서 차지하는 누적 몫입니다. 낱말 {N(END["L0"])}개가 {cumT(END["L0"]):.0f}%를 덮습니다.</p></section>
<section><h2>그래프 2 — L0 제외, {N(END["L0"] + 1)}위부터 남은 낱말로</h2>{g2}
<p class="mut" style="margin-top:8px">L0가 덮는 {cumT(END["L0"]):.0f}%를 빼고 남은 {100 - cumT(END["L0"]):.0f}%를 100%로 놓았습니다. 그 55%에 닿는 {N(END["L1"])}위가 L1의 끝입니다.</p></section>
<section><h2>그래프 3 — L0 · L1 제외, {N(END["L1"] + 1)}위부터 남은 낱말로</h2>{g3}
<p class="mut" style="margin-top:8px">L0 · L1이 덮는 {cumT(END["L1"]):.0f}%를 빼고 남은 {100 - cumT(END["L1"]):.0f}%를 100%로 놓았습니다. 60 · 70 · 80%에서 끊어 L2 · L3 · L4가 됩니다.</p></section>
<section><h2>낱말 목록 — {N(LAST)}위가 기준</h2>
<p class="mut">가르치지 않을 낱말 {N(nex)}개는 지우지 않고 「○○로 제외」라고 적었고, {N(LAST + 1)}위부터는 「학습범위 밖」으로 두었습니다. 제외는 사전의 사람 이름 표시와 사전에 없는 말을 자동으로 잡은 것이라, 잘못 붙은 조각이 조금 남아 있을 수 있습니다. 뜻이 비어 있는 낱말은 앱 단어장에 아직 없는 낱말입니다.</p>
<div style="margin-top:14px">{lists}</div></section>
<h1 style="margin-top:14px">한자 구간</h1>
<section><h2>구간 — 한자 한 글자를 단위로</h2>
<p class="mut">중국어는 낱말과 한자 두 단위를 함께 씁니다(12월 1일 정함). 한자는 뺀 것 없이 글자 전체를 100%로 놓고 같은 법으로 끊었습니다.</p>
{bars(hrows, ("글자 수", 100 - sum(hf[:h4]) / HT * 100))}
<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>글자 수</th><th>덮는 몫</th><th>전체 누적</th><th>글자 100개당 %p</th><th class="grp">지금 회화 {len(eps)}편에서 아는 글자(누적)</th></tr></thead><tbody>{hrow}</tbody></table></div>{pops}</section>
{hread}<section><h2>한자 그래프 1 — L0 포함</h2>{hg1}</section>
<section><h2>한자 그래프 2 — L0 제외, {N(hb + 1)}위부터</h2>{hg2}</section>
<section><h2>한자 그래프 3 — L0 · L1 제외, {N(h1 + 1)}위부터</h2>{hg3}
<p class="mut" style="margin-top:8px">가로축은 2,500자까지입니다.</p></section>
<section><h2>한자 목록 — {N(h4)}위가 기준</h2><div style="margin-top:6px">{hlists}</div></section>
</main>
</body></html>
'''
open(sys.argv[1], 'w', encoding='utf-8').write(page)
if len(sys.argv) > 3:   # 한자 구간만 따로 한 장(사용자 12-02 「한자 절벽구간 만들어서 보여줘」)
    head = page[:page.index('<main>')].replace('<title>중국어 절벽구간과 진행률</title>', '<title>중국어 한자 절벽구간</title>')
    body = page[page.index('<h1 style="margin-top:14px">한자 구간</h1>'):]
    body = body.replace('<h1 style="margin-top:14px">한자 구간</h1>', f'<header><h1>중국어 한자 절벽구간</h1><p class="mut">{now.year}년 {now.month}월 {now.day}일 기준입니다. 영화·드라마 대사에 나온 한자를 글자 하나씩 세어, 많이 나오는 순서로 다섯 구간(L0·L1·L2·L3·L4)으로 끊었습니다. {N(h4)}자를 알면 대사에 나오는 글자의 {sum(hf[:h4]) / HT * 100:.0f}%를 읽습니다.</p></header>', 1)
    if pops: body = body.replace(pops, '<p class="mut" style="margin-top:10px">끊는 법: L0는 전체의 60%. L1은 L0를 뺀 나머지의 55%. L2 · L3 · L4는 L0 · L1을 뺀 나머지의 60 · 70 · 80%. 끝 순위는 그 문턱을 넘기 직전 순위입니다. 「아는 글자」는 그 구간까지 다 알 때 지금 회화 대사의 글자 가운데 읽을 수 있는 비율입니다.</p>', 1)
    body = body.replace('<h2>한자 그래프 ', '<h2>그래프 ').replace('중국어는 낱말과 한자 두 단위를 함께 씁니다(12월 1일 정함). 한자는', '한자는')
    open(sys.argv[3], 'w', encoding='utf-8').write(head + '<main>\n' + body)
print('편', len(eps), dict(cnt), '· L4 주제', {t: sum(x['cls'] == 'L4' and x['topic'] == t for x in eps) for t in TOPICS})
print({l: WS[l] for l in LV})
print('낱말 끝', [END[l] for l in LV6], '한자 끝', [HEND[l] for l in LV6], '·', len(page), 'bytes')
