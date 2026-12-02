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
GOAL = {'L0': ('화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', None), 'L1': ('챗으로 갈 수 있는 교두보', '짧은 채팅(8줄)', 30), 'L2': ('친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(8~12줄)', 30),
        'L3': ('일상 회화 가능', '장면 회화', 40), 'L4': ('원하는 분야의 이야기 가능', '다섯 주제로 나눔', None)}  # 사용자 12-02 확정 문구. 편 수는 vi 계획을 기준 삼은 어림
KEEP_COV, KEEP_OUT, BAND = 90, 4, {'L1': 0, 'L2': 3, 'L3': 4}   # vi 의 「남길 기준」
PCT = 95


def toks(t):
    return [''.join(HAN.findall(w)) for w in jieba.lcut(re.sub(r'\{[^}]*\}', '', t)) if HAN.search(w)]


eps = []; seen = {l: set() for l in LV}
for fn in sorted(glob.glob('assets/data/dialogues/R[1-4]/*/*.json')):
    d = json.load(open(fn)); old = 'L' + fn.split('/')[3][1]
    tk = [w for t in d['turns'] for w in toks(t.get('zh', ''))]
    if not tk: continue
    lv = [RK.get(lvof.get(w), 9) for w in tk]; types = {w: RK.get(lvof.get(w), 9) for w in tk}
    cov = {l: sum(x <= RK[l] for x in lv) / len(lv) * 100 for l in LV}
    out = {l: sum(x > RK[l] for x in types.values()) for l in LV}
    band = {l: sum(x == RK[l] for x in types.values()) for l in LV}
    cls = next((l for l in ('L1', 'L2', 'L3') if cov[l] >= KEEP_COV and out[l] <= KEEP_OUT and band[l] >= BAND[l]), 'L4')
    seen[cls] |= {w for w in types if w in lvof}
    eps.append(dict(id=d['id'], title=d.get('title', ''), old=old, cls=cls, turns=len(d['turns']), n=len(tk), cov=cov, out=out, band=band, kind=d.get('kind') or '', topic=(d.get('domain') or [d.get('island') or ''])[0]))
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
    if l == 'L0': rows1 += f'<tr><th>L0</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>—</td><td class="tx">중국어앱에는 아직 「자주 쓰는 문장」 과정이 없음</td></tr>'; continue
    note = f'새로 쓸 분량 어림 {g[2]}편 · 새 회화 0편' if g[2] else '옛 회화가 모이는 곳'
    rows1 += f'<tr><th>{l}</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>{cnt[l]}편</td><td class="tx">{note}</td></tr>'
rows2 = ''
for l in LV:
    w = WS[l]; goal = round(w['learn'] * PCT / 100)
    if l == 'L4': rows2 += f'<tr><th>{l}</th><td>{N(w["learn"])}</td><td>—</td><td class="m"><span class="mv">{N(w["upto"])}개 · 목표 없음</span></td><td>—</td><td class="m">{meter(w["any"], w["learn"])}</td></tr>'; continue
    rows2 += f'<tr><th>{l}</th><td>{N(w["learn"])}</td><td>{N(goal)}</td><td class="m">{meter(w["upto"], goal)}</td><td>{N(max(goal - w["upto"], 0))}</td><td class="m">{meter(w["any"], w["learn"])}</td></tr>'
rows3 = ''.join(f'<tr><th>옛 {o}</th>' + ''.join(f'<td>{move[(o, c)] or "—"}</td>' for c in ('L1', 'L2', 'L3', 'L4')) + f'<td>{sum(move[(o, c)] for c in LV)}</td><td>{avg([x["cov"]["L1"] for x in eps if x["old"] == o]):.0f}</td><td>{avg([x["cov"]["L3"] for x in eps if x["old"] == o]):.0f}</td><td>{avg([x["cov"]["L4"] for x in eps if x["old"] == o]):.0f}</td></tr>' for o in ('L1', 'L2', 'L3', 'L4'))
def eprow(x):
    return (f'<tr><th>{e(x["title"]) or e(x["id"])}<span class="sub">{e(x["id"])}</span></th><td>{x["old"]}</td><td>{x["turns"]}</td>' + ''.join(f'<td>{x["cov"][l]:.0f}</td>' for l in LV) + f'<td>{x["out"]["L4"]}</td></tr>')
