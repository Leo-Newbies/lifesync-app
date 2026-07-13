// lib/features/activity/widgets/weekly_progress_card.dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../models/run_session.dart'; // Pastikan jalur import ke model kamu sudah benar

class WeeklyProgressCard extends StatelessWidget {
  final bool isDark;
  const WeeklyProgressCard({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Hive.box<RunSession>('run_sessions').listenable(),
      builder: (context, Box<RunSession> box, _) {
        // 🌟 UPDATE: Menggunakan .startTime sesuai model asli kamu
        int totalSessionsThisWeek = box.values.where((session) {
          return session.startTime.isAfter(DateTime.now().subtract(const Duration(days: 7)));
        }).length;

        double progressPercent = (totalSessionsThisWeek / 5).clamp(0.0, 1.0);

        return Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF141624) : Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Weekly Progress', style: TextStyle(fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                  Text('$totalSessionsThisWeek of 5 Sessions', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 16),

              // Kalender Geser Horizontal
              SizedBox(
                height: 60,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: 30, 
                  itemBuilder: (context, index) {
                    DateTime dayTarget = DateTime.now().subtract(Duration(days: DateTime.now().weekday - 1)).add(Duration(days: index));
                    List<String> weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                    String dayName = weekdays[dayTarget.weekday - 1];
                    
                    // 🌟 UPDATE: Menggunakan .startTime untuk mendeteksi tanda centang lari harian
                    bool isDone = box.values.any((s) => 
                        s.startTime.day == dayTarget.day && 
                        s.startTime.month == dayTarget.month && 
                        s.startTime.year == dayTarget.year);

                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      child: Column(
                        children: [
                          Text('$dayName ${dayTarget.day}', style: TextStyle(fontSize: 11, color: Colors.grey[500], fontWeight: FontWeight.w500)),
                          const SizedBox(height: 8),
                          CircleAvatar(
                            radius: 12,
                            backgroundColor: isDone ? const Color(0xFF22C55E) : (isDark ? Colors.white10 : Colors.black12),
                            child: Icon(isDone ? Icons.check : Icons.minimize, size: 12, color: Colors.white),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progressPercent, 
                  minHeight: 6, 
                  backgroundColor: isDark ? Colors.black38 : Colors.grey[300], 
                  valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF22C55E))
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}