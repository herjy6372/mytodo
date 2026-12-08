import 'dart:async';

import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../data/profile_repository.dart';
import '../l10n/app_localizations.dart';
import '../services/support_purchase_service.dart';
import '../widgets/keep_words.dart';

/// 후원 결제(1회)로 광고를 없애는 화면.
class AdRemovalScreen extends StatefulWidget {
  const AdRemovalScreen({super.key});

  @override
  State<AdRemovalScreen> createState() => _AdRemovalScreenState();
}

class _AdRemovalScreenState extends State<AdRemovalScreen> {
  final _service = SupportPurchaseService.instance;
  StreamSubscription<SupportPurchaseEvent>? _sub;
  List<ProductDetails>? _products; // null = 불러오는 중

  bool get _ko => AppLocalizations.of(context).isKorean;

  @override
  void initState() {
    super.initState();
    _sub = _service.events.listen(_onEvent);
    _load();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _products = null);
    final list = await _service.products();
    if (mounted) setState(() => _products = list);
  }

  void _onEvent(SupportPurchaseEvent e) {
    if (!mounted) return;
    _snack(switch (e) {
      SupportPurchaseEvent.success =>
        _ko ? '후원해 주셔서 감사합니다! 광고를 없앴어요.' : 'Thank you! Ads are now removed.',
      SupportPurchaseEvent.pending => _ko
          ? '결제 승인을 기다리고 있어요. 끝나면 광고가 사라져요.'
          : 'Payment is pending. Ads will go away once it completes.',
      SupportPurchaseEvent.failed => _ko
          ? '결제를 마치지 못했어요. 잠시 후 다시 시도해 주세요.'
          : 'The payment did not complete. Please try again.',
    });
  }

  Future<void> _restore() async {
    final ok = await _service.refresh();
    if (!mounted) return;
    if (!ok) {
      _snack(_ko
          ? 'Google Play 에 연결하지 못했어요. 잠시 후 다시 시도해 주세요.'
          : 'Could not reach Google Play. Please try again.');
    } else {
      _snack(_service.adFree
          ? (_ko ? '구매 내역을 확인했어요. 광고를 없앴어요.' : 'Purchase found. Ads are removed.')
          : (_ko ? '이 Google 계정의 구매 내역이 없어요.' : 'No purchase on this Google account.'));
    }
  }

  void _snack(String msg) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final noAdsRole = ProfileRepository.instance.role.canUsePro;
    return Scaffold(
      appBar: AppBar(title: Text(_ko ? '광고 제거 후원' : 'Remove Ads')),
      body: ListenableBuilder(
        listenable: _service,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Text(
              keepWords(_service.adFree
                  ? (_ko ? '후원해 주셔서 감사합니다 💜' : 'Thank you for your support 💜')
                  : (_ko ? '한 번 결제하면 광고가 사라져요' : 'Pay once, no more ads')),
              style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Text(
              keepWords(_service.adFree
                  ? (_ko
                      ? '광고가 없는 상태예요. 앱을 다시 설치해도 같은 Google 계정이면 그대로 유지돼요.'
                      : 'Ads are off, and stay off after reinstalling with the same Google account.')
                  : (_ko
                      ? '둘 중 하나만 고르면 되고, 효과는 같아요. 정기 결제가 아니며 결제 금액은 앱 개발과 운영에 쓰여요.'
                      : 'Choose either one; both do the same thing. This is not a subscription. Your payment goes to developing and running the app.')),
              style: TextStyle(
                  fontSize: 14, height: 1.5, color: scheme.onSurfaceVariant),
            ),
            if (noAdsRole && !_service.adFree) ...[
              const SizedBox(height: 10),
              Text(
                keepWords(_ko
                    ? 'ℹ️ 지금 등급은 결제하지 않아도 광고가 나오지 않아요.'
                    : 'ℹ️ Your current tier already has no ads without paying.'),
                style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary),
              ),
            ],
            if (!_service.adFree) ...[
              const SizedBox(height: 20),
              ..._productArea(scheme),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _restore,
                child: Text(_ko ? '이미 결제했어요 (구매 복원)' : 'Restore purchase'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _productArea(ColorScheme scheme) {
    final products = _products;
    if (products == null) {
      return const [
        Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (products.isEmpty) {
      return [
        Text(
          keepWords(_ko
              ? '지금은 결제를 이용할 수 없어요. 인터넷 연결과 Google Play 로그인을 확인해 주세요.'
              : 'Purchases are unavailable right now. Check your connection and Google Play sign-in.'),
          style: const TextStyle(fontSize: 14, height: 1.5),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _load,
          child: Text(AppLocalizations.of(context).retry),
        ),
      ];
    }
    return [
      for (final p in products) ...[
        _ProductTile(
          emoji: p.id == SupportPurchaseService.coffeeId ? '☕' : '🍲',
          name: p.id == SupportPurchaseService.coffeeId
              ? (_ko ? '커피 한 잔' : 'A cup of coffee')
              : (_ko ? '국밥 한 그릇' : 'A warm bowl of gukbap'),
          price: p.price, // Google Play 가 주는 실제 결제 금액
          onTap: () => _service.buy(p),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}

class _ProductTile extends StatelessWidget {
  const _ProductTile({
    required this.emoji,
    required this.name,
    required this.price,
    required this.onTap,
  });

  final String emoji;
  final String name;
  final String price;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Theme.of(context).cardTheme.color ?? scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 14),
              Expanded(
                child: Text(name,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(width: 8),
              Text(price,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary)),
            ],
          ),
        ),
      ),
    );
  }
}
