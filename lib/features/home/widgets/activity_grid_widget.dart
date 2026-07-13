import 'package:flutter/material.dart';
import '../../schedule/screens/schedule_screen.dart'; // 🟢 Import halaman jadwal baru

class ActivityGridWidget extends StatelessWidget {
  final double jarakLari;
  final double progressLari;
  final double totalExpense;
  final double progressBudget;
  final int totalJadwalHariIni;
  final int jadwalSelesai;
  final double progressJadwal;
  final Color textDark;
  final Color textGrey;
  final bool isDark;
  final Function(int) onTabTargetChanged;

  const ActivityGridWidget({
    super.key,
    required this.jarakLari,
    required this.progressLari,
    required this.totalExpense,
    required this.progressBudget,
    required this.totalJadwalHariIni,
    required this.jadwalSelesai,
    required this.progressJadwal,
    required this.textDark,
    required this.textGrey,
    required this.isDark,
    required this.onTabTargetChanged,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 16,
      mainAxisSpacing: 16,
      children: [
        // --- 1. CARD RUNNING / JOGGING ---
        _buildMenuCard(
          context,
          title: 'Running',
          subtitle: '${jarakLari.toStringAsFixed(1)} Km',
          progress: progressLari,
          icon: Icons.directions_run_rounded,
          iconColor: const Color(0xFF22C55E),
          onTap: () => onTabTargetChanged(1), // Pindah ke tab Running di PageView utama
        ),

        // --- 2. CARD BUDGET / WALLET ---
        _buildMenuCard(
          context,
          title: 'Budget',
          subtitle: 'Rp ${totalExpense.toStringAsFixed(0)}',
          progress: progressBudget,
          icon: Icons.account_balance_wallet_rounded,
          iconColor: Colors.orangeAccent,
          onTap: () => onTabTargetChanged(2), // Pindah ke tab Budget di PageView utama
        ),

        // --- 3. CARD SCHEDULES / JADWAL GOALS (DITUTUT UNTUK DISINKRONKAN) ---
        _buildMenuCard(
          context,
          title: 'Jadwal',
          subtitle: '$jadwalSelesai/$totalJadwalHariIni Selesai',
          progress: progressJadwal,
          icon: Icons.calendar_month_rounded,
          iconColor: Colors.lightBlueAccent,
          // 🟢 KETIKA DIKLIK: Membuka Halaman Manajemen Jadwal & Goals kamu
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ScheduleScreen()),
            );
          },
        ),

        // --- 4. CARD SETTINGS / ANALYTICS ---
        _buildMenuCard(
          context,
          title: 'Analytics',
          subtitle: 'Goal Review',
          progress: (progressLari + progressBudget + progressJadwal) / 3,
          icon: Icons.analytics_rounded,
          iconColor: Colors.purpleAccent,
          onTap: () => onTabTargetChanged(3),
        ),
      ],
    );
  }

  Widget _buildMenuCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required double progress,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF141624) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? Colors.white10 : Colors.black12.withOpacity(0.05)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: iconColor.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: TextStyle(color: iconColor, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: textDark, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(color: textGrey, fontSize: 12)),
              ],
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress.clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: isDark ? Colors.white10 : Colors.black12.withOpacity(0.05),
                valueColor: AlwaysStoppedAnimation<Color>(iconColor),
              ),
            ),
          ],
        ),
      ),
    );
  }
}