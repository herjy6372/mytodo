import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 결제 진행 결과 (화면 안내용).
enum SupportPurchaseEvent { success, pending, failed }

/// 후원 결제(1회)로 광고를 없애는 기능. 지금은 Google Play 결제만 씁니다.
///
/// Play Console → 일회성 제품에 아래 두 ID 를 만들고 활성화해야 결제가 열립니다.
/// 둘 중 하나만 결제해도 광고가 사라집니다. 소모되지 않는 상품이라
/// 앱을 다시 설치해도 같은 Google 계정이면 구매 내역으로 자동 복원됩니다.
class SupportPurchaseService extends ChangeNotifier {
  SupportPurchaseService._();
  static final SupportPurchaseService instance = SupportPurchaseService._();

  static const coffeeId = 'support_coffee'; // 커피 한 잔 (5,000원)
  static const gukbapId = 'support_gukbap'; // 국밥 한 그릇 (10,000원)
  static const productIds = {coffeeId, gukbapId};
  static const _key = 'ad_free';

  static bool get supported => !kIsWeb && Platform.isAndroid;

  final _events = StreamController<SupportPurchaseEvent>.broadcast();
  StreamSubscription<List<PurchaseDetails>>? _sub;
  bool _adFree = false;
  bool _onSale = false;

  /// 후원 결제로 광고가 없어진 상태인지. 오프라인에서도 쓰도록 기기에 저장합니다.
  bool get adFree => _adFree;

  /// 설정에 후원 메뉴를 보여줄지. 상품을 열기 전에는 메뉴가 나타나지 않습니다.
  bool get showMenu => _adFree || _onSale;

  Stream<SupportPurchaseEvent> get events => _events.stream;

  Future<void> load() async {
    if (!supported) return;
    final prefs = await SharedPreferences.getInstance();
    _adFree = prefs.getBool(_key) ?? false;
    _sub ??= InAppPurchase.instance.purchaseStream.listen(
      _onPurchases,
      onError: (Object e) => debugPrint('결제 알림 오류: $e'),
    );
    // 앱 시작을 막지 않도록 기다리지 않음
    unawaited(refresh());
  }

  /// Google Play 구매 내역과 맞춥니다. (재설치 복원, 늦게 끝난 결제, 환불 반영)
  /// 확인에 성공하면 true. 실패하면 저장된 상태를 그대로 둡니다.
  Future<bool> refresh() async {
    if (!supported) return false;
    try {
      if (!await InAppPurchase.instance.isAvailable()) return false;
      final res = await InAppPurchase.instance
          .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
          .queryPastPurchases();
      if (res.error != null) return false;
      final owned = res.pastPurchases
          .where((p) =>
              productIds.contains(p.productID) &&
              p.status == PurchaseStatus.purchased)
          .toList();
      await _setAdFree(owned.isNotEmpty);
      for (final p in owned) {
        await _complete(p);
      }
      return true;
    } catch (e) {
      debugPrint('구매 내역 확인 실패: $e');
      return false;
    }
  }

  /// 판매 중인 후원 상품 (가격 낮은 순). 준비 전이면 빈 목록.
  Future<List<ProductDetails>> products() async {
    if (!supported) return const [];
    try {
      if (!await InAppPurchase.instance.isAvailable()) return const [];
      final res = await InAppPurchase.instance.queryProductDetails(productIds);
      if (!_onSale && res.productDetails.isNotEmpty) {
        _onSale = true;
        notifyListeners();
      }
      return res.productDetails
        ..sort((a, b) => a.rawPrice.compareTo(b.rawPrice));
    } catch (e) {
      debugPrint('후원 상품 조회 실패: $e');
      return const [];
    }
  }

  Future<void> buy(ProductDetails product) async {
    try {
      final started = await InAppPurchase.instance.buyNonConsumable(
          purchaseParam: PurchaseParam(productDetails: product));
      if (!started) _events.add(SupportPurchaseEvent.failed);
    } catch (e) {
      debugPrint('결제 시작 실패: $e');
      _events.add(SupportPurchaseEvent.failed);
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      switch (p.status) {
        case PurchaseStatus.purchased || PurchaseStatus.restored:
          if (!productIds.contains(p.productID)) continue;
          await _setAdFree(true);
          _events.add(SupportPurchaseEvent.success);
          await _complete(p);
        case PurchaseStatus.pending:
          _events.add(SupportPurchaseEvent.pending);
        case PurchaseStatus.error:
          debugPrint('결제 오류: ${p.error}');
          // 이미 구매한 상품이면 구매 내역으로 바로 복원
          await refresh();
          _events.add(_adFree
              ? SupportPurchaseEvent.success
              : SupportPurchaseEvent.failed);
        case PurchaseStatus.canceled:
          break;
      }
    }
  }

  /// 구매 확인. 3일 안에 확인하지 않으면 Google 이 자동 환불하므로,
  /// 실패하면 다음 [refresh] 때 다시 시도합니다.
  Future<void> _complete(PurchaseDetails p) async {
    if (!p.pendingCompletePurchase) return;
    try {
      await InAppPurchase.instance.completePurchase(p);
    } catch (e) {
      debugPrint('구매 확인 실패: $e');
    }
  }

  Future<void> _setAdFree(bool value) async {
    if (_adFree == value) return;
    _adFree = value;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, value);
  }
}
