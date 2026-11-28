// lib/main.dart
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'supabase_config.dart';
import 'services/limit_checker.dart';
import 'services/notification_service.dart';
import 'services/pin_service.dart';
import 'services/widget_service.dart';
import 'services/sync_service.dart';
import 'services/reminder_scheduler.dart';
import 'services/fcm_service.dart'; // <-- ДОБАВЛЕН ИМПОРТ
import 'theme/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/lock_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: SupabaseConfig.supabaseUrl,
    anonKey: SupabaseConfig.supabaseAnonKey,
  );

  await NotificationService.instance.init();

  // Инициализация FCM (для push-уведомлений)
  await FcmService.instance.init(); // <-- ТЕПЕРЬ РАБОТАЕТ

  // Запускаем синхронизацию в фоне
  SyncService.instance.syncAll();

  // Планируем локальные уведомления для всех задач
  await ReminderScheduler.scheduleAll();

  await LimitChecker.check(notify: true);
  await WidgetService.updateWidgetData();

  final pinEnabled = await PinService().isEnabled();

  runApp(HasabymApp(requirePin: pinEnabled));
}

class HasabymApp extends StatefulWidget {
  final bool requirePin;
  const HasabymApp({super.key, required this.requirePin});

  @override
  State<HasabymApp> createState() => _HasabymAppState();
}

class _HasabymAppState extends State<HasabymApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(
      _AppLifecycleObserver(onPause: () => WidgetService.updateWidgetData()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HASABYM',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: widget.requirePin ? const LockScreen() : const HomeScreen(),
    );
  }
}

class _AppLifecycleObserver extends WidgetsBindingObserver {
  final VoidCallback onPause;
  _AppLifecycleObserver({required this.onPause});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      onPause();
    }
    if (state == AppLifecycleState.resumed) {
      SyncService.instance.syncAll().then((_) {
        ReminderScheduler.scheduleAll();
      });
    }
  }
}
