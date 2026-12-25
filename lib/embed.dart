import 'screens/ui_lang_select_screen.dart';
import 'dart:async';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'core/embed_env.dart';
import 'core/l10n.dart';
import 'core/platform_ui.dart';
import 'core/theme.dart';
import 'data/account.dart';
import 'data/db/app_database.dart';
import 'data/db/seed_loader.dart';
import 'data/entitlement.dart';
import 'data/purchase.dart';
import 'review/review_service.dart';
import 'review/review_ui.dart' show ReviewText;
import 'screens/boot_screen.dart';
import 'screens/l0_course_screen.dart';
import 'screens/main_screen.dart';
import 'screens/sense_course_screen.dart';
import 'screens/sync_screen.dart';
import 'services/achievement_service.dart';
import 'services/content_sync.dart';
import 'services/hanzi_info_service.dart';
import 'services/ko_reading.dart';
import 'services/learner_prefs.dart';
import 'services/script_sync.dart';
import 'services/shared_hanja_service.dart';
import 'usage_log.dart';
import 'widgets/episode_grammar_intro.dart';
import 'widgets/l0_map.dart';
import 'core/platform.dart' show appPauseHooks;
import 'services/audio_service.dart';
import 'services/dialogue_audio.dart';
import 'services/speech_service.dart';
import 'services/tone_analyzer.dart';
import 'services/tts_service.dart';

export 'core/embed_env.dart' show embedded;
export 'data/purchase.dart' show Purchase;

/// 통합 앱(Talkverse) 연결점 — 2026-11-09, ~/talkverse/talkverse-app/EMBED_GUIDE.md.
/// 단독 앱 `main()`: `await embedInit(standalone: true)` → `runApp(embedApp())`.
/// 통합 앱: `await embedInit()` → 이 언어 화면을 열 때 `embedApp(onSwitchLanguage: …)`.
/// 통합 앱 결제: 공용 결제가 lang_zh_*·all_* 상품을 `Purchase.onPurchaseUpdates(list)` 로 넘기고 completePurchase 는 통합 앱이 한다.

late final AppDatabase appDb;
bool _inited = false;

/// 켤 때 뒤에서 하는 일의 결과 — null 이면 아직 하는 중(시작 화면), 끝나면 내려받기 화면을 띄울지(2026-12-25).
final ValueNotifier<bool?> _startup = ValueNotifier(null);

/// 「다른 언어 배우기」 — 통합 앱이 넘긴 콜백(없으면 메뉴를 안 보인다).
VoidCallback? switchLanguage;

