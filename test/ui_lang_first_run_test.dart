import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Locale;

import 'package:chinese_universe/core/l10n.dart';
import 'package:chinese_universe/core/prefs.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 첫 실행에 언어 고르기보다 먼저(내려받기 화면) 또는 고르는 화면에 나오는 글.
const _first = ['중국어유니버스', '그림과 소리 내려받기', '미리 받아 두면 그림과 소리가 기다림 없이 바로 나와요.', '그림 {0}장 · 소리 {1}개 · 약 {2}MB', '와이파이에서 받기를 권해요.',
  '「나중에」를 고르면 받지 않고 앱을 엽니다. 프로필의 설정에서 언제든 받을 수 있어요.', '지금 받기', '나중에', '그림과 소리를 받는 중', '그만 받고 앱 열기',
  '{0}개를 받지 못했어요.', '다시 받기', '앱 열기', '언어를 골라 주세요'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('ui_lang_first');
  setUpAll(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path));
  tearDownAll(() {
    AppLangPrefs.debugSet(AppLang.ko, const {});
    dir.deleteSync(recursive: true);
  });

  test('첫 실행 — 고른 값이 없으면 기기 언어로 짐작하고 고르기 화면은 그대로 나온다', () async {
    SharedPreferences.setMockInitialValues({});
    await AppLangPrefs.load();
    expect(AppLangPrefs.lang.value, AppLang.en); // 시험 기기 = en_US
    expect(AppLangPrefs.chosen, isFalse);
  });

  test('고른 값이 있으면 기기 언어와 상관없이 그것을 쓴다', () async {
    final p = await Prefs.getInstance();
    await p.setString('app_lang', 'ko');
    await AppLangPrefs.load();
    expect(AppLangPrefs.lang.value, AppLang.ko);
    expect(AppLangPrefs.chosen, isTrue);
  });

  test('기기 언어 짐작 — 한국어는 한국어, 없는 말은 영어', () {
    expect([for (final c in ['ko', 'ja', 'zh', 'tl', 'sv']) AppLangPrefs.guess(Locale(c)).code], ['ko', 'ja', 'zh', 'fil', 'en']);
  });

  test('첫 실행 화면의 글이 한국어 말고는 어느 언어에서도 한글로 남지 않고, 영어로 물러나지도 않는다', () {
    for (final l in AppLang.values.where((l) => l != AppLang.ko)) {
      final f = File('assets/data/i18n/${l.code}.json');
      final b = f.existsSync() ? AppLangPrefs.parseBundle(f.readAsStringSync()) : const <String, String>{};
      if (f.existsSync()) expect(jsonDecode(f.readAsStringSync()), isA<Map>());
      AppLangPrefs.debugSet(l, b);
      for (final s in _first) {
        expect(tr(s), isNot(matches(RegExp('[가-힣]'))), reason: '${l.code} $s');
        expect(trc(s), isNot(matches(RegExp('[가-힣]'))), reason: '${l.code} trc $s');
      }
      // 앱 안 사전이 있는 en·ja·zh 말고는 묶음에 다 있어야 영어로 물러나지 않는다
      if (!const {AppLang.en, AppLang.ja, AppLang.zh}.contains(l)) {
        expect(_first.where((s) => !b.containsKey(s)), isEmpty, reason: l.code);
      }
    }
  });
}
