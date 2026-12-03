"""절벽구간 분석(12-01 uk 공지 방식) — data/cliff 의 낱말·한자 빈도표 + 지금 회화로 끝 순위·회화 커버율을 낸다. python3 tools/cliff/cliff_levels_zh.py <출력폴더>"""
import csv,json,glob,re,sys,jieba
jieba.setLogLevel(60)
S=sys.argv[1]
HAN=re.compile(r'[一-鿿]')
# 12-03: L0A·L0B 를 L0 하나로 합침 — 끊는 문턱(55·60%)은 그대로 세되 이름은 둘 다 L0(L0 의 끝 = 60% 문턱)
LVN=['L0','L0','L1','L2','L3','L4']
def load(p,key):
    rows=list(csv.DictReader(open(p,encoding='utf-8'),delimiter='\t'))
    return [r[key] for r in rows],[int(r['freq']) for r in rows]
SUM=json.load(open('data/cliff/zh_cliff_all_summary.json'))  # 12-01 전체 작품으로 다시 센 표(tools/cliff/zh_cliff.py --all)
W,wf=load('data/cliff/zh_word_all_top40000.tsv','word'); WT=SUM['tokens']
H,hf=load('data/cliff/zh_hanzi_all.tsv','char'); HT=SUM['hanzi_tokens']
def ends(f,start,targets,base):
    s=0;out=[];ti=0
    for i in range(start,len(f)):
        s+=f[i]
        while ti<len(targets) and s/base*100>=targets[ti]: out.append(i);ti+=1
    return out+[None]*(len(targets)-len(out))
def levels(f,T):
    a,b=ends(f,0,[55,60],T); (l1,)=ends(f,b,[55],T-sum(f[:b]))
    l2,l3,l4=ends(f,l1,[60,70,80],T-sum(f[:l1])) if l1 else (None,)*3
    return [a,b,l1,l2,l3,l4]
we=levels(wf,WT); he=levels(hf,HT); print('word',we,'hanzi',he)
# glosses
g={}
for t in json.load(open('assets/data/vocab/hsk_words.json'))['themes']:
    for s in t['sections']:
        for w in s['words']: g.setdefault(w['zh'],(w.get('rd',''),w.get('ko','')))
for w in json.load(open('assets/data/freq/conv_words_zh.json'))['words']: g.setdefault(w['word'],(w.get('pinyin',''),w.get('ko','')))
hk=json.load(open('assets/data/hanzi/hanzi_ko.json'))
# dialogues
wr={w:i+1 for i,w in enumerate(W)}; hr={c:i+1 for i,c in enumerate(H)}
wl=[];hl=[];nd=0;byl={}
for fpath in sorted(glob.glob('assets/data/dialogues/R[1-4]/*/*.json')):
    d=json.load(open(fpath)); nd+=1; lv=fpath.split('/')[3]
    for t in d.get('turns',[]):
        # 빈도표와 같은 분절기로 대사를 쪼갠다(턴의 lemmas 는 기능어가 빠져 있어 쓰지 않음). {name}·문장부호·이모지는 빠진다.
        rk=[wr.get(''.join(HAN.findall(w)),10**9) for w in jieba.lcut(re.sub(r'\{[^}]*\}','',t.get('zh',''))) if HAN.search(w)]
        for l in t.get('lemmas',[]):
            if len(l)>2 and l[0] not in g: g[l[0]]=(l[2],'')
        if rk: wl.append(rk); byl.setdefault(lv,[]).append(rk)
        ch=[hr.get(c,10**9) for c in HAN.findall(t.get('zh',''))]
        if ch: hl.append(ch)
def cov(lines,end):
    tok=sum(len(l) for l in lines); return round(sum(r<=end for l in lines for r in l)/tok*100,1), round(sum(all(r<=end for r in l) for l in lines)/len(lines)*100,1)
