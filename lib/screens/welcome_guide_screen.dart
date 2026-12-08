import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/private_config.dart';
import '../l10n/app_localizations.dart';
import '../widgets/keep_words.dart';
import 'backup_screen.dart';
import 'manual_screen.dart';

/// 감사 배너를 누르면 열리는 화면: 간단한 사용 방법 + 오류 제보 안내.
class WelcomeGuideScreen extends StatelessWidget {
  const WelcomeGuideScreen({super.key});

  /// 앱 버전·기기 정보를 미리 채운 메일 작성 창을 엽니다.
  /// 메일 앱이 없으면 주소를 복사합니다. (보내기는 사용자가 직접)
  Future<void> _report(BuildContext context) async {
    final ko = AppLocalizations.of(context).isKorean;
    final messenger = ScaffoldMessenger.of(context);
    var info = '';
    try {
      final app = await PackageInfo.fromPlatform();
      info = '${app.version} (${app.buildNumber})';
      if (Platform.isAndroid) {
        final d = await DeviceInfoPlugin().androidInfo;
        info += ' / ${d.model} / Android ${d.version.release}';
      } else if (Platform.isIOS) {
        final d = await DeviceInfoPlugin().iosInfo;
        info += ' / ${d.utsname.machine} / iOS ${d.systemVersion}';
      }
    } catch (_) {/* 정보가 없어도 제보는 가능 */}
    final subject = ko ? '[나의 할 일] 오류 제보' : '[My To-Do] Problem report';
    final body = ko
        ? '어떤 화면에서:\n무엇을 했을 때:\n어떤 문제가 생겼나요:\n\n앱/기기: $info\n'
        : 'Which screen:\nWhat you did:\nWhat went wrong:\n\nApp/device: $info\n';
    final uri = Uri.parse('mailto:${PrivateConfig.adminEmail}'
        '?subject=${Uri.encodeComponent(subject)}'
        '&body=${Uri.encodeComponent(body)}');
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {/* 아래에서 주소 복사로 대신 */}
    if (opened) return;
    await Clipboard.setData(
        const ClipboardData(text: PrivateConfig.adminEmail));
    messenger.showSnackBar(SnackBar(
      content: Text(ko
          ? '메일 앱을 열 수 없어 이메일 주소를 복사했어요.'
          : 'No mail app found, so the email address was copied.'),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = AppLocalizations.of(context);
    final ko = l.isKorean;
    void go(Widget page) => Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => page));

    return Scaffold(
      appBar: AppBar(title: Text(ko ? '처음 오셨나요?' : 'Getting Started')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          Text(keepWords(l.welcomeBannerTitle),
              style: const TextStyle(
                  fontSize: 20, height: 1.35, fontWeight: FontWeight.w800)),
          const SizedBox(height: 24),
          _Heading(ko ? '사용 방법' : 'How to use'),
          _Row(
            icon: Icons.login_rounded,
            title: ko ? 'Google 계정으로 로그인' : 'Sign in with Google',
            body: ko
                ? '할 일, 가계부, 기분 한 줄, 메모를 쓸 수 있어요.'
                : 'This opens tasks, budget, mood and memos.',
          ),
          _Row(
            icon: Icons.add_task_rounded,
            title: ko ? '할 일 추가' : 'Add a task',
            body: ko
                ? '홈 화면 오른쪽 아래 버튼을 누르고, 날짜와 알림 시간을 정하세요.'
                : 'Tap the button at the bottom right of Home, then set a date and reminder.',
          ),
          _Row(
            icon: Icons.tune_rounded,
            title: ko ? '내게 맞게 바꾸기' : 'Make it yours',
            body: ko
                ? '설정에서 테마, 글자 크기, 홈 화면 메뉴를 바꿀 수 있어요.'
                : 'Change the theme, text size and Home menu in Settings.',
          ),
          _Row(
            icon: Icons.save_alt_rounded,
            title: ko ? '기록 백업' : 'Back up your records',
            body: ko
                ? '기록은 이 기기에만 저장돼요. 앱을 지우거나 휴대폰을 바꾸기 전에 백업 파일을 만들어 주세요.'
                : 'Records stay on this device. Make a backup file before uninstalling or changing phones.',
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton(
                onPressed: () => go(const ManualScreen()),
                child: Text(ko ? '사용설명서 전체 보기' : 'Full manual (Korean)'),
              ),
              OutlinedButton(
                onPressed: () => go(const BackupScreen()),
                child: Text(ko ? '기록 백업 열기' : 'Open backup'),
              ),
            ],
          ),
          const SizedBox(height: 28),
          _Heading(ko ? '오류를 발견하셨나요?' : 'Found a problem?'),
          Text(
            keepWords(ko
                ? '어떤 화면에서 무엇을 했을 때 생겼는지 메일로 알려 주세요. 화면 캡처가 있으면 더 빨리 고칠 수 있어요. 앱 버전과 기기 정보는 자동으로 적혀요.'
                : 'Email us which screen you were on and what you did. A screenshot helps us fix it faster. The app version and device are filled in for you.'),
            style: TextStyle(
                fontSize: 14, height: 1.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _report(context),
            icon: const Icon(Icons.mail_outline_rounded),
            label: Text(ko ? '이메일로 오류 제보' : 'Report by email'),
          ),
          const SizedBox(height: 8),
          Text(
            keepWords(ko
                ? '나중에는 홈 화면의 고객지원에서 제보할 수 있어요.'
                : 'Later, you can reach us from Support on Home.'),
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(text,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
      );
}

class _Row extends StatelessWidget {
  const _Row({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(keepWords(body),
                    style: TextStyle(
                        fontSize: 13.5,
                        height: 1.45,
                        color: scheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
