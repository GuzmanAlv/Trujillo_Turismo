import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'event.dart';

class ReminderService {
  final plugin = FlutterLocalNotificationsPlugin();
  bool ready = false;
  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  Future<void> initialize() async {
    if (!supported) return;
    tzdata.initializeTimeZones();
    await plugin.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
    ready = true;
  }

  int idFor(String id) =>
      id.codeUnits.fold(0, (a, b) => (a * 31 + b) & 0x7fffffff);
  Future<bool> requestPermission() async {
    if (!ready) return false;
    return await plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission() ??
        false;
  }

  Future<bool> schedule(CulturalEvent e, {bool dayBefore = false}) async {
    if (!await requestPermission()) return false;
    final at = e.start.subtract(
      dayBefore ? const Duration(days: 1) : const Duration(hours: 1),
    );
    if (!at.isAfter(DateTime.now())) return false;
    await plugin.zonedSchedule(
      idFor(dayBefore ? 'day:${e.id}' : e.id),
      dayBefore ? 'Mañana tienes un evento' : 'Tu próximo encuentro cultural',
      '${e.title.replaceAll('\n', ' ')} · ${dayBefore ? 'en un día' : 'en una hora'}',
      tz.TZDateTime.from(at, tz.getLocation('America/Lima')),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'agenda',
          'Mi agenda cultural',
          channelDescription: 'Recordatorios de eventos guardados',
          importance: Importance.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
    return true;
  }

  Future<void> cancel(String id, {bool dayBefore = false}) async {
    if (ready) await plugin.cancel(idFor(dayBefore ? 'day:$id' : id));
  }
}
