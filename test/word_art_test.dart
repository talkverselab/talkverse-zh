import 'dart:convert';
import 'dart:io';

import 'package:chinese_universe/services/art_service.dart';
import 'package:chinese_universe/services/dialogue_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// 낱말 그림은 낱말이 꼭 같을 때만 — 순위가 같은 다른 그림·글자만 겹친 그림을 붙이지 않는다(2026-12-26).
void main() {
  final art = ArtService.instance;
  const words = ['天下', '明天', '一点', '家长', '长大', '谢谢', '阿姨', '分钟', '拿铁', '一次', '是不是'];
  setUp(() => art.setForTest(json.encode({
        'base': 'https://x/art/',
        'items': [for (final (i, w) in words.indexed) {'word': w, 'rank': i + 1, 'key_512': '$i.webp'}],
      })));

  Future<String?> pick(String zh, List<String> cut) async => (await art.urlInText(zh, [
        for (final c in cut) Lemma(c.split(':').first, c.split(':').last, ''),
      ]))?.key;

  test('낱말로 찾기 — 꼭 같을 때만', () async {
    expect(await art.urlFor('天下'), 'https://x/art/0.webp');
    expect(await art.urlFor('天'), isNull);
  });

  test('문장에서 찾기 — 글자만 겹친 것은 버린다', () async {
    expect(await pick('那换我说，明天下班你留下。', ['换', '说', '明天', '下班', '留下']), '明天');
    expect(await pick('都十一点了，你在哪儿呢', ['都', '十一点', '哪儿']), isNull);
    expect(await pick('我是在外婆家长大的。', ['在', '外', '婆', '家', '长大']), '长大');
    expect(await pick('我也是第一次来。', ['也', '是', '第一次', '来']), isNull);
    expect(await pick('不是不是，看你照片呢。', ['看', '照片']), isNull);
  });

  test('문장에서 찾기 — 맞는 낱말은 그대로 찾는다(이어 붙인 꼴·사전형·낱말 정보가 없는 말)', () async {
    expect(await pick('两杯拿铁。', ['两杯:杯', '拿', '铁']), '拿铁');
    expect(await pick('就五分钟。', ['就', '五分钟:分钟']), '分钟');
    expect(await pick('谢谢你送我', ['送']), '谢谢');
    expect(await pick('叫谁阿姨呢？', ['叫', '谁']), '阿姨');
  });

  test('실제 회화 — 낱말 정보로 쪼갠 자리와 어긋난 그림이 없다', () {
    final known = {...words, '不好', '过去', '有的', '最好', '好看', '一个', '三个', '千万'};
    Set<String> of(String id, int n) {
      final f = Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().firstWhere((f) => f.path.endsWith('/$id.json'));
      final t = (json.decode(f.readAsStringSync())['turns'] as List).map((e) => DialogueTurn.fromJson(e as Map<String, dynamic>)).firstWhere((t) => t.num == n);
      return ArtService.wordsIn(t.zh, t.lemmas, known).intersection(known);
    }

    expect(of('tv_02', 9), isEmpty); // 九点、十点、十一点
    expect(of('tv_05', 10), isEmpty); // 一千万
    expect(of('r2_love_n08', 10), {'明天'}); // 明天下班
    expect(of('r1_love_c4', 8), {'好看'}); // 最好看
  });
}
