#!/usr/bin/env python3
"""뜻풀이 번역 남은 줄 — python3 tools/i18n/content_status.py [코드…]"""
import json, glob, os, sys
ch = {f.split('/')[-1][:-5]: json.load(open(f)) for f in sorted(glob.glob('data/i18n/content_chunks/c*.json'))}
for c in sys.argv[1:] or 'en ja es vi th id ms fil my km lo hi uz kk mn pt de fr it nl ru tr pl hu el ar fa'.split():
    left = []
    for n, rs in ch.items():
        p = f'data/i18n/content_tr/{c}/{n}.json'; d = json.load(open(p)) if os.path.exists(p) else {}
        m = sum(r['ko'] not in d for r in rs)
        if m: left.append(f'{n}:{m}')
    print(c, sum(int(x.split(':')[1]) for x in left), ' '.join(left))
