import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/profile_repository.dart';
import '../services/ad_service.dart';

/// 하단 표준 배너 광고 (320×50).
/// 대형 적응형 배너는 화면을 너무 많이 가려서, 고정 높이 50 배너를 씁니다.
/// 광고를 보여주지 않는 등급이거나 광고를 못 불러오면 공간을 차지하지 않습니다.
///
/// 불러오기에 실패하면 잠시 뒤 몇 번 더 시도합니다.
/// (일부 기기에서 'Unable to obtain a JavascriptEngine' 처럼 일시적으로 실패하는 경우가 있음)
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

  /// 실패 후 다시 시도하기까지 기다리는 시간. 다 쓰면 이 화면에서는 더 시도하지 않음.
  static const _retryDelays = [
    Duration(seconds: 15),
    Duration(seconds: 45),
    Duration(minutes: 2),
  ];
  int _failures = 0;
  Timer? _retryTimer;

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
    _retryTimer?.cancel();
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
    _retryTimer?.cancel();
    _retryTimer = null;
    _failures = 0;
    _ad?.dispose();
    _ad = null;
    _loaded = false;
  }

  void _loadIfNeeded() {
    if (!AdService.instance.shouldShowAds || _ad != null) return;
    // 다시 시도를 기다리는 중이거나 다 써버렸으면 새로 요청하지 않음
    if (_retryTimer != null || _failures > _retryDelays.length) return;
    _ad = BannerAd(
      adUnitId: widget.adUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          _failures = 0;
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('배너 광고 로드 실패: $error');
          ad.dispose();
          if (identical(_ad, ad)) _ad = null;
          if (mounted) setState(() => _loaded = false);
          _scheduleRetry();
        },
      ),
    )..load();
  }

  void _scheduleRetry() {
    if (!mounted || _failures >= _retryDelays.length) {
      _failures = _retryDelays.length + 1; // 더 시도하지 않음
      return;
    }
    final delay = _retryDelays[_failures++];
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      if (mounted) _loadIfNeeded();
    });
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
