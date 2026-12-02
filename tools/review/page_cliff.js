const $=(s,r=document)=>r.querySelector(s),N=n=>n.toLocaleString('en-US');
const H=M.hanzi,W=M.word;
$('#ends').innerHTML=H.table.map(r=>`<li><b>${N(r.to)}</b><span>${r.level} 끝</span></li>`).join('');
$('#wends').innerHTML=M.poptable.map(r=>`<li><b>${N(r.to)}</b><span>${r.level} 끝</span></li>`).join('');$('#works').textContent=N(M.works);
$('#nd').textContent=`회화 ${M.dialogues}편 ${N(M.lines)}줄`;
function table(k,unit){const T=k=='pop'?M.poptable:M[k].table;let h=`<table><thead><tr><th>구간</th><th>빈도 순위</th><th>${unit} 수</th><th>덮는 몫 (%p)</th><th>전체 누적 (%)</th><th>${unit} 100개당 (%p)</th><th>회화에서 아는 ${unit} (누적 %)</th><th>통째로 읽히는 줄 (누적 %)</th><th>회화가 담은 구간 ${unit} (%)</th></tr></thead><tbody>`;
for(const r of T){if(r.to==null)continue;h+=`<tr><td>${r.level}</td><td>${N(r.from)}~${N(r.to)}</td><td>${N(r.n)}</td><td>${r.share.toFixed(2)}</td><td>${r.cum.toFixed(1)}</td><td>${r.per100.toFixed(2)}</td><td>${r.known.toFixed(1)}</td><td>${r.full.toFixed(1)}</td><td>${r.held.toFixed(1)}</td></tr>`}
const na=T.filter(r=>r.to==null).map(r=>r.level);if(na.length&&k!='pop')h+=`<tr><td>${na[0]}~${na[na.length-1]}</td><td class="na" colspan="8">${N(M[k].top)}위 밖 — 끝 순위를 계산하지 못함</td></tr>`;
$(`[data-t=${k}]`).innerHTML=h+'</tbody></table>'}
table('hanzi','글자');table('word','낱말');table('pop','낱말');
$('#wnote').textContent=`낱말 L1은 ${N(W.table[2].n)}개, L2는 ${N(W.table[3].n)}개짜리 구간입니다. 한자로는 같은 자리가 ${N(H.table[2].n)}자, ${N(H.table[3].n)}자입니다.`;
function chart(box,title,sub,pts,cuts,unit,lg,suf){suf=suf||'%';const w=320,h=200,l=34,r=10,t=14,b=24;const d=document.createElement('div');d.className='chart';
if(!pts.length){d.innerHTML=`<h3>${title}</h3><p>${sub}</p>`;box.append(d);return}
const x0=pts[0][0],x1=pts[pts.length-1][0],ymax=suf=='%'?Math.max(10,Math.ceil(pts[pts.length-1][1]/10)*10):Math.ceil(Math.max(...pts.map(p=>p[1])));
const fx=lg?Math.log:(v=>v),X=v=>l+(fx(v)-fx(x0))/((fx(x1)-fx(x0))||1)*(w-l-r),Y=v=>t+(1-v/ymax)*(h-t-b);
const path=pts.map((p,i)=>(i?'L':'M')+X(p[0]).toFixed(1)+' '+Y(p[1]).toFixed(1)).join('');
let g='';for(let i=0;i<=4;i++){const v=ymax*i/4;g+=`<line x1="${l}" x2="${w-r}" y1="${Y(v)}" y2="${Y(v)}" stroke="var(--line)" stroke-width="1"/><text x="${l-5}" y="${Y(v)+3.5}" text-anchor="end" font-size="10" fill="var(--mute)">${suf=='%'?Math.round(v):v.toFixed(v<10?1:0)}${suf}</text>`}
g+=`<text x="${l}" y="${h-6}" font-size="10" fill="var(--mute)">${N(x0)}위</text><text x="${w-r}" y="${h-6}" text-anchor="end" font-size="10" fill="var(--mute)">${N(x1)}위</text>`;
let c='';cuts.forEach((k,i)=>{if(k[1]==null||k[1]<x0||k[1]>x1)return;const xx=X(k[1]),ty=t+9+(i%2)*11,an=xx>w-60?'end':'start';c+=`<line x1="${xx}" x2="${xx}" y1="${t}" y2="${h-b}" stroke="var(--cut)" stroke-width="1" stroke-dasharray="3 3"/><text x="${xx+(an=='end'?-4:4)}" y="${ty}" text-anchor="${an}" font-size="10" fill="var(--ink)">${k[0]} ${N(k[1])}</text>`});
d.innerHTML=`<h3>${title}</h3><p>${sub}</p><svg viewBox="0 0 ${w} ${h}" role="img" aria-label="${title}">${g}<path d="${path}L${X(x1)} ${Y(0)}L${X(x0)} ${Y(0)}Z" fill="var(--accent-soft)" stroke="none"/><path d="${path}" fill="none" stroke="var(--accent)" stroke-width="2" stroke-linejoin="round"/>${c}<line class="ch" y1="${t}" y2="${h-b}" stroke="var(--mute)" stroke-width="1" visibility="hidden"/><circle class="dot" r="4" fill="var(--accent)" stroke="var(--panel)" stroke-width="2" visibility="hidden"/></svg><div class="tip" hidden></div>`;
box.append(d);const svg=$('svg',d),ch=$('.ch',d),dot=$('.dot',d),tip=$('.tip',d);
const mv=e=>{const bb=svg.getBoundingClientRect(),px=(e.clientX-bb.left)/bb.width*w;let bi=0,bd=1e18;pts.forEach((p,i)=>{const dd=Math.abs(X(p[0])-px);if(dd<bd){bd=dd;bi=i}});const p=pts[bi],sx=X(p[0]),sy=Y(p[1]);
ch.setAttribute('x1',sx);ch.setAttribute('x2',sx);ch.setAttribute('visibility','visible');dot.setAttribute('cx',sx);dot.setAttribute('cy',sy);dot.setAttribute('visibility','visible');
tip.hidden=false;tip.textContent=suf=='%'?`${N(p[0])}위 · ${p[1].toFixed(1)}%`:`${N(p[0]-99)}~${N(p[0])}위 · ${p[1].toFixed(2)}%p`;const db=d.getBoundingClientRect();let tx=bb.left-db.left+sx/w*bb.width+8;if(tx+tip.offsetWidth>db.width-8)tx-=tip.offsetWidth+16;tip.style.left=tx+'px';tip.style.top=(bb.top-db.top+sy/h*bb.height-26)+'px'};
svg.addEventListener('pointermove',mv);svg.addEventListener('pointerdown',mv);svg.addEventListener('pointerleave',()=>{tip.hidden=true;ch.setAttribute('visibility','hidden');dot.setAttribute('visibility','hidden')})}
function charts(k,unit){const o=M[k],box=$(`[data-c=${k}]`),E=o.ends,nm=['L0A','L0B','L1','L2','L3','L4'],cut=i=>[nm[i],E[i]];
chart(box,'L0 포함','전체 빈도 합을 100%로 본 누적',o.curves[0],[0,1,2,3,4,5].map(cut),unit,o.log);
chart(box,'L0 제외',`${N(E[1]+1)}위부터, 나머지를 100%로`,o.curves[1],[2,3,4,5].map(cut),unit,o.log);
chart(box,'L0·L1 제외',`${N(E[2]+1)}위부터, 나머지를 100%로`,o.curves[2],[3,4,5].map(cut),unit,o.log)}
charts('hanzi','글자');charts('word','낱말');
$('#bylevel').innerHTML='<table><thead><tr><th>회화 단계</th><th>L0A까지 (%)</th><th>L0B까지 (%)</th><th>L1까지 (%)</th><th>L2까지 (%)</th><th>L3까지 (%)</th><th>L4까지 (%)</th></tr></thead><tbody>'+Object.entries(M.bylevel).map(([k,v])=>`<tr><td>회화 L${k[1]}</td>${v.map(x=>`<td>${x.toFixed(1)}</td>`).join('')}</tr>`).join('')+'</tbody></table>';
const nm6=['L0A','L0B','L1','L2','L3','L4'];
$('#poptab').innerHTML='<table><thead><tr><th>모집단</th>'+nm6.map(n=>`<th>${n} 끝</th>`).join('')+'<th>전체 대사에서 차지 (%)</th></tr></thead><tbody>'+M.pops.map(p=>`<tr><td>상위 ${N(p.n)}개${p.n==M.pop?' (정함)':''}</td>${p.ends.map(e=>`<td>${N(e)}</td>`).join('')}<td>${p.share_all.toFixed(1)}</td></tr>`).join('')+`<tr><td>전체(뺀 것 없음)</td>${W.ends.map(e=>`<td>${N(e)}</td>`).join('')}<td>100.0</td></tr></tbody></table>`;
$('#popknown').innerHTML='<table><thead><tr><th>모집단</th>'+nm6.map(n=>`<th>${n}까지</th>`).join('')+'</tr></thead><tbody>'+M.pops.map(p=>`<tr><td>상위 ${N(p.n)}개</td>${p.known.map(e=>`<td>${e.toFixed(1)}</td>`).join('')}</tr>`).join('')+'</tbody></table>';
$('#dropnote').textContent=`상위 ${N(M.dropped.within)}위 안에서 이름 ${N(M.dropped.name)}개(${M.dropped.name_ex.slice(0,6).join(' · ')} …), 사전에 없는 말 ${N(M.dropped.nodict)}개를 뺐습니다. 사전의 이름 표시가 틀린 일반 말은 3,400위 안까지 눈으로 보고 되살렸습니다. 앱 단어장에 있는 말은 빼지 않았습니다.`;
{const box=$('#slopes'),sw=M.slope.word,sh=M.slope.hanzi,p5=M.pops.find(p=>p.n==M.pop);
chart(box,'한자',`첫 100자 ${sh[0][1].toFixed(1)}%p · 세로선은 구간 끝`,sh.slice(1),nm6.map((n,i)=>[n,H.ends[i]]),'글자',0,'%p');
chart(box,`낱말 (모집단 ${N(M.pop)}개)`,`첫 100개 ${sw[0][1].toFixed(1)}%p · 세로선은 구간 끝`,sw.slice(1),nm6.map((n,i)=>[n,p5.ends[i]]),'낱말',0,'%p')}
fetch('cliff_lists.json').then(r=>r.json()).then(D=>{for(const [k,key] of [['hanzi','hanzi'],['word','words'],['pop','pop']]){const box=$(`[data-l=${k}]`),T=(k=='pop'?M.poptable:M[k].table).filter(r=>r.to!=null),rows=D[key];
const segs=T.map(r=>[r.level,r.from,r.to]);const last=T[T.length-1].to;if(last<rows.length)segs.push([k=='pop'?'학습범위 밖':'L4 밖(표 끝까지)',last+1,rows.length]);
for(const [nm,a,b] of segs){const d=document.createElement('details');d.innerHTML=`<summary>${nm} <small>${N(a)}~${N(b)}위 · ${N(b-a+1)}개 · 흐린 글자는 회화에 아직 없음</small></summary>`;
d.addEventListener('toggle',()=>{if(!d.open||d.dataset.done)return;d.dataset.done=1;const l=document.createElement('div');l.className='list'+(k=='hanzi'?' h':'');let at=a;
const more=document.createElement('button');more.type='button';more.className='more';const fill=()=>{let h='';const to=Math.min(b,at+1199);
for(let i=at;i<=to;i++){const r=rows[i-1],seen=r[r.length-1];h+=k=='hanzi'?`<div class="${seen?'':'no'}"><i>${i}</i><b>${r[0]}</b><span>${r[1]}</span></div>`:`<div class="${seen?'':'no'}" title="${r[2]}"><i>${i}</i><b>${r[0]}</b><span>${r[1]}${r[2]?' · '+r[2]:''}</span></div>`}
l.insertAdjacentHTML('beforeend',h);at=to+1;if(at>b)more.remove();else more.textContent=`${N(at)}위부터 더 보기`};more.addEventListener('click',fill);fill();d.append(l);if(at<=b)d.append(more)});box.append(d)}}const xb=$('[data-l=pop]'),xd=document.createElement('details');xd.innerHTML=`<summary>제외 <small>${N(D.excluded.length)}개 · 지우지 않고 이유를 붙여 둠</small></summary><div class="list">${D.excluded.map(r=>`<div class="no"><b>${r[0]}</b><span>${r[1]}</span></div>`).join('')}</div>`;xb.append(xd)}).catch(()=>{document.querySelectorAll('[data-l]').forEach(b=>b.innerHTML='<p class="mute">목록을 불러오지 못했습니다.</p>')});
