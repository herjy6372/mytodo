import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../data/profile_repository.dart';
import '../models/user_profile.dart';

/// 광고(AdMob) 초기화와 광고 노출 여부를 관리합니다.
///
/// 광고를 보여주지 않는 등급:
///   - 프로·베타·관리자 (canUsePro)
///   - 학생 (만 14세 미만 — 아동 대상 광고 정책 때문에 광고 자체를 빼둠)
class AdService {
  AdService._();
  static final AdService instance = AdService._();

  bool _initialized = false;

  /// 지원 플랫폼(Android/iOS)에서만 광고를 씁니다.
  bool get _supported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> init() async {
    if (_initialized || !_supported) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
    } catch (e, st) {
      debugPrint('광고 초기화 실패: $e\n$st');
    }
  }

  /// 현재 사용자에게 광고를 보여줄지 여부.
  bool get shouldShowAds {
    if (!_initialized) return false;
    final role = ProfileRepository.instance.role;
    if (role.canUsePro) return false;
    if (role == UserRole.student) return false;
    return true;
  }

  /// 할 일 목록 하단 배너 광고 단위 ID.
  /// 지금은 Google 공식 테스트 ID — 출시 전 AdMob에서 받은 실제 ID로 교체하세요.
  String get todoListBannerId => Platform.isAndroid
      ? 'ca-app-pub-3940256099942544/9214589741'
      : 'ca-app-pub-3940256099942544/2435281174';
}
