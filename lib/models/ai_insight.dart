/// Model ringan (bukan Hive object) untuk membawa hasil "AI" 
/// dari AiSyncService ke UI (AiChatScreen).
/// Tidak disimpan ke Hive — hanya dipakai sementara di memory.
library;

class AiInsight {
  final String message;
  final List<SuggestedTask> suggestedTasks;
  final InsightType type;

  AiInsight({
    required this.message,
    this.suggestedTasks = const [],
    this.type = InsightType.general,
  });

  bool get hasActionableTasks => suggestedTasks.isNotEmpty;
}

enum InsightType {
  general,
  schedule,
  budget,
  fitness,
  weeklyReport,
}

/// Representasi jadwal yang DISARANKAN oleh AI.
/// Berbeda dari ScheduleSession (Hive model) karena ini belum
/// disimpan -- masih berupa "draft" sampai user menekan tombol konfirmasi.
class SuggestedTask {
  final String title;
  final DateTime dateTime;
  final String category;
  final String reason; // alasan AI menyarankan ini

  SuggestedTask({
    required this.title,
    required this.dateTime,
    required this.category,
    required this.reason,
  });
}
