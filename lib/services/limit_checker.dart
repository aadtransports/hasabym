// lib/services/limit_checker.dart
import '../models/transaction_model.dart';
import 'notification_service.dart';
import 'settings_service.dart';
import 'transaction_service.dart';

/// Проверяет состояние месячного лимита и уведомляет.
class LimitChecker {
  static const int _notifId = 1001;

  /// Возвращает: 'ok' | 'low' | 'over'.
  static Future<String> check({bool notify = true}) async {
    try {
      final settings = SettingsService();
      final txService = TransactionService();

      final limit = await settings.getMonthlyLimit();
      if (limit <= 0) return 'ok';

      final rate = await settings.getUsdRate();
      final now = DateTime.now();

      // Получаем данные из облака
      final monthItems = await txService.getByMonth(now.year, now.month);

      double spent = 0;
      for (final t in monthItems) {
        if (t.type == TxType.expense) {
          spent += t.amountInTmt(usdRate: rate);
        }
      }

      final left = limit - spent;
      final leftPct = left / limit;

      if (left < 0) {
        if (notify) {
          await NotificationService.instance.showNow(
            id: _notifId,
            title: 'Limitden geçdi!',
            body:
                'Aýlyk limit ${(spent - limit).toStringAsFixed(0)} manat geçdi. Çykdajylary azaltmaly!',
          );
        }
        return 'over';
      }

      if (leftPct < 0.2) {
        if (notify) {
          await NotificationService.instance.showNow(
            id: _notifId,
            title: 'Limit az galdy',
            body:
                'Diňe ${left.toStringAsFixed(0)} manat galdy (${(leftPct * 100).toStringAsFixed(0)}%). Ünsli bol!',
          );
        }
        return 'low';
      }

      return 'ok';
    } catch (e) {
      // Если облако недоступно или произошла ошибка, просто пропускаем проверку
      print('LimitChecker error: $e');
      return 'ok';
    }
  }
}
