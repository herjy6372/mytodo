import 'dart:async';
import 'dart:io';

import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/profile_repository.dart';
import '../models/user_profile.dart';
import 'support_purchase_service.dart';

/// 광고(AdMob) 동의·초기화와 광고 노출 여부를 관리합니다.
///
/// 순서: 광고 동의 팝업(UMP, 유럽 등 필요한 지역만) → iOS 추적 허용 팝업(ATT)
///       → 광고 SDK 초기화.
///
/// 광고를 보여주지 않는 등급(동의·추적 팝업도 띄우지 않음):
///   - 프로·베타·관리자 (canUsePro)
///   - 후원 결제로 광고를 없앤 사용자 (SupportPurchaseService)
///   - 학생 (만 14세 미만 — 아동 대상 광고 정책 때문에 광고 자체를 빼둠)
///
/// 동의 팝업을 유럽 사용자처럼 테스트하려면:
///   flutter run --dart-define=AD_CONSENT_DEBUG=eea
class AdService extends ChangeNotifier {
  AdService._();
  static final AdService instance = AdService._();

  static const _debugGeography = String.fromEnvironment('AD_CONSENT_DEBUG');

  final _consent = ConsentInformation.instance;
  bool _started = false;
  bool _initialized = false;
  bool _listeningProfile = false;
  bool _listeningSupport = false;
  bool _privacyOptionsRequired = false;

  static const _hiddenUntilKey = 'banner_hidden_until';
  static const bannerBreak = Duration(hours: 24);
  DateTime? _hiddenUntil;
  Timer? _hiddenTimer;
  RewardedAd? _rewarded;
  DateTime? _rewardedLoadedAt;
  bool _loadingRewarded = false;

  /// 지원 플랫폼(Android/iOS)에서만 광고를 씁니다.
  bool get _supported => !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// 등급·후원 여부로 본 광고 대상인지 여부.
  bool get _eligible {
    final role = ProfileRepository.instance.role;
    return !role.canUsePro &&
        role != UserRole.student &&
        !SupportPurchaseService.instance.adFree;
  }

  /// 현재 사용자에게 광고를 보여줄지 여부.
  bool get shouldShowAds => _initialized && _eligible && bannerHiddenUntil == null;

  /// 광고 영상을 봐서 배너가 숨겨진 상태면 끝나는 시각, 아니면 null.
  DateTime? get bannerHiddenUntil =>
      activeBannerBreak(_hiddenUntil, DateTime.now());

  /// 지났거나, 기기 시계를 바꿔 24시간보다 길게 남은 값은 무시합니다.
  @visibleForTesting
  static DateTime? activeBannerBreak(DateTime? until, DateTime now) {
    if (until == null || !until.isAfter(now)) return null;
    return until.difference(now) > bannerBreak ? null : until;
  }

  /// "24시간 배너 없애기"를 누를 수 있는지. 영상이 준비됐을 때만 true.
  bool get canWatchForBreak =>
      _initialized &&
      _eligible &&
      bannerHiddenUntil == null &&
      _rewarded != null;

