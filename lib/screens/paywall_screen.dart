import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/account.dart';
import '../data/purchase.dart';
import '../widgets/legal_links.dart';
import 'custom_script_screen.dart' show kCustomScriptLive;
import 'login_screen.dart';

/// 유료 잠금 시트 — 상품 고르기 + 인앱 결제(출시 점검 2026-11-09, 일본어앱 6ed3774 이식 + 최종 가격표: 정가 취소선·할인가).
/// 스토어 규정: 가격·기간·자동 갱신·해지 방법을 구매 버튼 가까이, 평생은 「서비스 운영 기간 동안」, 구매 복원, 미리 선택된 상품 없음,
/// 약관·개인정보처리방침 링크. 앱 안에서 사이트 가격을 안내·유도하지 않는다.
class PaywallScreen extends StatefulWidget {
  /// 시험 칸(HSK 4·5급)에서 열었나 — 「프로+HSK」 줄을 맨 위에 보인다.
  final bool exam;
  const PaywallScreen({super.key, this.exam = false});

  static Future<void> show(BuildContext context, {bool exam = false}) {
    Purchase.status.value = null;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.xuanZhi,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => PaywallScreen(exam: exam),
    );
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String? _sel; // 미리 고르지 않는다
  bool _loadFailed = false; // 상품(가격)을 못 받음 — 끝없이 돌지 않고 「잠시 뒤 다시 시도」(PAYWALL_SPEC §3)
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    if (Purchase.products.value.isEmpty) _retry();
  }

  Future<void> _retry() async {
    setState(() {
      _retrying = true;
      _loadFailed = false;
    });
    final ok = Purchase.products.value.isNotEmpty || await Purchase.reloadProducts();
    if (!mounted) return;
    setState(() {
      _retrying = false;
      _loadFailed = !ok;
    });
  }

  String _title(Plan p) => p.exam
      ? switch (p.months) {
          1 => tr('프로+HSK 1개월'),
          3 => tr('프로+HSK 3개월'),
          _ => tr('프로+HSK 1년'),
        }
      : switch ((p.bundle, p.months)) {
        (false, 1) => tr('1개월'),
        (false, 3) => tr('3개월'),
        (false, 12) => tr('1년'),
        (false, _) => tr('평생 이용권(서비스 운영 기간 동안) — HSK 4·5급 포함'),
        (true, 12) => tr('종합 패키지 1년 — 모든 언어'),
        (true, _) => tr('종합 패키지 평생 — 모든 언어(서비스 운영 기간 동안)'),
      };

  String _terms(Plan p) => p.lifetime
      ? tr('한 번 결제 · 자동 갱신 없음')
      : trf('{0}마다 자동 갱신 · 언제든 해지', [p.months == 12 ? tr('1년') : p.months == 1 ? tr('1개월') : trf('{0}개월', [p.months])]);

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: Purchase.status,
      builder: (c, st, _) {
        if (st == 'done' || st == 'restored') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (st == 'restored') {
              ScaffoldMessenger.maybeOf(c)?.showSnackBar(SnackBar(content: Text(tr('구매를 복원했어요.')))); // 복원 성공도 한 줄 알림(외부 리뷰 12-13)
            }
            if (Navigator.canPop(c)) Navigator.pop(c);
          });
        }
        final noProducts = Purchase.products.value.isEmpty; // 상품을 못 받았으면 상품 목록·구매 단추를 숨긴다
        final busy = st == 'pending';
        return ValueListenableBuilder(
          valueListenable: Purchase.products,
          builder: (c, _, _) {
            final sel = _sel == null ? null : Purchase.plan(_sel!);
            final selPrice = sel == null ? null : Purchase.price(sel.id);
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottomInset(context)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr('유료 기능입니다'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.zhuHong)),
                        Text(tr('이용권 선택'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppColors.mo)),
                      ]),
                    ),
                    // 닫기(X) — 끌어내리지 않아도 닫히게(외부 리뷰 12-13)
                    IconButton(tooltip: tr('닫기'), icon: const Icon(Icons.close), onPressed: () => Navigator.maybePop(context)),
                  ]),
                  const SizedBox(height: 10),
                  // 혜택 = PAYWALL_SPEC §2 유료 목록 그대로
                  _row(Icons.check_circle, tr('토크버스 커리큘럼 2단계 이상 · HSK 준비')),
                  _row(Icons.check_circle, tr('회화 2단계 이상(L2~) 전 편')),
                  _row(Icons.check_circle, tr('문법 L3부터 · 언어감각 S6부터')),
                  if (kCustomScriptLive) _row(Icons.check_circle, tr('맞춤 회화 만들기')),
                  // 시험 내용(2026-11-28 확정) — 프로만으로는 안 열린다
                  _row(Icons.workspace_premium, tr('HSK 4·5급(단어장·HSK 준비)은 프로+HSK · 평생 · 종합 패키지에 포함')),
                  _row(Icons.check_circle_outline, tr('자주 쓰는 문장(L0) 전부, 회화 L1 절반·L2~L4 다섯 편씩, 글자·발음·단어 기본, 문법 L1~L2, 언어감각 S1~S5는 무료'), muted: true),
                  if (_loadFailed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(tr('스토어에서 상품을 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.'), textAlign: TextAlign.center, style: const TextStyle(color: AppColors.mo, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        Row(children: [
                          Expanded(child: OutlinedButton(onPressed: _retry, child: Text(tr('다시 시도')))),
                          const SizedBox(width: 8),
                          Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), child: Text(tr('닫기')))),
                        ]),
                      ]),
                    ),
                  const SizedBox(height: 10),
                  // 시험 칸에서 열면 프로+HSK 가 먼저
                  if (!noProducts)
                  for (final g in widget.exam ? const ['exam', 'pro', 'life'] : const ['pro', 'exam', 'life']) ...[
                    Text(
                      switch (g) {
                        'pro' => tr('중국어 프로 — HSK 3급까지'),
                        'exam' => tr('프로+HSK — HSK 4·5급까지 전부'),
                        _ => tr('중국어 평생'),
                      },
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.moLight),
                    ),
                    const SizedBox(height: 6),
                    for (final p in Purchase.plans.where((x) => !x.bundle && (g == 'exam' ? x.exam : g == 'life' ? x.lifetime : !x.exam && !x.lifetime))) _planTile(p, busy),
                    const SizedBox(height: 4),
                  ],
                  if (!noProducts) ...[
                  const SizedBox(height: 8),
                  Text(tr('종합 패키지 — Talkverse 모든 언어 앱'), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.moLight)),
                  const SizedBox(height: 6),
                  for (final p in Purchase.plans.where((x) => x.bundle)) _planTile(p, busy),
                  ],
                  const SizedBox(height: 10),
                  if (st == 'error') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('결제를 마치지 못했습니다. 다시 시도해 주세요.'), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700))),
                  if (st == 'expired') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('기간이 끝난 구독입니다. 이용권을 다시 골라 주세요.'), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700))),
                  if (st == 'nothing') Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(tr('복원할 구매가 없습니다.'), style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700))),
                  // 구매 버튼 바로 위: 고른 상품의 가격·기간·갱신·해지
                  if (sel != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        sel.lifetime
                            ? trf('{0} · {1} · 한 번 결제, 자동 갱신 없음', [_title(sel), selPrice ?? '—'])
                            : trf('{0} · {1} · 기간이 끝나면 같은 가격으로 자동 갱신됩니다. 갱신 24시간 전까지 해지하면 다음 결제가 되지 않습니다.', [_title(sel), selPrice ?? '—']),
                        style: const TextStyle(fontSize: 12, color: AppColors.mo, height: 1.45, fontWeight: FontWeight.w600),
                      ),
                    ),
                  if (!noProducts)
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.zhuHong, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(54), textStyle: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900), shape: const StadiumBorder()),
                    onPressed: busy || sel == null || selPrice == null ? null : () => Purchase.buy(sel.id),
                    child: busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : Text(sel == null
                            ? tr('이용권을 골라 주세요')
                            : selPrice == null
                                ? (_retrying ? tr('스토어에 연결하는 중…') : tr('잠시 뒤 다시 시도해 주세요'))
                                : '${tr('구매')} · $selPrice'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isIOS
                        ? tr('구독 해지: 설정 → 내 이름(Apple ID) → 구독 → Talkverse → 구독 취소')
                        : tr('구독 해지: Google Play → 프로필 → 결제 및 정기 결제 → 정기 결제 → Talkverse → 해지'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11.5, color: AppColors.moLight, height: 1.4),
                  ),
                  const SizedBox(height: 6),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(shape: const StadiumBorder(), side: const BorderSide(color: AppColors.line)),
                    onPressed: busy ? null : () => Purchase.restore(),
                    child: Text(tr('이전 구매 복원'), style: const TextStyle(color: AppColors.mo, fontWeight: FontWeight.w700)),
                  ),
                  const SizedBox(height: 6),
                  ValueListenableBuilder(
                    valueListenable: Account.user,
                    builder: (c, u, _) => u == null
                        ? TextButton(
                            onPressed: () => LoginScreen.open(context),
                            child: Text(tr('로그인하면 다른 기기에서도 이용권이 열립니다 (선택)'), style: const TextStyle(fontSize: 12.5, color: AppColors.zhuHongDeep)),
                          )
                        : Text(tr('로그인됨 — 구매는 Talkverse 계정에 기록되어 다른 기기에서도 열립니다.'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                  ),
                  Text(
                    isIOS ? tr('결제는 App Store 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다. 숨은 요금은 없습니다.') : tr('결제는 Google Play 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다. 숨은 요금은 없습니다.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: AppColors.muted, height: 1.4),
                  ),
                  const RefundNote(),
                  Text(tr('HSK는 해당 시험 주관 기관의 상표이며, 이 앱은 그 기관과 관계가 없습니다.'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 10.5, color: AppColors.muted, height: 1.4)),
                  const LegalLinks(),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  Widget _planTile(Plan p, bool busy) {
    final on = _sel == p.id;
    final price = Purchase.price(p.id) ?? '—'; // 가격은 스토어 값만(코드에 원화·할인 표시 안 함)
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        selected: on,
        button: true,
        label: '${_title(p)} $price ${_terms(p)}',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: busy ? null : () => setState(() => _sel = p.id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: on ? AppColors.zhuHong.withValues(alpha: 0.08) : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? AppColors.zhuHong : AppColors.line, width: on ? 2 : 1),
            ),
            child: Row(children: [
              Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, size: 20, color: on ? AppColors.zhuHong : AppColors.muted),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_title(p), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppColors.mo)),
                  Text(_terms(p), style: const TextStyle(fontSize: 11.5, color: AppColors.moLight)),
                ]),
              ),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(price, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.mo)),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _row(IconData icon, String text, {bool muted = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18, color: muted ? AppColors.muted : AppColors.feiCui),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(fontSize: 13.5, height: 1.35, color: muted ? AppColors.muted : AppColors.mo, fontWeight: FontWeight.w600))),
        ]),
      );
}
