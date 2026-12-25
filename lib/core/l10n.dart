import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../services/script_sync.dart';
import 'embed_env.dart';
import 'l10n_dict.dart';
import 'prefs.dart';

/// 화면 언어(설명 언어) — 한국어(원문) + 출시국에서 쓰는 말 21개(사용자 지시 2026-12-03, 베트남어앱과 같게).
/// 화면 문구(메뉴·버튼·안내)는 번역 묶음으로, 학습 자료의 한국어 뜻풀이(회화 뜻·낱말 뜻·설명)는 고른 언어의
/// 뜻풀이 묶음(서버 `i18n_content/<코드>.json`, 기기에 받아 둠)으로 바뀐다 — 뜻풀이 묶음이 없으면 한국어 그대로.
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

  /// 학습 자료 뜻풀이(한국어 → 고른 언어). 화면 문구 묶음에 없는 것만 여기서 찾는다.
  static Map<String, String> _content = const {};

  /// 번역 묶음이 늦게 와서 바뀌면 1씩 오른다 — 이미 그려진 화면이 한국어로 남지 않게 글자만 다시 그린다(embed.dart RedrawOn).
  static final ValueNotifier<int> contentRev = ValueNotifier<int>(0);
  static Map<String, String> _contentEn = const {};

  static Future<void> load() async {
    final p = await Prefs.getInstance();
    final v = p.getString(_key);
    chosenN.value = v != null;
    // 아직 안 골랐으면 기기 언어로 짐작해 둔다 — 첫 실행의 내려받기 화면이 언어 고르기보다 먼저 나온다(12-25).
    // chosen 은 false 그대로라 고르기 화면은 나온다.
    final l = v == null ? guess() : AppLang.values.firstWhere((l) => l.code == v, orElse: () => AppLang.ko);
    if (await _loadBundle(l)) lang.value = l;
  }

  static Future<void> set(AppLang l) async {
    final p = await Prefs.getInstance();
    await p.setString(_key, l.code);
    if (await _loadBundle(l)) lang.value = l;
    chosenN.value = true;
  }

  /// 기기 언어에서 짐작한 첫 제안(없으면 영어).
  static AppLang guess([Locale? device]) {
    final c = (device ?? PlatformDispatcher.instance.locale).languageCode;
    final code = c == 'tl' ? 'fil' : c;
    return AppLang.values.firstWhere(
      (l) => l.code == code,
      orElse: () => AppLang.en,
    );
  }

  /// 번역 묶음 읽기 — 없거나 깨졌으면 빈 표(앱 안 사전·영어·한국어 차례로 물러난다).
  /// 다 읽은 뒤 한꺼번에 바꾼다 — 먼저 비우면 그사이 화면이 한국어로 비친다(2026-12-25).
  /// 읽는 사이에 다른 언어를 또 골랐으면 읽은 것을 버리고 false.
  static Future<bool> _loadBundle(AppLang l) async {
    final seq = ++_seq;
    var ui = const <String, String>{}, own = const <String, String>{}, en = const <String, String>{};
    if (l != AppLang.ko) {
      try {
        ui = parseBundle(await ScriptSync.instance.load('i18n/${l.code}.json'));
      } catch (_) {}
      // 고른 언어의 뜻풀이 + (그 언어 묶음에 없는 것을 메울) 영어 뜻풀이. 영어 묶음도 없으면 한국어 그대로.
      own = await _readOne(l);
      if (l != AppLang.en) en = await _readOne(AppLang.en);
    }
    if (seq != _seq) return false;
    _bundle = ui;
    _content = own;
    _contentEn = en;
    if (l != AppLang.ko) _fetchContent(l).ignore();
    return true;
  }

  static int _seq = 0;

  /// 서버 원고를 새로 받은 뒤 화면 문구 묶음만 다시 읽는다 — 실패하거나 그사이 언어가 바뀌었으면 쓰던 것 그대로.
  static Future<void> reload() async {
    final l = lang.value, seq = _seq;
    if (l == AppLang.ko) return;
    try {
      final ui = parseBundle(await ScriptSync.instance.load('i18n/${l.code}.json'));
      if (seq != _seq || lang.value != l) return;
      _bundle = ui;
      contentRev.value++; // 떠 있는 화면의 글자만 다시 그린다
    } catch (_) {}
  }

  /// 뜻풀이 묶음 — 언어마다 크므로(수만 문장) 앱에 싣지 않고 고른 언어 것만 서버에서 받아 기기에 둔다.
  /// 서버 파일이 바뀌면(ETag) 다시 받아 다음 화면부터 쓴다. 없거나 끊기면 한국어 뜻풀이 그대로.
  static const contentRoot =
      'https://auth.talkverse.uk/art/script/zh/i18n_content';

  static Future<File> _contentFile(AppLang l) async =>
      File('${await dataDir()}/i18n_content_${l.code}.json');

  static Future<Map<String, String>> _readOne(AppLang l) async {
    try {
      final f = await _contentFile(l);
      if (f.existsSync()) return parseBundle(await f.readAsString());
    } catch (_) {}
    return const {};
  }

  static Future<void> _fetchContent(AppLang l) async {
    final own = await _fetchOne(l);
    if (own != null && lang.value == l) {
      final first = _content.isEmpty;
      _content = own;
      if (first) contentRev.value++;
    }
    if (l == AppLang.en) return;
    final en = await _fetchOne(AppLang.en);
    if (en != null && lang.value == l) _contentEn = en;
  }

  static Future<Map<String, String>?> _fetchOne(AppLang l) async {
    try {
      final p = await Prefs.getInstance();
      final tagKey = 'i18n_content_etag_${l.code}';
      final f = await _contentFile(l);
      final tag = f.existsSync() ? p.getString(tagKey) : null;
      final r = await http
          .get(Uri.parse('$contentRoot/${l.code}.json'), headers: {if (tag != null) 'If-None-Match': tag})
          .timeout(const Duration(seconds: 40));
      if (r.statusCode != 200) return null;
      final m = parseBundle(utf8.decode(r.bodyBytes)); // 깨진 것은 쓰지 않는다
      await f.writeAsBytes(r.bodyBytes, flush: true);
      final t = r.headers['etag'];
      if (t != null) await p.setString(tagKey, t);
      return m;
    } catch (_) {
      return null; // 없거나 끊기면 다음에
    }
  }

  static Map<String, String> parseBundle(String raw) {
    final s =
        (json.decode(raw) as Map<String, dynamic>)['s']
            as Map<String, dynamic>? ??
        const {};
    return {
      for (final e in s.entries)
        if (e.value is String && (e.value as String).isNotEmpty)
          e.key: e.value as String,
    };
  }

  @visibleForTesting
  static void debugSet(
    AppLang l,
    Map<String, String> bundle, [
    Map<String, String> content = const {}, Map<String, String> contentEn = const {}]) {
    _contentEn = contentEn;
    _bundle = bundle;
    _content = content;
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
  return AppLangPrefs.lang.value == AppLang.en ? enSingular(s) : s;
}

