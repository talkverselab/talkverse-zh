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
      // 파일마다 편을 담는 구조가 달라(L4) 끝까지 훑는다
      void walk(Object? o) {
        if (o is List) o.forEach(walk);
        if (o is! Map) return;
        if ('${o['title'] ?? ''}'.isNotEmpty && o['emoji'] != null) lines.add('${o['emoji']} ${o['title']}');
        if ('${o['note'] ?? ''}'.isNotEmpty) lines.add('💡 ${o['note']}');
        if (o['ko'] is String && '${o['ko']}'.isNotEmpty) lines.add('${o['num'] ?? 1}. ${o['ko']}');
        for (final e in o.entries) {
          if (e.key != 'key_notes') walk(e.value); // key_notes 는 화면에 안 나온다
        }
      }

      walk(jsonDecode(f.readAsStringSync()));
    }
    expect(lines.length, greaterThan(4000));
    final han = RegExp('[가-힣]'), en = content('en');
    for (final l in AppLang.values.where((l) => l != AppLang.ko && l != AppLang.zh)) {
      AppLangPrefs.debugSet(l, AppLangPrefs.parseBundle(File('assets/data/i18n/${l.code}.json').readAsStringSync()), content(l.code), l == AppLang.en ? const {} : en);
      // 앞에 붙인 것(이모지·번호)은 그대로, 뒤는 통째로 찾은 번역과 똑같아야 한다(「{0}일」 틀에 걸리거나 따옴표가 떨어지지 않게)
      String want(String s) {
        final i = s.indexOf(' ') + 1;
        return s.substring(0, i) + trc(s.substring(i));
      }

      expect([for (final s in lines) if (han.hasMatch(trc(s)) || trc(s) != want(s)) s], isEmpty, reason: l.code);
      final own = content(l.code), ui = AppLangPrefs.parseBundle(File('assets/data/i18n/${l.code}.json').readAsStringSync());
      final notes = [for (final s in lines) if (s.startsWith('💡 ')) s.substring(3)];
      expect([for (final n in notes) if (trc('💡 $n') != '💡 ${han.hasMatch(n) ? ui[n] ?? own[n] : n}') n], isEmpty, reason: '${l.code} 메모');
    }
  });
}
