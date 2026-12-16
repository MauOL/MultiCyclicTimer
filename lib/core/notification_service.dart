import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Gestiona la alarma programada con full-screen intent.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  static const String _channelId = 'timer_alarm';
  static const int _alarmId = 1001;

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  /// Se dispara cuando el usuario pulsa el botón "Abrir" de la notificación.
  final ValueNotifier<int> alarmOpened = ValueNotifier<int>(0);

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();
    try {
      final String tzName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(tzName));
    } catch (_) {
      // Fallback silencioso: se queda en UTC.
    }

    const AndroidInitializationSettings androidInit =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    await _plugin.initialize(
      const InitializationSettings(android: androidInit),
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        alarmOpened.value = alarmOpened.value + 1;
      },
    );

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    final AndroidFlutterLocalNotificationsPlugin? android =
        _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await android?.requestNotificationsPermission();
    await android?.requestExactAlarmsPermission();
  }

  Future<void> scheduleAlarm({
    required DateTime deadline,
    required String description,
  }) async {
    if (!_initialized) return;

    await _plugin.cancel(_alarmId);

    final tz.TZDateTime scheduled = tz.TZDateTime.from(deadline, tz.local);

    try {
      await _scheduleWithSound(
        scheduled: scheduled,
        description: description,
        sound: const RawResourceAndroidNotificationSound('positivenotification'),
      );
    } on PlatformException catch (e) {
      // El raw no está empaquetado: usamos el sonido de alarma del sistema.
      if (e.code == 'invalid_sound') {
        await _scheduleWithSound(
          scheduled: scheduled,
          description: description,
          sound: const UriAndroidNotificationSound(
            'content://settings/system/alarm_alert',
          ),
        );
      } else {
        rethrow;
      }
    }
  }

  Future<void> _scheduleWithSound({
    required tz.TZDateTime scheduled,
    required String description,
    required AndroidNotificationSound sound,
  }) async {
    final AndroidNotificationDetails android = AndroidNotificationDetails(
      _channelId,
      'Alarmas del temporizador',
      channelDescription:
          'Suena y muestra pantalla completa cuando un timer finaliza.',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      sound: sound,
      // Stream de ALARMA: ignora modo silencio / no molestar.
      audioAttributesUsage: AudioAttributesUsage.alarm,
      fullScreenIntent: true,
      category: AndroidNotificationCategory.alarm,
      ongoing: true,
      autoCancel: false,
      visibility: NotificationVisibility.public,
      enableVibration: true,
      vibrationPattern: Int64List.fromList(<int>[0, 600, 250, 600]),
      actions: const <AndroidNotificationAction>[
        AndroidNotificationAction(
          'open_app',
          'Abrir',
          showsUserInterface: true,
          cancelNotification: true,
        ),
      ],
    );

    await _plugin.zonedSchedule(
      _alarmId,
      '¡Tiempo cumplido!',
      description,
      scheduled,
      NotificationDetails(android: android),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      payload: 'alarm',
    );
  }

  Future<void> cancelAlarm() async {
    if (!_initialized) return;
    await _plugin.cancel(_alarmId);
  }
}