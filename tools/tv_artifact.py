#!/usr/bin/env python3
"""「중국어 필수 회화」 한 장 보기 — data/newdlg/TV/tv_NN.json 을 읽어 HTML 한 파일을 만든다(한 화면 한 편, 채팅형).
  python3 tools/tv_artifact.py <out.html>
편 머리에 주제와 고른 까닭. 서버·앱과는 무관한 보기용."""
import html, json, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / 'data/newdlg/TV'
# 편별 주제 · 고른 까닭 한 줄
WHY = {
 'tv_01': ('숫자', '숫자를 배우자마자 걸리는 두 가지 — 번호의 1은 幺, 개수의 2는 两 — 를 카페 주문과 전화번호로 되풀이한다.'),
 'tv_02': ('시간', '几点·差…分·一刻·半 과 两点 을 약속에 늦는 친구의 변명 속에서 시각이 하나씩 밀리며 외우게 한다.'),
 'tv_03': ('요일', '요일은 星期 뒤에 숫자만 붙이면 되는데 일요일만 星期天 이라, 숫자가 하나씩 올라가다 걸리게 했다.'),
 'tv_04': ('돈', '말할 때는 块, 쓸 때는 元, 三块五 처럼 끝 단위를 빼는 말버릇은 물건을 사는 첫날부터 필요하다.'),
 'tv_05': ('큰 숫자', '중국어는 네 자리(万)로 끊어 읽어서 千万·亿 에서 한국어·영어 화자 모두 헷갈린다. 방값으로 자릿수를 올린다.'),
 'tv_06': ('성조', '성조가 틀리면 다른 낱말이 되는 것이 중국어의 첫 고비다. 틀린 말이 그대로 웃음이 되게 했다.'),
 'tv_07': ('양사', '한국어·영어 화자는 뭐든 个 로 세기 쉽다. 本·条·张·只·个 를 물건 하나씩 고쳐 받으며 익힌다.'),
 'tv_08': ('不 와 没', '초급에서 가장 자주 틀리고, 틀리면 실례가 되는 짝이다. 不吃 와 没吃, 그리고 没有.'),
 'tv_09': ('了', '了 는 과거가 아니라 끝남·바뀜을 나타낸다는 것을 짧은 문장으로 되풀이한다.'),
 'tv_10': ('호칭', '모르는 사람을 나이·성별로 골라 불러야 하고, 틀리면 바로 반응이 온다. 美女·帅哥·叔叔·阿姨.'),
}
NEW = {'tv_06', 'tv_07', 'tv_08', 'tv_09', 'tv_10'}
E = lambda s: html.escape(str(s), quote=True)

