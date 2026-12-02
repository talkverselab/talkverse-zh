#!/usr/bin/env python3
"""진행률 페이지(레벨별 회화·낱말, 회화별 구간 낱말 커버율) → 인자로 준 HTML(아티팩트로 올린다). uk 공지 12-02 「레벨의 뜻과 회화 다시 쓰기」.
  ~/.venvs/zh/bin/python tools/review/progress_zh.py <출력.html>
먼저 tools/cliff/cliff_levels_zh.py 를 돌려 data/review/cliff_words_zh.csv 를 만들어 둘 것. 분류 결과는 data/review/cliff_classify_zh.csv."""
import csv, json, glob, re, os, sys, html, collections, datetime
import jieba
jieba.setLogLevel(60)
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
e = html.escape
HAN = re.compile(r'[一-鿿]')
LV = ['L0', 'L1', 'L2', 'L3', 'L4']; RK = {l: i for i, l in enumerate(LV)}
W = list(csv.DictReader(open('data/review/cliff_words_zh.csv', encoding='utf-8-sig')))
lvof = {r['word']: ('L0' if r['level'] in ('L0A', 'L0B') else r['level']) for r in W if r['status'] == '학습'}
learn = {l: [w for w, x in lvof.items() if x == l] for l in LV}
excl = sum(r['status'].startswith('제외') for r in W); beyond = sum(r['status'] == '학습범위 밖' for r in W)
GOAL = {'L0': ('화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', None), 'L1': ('챗으로 갈 수 있는 교두보', '짧은 채팅(8줄)', 40), 'L2': ('친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(8~12줄)', 30),
        'L3': ('일상 회화 가능', '장면 회화', 40), 'L4': ('원하는 분야의 이야기 가능', '다섯 주제로 나눔', None)}  # 사용자 12-02 확정 문구·목표 편 수(L1 40·L2 30·L3 40 — 기준일 뿐)
KEEP_COV, KEEP_OUT, BAND = 90, 4, {'L1': 0, 'L2': 3, 'L3': 4}   # vi 의 「남길 기준」
PCT = 95
HZ = [r['char'] for r in csv.DictReader(open('data/cliff/zh_hanzi_all.tsv', encoding='utf-8'), delimiter='\t')]
HEND = {'L3': 1201, 'L4': 1480}   # 한자 기준 끝 순위(96·129·469·1,014·1,201·1,480, cliff_levels_zh.py)
hrank = {c: i + 1 for i, c in enumerate(HZ)}
TOPIC = {'travel': '여행', 'survival': '생활', 'life': '생활', 'love': '연애', 'friends': '친구·문화', 'culture': '친구·문화', 'work': '일·공부', 'study': '일·공부'}
TOPICS = ['여행', '생활', '연애', '친구·문화', '일·공부']


def toks(t):
    return [''.join(HAN.findall(w)) for w in jieba.lcut(re.sub(r'\{[^}]*\}', '', t)) if HAN.search(w)]


eps = []; seen = {l: set() for l in LV}
for fn in sorted(glob.glob('assets/data/dialogues/R[1-4]/*/*.json')):
    d = json.load(open(fn)); old = 'L' + fn.split('/')[3][1]
    tk = [w for t in d['turns'] for w in toks(t.get('zh', ''))]
    if not tk: continue
    lv = [RK.get(lvof.get(w), 9) for w in tk]; types = {w: RK.get(lvof.get(w), 9) for w in tk}
    cov = {l: sum(x <= RK[l] for x in lv) / len(lv) * 100 for l in LV}
    part = [sum(x == i for x in lv) / len(lv) * 100 for i in range(5)] + [sum(x == 9 for x in lv) / len(lv) * 100]
    hz = [hrank.get(c, 10**9) for t in d['turns'] for c in HAN.findall(re.sub(r'\{[^}]*\}', '', t.get('zh', '')))]
    hcov = {k: sum(r <= v for r in hz) / len(hz) * 100 for k, v in HEND.items()}
    out = {l: sum(x > RK[l] for x in types.values()) for l in LV}
    band = {l: sum(x == RK[l] for x in types.values()) for l in LV}
    cls = next((l for l in ('L1', 'L2', 'L3') if cov[l] >= KEEP_COV and out[l] <= KEEP_OUT and band[l] >= BAND[l]), 'L4')
    seen[cls] |= {w for w in types if w in lvof}
    eps.append(dict(id=d['id'], title=d.get('title', ''), old=old, cls=cls, turns=len(d['turns']), n=len(tk), cov=cov, out=out, band=band, kind=d.get('kind') or '', topic=TOPIC.get(fn.split('/')[4], '생활'), part=part, hcov=hcov))
