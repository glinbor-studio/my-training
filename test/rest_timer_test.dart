// material.dart está deprecado en Flutter 3.50 a favor de material_ui;
// la migración queda fuera de esta PR, pero sin este ignore
// `flutter analyze` (CI) falla.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_training/main.dart';
import 'package:my_training/rest_timer.dart';

void main() {
  group('RestCountdown', () {
    final start = DateTime(2026, 12, 21, 18, 0, 0);
    final countdown = RestCountdown.starting(
      const Duration(seconds: 90),
      start,
    );

    test(
      'la hora de fin es inicio + duración (cuando avisa la notificación)',
      () {
        expect(countdown.endsAt, start.add(const Duration(seconds: 90)));
      },
    );

    test('empieza mostrando el total y baja con el reloj', () {
      expect(countdown.secondsLeftAt(start), 90);
      expect(
        countdown.secondsLeftAt(start.add(const Duration(seconds: 30))),
        60,
      );
      // Aunque la app esté en segundo plano y no haya ticks, el restante se
      // recalcula desde la hora de fin.
      expect(
        countdown.secondsLeftAt(start.add(const Duration(seconds: 89))),
        1,
      );
    });

    test('al llegar a la hora de fin queda a cero y no baja de ahí', () {
      final end = start.add(const Duration(seconds: 90));
      expect(countdown.isFinishedAt(end), isTrue);
      expect(countdown.secondsLeftAt(end), 0);
      expect(countdown.secondsLeftAt(end.add(const Duration(minutes: 5))), 0);
      expect(
        countdown.remainingAt(end.add(const Duration(minutes: 5))),
        Duration.zero,
      );
    });

    test('el progreso va de 0 a 1', () {
      expect(countdown.progressAt(start), 0);
      expect(countdown.progressAt(start.add(const Duration(seconds: 45))), 0.5);
      expect(countdown.progressAt(start.add(const Duration(minutes: 5))), 1);
    });
  });

  test('formatRestTime formatea m:ss', () {
    expect(formatRestTime(90), '1:30');
    expect(formatRestTime(60), '1:00');
    expect(formatRestTime(9), '0:09');
    expect(formatRestTime(0), '0:00');
    expect(formatRestTime(-5), '0:00');
  });

  testWidgets('el temporizador muestra la cuenta atrás y termina', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => showRestTimer(
                  context,
                  1,
                  exerciseName: 'Press inclinado en multipower',
                ),
                child: const Text('Descanso'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Descanso'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('0:01'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    // Al cumplirse el descanso cambia el texto (la notificación programada
    // es la que avisa si el móvil está bloqueado). La cuenta atrás va por
    // reloj real (hora de fin), así que se espera de verdad 1 s.
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1200)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('¡A por la siguiente serie!'), findsOneWidget);
    expect(find.text('0:00'), findsOneWidget);

    await tester.tap(find.text('Cerrar'));
    await tester.pumpAndSettle();
    expect(find.text('¡A por la siguiente serie!'), findsNothing);
  });
}
