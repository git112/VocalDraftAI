import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  factory NotificationService() => _instance;
  NotificationService._();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tz.initializeTimeZones();
    
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings();
    
    await _notifications.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );
  }

  Future<void> scheduleTaskReminder(String id, String title, DateTime scheduledDate) async {
    // Schedule 30 mins before
    final reminderTime = scheduledDate.subtract(const Duration(minutes: 30));
    if (reminderTime.isBefore(DateTime.now())) return;

    await _notifications.zonedSchedule(
      id.hashCode,
      'Task Reminder',
      'Your task "$title" is due in 30 minutes',
      tz.TZDateTime.from(reminderTime, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails('task_reminders', 'Task Reminders', importance: Importance.high),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> showOverdueAlert(int count) async {
    await _notifications.show(
      999,
      'Overdue Tasks',
      'You have $count overdue tasks that need attention!',
      const NotificationDetails(
        android: AndroidNotificationDetails('overdue_alerts', 'Overdue Alerts', importance: Importance.max),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
