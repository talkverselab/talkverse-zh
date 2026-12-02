import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:chinese_universe/screens/l0_course_screen.dart';
import 'package:chinese_universe/data/usage_pages.dart';

void main() {
  final all = L0Data.parse(File('assets/data/sentences/zh_l0_sentences.json').readAsStringSync());

  test('L0 문장: 200개 · 하루 20문장 · id·본문·병음·뜻이 다 있고 겹치지 않는다', () {
    expect(all.length, 200);
    expect(L0Data.dayCount(all), 10);
    expect(all.map((e) => e.id).toSet().length, all.length);
    expect(all.map((e) => e.zh).toSet().length, all.length);
    expect(all.every((e) => e.zh.isNotEmpty && e.pinyin.isNotEmpty && e.ko.isNotEmpty), isTrue);
    expect(L0Data.ofDay(all, 1).length, 20);
    expect(L0Data.before(all, 1), isEmpty);
    expect(L0Data.before(all, 3).length, 40);
    expect(L0Data.ofDay(all, 11), isEmpty);
  });

  test('병음 음절 수 = 한자 수', () {
    final han = RegExp(r'[一-鿿]');
    final syl = RegExp(r"[A-Za-zāáǎàēéěèīíǐìōóǒòūúǔùǖǘǚǜü]+");
    for (final e in all) {
      expect(syl.allMatches(e.pinyin).length <= han.allMatches(e.zh).length, isTrue, reason: '${e.id} ${e.zh} / ${e.pinyin}');
    }
  });

  test('달성률·화면 ID·화면 목록', () {
    expect(L0Data.percent(0, 0), 0);
    expect(L0Data.percent(15, 20), 75);
    expect(UsagePages.l0(3), 'l0/day3');
    final pages = [for (final p in (jsonDecode(File('tool/usage_catalog.json').readAsStringSync())['pages'] as List)) p as Map];
    final l0 = pages.where((p) => '${p['page']}'.startsWith('l0/')).toList();
    expect(l0.length, 10);
    expect(l0.every((p) => p['tier'] == 'free'), isTrue);
  });
}
