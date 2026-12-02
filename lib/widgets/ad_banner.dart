import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/profile_repository.dart';
import '../services/ad_service.dart';

/// 하단 표준 배너 광고 (320×50).
/// 대형 적응형 배너는 화면을 너무 많이 가려서, 고정 높이 50 배너를 씁니다.
/// 광고를 보여주지 않는 등급이거나 광고를 못 불러오면 공간을 차지하지 않습니다.
class AdBanner extends StatefulWidget {
  const AdBanner({super.key, required this.adUnitId});

  final String adUnitId;

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  final _profile = ProfileRepository.instance;
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    _profile.addListener(_onChange);
    AdService.instance.addListener(_onChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadIfNeeded();
  }

  @override
  void dispose() {
    _profile.removeListener(_onChange);
    AdService.instance.removeListener(_onChange);
    _ad?.dispose();
    super.dispose();
  }

  /// 로그인·등급 변경, 광고 준비 완료 시 광고를 붙이거나 치웁니다.
  void _onChange() {
    if (!AdService.instance.shouldShowAds) {
      _disposeAd();
    } else {
      _loadIfNeeded();
    }
    if (mounted) setState(() {});
  }

  void _disposeAd() {
    _ad?.dispose();
    _ad = null;
    _loaded = false;
  }

  void _loadIfNeeded() {
    if (!AdService.instance.shouldShowAds || _ad != null) return;
    _ad = BannerAd(
      adUnitId: widget.adUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('배너 광고 로드 실패: $error');
          ad.dispose();
          if (identical(_ad, ad)) _ad = null;
          if (mounted) setState(() => _loaded = false);
        },
      ),
    )..load();
  }

  @override
  Widget build(BuildContext context) {
    final ad = _ad;
    if (!AdService.instance.shouldShowAds || ad == null || !_loaded) {
      return const SizedBox.shrink();
    }
    return Center(
      heightFactor: 1,
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
