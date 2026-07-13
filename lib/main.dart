// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:lifesync/features/auth/screens/splash_screen.dart';
import 'package:lifesync/core/providers/theme_provider.dart';

import 'package:lifesync/models/run_session.dart';
import 'package:lifesync/models/budget_session.dart';
import 'package:lifesync/models/schedule_session.dart';

import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;
import 'core/services/notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ─── 1. FIREBASE ────────────────────────────────────────────
  await Firebase.initializeApp();

  // ─── 2. HIVE ────────────────────────────────────────────────
  await Hive.initFlutter();

  if (!Hive.isAdapterRegistered(RunSessionAdapter().typeId)) {
    Hive.registerAdapter(RunSessionAdapter());
  }
  if (!Hive.isAdapterRegistered(LatLngPointAdapter().typeId)) {
    Hive.registerAdapter(LatLngPointAdapter());
  }
  if (!Hive.isAdapterRegistered(BuggetSessionAdapter().typeId)) {
    Hive.registerAdapter(BuggetSessionAdapter());
  }
  if (!Hive.isAdapterRegistered(ScheduleSessionAdapter().typeId)) {
    Hive.registerAdapter(ScheduleSessionAdapter());
  }

  // 🟩 Box tanpa UID hanya untuk settings & data non-user
  // Box dengan UID (schedule_box_$uid, budget_box_$uid, run_sessions_$uid)
  // dibuka on-demand di masing-masing screen — TIDAK dibuka di sini
  await Hive.openBox('app_settings');
  await Hive.openBox('activity_box');

  // ─── 3. GOOGLE SIGN IN ──────────────────────────────────────
  try {
    await GoogleSignIn.instance.initialize();
  } catch (e) {
    debugPrint('Google Sign In init: $e');
  }

  // ─── 4. TIMEZONE — inisialisasi SEKALI di sini ──────────────
  // 🟩 NotificationService.init() TIDAK boleh inisialisasi timezone lagi
  tz_data.initializeTimeZones();
  try {
    tz.setLocalLocation(tz.getLocation('Asia/Jakarta'));
    debugPrint('✅ Timezone: ${tz.local.name}');
  } catch (e) {
    debugPrint('⚠️ Timezone fallback: $e');
  }

  // Validasi timezone
  final tz.TZDateTime nowLocal = tz.TZDateTime.now(tz.local);
  debugPrint('🕐 WIB sekarang: $nowLocal (offset: ${nowLocal.timeZoneOffset})');

  // ─── 5. NOTIFICATION SERVICE ────────────────────────────────
  // 🟩 init() HANYA setup channel & permission — timezone sudah di-set di atas
  await NotificationService.init();

  // ─── 6. IZIN TAMBAHAN ANDROID 13+ / 14+ ────────────────────
  final FlutterLocalNotificationsPlugin notifPlugin =
      FlutterLocalNotificationsPlugin();
  try {
    final AndroidFlutterLocalNotificationsPlugin? androidPlugin =
        notifPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      debugPrint('✅ Notification permission requested');

      await androidPlugin.requestExactAlarmsPermission();
      debugPrint('✅ Exact alarm permission requested');
    }
  } catch (e) {
    debugPrint('⚠️ Permission error: $e');
  }

  debugPrint('✅ App ready');

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => ThemeProvider()..loadThemeMode(),
        ),
      ],
      child: const LifeSyncApp(),
    ),
  );
}

class LifeSyncApp extends StatelessWidget {
  const LifeSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);

    return MaterialApp(
      title: 'LifeSync',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        primaryColor: const Color(0xFF3C5CE8),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0D19),
        primaryColor: const Color(0xFF3C5CE8),
      ),
      themeMode: themeProvider.themeMode == ThemeModeType.dark
          ? ThemeMode.dark
          : themeProvider.themeMode == ThemeModeType.light
              ? ThemeMode.light
              : ThemeMode.system,
      home: const SplashScreen(),
    );
  }
}