with open('data/review/cliff_classify_zh.csv', 'w', encoding='utf-8-sig', newline='') as f:
    cw = csv.writer(f); cw.writerow(['id', 'old_level', 'class', 'turns', 'tokens'] + [f'cov_{l}' for l in LV] + ['out_types_L4', 'kind', 'topic'])
    for x in eps: cw.writerow([x['id'], x['old'], x['cls'], x['turns'], x['n']] + [f"{x['cov'][l]:.1f}" for l in LV] + [x['out']['L4'], x['kind'], x['topic']])
allseen = set().union(*seen.values()); cum = set(); WS = {}
for l in LV:
    cum |= seen[l]; ws = learn[l]
    WS[l] = dict(learn=len(ws), upto=sum(w in cum for w in ws), any=sum(w in allseen for w in ws))
cnt = collections.Counter(x['cls'] for x in eps); move = collections.Counter((x['old'], x['cls']) for x in eps)
avg = lambda xs: sum(xs) / len(xs) if xs else 0
meter = lambda a, b: f'<div class="mt"><span style="width:{min(100, a / b * 100 if b else 0):.0f}%"></span></div><span class="mv">{a:,}/{b:,} · {(a / b * 100 if b else 0):.0f}%</span>'
N = lambda n: f'{n:,}'
rows1 = ''
for l in LV:
    g = GOAL[l]
    if l == 'L0': rows1 += f'<tr><th>L0</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>문장 0개</td><td class="m">—</td><td class="tx">중국어앱에는 아직 「자주 쓰는 문장」 과정이 없습니다. 새로 만들어야 합니다.</td></tr>'; continue
    if l == 'L4': rows1 += f'<tr><th>L4</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>{cnt[l]}편<span class="sub">옛 {cnt[l]} · 새 0</span></td><td class="m">—</td><td class="tx">{" · ".join(f"{t} {sum(x['cls'] == 'L4' and x['topic'] == t for x in eps)}" for t in TOPICS)}</td></tr>'; continue
    rows1 += f'<tr><th>{l}</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>{cnt[l]}편<span class="sub">옛 {cnt[l]} · 새 0</span></td><td class="m">{meter(0, g[2])}</td><td class="tx">새 회화는 아직 쓰지 않음</td></tr>'
rows2 = ''
for l in LV:
    w = WS[l]; goal = round(w['learn'] * PCT / 100); nn = '문장 0개' if l == 'L0' else f'{cnt[l]}편'
    if l == 'L4': rows2 += f'<tr><th>{l}</th><td>{nn}</td><td>{cnt[l]}편</td><td>{N(w["learn"])}</td><td>—</td><td class="m"><span class="mv">{N(w["upto"])}개 · 목표 없음</span></td><td>—</td><td class="m">{meter(w["any"], w["learn"])}</td></tr>'; continue
    rows2 += f'<tr><th>{l}</th><td>{nn}</td><td>{"문장" if l == "L0" else f"{cnt[l] + GOAL[l][2]}편"}</td><td>{N(w["learn"])}</td><td>{N(goal)}</td><td class="m">{meter(w["upto"], goal)}</td><td>{N(max(goal - w["upto"], 0))}</td><td class="m">{meter(w["any"], w["learn"])}</td></tr>'
rows3 = ''.join(f'<tr><th>옛 {o}</th>' + ''.join(f'<td>{move[(o, c)] or "—"}</td>' for c in ('L1', 'L2', 'L3', 'L4')) + f'<td>{sum(move[(o, c)] for c in LV)}</td><td>{avg([x["cov"]["L1"] for x in eps if x["old"] == o]):.0f}</td><td>{avg([x["cov"]["L3"] for x in eps if x["old"] == o]):.0f}</td><td>{avg([x["cov"]["L4"] for x in eps if x["old"] == o]):.0f}</td></tr>' for o in ('L1', 'L2', 'L3', 'L4'))
SEG = ['s0', 's1', 's2', 's3', 's4', 'so']
def eprow(x):
    bar = ''.join(f'<span class="{c}" style="width:{v:.1f}%"></span>' for c, v in zip(SEG, x['part']) if v > 0)
    return (f'<tr><th>{e(x["title"]) or e(x["id"])}<span class="sub">{e(x["id"])} · 옛 {x["old"]} · {x["turns"]}줄</span></th><td class="bar"><div class="sb">{bar}</div></td>'
            + ''.join(f'<td>{v:.0f}</td>' for v in x['part']) + f'<td>{x["hcov"]["L3"]:.0f}</td><td>{x["hcov"]["L4"]:.0f}</td></tr>')
HEAD = '<thead><tr><th>회화</th><th>대사 낱말의 구간별 몫</th><th>L0 (%)</th><th>L1</th><th>L2</th><th>L3</th><th>L4</th><th>범위 밖</th><th>한자 L3 까지 (%)</th><th>한자 L4 까지 (%)</th></tr></thead>'
def block(name, xs):
    xs = sorted(xs, key=lambda x: x['part'][5])
    return f'<details><summary>{name} — {len(xs)}편 <small>범위 밖 낱말이 적은 순</small></summary><div class="scroll in"><table>{HEAD}<tbody>{"".join(eprow(x) for x in xs)}</tbody></table></div></details>'
