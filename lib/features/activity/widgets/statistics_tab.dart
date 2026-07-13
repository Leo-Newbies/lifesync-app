// lib/features/activity/widgets/statistics_tab.dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../models/run_session.dart';

class StatisticsTab extends StatelessWidget {
  final bool isDark;
  final String userId;

  const StatisticsTab({super.key, required this.isDark, required this.userId});

  @override
  Widget build(BuildContext context) {
    Color cardColor = isDark ? const Color(0xFF141624) : Colors.white;
    Color textColor = isDark ? Colors.white : const Color(0xFF1E2238);
    Color borderColor = isDark ? Colors.white10 : const Color(0xFFE5E7EB);

    return ValueListenableBuilder(
      valueListenable: Hive.box<RunSession>('run_sessions_$userId').listenable(),
      builder: (context, Box<RunSession> box, _) {
        final sessions = box.values.toList().cast<RunSession>();

        double totalKmAllTime = 0;
        int totalCaloriesAllTime = 0;
        
        Map<int, double> kmPerDayOfWeek = {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0, 5: 0.0, 6: 0.0, 7: 0.0};
        Map<int, int> caloriesPerDayOfWeek = {1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0, 7: 0};

        final now = DateTime.now();
        for (var session in sessions) {
          totalKmAllTime += session.distanceKm;
          totalCaloriesAllTime += session.calories;

          if (now.difference(session.startTime).inDays < 7) {
            int weekday = session.startTime.weekday; 
            kmPerDayOfWeek[weekday] = (kmPerDayOfWeek[weekday] ?? 0.0) + session.distanceKm;
            caloriesPerDayOfWeek[weekday] = (caloriesPerDayOfWeek[weekday] ?? 0) + session.calories;
          }
        }

        double maxKmInWeek = kmPerDayOfWeek.values.fold(1.0, (max, val) => val > max ? val : max);
        int maxCaloriesInWeek = caloriesPerDayOfWeek.values.fold(1, (max, val) => val > max ? val : max);

        return ListView(
          padding: const EdgeInsets.all(20),
          physics: const BouncingScrollPhysics(),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
                boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Acuan Naik Level Target Kamu', style: TextStyle(color: textColor.withOpacity(0.6), fontSize: 13, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatBox('Total Jarak', '${totalKmAllTime.toStringAsFixed(1)} KM', Icons.analytics_rounded, Colors.green, textColor),
                      _buildStatBox('Total Kalori', '$totalCaloriesAllTime Kcal', Icons.local_fire_department_rounded, Colors.orange, textColor),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text('Grafik Jarak 7 Hari Terakhir', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor, 
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
              ),
              child: SizedBox(
                height: 180,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildBarChartColumn('Mon', kmPerDayOfWeek[1]!, maxKmInWeek, isDark, const Color(0xFF22C55E), const Color(0xFF15803D), isKm: true),
                    _buildBarChartColumn('Tue', kmPerDayOfWeek[2]!, maxKmInWeek, isDark, const Color(0xFF22C55E), const Color(0xFF15803D), isKm: true),
                    _buildBarChartColumn('Wed', kmPerDayOfWeek[3]!, maxKmInWeek, isDark, const Color(0xFF22C55E), const Color(0xFF15803D), isKm: true),
                    _buildBarChartColumn('Thu', kmPerDayOfWeek[4]!, maxKmInWeek, isDark, const Color(0xFF22C55E), const Color(0xFF15803D), isKm: true),
                    _buildBarChartColumn('Fri', kmPerDayOfWeek[5]!, maxKmInWeek, isDark, const Color(0xFF22C55E), const Color(0xFF15803D), isKm: true),
                    _buildBarChartColumn('Sat', kmPerDayOfWeek[6]!, maxKmInWeek, isDark, const Color(0xFF22C55E), const Color(0xFF15803D), isKm: true),
                    _buildBarChartColumn('Sun', kmPerDayOfWeek[7]!, maxKmInWeek, isDark, const Color(0xFF22C55E), const Color(0xFF15803D), isKm: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            Text('Grafik Pembakaran Kalori 7 Hari Terakhir', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor, 
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
              ),
              child: SizedBox(
                height: 180,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildBarChartColumn('Mon', caloriesPerDayOfWeek[1]!.toDouble(), maxCaloriesInWeek.toDouble(), isDark, const Color(0xFFF97316), const Color(0xFFEA580C), isKm: false),
                    _buildBarChartColumn('Tue', caloriesPerDayOfWeek[2]!.toDouble(), maxCaloriesInWeek.toDouble(), isDark, const Color(0xFFF97316), const Color(0xFFEA580C), isKm: false),
                    _buildBarChartColumn('Wed', caloriesPerDayOfWeek[3]!.toDouble(), maxCaloriesInWeek.toDouble(), isDark, const Color(0xFFF97316), const Color(0xFFEA580C), isKm: false),
                    _buildBarChartColumn('Thu', caloriesPerDayOfWeek[4]!.toDouble(), maxCaloriesInWeek.toDouble(), isDark, const Color(0xFFF97316), const Color(0xFFEA580C), isKm: false),
                    _buildBarChartColumn('Fri', caloriesPerDayOfWeek[5]!.toDouble(), maxCaloriesInWeek.toDouble(), isDark, const Color(0xFFF97316), const Color(0xFFEA580C), isKm: false),
                    _buildBarChartColumn('Sat', caloriesPerDayOfWeek[6]!.toDouble(), maxCaloriesInWeek.toDouble(), isDark, const Color(0xFFF97316), const Color(0xFFEA580C), isKm: false),
                    _buildBarChartColumn('Sun', caloriesPerDayOfWeek[7]!.toDouble(), maxCaloriesInWeek.toDouble(), isDark, const Color(0xFFF97316), const Color(0xFFEA580C), isKm: false),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '* Grafik di atas otomatis bergeser dan ter-reset setiap berganti tanggal hari baru mengikuti kalender sistem HP.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: textColor.withOpacity(0.4), fontStyle: FontStyle.italic),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatBox(String title, String value, IconData icon, Color color, Color textColor) {
    return Column(
      children: [
        // FIXED TYPO: withOpacity menggunakan O besar & Menghapus kata kunci const bermasalah
        CircleAvatar(backgroundColor: color.withOpacity(0.1), child: Icon(icon, color: color)),
        const SizedBox(height: 8),
        Text(title, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor)),
      ],
    );
  }

  Widget _buildBarChartColumn(String dayLabel, double currentVal, double maxVal, bool isDark, Color startColor, Color endColor, {required bool isKm}) {
    double factor = maxVal > 0 ? (currentVal / maxVal) : 0.0;
    double barHeight = (120 * factor).clamp(6.0, 120.0);

    String topValueLabel = '';
    if (currentVal > 0) {
      topValueLabel = isKm ? currentVal.toStringAsFixed(1) : currentVal.toInt().toString();
    }

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Text(topValueLabel, style: TextStyle(fontSize: 9, color: startColor, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 500),
          width: 14,
          height: barHeight,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: currentVal > 0 
                  ? [startColor, endColor] 
                  : [Colors.grey.withOpacity(0.15), Colors.grey.withOpacity(0.15)],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 8),
        Text(dayLabel, style: TextStyle(fontSize: 11, color: isDark ? Colors.grey[400] : Colors.black54)),
      ],
    );
  }
}