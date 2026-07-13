// lib/features/activity/widgets/weekly_summary_card.dart
import 'package:flutter/material.dart';
import '../../../models/run_session.dart';

class WeeklySummaryCard extends StatelessWidget {
  final bool isDark;
  // ✅ FIX: Menerima data lari langsung dari ActivityScreen yang sudah sinkron dengan Hive ID User
  final List<RunSession> allRuns; 

  const WeeklySummaryCard({
    super.key, 
    required this.isDark, 
    required this.allRuns,
  });

  @override
  Widget build(BuildContext context) {
    // 🌟 Menentukan warna teks utama dan sekunder berdasarkan tema aktif
    Color mainTextColor = isDark ? Colors.white : Colors.black87;
    Color subTextColor = isDark ? Colors.grey[400]! : Colors.grey[700]!;

    // Inisialisasi data kalkulasi
    double totalKm = 0;
    int totalSeconds = 0;
    int totalCals = 0;
    int sessionCount = 0;

    // Batasan rentang waktu 7 hari ke belakang (Minggu Ini)
    final now = DateTime.now();
    final sevenDaysAgo = now.subtract(const Duration(days: 7));

    // Looping data yang dilempar dari parent widget
    for (var session in allRuns) {
      if (session.startTime.isAfter(sevenDaysAgo)) {
        totalKm += session.distanceKm;
        totalSeconds += session.durationSeconds;
        totalCals += session.calories;
        sessionCount++;
      }
    }

    // Perhitungan rata-rata Pace lari
    String avgPace = "0'0\"";
    if (totalKm > 0) {
      double totalMin = totalSeconds / 60;
      double paceDec = totalMin / totalKm;
      int pMin = paceDec.floor();
      int pSec = ((paceDec - pMin) * 60).round();
      avgPace = "$pMin'${pSec.toString().padLeft(2, '0')}\"";
    }

    String durationDisplay = "${totalSeconds ~/ 3600}h ${(totalSeconds % 3600) ~/ 60}m";

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141624) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: isDark ? [] : [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('This Week', style: TextStyle(color: subTextColor, fontWeight: FontWeight.w500)),
              Icon(Icons.keyboard_arrow_down_rounded, color: subTextColor),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(totalKm.toStringAsFixed(1), style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold, color: mainTextColor)),
              const SizedBox(width: 4),
              Text('km', style: TextStyle(fontSize: 18, color: mainTextColor, fontWeight: FontWeight.w500)),
            ],
          ),
          Text('$sessionCount Sessions', style: TextStyle(color: subTextColor, fontSize: 13)),
          const SizedBox(height: 20),
          
          // ── Baris Indikator Bawah Dinamis Multi-Tema ──
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMiniIndicator(Icons.access_time_rounded, durationDisplay, 'Duration', mainTextColor, subTextColor),
              _buildMiniIndicator(Icons.local_fire_department_rounded, totalCals.toString(), 'Calories', mainTextColor, subTextColor),
              _buildMiniIndicator(Icons.speed_rounded, avgPace, 'Avg. Pace', mainTextColor, subTextColor),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMiniIndicator(IconData icon, String value, String label, Color valueColor, Color labelColor) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: const Color(0xFF22C55E), size: 16),
            const SizedBox(width: 4),
            Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: valueColor)),
          ],
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(color: labelColor, fontSize: 10)),
      ],
    );
  }
}