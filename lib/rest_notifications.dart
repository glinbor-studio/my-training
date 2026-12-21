import 'dart:ui' show Color;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Notificación local que avisa al terminar el descanso entre series.
///
/// Se programa con el `AlarmManager` de Android (vía
/// flutter_local_notifications), así que suena y vibra aunque la app esté en
/// segundo plano o el móvil bloqueado, y aunque Android mate el proceso de la
/// app mientras tanto. Solo hay un descanso a la vez: programar uno nuevo
/// sustituye al anterior (mismo id) y [cancelRestEnd] lo anula si el
/// temporizador se cierra antes de tiempo.
///
/// Los permisos y receivers que necesita están declarados en
/// `android/app/src/main/AndroidManifest.xml`.
class RestNotifications {
  RestNotifications([FlutterLocalNotificationsPlugin? plugin])
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static final RestNotifications instance = RestNotifications();

  /// Id único: un descanso nuevo reemplaza al aviso del anterior.
  static const int notificationId = 1001;

  static const String _channelId = 'rest_timer';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    tz.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('ic_stat_rest'),
    );
    await _plugin.initialize(settings: settings);
    _initialized = true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();

  /// Pide el permiso de notificaciones (Android 13+ lo exige en tiempo de
  /// ejecución). Devuelve `true` si las notificaciones están permitidas.
  ///
  /// Se llama al arrancar un descanso, que es cuando el aviso tiene sentido
  /// para el usuario, en vez de al abrir la app.
  Future<bool> requestPermission() async {
    try {
      await _ensureInitialized();
      final android = _android;
      if (android == null) return true;
      return await android.requestNotificationsPermission() ?? false;
    } catch (e) {
      debugPrint('RestNotifications.requestPermission: $e');
      return false;
    }
  }

  /// Programa el aviso para [endsAt], sustituyendo cualquier aviso anterior.
  ///
  /// Usa alarma exacta para que avise en el segundo en que termina el
  /// descanso (el manifest declara `USE_EXACT_ALARM`, pensado para apps de
  /// temporizador/alarma); si el sistema no la permite, cae a alarma
  /// inexacta en vez de no avisar.
  Future<void> scheduleRestEnd(DateTime endsAt, {String? exerciseName}) async {
    try {
      await _ensureInitialized();
      // Un descanso nuevo sustituye al aviso del anterior.
      await _plugin.cancel(id: notificationId);
      if (!endsAt.isAfter(DateTime.now())) return;

      final canExact = await _android?.canScheduleExactNotifications() ?? true;
      await _plugin.zonedSchedule(
        id: notificationId,
        title: 'Descanso terminado',
        body: exerciseName == null
            ? '¡A por la siguiente serie!'
            : '¡A por la siguiente serie de $exerciseName!',
        // TZDateTime.now(tz.local) + diferencia hasta endsAt da el instante
        // absoluto correcto sin necesidad de conocer la zona del dispositivo:
        // la zona solo importa para fechas de calendario, no para un
        // instante concreto dentro de unos minutos.
        scheduledDate:
            tz.TZDateTime.now(tz.local).add(endsAt.difference(DateTime.now())),
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            _channelId,
            'Fin del descanso',
            channelDescription:
                'Avisa con sonido y vibración cuando termina el descanso '
                'entre series',
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.alarm,
            visibility: NotificationVisibility.public,
            playSound: true,
            enableVibration: true,
            vibrationPattern: Int64List.fromList([0, 400, 200, 400]),
            // Mismo color semilla que el tema de la app (issue #5).
            color: const Color(0xFF4FC3F7),
            autoCancel: true,
          ),
        ),
        androidScheduleMode: canExact
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
      );
    } catch (e) {
      // Que falle el aviso no debe romper el temporizador en pantalla.
      debugPrint('RestNotifications.scheduleRestEnd: $e');
    }
  }

  /// Anula el aviso pendiente (temporizador cerrado antes de terminar).
  Future<void> cancelRestEnd() async {
    try {
      await _ensureInitialized();
      await _plugin.cancel(id: notificationId);
    } catch (e) {
      debugPrint('RestNotifications.cancelRestEnd: $e');
    }
  }
}
