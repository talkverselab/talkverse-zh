#!/usr/bin/env python3
"""한 페이지 「중국어 절벽구간과 진행률」을 만든다(uk 공지 12-02 「아티팩트는 언어마다 한 개」).
  ~/.venvs/zh/bin/python tools/cliff/cliff_levels_zh.py <폴더>      # meta.json · cliff_lists.json · data/review/cliff_words_zh.csv
  ~/.venvs/zh/bin/python tools/review/progress_zh.py <폴더>/progress_zh.html
  python3 tools/review/build_page_zh.py <폴더>                        # → <폴더>/page_zh.html (+ cliff_lists.json 을 같이 올린다)
차례: ①레벨의 뜻과 회화 목표 ②레벨별 낱말 목표 ③회화별 커버율(여기까지 progress_zh.py) ④절벽구간 표·끊는 법 ⑤그래프 ⑥낱말 목록."""
import csv, json, os, sys
D = sys.argv[1]; here = os.path.dirname(os.path.abspath(__file__)); root = os.path.join(here, '..', '..')
prog = open(f'{D}/progress_zh.html', encoding='utf-8').read()
css = open(f'{here}/page_cliff.css', encoding='utf-8').read(); js = open(f'{here}/page_cliff.js', encoding='utf-8').read()
meta = open(f'{D}/meta.json', encoding='utf-8').read()
lists = json.load(open(f'{D}/cliff_lists.json', encoding='utf-8'))
lists['excluded'] = [[r['word'], r['status'].replace('제외 — ', '')] for r in csv.DictReader(open(f'{root}/data/review/cliff_words_zh.csv', encoding='utf-8-sig')) if r['status'].startswith('제외')]
json.dump(lists, open(f'{D}/cliff_lists.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
CLIFF = '''<section class="sec" id="cliff"><h2>절벽구간</h2>
<p>낱말은 사람 이름과 사전에 없는 말을 뺀 뒤 상위 3,000개를 100%로 놓고 끊었고, 한자는 글자 전체를 100%로 놓고 끊었습니다. 두 단위를 함께 씁니다. 빈도는 영화·드라마 <span id="works"></span>편의 대사로 셌고, 회화 열은 지금 앱의 <span id="nd"></span>으로 잰 값입니다.</p>
<h3>끊는 법</h3><ol class="method"><li>100%로 놓은 빈도 합에서 누적 55%, 60%를 넘기 직전 순위가 L0A, L0B의 끝입니다. 둘을 묶어 L0라고 부릅니다.</li><li>L0를 뺀 나머지를 100%로 놓고 55%를 넘기 직전이 L1의 끝입니다.</li><li>L0와 L1을 뺀 나머지를 100%로 놓고 60%, 70%, 80%를 넘기 직전이 L2, L3, L4의 끝입니다. 그 뒤는 「학습범위 밖」입니다.</li></ol>
<h3>낱말 구간 (모집단 3,000개)</h3><ul class="ends" id="wends"></ul><div class="scroll" data-t="pop"></div>
<h3>한자 구간</h3><ul class="ends" id="ends"></ul><div class="scroll" data-t="hanzi"></div>
<h3>모집단 크기별 낱말 끝 순위</h3><div class="scroll" id="poptab"></div>
<h3>그 구간까지 알면 지금 회화에서 아는 낱말 (누적 %)</h3><div class="scroll" id="popknown"></div><p class="mute" id="dropnote"></p>
<h3>견주기: 낱말 전체를 100%로 놓으면</h3><div class="scroll" data-t="word"></div><div class="note"><p id="wnote"></p></div>
<h3>옛 회화 단계별로 아는 낱말 (전체 분모, 누적 %)</h3><div class="scroll" id="bylevel"></div>
<p class="mute">빈도는 12월 1일에 다시 센 값이라, 앱의 「절벽 단어」「절벽 한자」가 쓰는 예전 경계와 한두 자리 다릅니다. 앱의 구간·단원·기록은 바꾸지 않았습니다.</p></section>
<section class="sec" id="graphs"><h2>그래프</h2>
<p>구간마다 L0 포함 / L0 제외 / L0·L1 제외 세 장입니다. 세로 점선이 끊는 자리입니다.</p>
<h3>한자</h3><div class="charts" data-c="hanzi"></div>
<h3>낱말 (전체 분모, 가로축은 로그 눈금)</h3><div class="charts" data-c="word"></div>
<h3>기울기: 순위 100개 묶음이 덮는 몫</h3><p class="mute">급히 떨어지다 평평해지는 자리가 꺾이는 곳입니다. 첫 100개 묶음은 값이 커서 그래프에서 빼고 숫자로 적었습니다.</p><div class="charts" id="slopes"></div></section>
<section class="sec" id="lists"><h2>낱말 목록</h2>
<p>구간을 누르면 펼쳐집니다. 흐린 글자는 지금 회화에 아직 없는 낱말입니다. 「학습범위 밖」과 「제외」도 지우지 않고 남겨 두었습니다.</p>
<h3>낱말 (모집단 3,000개)</h3><div class="stack" data-l="pop"></div>
<h3>한자</h3><div class="stack" data-l="hanzi"></div>
<h3>낱말 전체 분모</h3><div class="stack" data-l="word"></div></section>'''
out = prog.replace('<style>', '<style>\n' + css, 1).replace('</style>', '\ntbody th{color:var(--ink)}h3{font-size:15px;font-weight:600;margin:6px 0 0}\n</style>', 1).replace('<!--CLIFF-->', CLIFF)
out += '\n<script>\nconst M=' + meta + ';\n' + js[js.index('<script>') + 8 if '<script>' in js else 0:] + '\n</script>\n'
open(f'{D}/page_zh.html', 'w', encoding='utf-8').write(out)
print(len(out), 'bytes', len(lists['excluded']), '제외')
