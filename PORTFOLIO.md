# ✅ 나의 할 일 — 올인원 라이프 관리 앱
> **개발 기간:** 2026.04 ~ 진행중 (개인 프로젝트, 1인 개발)
> **플랫폼:** Android ([Google Play 정식 출시](https://play.google.com/store/apps/details?id=com.terablack.mytodo)) / iOS (출시 전)
> **패키지명:** com.terablack.mytodo
> **현재 버전:** 1.7.0+50 (2026년 12월 9일 Google Play 정식 출시)

---

## 💡 1. 프로젝트 소개

**"나의 할 일"** 은 할 일 관리를 중심으로 캘린더·가계부·기분 기록·타이머·세계시각까지 하나의 앱에서 관리하는 **올인원 라이프 관리 Flutter 앱**입니다.

기능이 늘어날수록 "누가 어떤 기능까지 쓸 수 있는가"를 명확히 관리할 필요가 있다고 판단해, 관리자·베타·프로·학생·일반 5단계로 나뉜 등급별 접근 권한(RBAC) 구조를 처음부터 설계에 포함시켰습니다.

---

## 📸 화면

| 홈 | 홈 메뉴 | 할 일 목록 |
|:---:|:---:|:---:|
| <img src="docs/screenshots/home.png" width="220" alt="홈 화면"> | <img src="docs/screenshots/home_menu.png" width="220" alt="홈 메뉴"> | <img src="docs/screenshots/todo_list.png" width="220" alt="할 일 목록"> |

| 캘린더 | 통계 | 기분 한 줄 |
|:---:|:---:|:---:|
| <img src="docs/screenshots/calendar.png" width="220" alt="날짜형 목록"> | <img src="docs/screenshots/graph.png" width="220" alt="그래프형 목록"> | <img src="docs/screenshots/mood.png" width="220" alt="기분 한 줄"> |

| 가계부 | 알람 | 고양이 테마 |
|:---:|:---:|:---:|
| <img src="docs/screenshots/ledger.png" width="220" alt="가계부"> | <img src="docs/screenshots/alarm.png" width="220" alt="알람 화면"> | <img src="docs/screenshots/theme_cat.png" width="220" alt="고양이 테마"> |

---

## 🛠 2. 사용 기술 및 개발 환경 (Tech Stack)

| 분류 | 기술 |
|------|------|
| **언어** | Dart |
| **프레임워크** | Flutter |
| **로컬 저장** | SharedPreferences |
| **인증** | Firebase Auth, Google Sign-In |
| **데이터베이스** | Cloud Firestore |
| **로컬 알림** | flutter_local_notifications, timezone |
| **캘린더/그래프** | table_calendar, fl_chart |
| **네트워크** | http (한국 공휴일 API) |
| **공휴일 데이터** | holiday_jp(오프라인), 자체 한국 공휴일 서비스 |
| **앱 정보** | package_info_plus, device_info_plus |
| **배포 (Android)** | Google Play Store (AAB, Release Signing) |
| **버전 관리** | Git |
| **개발 환경** | macOS, VS Code, Android Studio |

---

## 🌟 3. 핵심 기능 및 구현 내용

### 🔑 주요 기능

- **할 일 관리**
  - 목록·캘린더 뷰(table_calendar), 카테고리·메모·장소 태깅
  - 주간 요약(Weekly Summary) 화면으로 완료율 시각화

- **가계부**
  - 수입/지출 기록 및 fl_chart 기반 그래프 통계

- **기분 기록**
  - 날짜별 기분 로그 기록·조회

- **타이머 · 세계시각**
  - 집중 타이머, 여러 도시 동시 시각 조회

- **알람 · 메모**
  - 아침 깨우기·잘 때·일반 알람, 1분간 울리는 알람 화면과 1·5·10·30분 다시 울림
  - 색상·고정 기능이 있는 메모

- **홈 화면 위젯 (Android / iOS)**
  - 할 일 체크, 일별·연간 완료 현황, 기분·가계부·메모·타이머·세계시각 위젯 9종

- **알림 · 공휴일**
  - 로컬 푸시(일일 알림), 한국/일본 공휴일 자동 반영

- **다국어 · 테마**
  - 한국어/영어/일본어/필리핀어/베트남어 지원
  - 시스템(라이트/다크) 테마와 고양이·강아지·기린·커피 테마

- **보기 편하게 (접근성)**
  - 큰 글씨 모드(기본·크게·아주 크게) — 휴대폰 글꼴 크기에 곱해 적용, 크게 이상이면 버튼·카드 테두리를 진하게
  - 홈 화면 메뉴 켜고 끄기·순서 바꾸기

- **삭제 되돌리기 · 백업 파일**
  - 할 일·메모·가계부·기분 기록 삭제 후 6초간 "되돌리기"
  - 기록·설정을 JSON 백업 파일로 내보내고(공유 시트) 불러오기 — 모든 등급이 기기를 바꿀 때 사용

- **보호자 동의 (만 14세 미만)**
  - 학생(Student) 등급 대상 보호자 동의 플로우(`parent_consent`)

### 🔒 5단계 RBAC 권한 시스템

| 등급 | 이용 가능 기능 |
|------|----------------|
| 비로그인 | 고객지원·알람·설정만 (기능 메뉴와 타이머 위젯은 로그인 필요) |
| Normal | 할 일·그래프·기분·가계부·타이머·세계시각·알람·메모·테마·언어 |
| Student | Normal과 동일 (만 14세 미만, Beta·Pro 부여 불가) |
| Pro | Normal과 동일 (1.6.1부터 기분·가계부·테마를 모든 등급에 개방) |
| Beta | Normal과 동일, 광고 없음 (클라우드 동기화는 1.7.0에서 종료) |
| Admin | 모든 기능 + 공지 작성·회원 등급 관리 |

---

## 🪵 4. 아키텍처 및 시스템 구조

```
lib/
├── main.dart                        # 앱 진입점, Firebase 초기화
├── config/api_keys.dart
├── models/
│   ├── todo.dart / ledger.dart / mood.dart
│   ├── user_profile.dart            # UserRole enum — 등급별 기능 접근 getter
│   ├── announcement.dart
│   └── parent_consent.dart
├── data/                            # 도메인별 Repository (Todo/Ledger/Mood/Profile/
│   ├── todo_repository.dart         # Theme/Language/WorldClock/Notification/
│   ├── ledger_repository.dart       # Announcement/ParentConsent/Auth)
│   ├── mood_repository.dart
│   ├── profile_repository.dart
│   ├── auth_repository.dart
│   └── ...
├── services/
│   ├── ad_service.dart              # 광고 동의·배너·보상형 광고
│   ├── backup_service.dart          # JSON 백업 파일
│   ├── notification_service.dart / daily_notification_service.dart
│   ├── korean_holiday_service.dart / japanese_holiday_service.dart
│   └── permission_service.dart
├── screens/                         # 23개 화면 (할일/캘린더/가계부/기분/타이머/
│                                     #  세계시각/설정/로그인/공지/온보딩 등)
├── theme/app_theme.dart
└── widgets/
```

- **권한 매핑을 모델 레이어에 집중:** `UserRole` enum이 `canUsePro` / `canUseBeta` / `canEditAnnouncements` / `canManageUsers` 같은 getter로 등급-기능 매핑을 캡슐화 — 화면마다 권한 체크 로직을 흩어놓지 않고 `role.canUsePro` 한 줄로 판단
- **도메인별 Repository 분리:** 할 일·가계부·기분·프로필·테마·언어·세계시각·공지·보호자동의를 각각 독립된 Repository로 분리해, 로컬 저장(SharedPreferences)과 Firebase 연동을 도메인 단위로 관리

---

## 📈 5. 성과 및 회고

- 기능이 하나둘 늘어나는 개인 프로젝트 특성상, 등급 체계를 코드 전역에 흩어놓지 않고 모델 레이어(UserRole)에 모아 새 기능 추가 시 권한 로직 누락 위험을 줄이는 구조를 설계·적용했습니다.
- 할 일 관리를 중심으로 가계부·기분 기록·타이머 등 서로 다른 도메인을 하나의 앱으로 묶으면서도, 도메인별 Repository 분리로 각 기능의 독립성을 유지했습니다.
- 향후 계획: 정식 출시 후 사용자 의견 반영, 등급별 기능을 활용한 프로 플랜 확장 검토.

---

## 🔧 6. 추가 업데이트 및 보완 내역 (v1.5.2+35)

### 🔐 1) 앱 실행 시 인증 세션 복원 및 비로그인 UX 개선
- **초기 로그인 세션 복원 타이밍 보완 (`auth_repository.dart`)**
  - 앱 시작 시 `FirebaseAuth` 로컬 세션 복원이 완료되기 전에 `currentUser`가 `null`로 평가되어 비로그인 상태로 보이는 문제를 해결하기 위해 `authStateChanges().first` 대기 로직 적용
  - 사용자가 명시적으로 로그아웃(`signOut`)하지 않은 상태에서 토큰 만료 등으로 세션이 풀린 경우 `GoogleSignIn.signInSilently()`를 통해 자동 복구하도록 개선
- **비로그인 상태 진입 동선 개선 (`permission_service.dart`, `home_screen.dart`, `rounded_menu_button.dart`)**
  - 최초 설치 시에만 로그인 화면을 띄우던 기존 방식에서, 비로그인 상태로 앱을 실행할 때마다 로그인 화면으로 안내하도록 개선
  - 홈 화면의 비로그인 안내 배너 및 비활성화된 하단 메뉴 탭 시 로그인 화면(또는 Pro 등급 신청 안내)으로 즉시 이동하도록 연결
- **로그인 직후 온보딩 자동 연동 및 스트림 중복 구독 방지 (`home_screen.dart`, `profile_repository.dart`)**
  - 로그인 상태가 변경되는 즉시 온보딩 완료 여부를 자동 확인하도록 연결
  - `ProfileRepository.init()`에서 인증 리스너 중복 호출로 인한 스트림 구독 누수를 방지하고, 오프라인/네트워크 지연 환경에서도 앱 초기 구동이 멈추지 않도록 타임아웃 및 실시간 스냅샷 구독 순서 개선
- **이용 제한 / 만 14세 미만 승인 대기 화면 동선 보완 (`home_screen.dart`, `onboarding_screen.dart`)**
  - 승인 대기 화면과 이용 제한 화면에서 다른 계정으로 전환하거나 보호자 동의를 재신청할 수 있도록 **보호자 정보 다시 입력(재신청)**, **설정**, **로그아웃** 버튼 추가

### ☁️ 2) 클라우드 동기화 · 알림 · 테마 동작 안정화
- **자동 동기화(Auto Sync) 및 삭제 동기화 버그 수정 (`sync_service.dart`)**
  - 할 일·기분·가계부 데이터 변경 시 2초 디바운스(Debounce) 기반 자동 백업이 동작하도록 리스너 연결
  - 로컬에서 삭제한 항목이 백업(`syncNow`) 시 클라우드의 이전 데이터와 병합되어 다시 살아나던 문제를 수정하고, 로컬에 없는 원격 문서도 배치 삭제되도록 `_batchSet` 로직 보완
- **데이터 복원 시 일일 비서 알림 유지 (`todo_repository.dart`, `main.dart`)**
  - `TodoRepository.replaceAll()` 실행 시 `cancelAll()`로 인해 일일 비서 알림(아침·점심·저녁·잠자리·주간 요약)까지 모두 취소되던 문제를 수정하여 개별 할 일 알림만 취소하도록 변경
  - 할 일·기분·가계부 변경 시 일일 비서 알림 문구가 최신 상태로 자동 갱신되도록 리스너 연결
- **권한 변경 시 테마 폴백 및 Pro 안내 정합성 개선 (`main.dart`, `home_screen.dart`, `pro_request_screen.dart`, `parent_consent_repository.dart`)**
  - 비로그인 또는 일반 등급으로 전환 시 Pro 전용 커스텀 테마(고양이·강아지·기린·커피)가 시스템 테마로 즉시 폴백되도록 처리
  - Pro 신청 화면에서 Beta 등급도 Pro 혜택 보유자로 인식하도록 수정하고, 보호자 동의 신청·승인·거절 시 관리자 및 사용자에게 앱 내 알림이 발송되도록 보완

### 🛡 3) 보안(Security) 강화 및 회원 탈퇴 데이터 완전 정리
- **Firestore 보안 규칙 권한 상승 차단 (`firestore.rules`)**
  - 일반 사용자가 본인 `users/{uid}` 문서의 `role`(등급)이나 `disabled`(계정 정지 여부) 필드를 임의로 수정할 수 없도록 권한 상승(Privilege Escalation) 취약점 차단
  - 만 14세 미만 사용자의 보호자 동의 재신청(`parent_consents/{uid}` 업데이트) 및 회원 탈퇴 시 본인 데이터 삭제가 정상 허용되도록 보안 규칙 보완
- **회원 탈퇴 시 개인정보 완전 삭제 및 프로필 수정 버그 수정 (`profile_repository.dart`)**
  - 프로필 사진을 기본 이미지로 초기화할 때 휴대폰 번호(`phoneNumber`)와 국가 코드(`countryCode`)가 유실되던 버그 수정
  - 회원 탈퇴(`deleteAccount`) 시 Google 재인증을 먼저 수행해 `requires-recent-login` 오류로 인한 부분 삭제 상태를 방지하고, `todos` 외에 `moods`, `ledger`, `parent_consents`, `phone_registry`(휴대폰 중복 방지 컬렉션) 및 로컬 프로필 사진까지 모두 삭제하도록 개선

### 📦 4) 릴리스 빌드 환경 업데이트 (`pubspec.yaml`, `gradle-wrapper.properties`)
- Google Play Store 업로드용 버전 업데이트 (`1.5.1+34` → `1.5.2+35`)
- Android Studio 최신 JBR(Java 25) 환경 호환을 위해 Gradle Wrapper 버전을 `9.1.0`으로 업데이트 및 릴리스 `.aab` 번들 빌드 완료

---

## 🔧 7. 추가 업데이트 (v1.6.0 ~ v1.7.0)

### 🧩 1) 메모 · 알람 · 홈 화면 위젯 (v1.6.0)
- 메모 기능과 알람(아침 깨우기·잘 때·일반) 추가
- `home_widget` 기반 홈 화면 위젯 9종 — Android(RemoteViews)와 iOS(WidgetKit, App Group 공유)를 같은 데이터 키로 구성
- iOS 위젯의 할 일 체크는 App Group 대기열에 쌓았다가 앱을 열 때 `TodoRepository`로 반영해 Firebase 동기화와 충돌하지 않도록 처리

### ⏰ 2) 알람이 실제로 울리도록 개선 (v1.6.1)
- 기기 기본 알람음 URI 대신 앱에 포함된 알람음을 알람 볼륨으로 재생하는 새 알림 채널로 교체
- 알람 시각에 전체 화면 알람 화면을 띄우고(잠금 화면 위 표시 포함) 1분 동안 소리·진동 → **알람 중지** 또는 **1·5·10·30분 다시 울림**
- 소리는 네이티브(Android `MediaPlayer`, iOS `AVAudioPlayer`) MethodChannel로 재생하고, iOS는 30초 제한을 후속 알림으로 보완

### 🎉 3) 정식 출시 준비 (v1.6.1)
- 앱 이름과 아이콘에서 Beta 표기 제거
- 기분 한 줄·가계부·동물/커피 테마를 모든 등급에 개방하고 사용설명서에서 등급 안내 제거

### ⚡ 4) 앱 최적화 · 보안 (v1.6.2)
- **R8 코드·리소스 축소와 난독화** — Play Console의 "DEX 코드 최적화 기준점 미만(난독화 2%)" 경고 대응
  - 리플렉션·Gson을 쓰는 `flutter_local_notifications`만 keep 규칙으로 보존(`proguard-rules.pro`)
  - R8 매핑 파일과 네이티브 디버그 심볼을 번들에 포함해 비정상 종료 스택 해독 가능
- **Dart 난독화** — `--obfuscate --split-debug-info` 로 빌드, 심볼 파일은 저장소 밖(`symbols/`, git 제외)에 보관
- **신규 설치 크기 19.7MB → 12.1MB** (약 38% 감소)
- **넓은 화면(edge-to-edge)** — Android 15 미만에서도 화면 끝까지 그리고, 투명한 상태 표시줄·내비게이션 바의 아이콘 색을 테마 밝기에 맞춤 (투명 AppBar에서 아이콘이 흰색으로 보이던 문제 해결)
- **보안** — 암호화되지 않은 http 통신 차단. Android 자동 백업은 동기화가 없는 일반 등급의 기기 이전 수단이라 유지

### ♿ 5) 전 연령 사용성 개선 (v1.6.2)
- 큰 글씨 모드: `MaterialApp.builder`에서 `TextScaler`를 휴대폰 배율 × 앱 배율로 적용(최대 2배), 크게 이상이면 `outlineVariant`를 `outline`으로 바꿔 테두리 강조
- 삭제 되돌리기: 각 Repository에 `restore()`를 두고 화면을 닫기 전에 `ScaffoldMessenger`를 잡아 두어 이전 화면에서도 스낵바 표시
- 백업 파일: 저장 키 화이트리스트를 JSON으로 묶어 내보내고, 불러올 때 항목 수 미리보기 → 각 Repository `reload()`로 알람·할 일 알림까지 다시 예약
- 홈 화면 메뉴: `HomeMenuRepository`(순서·숨김 저장) + `ReorderableListView` 설정 화면
- 타이머·세계시각·메모와 **홈 화면 타이머 위젯**도 로그인 필요 — 앱이 App Group / 위젯 데이터에 로그인 여부를 기록하고, 위젯은 잠금 안내를 보여주며 시작 동작에서도 한 번 더 확인

### 🎨 6) 홈·설정 화면 가독성 개선 (v1.6.2)
- **홈 메뉴 명도 대비** — 아이콘은 연한 파스텔 원 위에 메뉴별 색을 진하게(HSL 명도 32%, 다크 모드 78%) 조정해 올리고, 라벨은 모든 메뉴를 진한 회색(#2B2B33)으로 통일해 밝은 환경·시니어 사용자도 읽기 쉽게 함. '고객지원'만 튀던 색 위계도 정리
- **잠긴 메뉴 안내** — 비로그인 시 흐리게 처리하던 방식 대신 🔒 표시를 붙이고, 누르면 "로그인하면 쓸 수 있는 기능이에요" 안내와 로그인 버튼을 표시. 스크린 리더에는 "메모, 로그인 필요"처럼 읽힘
- **상단 안내 간소화** — 겹쳐 있던 경고·로그인 배너를 상황별 한 줄(비로그인 / 기기 저장·백업 안내 / 베타)로 줄여 요약 카드와 이번 주 일정이 첫 화면에 바로 보이게 함
- **할 일 바로 추가** — 홈의 "할 일 추가" 플로팅 버튼과, 일정이 없을 때 눌러서 추가하는 빈 일정 카드
- **설정 정리** — 시간대별 알림에서 아이콘과 중복되던 이모지를 제거하고, 한국어가 한두 글자씩 끊겨 줄바꿈되지 않도록 단어 사이에만 줄이 바뀌게 하는 `keepWords`(U+2060 WORD JOINER) 적용

### ✏️ 7) 메모 글 서식 · 그림 그리기 (v1.6.3)
- **반응형 메모 목록** — 카드 높이를 고정하고 `SliverGridDelegateWithMaxCrossAxisExtent`로 화면 폭에 따라 2~6칸 배치. 휴대폰 가로·태블릿에서 카드가 지나치게 커지던 문제를 해결하고, 그림 메모는 카드에 미리보기를 표시
- **글 서식** — `flutter_quill` 편집기로 글자 크기·굵게·기울임·밑줄·취소선·글자색·형광·정렬·목록·체크리스트 지원. 편집기 번역이 없는 언어(필리핀어)는 영어 문구로 대체하는 위임 클래스 작성
- **그림 그리기** — `Listener` 기반 그리기 판에 펜·형광펜·지우개(`BlendMode.clear` 부분 지우기 / 획 지우기)·글상자·이동 도구, 실행 취소·다시 실행, 두 손가락 스크롤, 펜 뒤쪽 지우개 지원. 좌표를 가로 1000 기준 가상 좌표로 저장해 세로·가로·태블릿에서 같은 비율로 표시
- **가로 모드 배치** — 세로 공간이 짧으면 제목·글/그림 전환을 상단 바로, 그리기 도구를 왼쪽 세로 막대로 옮겨 작업 영역 확보
- **호환성** — 메모에 서식(`rich`, Quill Delta)과 그림(`drawing`) 필드를 추가하고 `content`에는 서식 없는 글자를 계속 저장해 검색·홈 화면 위젯·백업 파일·예전 메모와 호환. 저장 형식 단위 테스트 추가

### 🗓 8) 달력 주말 색 · 큰 글씨 화면 다듬기 (v1.6.4)
- **국가별 주말 색** — `TableCalendar`의 `weekendDays`를 비우고 `dowBuilder`·`defaultBuilder`에서 프로필 국가 코드(KR·JP·PH·VN·US)에 따라 토·일 색을 직접 지정. 한국·일본은 토요일 파란색·일요일 빨간색, 필리핀·베트남은 일요일만 빨간색, 미국은 구분 없음. 오늘 날짜 표시도 같은 규칙을 따름
- **큰 글씨 대응** — 달력 요일 줄 높이(`daysOfWeekHeight`)를 `TextScaler`에 비례시키고, 그래프 축 라벨은 `TitleMeta.parentAxisSize`로 구한 칸 너비의 85% 안에서 `FittedBox`로 축소, 세계 시각의 GMT·날짜는 `Wrap`으로 자동 줄바꿈
- **업데이트 내역 정리** — 1.5.2~1.6.4 변경 사항을 Firestore `updates` 컬렉션 입력 형식(버전·제목·내용)에 맞춘 Excel(`docs/update_history.xlsx`)로 정리

### 📢 9) 광고 · 광고 동의 · 빌드 환경 업그레이드 (v1.6.5)
- **배너 광고** — `google_mobile_ads`로 홈 화면과 할 일 목록 하단에 화면 너비 맞춤(적응형) 배너. 할 일 목록은 로그인해야 열리므로, 비로그인 사용자도 보는 홈 화면에 따로 광고 단위를 둠
- **등급별 광고 노출** — 기존 등급 구조(RBAC)를 그대로 써서 프로·베타·관리자는 광고 없음, 학생(만 14세 미만)은 아동 광고 정책 때문에 광고와 동의 팝업을 모두 생략. `AdService`(ChangeNotifier)가 로그인·등급 변경을 감지해 배너를 바로 붙이거나 치움
- **광고 동의 흐름** — 첫 화면이 그려진 뒤 UMP 동의(필요 지역만) → iOS ATT → 광고 SDK 초기화 순서로 진행. 동의가 필요한 지역 사용자에게만 설정에 "광고 개인정보 설정" 표시
- **실제 광고 보호** — release 빌드만 실제 광고 단위를 쓰고 debug 빌드는 Google 테스트 광고를 써서, 개발 중 자기 광고 노출·클릭으로 인한 AdMob 정책 위반을 방지
- **iOS 광고 단위** — AdMob에 iOS 앱의 배너 광고 단위 2개(홈 하단·할 일 목록)를 만들어 `Info.plist` 앱 ID와 함께 실제 값으로 교체 (App Store 출시 후 노출)
- **iOS 시작 멈춤 수정** — 알림 권한을 거부하면 알림 예약 재시도까지 실패해 `runApp` 전에 예외가 올라가 시작 화면에서 멈추던 문제를, 재시도 실패 시 해당 예약만 건너뛰도록 수정
- **빌드 환경** — Flutter 3.50 요구사항에 맞춰 Gradle 9.5.0, Android Gradle Plugin 9.3.1, Kotlin 2.4.20으로 업그레이드 (`kotlinOptions` → `kotlin.compilerOptions`)

### 🎄 10) 크리스마스 아이콘 · 표준 배너 (v1.6.6)
- **시즌 아이콘** — 기존 보라색 체크리스트 아이콘은 그대로 두고, 카드 모서리에 산타 모자와 배경 눈송이를 더한 크리스마스 버전으로 교체. Pillow 스크립트로 원본 위에 덧그려 `flutter_launcher_icons`·`flutter_native_splash`로 Android 적응형 아이콘·iOS 앱 아이콘·시작 화면을 다시 생성하고, Play 스토어 아이콘(512px)도 같은 그림으로 교체
- **생성 도구 부작용 정리** — 아이콘 생성 도구가 iOS 위젯 확장의 배경색 설정(`ASSETCATALOG_COMPILER_WIDGET_BACKGROUND_COLOR_NAME`)과 `Info.plist` 들여쓰기를 바꾸는 것을 확인하고 되돌림
- **표준 배너** — 화면 너비 맞춤 적응형 배너 대신 320×50 표준 배너(`AdSize.banner`)로 바꿔 화면을 덜 가리도록 함
- **출시** — 버전 `1.6.6+46`으로 난독화한 App Bundle을 비공개 테스트(Alpha) 트랙에 올려 Google 검토를 통과해 테스터에게 출시 완료

### 🔒 11) 보안 규칙 점검 · 회원 탈퇴 정리 (v1.6.7)
- **탈퇴 후 프로필 재생성 방지** — 회원 탈퇴 때 `users` 문서를 지우는 순간 프로필 구독이 "문서 없음"을 받아 초기 프로필을 다시 만들던 경쟁 상태를, 삭제 전에 구독을 끊고 계정 삭제가 실패하면 구독을 되살리는 방식으로 수정
- **Firestore 보안 규칙 강화** — 전화번호 등록(`phone_registry`)은 목록 조회를 관리자만 허용하고 남의 번호 덮어쓰기 차단, 알림(`notifications`)은 일반 사용자가 본인 관련 관리자 알림만 만들고 읽음 표시만 바꾸도록 필드·길이 검사, 정지된 계정은 본인 문서 삭제로 정지를 우회하지 못하게 함
- **운영자 확인 강화** — 운영자 이메일로 관리자 권한을 받을 때 `email_verified`까지 확인
- **등급 하향 사용자 정리** — 동기화 데이터 읽기는 본인이면 허용하고 쓰기만 베타·관리자로 제한해, 등급이 내려간 사용자도 탈퇴할 때 예전 동기화 기록이 지워지도록 함
- **검증** — Firebase 에뮬레이터와 `@firebase/rules-unit-testing`으로 규칙 테스트를 만들어, 수정 전 규칙이 막지 못하던 경우를 재현한 뒤 새 규칙에서 모두 통과하는지 확인

### 📣 12) 홈 화면 KBO 응원단 애니메이션 (v1.6.8, Beta)
- **2D 애니메이션** — 이미지·영상 없이 `CustomPainter`로 사람 3~7명을 그려 홈 화면 제목 옆 남는 공간에 배치. 화면 폭에 맞춰 인원을 정하고, 기기 설정에서 애니메이션 줄이기를 켜면 멈춘 그림으로 표시
- **팀별 동작** — 각 구단 응원 영상(쇼츠)의 대표 동작을 4박자 한 마디로 단순화해 팀 색 유니폼과 응원 도구(수술·막대풍선·응원 방망이 등)로 표현. 팀을 고르지 않으면 여러 색 응원봉을 든 관중이 파도타기
- **로그인 사용자 전용 선택** — 팀 고르기는 로그인해야 가능하고, 로그아웃 상태면 저장된 팀과 관계없이 응원봉 관중을 보여 줌
- **나라별 응원 문구** — 프로필의 거주 국가(없으면 앱 언어)가 한국이 아니면 애니메이션 대신 그 나라 말 한 줄 응원 메시지를 `FittedBox`로 공간에 맞춰 표시
- **의견 수집 (Beta, 1.7.0에서 종료)** — 설정 → 응원 팀에서 의견과 YouTube 링크(https·YouTube 주소만)를 `cheer_feedback` 컬렉션에 저장하고 운영자 알림 전송. 보안 규칙으로 본인 uid·필드 목록·길이·서버 시간을 검사하고, 회원 탈퇴 때 함께 삭제
- **출시** — 버전 `1.6.8+48`로 난독화한 App Bundle을 비공개 테스트 트랙에 올려 테스터에게 출시 완료 (1.6.7 변경 사항 포함)
- 1.6.7 ~ 1.6.8 정리 글: [나의 할 일 1.6.7 ~ 1.6.8 업데이트 정리](https://herjy6372.github.io/blog/ko/posts/mytodo-updates-1-6-8/)

### 🙏 13) 설치 감사 배너 · 24시간 배너 없애기 · 동기화 종료 (v1.7.0)
- **설치 감사 배너 · 사용 안내** — `WelcomeBanner`를 홈과 로그인 화면에 두고, 누르거나 닫으면 다시 나오지 않도록 저장. 안내 화면에서 사용 방법을 보고, 앱 버전과 기기 정보가 미리 채워진 메일로 오류를 제보할 수 있음
- **24시간 배너 없애기** — AdMob 보상형 광고를 끝까지 보면 24시간 동안 배너를 숨김. 영상이 준비됐을 때만 설정에 메뉴를 보여 주고, 시간이 지나면 타이머와 앱 복귀 시점 확인으로 배너를 다시 붙임. 기기 시계를 바꿔 24시간보다 길게 남은 값은 무시하며 단위 테스트로 확인
- **클라우드 동기화 종료** — 베타·관리자 전용이던 `sync_service.dart`와 `canSync` 권한을 제거하고 JSON 백업 파일로 일원화. 예전 클라우드 기록은 회원 탈퇴 때 계속 삭제
- **응원 의견 보내기 종료** — 화면과 저장 코드를 없애고, Firestore 보안 규칙에서도 `cheer_feedback` 새 문서 작성을 차단 (본인·관리자의 조회와 삭제만 허용)
- **후원 결제 준비** — `in_app_purchase`로 일회성 후원과 광고 제거, 구매 복원, 환불 반영 흐름을 구현. Play 상품을 등록하지 않아 메뉴는 숨겨져 있고 공개는 보류
- **수정** — 로그인·온보딩·프로필 화면의 열리지 않던 개인정보처리방침 링크를 GitHub Pages 주소로 교체, 작은 화면에서 로그인 화면 스크롤 지원
- **검증** — 테스트 12개 통과. Android 에뮬레이터의 비로그인 상태에서 1.6.4 업데이트 설치, Google 테스트 광고, 가짜 상품으로 확인 (실제 광고·실제 결제·로그인 후 화면은 미확인)
- **권한 정리 (빌드 50)** — 프로덕션 제출 때 Google 사전 검사가 `READ_MEDIA_IMAGES` 선언을 정책 문제로 막음. 프로필 사진은 시스템 사진 선택 도구로 고르므로 쓰지 않던 사진·저장소 권한 선언과 첫 실행 안내 항목을 제거해 통과
- **출시** — 버전 `1.7.0+50`으로 2026년 12월 9일 Google 검토 승인, 같은 날 한국·미국·일본·필리핀·베트남 5개국에 Google Play 정식 출시
- 1.7.0 정리 글: [나의 할 일 1.7.0 업데이트 정리](https://herjy6372.github.io/blog/ko/posts/mytodo-updates-1-7-0/)
