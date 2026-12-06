import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/cheer_repository.dart';
import '../data/language_repository.dart';
import '../data/profile_repository.dart';

/// 홈 화면 제목 옆 응원 영역.
///
/// - 한국 사용자: 고른 KBO 팀 색의 응원단 2D 애니메이션 (팀 없음 → 응원봉 관중)
/// - 다른 나라 사용자: 그 나라 말로 된 한 줄 응원 메시지
///
/// 나라는 프로필의 거주 국가를 먼저 보고, 없으면(로그인 전 등) 앱 언어로 정합니다.
class CheerBanner extends StatelessWidget {
  const CheerBanner({super.key, this.height = 64});

  final double height;

  /// 거주 국가 코드. 프로필에 없으면 앱 언어로 추정.
  static String countryCode() {
    final c = ProfileRepository.instance.profile?.countryCode;
    if (c != null && c.isNotEmpty) return c;
    return switch (LanguageRepository.instance.language) {
      AppLanguage.korean => 'KR',
      AppLanguage.japanese => 'JP',
      AppLanguage.filipino => 'PH',
      AppLanguage.vietnamese => 'VN',
      AppLanguage.english => 'US',
    };
  }

  /// 나라별 한 줄 응원 메시지 (한국 제외).
  static String messageFor(String country) => switch (country) {
        'JP' => '今日もいっしょにがんばろう！📣',
        'PH' => 'Kaya mo ’yan ngayong araw! 🎉',
        'VN' => 'Hôm nay cùng cố lên nhé! 📣',
        _ => 'You’ve got this today! 🎉',
      };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        CheerRepository.instance,
        ProfileRepository.instance,
        LanguageRepository.instance,
      ]),
      builder: (context, _) {
        final country = countryCode();
        if (country != 'KR') {
          final scheme = Theme.of(context).colorScheme;
          return SizedBox(
            height: height,
            child: Align(
              alignment: Alignment.bottomRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.bottomRight,
                child: Text(
                  messageFor(country),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
          );
        }
        final team = CheerRepository.instance.activeTeam;
        return Semantics(
          label: team == CheerTeam.none
              ? '응원봉을 든 응원단 애니메이션'
              : '${team.label} 응원단 애니메이션',
          child: SizedBox(
            height: height,
            child: CheerAnimation(team: team),
          ),
        );
      },
    );
  }
}

/// 응원단 애니메이션 (반복). 기기 설정에서 애니메이션 줄이기를 켜면 멈춘 그림.
class CheerAnimation extends StatefulWidget {
  const CheerAnimation({super.key, required this.team});

  final CheerTeam team;

  @override
  State<CheerAnimation> createState() => _CheerAnimationState();
}

class _CheerAnimationState extends State<CheerAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c
        ..stop()
        ..value = 0.25;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: CustomPaint(
        painter: CheerPainter(
          team: widget.team,
          progress: _c,
          isDark: isDark,
        ),
        size: Size.infinite,
      ),
    );
  }
}

/// 팔 하나: 팔꿈치와 손 위치.
typedef _Arm = ({Offset elbow, Offset hand});

_Arm _lerpArm(_Arm a, _Arm b, double t) => (
      elbow: Offset.lerp(a.elbow, b.elbow, t)!,
      hand: Offset.lerp(a.hand, b.hand, t)!,
    );

