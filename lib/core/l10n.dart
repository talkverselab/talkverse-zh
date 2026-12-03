import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../services/script_sync.dart';
import 'l10n_dict.dart';
import 'prefs.dart';

/// 화면 언어(설명 언어) — 한국어(원문) + 출시국에서 쓰는 말 21개(사용자 지시 2026-12-03, 베트남어앱과 같게).
/// 화면 문구(메뉴·버튼·안내)만 바뀐다. 회화·단어 콘텐츠는 그대로.
/// English·日本語·中文 은 앱 안 사전(`l10n_dict.dart`)이 바탕이고, 나머지는 번역 묶음 `assets/data/i18n/<코드>.json`
/// (`{"s": {한국어: 번역}}`, 서버 원고로도 받아 빌드 없이 고침 — `tools/i18n/pack_ui.py`)에서 읽는다.
/// 가르치는 말이 중국어라 번체 중국어 화면은 두지 않는다.
enum AppLang {
  ko('ko', '한국어'),
  en('en', 'English'),
  ja('ja', '日本語'),
  zh('zh', '中文'),
  vi('vi', 'Tiếng Việt'),
  th('th', 'ไทย'),
  id('id', 'Bahasa Indonesia'),
  ms('ms', 'Bahasa Melayu'),
  fil('fil', 'Filipino'),
  my('my', 'မြန်မာ'),
  km('km', 'ខ្មែរ'),
  lo('lo', 'ລາວ'),
  hi('hi', 'हिन्दी'),
  uz('uz', 'Oʻzbekcha'),
  kk('kk', 'Қазақша'),
  mn('mn', 'Монгол'),
  es('es', 'Español'),
  pt('pt', 'Português'),
  de('de', 'Deutsch'),
  fr('fr', 'Français'),
  it('it', 'Italiano'),
  nl('nl', 'Nederlands');

  final String code;
  final String label;
  const AppLang(this.code, this.label);
}

/// 표시 언어 전역 설정. 바꾸면 앱 루트가 통째로 다시 그려진다.
class AppLangPrefs {
  AppLangPrefs._();

  static const _key = 'app_lang';
  static final ValueNotifier<AppLang> lang = ValueNotifier<AppLang>(AppLang.ko);

  /// 사용자가 한 번이라도 골랐는가 — 아니면 처음 켤 때 고르는 화면을 보인다.
  static bool get chosen => chosenN.value;
  static final ValueNotifier<bool> chosenN = ValueNotifier<bool>(false);

  static bool get isKo => lang.value == AppLang.ko;
  static bool get isEn => lang.value == AppLang.en;

  static Map<String, String> _bundle = const {};

  static Future<void> load() async {
    final p = await Prefs.getInstance();
    final v = p.getString(_key);
    chosenN.value = v != null;
    final l = AppLang.values.firstWhere((l) => l.code == (v ?? 'ko'), orElse: () => AppLang.ko);
    await _loadBundle(l);
    lang.value = l;
  }

  static Future<void> set(AppLang l) async {
    final p = await Prefs.getInstance();
    await p.setString(_key, l.code);
    await _loadBundle(l);
    lang.value = l;
    chosenN.value = true;
  }

  /// 기기 언어에서 짐작한 첫 제안(없으면 영어).
  static AppLang guess() {
    final c = PlatformDispatcher.instance.locale.languageCode;
    final code = c == 'tl' ? 'fil' : c;
    return AppLang.values.firstWhere((l) => l.code == code, orElse: () => AppLang.en);
  }

  /// 번역 묶음 읽기 — 없거나 깨졌으면 빈 표(앱 안 사전·영어·한국어 차례로 물러난다).
  static Future<void> _loadBundle(AppLang l) async {
    _bundle = const {};
    if (l == AppLang.ko) return;
    try {
      _bundle = parseBundle(await ScriptSync.instance.load('i18n/${l.code}.json'));
    } catch (_) {}
  }

  static Map<String, String> parseBundle(String raw) {
    final s = (json.decode(raw) as Map<String, dynamic>)['s'] as Map<String, dynamic>? ?? const {};
    return {
      for (final e in s.entries)
        if (e.value is String && (e.value as String).isNotEmpty) e.key: e.value as String,
    };
  }

  @visibleForTesting
  static void debugSet(AppLang l, Map<String, String> bundle) {
    _bundle = bundle;
    lang.value = l;
  }
}

Map<String, String>? _builtin(AppLang l) => switch (l) {
      AppLang.en => kDictEn,
      AppLang.ja => kDictJa,
      AppLang.zh => kDictZh,
      _ => null,
    };

/// 묶음(서버 원고) → 앱 안 사전 → 영어(한국어를 모르는 사용자에게는 영어가 낫다) → 한국어 원문.
String _lookup(String ko) {
  final l = AppLangPrefs.lang.value;
  if (l == AppLang.ko) return ko;
  return AppLangPrefs._bundle[ko] ?? _builtin(l)?[ko] ?? kDictEn[ko] ?? ko;
}

/// UI 문구 — 현재 언어로, 없으면 영어, 그것도 없으면 한국어 그대로.
String tr(String ko) => _lookup(ko);

/// 보간 문구 — 템플릿의 `{0}`, `{1}`… 자리에 값을 채운다.
/// 예) trf('{0}단계 · 문장당 {1}초', [stage, sec])
String trf(String template, List<Object?> args) {
  var s = _lookup(template);
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll('{$i}', '${args[i]}');
  }
  return s;
}
