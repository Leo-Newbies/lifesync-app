import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart'; 
import 'package:firebase_auth/firebase_auth.dart'; 

import 'package:lifesync/models/budget_session.dart'; 
import 'package:lifesync/models/schedule_session.dart';
import 'package:lifesync/models/run_session.dart'; 
import 'package:lifesync/core/services/firestore_services.dart';

import '../widgets/home_header_widget.dart';
import '../widgets/progress_activity_widget.dart';
import '../widgets/quick_stats_widget.dart';
import '../widgets/weekly_reset_widget.dart';

import '../../budget/screens/budget_screen.dart';
import '../../budget/widgets/transaction_form_sheet.dart'; 
import '../../profil/profil_screen.dart';
import '../../activity/screens/activity_screen.dart'; 
import '../../schedule/screens/schedule_screen.dart';
import '../../ai/screens/ai_chat_screen.dart'; 

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0; 

  @override
  void initState() {
    super.initState();
    // 🟩 TRIGGER SINKRONISASI OTOMATIS DARI CLOUD SAAT APLIKASI DI BUKA
    _syncDataFromCloud();
  }

  void _syncDataFromCloud() async {
    final String uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    if (uid != 'guest') {
      await FirestoreService.restoreAllDataFromCloud(uid);
    }
  }

  double _getOverallProgress(double progressLari, double progressBudget, double progressJadwal) {
    double pLari = progressLari.isNaN ? 0.0 : progressLari.clamp(0.0, 1.0);
    double pBudget = progressBudget.isNaN ? 0.0 : progressBudget.clamp(0.0, 1.0);
    double pJadwal = progressJadwal.isNaN ? 0.0 : progressJadwal.clamp(0.0, 1.0);
    return (pLari + pBudget + pJadwal) / 3.0;
  }
  String _formatRupiah(num value) {
  return value.toStringAsFixed(0).replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (Match m) => '${m[1]}.',
  );
}

  void _showQuickActionMenu(BuildContext context, Color primaryBlue, bool isDark) {
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? const Color(0xFF141624) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (BuildContext modalContext) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 50, height: 5,
                  decoration: BoxDecoration(color: Colors.grey[600], borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Aksi Instan / Quick Shortcuts', 
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
              ),
              const SizedBox(height: 16),

              _buildQuickActionItem(
                icon: Icons.auto_awesome_rounded,
                color: const Color(0xFF6366F1),
                title: 'LifeSync AI Assistant',
                subtitle: 'AI Plan Generator & Smart Consultation',
                onTap: () {
                  Navigator.pop(modalContext);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const AiChatScreen()));
                },
                isDark: isDark,
              ),

              _buildQuickActionItem(
                icon: Icons.calendar_month_rounded,
                color: primaryBlue,
                title: 'Tambah Jadwal & Aktivitas',
                subtitle: 'Input agenda harian ke Universal Goals',
                onTap: () {
                  Navigator.pop(modalContext);
                  _showDirectScheduleFormSheet(context, isDark); 
                },
                isDark: isDark,
              ),

              _buildQuickActionItem(
                icon: Icons.account_balance_wallet_rounded,
                color: Colors.amber, 
                title: 'Catat Finansial & Budget',
                subtitle: 'Input pencatatan keuangan dompet digital',
                onTap: () {
                  Navigator.pop(modalContext);
                  setState(() => _currentIndex = 2); 
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: isDark ? const Color(0xFF141624) : Colors.white,
                    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                    builder: (context) => const TransactionFormSheet(),
                  );
                },
                isDark: isDark,
              ),

              _buildQuickActionItem(
                icon: Icons.directions_run_rounded,
                color: const Color(0xFF22C55E), 
                title: 'Catat Hasil Latihan Lari',
                subtitle: 'Input kilometer dan kalori olahraga hari ini',
                onTap: () {
                  Navigator.pop(modalContext);
                  setState(() => _currentIndex = 1); 
                  _showDirectRunFormSheet(context, isDark); 
                },
                isDark: isDark,
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }

  Widget _buildQuickActionItem({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      leading: CircleAvatar(
        backgroundColor: color.withOpacity(0.12),
        radius: 22,
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? Colors.white : Colors.black87)),
      subtitle: Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 11)),
      trailing: Icon(Icons.chevron_right_rounded, color: isDark ? Colors.grey : Colors.black38),
      onTap: onTap,
    );
  }

  void _showDirectScheduleFormSheet(BuildContext context, bool isDark) {
    final TextEditingController titleController = TextEditingController();
    String kategoriTerpilih = 'Olahraga';
    TimeOfDay waktuTerpilih = TimeOfDay.now();

    final List<String> daftarKategori = [
      'Olahraga', 'Meeting', 'Belajar', 'Kesehatan', 'Hiburan / Me-Time', 'Lainnya'
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF141624) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext ctx, StateSetter setModalState) {
            final bottomPadding = MediaQuery.of(context).padding.bottom;
            return Padding(
              padding: EdgeInsets.only(
                top: 24, 
                left: 20, 
                right: 20, 
                bottom: MediaQuery.of(context).viewInsets.bottom + (bottomPadding > 0 ? bottomPadding + 24 : 32)
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Tambah Jadwal Aktivitas Baru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                    decoration: InputDecoration(
                      labelText: 'Nama Aktivitas / Jadwal',
                      labelStyle: const TextStyle(color: Colors.grey),
                      filled: true,
                      fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black12.withOpacity(0.03),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Kategori Goals', style: TextStyle(fontSize: 12, color: Colors.grey[400])),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white.withOpacity(0.05) : Colors.black12.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: kategoriTerpilih,
                        dropdownColor: isDark ? const Color(0xFF141624) : Colors.white,
                        isExpanded: true,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        items: daftarKategori.map((String value) {
                          return DropdownMenuItem<String>(value: value, child: Text(value));
                        }).toList(),
                        onChanged: (newValue) {
                          setModalState(() => kategoriTerpilih = newValue!);
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    title: const Text('Jam Pelaksanaan', style: TextStyle(color: Colors.grey, fontSize: 14)),
                    subtitle: Text('${waktuTerpilih.format(context)} WIB', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    trailing: Icon(Icons.access_time_filled_rounded, color: isDark ? Colors.blueAccent : Colors.blue),
                    onTap: () async {
                      final TimeOfDay? picked = await showTimePicker(context: context, initialTime: waktuTerpilih);
                      if (picked != null) {
                        setModalState(() => waktuTerpilih = picked);
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF22C55E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                      onPressed: () async {
                        if (titleController.text.trim().isEmpty) return;
                        final String uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
                        final box = await Hive.openBox<ScheduleSession>('schedule_box_$uid');
                        
                        final now = DateTime.now();
                        final finalDateTime = DateTime(now.year, now.month, now.day, waktuTerpilih.hour, waktuTerpilih.minute);

                        final String scheduleId = DateTime.now().millisecondsSinceEpoch.toString();
                        final newSchedule = ScheduleSession(
                          title: titleController.text.trim(),
                          category: kategoriTerpilih,
                          dateTime: finalDateTime,
                          isCompleted: false,
                        );

                        await box.put(scheduleId, newSchedule);
                        await FirestoreService.syncSchedule(uid, newSchedule, scheduleId);

                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Simpan ke Jadwal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showDirectRunFormSheet(BuildContext context, bool isDark) {
    final TextEditingController distanceController = TextEditingController();
    final TextEditingController caloriesController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF141624) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        final bottomPadding = MediaQuery.of(context).padding.bottom;
        return Padding(
          padding: EdgeInsets.only(
            top: 24, 
            left: 20, 
            right: 20, 
            bottom: MediaQuery.of(context).viewInsets.bottom + (bottomPadding > 0 ? bottomPadding + 24 : 32)
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Catat Hasil Latihan Lari Baru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              TextField(
                controller: distanceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: 'Jarak Tempuh Lari (Km)',
                  labelStyle: const TextStyle(color: Colors.grey),
                  filled: true,
                  fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black12.withOpacity(0.03),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: caloriesController,
                keyboardType: TextInputType.number,
                style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                decoration: InputDecoration(
                  labelText: 'Kalori Terbakar (kcal)',
                  labelStyle: const TextStyle(color: Colors.grey),
                  filled: true,
                  fillColor: isDark ? Colors.white.withOpacity(0.05) : Colors.black12.withOpacity(0.03),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF22C55E), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  onPressed: () async {
                    final double? dist = double.tryParse(distanceController.text);
                    final int? cal = int.tryParse(caloriesController.text);
                    if (dist == null || cal == null) return;

                    final String uid = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
                    final box = await Hive.openBox<RunSession>('run_sessions_$uid');

                    final String runId = DateTime.now().millisecondsSinceEpoch.toString();
                    final newRun = RunSession(
                      id: runId,
                      startTime: DateTime.now(),
                      endTime: DateTime.now().add(const Duration(minutes: 30)),
                      routePoints: const [], 
                      distanceKm: dist,
                      durationSeconds: 1800, 
                      avgPaceMinPerKm: dist > 0 ? (30.0 / dist) : 0.0,
                      calories: cal,
                    );

                    await box.put(runId, newRun);
                    await FirestoreService.syncRun(uid, newRun, runId);

                    if (context.mounted) Navigator.pop(context);
                  },
                  child: const Text('Simpan Data Aktivitas', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              )
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    const Color primaryBlue = Color(0xFF3C5CE8);
    final Color textDark = isDark ? Colors.white : const Color(0xFF1E2022);
    final Color textGrey = isDark ? Colors.grey : const Color(0xFF8A8D9F);

    final List<Widget> screens = [
      _buildHomeBody(context, primaryBlue, textDark, textGrey, isDark), 
      const ActivityScreen(), 
      const BudgetScreen(),   
      const ProfileScreen(),  
    ];

    return Scaffold(
      extendBody: true, 
      backgroundColor: isDark ? const Color(0xFF0B0C16) : const Color(0xFFF4F6FA),
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: screens,
        ),
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 4), 
        child: FloatingActionButton(
          backgroundColor: primaryBlue,
          shape: const CircleBorder(),
          elevation: 4,
          onPressed: () => _showQuickActionMenu(context, primaryBlue, isDark), 
          child: const Icon(Icons.add, color: Colors.white, size: 30),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: _buildBottomNav(primaryBlue, isDark),
    );
  }

  Widget _buildHomeBody(BuildContext context, Color primaryBlue, Color textDark, Color textGrey, bool isDark) {
    final List<BoxShadow> premiumShadows = [
      BoxShadow(
        color: isDark ? Colors.black.withOpacity(0.4) : Colors.black.withOpacity(0.06),
        blurRadius: 16,
        spreadRadius: 1,
        offset: const Offset(0, 6),
      )
    ];

    final String userId = FirebaseAuth.instance.currentUser?.uid ?? 'guest';

    return FutureBuilder<List<Box>>(
      future: Future.wait([
        Hive.openBox<BuggetSession>('budget_box_$userId'),
        Hive.openBox<ScheduleSession>('schedule_box_$userId'),
        Hive.openBox<RunSession>('run_sessions_$userId'),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Colors.orange));
        }

        if (!snapshot.hasData) {
          return const Center(child: Text('Gagal mensinkronisasikan data akun.', style: TextStyle(color: Colors.red)));
        }

        final budgetBox = snapshot.data![0] as Box<BuggetSession>;
        final scheduleBox = snapshot.data![1] as Box<ScheduleSession>;
        final runBox = snapshot.data![2] as Box<RunSession>;

        return ValueListenableBuilder<Box<BuggetSession>>(
          valueListenable: budgetBox.listenable(),
          builder: (context, bBox, _) {
            return ValueListenableBuilder<Box<ScheduleSession>>(
              valueListenable: scheduleBox.listenable(),
              builder: (context, sBox, _) {
                return ValueListenableBuilder<Box<RunSession>>(
                  valueListenable: runBox.listenable(),
                  builder: (context, rBox, _) {
                    
                    double totalIncome = 0;
                    double totalExpense = 0;
                    final DateTime now = DateTime.now(); // 🟩 DEFINISIKAN WAKTU SEKARANG

                    // 🟩 FIX LOGIKA FILTER BULAN BERJALAN AGAR SAMA DENGAN BUDGET_SCREEN
                    for (var item in bBox.values) {
                      if (item.date.month == now.month && item.date.year == now.year) {
                        if (item.isExpense) { 
                          totalExpense += item.amount; 
                        } else { 
                          totalIncome += item.amount; 
                        }
                      }
                    }
                    double budgetTersisa = totalIncome - totalExpense;
                    double progressBudget = totalIncome > 0 ? (totalExpense / totalIncome).clamp(0.0, 1.0) : 0.0;

                    final today = DateTime.now();
                    final todaySchedules = sBox.values.where((e) =>
                        e.dateTime.day == today.day &&
                        e.dateTime.month == today.month &&
                        e.dateTime.year == today.year).toList();
                    
                    int totalJadwalHariIni = todaySchedules.length;
                    int jadwalSelesai = todaySchedules.where((e) => e.isCompleted).length;
                    double progressJadwal = totalJadwalHariIni > 0 ? (jadwalSelesai / totalJadwalHariIni) : 0.0;

                    double totalJarakLari = 0.0;
                    int totalKaloriTerbakar = 0;
                    for (var session in rBox.values) {
                      if (session.startTime.day == today.day &&
                          session.startTime.month == today.month &&
                          session.startTime.year == today.year) {
                        totalJarakLari += session.distanceKm; 
                        totalKaloriTerbakar += session.calories; 
                      }
                    }
                    double progressLari = totalJarakLari > 0 ? (totalJarakLari / 5.0).clamp(0.0, 1.0) : 0.0;

                    double overallProgress = _getOverallProgress(progressLari, progressBudget, progressJadwal);
                    
                    int sisaAktivitas = 0;
                    if (progressLari < 1.0) sisaAktivitas++;
                    sisaAktivitas += (totalJadwalHariIni - jadwalSelesai);

                    String runningSubtitle = "Progress: ${totalJarakLari.toStringAsFixed(1)} / 5 Km";
                    String budgetSubtitle = "Pengeluaran: Rp ${_formatRupiah(totalExpense)}";

                    return SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.only(top: 20.0, left: 20.0, right: 20.0, bottom: 120.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          HomeHeaderWidget(overallProgress: overallProgress, textDark: textDark, textGrey: textGrey),
                          const SizedBox(height: 24),
                          ProgressActivityWidget(overallProgress: overallProgress, sisaAktivitas: sisaAktivitas, primaryBlue: primaryBlue, textDark: textDark, isDark: isDark),
                          const SizedBox(height: 20),
                          QuickStatsWidget(budgetTersisa: budgetTersisa, totalIncome: totalIncome, kaloriTerbakar: totalKaloriTerbakar, jadwalSelesai: jadwalSelesai, totalJadwalHariIni: totalJadwalHariIni, textDark: textDark, textGrey: textGrey, isDark: isDark),
                          const SizedBox(height: 28),
                          
                          Text('Aktivasi', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textDark)),
                          const SizedBox(height: 16),
                          
                          Row(
                            children: [
                              Expanded(child: _buildMiniGridCard('Running', runningSubtitle, progressLari, Icons.directions_run_rounded, const Color(0xFF22C55E), isDark, textDark, textGrey, premiumShadows, () => setState(() => _currentIndex = 1))),
                              const SizedBox(width: 16),
                              Expanded(child: _buildMiniGridCard('Budget', budgetSubtitle, progressBudget, Icons.account_balance_wallet_rounded, Colors.amber, isDark, textDark, textGrey, premiumShadows, () => setState(() => _currentIndex = 2))),
                            ],
                          ),
                          const SizedBox(height: 28),
                          
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Schedules Timeline', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textDark)),
                              TextButton(
                                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ScheduleScreen())),
                                child: const Text('Kelola', style: TextStyle(color: Color(0xFF3C5CE8), fontWeight: FontWeight.bold)),
                              )
                            ],
                          ),
                          const SizedBox(height: 8),
                          _buildFullWidthScheduleTimeline(todaySchedules, isDark, textDark, textGrey, premiumShadows),
                          const SizedBox(height: 32),
                          _buildAiIntelligenceCard(isDark, textDark, premiumShadows),
                          const SizedBox(height: 24),
                          WeeklyResetWidget(textDark: textDark, textGrey: textGrey, isDark: isDark),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildMiniGridCard(String title, String sub, double progress, IconData icon, Color color, bool isDark, Color textDark, Color textGrey, List<BoxShadow> shadows, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF141624) : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.02)),
          boxShadow: shadows,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(backgroundColor: color.withOpacity(0.1), radius: 16, child: Icon(icon, color: color, size: 16)),
                Text('${(progress * 100).toInt()}%', style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
              ],
            ),
            const SizedBox(height: 12),
            Text(title, style: TextStyle(color: textDark, fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 2),
            Text(sub, style: TextStyle(color: textGrey, fontSize: 10, fontWeight: FontWeight.w500)),
          ],
        ),
      ),
    );
  }

  Widget _buildFullWidthScheduleTimeline(List<ScheduleSession> schedules, bool isDark, Color textDark, Color textGrey, List<BoxShadow> shadows) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141624) : Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.02)),
        boxShadow: shadows,
      ),
      child: schedules.isEmpty
          ? const Center(child: Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Text('Tidak ada jadwal tersinkron hari ini.', style: TextStyle(color: Colors.grey, fontSize: 13))))
          : ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: schedules.take(3).length, 
              itemBuilder: (context, index) {
                final item = schedules[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    children: [
                      Icon(item.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: item.isCompleted ? const Color(0xFF22C55E) : Colors.grey, size: 20),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.title, style: TextStyle(color: textDark, fontWeight: FontWeight.bold, fontSize: 14, decoration: item.isCompleted ? TextDecoration.lineThrough : null)),
                            Text(
                              'Kategori Goals • ${item.category} • Pukul ${item.dateTime.hour.toString().padLeft(2, '0')}:${item.dateTime.minute.toString().padLeft(2, '0')} WIB', 
                              style: TextStyle(color: textGrey, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  Widget _buildAiIntelligenceCard(bool isDark, Color textDark, List<BoxShadow> shadows) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AiChatScreen())),
      borderRadius: BorderRadius.circular(24),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: isDark ? [const Color(0xFF110E2D), const Color(0xFF17133C)] : [const Color(0xFFF0F4FF), Colors.white]),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: isDark ? const Color(0xFF6366F1).withOpacity(0.2) : const Color(0xFF3C5CE8).withOpacity(0.15)),
          boxShadow: shadows,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.auto_awesome_rounded, color: Color(0xFF6366F1), size: 22),
                const SizedBox(width: 10),
                Text('LifeSync AI Plan Generator', style: TextStyle(color: textDark, fontSize: 16, fontWeight: FontWeight.bold)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA500)]),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('PRO', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                )
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Minta AI membuatkan jadwal harian otomatis, optimalisasi budget finansial, atau rekomendasi jam lari Anda langsung di ruang obrolan.', 
              style: TextStyle(color: isDark ? Colors.grey[400] : const Color(0xFF55596D), fontSize: 12, height: 1.4)
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(Color primaryBlue, bool isDark) {
    return BottomAppBar(
      color: isDark ? const Color(0xFF141624) : Colors.white,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8.0,
      elevation: 10,
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        height: 60,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(Icons.home_rounded, 'Home', 0, primaryBlue),
            _buildNavItem(Icons.directions_run_rounded, 'Activity', 1, primaryBlue),
            const SizedBox(width: 40), 
            _buildNavItem(Icons.account_balance_wallet_rounded, 'Budget', 2, primaryBlue),
            _buildNavItem(Icons.person_rounded, 'Profile', 3, primaryBlue),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, String label, int index, Color primaryBlue) {
    bool isActive = _currentIndex == index;
    return InkWell(
      onTap: () => setState(() => _currentIndex = index),
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: isActive ? primaryBlue : Colors.grey, size: 24),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 10, color: isActive ? primaryBlue : Colors.grey, fontWeight: isActive ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }
}