/// 0→1 부드럽게
double _ease(double x) {
  final t = x.clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

/// [from]~[to] 구간에서 0→1→0 으로 올라갔다 내려오는 값 (가장자리 [edge] 만큼 부드럽게)
double _pulse(double p, double from, double to, [double edge = 0.08]) {
  if (p < from || p > to) return 0;
  return math.min(_ease((p - from) / edge), _ease((to - p) / edge));
}

/// 응원단을 그리는 페인터. [progress] 는 0~1 을 반복합니다.
///
/// 팀마다 응원 영상의 대표 동작을 4박자 한 마디로 줄여 그립니다.
class CheerPainter extends CustomPainter {
  CheerPainter({
    required this.team,
    required this.progress,
    required this.isDark,
  }) : super(repaint: progress);

  final CheerTeam team;
  final Animation<double> progress;
  final bool isDark;

  static const _skin = Color(0xFFF6CFA8);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    // 머리 위로 든 응원 도구까지 들어가도록 사람 키를 영역 높이의 0.72 로
    final h = size.height * 0.72;
    // 사람 한 명 폭 ≈ 키의 0.6, 3~7명
    final count = (size.width / (h * 0.6)).floor().clamp(3, 7);
    final gap = size.width / count;
    // 치어리더 안무는 다 같이 맞춰서, 관중 응원봉만 파도타기처럼 조금씩 어긋나게
    final wave = team.move == CheerMove.lightStick ? 0.08 : 0.0;
    for (var i = 0; i < count; i++) {
      final cx = gap * (i + 0.5);
      // 뒷줄(홀수)은 조금 작고 위에
      final back = i.isOdd;
      final scale = back ? 0.86 : 1.0;
      final p = (progress.value + i * wave) % 1.0;
      _drawFan(canvas, Offset(cx, size.height - (back ? h * 0.06 : 1)),
          h * scale, p, i);
    }
  }

  void _drawFan(Canvas canvas, Offset ground, double h, double p, int index) {
    final s = math.sin(2 * math.pi * p);
    final s2 = math.sin(4 * math.pi * p);
    final bounce = (0.5 - 0.5 * math.cos(4 * math.pi * p)); // 박자마다 0→1→0
    final move = team.move;
    // 앞 절반/뒤 절반에 쓰는 쪽 (1 = 오른쪽, -1 = 왼쪽), 바뀔 때는 부드럽게
    final half = p < 0.5 ? 1 : -1;
    final swap = _ease((p % 0.5) / 0.12); // 반 마디 시작에서 0→1

    // ── 몸 위치 ─────────────────────────────────────────
    var dx = 0.0;
    var dy = 0.0;
    var spread = h * 0.05; // 다리 벌림
    var lift = 0; // 무릎 드는 다리 (0 = 없음)
    switch (move) {
      case CheerMove.lightStick:
        dx = h * 0.025 * s;
      case CheerMove.pomPomStep:
        // 옆으로 한 발씩 스텝
        dx = h * 0.05 * math.sin(2 * math.pi * p);
        spread = h * 0.08;
        dy = -h * 0.02 * bounce;
      case CheerMove.wingFlap:
        // 깡충 뛰며 무릎을 번갈아 들기
        lift = half;
        dy = -h * 0.04 * bounce;
      case CheerMove.thunderStick:
        spread = h * 0.1;
        dy = h * 0.025 * bounce; // 무릎 굽혔다 펴기
      case CheerMove.helloWave:
        dx = h * 0.03 * s;
      case CheerMove.pointOut:
        dx = h * 0.035 * half * swap;
        spread = h * 0.07;
      case CheerMove.pomPomAkimbo:
        dy = -h * 0.02 * bounce;
      case CheerMove.armUpHip:
        spread = h * 0.1;
        dy = h * 0.02 * bounce;
      case CheerMove.discoPoint:
        spread = h * 0.08;
        dy = h * 0.035 * bounce;
      case CheerMove.thumbsUp:
        dx = h * 0.02 * half * swap;
        spread = h * 0.06;
      case CheerMove.batSticks:
        spread = h * 0.1;
        dy = h * 0.02 * bounce;
    }

    final headR = h * 0.1;
    final hip = Offset(ground.dx + dx, ground.dy - h * 0.25 + dy);
    final shoulder = Offset(hip.dx, hip.dy - h * 0.25);
    final headC = Offset(shoulder.dx, shoulder.dy - headR * 1.15);
    final armLen = h * 0.22;
    final limbW = math.max(2.0, h * 0.055);

    final legPaint = Paint()
      ..color = isDark ? const Color(0xFFB9B4C7) : const Color(0xFF4A4458)
      ..strokeWidth = limbW
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    final armPaint = Paint()
      ..color = team.primary
      ..strokeWidth = limbW
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;

    // ── 다리 ─────────────────────────────────────────────
    for (final side in const [-1, 1]) {
      final top = hip.translate(side * h * 0.03, 0);
      if (lift == side) {
        // 무릎을 앞으로 들어 올린 다리 (정면에서 보면 짧아 보임)
        final up = bounce;
        final knee = Offset(top.dx + side * h * 0.05, top.dy + h * (0.13 - 0.07 * up));
        final foot = Offset(knee.dx - side * h * 0.02, knee.dy + h * (0.13 - 0.03 * up));
        canvas.drawPath(
            Path()
              ..moveTo(top.dx, top.dy)
              ..lineTo(knee.dx, knee.dy)
              ..lineTo(foot.dx, foot.dy),
            legPaint);
      } else {
        final footY = ground.dy + math.min(0.0, dy) * 0.6;
        final foot = Offset(hip.dx + side * spread, footY);
        // 무릎 반동이 있으면 바깥으로 살짝 굽힘
        final knee = Offset.lerp(top, foot, 0.5)! +
            Offset(side * math.max(0.0, dy) * 0.8, 0);
        canvas.drawPath(
            Path()
              ..moveTo(top.dx, top.dy)
              ..lineTo(knee.dx, knee.dy)
              ..lineTo(foot.dx, foot.dy),
            legPaint);
      }
    }

    // ── 팔 ──────────────────────────────────────────────
    final lSh = shoulder.translate(-h * 0.07, h * 0.02);
    final rSh = shoulder.translate(h * 0.07, h * 0.02);
    Offset sh(int side) => side < 0 ? lSh : rSh;

    // 쭉 뻗은 팔 (angle 0 = 아래, π = 위)
    _Arm straight(int side, double angle) {
      final o = sh(side);
      final hand = o + Offset(side * math.sin(angle) * armLen, math.cos(angle) * armLen);
      final mid = Offset.lerp(o, hand, 0.5)!;
      return (elbow: mid + Offset(side * armLen * 0.08, armLen * 0.03), hand: hand);
    }

    // 허리에 손 짚기
    _Arm onHip(int side) => (
          elbow: sh(side) + Offset(side * h * 0.14, h * 0.1),
          hand: Offset(hip.dx + side * h * 0.09, hip.dy - h * 0.03),
        );

    // 가슴 앞 (팔꿈치는 옆으로)
    _Arm chest(int side, [double raise = 0]) => (
          elbow: sh(side) + Offset(side * h * 0.15, h * (0.12 - 0.05 * raise)),
          hand: Offset(shoulder.dx + side * h * 0.05, shoulder.dy + h * (0.08 - 0.06 * raise)),
        );

    // 얼굴 옆으로 든 손
    _Arm byFace(int side) => (
          elbow: sh(side) + Offset(side * h * 0.13, h * 0.11),
          hand: Offset(headC.dx + side * h * 0.15, headC.dy + h * 0.02),
        );

    // 허리 앞을 가로지르는 팔
    _Arm across(int side) => (
          elbow: sh(side) + Offset(side * h * 0.09, h * 0.15),
          hand: Offset(shoulder.dx - side * h * 0.06, hip.dy - h * 0.07),
        );

    // 엄지 척: 팔꿈치는 어깨 높이 옆, 손은 머리 위
    _Arm thumb(int side, double pump) => (
          elbow: sh(side) + Offset(side * h * 0.15, -h * 0.03),
          hand: Offset(headC.dx + side * h * 0.1, headC.dy - h * (0.1 + 0.04 * pump)),
        );

    late _Arm l, r;
    switch (move) {
      case CheerMove.lightStick:
        l = straight(-1, 2.3 + 0.35 * s);
        r = straight(1, 2.3 - 0.35 * s);
      case CheerMove.pomPomStep:
        // 1·2박 가슴 앞에서 밀기("가자 가자"), 3·4박 한 팔 위로 쭉("가자!")
        final reach = _pulse(p, 0.5, 1.0, 0.1);
        final push = p < 0.5 ? bounce : 0.0;
        l = chest(-1, push);
        r = _lerpArm(chest(1, push), straight(1, math.pi - 0.3), reach);
      case CheerMove.wingFlap:
        // 주먹을 가슴 앞에 두고 팔꿈치로 날갯짓
        final flap = 0.5 + 0.5 * s2;
        l = (
          elbow: lSh + Offset(-h * 0.16, h * (0.1 - 0.1 * flap)),
          hand: Offset(shoulder.dx - h * 0.035, shoulder.dy + h * 0.06),
        );
        r = (
          elbow: rSh + Offset(h * 0.16, h * (0.1 - 0.1 * flap)),
          hand: Offset(shoulder.dx + h * 0.035, shoulder.dy + h * 0.06),
        );
      case CheerMove.thunderStick:
        // V자로 벌렸다가 머리 위에서 맞부딪침 (박자마다)
        final a = 2.45 + 0.5 * bounce;
        l = straight(-1, a);
        r = straight(1, a);
      case CheerMove.helloWave:
        final waving = half; // 앞 절반 오른손, 뒤 절반 왼손
        final upArm = byFace(waving);
        final wiggle = Offset(h * 0.025 * math.sin(8 * math.pi * p), 0);
        final up = (elbow: upArm.elbow, hand: upArm.hand + wiggle);
        final down = across(-waving);
        if (waving > 0) {
          r = _lerpArm(across(1), up, swap);
          l = _lerpArm(byFace(-1), down, swap);
        } else {
          l = _lerpArm(across(-1), up, swap);
          r = _lerpArm(byFace(1), down, swap);
        }
      case CheerMove.pointOut:
        final point = math.pi / 2 + 0.15 + 0.1 * bounce;
        if (half > 0) {
          r = _lerpArm(onHip(1), straight(1, point), swap);
          l = _lerpArm(straight(-1, point), onHip(-1), swap);
        } else {
          l = _lerpArm(onHip(-1), straight(-1, point), swap);
          r = _lerpArm(straight(1, point), onHip(1), swap);
        }
      case CheerMove.pomPomAkimbo:
        // 1·2박 허리에 짚고, 3박 오른쪽 위로, 4박 왼쪽 위로
        final rUp = _pulse(p, 0.5, 0.78);
        final lUp = _pulse(p, 0.72, 1.0);
        r = _lerpArm(onHip(1), straight(1, math.pi - 0.35), rUp);
        l = _lerpArm(onHip(-1), straight(-1, math.pi - 0.35), lUp);
      case CheerMove.armUpHip:
        final up = math.pi - 0.5 + 0.08 * bounce;
        if (half > 0) {
          r = _lerpArm(onHip(1), straight(1, up), swap);
          l = _lerpArm(straight(-1, up), onHip(-1), swap);
        } else {
          l = _lerpArm(onHip(-1), straight(-1, up), swap);
          r = _lerpArm(straight(1, up), onHip(1), swap);
        }
      case CheerMove.discoPoint:
        // 위 대각선 ↔ 아래 대각선 가리키기, 반 마디마다 바꿈
        final hi = math.pi - 0.55;
        const lo = 0.55;
        final t = half > 0 ? swap : 1 - swap;
        r = _lerpArm(straight(1, lo), straight(1, hi), t);
        l = _lerpArm(straight(-1, hi), straight(-1, lo), t);
      case CheerMove.thumbsUp:
        final pump = bounce;
        if (half > 0) {
          r = _lerpArm(onHip(1), thumb(1, pump), swap);
          l = _lerpArm(thumb(-1, 0), onHip(-1), swap);
        } else {
          l = _lerpArm(onHip(-1), thumb(-1, pump), swap);
          r = _lerpArm(thumb(1, 0), onHip(1), swap);
        }
      case CheerMove.batSticks:
        // 가슴 앞에서 한쪽씩 위로 쭉
        final rUp = math.max(0.0, s);
        final lUp = math.max(0.0, -s);
        r = _lerpArm(chest(1), straight(1, 2.5), rUp);
        l = _lerpArm(chest(-1), straight(-1, 2.5), lUp);
    }

    void drawArm(Offset o, _Arm a) => canvas.drawPath(
        Path()
          ..moveTo(o.dx, o.dy)
          ..lineTo(a.elbow.dx, a.elbow.dy)
          ..lineTo(a.hand.dx, a.hand.dy),
        armPaint);

    // ── 몸통 (유니폼) ────────────────────────────────────
    final torso = RRect.fromRectAndRadius(
      Rect.fromLTRB(shoulder.dx - h * 0.09, shoulder.dy,
          shoulder.dx + h * 0.09, hip.dy + h * 0.02),
      Radius.circular(h * 0.05),
    );
    // 허리·가슴 앞 팔은 몸통 위에 보여야 해서 몸통을 먼저
    canvas.drawRRect(torso, Paint()..color = team.primary);
    canvas.drawRect(
      Rect.fromLTRB(torso.left, shoulder.dy + h * 0.09, torso.right,
          shoulder.dy + h * 0.12),
      Paint()..color = team.accent.withValues(alpha: 0.9),
    );
    // 몸통 앞을 지나는 팔은 테두리를 둘러 구분
    final outline = Paint()
      ..color = isDark ? const Color(0xFF1C1B22) : Colors.white
      ..strokeWidth = limbW + math.max(1.0, h * 0.02)
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    for (final (o, a) in [(lSh, l), (rSh, r)]) {
      if ((a.hand.dx - shoulder.dx).abs() < h * 0.09 &&
          a.hand.dy > shoulder.dy) {
        canvas.drawPath(
            Path()
              ..moveTo(a.elbow.dx, a.elbow.dy)
              ..lineTo(a.hand.dx, a.hand.dy),
            outline);
      }
      drawArm(o, a);
    }

    // ── 머리 + 모자 ─────────────────────────────────────
    canvas.drawCircle(headC, headR, Paint()..color = _skin);
    final capColor =
        team == CheerTeam.none ? const Color(0xFF3B3355) : team.primary;
    final capRect = Rect.fromCircle(center: headC, radius: headR * 1.04);
    canvas.drawArc(capRect, math.pi, math.pi, true, Paint()..color = capColor);
    canvas.drawLine(
      Offset(headC.dx, headC.dy - headR * 0.05),
      Offset(headC.dx + headR * 1.45, headC.dy - headR * 0.05),
      Paint()
        ..color = capColor
        ..strokeWidth = math.max(1.5, h * 0.03)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      Rect.fromCenter(
          center: headC.translate(0, headR * 0.3),
          width: headR * 0.9,
          height: headR * 0.6),
      0.2,
      math.pi - 0.4,
      false,
      Paint()
        ..color = const Color(0xFF6B3A2A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, h * 0.018),
    );

    // ── 손·소품 ──────────────────────────────────────────
    final handPaint = Paint()..color = _skin;
    void hands() {
      canvas.drawCircle(l.hand, limbW * 0.8, handPaint);
      canvas.drawCircle(r.hand, limbW * 0.8, handPaint);
    }

    switch (move) {
      case CheerMove.lightStick:
        _stick(canvas, l, h * 0.2, _lightColor(index), glow: true);
        _stick(canvas, r, h * 0.2, _lightColor(index + 1), glow: true);
      case CheerMove.pomPomStep:
      case CheerMove.pomPomAkimbo:
        _pom(canvas, l.hand, p, h);
        _pom(canvas, r.hand, p + 0.5, h);
      case CheerMove.wingFlap:
        hands();
      case CheerMove.thunderStick:
        _stick(canvas, l, h * 0.24, team.accent, width: h * 0.075);
        _stick(canvas, r, h * 0.24, team.accent, width: h * 0.075);
        hands();
        if (bounce > 0.92) {
          _sparks(canvas, Offset(shoulder.dx, math.min(l.hand.dy, r.hand.dy) - h * 0.2), h);
        }
      case CheerMove.helloWave:
        hands();
        // 흔드는 손은 손가락을 펼친 손바닥
        final up = l.hand.dy < r.hand.dy ? l.hand : r.hand;
        _palm(canvas, up, h);
      case CheerMove.pointOut:
      case CheerMove.armUpHip:
      case CheerMove.discoPoint:
        hands();
        _finger(canvas, l, h);
        _finger(canvas, r, h);
      case CheerMove.thumbsUp:
        hands();
        final up = l.hand.dy < r.hand.dy ? l.hand : r.hand;
        canvas.drawLine(
          up,
          up.translate(0, -h * 0.07),
          Paint()
            ..color = _skin
            ..strokeWidth = math.max(1.8, h * 0.035)
            ..strokeCap = StrokeCap.round,
        );
      case CheerMove.batSticks:
        _bat(canvas, l.hand, -1, h);
        _bat(canvas, r.hand, 1, h);
        hands();
    }
  }

  static Color _lightColor(int i) {
    const colors = [
      Color(0xFFFFD43B),
      Color(0xFF63E6BE),
      Color(0xFFFF8787),
      Color(0xFF74C0FC),
      Color(0xFFDA77F2),
    ];
    return colors[i % colors.length];
  }

  /// 팔 방향(팔꿈치→손)으로 이어지는 막대 (응원봉·막대풍선)
  void _stick(Canvas canvas, _Arm arm, double len, Color color,
      {bool glow = false, double? width}) {
    final d = arm.hand - arm.elbow;
    if (d.distance == 0) return;
    final tip = arm.hand + d / d.distance * len;
    final w = width ?? math.max(2.0, len * 0.25);
    if (glow) {
      canvas.drawLine(
        arm.hand,
        tip,
        Paint()
          ..color = color.withValues(alpha: 0.35)
          ..strokeWidth = w * 2.4
          ..strokeCap = StrokeCap.round
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, len * 0.2),
      );
    }
    canvas.drawLine(
      arm.hand,
      tip,
      Paint()
        ..color = color
        ..strokeWidth = math.max(2.0, w)
        ..strokeCap = StrokeCap.round,
    );
  }

  /// 손에 쥔 응원 방망이 (위쪽으로 조금 바깥을 향함)
  void _bat(Canvas canvas, Offset hand, int side, double h) {
    final dir = Offset(side * 0.3, -1);
    final unit = dir / dir.distance;
    final tip = hand + unit * (h * 0.24);
    final grip = hand - unit * (h * 0.04);
    canvas.drawLine(
      grip,
      tip,
      Paint()
        ..color = team.accent
        ..strokeWidth = math.max(2.5, h * 0.06)
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawLine(
      grip,
      hand + unit * (h * 0.03),
      Paint()
        ..color = Colors.white
        ..strokeWidth = math.max(2.5, h * 0.06)
        ..strokeCap = StrokeCap.round,
    );
  }

  /// 가리키는 손가락 (팔 방향으로 짧게)
  void _finger(Canvas canvas, _Arm arm, double h) {
    final d = arm.hand - arm.elbow;
    if (d.distance == 0) return;
    // 허리에 짚은 손은 손가락 없이
    if (d.dy > 0 && d.dx.abs() < d.distance * 0.75) return;
    canvas.drawLine(
      arm.hand,
      arm.hand + d / d.distance * (h * 0.06),
      Paint()
        ..color = _skin
        ..strokeWidth = math.max(1.4, h * 0.025)
        ..strokeCap = StrokeCap.round,
    );
  }

  /// 펼친 손바닥
  void _palm(Canvas canvas, Offset hand, double h) {
    final paint = Paint()
      ..color = _skin
      ..strokeWidth = math.max(1.2, h * 0.02)
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 4; k++) {
      final a = -math.pi / 2 + (k - 1.5) * 0.4;
      canvas.drawLine(hand,
          hand + Offset(math.cos(a), math.sin(a)) * (h * 0.06), paint);
    }
  }

  void _pom(Canvas canvas, Offset hand, double p, double h) {
    final shake = math.sin(2 * math.pi * p * 2) * 0.35;
    const n = 11;
    for (var k = 0; k < n; k++) {
      final a = -math.pi / 2 + (k - (n - 1) / 2) * 0.55 + shake;
      final len = h * (0.08 + 0.03 * ((k * 7) % 3));
      // LG 는 은색 + 빨간색 수술
      final color = team == CheerTeam.lg && k.isOdd
          ? team.primary
          : team.accent;
      canvas.drawLine(
        hand,
        hand + Offset(math.cos(a) * len, math.sin(a) * len),
        Paint()
          ..color = color
          ..strokeWidth = math.max(1.4, h * 0.026)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  void _sparks(Canvas canvas, Offset c, double h) {
    final paint = Paint()
      ..color = const Color(0xFFFFC53D)
      ..strokeWidth = math.max(1.2, h * 0.025)
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 5; k++) {
      final a = -math.pi / 2 + (k - 2) * 0.55;
      final o = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + o * (h * 0.05), c + o * (h * 0.1), paint);
    }
  }

  @override
  bool shouldRepaint(CheerPainter old) =>
      old.team != team || old.isDark != isDark || old.progress != progress;
}
