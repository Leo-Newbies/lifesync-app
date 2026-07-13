// lib/features/schedule/screens/schedule_screen.dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:lifesync/models/schedule_session.dart';
import 'package:lifesync/core/services/firestore_services.dart';
import '../../../core/services/notification_service.dart';
import '../widgets/schedule_form_modal.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  void _openScheduleForm(BuildContext context, {ScheduleSession? session}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141624),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => ScheduleFormModal(session: session),
    );
  }

  // ✅ FIX: hapus jadwal harus hapus di Hive DAN Firestore, kalau tidak
  // data akan muncul lagi saat restoreAllDataFromCloud() jalan di HomeScreen.
  Future<void> _deleteSchedule(String userId, ScheduleSession item) async {
    final String scheduleId = item.key.toString();

    await NotificationService.cancelScheduleNotification(item);
    await item.delete(); // hapus lokal (Hive)

     try {
    await FirestoreService.deleteFromCloud(userId, 'schedule', scheduleId); // ✅ hapus cloud
  } catch (e) {
    debugPrint('Gagal hapus jadwal dari Firestore: $e');
  }
}

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    final String userId = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    final String dynamicScheduleBox = 'schedule_box_$userId';

    return FutureBuilder<Box<ScheduleSession>>(
      future: Hive.openBox<ScheduleSession>(dynamicScheduleBox),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor:
                isDark ? const Color(0xFF0B0D19) : const Color(0xFFF4F6FA),
            body: const Center(
                child: CircularProgressIndicator(color: Colors.orange)),
          );
        }

        if (!snapshot.hasData) {
          return Scaffold(
            backgroundColor:
                isDark ? const Color(0xFF0B0D19) : const Color(0xFFF4F6FA),
            body: const Center(
              child: Text('Gagal memuat basis data jadwal.',
                  style: TextStyle(color: Colors.red)),
            ),
          );
        }

        final Box<ScheduleSession> scheduleBox = snapshot.data!;

        return Scaffold(
          backgroundColor:
              isDark ? const Color(0xFF0B0D19) : const Color(0xFFF4F6FA),
          appBar: AppBar(
            title: const Text(
              'Manajemen Jadwal & Goals',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            backgroundColor: Colors.transparent,
            elevation: 0,
            foregroundColor:
                isDark ? Colors.white : const Color(0xFF1E2022),
          ),
          body: ValueListenableBuilder(
            valueListenable: scheduleBox.listenable(),
            builder: (context, Box<ScheduleSession> box, _) {
              if (box.isEmpty) {
                return const Center(
                  child: Text(
                    'Belum ada jadwal goals minggu ini.',
                    style: TextStyle(color: Colors.grey),
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.only(
                    top: 20, left: 20, right: 20, bottom: 90),
                itemCount: box.length,
                itemBuilder: (context, index) {
                  final item = box.getAt(index);
                  if (item == null) return const SizedBox();

                  return Card(
                    color: isDark ? const Color(0xFF141624) : Colors.white,
                    margin: const EdgeInsets.only(bottom: 12),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                      side: BorderSide(
                        color: isDark
                            ? Colors.white10
                            : Colors.black.withOpacity(0.02),
                      ),
                    ),
                    child: ListTile(
                      leading: Checkbox(
                        activeColor: const Color(0xFF22C55E),
                        value: item.isCompleted,
                        onChanged: (val) {
                          item.isCompleted = val ?? false;
                          item.save();

                          if (item.isCompleted) {
                            NotificationService.cancelScheduleNotification(
                                item);
                            debugPrint(
                                '✅ Schedule marked complete, notifications cancelled');
                          } else {
                            debugPrint(
                                '↩️ Schedule marked incomplete, notifications restored would require rescheduling');
                          }
                        },
                      ),
                      title: Text(
                        item.title,
                        style: TextStyle(
                          color: isDark
                              ? Colors.white
                              : const Color(0xFF1E2022),
                          fontWeight: FontWeight.bold,
                          decoration: item.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        '${item.category} • Pukul ${item.dateTime.hour.toString().padLeft(2, '0')}:${item.dateTime.minute.toString().padLeft(2, '0')} WIB',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit,
                                color: Colors.blue, size: 20),
                            onPressed: () =>
                                _openScheduleForm(context, session: item),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete,
                                color: Colors.red, size: 20),
                            onPressed: () async {
                              await _deleteSchedule(userId, item); // ⬅️ FIX
                              debugPrint(
                                  '🗑️ Schedule deleted: "${item.title}"');
                            },
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
          floatingActionButton: FloatingActionButton(
            backgroundColor: const Color(0xFF3C5CE8),
            shape: const CircleBorder(),
            onPressed: () => _openScheduleForm(context),
            child: const Icon(Icons.add, color: Colors.white),
          ),
        );
      },
    );
  }
}