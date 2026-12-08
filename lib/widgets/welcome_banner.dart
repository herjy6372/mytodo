import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../screens/welcome_guide_screen.dart';
import 'keep_words.dart';

/// 1.7.0 첫 실행 감사 배너. 홈과 로그인 화면에 함께 보이고,
/// 한 번 누르거나 닫으면 다시 나오지 않습니다.
class WelcomeBanner extends StatelessWidget {
  const WelcomeBanner({super.key});

  static const _key = 'welcome_1_7_0_seen';
  static final ValueNotifier<bool> _visible = ValueNotifier(false);

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _visible.value = !(prefs.getBool(_key) ?? false);
  }

  static Future<void> _dismiss() async {
    _visible.value = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, true);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    final fg = scheme.onPrimary;
    return ValueListenableBuilder<bool>(
      valueListenable: _visible,
      builder: (context, visible, _) {
        if (!visible) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => const WelcomeGuideScreen()));
                _dismiss();
              },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                child: Row(
                  children: [
                    const Text('🎉', style: TextStyle(fontSize: 20)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(keepWords(l.welcomeBannerTitle),
                              style: TextStyle(
                                  fontSize: 14,
                                  height: 1.35,
                                  fontWeight: FontWeight.w800,
                                  color: fg)),
                          const SizedBox(height: 3),
                          Text(keepWords(l.welcomeBannerSub),
                              style: TextStyle(
                                  fontSize: 12.5, height: 1.35, color: fg)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _dismiss,
                      tooltip: l.close,
                      icon: Icon(Icons.close_rounded, size: 20, color: fg),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
