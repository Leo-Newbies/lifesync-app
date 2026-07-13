import 'dart:math';
import 'package:hive_flutter/hive_flutter.dart';
import '../../models/run_session.dart';
import '../../models/budget_session.dart';
import 'package:lifesync/models/schedule_session.dart';
import '../../models/ai_insight.dart';

/// AiSyncService v3
/// - Waktu KETAT responsif: jadwal selalu di masa depan (jam sekarang + offset)
/// - Aktivitas sangat bervariasi: 6+ pilihan per konteks waktu, dipilih acak
/// - Pesan AI tidak monoton: semua respons punya 3-4 variasi kalimat
class AiSyncService {
  static String _uid = 'guest';
  static final Random _rng = Random();

  static void setUid(String uid) {
    _uid = uid.isEmpty ? 'guest' : uid;
  }

  // ============================================================
  // BOX GETTERS
  // ============================================================

  static Future<Box<RunSession>> get _runBox async =>
      Hive.openBox<RunSession>('run_sessions_$_uid');

  static Future<Box<BuggetSession>> get _budgetBox async =>
      Hive.openBox<BuggetSession>('budget_box_$_uid');

  static Future<Box<ScheduleSession>> get _scheduleBox async =>
      Hive.openBox<ScheduleSession>('schedule_box_$_uid');

  // ============================================================
  // WAKTU RESPONSIF — cari slot kosong mulai SEKARANG + offset
  // ============================================================

  /// Cari [count] slot jam kosong yang dimulai dari (jam sekarang + minOffsetHours).
  /// Tidak akan pernah menghasilkan jam yang sudah lewat.
  static Future<List<int>> _nextFreeSlots({
    int count = 2,
    int minOffsetHours = 1,
  }) async {
    final Box<ScheduleSession> box = await _scheduleBox;
    final now = DateTime.now();

    // Jam minimum = jam sekarang + offset  (misal 15:19 + 1 = jam 16)
    final int startHour = now.hour + minOffsetHours;

    // Kumpulkan jam yang sudah terisi hari ini
    final occupiedToday = box.values
        .where((e) =>
            e.dateTime.year == now.year &&
            e.dateTime.month == now.month &&
            e.dateTime.day == now.day)
        .map((e) => e.dateTime.hour)
        .toSet();

    final result = <int>[];

    // Scan hari ini dari startHour ke depan (bukan dari jam 7!)
    for (int h = startHour; h <= 23 && result.length < count; h++) {
      if (!occupiedToday.contains(h)) result.add(h);
    }

    // Jika hari ini tidak cukup, lanjut besok mulai jam 06:00
    if (result.length < count) {
      final tomorrow = DateTime(now.year, now.month, now.day + 1);
      final occupiedTomorrow = box.values
          .where((e) =>
              e.dateTime.year == tomorrow.year &&
              e.dateTime.month == tomorrow.month &&
              e.dateTime.day == tomorrow.day)
          .map((e) => e.dateTime.hour)
          .toSet();

      for (int h = 6; h <= 22 && result.length < count; h++) {
        if (!occupiedTomorrow.contains(h)) result.add(h);
      }
    }

    return result;
  }

  /// True jika slotHour masih belum lewat hari ini
  static bool _isToday(int slotHour) => slotHour > DateTime.now().hour;

  /// Buat DateTime dari slot jam — hari ini jika belum lewat, besok jika sudah
  static DateTime _slotToDateTime(int slotHour) {
    final now = DateTime.now();
    final base = _isToday(slotHour)
        ? now
        : DateTime(now.year, now.month, now.day + 1);
    return DateTime(base.year, base.month, base.day, slotHour);
  }

  /// Label "jam 16:00 hari ini" / "jam 06:00 besok"
  static String _slotLabel(int hour) {
    final jam = '${hour.toString().padLeft(2, '0')}:00 WIB';
    return _isToday(hour) ? 'jam $jam hari ini' : 'jam $jam besok';
  }