def table(names,f,T,E,lines):
    seen={r for l in lines for r in l}; out=[];prev=0
    for n,e in zip(LVN,E):
        if e is None: out.append({'level':n,'to':None}); continue
        share=sum(f[prev:e])/T*100; k,full=cov(lines,e)
        out.append({'level':n,'from':prev+1,'to':e,'n':e-prev,'share':round(share,2),'cum':round(sum(f[:e])/T*100,2),'per100':round(share/(e-prev)*100,2),'known':k,'full':full,'held':round(sum(1 for r in range(prev+1,e+1) if r in seen)/(e-prev)*100,1)})
        prev=e
    return out
wt=table(W,wf,WT,we,wl); ht=table(H,hf,HT,he,hl)
def curve(f,start,base,step):
    s=0;pts=[]
    for i in range(start,len(f)):
        s+=f[i]
        if i-start<300 or (i-start)%step==0 or i==len(f)-1: pts.append([i+1,round(s/base*100,2)])
    return pts
def curves(f,T,E,st):
    b=E[1];l1=E[2]
    return [curve(f,0,T,st), curve(f,b,T-sum(f[:b]),st), curve(f,l1,T-sum(f[:l1]),max(1,st//2)) if l1 else []]
meta={'dialogues':nd,'lines':len(wl),'tokens':sum(len(l) for l in wl),'hlines':len(hl),'htokens':sum(len(l) for l in hl),
 'word':{'table':wt,'ends':we,'curves':curves(wf,WT,we,60),'log':1,'top':len(W),'topcum':round(sum(wf)/WT*100,2),},
 'hanzi':{'table':ht,'ends':he,'curves':curves(hf[:2500],HT,he,5),'log':0,'top':2500,'topcum':round(sum(hf)/HT*100,2)},
 'bylevel':{lv:[cov(ls,e)[0] for e in we] for lv,ls in sorted(byl.items())},'works':SUM['works'],'wtokens':WT,'htokens_all':HT}
# 모집단별(사용자 12-01 밤: 이름·사전 밖 말을 뺀 뒤 상위 N개를 100%로) — 사전 = 분절기 사전, 이름 = 그 사전의 인명 품사. 앱 단어장에 있는 말은 남긴다.
import os, importlib.util
jd={}
_sp=importlib.util.find_spec('jieba')
for l in open(os.path.join(os.path.dirname(_sp.origin),'dict.txt'),encoding='utf-8'):
    q=l.split()
    if len(q)==3: jd[q[0]]=q[2]
# 사전의 인명 표시가 틀린 일반 말·사전에 없는 흔한 말 — 3,400위 안을 눈으로 보고 되살림(12-01, 모집단 3,000 확정 뒤)
KEEP=set('拜托 连 安静 太棒了 原谅 多谢 白痴 令人 老公 宝宝 荣幸 王子 巧克力 明星 熊 胡说 阿姨 阳光 太久 祝你好运 王八蛋 法官大人 师傅 小镇 小家伙 德国人 荣誉 威士忌 卫星 祝贺 古老 纳粹 祝福 智慧 顾客 文明 封信 伯爵 孙子 蓝 谢谢你们 封锁 小丑 保姆 道德 牛仔 金 钟 毛 柏林 莫斯科 天呐 今早 爱上 闭上 试着'.split())
POP=3000  # 사용자 12-01 「3000개」
keep=[];dropped={'name':[],'nodict':[]};why={}
for i,w in enumerate(W):
    if (w in g and g[w][1]) or w in KEEP: keep.append(i)
    elif w not in jd: dropped['nodict'].append(w); why[i]='제외 — 사전에 없는 말'
    elif jd[w] in ('nr','nrt','nrfg'): dropped['name'].append(w); why[i]='제외 — 사람 이름'
    else: keep.append(i)
pops=[]
for Np in (2000,3000,5000):
    idx=keep[:Np]; f=[wf[i] for i in idx]; T=sum(f); E=levels(f,T); pos={orig+1:k+1 for k,orig in enumerate(idx)}
    lines2=[[pos.get(r,10**9) for r in l] for l in wl]
    pops.append({'n':Np,'ends':E,'orig':[idx[e-1]+1 for e in E],'cum':[round(sum(f[:e])/T*100,1) for e in E],'known':[cov(lines2,e)[0] for e in E],'full':[cov(lines2,e)[1] for e in E],'share_all':round(T/WT*100,1)})
    print('pop',Np,E)
f5=[wf[i] for i in keep[:POP]]; T5=sum(f5)
meta['pops']=pops; meta['pop']=POP; meta['dropped']={'name':len(dropped['name']),'nodict':len(dropped['nodict']),'name_ex':dropped['name'][:40],'nodict_ex':[w for w in dropped['nodict'] if w in ''.join(x for l in [] for x in l) or True][:40],'within':len(W)}
meta['slope']={'word':[[k+100,round(sum(f5[k:k+100])/T5*100,3)] for k in range(0,POP,100)],'hanzi':[[k+100,round(sum(hf[k:k+100])/HT*100,3)] for k in range(0,2500,100)]}
pp=[q for q in pops if q['n']==POP][0]; prev=0; meta['poptable']=[]
idx=keep[:POP]; f=[wf[i] for i in idx]; T=sum(f); seen3={k+1 for k,o in enumerate(idx) if any((o+1) in l for l in wl)}
for n,e,kn,fu in zip(LVN,pp['ends'],pp['known'],pp['full']):
    sh=sum(f[prev:e])/T*100
    meta['poptable'].append({'level':n,'from':prev+1,'to':e,'n':e-prev,'share':round(sh,2),'cum':round(sum(f[:e])/T*100,2),'per100':round(sh/(e-prev)*100,2),'known':kn,'full':fu,'held':round(sum(1 for r in range(prev+1,e+1) if r in seen3)/(e-prev)*100,1)}); prev=e
# 낱말 목록(지우지 않는다): 학습 구간 · 학습범위 밖 · 제외(이유) → data/review/cliff_words_zh.csv
os.makedirs('data/review',exist_ok=True)
with open('data/review/cliff_words_zh.csv','w',encoding='utf-8-sig',newline='') as fo:
    cw=csv.writer(fo); cw.writerow(['rank','word','level','status','pinyin','ko','freq_rank']); posk={o:k+1 for k,o in enumerate(keep)}
    for i,w in enumerate(W[:keep[POP-1]+1]):
        if i in why: cw.writerow(['',w,'',why[i],'','',i+1]); continue
        k=posk[i]; lv=next((n for n,e in zip(LVN,pp['ends']) if k<=e),'')
        cw.writerow([k,w,lv,'학습' if lv else '학습범위 밖',g.get(w,('',''))[0],g.get(w,('',''))[1],i+1])
json.dump(meta,open(S+'/meta.json','w'),ensure_ascii=False,separators=(',',':'))
seenw={r for l in wl for r in l}; seenh={r for l in hl for r in l}
poplist=[[W[o],g.get(W[o],('',''))[0],g.get(W[o],('',''))[1],1 if k+1 in seen3 else 0] for k,o in enumerate(keep[:POP])]
data={'words':[[w,g.get(w,('',''))[0],g.get(w,('',''))[1],1 if i+1 in seenw else 0] for i,w in enumerate(W[:we[5]])],
      'hanzi':[[c,hk.get(c,''),1 if i+1 in seenh else 0] for i,c in enumerate(H[:2500])],'pop':poplist}
json.dump(data,open(S+'/cliff_lists.json','w'),ensure_ascii=False,separators=(',',':'))
print(json.dumps(wt,ensure_ascii=False)); print(json.dumps(ht,ensure_ascii=False)); print(meta['bylevel'], nd, len(wl))
print('gloss ko', sum(1 for w in W if g.get(w,('',''))[1]), 'pinyin', sum(1 for w in W if g.get(w,('',''))[0]), 'hanzi ko', sum(1 for c in H if c in hk))
