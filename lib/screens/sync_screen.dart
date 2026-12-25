import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';
import '../services/learner_prefs.dart';
import '../widgets/chinese_decor.dart';

/// 이번 실행에서 내려받기 화면을 이미 지났는가 — 화면 언어를 고르면 앱이 새로 그려지는데, 그때 이 화면이 다시 뜨지 않게(2026-12-08).
bool syncScreenPassed = false;

/// 그림(장면 컷·단어 그림)·소리 내려받기 화면 — 먼저 개수·크기를 보이고 묻는다. 「지금 받기」를 누르기 전에는 받지 않는다.
/// 「나중에」·「그만 받기」 = 정말 멈춘다. 같은 그림 판은 켤 때 다시 묻지 않고, 프로필 → 설정에서 이어 받는다(사용자 12-25).
/// [next] 가 있으면 켤 때 화면(끝나면 next 로), 없으면 설정에서 연 화면(열 때 목록을 새로 확인).
class SyncScreen extends StatefulWidget {
  final Widget? next;
  const SyncScreen({super.key, this.next});

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

enum _Step { checking, offline, ask, loading, failed, done }

class _SyncScreenState extends State<SyncScreen> {
  final _sync = ContentSync.instance;
  bool _left = false;
  int _run = 0; // 몇 번째 받기인가 — 멈춘 앞 받기가 늦게 끝나며 새 받기의 화면을 바꾸지 않게
  late _Step _step = _fromSettings ? _Step.checking : _Step.ask;
  bool get _fromSettings => widget.next == null;
  bool get _nothingLeft => _sync.remaining.pics + _sync.remaining.sounds == 0;

  @override
  void initState() {
    super.initState();
    if (_fromSettings) _check();
  }

  @override
  void dispose() {
    _sync.cancel(); // 뒤로 가기로 나가도 뒤에서 몰래 받지 않는다
    super.dispose();
  }

  Future<void> _check() async {
    if (_step != _Step.checking) setState(() => _step = _Step.checking);
    final ok = await _sync.check(female: LearnerPrefs.isFemale);
    if (!mounted) return;
    setState(() => _step = !ok ? _Step.offline : _nothingLeft ? _Step.done : _Step.ask);
  }

  Future<void> _start() async {
    final run = ++_run;
    setState(() => _step = _Step.loading);
    await _sync.download();
    if (!mounted || _left || run != _run) return;
    if (_step != _Step.loading) return setState(() {}); // 멈춘 뒤 — 남은 개수를 다시 그린다
    if (_nothingLeft && !_fromSettings) return _go();
    setState(() => _step = _nothingLeft ? _Step.done : _Step.failed);
  }

  /// 「나중에」·「그만 받기」. 설정에서는 멈추고 남은 것을 보인다.
  void _later() {
    if (_fromSettings) {
      _sync.cancel();
      setState(() => _step = _Step.ask);
      return;
    }
    _sync.later();
    _go();
  }

  void _go() {
    if (_left) return;
    _left = true;
    syncScreenPassed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => widget.next!,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  Widget _note(String s, {double size = 13}) => Text(s, textAlign: TextAlign.center, style: AppFonts.uiText(size: size, color: AppColors.moLight));

  Widget _main(String label, VoidCallback onTap) => FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(backgroundColor: AppColors.zhuHong, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(48), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: AppFonts.uiText(size: 15, weight: FontWeight.w800, color: Colors.white)),
      );

  Widget _sub(String label, VoidCallback onTap) => OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.mo, side: const BorderSide(color: AppColors.line), minimumSize: const Size.fromHeight(44), shape: const StadiumBorder()),
        child: Text(label, textAlign: TextAlign.center, style: AppFonts.uiText(size: 14, weight: FontWeight.w600)),
      );

  List<Widget> _body() {
    final r = _sync.remaining;
    const gap = SizedBox(height: 10), wide = SizedBox(height: 22);
    return switch (_step) {
      _Step.checking => const [Center(child: CircularProgressIndicator(color: AppColors.copper))],
      _Step.offline => [
          _note(tr('목록을 불러오지 못했어요. 인터넷 연결을 확인해 주세요.')),
          wide,
          _main(tr('다시 시도'), _check),
        ],
      _Step.done => [_note(tr('그림과 소리를 모두 받았어요.'))],
      _Step.ask => [
          _note(tr('미리 받아 두면 그림과 소리가 기다림 없이 바로 나와요.')),
          const SizedBox(height: 16),
          Text(trf('그림 {0}장 · 소리 {1}개 · 약 {2}MB', [r.pics, r.sounds, r.mb]), textAlign: TextAlign.center, style: AppFonts.titleText(size: 15)),
          const SizedBox(height: 6),
          _note(tr('와이파이에서 받기를 권해요.'), size: 12),
          if (!_fromSettings) ...[
            gap,
            _note(tr('「나중에」를 고르면 받지 않고 앱을 엽니다. 프로필의 설정에서 언제든 받을 수 있어요.'), size: 12),
          ],
          wide,
          _main(tr('지금 받기'), _start),
          if (!_fromSettings) ...[gap, _sub(tr('나중에'), _later)],
        ],
      _Step.loading => [
          ValueListenableBuilder<SyncProgress>(
            valueListenable: _sync.progress,
            builder: (_, p, _) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppColors.xuanZhiDeep, color: AppColors.copper),
              ),
              gap,
              Text('${p.done} / ${p.total}', textAlign: TextAlign.center, style: AppFonts.captionText(size: 12)),
            ]),
          ),
          wide,
          _sub(_fromSettings ? tr('그만 받기') : tr('그만 받고 앱 열기'), _later),
        ],
      _Step.failed => [
          _note(trf('{0}개를 받지 못했어요.', [r.pics + r.sounds])),
          wide,
          _main(tr('다시 받기'), _start),
          if (!_fromSettings) ...[gap, _sub(tr('앱 열기'), _later)],
        ],
    };
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.xuanZhi,
        appBar: _fromSettings ? AppBar() : null,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  if (!_fromSettings) ...[
                    Center(child: GradText(tr('중국어유니버스'), style: AppFonts.titleText(size: 26))),
                    const SizedBox(height: 28),
                  ],
                  Text(_step == _Step.loading ? tr('그림과 소리를 받는 중') : tr('그림과 소리 내려받기'), textAlign: TextAlign.center, style: AppFonts.titleText(size: 18)),
                  const SizedBox(height: 10),
                  ..._body(),
                ]),
              ),
            ),
          ),
        ),
      );
}