  // ============================================================
  // POOL AKTIVITAS BERVARIASI — dipilih acak per konteks waktu
  // ============================================================

  static String _timeContext(int hour) {
    if (hour >= 4 && hour < 9)  return 'pagi';
    if (hour >= 9 && hour < 12) return 'pagi-siang';
    if (hour >= 12 && hour < 15) return 'siang';
    if (hour >= 15 && hour < 18) return 'sore';
    if (hour >= 18 && hour < 22) return 'malam';
    return 'malam-larut';
  }

  static _Activity _pickActivity(int hour) {
    final ctx = _timeContext(hour);
    final Map<String, List<_Activity>> pool = {
      'pagi': [
        _Activity('🏃 Lari Pagi Ringan', 'Olahraga'),
        _Activity('🧘 Meditasi & Pernapasan', 'Kesehatan'),
        _Activity('📖 Baca Buku 30 Menit', 'Belajar'),
        _Activity('🥗 Meal Prep Sarapan Sehat', 'Kesehatan'),
        _Activity('📝 Tulis Jurnal Pagi', 'Hiburan / Me-Time'),
        _Activity('💪 Stretching & Pemanasan', 'Olahraga'),
      ],
      'pagi-siang': [
        _Activity('💼 Sesi Deep Work 1 Jam', 'Belajar'),
        _Activity('📊 Review Goals Mingguan', 'Belajar'),
        _Activity('📧 Balas Pesan & Email Penting', 'Meeting'),
        _Activity('🏋️ Latihan Kekuatan di Rumah', 'Olahraga'),
        _Activity('📚 Belajar Skill Baru', 'Belajar'),
        _Activity('🗂️ Rapikan & Organisir Tugas', 'Belajar'),
      ],
      'siang': [
        _Activity('🚶 Jalan Santai 20 Menit', 'Olahraga'),
        _Activity('💰 Cek & Catat Pengeluaran', 'Keuangan'),
        _Activity('🎯 Review Target Harian', 'Belajar'),
        _Activity('📞 Follow-up Hal Penting', 'Meeting'),
        _Activity('😴 Power Nap 20 Menit', 'Kesehatan'),
        _Activity('🍱 Makan Siang Sehat & Terencana', 'Kesehatan'),
      ],
      'sore': [
        _Activity('🏃 Jogging Sore', 'Olahraga'),
        _Activity('🚴 Bersepeda Santai', 'Olahraga'),
        _Activity('🧘 Yoga & Peregangan', 'Kesehatan'),
        _Activity('📖 Baca Buku Favorit', 'Hiburan / Me-Time'),
        _Activity('☕ Me-Time Tanpa Gadget', 'Hiburan / Me-Time'),
        _Activity('🎨 Aktivitas Kreatif / Hobi', 'Hiburan / Me-Time'),
        _Activity('🛒 Belanja Kebutuhan Harian', 'Lainnya'),
        _Activity('📝 Catat Ide & Rencana Besok', 'Belajar'),
      ],
      'malam': [
        _Activity('📓 Jurnal Refleksi Harian', 'Hiburan / Me-Time'),
        _Activity('📚 Belajar Online 30 Menit', 'Belajar'),
        _Activity('💰 Rekap Keuangan Hari Ini', 'Keuangan'),
        _Activity('🎵 Dengarkan Podcast / Musik', 'Hiburan / Me-Time'),
        _Activity('🌙 Rutinitas Malam & Self-care', 'Kesehatan'),
        _Activity('📋 Susun To-Do List Besok', 'Belajar'),
        _Activity('🎮 Gaming / Hiburan Terencana', 'Hiburan / Me-Time'),
        _Activity('📞 Quality Time dengan Keluarga', 'Lainnya'),
      ],
      'malam-larut': [
        _Activity('📓 Tulis Jurnal Singkat', 'Hiburan / Me-Time'),
        _Activity('🌙 Persiapkan Tidur Berkualitas', 'Kesehatan'),
        _Activity('📋 Agenda Esok Hari', 'Belajar'),
        _Activity('🧘 Relaksasi & Napas Dalam', 'Kesehatan'),
      ],
    };

    final list = pool[ctx] ?? pool['sore']!;
    final shuffled = List<_Activity>.from(list)..shuffle(_rng);
    return shuffled.first;
  }