det = '<p class="lg"><span class="k s0"></span>L0 <span class="k s1"></span>L1 <span class="k s2"></span>L2 <span class="k s3"></span>L3 <span class="k s4"></span>L4 <span class="k so"></span>범위 밖</p>'
for c in ('L1', 'L2', 'L3'):
    xs = [x for x in eps if x['cls'] == c]
    det += block(c, xs) if xs else f'<p class="mute">{c}: 기준을 채운 옛 회화가 없습니다.</p>'
for t in TOPICS:
    xs = [x for x in eps if x['cls'] == 'L4' and x['topic'] == t]
    det += block(f'L4 · {t}', xs) if xs else f'<p class="mute">L4 · {t}: 옛 회화가 없습니다.</p>'
near = sorted(eps, key=lambda x: -x['cov']['L3'])[:1]
best = near[0] if near else None
page = f'''<title>중국어 절벽구간과 진행률</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+KR:wght@400;500;600&display=swap">
<style>
/* 배치: 한 단 보고서 — 결론 → 레벨의 뜻과 편 수 → 레벨별 낱말 → 옛 단계가 어디로 갔나 → 회화별 표 */
:root{{--bg:#f7f8f6;--panel:#ffffff;--ink:#1c2422;--mute:#5d6b67;--line:#dbe1dd;--accent:#0b6e63;--track:#e6ebe8;--s0:#0a4f47;--s1:#0f7a6d;--s2:#3aa596;--s3:#7fc8bc;--s4:#bfe4dd;--so:#c9b08a;--text:'IBM Plex Sans KR',system-ui,-apple-system,'Apple SD Gothic Neo','Malgun Gothic',sans-serif}}
@media (prefers-color-scheme:dark){{:root:not([data-theme="light"]){{--bg:#121615;--panel:#1a201e;--ink:#e6ece9;--mute:#9aa8a3;--line:#2e3835;--accent:#4fc4b3;--track:#2a3330;--s0:#c9f0e8;--s1:#86d6c8;--s2:#4bb3a3;--s3:#2a8578;--s4:#1c5a52;--so:#8a744f;color-scheme:dark}}}}
:root[data-theme="dark"]{{--bg:#121615;--panel:#1a201e;--ink:#e6ece9;--mute:#9aa8a3;--line:#2e3835;--accent:#4fc4b3;--track:#2a3330;--s0:#c9f0e8;--s1:#86d6c8;--s2:#4bb3a3;--s3:#2a8578;--s4:#1c5a52;--so:#8a744f;color-scheme:dark}}
body{{background:var(--bg);color:var(--ink);font-family:var(--text);font-size:15px;line-height:1.65}}
.wrap{{max-width:920px;margin:0 auto;padding-block:28px 56px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));display:flex;flex-direction:column;gap:28px}}
h1{{font-size:26px;font-weight:600;margin:0;text-wrap:balance}}h2{{font-size:19px;font-weight:600;margin:0}}p{{margin:0;max-width:68ch}}.mute{{color:var(--mute)}}.lead{{font-size:16px}}
.sec{{display:flex;flex-direction:column;gap:12px}}.scroll{{overflow-x:auto;border:1px solid var(--line);border-radius:8px;background:var(--panel)}}.scroll.in{{border:0;border-top:1px solid var(--line);border-radius:0}}
table{{border-collapse:collapse;width:100%;font-variant-numeric:tabular-nums;font-size:13.5px}}th,td{{padding:7px 10px;text-align:right;white-space:nowrap;border-bottom:1px solid var(--line)}}
thead th{{font-weight:500;color:var(--mute);font-size:12px;white-space:normal;vertical-align:bottom}}th:first-child{{text-align:left;font-weight:600}}tbody th{{white-space:normal;min-width:120px}}tr:last-child>*{{border-bottom:0}}
td.tx{{text-align:left;white-space:normal;min-width:130px}}td.m{{min-width:150px}}.sub{{display:block;font-weight:400;font-size:11px;color:var(--mute)}}
.mt{{height:6px;background:var(--track);border-radius:3px;overflow:hidden;margin-bottom:2px}}.mt span{{display:block;height:100%;background:var(--accent);border-radius:3px}}.mv{{font-size:12px;color:var(--mute)}}
.sb{{display:flex;gap:1px;height:12px;min-width:160px;border-radius:3px;overflow:hidden}}.sb span{{display:block;height:100%}}.s0{{background:var(--s0)}}.s1{{background:var(--s1)}}.s2{{background:var(--s2)}}.s3{{background:var(--s3)}}.s4{{background:var(--s4)}}.so{{background:var(--so)}}td.bar{{min-width:170px}}
.lg{{font-size:12.5px;color:var(--mute);display:flex;flex-wrap:wrap;gap:4px 12px;align-items:center}}.k{{display:inline-block;width:12px;height:12px;border-radius:2px;margin-right:-8px}}
details{{background:var(--panel);border:1px solid var(--line);border-radius:8px}}summary{{cursor:pointer;padding:9px 12px;font-weight:500}}summary small{{color:var(--mute);font-weight:400}}summary:focus-visible{{outline:2px solid var(--accent);outline-offset:2px}}
</style>
<div class="wrap">
<header class="sec"><h1>중국어 절벽구간과 진행률</h1>
<p class="lead">지금 회화 {len(eps)}편을 확정한 절벽구간(낱말 모집단 3,000개, 학습 낱말 {N(sum(len(v) for v in learn.values()))}개)으로 분류하면, L1~L3 에 남길 기준을 채운 편은 {cnt["L1"] + cnt["L2"] + cnt["L3"]}편이고 {cnt["L4"]}편이 L4 로 갑니다. L1~L3 회화는 새로 써야 합니다.</p>
<p class="mute">{datetime.date.today().isoformat()} 기준. 새 회화는 아직 쓰지 않았습니다. 앱 화면도 그대로입니다.</p></header>
<section class="sec"><h2>레벨의 뜻과 회화 목표</h2>
<div class="scroll"><table><thead><tr><th>레벨</th><th>뜻</th><th>형식</th><th>지금 있는 편 수</th><th>새로 쓰는 회화 / 목표</th><th>상태</th></tr></thead><tbody>{rows1}</tbody></table></div>
<p class="mute">남길 기준: 그 레벨까지의 낱말이 대사 낱말의 {KEEP_COV}% 이상, 레벨 밖 낱말 {KEEP_OUT}종 이하, 그 구간 낱말이 L2 는 3종·L3 는 4종 이상. 못 채우면 L4.</p></section>
<section class="sec"><h2>레벨별 낱말 목표</h2>
<p>목표는 L1~L3 학습 낱말의 {PCT}%를, L0 문장과 그 레벨까지의 회화를 다 공부한 사람이 한 번은 만나는 것입니다. L4 는 주제별로 골라 배우는 단계라 낱말 목표가 없습니다. 지금은 L0 문장이 없고 L1~L3 회화가 거의 없어 값이 낮습니다.</p>
<div class="scroll"><table><thead><tr><th>레벨</th><th>회화 편 수 (지금)</th><th>회화 편 수 (예정)</th><th>학습 낱말</th><th>목표 ({PCT}%)</th><th>그 레벨까지 배우면서 만나는 낱말</th><th>더 넣을 낱말</th><th>전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>{rows2}</tbody></table></div>
<p class="mute">3,000개 모집단 가운데 L4 뒤 {N(beyond)}개는 「학습범위 밖」, 사람 이름·사전에 없는 말 {N(excl)}개는 「제외」로 목록에 남겨 두었습니다.</p></section>
<section class="sec"><h2>옛 단계가 어디로 갔나</h2>
<p>옛 단계별로 새 분류와, 대사 낱말 가운데 그 레벨까지 아는 낱말의 평균 비율입니다. 옛 네 단계의 비율이 비슷해서 옛 단계는 낱말 난이도와 맞지 않습니다.</p>
<div class="scroll"><table><thead><tr><th>옛 단계</th><th>→ L1</th><th>→ L2</th><th>→ L3</th><th>→ L4</th><th>편 수</th><th>L1 까지 아는 낱말 (평균 %)</th><th>L3 까지 (평균 %)</th><th>L4 까지 (평균 %)</th></tr></thead><tbody>{rows3}</tbody></table></div></section>
<section class="sec"><h2>회화별 구간 낱말 커버율</h2>
<p>편마다 대사 낱말이 어느 구간에 몇 %씩 있는지입니다. 사람 이름과 모집단 밖 낱말은 「범위 밖」입니다. 오른쪽 두 열은 한자 기준(끝 순위 1,201 · 1,480)으로 아는 글자의 비율입니다.</p>{det}</section>
<!--CLIFF-->
</div>'''
open(sys.argv[1], 'w', encoding='utf-8').write(page)
print('편', len(eps), dict(cnt)); print('옛→새', dict(move)); print({l: WS[l] for l in LV})
print('L3까지 가장 높은 편', best['id'], round(best['cov']['L3'], 1), '밖', best['out']['L3']) if best else None
print('평균 커버(L1/L2/L3/L4)', [round(avg([x['cov'][l] for x in eps]), 1) for l in ('L1', 'L2', 'L3', 'L4')])
