// lib/services/fcm_service.dart
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';

// Фоновая функция должна быть вне класса
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint("Фоновое сообщение: ${message.messageId}");
}

class FcmService {
  static final FcmService instance = FcmService._();
  FcmService._();

  final _supabase = Supabase.instance.client;

  Future<void> init() async {
    try {
      await Firebase.initializeApp();

      // Запрос разрешения на уведомления
      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      debugPrint('Разрешение FCM: ${settings.authorizationStatus}');

      // Регистрация фонового обработчика
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // Получаем токен устройства
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) {
        debugPrint('FCM Token: $token');
        await _saveTokenToSupabase(token);
      }

      // Слушаем обновление токена
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        _saveTokenToSupabase(newToken);
      });

      // Обработка сообщений, когда приложение открыто
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Уведомление в foreground: ${message.notification?.title}');
      });
    } catch (e) {
      debugPrint('Ошибка инициализации FCM: $e');
    }
  }

  Future<void> _saveTokenToSupabase(String token) async {
    try {
      // Сохраняем токен в таблицу profiles (или создадим её)
      // Используем upsert, чтобы обновлять, если токен изменился
      await _supabase.from('profiles').upsert({
        'id': 'shared_device', // Для простоты используем один ID, так как приложение для двоих
        'fcm_token': token,
      });
    } catch (e) {
      debugPrint('Ошибка сохранения FCM токена: $e');
    }
  }
}
