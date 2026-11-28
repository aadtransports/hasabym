import 'package:shared_preferences/shared_preferences.dart';

/// Хранилище настроек.
class SettingsService {
  static const _kMonthlyLimit = 'monthly_limit';
  static const _kUsdRate = 'usd_rate';
  static const _kBalansFilter = 'balans_filter';
  static const _kBalansSort = 'balans_sort';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<double> getMonthlyLimit() async {
    final p = await _prefs;
    return p.getDouble(_kMonthlyLimit) ?? 0;
  }

  Future<void> setMonthlyLimit(double value) async {
    final p = await _prefs;
    await p.setDouble(_kMonthlyLimit, value);
  }

  Future<double> getUsdRate() async {
    final p = await _prefs;
    return p.getDouble(_kUsdRate) ?? 90;
  }

  Future<void> setUsdRate(double value) async {
    final p = await _prefs;
    await p.setDouble(_kUsdRate, value);
  }

  Future<String> getBalansFilter() async {
    final p = await _prefs;
    return p.getString(_kBalansFilter) ?? 'all';
  }

  Future<void> setBalansFilter(String value) async {
    final p = await _prefs;
    await p.setString(_kBalansFilter, value);
  }

  Future<String> getBalansSort() async {
    final p = await _prefs;
    return p.getString(_kBalansSort) ?? 'date_desc';
  }

  Future<void> setBalansSort(String value) async {
    final p = await _prefs;
    await p.setString(_kBalansSort, value);
  }
}
