// lib/features/activity/widgets/start_running_dialog.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lifesync/models/run_session.dart';
import 'package:lifesync/core/services/firestore_services.dart';

class StartRunningDialog extends StatefulWidget {
  final bool isDark;

  const StartRunningDialog({super.key, required this.isDark});

  @override
  State<StartRunningDialog> createState() => _StartRunningDialogState();
}

class _StartRunningDialogState extends State<StartRunningDialog> with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.elasticOut),
    );
    _scaleController.forward();
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  void _startRunning(BuildContext context) async {
    try {
      final String uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
      final box = await Hive.openBox<RunSession>('run_sessions_$uid');


      // Izin Background Location
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF22C55E).withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFF22C55E).withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: Color(0xFF22C55E),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Aplikasi akan meminta izin untuk mengakses lokasi di latar belakang agar dapat melacak rute lari Anda secara akurat.',
                            style: TextStyle(
                              fontSize: 11,
                              color: widget.isDark ? Colors.grey[300] : Colors.grey[700],
                              height: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                ]
              );
              
      // Buat run session baru dengan waktu mulai sekarang
      final String runId = DateTime.now().millisecondsSinceEpoch.toString();
      final newRun = RunSession(
        id: runId,
        startTime: DateTime.now(),
        endTime: DateTime.now().add(const Duration(minutes: 30)), // Default 30 menit
        routePoints: const [],
        distanceKm: 0.0,
        durationSeconds: 0,
        avgPaceMinPerKm: 0.0,
        calories: 0,
      );

      // Simpan ke Hive lokal
      await box.put(runId, newRun);
      debugPrint('💾 Running session created locally: $runId');

      // Sync ke Firestore
      await FirestoreService.syncRun(uid, newRun, runId);
      debugPrint('☁️ Running session synced to Firestore: $runId');

      // Tutup dialog dengan result
      if (context.mounted) {
        Navigator.pop(context, true);
        
        // Tampilkan snackbar success
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('✅ Mulai aktivitas lari! Kamera GPS sedang dicari...'),
            backgroundColor: const Color(0xFF22C55E),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      debugPrint('❌ Error starting running session: $e');
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: widget.isDark ? const Color(0xFF141624) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.15),
                blurRadius: 20,
                spreadRadius: 2,
              )
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // 🎯 Header Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.directions_run_rounded,
                  color: Color(0xFF22C55E),
                  size: 32,
                ),
              ),
              const SizedBox(height: 20),
              
              // 📝 Title
              Text(
                'Mulai Aktivitas Lari?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: widget.isDark ? Colors.white : const Color(0xFF1E2022),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),

              // 📋 Warning/Info Text
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF22C55E).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF22C55E).withOpacity(0.2),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.info_rounded,
                          color: Color(0xFF22C55E),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Peringatan Penting',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF22C55E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '✓ Pastikan GPS aktif di perangkat Anda\n'
                      '✓ Cukup baterai untuk tracking (~30 min)\n',
                      style: TextStyle(
                        fontSize: 11,
                        color: widget.isDark ? Colors.grey[300] : Colors.grey[700],
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // 🎯 Action Buttons
              Row(
                children: [
                  // Cancel Button
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: widget.isDark ? Colors.grey[600]! : Colors.grey[300]!,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(
                        'Batal',
                        style: TextStyle(
                          color: widget.isDark ? Colors.grey[300] : Colors.grey[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),

                  // Start Button
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF22C55E),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 3,
                      ),
                      onPressed: () => _startRunning(context),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.play_arrow_rounded, size: 18, color: Colors.white),
                          SizedBox(width: 6),
                          Text(
                            'Mulai Sekarang',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 💡 Tip
              Text(
                '💡 Kamu bisa stop kapan saja dari Activity screen',
                style: TextStyle(
                  fontSize: 10,
                  color: widget.isDark ? Colors.grey[500] : Colors.grey[600],
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