  // ============================================================
  // VARIASI KALIMAT
  // ============================================================

  static String _pick(List<String> opts) => opts[_rng.nextInt(opts.length)];

  static String _greetByTime() {
    final h = DateTime.now().hour;
    if (h < 9)  return _pick(['Wah, semangat dari pagi! 🌅', 'Pagi yang produktif nih! ☀️', 'Udah aktif dari tadi pagi ya!']);
    if (h < 12) return _pick(['Masih pagi, waktu masih panjang!', 'Oke siap, mari susun harimu! 💪', 'Pagi yang pas untuk mulai planning!']);
    if (h < 15) return _pick(['Siang-siang minta jadwal, mantap!', 'Selamat siang! Masih bisa produktif nih.', 'Hari masih panjang, yuk isi waktunya! 🎯']);
    if (h < 18) return _pick(['Sore yang bagus untuk gerak! 🌤️', 'Sore ini masih bisa produktif banget!', 'Ayo manfaatkan sore hari! ⚡']);
    if (h < 21) return _pick(['Malam pun tetap semangat ya! 🌙', 'Malam ini masih ada waktu produktif lho.', 'Yuk akhiri hari dengan hal bermanfaat! ✨']);
    return _pick(['Sudah malam nih, masih mau produktif? Salut! 🌟', 'Malam-malam masih aktif, keren! 🦉']);
  }

  // ============================================================
  // DATA AGGREGATION
  // ============================================================

  static Future<double> _totalKmThisWeek() async {
    final Box<RunSession> box = await _runBox;
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    double total = 0.0;
    for (final item in box.values) {
      if (item.startTime.isAfter(weekAgo)) total += item.distanceKm;
    }
    return total;
  }

  static Future<int> _totalCaloriesThisWeek() async {
    final Box<RunSession> box = await _runBox;
    final weekAgo = DateTime.now().subtract(const Duration(days: 7));
    int total = 0;
    for (final item in box.values) {
      if (item.startTime.isAfter(weekAgo)) total += item.calories;
    }
    return total;
  }

  static Future<_MonthlyBudget> _budgetThisMonth() async {
    final Box<BuggetSession> box = await _budgetBox;
    final now = DateTime.now();
    double income = 0, expense = 0;
    for (var item in box.values) {
      if (item.date.month == now.month && item.date.year == now.year) {
        if (item.isExpense) expense += item.amount;
        else income += item.amount;
      }
    }
    return _MonthlyBudget(income: income, expense: expense);
  }

  static Future<List<ScheduleSession>> _pendingSchedules() async {
    final Box<ScheduleSession> box = await _scheduleBox;
    final list = box.values.where((e) => !e.isCompleted).toList();
    list.sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return list;
  }

  // ============================================================
  // INTENT DETECTION
  // ============================================================

