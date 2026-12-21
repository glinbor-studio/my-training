/// Cuenta atrás del descanso entre series, basada en la hora de fin.
///
/// Guardar [endsAt] (en vez de ir restando segundos con un `Timer`) hace que
/// el tiempo restante siga siendo correcto aunque la app pase a segundo plano
/// y Android pause o retrase los timers de Dart: al volver, el restante se
/// recalcula desde el reloj. Es la misma hora a la que se programa la
/// notificación local de fin de descanso.
class RestCountdown {
  RestCountdown({required this.total, required this.endsAt});

  factory RestCountdown.starting(Duration total, DateTime now) =>
      RestCountdown(total: total, endsAt: now.add(total));

  /// Duración total del descanso.
  final Duration total;

  /// Momento en el que termina el descanso.
  final DateTime endsAt;

  /// Tiempo que queda en [now]; nunca negativo.
  Duration remainingAt(DateTime now) {
    final remaining = endsAt.difference(now);
    return remaining.isNegative ? Duration.zero : remaining;
  }

  bool isFinishedAt(DateTime now) => remainingAt(now) == Duration.zero;

  /// Segundos que se muestran en pantalla: redondeados hacia arriba para que
  /// un descanso de 90 s empiece mostrando 1:30 y llegue a 0:00 justo al
  /// terminar.
  int secondsLeftAt(DateTime now) {
    final remaining = remainingAt(now);
    if (remaining == Duration.zero) return 0;
    return (remaining.inMilliseconds + 999) ~/ 1000;
  }

  /// Progreso transcurrido, de 0 (recién empezado) a 1 (terminado).
  double progressAt(DateTime now) {
    if (total == Duration.zero) return 1;
    final done = 1 - remainingAt(now).inMilliseconds / total.inMilliseconds;
    return done.clamp(0, 1).toDouble();
  }
}

/// Formatea unos segundos como `m:ss` (p. ej. 90 -> `1:30`).
String formatRestTime(int seconds) {
  final clamped = seconds < 0 ? 0 : seconds;
  return '${clamped ~/ 60}:${(clamped % 60).toString().padLeft(2, '0')}';
}
