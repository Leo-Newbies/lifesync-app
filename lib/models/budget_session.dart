import 'package:hive/hive.dart';

part 'budget_session.g.dart';

@HiveType(typeId: 2)
class BuggetSession extends HiveObject {
  @HiveField(0)
  double amount;

  @HiveField(1)
  String category;

  @HiveField(2)
  bool isExpense;

  @HiveField(3)
  DateTime date;

  @HiveField(4)
  String note;

  BuggetSession({
    required this.amount,
    required this.category,
    required this.isExpense,
    required this.date,
    this.note = '',
  });
}