/// 초기화 전부(화면 방향·runApp 제외). 여러 번 불러도 한 번만 한다.
Future<void> embedInit({bool standalone = false}) async {
  if (_inited) return;
  _inited = true;
  embedded = !standalone;
  WidgetsFlutterBinding.ensureInitialized();
  appDb = AppDatabase();
  // 준비 작업 하나가 실패해도 시작 화면에 멈추지 않고 기본값으로 연다(외부 리뷰 12-13)
  Future<void> step(Future<void> Function() f) async {
    try {
      await f().timeout(const Duration(seconds: 20));
    } catch (e) {
      debugPrint('embedInit step failed: $e');
    }
  }
  await step(KoReadingPrefs.load);
  await step(AppLangPrefs.load);
  await step(ReviewService.instance.load); // 라이트너 복습 기록
  await step(LearnerPrefs.load); // 학습자 이름·성별 → 회화 「나」
  await step(AchievementService.instance.load);
  await step(Entitlement.load);
  Account.load(); // Talkverse ID(선택) — 저장된 로그인 표시 + 뒤에서 토큰 갱신(기다리지 않음)
  // 화면 열람 기록(환불 규정 열람률, uk 규격 11-28) — 학습 화면을 열 때 UsagePages.view, 앱이 뒤로 가면 보낸다. 실패해도 앱에 영향 없음.
  int? build;
  try {
    build = int.tryParse((await PackageInfo.fromPlatform()).buildNumber);
  } catch (_) {}
  UsageLog.init(lang: Entitlement.lang, token: Account.accessToken, appBuild: build);
  // 앱이 뒤로 가면 기록을 보내고, 재생 중인 소리·영상·마이크를 멈춘다(외부 리뷰 12-13)
  AppLifecycleListener(onPause: () {
    unawaited(UsageLog.flush());
    for (final f in <Future<void> Function()>[TtsService.instance.stop, AudioService.instance.stop, DialogueAudio.instance.stop, SpeechService.instance.cancel, ToneAnalyzer.instance.cancel]) {
      unawaited(f().catchError((_) {}));
    }
    for (final h in [...appPauseHooks]) {
      try {
        h();
      } catch (_) {}
    }
  });
  Purchase.ownStream = standalone;
  // 가격·상품 ID = Talkverse 공통(2026-11-09 사용자 최종 확정, ~/talkverse/PRICING.md — 앱 정가/할인가 30%). 스토어 등록은 사용자(docs/STORE_PRODUCTS.md).
  unawaited(Purchase.configure(Entitlement.lang, const [
    Plan('lang_zh_1m', 1, 3900, listKrw: 5500),
    Plan('lang_zh_3m', 3, 9000, listKrw: 12900),
    Plan('lang_zh_1y', 12, 19900, listKrw: 28500),
    Plan('lang_zh_exam_1m', 1, 5900, listKrw: 8400, exam: true),
    Plan('lang_zh_exam_3m', 3, 13500, listKrw: 19300, exam: true),
    Plan('lang_zh_exam_1y', 12, 29900, listKrw: 42700, exam: true),
    Plan('lang_zh_life', 0, 65000, listKrw: 92900),
    Plan('all_1y', 12, 79000, listKrw: 112900, bundle: true),
    Plan('all_life', 0, 329000, listKrw: 469000, bundle: true),
  ]));
  // 시간이 걸리는 일은 기다리지 않는다 — 시작 화면을 먼저 그리고 뒤에서 한다(2026-12-25)
  unawaited(_startupWork(step).then((sync) => _startup.value = sync));
}

/// 낱말 저장·서버 원고·그림 목록을 함께 한다. 하나가 실패하거나 늦어도 앱은 열린다. 돌려주는 값 = 내려받기 화면을 띄울지.
Future<bool> _startupWork(Future<void> Function(Future<void> Function()) step) async {
  // 회화 원고는 켤 때마다 무조건 서버 판을 확인해 받는다 — 그림·음성 내려받기(선택·「나중에」)와 따로(사용자 지시 2026-11-17·18, 일본어앱과 같음).
  // 느린 망에서는 startupWait 까지만 기다리고 앱을 연다(받기는 뒤에서 이어지고, 끝나면 회화 목록을 다시 읽는다).
  Future<void> script() async {
    try {
      await ScriptSync.instance.refresh().then((changed) => changed ? _rereadScripts() : null).timeout(ScriptSync.startupWait);
    } catch (_) {}
  }

  // 그림(장면 컷·단어 그림)·회화 음성 기기 내려받기: 버전이 다르면 로딩 화면에서 받고 시작(2026-11-04). 태블릿(짧은 변 600 이상)은 큰 컷.
  // 그림 목록이 startupWait 안에 안 오면 내려받기 화면 없이 연다 — 그림은 그때그때 네트워크로 보이고, 내려받기는 다음에 켤 때 묻는다.
  Future<bool> art() async {
    try {
      return await ContentSync.instance.init(large: _isLargeScreen(), female: LearnerPrefs.isFemale).timeout(ContentSync.startupWait);
    } catch (_) {
      return false;
    }
  }

  final (_, _, sync) = await (step(() => SeedLoader(appDb).seedIfNeeded()), script(), art()).wait;
  // 한자 공용 DB(발음부·외우는 방법·GIF·쓰기 범위) — 화면을 막지 않고 뒤에서 받는다.
  unawaited(
    SharedHanjaService.instance.syncIfStale().then((changed) {
      if (changed) HanziInfoService.instance.refreshShared();
    }),
  );
  return sync;
}

