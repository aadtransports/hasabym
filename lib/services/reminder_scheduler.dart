import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../services/database_helper.dart';
import '../services/notification_service.dart';

class ReminderScheduler {
  static Future<void> scheduleAll() async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query(
        'todos',
        where: 'done = 0 AND remind_at IS NOT NULL',
      );

      for (var row in rows) {
        final remindAt = DateTime.fromMillisecondsSinceEpoch(
          row['remind_at'] as int,
        );
        if (remindAt.isBefore(DateTime.now())) continue;

        final notificationId = row['notification_id'] as int?;
        if (notificationId == null) continue;

        await NotificationService.instance.cancel(notificationId);

        await NotificationService.instance.scheduleAt(
          id: notificationId,
          title: 'Etmeli iş Ýatlatma',
          body: row['title'] as String,
          when: remindAt,
          match: _parseRepeatRule(row['repeat_rule'] as String?),
        );
      }
    } catch (e) {
      print('Ошибка планирования уведомлений: $e');
    }
  }

  static DateTimeComponents? _parseRepeatRule(String? rule) {
    switch (rule) {
      case 'daily':
        return DateTimeComponents.time;
      case 'weekly_on_day':
        return DateTimeComponents.dayOfWeekAndTime;
      case 'monthly_on_day':
        return DateTimeComponents.dayOfMonthAndTime;
      default:
        return null;
    }
  }
}
