#!/usr/bin/env python3
"""새 회화를 한 편씩 바꿔 말하기 모델에 보내 줄마다 변형 2개를 받는다(받은 그대로 data/review/new_dialogues/_para/<편id>.json).
  python3 tools/newdlg_gemma.py [--watch]    한 번에 한 편, 제한 30분, 실패하면 5분 뒤 다시(3번까지). --watch 는 새 편이 생기기를 기다리며 계속 돈다(_para/STOP 이 있으면 끝).
검사를 통과한 편만 보낸다(tools/newdlg_check.py). 검토는 따로 — 통과한 변형만 편 파일의 variants 에 넣는다."""
import glob, json, os, subprocess, sys, time, urllib.request
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]; D = ROOT / 'data/review/new_dialogues'; P = D / '_para'; P.mkdir(exist_ok=True)
URL = 'http://100.84.94.23:11434/api/chat'; MODEL = 'gemma4:31b-it-qat'
LV = {'L1': '最简单的日常词，每句不超过12个汉字', 'L2': '简单的日常词，每句不超过16个汉字', 'L3': '日常词，每句不超过22个汉字'}
log = lambda *a: print(time.strftime('%m-%d %H:%M:%S'), *a, flush=True)


def ask(e):
    lines = '\n'.join(f"{t['num']}. {t['zh']}" for t in e['turns'])
    sys_ = ('你是中文口语改写助手。下面是一段给外国学习者练习跟读的对话。请给每一句写出2个不同的说法（换一种说法，意思、语气、礼貌程度和难度都要和原句一样），'
            f'要像中国大陆二十多岁的年轻人真的会说的话。要求：只用简体字；{LV[e["level"]]}；不要加原句没有的信息；不要用英文、数字或括号；如果原句里有 {{name}}，原样保留；两个说法不能和原句一样，也不能彼此一样。'
            '只输出JSON，格式：{"1":["说法一","说法二"],"2":["…","…"]}，键是句子编号，不要任何解释。')
    body = {'model': MODEL, 'stream': False, 'think': False, 'options': {'temperature': 0.7, 'num_ctx': 4096},
            'messages': [{'role': 'system', 'content': sys_}, {'role': 'user', 'content': f"场景：{e['scene']}\n对话：\n{lines}"}]}
    req = urllib.request.Request(URL, json.dumps(body).encode(), {'Content-Type': 'application/json'})
    r = json.load(urllib.request.urlopen(req, timeout=1800)); txt = r['message']['content'].strip()
    a, b = txt.find('{'), txt.rfind('}')
    return json.loads(txt[a:b + 1]), txt


def todo():
    out = []
    for f in sorted(glob.glob(str(D / 'l*_new_*.json'))):
        i = Path(f).stem
        if (P / f'{i}.json').exists():                                  # 받은 뒤 밑글이 바뀐 편은 다시 보낸다
            cur = {str(t['num']): t['zh'] for t in json.load(open(f, encoding='utf-8'))['turns']}
            if json.load(open(P / f'{i}.json', encoding='utf-8')).get('src') == cur: continue
        if time.time() - os.path.getmtime(f) < 120: continue          # 쓰는 중일 수 있음
        if subprocess.run([sys.executable, str(ROOT / 'tools/newdlg_check.py'), f], capture_output=True).returncode: continue
        out.append(f)
    return out


watch = '--watch' in sys.argv; fails = {}
while True:
    if (P / 'STOP').exists(): log('STOP'); break
    fs = [f for f in todo() if fails.get(f, 0) < 3]
    if not fs:
        if not watch: break
        time.sleep(60); continue
    f = fs[0]; e = json.load(open(f, encoding='utf-8')); t0 = time.time()
    try:
        v, raw = ask(e)
        json.dump({'id': e['id'], 'src': {str(t['num']): t['zh'] for t in e['turns']}, 'para': v, 'sec': round(time.time() - t0)},
                  open(P / f"{e['id']}.json", 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        log(e['id'], len(v), '줄', round(time.time() - t0), '초')
    except Exception as x:
        fails[f] = fails.get(f, 0) + 1; log('실패', e['id'], repr(x)[:200], '— 5분 뒤 다시'); time.sleep(300)
log('끝 — 받은 편', len(glob.glob(str(P / 'l*.json'))))
