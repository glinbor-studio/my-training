import 'package:flutter_test/flutter_test.dart';
import 'package:my_training/routine.dart';

void main() {
  test('domingo es Push A y viernes descanso', () {
    expect(dayFor(DateTime(2026, 12, 20)).title, contains('Push A'));
    expect(dayFor(DateTime(2026, 12, 25)).isRest, isTrue);
  });
  test('cada ejercicio tiene series', () {
    for (final day in routine) {
      for (final ex in day.exercises) {
        expect(ex.sets, greaterThan(0));
      }
    }
  });
}
