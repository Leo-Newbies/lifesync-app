// lib/models/run_session.dart
import 'package:hive/hive.dart';

part 'run_session.g.dart';

// ✅ FIX: RunSession pakai typeId: 1, LatLngPoint pakai typeId: 2 (sebelumnya keduanya 1 → crash)
@HiveType(typeId: 1)
class RunSession extends HiveObject {

  @HiveField(0)
  late String id;

  @HiveField(1)
  late DateTime startTime;

  @HiveField(2)
  DateTime? endTime;

  @HiveField(3)
  late List<LatLngPoint> routePoints;

  @HiveField(4)
  late double distanceKm;

  @HiveField(5)
  late int durationSeconds;

  @HiveField(6)
  late double avgPaceMinPerKm;

  @HiveField(7)
  late int calories;

  // ✅ BARU: Field index 8 untuk menyimpan path snapshot peta lokal
  @HiveField(8)
  String? mapImagePath;

  RunSession({
    required this.id,
    required this.startTime,
    this.endTime,
    required this.routePoints,
    required this.distanceKm,
    required this.durationSeconds,
    required this.avgPaceMinPerKm,
    required this.calories,
    this.mapImagePath, // ✅ Optional, tidak wajib diisi
  });

  String get formattedDuration {
    final h = durationSeconds ~/ 3600;
    final m = (durationSeconds % 3600) ~/ 60;
    final s = durationSeconds % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m ${s}s';
  }

  String get formattedPace {
    final min = avgPaceMinPerKm.floor();
    final sec = ((avgPaceMinPerKm - min) * 60).round();
    return "$min'${sec.toString().padLeft(2, '0')}\"";
  }

  String get formattedDistance => distanceKm.toStringAsFixed(2);
}

// ✅ FIX: typeId diubah dari 1 → 2 agar tidak bentrok dengan RunSession
@HiveType(typeId: 4)
class LatLngPoint extends HiveObject {

  @HiveField(0)
  late double lat;

  @HiveField(1)
  late double lng;

  @HiveField(2)
  late DateTime timestamp;

  LatLngPoint({
    required this.lat,
    required this.lng,
    required this.timestamp,
  });
}