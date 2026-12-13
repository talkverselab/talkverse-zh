import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show DisplayFeatureSubScreen;
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter/widgets.dart';
import 'package:url_launcher/url_launcher.dart';

/// 갤럭시(Android) / 아이폰(iOS) 분기 — 한 곳에서만 판단한다.
bool get isIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
bool get isAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// 화면 아래 시스템 영역(아이폰 홈 인디케이터, 갤럭시 제스처 바) 높이.
/// 하단 고정 버튼·목록 바닥 여백에 더해 가려지지 않게 한다.
double bottomInset(BuildContext context) => MediaQuery.paddingOf(context).bottom;

/// 앱이 뒤로 갈 때 부를 것(영상 등 화면이 가진 재생기) — 화면이 initState 에서 넣고 dispose 에서 뺀다(외부 리뷰 12-13).
final appPauseHooks = <VoidCallback>{};

/// 두 화면·접는 기기(듀오 등) — 앱 틀 한 곳(PlatformUi.clampTextScale)에서 가려지는 만큼 비킨다(외부 리뷰 12-13, ko dd2fca9·4525dd6 와 같음).
/// - 좌우 시스템 여백(듀오의 옆 상태 표시줄 등): 그만큼 안쪽으로, 그 자리는 흰색. 안쪽 SafeArea 가 두 번 더하지 않게 MediaQuery 에서 뺀다.
/// - 가운데를 가르는 경첩·접힘: 한쪽 화면에만 그린다. 가장자리에 붙은 가림: 그 깊이만큼 안쪽 여백.
Widget avoidDisplayFeatures(BuildContext context, Widget child) {
  final mq = MediaQuery.of(context);
  if (mq.padding.left > 0 || mq.padding.right > 0) {
    child = ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: Padding(
        padding: EdgeInsets.only(left: mq.padding.left, right: mq.padding.right),
        child: MediaQuery.removePadding(context: context, removeLeft: true, removeRight: true, child: child),
      ),
    );
  }
  final feats = mq.displayFeatures.where((f) => !f.bounds.isEmpty).toList();
  if (feats.isEmpty) return child;
  final size = mq.size;
  double l = 0, t = 0, r = 0, b = 0;
  var splits = false;
  for (final f in feats) {
    final x = f.bounds;
    final edge = x.left <= 0 || x.top <= 0 || x.right >= size.width || x.bottom >= size.height;
    final spansV = x.top <= 0 && x.bottom >= size.height;
    final spansH = x.left <= 0 && x.right >= size.width;
    if ((spansV && x.left > 0 && x.right < size.width) || (spansH && x.top > 0 && x.bottom < size.height)) {
      splits = true;
    } else if (edge) {
      if (x.left <= 0 && !spansH) l = l > x.right ? l : x.right;
      if (x.right >= size.width && !spansH) r = r > size.width - x.left ? r : size.width - x.left;
      if (x.top <= 0 && !spansV) t = t > x.bottom ? t : x.bottom;
      if (x.bottom >= size.height && !spansV) b = b > size.height - x.top ? b : size.height - x.top;
    }
  }
  final p = mq.padding;
  final extra = EdgeInsets.fromLTRB((l - p.left).clamp(0, double.infinity), (t - p.top).clamp(0, double.infinity),
      (r - p.right).clamp(0, double.infinity), (b - p.bottom).clamp(0, double.infinity));
  Widget out = extra == EdgeInsets.zero ? child : Padding(padding: extra, child: child);
  if (splits) out = DisplayFeatureSubScreen(child: out);
  return out;
}

/// 이 앱의 설정 화면 열기(마이크 권한을 거절한 뒤 다시 켜게) — iOS 는 app-settings:, 안드로이드는 MainActivity 채널.
Future<void> openAppSettings() async {
  try {
    if (isIOS) {
      await launchUrl(Uri.parse('app-settings:'));
    } else if (isAndroid) {
      await const MethodChannel('talkverse/settings').invokeMethod('openAppSettings');
    }
  } catch (_) {}
}

