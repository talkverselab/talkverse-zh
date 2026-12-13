import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';
import '../widgets/chinese_decor.dart';

/// 시작 로딩 화면 — 그림(장면 컷·단어 그림)을 기기에 내려받는 동안 진행률을 보이고, 끝나면 홈으로.
/// 받기 전에 용량을 보이고 「지금 받기 / 나중에」를 묻는다. 「나중에」는 정말 멈추고(다음에 켤 때 다시 묻는다),
/// 받는 중에도 「멈추고 앱 열기」로 그만둘 수 있다(외부 리뷰 12-13 — 전에는 묻지 않고 받고, 「나중에」도 뒤에서 계속 받았다).
/// 이번 실행에서 내려받기 화면을 이미 지났는가 — 화면 언어를 고르면 앱이 새로 그려지는데, 그때 이 화면이 다시 뜨지 않게(2026-12-08).
bool syncScreenPassed = false;

class SyncScreen extends StatefulWidget {
  final Widget next;
  const SyncScreen({super.key, required this.next});

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  bool _left = false;
  bool _started = false;

  void _start() {
    setState(() => _started = true);
    ContentSync.instance.download().then((_) {
      if (mounted && !_left) _go();
    });
  }

  void _later() {
    ContentSync.instance.cancel(); // 뒤에서 계속 받지 않는다
    _go();
  }

  void _go() {
    _left = true;
    syncScreenPassed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => widget.next,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final (n, mb) = ContentSync.instance.estimate;
    return Scaffold(
      backgroundColor: AppColors.xuanZhi,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ValueListenableBuilder<SyncProgress>(
                valueListenable: ContentSync.instance.progress,
                builder: (context, p, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Center(child: GradText(tr('중국어유니버스'), style: AppFonts.titleText(size: 26))),
                  const SizedBox(height: 28),
                  Text(tr('그림 준비 중'), textAlign: TextAlign.center, style: AppFonts.titleText(size: 18)),
                  const SizedBox(height: 8),
                  Text(tr('처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.'), textAlign: TextAlign.center, style: AppFonts.uiText(size: 13, color: AppColors.moLight)),
                  if (!_started) ...[
                    const SizedBox(height: 18),
                    Text(trf('그림 {0}장 · 약 {1}MB', [n, mb]), textAlign: TextAlign.center, style: AppFonts.titleText(size: 15)),
                    const SizedBox(height: 6),
                    Text(tr('Wi-Fi 가 아니면 데이터 요금이 들 수 있어요.'), textAlign: TextAlign.center, style: AppFonts.captionText(size: 12)),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: _start,
                      style: FilledButton.styleFrom(backgroundColor: AppColors.zhuHong, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(48), shape: const StadiumBorder()),
                      child: Text(tr('지금 받기'), style: AppFonts.uiText(size: 15, weight: FontWeight.w800, color: Colors.white)),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton(
                      onPressed: _later,
                      style: OutlinedButton.styleFrom(foregroundColor: AppColors.mo, side: const BorderSide(color: AppColors.line), shape: const StadiumBorder()),
                      child: Text(tr('나중에'), style: AppFonts.uiText(size: 14, weight: FontWeight.w600)),
                    ),
                  ] else ...[
                  const SizedBox(height: 22),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppColors.xuanZhiDeep, color: AppColors.copper),
                  ),
                  const SizedBox(height: 10),
                  Text('${p.done} / ${p.total}   ·   ${trf('그림 {0}장 · 약 {1}MB', [n, mb])}', textAlign: TextAlign.center, style: AppFonts.captionText(size: 12)),
                  const SizedBox(height: 28),
                  OutlinedButton(
                    onPressed: _later,
                    style: OutlinedButton.styleFrom(foregroundColor: AppColors.mo, side: const BorderSide(color: AppColors.line), shape: const StadiumBorder()),
                    child: Text(tr('멈추고 앱 열기'), style: AppFonts.uiText(size: 14, weight: FontWeight.w600)),
                  ),
                  ],
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
