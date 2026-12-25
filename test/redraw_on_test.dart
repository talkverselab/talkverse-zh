import 'package:chinese_universe/core/l10n.dart';
import 'package:chinese_universe/core/tr_text.dart' as zh;
import 'package:chinese_universe/embed.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() => AppLangPrefs.debugSet(AppLang.ko, const {}));

  testWidgets('뜻풀이가 늦게 와도 열어 둔 화면은 남고 글자만 바뀐다', (t) async {
    AppLangPrefs.debugSet(AppLang.en, const {});
    final nav = GlobalKey<NavigatorState>(); // 태블릿 오른쪽 칸처럼 앱 안에 따로 있는 Navigator
    await t.pumpWidget(RedrawOn(
      signal: AppLangPrefs.contentRev,
      child: MaterialApp(home: Navigator(key: nav, onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => const Text('home')))),
    ));
    nav.currentState!.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Column(children: [zh.Text('시험용 뜻풀이 줄'), TextField()]))));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'typed');
    expect(find.text('시험용 뜻풀이 줄'), findsOneWidget);

    AppLangPrefs.debugSet(AppLang.en, const {}, const {'시험용 뜻풀이 줄': 'late gloss'});
    AppLangPrefs.contentRev.value++;
    await t.pump();
    expect(find.text('late gloss'), findsOneWidget);
    expect(find.text('typed'), findsOneWidget, reason: '열린 화면의 상태가 그대로');
  });
}
