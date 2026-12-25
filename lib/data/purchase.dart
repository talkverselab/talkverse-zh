import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' show max;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart' show PurchaseStateWrapper, ReplacementMode;
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/prefs.dart';

import 'account.dart';

/// 판매 상품 하나(가격은 스토어가 정한다 — [krw] 는 스토어 가격을 못 받았을 때의 참고가).
/// 가격·상품 ID 규칙 = Talkverse 공통(2026-11-09 사용자 최종 확정, ~/talkverse/PRICING.md): 언어 1개 `lang_<코드>_1m`·`_3m`·`_1y`(자동 갱신 구독)·`_life`(비소모성),
/// 종합 패키지(모든 언어) `all_1y`·`all_life`. 앱 안에서는 사이트 가격을 안내·유도하지 않는다(스토어 규정).
class Plan {
  final String id;
  final int months; // 0 = 평생
  final bool bundle;
  final int krw; // 앱 할인가(출시 기념·정기 할인 30%) — 스토어 판매가
  final int listKrw; // 앱 정가(할인 표기용, ~/talkverse/PRICING.md)
  final bool exam; // 프로+시험(`lang_<코드>_exam_*`) — 시험 내용까지 연다(2026-11-28)
  const Plan(this.id, this.months, this.krw, {this.listKrw = 0, this.bundle = false, this.exam = false});
  bool get lifetime => months == 0;
}

/// 앱 안 결제 — Talkverse 공용 클라이언트(한자앱 방식). 결제는 스토어(iOS StoreKit 2 · Android Play Billing),
/// 이용권 기록은 Talkverse ID(auth.talkverse.uk POST /me/purchases).
/// - 로그인 없이도 사고 복원할 수 있다(스토어가 기억 → 이 기기에 저장).
/// - 로그인돼 있으면 서버가 스토어에 확인해 계정 이용권으로 기록 → 다른 기기·다른 플랫폼에서도 열림. 로그인 전에 산 것은 로그인할 때 서버로 보낸다.
/// - 구독은 기기에 「구매 시각 + 기간 + 3일」까지만 열어 둔다(안드로이드는 스토어가 돌려줄 때마다 그때부터 적어도 3일). 자동 갱신되면 스토어가 새 거래를 보내 기한이 늘어난다(해지하면 그 기한에 닫힘).
///   기간의 최종 판단은 서버(계정 이용권)가 한다.
class Purchase {
  Purchase._();

  static String lang = 'zh';

  /// 통합 앱 연결(2026-11-09): false 면 이 패키지가 스토어 구매 스트림을 직접 듣지 않는다 —
  /// 통합 앱의 공용 결제가 스트림 하나를 듣고 [onPurchaseUpdates] 로 넘기며, completePurchase 도 통합 앱이 한다. 단독 앱은 true.
  static bool ownStream = true;
  static List<Plan> plans = const [];
  /// 상품 ID → 만료 시각(ms, 평생이면 0)
  static final owned = ValueNotifier<Map<String, int>>(const {});
  static final products = ValueNotifier<Map<String, ProductDetails>>(const {});
  /// 구매 진행 상태 알림(화면이 듣고 안내): null = 없음, 'pending' · 'error' · 'done' · 'restored' · 'nothing' · 'expired'(기한 지난 구독만 돌아옴)
  static final status = ValueNotifier<String?>(null);
  static StreamSubscription<List<PurchaseDetails>>? _sub;
  static bool _restoring = false, _restoredAny = false, _expiredSeen = false;
  /// 옛 평생 상품 ID(2026-11-02 첫 판) — 복원·영수증에 오면 `lang_<코드>_life` 로 친다.
  static const _legacy = {'com.talkverse.chineseUniverse.lifetime': 'lang_zh_life', 'lang_zh': 'lang_zh_life'};

  static Plan? plan(String id) => plans.where((p) => p.id == id).firstOrNull;

