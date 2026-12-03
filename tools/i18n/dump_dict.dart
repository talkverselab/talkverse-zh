// 앱 안 번역 사전(kDictEn·Ja·Zh)을 JSON 으로 낸다 — tools/i18n/extract_ui.py 가 부른다.
//   dart run tools/i18n/dump_dict.dart > data/i18n/builtin.json
import 'dart:convert';

import 'package:chinese_universe/core/l10n_dict.dart';

void main() => print(jsonEncode({'en': kDictEn, 'ja': kDictJa, 'zh': kDictZh}));
