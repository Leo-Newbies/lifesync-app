// lib/core/services/notification_service.dart
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:lifesync/models/schedule_session.dart';
import 'dart:io' show Platform;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // ============================================================
  // 1. INIT
  // ============================================================
  static Future<void> init() async {
    // ✅ Menggunakan 'ic_notification' tanpa awalan @drawable/
    // ic_notification harus file PNG putih transparan (monochrome)
    // Letakkan di: android/app/src/main/res/drawable/ic_notification.png
    const AndroidInitializationSettings initSettingsAndroid =
        AndroidInitializationSettings('ic_notification');

    const InitializationSettings initSettings = InitializationSettings(
      android: initSettingsAndroid,
    );

    final AndroidFlutterLocalNotificationsPlugin? androidImpl =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidImpl != null) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'lifesync_goals_channel',
        'LifeSync Goals Reminder',
        description: 'Pengingat jadwal & aktivitas harian kamu',
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        ledColor: Color(0xFF22C55E),
      );
      await androidImpl.createNotificationChannel(channel);
      debugPrint('✅ Channel created: ${channel.id}');

      if (Platform.isAndroid) {
        try {
          final bool? granted =
              await androidImpl.requestNotificationsPermission();
          debugPrint(granted == null
              ? '⚠️ Android <13: permission auto-granted'
              : '✅ Android 13+: granted=$granted');
        } catch (e) {
          debugPrint('⚠️ Permission error: $e');
        }
      }
    }

    await _notificationsPlugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('📲 Notif diklik: ${response.payload}');
      },
    );

    debugPrint('✅ NotificationService initialized');
  }

  // ============================================================
  // 2. ID DETERMINISTIK
  // ============================================================
  static int _generateBaseId(ScheduleSession schedule) {
    final String key =
        '${schedule.title}_${schedule.dateTime.millisecondsSinceEpoch}';
    return key.hashCode.abs() % 99990;
  }

  // ============================================================
  // 3. JADWALKAN NOTIFIKASI
  // ============================================================
  static Future<void> scheduleTripleGuardNotification(
      ScheduleSession schedule) async {
    final int baseId = _generateBaseId(schedule);

    debugPrint('📋 Scheduling: "${schedule.title}" | BaseID: $baseId'
        ' | Target: ${schedule.dateTime}');

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'lifesync_goals_channel',
      'LifeSync Goals Reminder',
      channelDescription: 'Pengingat jadwal & aktivitas harian kamu',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      // ✅ icon monochrome tanpa awalan @drawable/
      icon: 'ic_notification',
      // ✅ Hapus largeIcon karena itu yang memunculkan logo Flutter
      color: Color(0xFF22C55E), // warna aksen notifikasi
    );

    const NotificationDetails platformDetails =
        NotificationDetails(android: androidDetails);

    final List<Map<String, dynamic>> reminders = [
      {
        'idOffset': 0,
        'minutes': 15,
        'title': '⏰ ${schedule.title}',
        'body': '"${schedule.title}" (${schedule.category}) dimulai 15 menit lagi!',
      },
      {
        'idOffset': 1,
        'minutes': 5,
        'title': '🔔 Segera! ${schedule.title}',
        'body': '"${schedule.title}" (${schedule.category}) dimulai 5 menit lagi! Bersiap! 🏁',
      },
      {
        'idOffset': 2,
        'minutes': 0,
        'title': '🚀 Waktunya: ${schedule.title}!',
        'body': 'Aktivitas "${schedule.title}" kategori ${schedule.category} dimulai sekarang!',
      },
    ];

    int scheduled = 0;

    for (final reminder in reminders) {
      final int minutes = reminder['minutes'] as int;
      final int idOffset = reminder['idOffset'] as int;

      final DateTime notifTime = minutes > 0
          ? schedule.dateTime.subtract(Duration(minutes: minutes))
          : schedule.dateTime;

      if (notifTime.isAfter(DateTime.now())) {
        try {
          final tz.TZDateTime scheduledTz =
              tz.TZDateTime.from(notifTime, tz.local);

          await _notificationsPlugin.zonedSchedule(
            id: baseId + idOffset,
            title: reminder['title'] as String,
            body: reminder['body'] as String,
            scheduledDate: scheduledTz,
            notificationDetails: platformDetails,
            androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          );

          scheduled++;
          debugPrint('✅ Notif #${baseId + idOffset}'
              ' | ${minutes == 0 ? "tepat waktu" : "-$minutes menit"}'
              ' | $scheduledTz');
        } catch (e) {
          debugPrint('❌ Gagal: notif $idOffset | $e');
        }
      } else {
        debugPrint('⚠️ Dilewati: -$minutes menit ($notifTime) sudah lewat');
      }
    }

    debugPrint('📋 Selesai: $scheduled/3 notifikasi untuk "${schedule.title}"');
    await debugPrintAllScheduled();
  }

  // ============================================================
  // 4. CANCEL
  // ============================================================
  static Future<void> cancelScheduleNotification(
      ScheduleSession schedule) async {
    final int baseId = _generateBaseId(schedule);

    debugPrint('🗑️ Cancel: "${schedule.title}" | BaseID: $baseId');
    try {
      for (int i = 0; i < 3; i++) {
        await _notificationsPlugin.cancel(id: baseId + i);
      }
      debugPrint('✅ Cancelled semua notifikasi: "${schedule.title}"');
    } catch (e) {
      debugPrint('❌ Cancel error: $e');
    }
  }

  // ============================================================
  // 5. DEBUG
  // ============================================================
  static Future<void> debugPrintAllScheduled() async {
    try {
      final List<PendingNotificationRequest> pending =
          await _notificationsPlugin.pendingNotificationRequests();
      debugPrint('📊 Pending notifications: ${pending.length}');
      for (var n in pending) {
        debugPrint('  └─ ID:${n.id} | ${n.title}');
      }
    } catch (e) {
      debugPrint('❌ Debug error: $e');
    }
  }
}