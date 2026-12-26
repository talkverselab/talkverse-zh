import 'dart:convert';

import 'package:chinese_universe/services/lexicon_service.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';

/// 절벽 단어 카드에 나오는 낱말마다 읽기·한국어 뜻이 있고, 읽기가 그 뜻의 것인지(2026-12-26).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final lex = LexiconService.instance;

  test('절벽 단어: 한자 낱말만 있고 모두 읽기와 뜻이 있다', () async {
    await lex.ensureLoaded();
    final rows = (await rootBundle.loadString('assets/data/freq/lang_zh_with_regions.csv')).split('\n').skip(1).where((l) => l.trim().isNotEmpty).toList();
    expect(rows.length, 2440);
    final toneless = RegExp(r'^[a-z ]+$'), hun = RegExp(r'^[가-힣]+ [가-힣](/|$)');
    for (final l in rows) {
      final w = l.split(',')[1];
      expect(RegExp(r'^[\u4e00-\u9fff]+$').hasMatch(w), isTrue, reason: '한자 낱말이 아님: $w');
      final e = lex.lookup(w);
      expect(e, isNotNull, reason: '뜻이 없음: $w');
      expect(e!.meanings.first, isNotEmpty, reason: w);
      if (w.length == 1) expect(hun.hasMatch(e.meanings.first), isFalse, reason: '훈음이 낱말 뜻으로 나옴: $w ${e.meanings.first}');
      expect(e.pinyin, isNotEmpty, reason: w);
      expect(RegExp(r'\d').hasMatch(e.pinyin), isFalse, reason: '$w ${e.pinyin}');
      if (toneless.hasMatch(e.pinyin)) expect(['de', 'le', 'ma', 'ba', 'ne', 'a', 'ya', 'la', 'me', 'zhe', 'zi', 'men'], contains(e.pinyin), reason: w);
    }
  });

  test('읽기는 낱말 뜻에 맞는 것, 글자 화면은 글자의 대표 읽기', () async {
    await lex.ensureLoaded();
    const want = {'说': 'shuō', '听': 'tīng', '要': 'yào', '看': 'kàn', '给': 'gěi', '教': 'jiāo', '倒': 'dǎo', '合': 'hé', '处': 'chù', '么': 'me', '哦': 'ò', '朝鲜': 'cháo xiǎn', '一个': 'yī ge', '重点': 'zhòng diǎn'};
    want.forEach((w, py) => expect(lex.lookup(w)?.pinyin, py, reason: w));
    expect(lex.lookup('落')?.pinyin, 'là');
    expect(lex.charPinyin('落'), 'luò');
    expect(lex.lookup('给')?.meanings.first, '주다·~에게');
  });

  test('한자 단계표의 읽기가 1,500자표와 같다', () async {
    Future<Map<String, String>> read(String a) async => {
          for (final s in (jsonDecode(await rootBundle.loadString('assets/data/hanzi/$a')) as Map)['stages'] as List)
            for (final c in s['chars'] as List)
              if (c['pinyin_raw'] != null) c['char'] as String: (c['pinyin_raw'] as String).toLowerCase(),
        };
    final a = await read('hanzi_stages.json'), b = await read('hanzi_hsk1500.json');
    expect([for (final c in a.keys) if (b[c] != null && a[c] != b[c]) '$c ${a[c]} ${b[c]}'], isEmpty);
  });
}