/// 영어 단수 — 「1 episodes」「1 days」를 「1 episode」「1 day」로(uk 12-10, trf 공통).
String enSingular(String s) => s.replaceAllMapped(_enOnePlural, (m) => '${m[1]}${_enSing[m[2]!.toLowerCase()] ?? m[2]!.substring(0, m[2]!.length - 1)}');
final _enOnePlural = RegExp(r'(?<![\d.,])(1 )(episodes|sessions|days|lessons|characters|words|sentences|questions|turns|lines|minutes|seconds|families|stages|levels|units|cards|courses|times|items|hours|weeks|months|steps|points|reviews|parts|dialogues|stories|syllables|sounds|tones|chunks|phrases|mistakes)\b', caseSensitive: false);
const _enSing = {'families': 'family', 'stories': 'story'};

final _hangul = RegExp('[가-힣]');

/// 낱말 뜻 — 「낱말|뜻」 열쇠를 먼저 찾는다(한 음절 뜻 「비」·동음이의어는 한국어만으로는 못 옮긴다 — 2026-12-09), 없으면 [trc].
String trw(String zh, String ko) {
  if (AppLangPrefs.lang.value == AppLang.ko || ko.isEmpty) return ko;
  final k = '$zh|$ko';
  return AppLangPrefs._content[k] ?? AppLangPrefs._contentEn[k] ?? trc(ko);
}

/// 낱말 뜻의 첫 갈래만(칩·작은 칸) — 반드시 옮긴 뒤에 자른다. 한국어를 먼저 자르면 「일·사건」의 「일」이 「일요일」로 나오거나
/// 번역을 못 찾아 한국어가 그대로 나온다(2026-12-26). 다른 화면 언어에서 옮긴 뜻이 없으면 빈 글.
String trwShort(String zh, String ko) {
  final t = trw(zh, ko);
  if (AppLangPrefs.lang.value != AppLang.ko && _hangul.hasMatch(t)) return '';
  return t.split(_senseSep).map((x) => x.trim()).firstWhere((x) => x.isNotEmpty, orElse: () => '');
}
final _senseSep = RegExp(r'[,;·/・](?![^()]*\))'); // 괄호 안의 쉼표에서는 자르지 않는다

/// 학습 자료의 한국어 뜻풀이 — 화면 문구 묶음 → 뜻풀이 묶음 → 앱 안 사전 차례로 찾고, 그 언어 뜻풀이가 없으면 영어 뜻풀이로,
/// 그것도 없으면 한국어 그대로(한국어를 모르는 사용자에게는 영어 뜻이 낫다 — 베트남어앱과 같게).
/// 한글이 없는 글(중국어·병음·이미 옮긴 문구)은 그대로 돌려준다. [Text](tr_text.dart)가 부른다.
String trc(String s) {
  final l = AppLangPrefs.lang.value;
  if (l == AppLang.ko || s.isEmpty || !_hangul.hasMatch(s)) return s;
  final hit =
      AppLangPrefs._bundle[s] ?? AppLangPrefs._content[s] ?? _builtin(l)?[s] ?? AppLangPrefs._contentEn[s];
  if (hit != null) return hit;
  final t = s.trim();
  if (t.length != s.length) {
    final h2 =
        AppLangPrefs._bundle[t] ?? AppLangPrefs._content[t] ?? _builtin(l)?[t] ?? AppLangPrefs._contentEn[t];
    if (h2 != null) return s.replaceFirst(t, h2);
  }
  // 「🥟 만두 빚기」처럼 이모지 뒤에 제목을 붙인 글 — 뒤쪽만 찾아 옮긴다(2026-12-08)
  final sp = s.indexOf(' ');
  if (sp > 0 && sp <= 8 && !_hangul.hasMatch(s.substring(0, sp))) {
    final rest = s.substring(sp + 1);
    final h3 = AppLangPrefs._bundle[rest] ??
        AppLangPrefs._content[rest] ??
        _builtin(l)?[rest] ??
        AppLangPrefs._contentEn[rest];
    if (h3 != null) return s.substring(0, sp + 1) + h3;
  }
  return s;
}