  static InsightType _detectIntent(String text) {
    final t = text.toLowerCase();
    const scheduleKw = [
      'jadwal', 'agenda', 'rencana', 'efektif', 'waktu', 'kapan', 'susun',
      'plan', 'kegiatan', 'aktivitas', 'buatin', 'bikin', 'tambah', 'saran',
      'besok', 'hari ini', 'nanti', 'malam ini', 'sore ini', 'pagi ini',
    ];
    const budgetKw = [
      'budget', 'uang', 'keuangan', 'hemat', 'pengeluaran', 'boros', 'tabung',
      'finansial', 'duit', 'rupiah', 'nabung', 'bayar', 'bayarin',
    ];
    const fitnessKw = [
      'lari', 'olahraga', 'workout', 'kalori', 'fitness', 'gym', 'latihan',
      'jogging', 'running', 'km', 'sepeda', 'renang', 'push up', 'sit up',
    ];
    const reportKw = [
      'minggu ini', 'evaluasi', 'laporan', 'progress', 'ringkasan',
      'rekap', 'summary', 'resume', 'gimana', 'bagaimana',
    ];

    if (reportKw.any((k) => t.contains(k))) return InsightType.weeklyReport;
    if (scheduleKw.any((k) => t.contains(k))) return InsightType.schedule;
    if (budgetKw.any((k) => t.contains(k))) return InsightType.budget;
    if (fitnessKw.any((k) => t.contains(k))) return InsightType.fitness;
    return InsightType.general;
  }

  // ============================================================
  // MAIN ENTRY POINT
  // ============================================================

  static Future<AiInsight> respondTo(String userMessage) async {
    final intent = _detectIntent(userMessage);
    switch (intent) {
      case InsightType.schedule:    return _handleScheduleIntent();
      case InsightType.budget:      return _handleBudgetIntent();
      case InsightType.fitness:     return _handleFitnessIntent();
      case InsightType.weeklyReport: return _handleWeeklyReport();
      case InsightType.general:     return _handleGeneral();
    }
  }

  // ============================================================
  // HANDLERS
  // ============================================================

  static Future<AiInsight> _handleScheduleIntent() async {
    final pending  = await _pendingSchedules();

    // Minimum 1 jam dari sekarang, slot ke-2 minimal 2 jam dari sekarang
    final slots = await _nextFreeSlots(count: 2, minOffsetHours: 1);

    if (slots.isEmpty) {
      return AiInsight(
        message: _pick([
          'Jadwalmu hari ini udah penuh total! Tidak ada slot kosong hingga tengah malam. Kamu luar biasa sibuk! 😄 Mau saya cariin slot besok?',
          'Wah, schedule-mu packed banget hari ini. Mau saya cek slot kosong besok?',
          'Hari ini kepadatan penuh! Semua jam terisi. Hebat! Tapi jangan lupa istirahat ya. 😄',
        ]),
        type: InsightType.schedule,
      );
    }

    final greeting = _greetByTime();
    final suggestions = <SuggestedTask>[];
    final slotLines = <String>[];

    // Pastikan slot ke-2 minimal 1 jam setelah slot ke-1
    final int slot1 = slots[0];
    final int slot2 = slots.length > 1
        ? (slots[1] > slot1 ? slots[1] : slot1 + 1)
        : slot1 + 1;

    final activitySlots = [slot1, if (slot2 <= 23) slot2];

    for (final hour in activitySlots) {
      final act = _pickActivity(hour);
      final dt  = _slotToDateTime(hour);
      suggestions.add(SuggestedTask(
        title:    act.title,
        dateTime: dt,
        category: act.category,
        reason:   '${_slotLabel(hour)} cocok untuk "${act.title}"',
      ));
      slotLines.add('• ${act.title}  →  ${_slotLabel(hour)}');
    }

    String pendingNote = '';
    if (pending.isNotEmpty) {
      pendingNote = '\n\n' + _pick([
        'Ngomong-ngomong, kamu masih punya ${pending.length} tugas belum selesai, yang terdekat: "${pending.first.title}".',
        'Oh iya, ada ${pending.length} jadwal tertunda nih — salah satunya "${pending.first.title}". Jangan lupa ya!',
        'FYI: ${pending.length} tugas pending yang belum beres, terdekat "${pending.first.title}".',
      ]);
    }

    final mid = _pick([
      'Saya pilihkan aktivitas yang pas buat waktu kamu sekarang:',
      'Nih, rekomendasi yang saya susun berdasarkan jam kamu sekarang:',
      'Yuk isi waktu kosongmu dengan ini:',
      'Berikut yang saya sarankan sesuai waktu sekarang:',
      'Saya sudah carikan slot terbaik buat kamu:',
    ]);

    final closing = _pick([
      'Ketuk tombol hijau di bawah untuk langsung simpan ke jadwal! ✅',
      'Tap tombol di bawah — langsung masuk ke Schedules Timeline! 🗓️',
      'Satu ketuk, jadwal tersimpan otomatis. Siap? 👇',
      'Klik tombol daftar di bawah kalau mau langsung disimpan ya! 📌',
    ]);

    return AiInsight(
      message: '$greeting $mid\n\n${slotLines.join('\n')}$pendingNote\n\n$closing',
      suggestedTasks: suggestions,
      type: InsightType.schedule,
    );
  }