  /// 저장된 배너 숨김 시각을 불러옵니다. (앱 시작 시)
  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final ms = prefs.getInt(_hiddenUntilKey);
    if (ms != null) _hiddenUntil = DateTime.fromMillisecondsSinceEpoch(ms);
    _scheduleBannerReturn();
  }

  /// 앱으로 돌아왔을 때, 그사이 24시간이 지났으면 배너를 다시 붙입니다.
  void onResume() {
    if (_hiddenUntil != null) _scheduleBannerReturn();
  }

  void _scheduleBannerReturn() {
    _hiddenTimer?.cancel();
    final until = bannerHiddenUntil;
    if (until == null) {
      _hiddenUntil = null;
    } else {
      _hiddenTimer =
          Timer(until.difference(DateTime.now()), _scheduleBannerReturn);
    }
    notifyListeners();
  }

  /// 설정 화면을 열 때 영상 광고를 미리 준비합니다.
  void prepareRewarded() {
    final id = _rewardedId;
    // 불러온 지 1시간이 지난 영상은 만료되므로 버림
    final at = _rewardedLoadedAt;
    if (at != null &&
        DateTime.now().difference(at) > const Duration(minutes: 55)) {
      _clearRewarded();
    }
    if (id.isEmpty || !shouldShowAds || _loadingRewarded || _rewarded != null) {
      return;
    }
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: id,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _loadingRewarded = false;
          _rewarded = ad;
          _rewardedLoadedAt = DateTime.now();
          notifyListeners();
        },
        onAdFailedToLoad: (error) {
          _loadingRewarded = false;
          debugPrint('영상 광고 로드 실패: $error');
        },
      ),
    );
  }

  void _clearRewarded() {
    _rewarded?.dispose();
    _rewarded = null;
    _rewardedLoadedAt = null;
  }

  /// 영상을 보여줍니다. 끝까지 보면 24시간 동안 배너를 숨기고 true.
  Future<bool> watchForBreak() async {
    final ad = _rewarded;
    if (ad == null || !canWatchForBreak) return false;
    _rewarded = null; // 한 번만 쓸 수 있음
    _rewardedLoadedAt = null;
    final done = Completer<bool>();
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (!done.isCompleted) done.complete(earned);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('영상 광고 표시 실패: $error');
        ad.dispose();
        if (!done.isCompleted) done.complete(false);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) {
      earned = true;
      _startBannerBreak();
    });
    final result = await done.future;
    notifyListeners();
    return result;
  }

  Future<void> _startBannerBreak() async {
    final until = DateTime.now().add(bannerBreak);
    _hiddenUntil = until;
    _scheduleBannerReturn();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_hiddenUntilKey, until.millisecondsSinceEpoch);
  }

  /// 설정 화면에 "광고 개인정보 설정" 항목을 보여줘야 하는지 여부.
  /// (동의 팝업이 필요한 지역 사용자는 언제든 동의를 바꿀 수 있어야 함)
  bool get privacyOptionsRequired => _privacyOptionsRequired;

  /// 앱 화면이 뜬 뒤 호출합니다. (팝업은 화면이 있어야 뜸)
  Future<void> init() async {
    if (!_supported || _started) return;
    if (!_listeningSupport) {
      _listeningSupport = true;
      SupportPurchaseService.instance.addListener(_onSupportChange);
    }
    if (!_eligible) {
      // 지금은 광고 대상이 아니면, 등급이 바뀔 때 다시 확인
      if (!_listeningProfile) {
        _listeningProfile = true;
        ProfileRepository.instance.addListener(_onProfileChange);
      }
      return;
    }
    _started = true;

    // 이전 실행에서 이미 동의했다면 팝업 결과를 기다리지 않고 바로 광고 준비
    if (await _consent.canRequestAds()) {
      await _requestTracking();
      await _startAds();
    }

    final done = Completer<void>();
    _consent.requestConsentInfoUpdate(
      ConsentRequestParameters(consentDebugSettings: _debugSettings()),
      () => ConsentForm.loadAndShowConsentFormIfRequired((error) async {
        if (error != null) debugPrint('광고 동의 팝업 오류: ${error.message}');
        await _afterConsent();
        done.complete();
      }),
      (error) async {
        debugPrint('광고 동의 정보 갱신 실패: ${error.message}');
        await _afterConsent();
        done.complete();
      },
    );
    await done.future;
  }

  /// 후원 결제(또는 환불) 즉시 배너를 치우거나 다시 붙입니다.
  void _onSupportChange() {
    notifyListeners();
    if (_eligible && !_started) init();
  }

  void _onProfileChange() {
    if (_eligible && !_started) {
      ProfileRepository.instance.removeListener(_onProfileChange);
      _listeningProfile = false;
      init();
    }
  }

  ConsentDebugSettings? _debugSettings() {
    if (!kDebugMode) return null;
    return switch (_debugGeography) {
      'eea' => ConsentDebugSettings(
          debugGeography: DebugGeography.debugGeographyEea),
      'other' => ConsentDebugSettings(
          debugGeography: DebugGeography.debugGeographyOther),
      _ => null,
    };
  }

  Future<void> _afterConsent() async {
    try {
      _privacyOptionsRequired =
          await _consent.getPrivacyOptionsRequirementStatus() ==
              PrivacyOptionsRequirementStatus.required;
    } catch (_) {}
    if (await _consent.canRequestAds()) {
      await _requestTracking();
      await _startAds();
    }
    notifyListeners();
  }

  /// iOS 추적 허용 팝업. 아직 묻지 않은 경우에만 한 번 띄웁니다.
  Future<void> _requestTracking() async {
    if (!Platform.isIOS) return;
    try {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.notDetermined) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    } catch (e) {
      debugPrint('추적 허용 팝업 오류: $e');
    }
  }

  Future<void> _startAds() async {
    if (_initialized) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      notifyListeners();
    } catch (e, st) {
      debugPrint('광고 초기화 실패: $e\n$st');
    }
  }

  /// 설정 화면의 "광고 개인정보 설정"에서 동의 내용을 다시 고를 수 있게 합니다.
  Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) debugPrint('광고 개인정보 설정 오류: ${error.message}');
    });
    notifyListeners();
  }

  /// 홈 화면 하단 배너 광고 단위 ID.
  /// debug 빌드는 Google 테스트 광고, release 빌드는 실제 광고.
  String get homeBannerId => _bannerId(
        android: 'ca-app-pub-7570680889732004/3267091771',
        ios: 'ca-app-pub-7570680889732004/2419948960',
      );

  /// 할 일 목록 하단 배너 광고 단위 ID.
  String get todoListBannerId => _bannerId(
        android: 'ca-app-pub-7570680889732004/5701683420',
        ios: 'ca-app-pub-7570680889732004/8302383922',
      );

  /// "24시간 배너 없애기" 보상형 광고 단위 ID.
  /// 비어 있으면 출시 앱에서 버튼이 나타나지 않습니다. (AdMob 에서 만든 뒤 입력)
  static const _rewardedAndroid = 'ca-app-pub-7570680889732004/6666750503';
  static const _rewardedIos = '';

  String get _rewardedId {
    if (kDebugMode) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/5224354917' // Android 테스트
          : 'ca-app-pub-3940256099942544/1712485313'; // iOS 테스트
    }
    return Platform.isAndroid ? _rewardedAndroid : _rewardedIos;
  }

  /// 개발 중 자기 광고 노출·클릭으로 AdMob 정책을 위반하지 않도록
  /// debug 빌드에서는 Google 테스트 배너 ID를 씁니다.
  String _bannerId({required String android, required String ios}) {
    if (kDebugMode) {
      return Platform.isAndroid
          ? 'ca-app-pub-3940256099942544/9214589741' // Android 테스트
          : 'ca-app-pub-3940256099942544/2435281174'; // iOS 테스트
    }
    return Platform.isAndroid ? android : ios;
  }
}
