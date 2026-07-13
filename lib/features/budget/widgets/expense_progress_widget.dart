import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ExpenseProgressWidget extends StatelessWidget {
  final List<double> dailyExpenses;
  final List<DateTime> last7Days;
  final double maxDailyExpense;

  const ExpenseProgressWidget({
    super.key,
    required this.dailyExpenses,
    required this.last7Days,
    required this.maxDailyExpense,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color textColor = isDark ? Colors.white : const Color(0xFF1A1D26);
    final Color blockColor = isDark ? const Color(0xFF1A1A2E) : Colors.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Grafik Pengeluaran 7 Hari Terakhir', 
          style: TextStyle(color: textColor, fontSize: 14, fontWeight: FontWeight.bold)
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: blockColor, 
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.3 : 0.04), 
                blurRadius: 10, 
                offset: const Offset(0, 4)
              )
            ]
          ),
          child: SizedBox(
            height: 110,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(7, (index) {
                final reverseIndex = 6 - index; 
                final double dayExpense = dailyExpenses[reverseIndex];
                final DateTime dayDate = last7Days[reverseIndex];
                
                final double barRatio = dayExpense / maxDailyExpense;
                final String dayName = DateFormat('E').format(dayDate);

                // Warna Ungu Fakultas
                final Color barColor = (dayExpense == maxDailyExpense && dayExpense > 0)
                    ? const Color(0xFF8A2BE2) 
                    : (isDark ? const Color(0xFF5A189A) : const Color(0xFFD1C4E9));

                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: barRatio.clamp(0.06, 1.0), 
                          child: Container(
                            width: 16,
                            decoration: BoxDecoration(
                              color: barColor, 
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(6))
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      dayName, 
                      style: TextStyle(
                        color: isDark ? Colors.grey[400] : Colors.black54, 
                        fontSize: 11, 
                        fontWeight: FontWeight.w500
                      )
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );
  }
}