/// 서버 원고를 새로 받았으면(늦게 끝나도) 이미 읽어 둔 것을 버려 다음에 열 때 새것을 읽게 한다. 회화 목록은 DialogueService 가 따로 다시 읽는다.
Future<void> _rereadScripts() {
  L0Bundle.clear();
  L0Data.clear();
  L0Place.clear();
  SenseCourse.clear();
  EpisodeGrammarIntro.clear();
  return AppLangPrefs.reload();
}

bool _isLargeScreen() {
  try {
    final v = WidgetsBinding.instance.platformDispatcher.views.first;
    return v.physicalSize.shortestSide / v.devicePixelRatio >= 600;
  } catch (_) {
    return false;
  }
}

/// runApp 에 넘기는 위젯(통합 앱은 이 언어 화면으로). [onSwitchLanguage] 가 있으면 프로필 설정 맨 위에 「다른 언어 배우기」.
Widget embedApp({VoidCallback? onSwitchLanguage}) {
  switchLanguage = onSwitchLanguage;
  return ChineseUniverseApp(startup: _startup);
}

class ChineseUniverseApp extends StatelessWidget {
  /// 켤 때 할 일의 결과(null = 하는 중 → 시작 화면). 안 넘기면 바로 홈.
  final ValueListenable<bool?>? startup;
  const ChineseUniverseApp({super.key, this.startup});

  @override
  Widget build(BuildContext context) {
    // 표시 언어가 바뀌면 key 가 바뀌어 앱 전체가 새로 그려진다 (홈으로 돌아감).
    return ValueListenableBuilder<AppLang>(
      valueListenable: AppLangPrefs.lang,
      builder: (context, lang, _) {
        ReviewText.en = lang != AppLang.ko; // 공용 복습 화면 문구: 한국어 외에는 영어
        AppFonts.jaUi = lang == AppLang.ja; // 일본어 화면은 일본어 한자 모양으로(theme.dart)
        return RedrawOn(
          signal: AppLangPrefs.contentRev, // 뜻풀이가 늦게 와도 보던 화면(태블릿 오른쪽 칸 포함)은 그대로
          child: MaterialApp(
          key: ValueKey(lang),
          title: tr('중국어유니버스'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.light,
          // 갤럭시·아이폰 글자 배율을 같은 범위로 (PlatformUi 참고)
          builder: PlatformUi.clampTextScale,
          // 처음 켤 때: 내용 내려받기 → 화면 언어 고르기 → 홈(전 언어 공통 순서, 12-08). 언어를 고르면 앱이 그 언어로 다시 뜨는데
          // 내려받기 화면은 이미 지났으므로 바로 홈으로 간다.
          home: startup == null
              ? const _LangGate()
              : ValueListenableBuilder<bool?>(
                  valueListenable: startup!,
                  builder: (_, sync, _) => sync == null
                      ? const BootScreen()
                      : sync && !syncScreenPassed
                          ? const SyncScreen(next: _LangGate())
                          : const _LangGate(),
                ),
          ),
        );
      },
    );
  }
}

/// [signal] 이 오르면 떠 있는 화면을 모두 다시 그린다. 상태·열린 화면은 그대로 둔다.
/// (앱이나 홈의 key 를 바꾸면 내려받기·회화 중에 처음으로 돌아간다 — 태블릿은 회화가 홈 안의 칸에 열린다. 2026-12-25)
class RedrawOn extends StatefulWidget {
  final Listenable signal;
  final Widget child;
  const RedrawOn({super.key, required this.signal, required this.child});
  @override
  State<RedrawOn> createState() => _RedrawOnState();
}

class _RedrawOnState extends State<RedrawOn> {
  @override
  void initState() {
    super.initState();
    widget.signal.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.signal.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() {
    if (!mounted) return;
    void mark(Element e) {
      e.markNeedsBuild();
      e.visitChildren(mark);
    }

    (context as Element).visitChildren(mark);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// 화면 언어를 아직 안 골랐으면 고르는 화면, 골랐으면 홈.
class _LangGate extends StatelessWidget {
  const _LangGate();

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
        valueListenable: AppLangPrefs.chosenN,
        builder: (context, chosen, _) => !chosen
            ? UiLangSelectScreen(onDone: () {})
            : const MainScreen(),
      );
}