det = ''
for c in ('L1', 'L2', 'L3', 'L4'):
    xs = sorted([x for x in eps if x['cls'] == c], key=lambda x: -x['cov']['L3'])
    if not xs: det += f'<p class="mute">{c}: 기준을 채운 옛 회화가 없습니다.</p>'; continue
    det += f'<details><summary>{c} — {len(xs)}편 <small>L3 까지 아는 낱말 비율이 높은 순</small></summary><div class="scroll in"><table><thead><tr><th>회화</th><th>옛 단계</th><th>줄</th><th>L0 까지 (%)</th><th>L1 까지 (%)</th><th>L2 까지 (%)</th><th>L3 까지 (%)</th><th>L4 까지 (%)</th><th>학습범위 밖 낱말 (종)</th></tr></thead><tbody>{"".join(eprow(x) for x in xs)}</tbody></table></div></details>'
near = sorted(eps, key=lambda x: -x['cov']['L3'])[:1]
best = near[0] if near else None
page = f'''<title>중국어 회화 진행률</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=IBM+Plex+Sans+KR:wght@400;500;600&display=swap">
<style>
/* 배치: 한 단 보고서 — 결론 → 레벨의 뜻과 편 수 → 레벨별 낱말 → 옛 단계가 어디로 갔나 → 회화별 표 */
:root{{--bg:#f7f8f6;--panel:#ffffff;--ink:#1c2422;--mute:#5d6b67;--line:#dbe1dd;--accent:#0b6e63;--track:#e6ebe8;--text:'IBM Plex Sans KR',system-ui,-apple-system,'Apple SD Gothic Neo','Malgun Gothic',sans-serif}}
@media (prefers-color-scheme:dark){{:root:not([data-theme="light"]){{--bg:#121615;--panel:#1a201e;--ink:#e6ece9;--mute:#9aa8a3;--line:#2e3835;--accent:#4fc4b3;--track:#2a3330;color-scheme:dark}}}}
:root[data-theme="dark"]{{--bg:#121615;--panel:#1a201e;--ink:#e6ece9;--mute:#9aa8a3;--line:#2e3835;--accent:#4fc4b3;--track:#2a3330;color-scheme:dark}}
body{{background:var(--bg);color:var(--ink);font-family:var(--text);font-size:15px;line-height:1.65}}
.wrap{{max-width:920px;margin:0 auto;padding-block:28px 56px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px));display:flex;flex-direction:column;gap:28px}}
h1{{font-size:26px;font-weight:600;margin:0;text-wrap:balance}}h2{{font-size:19px;font-weight:600;margin:0}}p{{margin:0;max-width:68ch}}.mute{{color:var(--mute)}}.lead{{font-size:16px}}
.sec{{display:flex;flex-direction:column;gap:12px}}.scroll{{overflow-x:auto;border:1px solid var(--line);border-radius:8px;background:var(--panel)}}.scroll.in{{border:0;border-top:1px solid var(--line);border-radius:0}}
table{{border-collapse:collapse;width:100%;font-variant-numeric:tabular-nums;font-size:13.5px}}th,td{{padding:7px 10px;text-align:right;white-space:nowrap;border-bottom:1px solid var(--line)}}
thead th{{font-weight:500;color:var(--mute);font-size:12px;white-space:normal;vertical-align:bottom}}th:first-child{{text-align:left;font-weight:600}}tbody th{{white-space:normal;min-width:120px}}tr:last-child>*{{border-bottom:0}}
td.tx{{text-align:left;white-space:normal;min-width:130px}}td.m{{min-width:150px}}.sub{{display:block;font-weight:400;font-size:11px;color:var(--mute)}}
.mt{{height:6px;background:var(--track);border-radius:3px;overflow:hidden;margin-bottom:2px}}.mt span{{display:block;height:100%;background:var(--accent);border-radius:3px}}.mv{{font-size:12px;color:var(--mute)}}
details{{background:var(--panel);border:1px solid var(--line);border-radius:8px}}summary{{cursor:pointer;padding:9px 12px;font-weight:500}}summary small{{color:var(--mute);font-weight:400}}summary:focus-visible{{outline:2px solid var(--accent);outline-offset:2px}}
</style>
<div class="wrap">
<header class="sec"><h1>중국어 회화 진행률</h1>
<p class="lead">지금 회화 {len(eps)}편을 확정한 절벽구간(낱말 모집단 3,000개, 학습 낱말 {N(sum(len(v) for v in learn.values()))}개)으로 분류하면, L1~L3 에 남길 기준을 채운 편은 {cnt["L1"] + cnt["L2"] + cnt["L3"]}편이고 {cnt["L4"]}편이 L4 로 갑니다. L1~L3 회화는 새로 써야 합니다.</p>
<p class="mute">{datetime.date.today().isoformat()} 기준. 새 회화는 아직 쓰지 않았습니다. 앱 화면도 그대로입니다.</p></header>
<section class="sec"><h2>레벨의 뜻과 회화 편 수</h2>
<div class="scroll"><table><thead><tr><th>레벨</th><th>뜻</th><th>회화 모양</th><th>지금 편 수 (옛 회화 분류)</th><th>상태</th></tr></thead><tbody>{rows1}</tbody></table></div>
<p class="mute">남길 기준: 그 레벨까지의 낱말이 대사 낱말의 {KEEP_COV}% 이상, 레벨 밖 낱말 {KEEP_OUT}종 이하, 그 구간 낱말이 L2 는 3종·L3 는 4종 이상. 못 채우면 L4.</p></section>
<section class="sec"><h2>레벨별 낱말</h2>
<p>목표는 각 레벨 학습 낱말의 {PCT}%를 그 레벨까지의 회화에서 한 번은 만나는 것입니다. 지금은 L1~L3 에 회화가 거의 없어 「그 레벨까지 만난 낱말」이 낮고, 「어느 회화에서든 만난 낱말」은 옛 회화 전체로 센 값입니다.</p>
<div class="scroll"><table><thead><tr><th>레벨</th><th>학습 낱말</th><th>목표 ({PCT}%)</th><th>그 레벨까지 만난 낱말</th><th>남은 낱말</th><th>어느 회화에서든 만난 낱말</th></tr></thead><tbody>{rows2}</tbody></table></div>
<p class="mute">3,000개 모집단 가운데 L4 뒤 {N(beyond)}개는 「학습범위 밖」, 사람 이름·사전에 없는 말 {N(excl)}개는 「제외」로 목록에 남겨 두었습니다.</p></section>
<section class="sec"><h2>옛 단계가 어디로 갔나</h2>
<p>옛 단계별로 새 분류와, 대사 낱말 가운데 그 레벨까지 아는 낱말의 평균 비율입니다. 옛 네 단계의 비율이 비슷해서 옛 단계는 낱말 난이도와 맞지 않습니다.</p>
<div class="scroll"><table><thead><tr><th>옛 단계</th><th>→ L1</th><th>→ L2</th><th>→ L3</th><th>→ L4</th><th>편 수</th><th>L1 까지 아는 낱말 (평균 %)</th><th>L3 까지 (평균 %)</th><th>L4 까지 (평균 %)</th></tr></thead><tbody>{rows3}</tbody></table></div></section>
<section class="sec"><h2>회화별 구간 낱말 커버율</h2>
<p>대사 낱말 가운데 그 레벨까지의 학습 낱말이 차지하는 비율입니다. 사람 이름과 모집단 밖 낱말은 모르는 낱말로 셌습니다.</p>{det}</section>
</div>'''
open(sys.argv[1], 'w', encoding='utf-8').write(page)
print('편', len(eps), dict(cnt)); print('옛→새', dict(move)); print({l: WS[l] for l in LV})
print('L3까지 가장 높은 편', best['id'], round(best['cov']['L3'], 1), '밖', best['out']['L3']) if best else None
print('평균 커버(L1/L2/L3/L4)', [round(avg([x['cov'][l] for x in eps]), 1) for l in ('L1', 'L2', 'L3', 'L4')])
