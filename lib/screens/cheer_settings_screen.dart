import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../data/cheer_repository.dart';
import '../data/profile_repository.dart';
import '../widgets/beta_badge.dart';
import '../widgets/cheer_banner.dart';
import 'login_screen.dart';

/// 설정 → 응원 팀 (Beta).
/// 홈 화면 응원단 애니메이션의 팀을 고릅니다.
class CheerSettingsScreen extends StatefulWidget {
  const CheerSettingsScreen({super.key});

  @override
  State<CheerSettingsScreen> createState() => _CheerSettingsScreenState();
}

class _CheerSettingsScreenState extends State<CheerSettingsScreen> {
  final _repo = CheerRepository.instance;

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
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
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
        ],
      ),
    );
  }
}