  static Future<AiInsight> _handleBudgetIntent() async {
    final budget  = await _budgetThisMonth();
    final income  = budget.income;
    final expense = budget.expense;
    final ratio   = income > 0 ? (expense / income) : 0.0;
    final sisa    = income - expense;

    String verdict;
    final suggestions = <SuggestedTask>[];

    if (income == 0) {
      verdict = _pick([
        'Belum ada data pemasukan bulan ini. Yuk catat dulu di menu Budget biar saya bisa analisa lebih akurat! 📊',
        'Data pemasukan masih kosong nih. Input dulu biar saya bisa kasih saran yang tepat ya. 💡',
        'Hmm, belum ada pemasukan tercatat. Coba catat pemasukan bulan ini dulu di menu Budget ya!',
      ]);
    } else if (ratio >= 0.9) {
      verdict = _pick([
        '🚨 Waspada! Pengeluaran sudah ${(ratio * 100).toStringAsFixed(0)}% dari pemasukan — zona merah! Saya sarankan rem pengeluaran non-esensial sekarang.',
        '⚠️ ${(ratio * 100).toStringAsFixed(0)}% pemasukan bulan ini sudah keluar. Kondisi kritis, perlu evaluasi segera!',
        '🔴 Pengeluaran hampir menyamai pemasukan (${(ratio * 100).toStringAsFixed(0)}%)! Sisa cuma Rp ${sisa.toStringAsFixed(0)}. Perlu action sekarang!',
      ]);
      final slots = await _nextFreeSlots(count: 1, minOffsetHours: 1);
      final hour  = slots.isNotEmpty ? slots.first : 20;
      suggestions.add(SuggestedTask(
        title: '🚨 Evaluasi Budget Mendesak',
        dateTime: _slotToDateTime(hour),
        category: 'Keuangan',
        reason: 'Rasio pengeluaran kritis: ${(ratio * 100).toStringAsFixed(0)}%',
      ));
    } else if (ratio >= 0.7) {
      verdict = _pick([
        'Pengeluaran di ${(ratio * 100).toStringAsFixed(0)}% dari pemasukan. Masih aman, tapi perlu lebih ketat nih. Sisa: Rp ${sisa.toStringAsFixed(0)}.',
        '${(ratio * 100).toStringAsFixed(0)}% sudah terpakai bulan ini. Aman tapi hati-hati, sisa budget Rp ${sisa.toStringAsFixed(0)}.',
      ]);
      final slots = await _nextFreeSlots(count: 1, minOffsetHours: 1);
      final hour  = slots.isNotEmpty ? slots.first : 20;
      suggestions.add(SuggestedTask(
        title: '💰 Review Pengeluaran Bulanan',
        dateTime: _slotToDateTime(hour),
        category: 'Keuangan',
        reason: 'Rasio ${(ratio * 100).toStringAsFixed(0)}% — waktunya evaluasi',
      ));
    } else {
      verdict = _pick([
        'Keuanganmu sehat banget! Pengeluaran cuma ${(ratio * 100).toStringAsFixed(0)}% dari pemasukan. Sisa Rp ${sisa.toStringAsFixed(0)} — pertahankan! 💪',
        '✅ Budget terkontrol di ${(ratio * 100).toStringAsFixed(0)}%. Sisa Rp ${sisa.toStringAsFixed(0)} — keren banget!',
        '🟢 Kondisi keuangan sangat baik. Hanya ${(ratio * 100).toStringAsFixed(0)}% yang keluar. Sisa Rp ${sisa.toStringAsFixed(0)}. Jaga terus ya!',
      ]);
    }

    return AiInsight(
      message: verdict,
      suggestedTasks: suggestions,
      type: InsightType.budget,
    );
  }

