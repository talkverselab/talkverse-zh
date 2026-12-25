// 묶음 태그(편 파일의 series) — 값이 있으면 묶음 편, 빼면 보통 주제 편으로 돌아간다(서버 원고만으로 바뀜).
import 'dart:convert';
import 'dart:io';

import 'package:chinese_universe/services/dialogue_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('series 태그를 읽고, 빼거나 비우면 없는 것으로 본다', () {
    final j = json.decode(File('assets/data/dialogues/R1/life/tv_01.json').readAsStringSync()) as Map<String, dynamic>;
    expect(Dialogue.fromJson(j).series, '토크버스 필수 회화');
    expect(Dialogue.fromJson({...j}..remove('series')).series, isNull);
    expect(Dialogue.fromJson({...j, 'series': '  '}).series, isNull);
    expect(Dialogue.fromJson(j).level, isNull); // 난이도를 안 적으면 구역(R1)에서
    expect(Dialogue.fromJson({...j, 'level': 'L2'}).level, 'L2');
    expect(Dialogue.fromJson({...j}..remove('series')).island, 'life'); // 태그를 빼면 「생활」 주제 줄로 내려간다
  });
}
