import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 홈 화면 응원 애니메이션의 동작 종류. 팀마다 하나씩 씁니다.
///
/// 각 팀이 보내 준 응원 영상(쇼츠)의 대표 동작을 단순하게 옮긴 것입니다.
enum CheerMove {
  /// 응원봉을 좌우로 흔듦 (응원 팀 없음)
  lightStick,

  /// 삼성 '가자가자 안타송': 수술을 가슴 앞에서 두 번 밀고, 한 팔을 위로 뻗으며 옆으로 스텝
  pomPomStep,

  /// 한화 안타송: 팔꿈치를 옆으로 벌리고 날갯짓, 무릎을 번갈아 들어 올림
  wingFlap,

  /// KIA: 노란 막대풍선을 V자로 들어 머리 위에서 맞부딪침
  thunderStick,

  /// KT 아웃송: 얼굴 옆에서 손을 흔들고 다른 손은 허리 앞으로, 좌우 번갈아
  helloWave,

  /// 두산: 한 손은 허리에, 다른 팔을 옆으로 쭉 뻗어 가리킴, 좌우 번갈아
  pointOut,

  /// LG: 수술을 허리에 짚었다가 한쪽씩 머리 위로 흔듦
  pomPomAkimbo,

  /// 롯데: 한 팔을 대각선 위로 쭉 뻗고 다른 손은 허리, 좌우 번갈아
  armUpHip,

  /// SSG: 한 손은 위, 한 손은 아래 대각선으로 가리키며 무릎 반동
  discoPoint,

  /// 키움 안타송: 엄지를 머리 위로 들어 "짱", 다른 손은 허리
  thumbsUp,

  /// NC: 하늘색 응원 방망이 두 개를 가슴 앞에서 번갈아 들어 올림
  batSticks,
}

/// 응원 팀. [none] 은 "없음".
///
/// 색은 팀의 대표 색을 참고한 것이고, 로고·마스코트·응원가는 쓰지 않습니다.
/// [accent] 는 줄무늬와 응원 도구(수술·막대풍선·방망이) 색입니다.
enum CheerTeam {
  none('NONE', '없음', Color(0xFF8E7CF0), Color(0xFFFFD43B), CheerMove.lightStick),
  samsung('SAMSUNG', '삼성', Color(0xFF074CA1), Color(0xFF6FC3FF), CheerMove.pomPomStep),
  hanwha('HANWHA', '한화', Color(0xFFFF6600), Color(0xFF231F20), CheerMove.wingFlap),
  kia('KIA', 'KIA', Color(0xFFEA0029), Color(0xFFFFD400), CheerMove.thunderStick),
  kt('KT', 'KT', Color(0xFF231F20), Color(0xFFED1C24), CheerMove.helloWave),
  doosan('DOOSAN', '두산', Color(0xFF131230), Color(0xFFED1C24), CheerMove.pointOut),
  lg('LG', 'LG', Color(0xFFC30452), Color(0xFFC9CED6), CheerMove.pomPomAkimbo),
  lotte('LOTTE', '롯데', Color(0xFF041E42), Color(0xFFE3183C), CheerMove.armUpHip),
  ssg('SSG', 'SSG', Color(0xFFCE0E2D), Color(0xFFFFB81C), CheerMove.discoPoint),
  kiwoom('KIWOOM', '키움', Color(0xFF570514), Color(0xFFB07F4A), CheerMove.thumbsUp),
  nc('NC', 'NC', Color(0xFF315288), Color(0xFF5FE0D3), CheerMove.batSticks);

  const CheerTeam(this.code, this.label, this.primary, this.accent, this.move);

  final String code;
  final String label;

  /// 유니폼 색
  final Color primary;

  /// 소품·포인트 색
  final Color accent;
  final CheerMove move;

  static CheerTeam fromCode(String? code) {
    for (final t in CheerTeam.values) {
      if (t.code == code) return t;
    }
    return CheerTeam.none;
  }
}

/// 응원 팀 설정 (기기에 저장).
class CheerRepository extends ChangeNotifier {
  CheerRepository._();
  static final CheerRepository instance = CheerRepository._();

  static const key = 'cheer_team_v1';

  CheerTeam _team = CheerTeam.none;
  CheerTeam get team => _team;

  /// 홈 화면에 실제로 보일 팀. 팀 고르기는 로그인한 사용자만 쓸 수 있어서,
  /// 로그아웃 상태면 저장된 팀과 상관없이 "없음"(응원봉)으로 보입니다.
  CheerTeam get activeTeam =>
      FirebaseAuth.instance.currentUser == null ? CheerTeam.none : _team;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _team = CheerTeam.fromCode(prefs.getString(key));
    notifyListeners();
  }

  Future<void> setTeam(CheerTeam team) async {
    if (team == _team) return;
    _team = team;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, team.code);
  }
}