  static Future<AiInsight> _handleFitnessIntent() async {
    final totalKm       = await _totalKmThisWeek();
    final totalCalories = await _totalCaloriesThisWeek();
    const target        = 10.0;

    String message;
    final suggestions = <SuggestedTask>[];
    final slots = await _nextFreeSlots(count: 1, minOffsetHours: 1);
    final hour  = slots.isNotEmpty ? slots.first : 6;
    final dt    = _slotToDateTime(hour);
    final label = _slotLabel(hour);

    if (totalKm == 0) {
      message = _pick([
        'Minggu ini belum ada sesi lari sama sekali nih. Yuk mulai dari yang ringan! 🏃',
        'Belum ada catatan lari minggu ini. Tidak ada yang terlambat untuk memulai! 💪',
        'Nol km nih minggu ini. Ayo gerak sedikit — mulai dari 2 km dulu tidak apa-apa! 🎯',
      ]);
      suggestions.add(SuggestedTask(
        title: '🏃 Lari Santai 2km — Awal yang Baik',
        dateTime: dt,
        category: 'Olahraga',
        reason: 'Mulai dari ringan dulu — $label',
      ));
    } else if (totalKm < target) {
      final sisa = target - totalKm;
      message = _pick([
        'Sudah lari ${totalKm.toStringAsFixed(1)} km minggu ini — bagus! Tinggal ${sisa.toStringAsFixed(1)} km lagi ke target $target km. 🎯',
        'Progress: ${totalKm.toStringAsFixed(1)} / $target km dan sudah bakar $totalCalories kalori. Kurang ${sisa.toStringAsFixed(1)} km lagi. Kejar yuk! 🔥',
        '${totalKm.toStringAsFixed(1)} km tercatat minggu ini. $totalCalories kalori terbakar! Sisa ${sisa.toStringAsFixed(1)} km lagi untuk capai target. 💪',
      ]);
      suggestions.add(SuggestedTask(
        title: '🏃 Lari ${sisa.toStringAsFixed(1)}km — Kejar Target!',
        dateTime: dt,
        category: 'Olahraga',
        reason: 'Kurang ${sisa.toStringAsFixed(1)} km dari target — $label',
      ));
    } else {
      message = _pick([
        '🏆 Target mingguan tercapai! ${totalKm.toStringAsFixed(1)} km dan $totalCalories kalori. Luar biasa! Istirahat aktif besok ya.',
        'Mantap banget! Target $target km sudah terlewati dengan ${totalKm.toStringAsFixed(1)} km. Tubuh butuh recovery juga lho! 🌟',
        '💪 ${totalKm.toStringAsFixed(1)} km minggu ini — jauh di atas target! $totalCalories kalori terbakar. Kamu keren!',
      ]);
    }

    return AiInsight(
      message: message,
      suggestedTasks: suggestions,
      type: InsightType.fitness,
    );
  }

