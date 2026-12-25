import 'package:chinese_universe/data/purchase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

/// 안드로이드 구독 바꾸기 — 옛 구독을 넘겨 이중 구독을 막고, 갱신된 구독이 잠기지 않는가(2026-12-25).
GooglePlayPurchaseDetails _p(String id, {int time = 0, PurchaseStateWrapper state = PurchaseStateWrapper.purchased}) =>
    GooglePlayPurchaseDetails.fromPurchase(PurchaseWrapper(
      orderId: 'o_$id', packageName: 'p', purchaseTime: time, purchaseToken: 't_$id', signature: 's', products: [id],
      isAutoRenewing: true, originalJson: '{}', isAcknowledged: true, purchaseState: state)).first;

void main() {
  setUp(() => Purchase.lang = 'zh');
  String? old(String id, List<GooglePlayPurchaseDetails> live) => Purchase.subToReplace(id, live)?.productID;

  test('기간·종류를 바꾸면 옛 구독을 넘긴다 — 오래전에 사서 갱신된 구독도', () {
    final t = DateTime(2025, 1, 1).millisecondsSinceEpoch;
    expect(old('lang_zh_1y', [_p('lang_zh_1m', time: t)]), 'lang_zh_1m');
    expect(old('lang_zh_exam_1m', [_p('lang_zh_1m', time: t)]), 'lang_zh_1m');
    expect(old('lang_zh_1m', [_p('lang_zh_exam_1y', time: t)]), 'lang_zh_exam_1y');
    expect(old('all_1y', [_p('lang_zh_exam_1m', time: t)]), 'lang_zh_exam_1m');
    expect(old('lang_zh_1y', [_p('lang_zh_1m', time: 1), _p('lang_zh_3m', time: 2)]), 'lang_zh_3m');
  });

  test('넘기지 않는 것 — 없음·같은 상품·다른 언어·종합·평생·결제 대기', () {
    expect(old('lang_zh_1y', const []), isNull);
    expect(old('lang_zh_1y', [_p('lang_zh_1y'), _p('lang_ja_1m'), _p('all_1y'), _p('lang_zh_life')]), isNull);
    expect(old('lang_zh_1y', [_p('lang_zh_1m', state: PurchaseStateWrapper.pending)]), isNull);
    expect(old('lang_zh_life', [_p('lang_zh_1m')]), isNull);
    expect(old('all_life', [_p('lang_zh_1m')]), isNull);
  });

  test('새 구독이 들어오면 대신한 옛 구독만 지운다', () {
    const m = {'lang_zh_exam_1m': 9, 'lang_zh_life': 0, 'all_1y': 9, 'lang_ja_1m': 9};
    expect(Purchase.withoutReplaced('lang_zh_1y', m).keys, ['lang_zh_life', 'all_1y', 'lang_ja_1m']);
    expect(Purchase.withoutReplaced('lang_zh_life', m), m);
  });

  test('Play 가 돌려준 구독은 첫 구매가 오래됐어도 지금부터 3일 연다', () {
    final now = DateTime.now().millisecondsSinceEpoch, t = DateTime.now().subtract(const Duration(days: 400)).millisecondsSinceEpoch;
    const day = Duration.millisecondsPerDay;
    expect(Purchase.expiryOf('lang_zh_exam_1m', _p('lang_zh_exam_1m', time: t)), inInclusiveRange(now + 2 * day, now + 4 * day));
    expect(Purchase.expiryOf('lang_zh_1y', _p('lang_zh_1y', time: now)), greaterThan(now + 360 * day));
    expect(Purchase.expiryOf('lang_zh_life', _p('lang_zh_life', time: t)), 0);
  });
}
