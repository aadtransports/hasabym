// lib/utils/format_utils.dart
import 'package:intl/intl.dart';

class FormatUtils {
  /// Форматирует число с пробелами (например, 10000000 -> "10 000 000")
  static String money(num value) {
    final formatter = NumberFormat('#,##0', 'ru');
    return formatter.format(value);
  }

  /// Форматирует дату в формате дд.мм.гггг
  static String date(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}.'
        '${date.month.toString().padLeft(2, '0')}.'
        '${date.year}';
  }
}