  static Future<AiInsight> _handleWeeklyReport() async {
    final totalKm       = await _totalKmThisWeek();
    final totalCalories = await _totalCaloriesThisWeek();
    final budget        = await _budgetThisMonth();
    final pending       = await _pendingSchedules();
    final income  = budget.income;
    final expense = budget.expense;

    final intro = _pick([
      '📋 Oke, ini rekap minggu kamu:',
      '📊 Berikut ringkasan performa minggu ini:',
      '🗂️ Laporan mingguan kamu sudah siap!',
      '📈 Ini progress kamu minggu ini:',
    ]);

    final sb = StringBuffer();
    sb.writeln(intro);
    sb.writeln();
    sb.writeln('🏃 Lari       : ${totalKm.toStringAsFixed(1)} km  •  $totalCalories kalori');
    sb.writeln('💰 Keuangan   : Rp ${income.toStringAsFixed(0)} masuk  •  Rp ${expense.toStringAsFixed(0)} keluar');
    sb.writeln('📅 Pending    : ${pending.length} jadwal belum selesai');
    sb.writeln();

    if (pending.length > 5) {
      sb.write(_pick([
        '💡 Fokus utama: selesaikan dulu ${pending.length} jadwal tertunda sebelum tambah yang baru.',
        '⚡ Prioritas minggu ini: beresin backlog ${pending.length} tugas dulu. Satu-satu pasti bisa!',
      ]));
    } else if (totalKm < 5) {
      sb.write(_pick([
        '💡 Fokus utama: tingkatkan aktivitas lari — masih jauh dari target sehat mingguan.',
        '🏃 Saran: tambah sesi lari minggu ini. Target 10 km/minggu masih bisa dikejar!',
      ]));
    } else if (income > 0 && expense / income > 0.8) {
      sb.write(_pick([
        '💡 Fokus utama: kendalikan pengeluaran — rasio sudah cukup tinggi di ${((expense / income) * 100).toStringAsFixed(0)}%.',
        '💰 Saran: review kategori pengeluaran, sudah ${((expense / income) * 100).toStringAsFixed(0)}% dari pemasukan keluar.',
      ]));
    } else {
      sb.write(_pick([
        '✅ Semua area seimbang. Kamu mengelola hidup dengan baik minggu ini! Pertahankan!',
        '🎉 Minggu produktif! Lari ✅ Keuangan ✅ Jadwal ✅ — Keren banget!',
        '🌟 Performa minggu ini solid. Tidak ada area yang perlu khawatir. Terus begini ya!',
      ]));
    }

    return AiInsight(message: sb.toString(), type: InsightType.weeklyReport);
  }

  static Future<AiInsight> _handleGeneral() async {
    final totalKm = await _totalKmThisWeek();
    final pending = await _pendingSchedules();
    final greeting = _greetByTime();

    return AiInsight(
      message: _pick([
        '$greeting Saya bisa bantu soal jadwal, keuangan, atau olahraga kamu.\n\n'
        'Coba tanya:\n• "buatin jadwal sore ini"\n• "cek kondisi budget bulan ini"\n• "rekap progress minggu ini"\n\n'
        '📍 Sekilas: ${totalKm.toStringAsFixed(1)} km lari minggu ini • ${pending.length} jadwal pending.',

        '$greeting Mau saya bantu apa hari ini? 😊\n\n'
        'Bisa tanya:\n• "saran aktivitas malam ini"\n• "kondisi keuangan bulan ini?"\n• "evaluasi minggu ini"\n\n'
        '📍 Data kamu: ${totalKm.toStringAsFixed(1)} km lari • ${pending.length} tugas belum selesai.',

        '$greeting Saya siap membantu! Tanya aja soal:\n'
        '• Jadwal & aktivitas harian\n• Budget & keuangan\n• Progress olahraga\n\n'
        '📍 Saat ini: ${totalKm.toStringAsFixed(1)} km lari minggu ini • ${pending.length} pending tasks.',
      ]),
      type: InsightType.general,
    );
  }
}

// ============================================================
// HELPER CLASSES
// ============================================================

class _Activity {
  final String title;
  final String category;
  _Activity(this.title, this.category);
}

class _MonthlyBudget {
  final double income;
  final double expense;
  _MonthlyBudget({required this.income, required this.expense});
}