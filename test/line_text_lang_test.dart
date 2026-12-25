import 'dart:convert';
import 'dart:io';

import 'package:chinese_universe/core/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

/// 회화 번역·메모(💡)·편 제목이 앞에 이모지·번호를 붙여도 모든 화면 언어로 옮겨진다(2026-12-26, uk 검사 항목 「차」).
void main() {
  tearDown(() => AppLangPrefs.debugSet(AppLang.ko, const {}));
  Map<String, String> content(String c) => {
        for (final f in Directory('data/i18n/content_tr/$c').listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
          for (final e in (jsonDecode(f.readAsStringSync()) as Map<String, dynamic>).entries) e.key: '${e.value}',
      };

  test('모든 화면 언어: 이어 붙인 글에 한국어가 남지 않는다', () {
    final lines = <String>{};
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
      final d = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
      for (final e in [d, ...?(d['episodes'] as List?)?.cast<Map<String, dynamic>>()]) {
        if ('${e['title'] ?? ''}'.isNotEmpty && e['turns'] != null) lines.add('${e['emoji']} ${e['title']}');
        for (final t in (e['turns'] as List? ?? const [])) {
          if ('${t['note'] ?? ''}'.isNotEmpty) lines.add('💡 ${t['note']}');
          if ('${t['ko'] ?? ''}'.isNotEmpty) lines.add('${t['num']}. ${t['ko']}');
        }
      }
    }
    expect(lines.length, greaterThan(4000));
    final han = RegExp('[가-힣]'), en = content('en');
    for (final l in AppLang.values.where((l) => l != AppLang.ko && l != AppLang.zh)) {
      AppLangPrefs.debugSet(l, AppLangPrefs.parseBundle(File('assets/data/i18n/${l.code}.json').readAsStringSync()), content(l.code), l == AppLang.en ? const {} : en);
      expect([for (final s in lines) if (han.hasMatch(trc(s))) s], isEmpty, reason: l.code);
    }
  });
}
