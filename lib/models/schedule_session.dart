import 'package:hive/hive.dart';

part 'schedule_session.g.dart';

@HiveType(typeId: 3) // Gunakan ID berikutnya (ID 1 Run, ID 2 Budget, ID 3 Schedule)
class ScheduleSession extends HiveObject {
  @HiveField(0)
  String title;

  @HiveField(1)
  DateTime dateTime;

  @HiveField(2)
  String category; // cth: "Olahraga", "Kerja", "Keuangan"

  @HiveField(3)
  bool isCompleted;

  @HiveField(4)
  String note;

  ScheduleSession({
    required this.title,
    required this.dateTime,
    required this.category,
    this.isCompleted = false,
    this.note = '',
  });
}