import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 켤 때 준비(낱말 저장·서버 원고·그림 목록)를 하는 동안 바로 보이는 첫 화면(2026-12-25).
/// 화면 언어를 아직 모를 때도 쓰므로 글자는 언어 이름(중국어)만. MaterialApp 밖(main 의 첫 runApp)에서도 그려진다.
class BootScreen extends StatelessWidget {
  const BootScreen({super.key});

  @override
  Widget build(BuildContext context) => const Directionality(
        textDirection: TextDirection.ltr,
        child: ColoredBox(
          color: AppColors.xuanZhi,
          child: Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('中文', locale: Locale('zh', 'CN'), style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.mo, decoration: TextDecoration.none)),
              SizedBox(height: 24),
              SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.muted)),
            ]),
          ),
        ),
      );
}
