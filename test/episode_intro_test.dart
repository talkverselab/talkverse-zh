import 'dart:convert';
import 'dart:io';

import 'package:chinese_universe/services/dialogue_service.dart';
import 'package:chinese_universe/widgets/episode_grammar_intro.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('문법 한 장: 편 대사에서 문법 사항을 다섯 개까지, 많이 나온 것부터 뽑는다', () {
    final points = EpisodeGrammarIntro.parse(File('assets/data/grammar/points_zh.json').readAsStringSync());
    expect(points.length, greaterThan(20));
    expect(EpisodeGrammarIntro.note, contains('외우지 마세요'));
    var withHits = 0, total = 0;
    for (final f in Directory('assets/data/dialogues/R1').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
      final d = Dialogue.fromJson(jsonDecode(f.readAsStringSync()) as Map<String, dynamic>);
      final hits = EpisodeGrammarIntro.hitsOf(d, points);
      total++;
      if (hits.isNotEmpty) withHits++;
      expect(hits.length, lessThanOrEqualTo(EpisodeGrammarIntro.max));
      for (var i = 1; i < hits.length; i++) {
        expect(hits[i - 1].count, greaterThanOrEqualTo(hits[i].count));
      }
    }
    expect(withHits / total, greaterThan(0.9)); // 거의 모든 편에 한 장이 나온다
  });

  test('주제 묶음 표: 편의 주제를 다섯 주제로 묶고, 표를 바꾸면 따라간다', () {
    expect(DialogueService.topicOf('culture'), 'friends');
    expect(DialogueService.topicKo('study'), '일·공부');
    DialogueService.applyTopics(File('assets/data/topics/topics_zh.json').readAsStringSync());
    expect(DialogueService.topicOrder, ['travel', 'life', 'love', 'friends', 'work']);
    expect(DialogueService.topicOf('survival'), 'travel');
    DialogueService.applyTopics('깨진 글');
    expect(DialogueService.topicOrder.length, 5);
  });
}
