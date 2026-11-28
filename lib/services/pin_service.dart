import 'package:shared_preferences/shared_preferences.dart';

/// Хранит пин-код (4 цифры). Если пусто — защита выключена.
class PinService {
  static const _kPin = 'pin_code';

  Future<String?> getPin() async {
    final p = await SharedPreferences.getInstance();
    final v = p.getString(_kPin);
    if (v == null || v.isEmpty) return null;
    return v;
  }

  Future<void> setPin(String pin) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPin, pin);
  }

  Future<void> clearPin() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kPin);
  }

  Future<bool> isEnabled() async {
    final pin = await getPin();
    return pin != null && pin.isNotEmpty;
  }
}