CSS = r'''
:root{
  /* 한 화면 한 편: 위에 편 번호 띠, 아래 가로로 넘기는 채팅 화면 */
  --paper:#f3f5f4; --card:#ffffff; --ink:#17211f; --muted:#5d6b68; --line:#d5dcda;
  --jade:#0f7a6c; --jade-soft:#dcefeb; --seal:#b3261e; --me:#17211f; --me-ink:#f3f5f4;
  --font-zh:"Noto Serif SC","Songti SC",serif; --font-body:"Noto Sans KR","Apple SD Gothic Neo",system-ui,sans-serif;
}
@media (prefers-color-scheme: dark){ :root:not([data-theme="light"]){
  --paper:#111615; --card:#1a2120; --ink:#e7eeec; --muted:#9aa8a5; --line:#2e3937;
  --jade:#5cc8b6; --jade-soft:#17332f; --seal:#f08379; --me:#d9e6e3; --me-ink:#111615; color-scheme:dark; } }
:root[data-theme="dark"]{
  --paper:#111615; --card:#1a2120; --ink:#e7eeec; --muted:#9aa8a5; --line:#2e3937;
  --jade:#5cc8b6; --jade-soft:#17332f; --seal:#f08379; --me:#d9e6e3; --me-ink:#111615; color-scheme:dark; }
*{box-sizing:border-box}
html,body{height:100%;margin:0}
body{background:var(--paper);color:var(--ink);font-family:var(--font-body);font-size:15px;line-height:1.55;display:flex;flex-direction:column}
header{padding:14px 16px 10px;border-bottom:1px solid var(--line);display:flex;flex-direction:column;gap:10px}
.top{display:flex;align-items:baseline;gap:12px;flex-wrap:wrap}
h1{font-size:19px;margin:0;font-weight:700;letter-spacing:-.01em}
.sub{color:var(--muted);font-size:13px}
nav{display:flex;gap:6px;overflow-x:auto;padding-bottom:2px}
nav a{flex:none;text-decoration:none;color:var(--muted);border:1px solid var(--line);background:var(--card);border-radius:6px;padding:5px 9px;font-size:13px;display:flex;gap:6px;align-items:baseline;font-variant-numeric:tabular-nums}
nav a b{color:var(--ink);font-weight:600}
nav a.on{border-color:var(--jade);background:var(--jade-soft)}
nav a.on b{color:var(--jade)}
nav a:focus-visible,button:focus-visible{outline:2px solid var(--jade);outline-offset:2px}
main{flex:1;min-height:0;display:flex;overflow-x:auto;scroll-snap-type:x mandatory}
section{flex:none;width:100%;min-width:0;scroll-snap-align:start;overflow-y:auto;padding:18px 16px 40px}
.ep{max-width:640px;margin:0 auto;display:flex;flex-direction:column;gap:14px}
.head{display:flex;flex-direction:column;gap:6px}
.kicker{display:flex;gap:8px;align-items:center;font-size:12.5px;color:var(--muted);font-variant-numeric:tabular-nums}
.tag{border-radius:4px;padding:1px 7px;font-weight:600;font-size:12px}
.tag.new{background:var(--seal);color:#fff}
.tag.old{border:1px solid var(--line);color:var(--muted)}
h2{margin:0;font-size:22px;line-height:1.3;text-wrap:balance;letter-spacing:-.01em}
h2 small{display:block;font-size:13px;font-weight:600;color:var(--jade);letter-spacing:0}
.why{margin:0;padding:9px 12px;border-left:3px solid var(--jade);background:var(--jade-soft);border-radius:0 6px 6px 0;font-size:14px}
.why b{color:var(--jade)}
.scene{margin:0;color:var(--muted);font-size:13.5px}
.keys{display:flex;flex-wrap:wrap;gap:6px;margin:0;padding:0;list-style:none}
.keys li{border:1px solid var(--line);background:var(--card);border-radius:6px;padding:4px 9px;font-size:13px}
.keys .z{font-family:var(--font-zh);font-weight:700;font-size:15px;margin-right:6px}
.keys .k{color:var(--muted)}
.chat{display:flex;flex-direction:column;gap:10px;margin:0;padding:0;list-style:none}
.chat li{display:flex;flex-direction:column;gap:2px;max-width:86%;align-self:flex-start}
.chat li.me{align-self:flex-end;align-items:flex-end}
.who{font-size:12px;color:var(--muted);padding:0 4px;font-variant-numeric:tabular-nums}
.bub{background:var(--card);border:1px solid var(--line);border-radius:4px 14px 14px 14px;padding:8px 12px;display:flex;flex-direction:column;gap:1px}
.me .bub{background:var(--me);color:var(--me-ink);border-color:var(--me);border-radius:14px 4px 14px 14px}
.zh{font-family:var(--font-zh);font-size:19px;line-height:1.45;font-weight:600}
.py{font-size:12.5px;opacity:.72}
.ko{font-size:14px}
footer{border-top:1px solid var(--line);padding:8px 16px;display:flex;justify-content:space-between;align-items:center;gap:12px}
button{font:inherit;color:var(--ink);background:var(--card);border:1px solid var(--line);border-radius:6px;padding:6px 14px;cursor:pointer}
button:disabled{opacity:.4;cursor:default}
#pos{color:var(--muted);font-size:13px;font-variant-numeric:tabular-nums}
'''

