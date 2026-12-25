import 'dart:convert';
import 'dart:io';

import 'package:chinese_universe/core/l10n.dart';
import 'package:flutter_test/flutter_test.dart';

/// 낱말 뜻이 화면 언어마다 제 낱말의 번역으로 나오나(2026-12-26, uk 「엉뚱한 뜻이 나오는 오류」).
void main() {
  tearDown(() => AppLangPrefs.debugSet(AppLang.ko, const {}));
  Map<String, dynamic> j(String p) => jsonDecode(File(p).readAsStringSync()) as Map<String, dynamic>;
  Map<String, String> content(String c) => {
        for (final f in Directory('data/i18n/content_tr/$c').listSync().whereType<File>().where((f) => f.path.endsWith('.json')))
          for (final e in j(f.path).entries) e.key: '${e.value}',
      };

  final words = <(String, String)>{
    for (final t in j('assets/data/vocab/hsk_words.json')['themes'] as List)
      for (final s in t['sections'] as List)
        for (final w in s['words'] as List) (w['zh'] as String, w['ko'] as String? ?? ''),
    for (final w in j('assets/data/vocab/conv_extra.json')['words'] as List) (w['zh'] as String, w['ko'] as String? ?? ''),
    for (final w in j('assets/data/freq/conv_words_zh.json')['words'] as List) (w['word'] as String, w['ko'] as String? ?? ''),
    for (final f in ['hanzi_stages', 'hanzi_hsk1500'])
      for (final s in j('assets/data/hanzi/$f.json')['stages'] as List)
        for (final c in s['chars'] as List) (c['char'] as String, c['meaning'] as String? ?? ''),
    // 회화 칩의 「이 문장에서의 뜻」(lemmas 넷째 칸)
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json')))
      for (final t in (j(f.path)['turns'] as List? ?? const []))
        for (final l in (t['lemmas'] as List? ?? const []))
          if ((l as List).length > 3) (l[1] as String, l[3] as String),
  }.where((w) => w.$2.isNotEmpty).toList();
  final han = RegExp('[가-힣]');

  test('모든 화면 언어: 낱말 뜻이 한국어로 남지 않고, 화면 문구나 다른 낱말의 번역이 끼어들지 않는다', () {
    final en = content('en'), ui = (jsonDecode(File('data/i18n/ui_src.json').readAsStringSync())['keys'] as List).cast<String>().toSet();
    for (final l in AppLang.values.where((l) => l != AppLang.ko && l != AppLang.zh)) {
      final own = content(l.code);
      AppLangPrefs.debugSet(l, AppLangPrefs.parseBundle(File('assets/data/i18n/${l.code}.json').readAsStringSync()), own, l == AppLang.en ? const {} : en);
      final bad = <String>[];
      for (final (zh, ko) in words) {
        final t = trw(zh, ko);
        if (han.hasMatch(t) || t.contains('|') || trwShort(zh, ko).isEmpty) bad.add('$zh|$ko → $t');
        if (ui.contains(ko) && !own.containsKey('$zh|$ko')) bad.add('$zh|$ko: 화면 문구와 같은 뜻인데 낱말 열쇠가 없음');
        // 영어에만 낱말 열쇠가 있으면 이 언어 화면에 영어 뜻이 나온다
        if (en.containsKey('$zh|$ko') && !own.containsKey('$zh|$ko')) bad.add('$zh|$ko: 영어에만 낱말 열쇠');
      }
      expect(bad, isEmpty, reason: l.code);
    }
  });

  test('회화 칩: 문장에 있는 글자만, 손질한 칩(tools/lemma_fixes.json)이 편 파일과 같다', () {
    final fx = j('tools/lemma_fixes.json');
    final bad = <String>[];
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
      final d = j(f.path);
      for (final t in (d['turns'] as List? ?? const [])) {
        final id = '${d['id']}#${t['num']}', ls = t['lemmas'] as List? ?? const [];
        for (final l in ls) {
          if (!(t['zh'] as String).contains(l[0] as String)) bad.add('$id ${l[0]}');
        }
        for (final g in (t['tags'] as List? ?? const []).cast<String>().where((g) => g.startsWith('expr:'))) {
          final cut = RegExp(r'[?？!！〜~…]');
          if (!(t['zh'] as String).replaceAll(cut, '').contains(g.substring(5).replaceAll(cut, ''))) bad.add('$id $g');
        }
        // 메모 「낱말 = 뜻」의 낱말이 문장에 있나(문장을 고친 뒤 남은 옛 메모 — 2026-12-26). 扎下头发 처럼 사이가 벌어진 것은 글자로 본다.
        final m = RegExp(r'^([\u4e00-\u9fff]+) = ').firstMatch('${t['note'] ?? ''}');
        if (m != null && m[1]!.split('').any((c) => !(t['zh'] as String).contains(c))) bad.add('$id 💡 ${t['note']}');
        final x = fx[id];
        if (x != null && x['zh'] == t['zh'] && jsonEncode(x['lemmas']) != jsonEncode(ls)) bad.add('$id 손질과 다름');
      }
    }
    expect(bad, isEmpty);
  });

  test('짧은 뜻: 옮긴 뒤에 자르고, 괄호 안에서는 자르지 않고, 번역이 없으면 빈 글', () {
    AppLangPrefs.debugSet(AppLang.fr, const {'일': 'Dim'}, const {'일·사건': 'affaire · événement', '(양사) 척·쌍': '(classificateur, animaux) unité · paire'});
    expect(trwShort('事', '일·사건'), 'affaire');
    expect(trwShort('只', '(양사) 척·쌍'), '(classificateur, animaux) unité');
    expect(trwShort('X', '없는 뜻'), '');
    AppLangPrefs.debugSet(AppLang.ko, const {});
    expect(trwShort('事', '일·사건'), '일');
  });

  test('낱말 뜻을 그리는 곳은 trw·trwShort 를 거친다(한국어 뜻을 그대로 Text 에 넣지 않음)', () {
    final raw = RegExp(r"Text\(\s*(?:'· \$\{m\.trim\(\)\}'|meanings\.first|gloss!?\.split|w\.ko\b|word\.ko\b|c\.ko\b|w\.gloss)");
    final hits = [
      for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')))
        if (raw.hasMatch(f.readAsStringSync())) f.path,
    ];
    expect(hits, isEmpty);
  });
}
