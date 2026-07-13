import 'package:flutter/material.dart';

class WeeklyResetWidget extends StatelessWidget {
  final Color textDark;
  final Color textGrey;
  final bool isDark;

  const WeeklyResetWidget({
    super.key,
    required this.textDark,
    required this.textGrey,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF2C1A10) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF141624) : Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFF97316)),
            ),
            child: Column(
              children: [
                const Text('MINGGU', style: TextStyle(fontSize: 8, color: Color(0xFFF97316), fontWeight: FontWeight.bold)),
                Text('7', style: TextStyle(fontSize: 18, color: textDark, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Evaluasi Mingguan', style: TextStyle(fontWeight: FontWeight.bold, color: textDark, fontSize: 14)),
                const SizedBox(height: 4),
                Text('Reset Jadwal dan Target Mingguan setiap Minggu.', style: TextStyle(fontSize: 10, color: textGrey)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}