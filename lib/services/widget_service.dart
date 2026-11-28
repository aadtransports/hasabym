// lib/services/widget_service.dart
import 'package:home_widget/home_widget.dart';
import 'package:intl/intl.dart';

import 'settings_service.dart';
import 'transaction_service.dart';
import '../models/transaction_model.dart';

class WidgetService {
  static const String androidWidgetName = 'HasabymWidgetProvider';

  /// Обновляет данные виджета (Баланс за месяц и остаток лимита)
  static Future<void> updateWidgetData() async {
    try {
      final settings = SettingsService();
      final txService = TransactionService();

      final rate = await settings.getUsdRate();
      final limit = await settings.getMonthlyLimit();
      final now = DateTime.now();

      // Получаем данные из локальной базы (она уже синхронизирована)
      final monthItems = await txService.getByMonth(now.year, now.month);

      double income = 0;
      double expense = 0;

      for (final t in monthItems) {
        final amount = t.currency == 'USD' ? t.amount * rate : t.amount;
        if (t.type == TxType.income) {
          income += amount;
        } else {
          expense += amount;
        }
      }

      final balance = income - expense;
      final leftLimit = limit > 0 ? (limit - expense) : 0.0;

      final fmt = NumberFormat('#,##0', 'ru');

      await HomeWidget.saveWidgetData<String>(
        'widget_balance',
        fmt.format(balance),
      );
      await HomeWidget.saveWidgetData<String>(
        'widget_expense',
        fmt.format(expense),
      );
      await HomeWidget.saveWidgetData<String>(
        'widget_limit_left',
        limit > 0 ? fmt.format(leftLimit) : 'Limit ýok',
      );

      await HomeWidget.updateWidget(androidName: androidWidgetName);
    } catch (e) {
      print('Widget update error: $e');
    }
  }
}