  /// 이 언어를 열 수 있는가 — 언어 상품(lang_<코드>_*) 또는 종합(all_*) 중 기한이 남은 것이 있으면.
  /// 시험 내용(HSK 4·5급)을 여는 상품을 가졌는가 — 프로+시험(`lang_<코드>_exam_*`)·언어 평생·종합(all_*). 프로(1m·3m·1y)만으로는 안 열린다.
  static bool ownsExam(String code) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return owned.value.entries.any((e) =>
        (e.key.startsWith('lang_${code}_exam_') || e.key == 'lang_${code}_life' || e.key.startsWith('all_')) && (e.value == 0 || e.value > now));
  }

  static bool owns(String code) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return owned.value.entries.any((e) => (e.key.startsWith('lang_${code}_') || e.key.startsWith('all_')) && (e.value == 0 || e.value > now));
  }

  static const entKey = 'entitlement_v1';
  static const allKey = 'all_entitlement_v1';

  static Future<void> configure(String code, List<Plan> list) async {
    lang = code;
    plans = list;
    final p = await Prefs.getInstance();
    final raw = p.getString('iap_owned2');
    final m = <String, int>{if (raw != null) ...(jsonDecode(raw) as Map).map((k, v) => MapEntry('$k', (v as num).toInt()))};
    // PAYWALL_SPEC §4: 언어 이용권 <언어>_entitlement_v1(Prefs 가 zh_ 를 붙임), 종합은 22개 언어 공통 all_entitlement_v1(접두 없음)
    for (final r in [p.getString(entKey), (await SharedPreferences.getInstance()).getString(allKey)]) {
      if (r == null) continue;
      try {
        (jsonDecode(r) as Map).forEach((k, v) => m['$k'] = (m['$k'] == 0 || v == 0) ? 0 : max(m['$k'] ?? 0, (v as num).toInt()));
      } catch (_) {}
    }
    if ((p.getStringList('iap_owned') ?? const []).contains(code)) m['lang_${code}_life'] = 0; // 옛 저장 방식(평생 하나)
    owned.value = m;
    Account.user.addListener(_onAccount);
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return;
    if (ownStream) _sub ??= InAppPurchase.instance.purchaseStream.listen(onPurchaseUpdates, onError: (_) => status.value = 'error');
    await reloadProducts();
    // 시작 때 조용히 복원 조회는 안드로이드만(PAYWALL_SPEC §4 · 11/23 uk) — iOS 는 restorePurchases 가 Apple ID 암호 창을 띄울 수 있어
    // 미완료 거래 자동 수신(purchaseStream) + 「구매 복원」 단추만 쓴다.
    if (ownStream && Platform.isAndroid) {
      try {
        if (await InAppPurchase.instance.isAvailable()) await InAppPurchase.instance.restorePurchases();
      } catch (_) {}
    }
  }

  /// 상품(가격) 다시 받기 — 결제 화면의 「다시 시도」. 받았으면 true.
  static Future<bool> reloadProducts() async {
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return false;
    try {
      if (!await InAppPurchase.instance.isAvailable()) return false;
      final r = await InAppPurchase.instance.queryProductDetails({for (final x in plans) x.id}).timeout(const Duration(seconds: 15));
      products.value = {for (final d in r.productDetails) d.id: d};
      return products.value.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// 스토어 표시 가격(예 ₩3,900). 상품을 못 받았으면 null.
  static String? price(String id) => products.value[id]?.price;

  /// 이 언어의 자동 갱신 구독(프로·프로+시험의 1m·3m·1y)인가. 평생·종합은 아니다.
  static bool isLangSub(String id) => id.startsWith('lang_${lang}_') && !id.endsWith('_life');

  static bool _isBundleSub(String id) => id.startsWith('all_') && !id.endsWith('_life');

  /// [id] 를 사면 끝나는 구독인가 — 언어 구독은 이 언어의 다른 구독을, 종합 구독은 이 언어 구독과 다른 종합 구독을 대신한다.
  /// 언어 구독이 종합 구독을 대신하지는 않는다(다른 언어까지 닫히므로).
  static bool _replaces(String id, String old) => id != old && ((isLangSub(id) && isLangSub(old)) || (_isBundleSub(id) && (isLangSub(old) || _isBundleSub(old))));

  /// 안드로이드: [id] 를 살 때 「바꾸기」로 넘길 옛 구독(가장 최근 것). 없으면 null.
  /// [live] = Play 가 지금 살아 있다고 돌려준 구매 — 구매 시각은 자동 갱신돼도 첫 구매 때 그대로라 기한을 셈하지 않는다.
  @visibleForTesting
  static GooglePlayPurchaseDetails? subToReplace(String id, List<GooglePlayPurchaseDetails> live) {
    final subs = [
      for (final p in live)
        if (_replaces(id, p.productID) && p.billingClientPurchase.purchaseState == PurchaseStateWrapper.purchased) p
    ]..sort((a, b) => b.billingClientPurchase.purchaseTime.compareTo(a.billingClientPurchase.purchaseTime));
    return subs.firstOrNull;
  }

  /// 새 구독 [id] 를 산 뒤의 이용권 — 그 구독이 대신한 옛 구독을 뺀다(안드로이드 「바꾸기」는 바로 바뀜).
  @visibleForTesting
  static Map<String, int> withoutReplaced(String id, Map<String, int> m) => {for (final e in m.entries) if (!_replaces(id, e.key)) e.key: e.value};

  /// 살 때 넘길 값. 지금 구독을 스토어에 확인하지 못하면 예외 — 모른 채 팔면 두 구독이 겹칠 수 있어 사지 않는다.
  static Future<PurchaseParam> _param(String id, ProductDetails d) async {
    if (!Platform.isAndroid || !(isLangSub(id) || _isBundleSub(id))) return PurchaseParam(productDetails: d);
    final r = await InAppPurchase.instance.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>().queryPastPurchases().timeout(const Duration(seconds: 10));
    if (r.error != null) throw r.error!;
    final old = subToReplace(id, r.pastPurchases);
    if (old == null) return PurchaseParam(productDetails: d);
    return GooglePlayPurchaseParam(productDetails: d,
        changeSubscriptionParam: ChangeSubscriptionParam(oldPurchaseDetails: old, replacementMode: ReplacementMode.withTimeProration));
  }

  static Future<bool> buy(String id) async {
    final d = products.value[id];
    if (d == null) {
      status.value = 'error';
      return false;
    }
    status.value = 'pending';
    // 자동 갱신 구독도 이 호출로 산다(in_app_purchase 는 구독·비소모성을 같은 경로로 처리).
    try {
      final ok = await InAppPurchase.instance.buyNonConsumable(purchaseParam: await _param(id, d));
      if (!ok) status.value = 'error';
      return ok;
    } catch (_) {
      status.value = 'error'; // 스토어 호출 예외 — 'pending' 에 멈추지 않게(외부 리뷰 12-13)
      return false;
    }
  }

  /// 구매 복원(스토어 심사 요구). 결과는 [status] 로: 'restored' 또는 'nothing'.
  static Future<void> restore() async {
    _restoring = true;
    _restoredAny = false;
    _expiredSeen = false;
    status.value = 'pending';
    try {
      await InAppPurchase.instance.restorePurchases().timeout(const Duration(seconds: 20));
    } catch (_) {
      _restoring = false;
      status.value = _restoredAny ? 'restored' : 'error'; // 예외·시간 초과 — 'pending' 에 멈추지 않게
      return;
    }
    // 복원할 것이 없으면 스트림에 아무것도 안 오는 플랫폼이 있다 — 잠시 뒤 결과를 정한다
    Future.delayed(const Duration(seconds: 4), () {
      if (_restoring) {
        _restoring = false;
        status.value = _restoredAny ? 'restored' : (_expiredSeen ? 'expired' : 'nothing');
      }
    });
  }

  static String? _known(String productId) {
    final id = _legacy[productId] ?? productId;
    return plan(id) != null || id.startsWith('lang_') || id.startsWith('all_') ? id : null;
  }

  /// 구매 갱신 처리. 단독 앱은 스토어 스트림이 직접 부르고, 통합 앱은 공용 결제가 이 언어 상품(lang_zh_*·all_*)만 골라 부른다.
  static Future<void> onPurchaseUpdates(List<PurchaseDetails> list) async {
    for (final pd in list) {
      final id = _known(pd.productID);
      switch (pd.status) {
        case PurchaseStatus.pending:
          status.value = 'pending';
        case PurchaseStatus.error:
          status.value = 'error';
        case PurchaseStatus.canceled:
          status.value = null;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (id != null) {
            if (pd is GooglePlayPurchaseDetails && pd.status == PurchaseStatus.purchased) owned.value = withoutReplaced(id, owned.value);
            await _grant(id, pd);
            final exp = owned.value[id] ?? 0;
            if (pd.status == PurchaseStatus.restored && exp != 0 && exp <= DateTime.now().millisecondsSinceEpoch) {
              // 기한 지난 구독은 「복원됨」으로 세지 않는다(외부 리뷰 12-13) — 4초 뒤 'expired' 로 알림
              _expiredSeen = true;
              if (ownStream && pd.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(pd);
              continue;
            }
            _restoredAny = true;
            status.value = pd.status == PurchaseStatus.restored ? 'restored' : 'done';
            if (_restoring) _restoring = false;
          }
      }
      if (ownStream && pd.pendingCompletePurchase) await InAppPurchase.instance.completePurchase(pd);
    }
  }

  @visibleForTesting
  static int expiryOf(String id, PurchaseDetails pd) {
    final months = plan(id)?.months ?? (id.endsWith('_1m') ? 1 : id.endsWith('_3m') ? 3 : id.endsWith('_1y') ? 12 : 0);
    if (months == 0) return 0;
    final t = DateTime.fromMillisecondsSinceEpoch(int.tryParse(pd.transactionDate ?? '') ?? DateTime.now().millisecondsSinceEpoch);
    final byTxn = DateTime(t.year, t.month + months, t.day + 3, t.hour, t.minute).millisecondsSinceEpoch;
    // 안드로이드: Play 는 살아 있는 구독만 돌려주고 구매 시각은 갱신돼도 첫 구매 때 그대로다 → 돌려준 구독은 지금부터 적어도 3일은 연다
    return pd is GooglePlayPurchaseDetails ? max(byTxn, DateTime.now().add(const Duration(days: 3)).millisecondsSinceEpoch) : byTxn;
  }

  static Future<void> _grant(String id, PurchaseDetails pd) async {
    final exp = expiryOf(id, pd);
    final cur = owned.value[id];
    final keep = cur != null && (cur == 0 || (exp != 0 && cur > exp)); // 더 긴 기한이 있으면 유지
    if (!keep) owned.value = {...owned.value, id: exp};
    final p = await Prefs.getInstance();
    await p.setString('iap_owned2', jsonEncode(owned.value));
    await p.setString(entKey, jsonEncode({for (final e in owned.value.entries) if (e.key.startsWith('lang_')) e.key: e.value}));
    final all = {for (final e in owned.value.entries) if (e.key.startsWith('all_')) e.key: e.value};
    if (all.isNotEmpty) {
      // 모든 언어가 같이 쓰는 칸 — 덮어쓰지 말고 합친다(더 긴 기한 유지, 외부 리뷰 12-13)
      final sp = await SharedPreferences.getInstance();
      final cur = <String, int>{};
      try {
        (jsonDecode(sp.getString(allKey) ?? '{}') as Map).forEach((k, v) => cur['$k'] = (v as num).toInt());
      } catch (_) {}
      all.forEach((k, v) {
        final c = cur[k];
        if (c == null || (c != 0 && (v == 0 || v > c))) cur[k] = v;
      });
      await sp.setString(allKey, jsonEncode(cur));
    }
    // 서버로 보낼 영수증 — 로그인 전이면 쌓아 두었다가 로그인 때 보낸다
    final rec = {
      'platform': Platform.isIOS ? 'ios' : 'android',
      'product_id': pd.productID,
      if (Platform.isIOS) 'transaction_id': pd.purchaseID,
      if (Platform.isAndroid) 'purchase_token': pd.verificationData.serverVerificationData,
    };
    await p.setStringList('iap_pending', {...?p.getStringList('iap_pending'), jsonEncode(rec)}.toList());
    await _flush();
  }

  static void _onAccount() {
    if (Account.signedIn) _flush();
  }

  /// 쌓인 영수증을 계정에 붙인다. 실패한 것은 남겨 두고 다음에 다시.
  static Future<void> _flush() async {
    final at = Account.signedIn ? await Account.accessToken() : null;
    if (at == null) return;
    final p = await Prefs.getInstance();
    final left = <String>[];
    var sent = false;
    for (final s in [...?p.getStringList('iap_pending')]) {
      try {
        final r = await http.post(Uri.parse('${Account.base}/me/purchases'),
            headers: {'Authorization': 'Bearer $at', 'Content-Type': 'application/json'},
            body: jsonEncode({...jsonDecode(s) as Map<String, dynamic>, 'client_id': Account.clientId})).timeout(const Duration(seconds: 15));
        if (r.statusCode == 200) {
          sent = true;
        } else if (r.statusCode != 400) {
          left.add(s); // 401·403·404·409·429·5xx 등 → 남겨 두고 다시
        } // 400(잘못된 영수증)만 버린다
      } catch (_) {
        left.add(s);
      }
    }
    await p.setStringList('iap_pending', left);
    if (sent) await Account.refresh(); // 이용권 다시 받기
  }
}
