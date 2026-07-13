import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lifesync/models/schedule_session.dart';
import 'package:lifesync/models/budget_session.dart';
import 'package:lifesync/models/run_session.dart';

class FirestoreService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ==========================================
  // 1. REFERENSI KOLEKSI (FIRESTORE PATHS)
  // ==========================================
  static CollectionReference _scheduleRef(String uid) => _db.collection('users').doc(uid).collection('schedules');
  static CollectionReference _budgetRef(String uid) => _db.collection('users').doc(uid).collection('budgets');
  static CollectionReference _runRef(String uid) => _db.collection('users').doc(uid).collection('runs');

  // ==========================================
  // 2. FUNGSI SINKRONISASI (SIMPAN / UPDATE)
  // ==========================================

  // Sinkronisasi Jadwal
  static Future<void> syncSchedule(String uid, ScheduleSession data, String id) async {
    if (uid == 'guest') return;
    await _scheduleRef(uid).doc(id).set({
      'id': id,
      'title': data.title,
      'category': data.category,
      'dateTime': data.dateTime.toIso8601String(),
      'isCompleted': data.isCompleted,
      'note': data.note,
    }, SetOptions(merge: true));
  }

  // Sinkronisasi Budget
  static Future<void> syncBudget(String uid, BuggetSession data, String id) async {
    if (uid == 'guest') return;
    await _budgetRef(uid).doc(id).set({
      'id': id,
      'amount': data.amount,
      'category': data.category,
      'isExpense': data.isExpense,
      'date': data.date.toIso8601String(),
      'note': data.note,
    }, SetOptions(merge: true));
  }

  // Sinkronisasi Lari (Running)
  // ✅ FIX: tambahkan mapImagePath agar path snapshot peta tidak hilang
  // setiap kali restoreAllDataFromCloud() dijalankan ulang.
  static Future<void> syncRun(String uid, RunSession data, String id) async {
    if (uid == 'guest') return;
    await _runRef(uid).doc(id).set({
      'id': id,
      'startTime': data.startTime.toIso8601String(),
      'endTime': data.endTime?.toIso8601String(),
      'distanceKm': data.distanceKm,
      'durationSeconds': data.durationSeconds,
      'avgPaceMinPerKm': data.avgPaceMinPerKm,
      'calories': data.calories,
      'mapImagePath': data.mapImagePath, // ✅ BARU
    }, SetOptions(merge: true));
  }

  // ==========================================
  // 3. FUNGSI HAPUS DATA DARI CLOUD
  // ==========================================

  // Hapus sesi lari spesifik berdasarkan ID
  static Future<void> deleteRun(String uid, String runId) async {
    if (uid == 'guest') return;
    await _runRef(uid).doc(runId).delete();
  }

  // Hapus generik berdasarkan tipe koleksi (schedule / budget / run)
  // ✅ Ini yang dipakai ScheduleScreen untuk hapus jadwal dari cloud.
  static Future<void> deleteFromCloud(String uid, String collectionType, String id) async {
    if (uid == 'guest') return;
    if (collectionType == 'schedule') await _scheduleRef(uid).doc(id).delete();
    if (collectionType == 'budget') await _budgetRef(uid).doc(id).delete();
    if (collectionType == 'run') await _runRef(uid).doc(id).delete();
  }

  // ==========================================
  // 4. FUNGSI AMBIL TOTAL DATA (RESTORE FROM CLOUD)
  // ==========================================
  static Future<void> restoreAllDataFromCloud(String uid) async {
    if (uid == 'guest') return;
    try {
      // --- RESTORE SCHEDULES ---
      final scheduleSnap = await _scheduleRef(uid).get();
      final sBox = await Hive.openBox<ScheduleSession>('schedule_box_$uid');
      await sBox.clear();
      for (var doc in scheduleSnap.docs) {
        final d = doc.data() as Map<String, dynamic>;
        if (d['dateTime'] == null) continue;
        await sBox.put(d['id'] ?? doc.id, ScheduleSession(
          title: d['title'] ?? '',
          dateTime: DateTime.parse(d['dateTime']),
          category: d['category'] ?? 'Lainnya',
          isCompleted: d['isCompleted'] ?? false,
          note: d['note'] ?? '',
        ));
      }

      // --- RESTORE BUDGETS ---
      final budgetSnap = await _budgetRef(uid).get();
      final bBox = await Hive.openBox<BuggetSession>('budget_box_$uid');
      await bBox.clear();
      for (var doc in budgetSnap.docs) {
        final d = doc.data() as Map<String, dynamic>;
        if (d['date'] == null) continue;
        await bBox.put(d['id'] ?? doc.id, BuggetSession(
          amount: (d['amount'] ?? 0).toDouble(),
          category: d['category'] ?? 'Lainnya',
          isExpense: d['isExpense'] ?? true,
          date: DateTime.parse(d['date']),
          note: d['note'] ?? '',
        ));
      }

      // --- RESTORE RUN SESSIONS (FIXED FOR NULL-SAFETY) ---
      final runSnap = await _runRef(uid).get();
      final rBox = await Hive.openBox<RunSession>('run_sessions_$uid');
      await rBox.clear();
      for (var doc in runSnap.docs) {
        final d = doc.data() as Map<String, dynamic>;
        if (d['startTime'] == null) continue;

        DateTime? parsedEndTime = d['endTime'] != null ? DateTime.parse(d['endTime']) : null;

        await rBox.put(d['id'] ?? doc.id, RunSession(
          id: d['id'] ?? doc.id,
          startTime: DateTime.parse(d['startTime']),
          endTime: parsedEndTime,
          distanceKm: (d['distanceKm'] ?? 0).toDouble(),
          durationSeconds: d['durationSeconds'] ?? 0,
          avgPaceMinPerKm: (d['avgPaceMinPerKm'] ?? 0).toDouble(),
          calories: d['calories'] ?? 0,
          routePoints: const [],
          mapImagePath: d['mapImagePath'], // ✅ BARU: path gambar ikut dipulihkan
        ));
      }
      print("Semua data (Jadwal, Budget, Lari) berhasil dipulihkan dari Cloud ke Local Hive!");
    } catch (e) {
      print("Gagal memulihkan seluruh data dari cloud: $e");
    }
  }
}