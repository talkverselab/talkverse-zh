#!/usr/bin/env python3
"""화면 문구 뽑기 — 번역 원본 `data/i18n/ui_src.json` 을 만든다.

  python3 tools/i18n/extract_ui.py

원본 = lib/**/*.dart 에서 tr('…')·trf('…', […]) 로 감싼 한국어 문구 + 앱 안 사전(lib/core/l10n_dict.dart)의 키.
영어는 번역 담당이 참고하도록 같이 싣는다(앱 안 사전에 있는 것만).
형식 {"keys": [한국어…], "en": {한국어: 영어}} — 틀의 자리표는 `{0}`,`{1}`…
새 문구가 생기면: 이 도구 → 빠진 키만 번역해 data/i18n/tr/<코드>.json 에 더함 → tools/i18n/pack_ui.py → tools/script_publish.py --publish.
"""
import glob
import json
import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HAN = re.compile('[가-힣]')
CALL = re.compile(r"""\btrf?\(\s*(?:'((?:[^'\\\n]|\\.)*)'|"((?:[^"\\\n]|\\.)*)")""")

# 지금 코드에는 없지만 이미 나간 빌드가 쓰는 문구 — 새 묶음을 받은 옛 앱에서 한국어로 비치지 않게 남긴다
LEGACY = ['Wi-Fi 가 아니면 데이터 요금이 들 수 있어요.', '멈추고 앱 열기']  # 12-25 이전 내려받기 화면


def unesc(s):
    return re.sub(r'\\(.)', lambda m: {'n': '\n', 't': '\t'}.get(m.group(1), m.group(1)), s)


def main():
    builtin = json.loads(subprocess.run(['dart', 'run', 'tools/i18n/dump_dict.dart'], cwd=ROOT, capture_output=True, text=True, check=True).stdout.strip().splitlines()[-1])
    (ROOT / 'data/i18n/builtin.json').write_text(json.dumps(builtin, ensure_ascii=False, indent=0, sort_keys=True) + '\n', encoding='utf-8')
    keys = []
    for p in sorted(glob.glob(str(ROOT / 'lib/**/*.dart'), recursive=True)):
        if p.endswith('l10n_dict.dart'):
            continue
        for m in CALL.finditer(Path(p).read_text(encoding='utf-8')):
            k = unesc(m.group(1) if m.group(1) is not None else m.group(2))
            if HAN.search(k) and '$' not in k and k not in keys:
                keys.append(k)
    used = set(keys)
    keys += [k for k in LEGACY if k not in used]
    used |= set(LEGACY)
    for k in builtin['en']:
        if k not in used and HAN.search(k):
            keys.append(k)
    en = {k: builtin['en'][k] for k in keys if k in builtin['en']}
    (ROOT / 'data/i18n/ui_src.json').write_text(json.dumps({'keys': keys, 'en': en}, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
    print(f'문구 {len(keys)} · 영어 있는 것 {len(en)} · 코드에서 쓰는 것 {len(used)} · 사전에만 있는 것 {len(keys) - len(used)}')
    miss = [k for k in used if k not in builtin['en']]
    print(f'영어 사전에 없는 것 {len(miss)}:', miss[:15])


if __name__ == '__main__':
    main()