JS = r'''
const main=document.querySelector('main'),secs=[...document.querySelectorAll('section')],tabs=[...document.querySelectorAll('nav a')];
const prev=document.getElementById('prev'),next=document.getElementById('next'),pos=document.getElementById('pos');
let cur=0;
function mark(i){cur=i;tabs.forEach((t,k)=>t.classList.toggle('on',k===i));prev.disabled=i===0;next.disabled=i===secs.length-1;pos.textContent=(i+1)+' / '+secs.length;tabs[i].scrollIntoView({block:'nearest',inline:'nearest'});}
function go(i,smooth){i=Math.max(0,Math.min(secs.length-1,i));main.scrollTo({left:secs[i].offsetLeft,behavior:smooth&&!matchMedia('(prefers-reduced-motion: reduce)').matches?'smooth':'instant'});mark(i);}
function fromHash(){const i=secs.findIndex(s=>'#'+s.id===location.hash);go(i<0?0:i,false);}
main.addEventListener('scroll',()=>{const i=Math.round(main.scrollLeft/main.clientWidth);if(i!==cur&&secs[i]){mark(i);history.replaceState(null,'','#'+secs[i].id);}},{passive:true});
tabs.forEach((t,i)=>t.addEventListener('click',e=>{e.preventDefault();go(i,true);history.replaceState(null,'','#'+secs[i].id);}));
prev.addEventListener('click',()=>{go(cur-1,true);history.replaceState(null,'','#'+secs[cur].id);});
next.addEventListener('click',()=>{go(cur+1,true);history.replaceState(null,'','#'+secs[cur].id);});
addEventListener('keydown',e=>{if(e.key==='ArrowLeft')prev.click();if(e.key==='ArrowRight')next.click();});
addEventListener('hashchange',fromHash);addEventListener('resize',()=>go(cur,false));fromHash();
'''


def episode(d):
    eid = d['id']
    n = eid.split('_')[1]
    theme, why = WHY[eid]
    title = d['title'].split('·', 1)
    sub = title[1].strip() if len(title) > 1 else title[0]
    new = eid in NEW
    sp = d['speakers']
    name = lambda s: '나' if sp.get(s, s) == '{name}' else sp.get(s, s)
    keys = ''.join(f'<li><span class="z" lang="zh-CN">{E(k["zh"])}</span><span class="k">{E(k["pinyin"])} · {E(k["ko"])}</span></li>' for k in d.get('keys', []))
    turns = ''.join(
        f'<li class="{"me" if t["speaker"] == "A" else ""}"><span class="who">{t["num"]} · {E(name(t["speaker"]))}</span>'
        f'<div class="bub"><span class="zh" lang="zh-CN">{E(t["zh"])}</span><span class="py">{E(t["pinyin"])}</span><span class="ko">{E(t["ko"])}</span></div></li>'
        for t in d['turns'])
    tag = '<span class="tag new">새로 씀 12-21</span>' if new else '<span class="tag old">확정 12-14</span>'
    return (f'<section id="tv-{n}"><article class="ep"><div class="head">'
            f'<div class="kicker"><span>{n}편 · {E(d.get("level", "L1"))} · {len(d["turns"])}줄</span>{tag}</div>'
            f'<h2><small>{E(theme)}</small>{E(sub)}</h2></div>'
            f'<p class="why"><b>고른 까닭</b> {E(why)}</p>'
            f'<p class="scene">{E(d["scene"])}</p>'
            f'<ul class="keys">{keys}</ul><ol class="chat">{turns}</ol></article></section>')


def main():
    out = Path(sys.argv[1])
    eps = [json.loads(p.read_text(encoding='utf-8')) for p in sorted(SRC.glob('tv_[0-9][0-9].json'))]
    tabs = ''.join(f'<a href="#tv-{d["id"][3:]}">{d["id"][3:]} <b>{E(WHY[d["id"]][0])}</b></a>' for d in eps)
    body = ''.join(episode(d) for d in eps)
    n_new = sum(1 for d in eps if d['id'] in NEW)
    doc = f'''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>중국어 필수 회화</title>
<meta name="claude:search" content="중국어 학습 앱의 필수 회화 {len(eps)}편을 한 화면에 한 편씩 채팅 말풍선으로 보여 주는 원고 보기 페이지. 편마다 주제와 고른 까닭, 핵심 표현, 화자별 중국어·병음·한국어 뜻이 있고 좌우로 넘겨 읽는다. 중국어 기초 회화 대본, 다이얼로그 모음.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans+KR:wght@400;600;700&family=Noto+Serif+SC:wght@600;700&display=swap">
<style>{CSS}</style></head><body>
<header><div class="top"><h1>중국어 필수 회화</h1><span class="sub">{len(eps)}편 · 있던 {len(eps) - n_new}편 + 새로 쓴 {n_new}편 · 오른쪽 말풍선이 학습자</span></div><nav aria-label="편 고르기">{tabs}</nav></header>
<main>{body}</main>
<footer><button id="prev" type="button">← 앞 편</button><span id="pos"></span><button id="next" type="button">다음 편 →</button></footer>
<script>{JS}</script></body></html>'''
    out.write_text(doc, encoding='utf-8')
    print(out, len(doc), 'bytes', len(eps), 'eps')


if __name__ == '__main__':
    main()
