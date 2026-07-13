import 'package:flutter/material.dart';

class QuickStatsWidget extends StatelessWidget {
  final double budgetTersisa;
  final double totalIncome;
  final int kaloriTerbakar;
  final int jadwalSelesai;
  final int totalJadwalHariIni;
  final Color textDark;
  final Color textGrey;
  final bool isDark;

  const QuickStatsWidget({
    super.key,
    required this.budgetTersisa,
    required this.totalIncome,
    required this.kaloriTerbakar,
    required this.jadwalSelesai,
    required this.totalJadwalHariIni,
    required this.textDark,
    required this.textGrey,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      // Padding vertikal dipertahankan, padding horizontal dipindahkan ke dalam agar scroll luwes
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141624) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black12.withOpacity(0.03),
        ),
      ),
      // 🟢 RESPONSIF SCROLL HORIZONTAL PREMIUM
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Padding(
          // Memberikan ruang napas di awal dan akhir scroll agar tidak menempel dinding kartu
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // 💰 1. METRIC: BUDGET LEFT (Lebar 145px agar nominal jutaan aman)
              SizedBox(
                width: 145,
                child: _buildStatItem(
                  Icons.account_balance_wallet_rounded,
                  const Color(0xFF22C55E),
                  'Budget Left',
                  'Rp${budgetTersisa.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                  'of Rp${totalIncome.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]}.')}',
                ),
              ),
              _buildDivider(),

              // 🔥 2. METRIC: CALORIES BURNED
              SizedBox(
                width: 125,
                child: _buildStatItem(
                  Icons.local_fire_department_rounded,
                  const Color(0xFFF97316),
                  'Calories Burned',
                  '$kaloriTerbakar kcal',
                  'Today',
                  highlightValue: true,
                ),
              ),
              _buildDivider(),

              // 📅 3. METRIC: SCHEDULES METRIC
              SizedBox(
                width: 125,
                child: _buildStatItem(
                  Icons.task_alt_rounded,
                  const Color(0xFF3C5CE8),
                  'Schedules Metric',
                  '$jadwalSelesai / $totalJadwalHariIni',
                  'Tasks Completed',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 40, // Sedikit ditinggikan agar pembatas terlihat elegan
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 12), // Jarak antar divider diperlonggar
      color: isDark ? Colors.white.withOpacity(0.07) : Colors.grey.withOpacity(0.18),
    );
  }

  Widget _buildStatItem(IconData icon, Color color, String title, String value, String subtitle, {bool highlightValue = false}) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        CircleAvatar(
          backgroundColor: color.withOpacity(0.1), 
          radius: 16, 
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(height: 8),
        Text(
          title, 
          style: TextStyle(fontSize: 11, color: textGrey, fontWeight: FontWeight.w500), 
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 4),
        
        // 🟢 PREVENT OVERFLOW TRICK: Dibungkus FittedBox agar angka panjang otomatis 
        // mengecil presisi menyesuaikan space box, TIDAK AKAN POTONG TITIK-TITIK (...)
        SizedBox(
          width: double.infinity,
          height: 18,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: Text(
              value,
              style: TextStyle(
                fontSize: 14, 
                fontWeight: FontWeight.bold, 
                color: highlightValue ? color : textDark,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
        
        const SizedBox(height: 2),
        Text(
          subtitle, 
          style: TextStyle(fontSize: 9, color: textGrey, fontWeight: FontWeight.w400), 
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}