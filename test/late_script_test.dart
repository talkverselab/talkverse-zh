import 'package:chinese_universe/screens/dialogue_screen.dart';
import 'package:chinese_universe/services/dialogue_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Dialogue _d(String id, String title) => Dialogue.fromJson({
      'id': id, 'region': 'R1', 'island': 'life', 'title': title, 'emoji': '🍜', 'scene': '', 'speakers': {'A': '{name}', 'B': '小雨'},
      'turns': [{'num': 1, 'speaker': 'A', 'zh': '你好', 'pinyin': 'Nǐ hǎo', 'ko': '안녕'}],
    });

void main() {
  testWidgets('늦게 온 서버 원고가 열려 있는 편 목록에 바로 보인다', (t) async {
    final svc = DialogueService.instance..debugSetDialogues([_d('x1', '옛 제목')]);
    await t.pumpWidget(MaterialApp(home: DialogueListScreen(region: 'R1', island: DialogueService.topicOf('life'))));
    expect(find.text('옛 제목'), findsOneWidget);
    svc.debugSetDialogues([_d('x1', '새 제목'), _d('x2', '새 편')]);
    svc.revision.value++;
    await t.pump();
    expect(find.text('옛 제목'), findsNothing);
    expect(find.text('새 제목'), findsOneWidget);
    expect(find.text('새 편'), findsOneWidget);
  });
}
