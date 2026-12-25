import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';

/// 화면 언어 고르기 — 처음 켤 때 한 번, 그 뒤에는 프로필 설정에서(사용자 지시 2026-12-03).
/// [onDone] 이 있으면 고른 뒤 그것을 부르고(첫 실행), 없으면 고르는 즉시 앱 전체가 새 언어로 다시 뜬다.
class UiLangSelectScreen extends StatefulWidget {
  final VoidCallback? onDone;
  const UiLangSelectScreen({super.key, this.onDone});

  @override
  State<UiLangSelectScreen> createState() => _UiLangSelectScreenState();
}

class _UiLangSelectScreenState extends State<UiLangSelectScreen> {
  late AppLang _pick = AppLangPrefs.chosen ? AppLangPrefs.lang.value : AppLangPrefs.guess();
  bool _busy = false;

  Future<void> _confirm() async {
    setState(() => _busy = true);
    if (widget.onDone != null) {
      await AppLangPrefs.set(_pick); // 첫 실행: 고르면 앱 루트가 듣고 다음 화면으로 간다
      widget.onDone!();
    } else {
      Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
      await AppLangPrefs.set(_pick);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.xuanZhi,
      appBar: widget.onDone == null ? AppBar(title: Text(tr('화면 언어'))) : null,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            // 첫 줄은 기기 언어로 짐작한 말, 둘째 줄은 영어(짐작이 틀렸을 때를 위해)
            Text(tr('언어를 골라 주세요'), style: const TextStyle(color: AppColors.mo, fontSize: 22, fontWeight: FontWeight.w900)),
            if (!AppLangPrefs.isEn) ...[
              const SizedBox(height: 4),
              const Text('Choose your language', style: TextStyle(color: AppColors.muted, fontSize: 15)),
            ],
            const SizedBox(height: 12),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                children: [
                  for (final l in AppLang.values)
                    Card(
                      key: ValueKey('ui-lang-${l.code}'),
                      elevation: 0,
                      color: l == _pick ? AppColors.mo.withValues(alpha: 0.08) : AppColors.xuanZhi,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: l == _pick ? AppColors.mo : AppColors.line, width: l == _pick ? 2 : 1),
                      ),
                      child: ListTile(
                        title: Text(l.label, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.mo)),
                        trailing: l == _pick ? const Icon(Icons.check_circle_rounded, color: AppColors.mo) : null,
                        onTap: () => setState(() => _pick = l),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  key: const ValueKey('ui-lang-ok'),
                  onPressed: _busy ? null : _confirm,
                  style: FilledButton.styleFrom(backgroundColor: AppColors.mo),
                  child: Text(_busy ? '…' : 'OK · ${_pick.label}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
