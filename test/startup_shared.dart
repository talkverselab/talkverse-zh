import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:chinese_universe/embed.dart';
import 'package:chinese_universe/screens/boot_screen.dart';
import 'package:chinese_universe/screens/main_screen.dart';
import 'package:chinese_universe/services/content_sync.dart';
import 'package:chinese_universe/services/dialogue_service.dart';
import 'package:chinese_universe/services/script_sync.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 대답하지 않는 서버 — 연결이 끝없이 걸린다(아주 느린 인터넷).
class _HangingClient implements HttpClient {
  @override
  Duration? connectionTimeout;
  @override
  Future<HttpClientRequest> getUrl(Uri url) => Completer<HttpClientRequest>().future;
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) => Completer<HttpClientRequest>().future;
  @override
  void close({bool force = false}) {}
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _Hanging extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) => _HangingClient();
}

const _pkg = 'packages/chinese_universe/';

/// 서버가 대답하지 않아도 시작 화면이 바로 나오고 몇 초 안에 홈이 열리는지(전에는 15초 + 10초를 기다렸다 — 20초 안에 안 열리면 실패). 단독 앱·통합 앱을 각각 다른 파일에서 부른다(embedInit 은 한 번만 돈다).
void startupTests({required bool standalone}) {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final dir = Directory.systemTemp.createTempSync('startup');
  final m = binding.defaultBinaryMessenger;
  tearDownAll(() async {
    await appDb.close();
    dir.deleteSync(recursive: true);
  });

  test('기다리는 상한 — 원고 3초, 그림 목록 5초', () {
    expect(ScriptSync.startupWait, const Duration(seconds: 3));
    expect(ContentSync.startupWait, const Duration(seconds: 5));
  });

  testWidgets('${standalone ? '단독' : '통합'} 앱 — 서버가 대답하지 않아도 시작 화면이 먼저, 곧 홈', (t) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    SharedPreferences.setMockInitialValues({'zh_app_lang': 'ko'});
    m.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
    if (!standalone) {
      // 통합 앱에서는 이 앱의 자료가 packages/chinese_universe/ 아래에만 있다 — 접두 없이 부르면 없는 것으로 답한다.
      m.setMockMessageHandler('flutter/assets', (msg) async {
        final key = Uri.decodeFull(utf8.decode(msg!.buffer.asUint8List(msg.offsetInBytes, msg.lengthInBytes)));
        if (key == 'AssetManifest.bin') {
          final all = Directory('assets/data').listSync(recursive: true).whereType<File>().map((f) => '$_pkg${f.path}');
          return const StandardMessageCodec().encodeMessage({for (final a in all) a: [{'asset': a}]});
        }
        if (!key.startsWith(_pkg)) return null;
        final f = File(key.substring(_pkg.length));
        return f.existsSync() ? ByteData.sublistView(f.readAsBytesSync()) : null;
      });
    }
    HttpOverrides.global = _Hanging();
    addTearDown(() => HttpOverrides.global = null);

    await t.pumpWidget(const BootScreen());
    expect(find.text('中文'), findsOneWidget);

    final sw = Stopwatch()..start();
    await t.runAsync(() => embedInit(standalone: standalone));
    expect(sw.elapsed, lessThan(const Duration(seconds: 8)), reason: 'embedInit 은 서버를 기다리지 않는다');
    expect(embedded, !standalone);

    await t.pumpWidget(embedApp());
    await t.pump();
    expect(find.byType(BootScreen), findsOneWidget, reason: '준비하는 동안 시작 화면');

    while (find.byType(MainScreen).evaluate().isEmpty && sw.elapsed < const Duration(seconds: 20)) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 100));
    }
    // ignore: avoid_print
    print('홈까지 ${sw.elapsedMilliseconds}ms');
    expect(find.byType(MainScreen), findsOneWidget);
    expect(find.byType(BootScreen), findsNothing);

    final (words, turns) = (await t.runAsync(() async => ((await appDb.select(appDb.words).get()).length, (await appDb.select(appDb.turns).get()).length)))!;
    expect(words, greaterThan(1000));
    expect(turns, greaterThan(100));
    // 회화 읽기는 홈 화면이 시작했다 — 화면을 그려 가며 기다린다(runAsync 로 그 Future 를 기다리면 서로 막힌다)
    for (var i = 0; i < 5000 && !DialogueService.instance.isLoaded; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 1))); // 파일 하나마다 한 번쯤 돈다(300여 개)
      await t.pump();
    }
    expect(DialogueService.instance.byId('tv_01'), isNotNull);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 2)); // 남은 타이머 정리
  });
}
