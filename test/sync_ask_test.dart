import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:chinese_universe/core/l10n.dart';
import 'package:chinese_universe/screens/profile_screen.dart';
import 'package:chinese_universe/screens/sync_screen.dart';
import 'package:chinese_universe/services/content_sync.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 그림·소리는 묻고 나서만 받고, 「나중에」·그만 받기는 정말 멈추고, 같은 그림 판은 다시 묻지 않는다(12-25).
void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final sync = ContentSync.instance;
  late Directory dir;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AppLangPrefs.debugSet(AppLang.ko, const {});
    dir = Directory.systemTemp.createTempSync('zh_sync_test');
    binding.defaultBinaryMessenger.setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/path_provider'), (_) async => dir.path);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  testWidgets('누르기 전에는 받지 않고, 「나중에」는 받지 않은 채 앱을 연다', (t) async {
    sync.setForTest(dir: dir, base: 'http://127.0.0.1:1', wanted: {'scene/a.webp': '1', 'zh/512/b.webp': '1', 'audio/c.mp4': '1'}, version: 'v9');
    await t.pumpWidget(const MaterialApp(home: SyncScreen(next: Text('홈'))));
    await t.pump(const Duration(seconds: 5));
    expect(sync.progress.value.running, isFalse);
    expect(find.text('그림 2장 · 소리 1개 · 약 1MB'), findsOneWidget);
    expect(find.text('지금 받기'), findsOneWidget);
    await t.tap(find.text('나중에'));
    await t.pumpAndSettle();
    expect(find.text('홈'), findsOneWidget);
    expect(sync.progress.value.running, isFalse);
    expect((await SharedPreferences.getInstance()).getString('zh_art_later_v1'), 'v9');
  });

  testWidgets('설정에서 열면 받지 않고 목록부터 확인하고, 못 불러오면 알린다', (t) async {
    sync.setForTest(dir: dir, base: 'http://127.0.0.1:1', wanted: {'scene/a.webp': '1'});
    await t.pumpWidget(const MaterialApp(home: SyncScreen()));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('다시 시도'), findsOneWidget); // 시험 환경의 서버는 늘 실패
    expect(sync.progress.value.running, isFalse);
  });

  testWidgets('프로필 설정에 내려받기 줄 — 남은 개수·크기가 보이고 누르면 내려받기 화면', (t) async {
    sync.setForTest(dir: dir, base: 'http://127.0.0.1:1', wanted: {'scene/a.webp': '1', 'audio/c.mp4': '1'});
    await t.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await t.pump();
    final row = find.text('그림과 소리 내려받기');
    await t.scrollUntilVisible(row, 300, scrollable: find.byType(Scrollable).first);
    expect(find.text('그림 1장 · 소리 1개 · 약 1MB'), findsOneWidget);
    await t.ensureVisible(row);
    await t.pump();
    await t.tap(row);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(SyncScreen), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
  });

  testWidgets('작은 화면(320×568)에서 모든 화면 언어가 넘치지 않고 두 단추를 누를 수 있다', (t) async {
    t.view
      ..physicalSize = const Size(320, 568)
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    sync.setForTest(dir: dir, base: 'http://127.0.0.1:1', wanted: {for (var i = 0; i < 4000; i++) 'zh/512/$i.webp': '1'});
    for (final l in AppLang.values) {
      final f = File('assets/data/i18n/${l.code}.json');
      AppLangPrefs.debugSet(l, f.existsSync() ? AppLangPrefs.parseBundle(f.readAsStringSync()) : const {});
      await t.pumpWidget(MaterialApp(key: ValueKey(l), home: const SyncScreen(next: SizedBox())));
      await t.pump();
      expect(t.takeException(), isNull, reason: l.code);
      await t.ensureVisible(find.byType(OutlinedButton));
      await t.pump();
      expect(find.byType(OutlinedButton).hitTestable(), findsOneWidget, reason: l.code);
    }
    AppLangPrefs.debugSet(AppLang.ko, const {});
  });

  test('「나중에」 뒤에는 다시 켜도 묻지 않고(성별을 바꿔도), 그림 판이 바뀌면 다시 묻는다', () async {
    final srv = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    var pic = '1';
    srv.listen((q) async {
      final p = q.uri.path;
      final items = p.contains('/scene/')
          ? [{'episode': 'e', 'cut': 1, 'key_584': 'scene/a.webp?v=1'}]
          : p.contains('/audio/')
              ? [for (final v in ['m', 'f']) {'episode': 'e', 'turn': 1, 'voice': v, 'key': 'audio/$v.mp4?v=1'}]
              : [{'key_512': 'zh/512/b.webp?v=$pic'}];
      q.response.write(jsonEncode({'items': items}));
      await q.response.close();
    });
    await HttpOverrides.runWithHttpOverrides(() async {
      expect(await sync.init(), isTrue, reason: '처음에는 묻는다');
      expect(sync.remaining, (pics: 2, sounds: 1, mb: 1));
      expect(await sync.init(), isTrue, reason: '아직 아무것도 안 골랐으면 또 묻는다');
      await sync.later();
      expect(await sync.init(), isFalse, reason: '나중에 뒤');
      expect(sync.remaining.pics, 2, reason: '설정에서는 남은 것이 보인다');
      expect(await sync.init(female: true), isFalse, reason: '성별을 바꿔도');
      pic = '2';
      expect(await sync.init(), isTrue, reason: '그림 판이 바뀌면');
    }, _Local(srv.port));
    await srv.close(force: true);
  });

  test('받는 중에 멈추면 곧바로 멈추고, 바로 다시 누르면 남은 것만 이어 받는다', () async {
    await HttpOverrides.runWithHttpOverrides(() async {
      final gate = Completer<void>();
      final hits = <String>[];
      final srv = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      srv.listen((q) async {
        hits.add(q.uri.path);
        if (hits.length > 6 && !gate.isCompleted) await gate.future; // 처음 여섯 개 뒤로는 답을 미룬다
        try {
          q.response.write('x');
          await q.response.close();
        } catch (_) {}
      });
      sync.setForTest(dir: dir, base: 'http://127.0.0.1:${srv.port}', wanted: {for (var i = 0; i < 40; i++) 'zh/512/$i.webp': '1'});
      final run = sync.download();
      while (hits.length < 12) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      // 멈춤 → 다시 받기 → 또 멈춤: 새로 시작하지 않는다
      sync.cancel();
      final again = sync.download();
      sync.cancel();
      await Future.wait([run, again]).timeout(const Duration(seconds: 5));
      expect(hits.length, 12);
      expect(sync.progress.value.running, isFalse);
      expect(sync.remaining.pics, 34);
      gate.complete();
      // 받는 중 멈춤 직후 다시 받기: 끝까지 받는다
      final r = sync.download();
      sync.cancel();
      await sync.download().timeout(const Duration(seconds: 10));
      await r;
      expect(sync.remaining.pics, 0);
      expect(sync.progress.value.phase, 'done');
      await srv.close(force: true);
    }, _RealHttp());
  });
}

class _RealHttp extends HttpOverrides {}

/// 목록 주소(https)를 시험 서버로 돌린다.
class _Local extends HttpOverrides {
  final int port;
  _Local(this.port);
  @override
  HttpClient createHttpClient(SecurityContext? context) => _LocalClient(super.createHttpClient(context), port);
}

class _LocalClient implements HttpClient {
  final HttpClient c;
  final int port;
  _LocalClient(this.c, this.port);
  @override
  Duration? connectionTimeout;
  @override
  Future<HttpClientRequest> getUrl(Uri url) => c.getUrl(Uri.parse('http://127.0.0.1:$port${url.path}'));
  @override
  void close({bool force = false}) => c.close(force: force);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
