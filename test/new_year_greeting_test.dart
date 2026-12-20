import 'package:flutter_test/flutter_test.dart';
import 'package:mytodo/screens/home_screen.dart';

void main() {
  test('새해 인사는 2026-12-26 ~ 2027-01-09 에만 보인다', () {
    expect(isNewYearGreetingDay(DateTime(2026, 12, 25, 23, 59)), isFalse);
    expect(isNewYearGreetingDay(DateTime(2026, 12, 26, 0, 0)), isTrue);
    expect(isNewYearGreetingDay(DateTime(2027, 1, 1)), isTrue);
    expect(isNewYearGreetingDay(DateTime(2027, 1, 9, 23, 59)), isTrue);
    expect(isNewYearGreetingDay(DateTime(2027, 1, 10)), isFalse);
    expect(isNewYearGreetingDay(DateTime(2027, 12, 30)), isFalse);
  });
}
