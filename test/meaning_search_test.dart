import 'dart:convert';
import 'dart:io';

import 'package:chinese_universe/core/l10n.dart';
import 'package:chinese_universe/services/chunk_index_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// 뜻으로 찾기 — 화면에 보이는 말로도 찾아진다(2026-12-26, uk 검사 항목 「자」).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => AppLangPrefs.debugSet(AppLang.ko, const {}));
  Map<String, String> content(String c) => {
        for (final f in Directory('data/i18n/content_tr/$c').listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
          for (final e in (jsonDecode(f.readAsStringSync()) as Map<String, dynamic>).entries) e.key: '${e.value}',
      };
  final svc = ChunkIndexService.instance;
  List<String> find(String q) => svc.search(q).map((h) => h.chunk).toList();

  test('맞춰 보기: 띄어 쓰는 말은 낱말 첫머리부터', () {
    expect(ChunkIndexService.meaningMatches('to hear · listen', 'ear'), isFalse);
    expect(ChunkIndexService.meaningMatches('to hear · Listen', 'listen'), isTrue);
    expect(ChunkIndexService.meaningMatches('友達・友人', '友人'), isTrue);
    expect(ChunkIndexService.meaningMatches('сайхан', 'хан'), isFalse);
  });

  test('화면 언어마다: 그 말로 친 뜻으로 朋友 를 찾고, 한자·병음·한국어로도 찾는다', () async {
    await svc.ensureLoaded();
    expect(svc.search('放鸽子').isNotEmpty || svc.searchSentencesByMeaning('위챗').isNotEmpty, isTrue);
    expect(svc.sentenceCount, greaterThan(850), reason: '옛 회화 L2~L4 문장도 찾기에 들어간다');
    final sw = Stopwatch()..start();
    expect(find('朋友').first, '朋友');
    expect(find('pengyou'), contains('朋友'));
    expect(find('친구'), contains('朋友'));
    final en = content('en');
    for (final l in AppLang.values.where((l) => l != AppLang.ko && l != AppLang.zh)) {
      AppLangPrefs.debugSet(l, AppLangPrefs.parseBundle(File('assets/data/i18n/${l.code}.json').readAsStringSync()), content(l.code), l == AppLang.en ? const {} : en);
      final word = trwShort('朋友', '친구');
      expect(find(word), contains('朋友'), reason: '${l.code}: $word');
      expect(find('péngyou'), contains('朋友'), reason: l.code);
    }
    // ignore: avoid_print
    print('찾기 ${sw.elapsedMilliseconds}ms');
  });
}
