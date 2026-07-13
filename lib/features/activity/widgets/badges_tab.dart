// lib/features/activity/widgets/badges_tab.dart
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../../models/run_session.dart';

class BadgesTab extends StatefulWidget {
  final bool isDark;
  final String userId; // 🟩 TAMBAHKAN PARAMETER UID PER AKUN

  const BadgesTab({super.key, required this.isDark, required this.userId});

  @override
  State<BadgesTab> createState() => _BadgesTabState();
}

class _BadgesTabState extends State<BadgesTab> {
  double _customKmTarget = 30.0; 
  final TextEditingController _targetController = TextEditingController();

  @override
  void dispose() {
    _targetController.dispose();
    super.dispose();
  }

  void _showCustomTargetDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF111322),
        title: const Text('Set Target Mandiri Bulan Ini', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: _targetController,
          keyboardType: TextInputType.number,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Contoh: 50 (dalam KM)',
            hintStyle: TextStyle(color: Colors.grey),
            enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Colors.white24)),
            focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFF22C55E))),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF3C5CE8)),
            onPressed: () {
              if (_targetController.text.isNotEmpty) {
                setState(() {
                  _customKmTarget = double.tryParse(_targetController.text) ?? _customKmTarget;
                });
              }
              Navigator.pop(context);
            },
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Color cardColor = widget.isDark ? const Color(0xFF141624) : Colors.white;
    Color textColor = widget.isDark ? Colors.white : Colors.black87;
    final now = DateTime.now();

    return ValueListenableBuilder(
      // 🟢 PATCH: Mengunci perhitungan medali pencapaian hanya dari database UID aktif
      valueListenable: Hive.box<RunSession>('run_sessions_${widget.userId}').listenable(),
      builder: (context, Box<RunSession> box, _) {
        final sessions = box.values.toList().cast<RunSession>();

        double monthlyTotalKm = 0.0;
        for (var session in sessions) {
          if (session.startTime.year == now.year && session.startTime.month == now.month) {
            monthlyTotalKm += session.distanceKm;
          }
        }

        int estimatedMonthlySteps = (monthlyTotalKm * 1330).toInt();
        double targetMandiriPercent = (monthlyTotalKm / _customKmTarget).clamp(0.0, 1.0);

        return ListView(
          padding: const EdgeInsets.all(20),
          physics: const BouncingScrollPhysics(),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(color: cardColor, borderRadius: BorderRadius.circular(20)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('🎯 Target Mandiri Bulan Ini', style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 14)),
                      InkWell(
                        onTap: _showCustomTargetDialog,
                        child: const Text('Ubah Target', style: TextStyle(color: Color(0xFF3C5CE8), fontSize: 12, fontWeight: FontWeight.bold)),
                      )
                    ],
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: targetMandiriPercent,
                    backgroundColor: widget.isDark ? Colors.white10 : Colors.black12,
                    color: const Color(0xFF3C5CE8),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${monthlyTotalKm.toStringAsFixed(1)} / $_customKmTarget KM', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      Text('${(targetMandiriPercent * 100).toInt()}% Tercapai', style: const TextStyle(color: Color(0xFF22C55E), fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text('Lemari Medali Tantangan Bulan Ini', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: textColor)),
            const SizedBox(height: 4),
            const Text('*Akan otomatis ter-reset kembali ke 0 setiap ganti bulan baru.', style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic)),
            const SizedBox(height: 16),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.85,
              children: [
                _buildBadgeCard(
                  title: 'Casual Walker',
                  subtitle: 'Target Orang Biasa\n(Total 40rb Langkah)',
                  icon: Icons.directions_walk_rounded,
                  accentColor: Colors.cyan,
                  isUnlocked: estimatedMonthlySteps >= 40000,
                  progressString: '$estimatedMonthlySteps / 40.000 steps',
                  cardColor: cardColor,
                  textColor: textColor,
                ),
                _buildBadgeCard(
                  title: 'Elite Athlete',
                  subtitle: 'Target Profesional\n(Total 130rb Langkah)',
                  icon: Icons.bolt_rounded,
                  accentColor: Colors.orange,
                  isUnlocked: estimatedMonthlySteps >= 130000,
                  progressString: '$estimatedMonthlySteps / 130.000 steps',
                  cardColor: cardColor,
                  textColor: textColor,
                ),
                _buildBadgeCard(
                  title: 'Half Marathoner',
                  subtitle: 'Sentuh Jarak Lari\n21 KM Bulan Ini',
                  icon: Icons.celebration_rounded, 
                  accentColor: const Color(0xFF22C55E),
                  isUnlocked: monthlyTotalKm >= 21.0,
                  progressString: '${monthlyTotalKm.toStringAsFixed(1)} / 21 KM',
                  cardColor: cardColor,
                  textColor: textColor,
                ),
                _buildBadgeCard(
                  title: 'Consistency King',
                  subtitle: 'Koleksi Minimal\n5 Sesi Lari Aktif',
                  icon: Icons.workspace_premium_rounded,
                  accentColor: Colors.purple,
                  isUnlocked: box.values.where((s) => s.startTime.month == now.month).length >= 5,
                  progressString: '${box.values.where((s) => s.startTime.month == now.month).length} / 5 Sesi',
                  cardColor: cardColor,
                  textColor: textColor,
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildBadgeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required bool isUnlocked,
    required String progressString,
    required Color cardColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: isUnlocked ? accentColor.withOpacity(0.4) : Colors.transparent, width: 1.5),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: isUnlocked ? accentColor.withOpacity(0.15) : Colors.white.withOpacity(0.05),
            child: Icon(
              icon, 
              color: isUnlocked ? accentColor : Colors.grey.withOpacity(0.4), 
              size: 28
            ),
          ),
          const SizedBox(height: 10),
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isUnlocked ? textColor : Colors.grey)),
          const SizedBox(height: 4),
          Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey, fontSize: 10)),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: isUnlocked ? const Color(0xFF22C55E).withOpacity(0.15) : Colors.black12,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              isUnlocked ? 'Tercapai' : progressString,
              style: TextStyle(
                fontSize: 10, 
                fontWeight: FontWeight.bold, 
                color: isUnlocked ? const Color(0xFF22C55E) : Colors.grey
              ),
            ),
          )
        ],
      ),
    );
  }
}