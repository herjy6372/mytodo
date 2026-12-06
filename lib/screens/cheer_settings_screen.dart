import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../data/cheer_repository.dart';
import '../data/notification_repository.dart';
import '../data/profile_repository.dart';
import '../widgets/beta_badge.dart';
import '../widgets/cheer_banner.dart';
import 'login_screen.dart';

/// 설정 → 응원 팀 (Beta).
/// 홈 화면 응원단 애니메이션의 팀을 고르고, 안무 의견과 참고 영상 링크를 보냅니다.
class CheerSettingsScreen extends StatefulWidget {
  const CheerSettingsScreen({super.key});

  @override
  State<CheerSettingsScreen> createState() => _CheerSettingsScreenState();
}

class _CheerSettingsScreenState extends State<CheerSettingsScreen> {
  final _repo = CheerRepository.instance;
  final _message = TextEditingController();
  final _link = TextEditingController();
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _repo.addListener(_onChange);
    // 로그인·로그아웃하면 팀 고르기 가능 여부가 바뀜
    ProfileRepository.instance.addListener(_onChange);
  }

  @override
  void dispose() {
    _repo.removeListener(_onChange);
    ProfileRepository.instance.removeListener(_onChange);
    _message.dispose();
    _link.dispose();
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  /// YouTube 주소만 받음 (비워 두면 통과).
  static bool _isYoutube(String url) {
    if (url.isEmpty) return true;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https') return false;
    final host = uri.host.toLowerCase();
    return host == 'youtu.be' ||
        host == 'youtube.com' ||
        host.endsWith('.youtube.com');
  }

  Future<void> _send() async {
    final user = FirebaseAuth.instance.currentUser;
    final messenger = ScaffoldMessenger.of(context);
    final message = _message.text.trim();
    final link = _link.text.trim();
    if (user == null) return;
    if (message.isEmpty && link.isEmpty) {
      messenger.showSnackBar(
          const SnackBar(content: Text('의견이나 영상 링크를 적어 주세요.')));
      return;
    }
    if (!_isYoutube(link)) {
      messenger.showSnackBar(const SnackBar(
          content: Text('영상 링크는 https://로 시작하는 YouTube 주소만 받을 수 있어요.')));
      return;
    }
    setState(() => _sending = true);
    try {
      final info = await PackageInfo.fromPlatform();
      final team = _repo.activeTeam;
      await FirebaseFirestore.instance.collection('cheer_feedback').add({
        'uid': user.uid,
        'team': team.code,
        'message': message,
        'youtubeUrl': link,
        'appVersion': info.version,
        'createdAt': FieldValue.serverTimestamp(),
      });
      await NotificationRepository.notifyAdmin(
        title: '응원 애니메이션 의견 (${team.label})',
        body: [
          if (message.isNotEmpty) message,
          if (link.isNotEmpty) link,
        ].join('\n'),
        type: 'cheer_feedback',
        extra: {'uid': user.uid, 'team': team.code},
      );
      _message.clear();
      _link.clear();
      if (!mounted) return;
      FocusScope.of(context).unfocus();
      messenger.showSnackBar(
          const SnackBar(content: Text('의견을 보냈어요. 고맙습니다! ⚾')));
    } catch (e) {
      messenger.showSnackBar(
          const SnackBar(content: Text('보내지 못했어요. 잠시 뒤 다시 시도해 주세요.')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final loggedIn = FirebaseAuth.instance.currentUser != null;
    final selected = _repo.activeTeam;
    final isKorea = CheerBanner.countryCode() == 'KR';

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('응원 팀'),
            SizedBox(width: 8),
            BetaBadge(),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // 미리보기
          Container(
            height: 110,
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const CheerBanner(height: 94),
          ),
          const SizedBox(height: 8),
          Text(
            isKorea
                ? '홈 화면 날짜 옆에서 응원단이 움직여요. 팀 응원 영상의 대표 동작을 간단히 옮긴 그림이라 실제 안무와 다를 수 있어요.'
                : '거주 국가가 한국이 아니면 홈 화면에 그 나라 말로 된 응원 메시지가 나와요.',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          const Text('응원하는 팀',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          if (!loggedIn) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 20, color: scheme.onPrimaryContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '로그인하면 응원 팀을 고를 수 있어요. 지금은 응원봉 관중이 나와요.',
                      style: TextStyle(
                          fontSize: 13, color: scheme.onPrimaryContainer),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    ),
                    child: const Text('로그인'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          // 팀 없음 (응원봉 관중)
          Align(
            alignment: Alignment.centerLeft,
            child: ChoiceChip(
              label: const Text('없음 · 응원봉 관중'),
              selected: selected == CheerTeam.none,
              avatar: const Icon(Icons.highlight_rounded, size: 18),
              onSelected:
                  loggedIn ? (_) => _repo.setTeam(CheerTeam.none) : null,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in CheerTeam.values)
                if (t != CheerTeam.none)
                  ChoiceChip(
                    label: Text(t.label),
                    selected: t == selected,
                    avatar: CircleAvatar(backgroundColor: t.primary, radius: 7),
                    onSelected: loggedIn ? (_) => _repo.setTeam(t) : null,
                  ),
            ],
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              const Text('의견 보내기',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              const BetaBadge(compact: true),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '안무가 우리 팀과 다르거나 더 나은 응원이 있으면 알려 주세요. '
            '참고할 YouTube 영상 링크를 함께 보내 주시면 다음 업데이트에 반영할게요.',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _message,
            enabled: loggedIn && !_sending,
            maxLength: 500,
            maxLines: 4,
            minLines: 2,
            decoration: InputDecoration(
              labelText: '의견 (${selected.label})',
              hintText: '예) 두 팔을 머리 위로 더 높이 흔들어요',
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _link,
            enabled: loggedIn && !_sending,
            maxLength: 300,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: '참고 영상 링크 (선택)',
              hintText: 'https://youtube.com/shorts/...',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton.icon(
            onPressed: loggedIn && !_sending ? _send : null,
            icon: _sending
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send_rounded),
            label: Text(loggedIn ? '의견 보내기' : '로그인하면 의견을 보낼 수 있어요'),
          ),
        ],
      ),
    );
  }
}
