// lib/features/activity/screens/activity_screen.dart
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:lifesync/models/run_session.dart';
import 'package:lifesync/core/services/firestore_services.dart';

import '../widgets/weekly_summary_card.dart';
import '../widgets/map_view_widget.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  static const LatLng initialPosition = LatLng(-6.2088, 106.8456);

  Set<Polyline> _polylines = {};
  List<LatLng> _polylineCoordinates = [];

  StreamSubscription<Position>? _gpsStreamSubscription;
  Position? _lastRecordedPosition;

  late TabController _tabController;
  bool _isTracking = false;
  double _distanceKm = 0.0;
  int _caloriesBurned = 0;
  final double _userWeight = 65.0;

  Timer? _timer;
  int _secondsElapsed = 0;
  String _durationDisplay = "00:00:00";

  late String _userId;
  late Future<Box<RunSession>> _runBoxFuture;

  final String _darkMapStyleJson = '''
  [
    {"elementType": "geometry", "stylers": [{"color": "#0b0c16"}]},
    {"elementType": "labels.text.fill", "stylers": [{"color": "#8ec3b9"}]},
    {"elementType": "labels.text.stroke", "stylers": [{"color": "#1a1b26"}]},
    {"featureType": "landscape", "elementType": "geometry", "stylers": [{"color": "#121324"}]},
    {"featureType": "poi", "elementType": "geometry", "stylers": [{"color": "#1d1f38"}]},
    {"featureType": "road", "elementType": "geometry", "stylers": [{"color": "#1f2335"}]},
    {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#07080f"}]}
  ]
  ''';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _userId = FirebaseAuth.instance.currentUser?.uid ?? 'guest';
    _runBoxFuture = Hive.openBox<RunSession>('run_sessions_$_userId');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _gpsStreamSubscription?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _updateMapTheme(bool isDark) {
    if (_mapController == null) return;
    if (isDark) {
      _mapController!.setMapStyle(_darkMapStyleJson);
    } else {
      _mapController!.setMapStyle("[]");
    }
  }

  void handleStartRun() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) return;
    }

    setState(() {
      _isTracking = !_isTracking;
      if (_isTracking) {
        _polylineCoordinates.clear();
        _polylines.clear();
        _distanceKm = 0.0;
        _caloriesBurned = 0;
        _secondsElapsed = 0;
        _durationDisplay = "00:00:00";
        _lastRecordedPosition = null;

        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          setState(() {
            _secondsElapsed++;
            int hrs = _secondsElapsed ~/ 3600;
            int mins = (_secondsElapsed % 3600) ~/ 60;
            int secs = _secondsElapsed % 60;
            _durationDisplay = "${hrs.toString().padLeft(2, '0')}:${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}";
          });
        });

        _gpsStreamSubscription = Geolocator.getPositionStream(
          locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, distanceFilter: 2),
        ).listen((Position position) {
          if (!mounted) return;
          LatLng currentLatLng = LatLng(position.latitude, position.longitude);

          if (_lastRecordedPosition != null) {
            double distanceBetweenMeters = Geolocator.distanceBetween(
              _lastRecordedPosition!.latitude, _lastRecordedPosition!.longitude,
              position.latitude, position.longitude,
            );
            if (distanceBetweenMeters > 1.5) {
              _distanceKm += distanceBetweenMeters / 1000;
              _caloriesBurned = (_distanceKm * _userWeight * 1.03).toInt();
            }
          }

          _lastRecordedPosition = position;
          _polylineCoordinates.add(currentLatLng);

          setState(() {
            _polylines = {
              Polyline(
                polylineId: const PolylineId('jejak_lari_lifesync'),
                points: _polylineCoordinates,
                color: const Color(0xFF22C55E),
                width: 5,
                startCap: Cap.roundCap,
                endCap: Cap.roundCap,
              ),
            };
          });

          _mapController?.animateCamera(CameraUpdate.newLatLng(currentLatLng));
        });
      } else {
        _stopAndCaptureSession();
      }
    });
  }

  void _stopAndCaptureSession() async {
    Uint8List? mapImageBytes;
    try {
      if (_mapController != null) {
        mapImageBytes = await _mapController!.takeSnapshot();
      }
    } catch (e) {
      debugPrint("Gagal mengambil snapshot peta: $e");
    }

    double calculatedPace = _distanceKm > 0 ? (_secondsElapsed / 60) / _distanceKm : 0.0;
    final String runIdStr = DateTime.now().millisecondsSinceEpoch.toString();

    // Simpan gambar snapshot ke lokal direktori aplikasi jika tersedia
    String? localImagePath;
    if (mapImageBytes != null) {
      try {
        final docDir = await getApplicationDocumentsDirectory();
        final imageFile = File('${docDir.path}/map_snap_$runIdStr.png');
        await imageFile.writeAsBytes(mapImageBytes);
        localImagePath = imageFile.path;
      } catch (e) {
        debugPrint("Gagal menyimpan file gambar lokal: $e");
      }
    }

    final newSession = RunSession(
      id: runIdStr,
      startTime: DateTime.now().subtract(Duration(seconds: _secondsElapsed)),
      endTime: DateTime.now(),
      routePoints: const [],
      distanceKm: _distanceKm,
      durationSeconds: _secondsElapsed,
      avgPaceMinPerKm: calculatedPace,
      calories: _caloriesBurned,
      // Pastikan model RunSession Anda memiliki field mapImagePath jika ingin menyimpan path lokal gambarnya
    );

    final box = Hive.box<RunSession>('run_sessions_$_userId');
    await box.put(runIdStr, newSession);
    await FirestoreService.syncRun(_userId, newSession, runIdStr);

    _timer?.cancel();
    _gpsStreamSubscription?.cancel();
    setState(() => _isTracking = false);

    if (mounted) {
      _showStravaStyleSummary(newSession, mapImageBytes);
    }
  }

  Future<void> _shareExistingImage(String? path, RunSession session) async {
    if (path == null || !File(path).existsSync()) {
      // Jika path kosong, buat share teks biasa
      await Share.share('Saya lari sejauh ${session.distanceKm.toStringAsFixed(2)} KM bersama LifeSync! 🏃‍♂️🔥');
      return;
    }
    await Share.shareXFiles(
      [XFile(path)],
      text: 'Saya baru saja lari sejauh ${session.distanceKm.toStringAsFixed(2)} KM bersama LifeSync! 🏃‍♂️🔥',
    );
  }

  Future<void> _captureAndShareSummary(GlobalKey shareKey, RunSession session) async {
    try {
      final RenderRepaintBoundary? boundary = shareKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      final pngBytes = byteData!.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/lifesync_run_${session.id}.png').create();
      await file.writeAsBytes(pngBytes);

      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'Saya baru saja lari sejauh ${session.distanceKm.toStringAsFixed(2)} KM bersama LifeSync! 🏃‍♂️🔥',
      );
    } catch (e) {
      debugPrint("Gagal membagikan gambar: $e");
    }
  }

  void _showStravaStyleSummary(RunSession session, Uint8List? mapSnapshot) {
    final GlobalKey cardShareKey = GlobalKey();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        double currentPace = session.avgPaceMinPerKm;
        int mins = currentPace.toInt();
        int secs = ((currentPace - mins) * 60).toInt();

        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF141624),
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: EdgeInsets.only(
            left: 24, right: 24, top: 24,
            bottom: MediaQuery.of(context).padding.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[600], borderRadius: BorderRadius.circular(10))),
              const SizedBox(height: 20),
              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.workspace_premium_rounded, color: Colors.orange, size: 24),
                  SizedBox(width: 8),
                  Text('RINGKASAN AKTIVITAS LARI', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
                ],
              ),
              const SizedBox(height: 20),

              RepaintBoundary(
                key: cardShareKey,
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFC4C02), Color(0xFFE23B00)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 5))],
                  ),
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('LIFESYNC RUN', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 18, fontStyle: FontStyle.italic, letterSpacing: 1)),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(8)),
                            child: const Text('PRO', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          )
                        ],
                      ),
                      const SizedBox(height: 20),

                      Container(
                        height: 160, width: double.infinity,
                        decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), color: const Color(0xFF0F111E)),
                        clipBehavior: Clip.antiAlias,
                        child: mapSnapshot != null
                            ? Image.memory(mapSnapshot, fit: BoxFit.cover)
                            : const Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.map_rounded, color: Colors.white60, size: 32),
                                    SizedBox(height: 6),
                                    Text('Memuat rute GPS...', style: TextStyle(color: Colors.white60, fontSize: 11)),
                                  ],
                                ),
                              ),
                      ),
                      const SizedBox(height: 20),

                      Text('${session.distanceKm.toStringAsFixed(2)}', style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.w900, height: 1)),
                      const Text('KILOMETER', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
                      const SizedBox(height: 20),
                      const Divider(color: Colors.white24, height: 1),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _buildStravaStatItem('Kecepatan (Pace)', '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')} /Km'),
                          _buildStravaStatItem('Durasi Waktu', _durationDisplay),
                          _buildStravaStatItem('Kalori', '${session.calories} Kcal'),
                        ],
                      )
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Color(0xFFFC4C02)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => _captureAndShareSummary(cardShareKey, session),
                      icon: const Icon(Icons.share_rounded, color: Color(0xFFFC4C02)),
                      label: const Text('Bagikan Gambar', style: TextStyle(color: Color(0xFFFC4C02), fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF22C55E),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Selesai', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _buildStravaStatItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 10, fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final Color bgPageColor = isDark ? const Color(0xFF0B0C16) : const Color(0xFFF4F6FA);
    final Color appBarBg = isDark ? const Color(0xFF0B0C16) : Colors.white;
    final Color mainTextColor = isDark ? Colors.white : const Color(0xFF1A1D26);

    return FutureBuilder<Box<RunSession>>(
      future: _runBoxFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: bgPageColor,
            body: const Center(child: CircularProgressIndicator(color: Color(0xFF22C55E))),
          );
        }

        final Box<RunSession> openBox = snapshot.data!;

        return Scaffold(
          backgroundColor: bgPageColor,
          body: Stack(
            children: [
              Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                  backgroundColor: appBarBg,
                  elevation: 0,
                  title: Padding(
                    padding: const EdgeInsets.only(top: 12.0),
                    child: Text('Aktivitas Lari', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: mainTextColor)),
                  ),
                  centerTitle: true,
                  bottom: TabBar(
                    controller: _tabController,
                    isScrollable: false,
                    indicatorColor: const Color(0xFF22C55E),
                    labelColor: const Color(0xFF22C55E),
                    unselectedLabelColor: Colors.grey,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                    tabs: const [
                      Tab(text: 'Ringkasan'),
                      Tab(text: 'Riwayat'),
                      Tab(text: 'Statistik'),
                      Tab(text: 'Lencana'),
                    ],
                  ),
                ),
                body: TabBarView(
                  controller: _tabController,
                  physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
                  children: [
                    ValueListenableBuilder(
                      valueListenable: openBox.listenable(),
                      builder: (context, Box<RunSession> box, _) {
                        return _buildOverviewTab(isDark, box);
                      },
                    ),
                    _buildHistoryTab(isDark, openBox),
                    _buildStatisticsTab(isDark, openBox),
                    _buildBadgesPlaceholder(isDark),
                  ],
                ),
              ),
              if (_isTracking)
                Positioned.fill(
                  child: GoogleMap(
  initialCameraPosition: const CameraPosition(target: initialPosition, zoom: 16.5),
  onMapCreated: (controller) {
    _mapController = controller;
    _updateMapTheme(isDark);
  },
  polylines: _polylines,
  myLocationEnabled: true,
  zoomControlsEnabled: false,
  myLocationButtonEnabled: false,
),
                ),
              if (_isTracking) _buildImmersiveRunningHud(),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverviewTab(bool isDark, Box<RunSession> runBox) {
    final Color mainTextColor = isDark ? Colors.white : const Color(0xFF1A1D26);

    // Menyaring sesi hanya untuk minggu ini (Senin - Minggu)
    final DateTime now = DateTime.now();
    final DateTime seninMingguIni = now.subtract(Duration(days: now.weekday - 1));
    final DateTime startOfWeek = DateTime(seninMingguIni.year, seninMingguIni.month, seninMingguIni.day);

    final weeklyRuns = runBox.values.where((run) => run.startTime.isAfter(startOfWeek)).toList();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(top: 20, left: 20, right: 20, bottom: 130),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          WeeklySummaryCard(isDark: isDark, allRuns: weeklyRuns),
          const SizedBox(height: 20),
          _buildDynamicFlameWeeklyProgress(runBox.values.toList(), isDark),
          const SizedBox(height: 24),
          Text("Lari Hari Ini", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: mainTextColor)),
          const SizedBox(height: 12),
          MapViewWidget(
            initialPosition: initialPosition,
            onMapCreated: (controller) {
              _mapController = controller;
              _updateMapTheme(isDark);
            },
          ),
          const SizedBox(height: 32),
          _buildStartButton(),
        ],
      ),
    );
  }

  Widget _buildDynamicFlameWeeklyProgress(List<RunSession> allRuns, bool isDark) {
    final List<String> hari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    final DateTime now = DateTime.now();
    final DateTime seninMingguIni = now.subtract(Duration(days: now.weekday - 1));
    final DateTime startOfWeek = DateTime(seninMingguIni.year, seninMingguIni.month, seninMingguIni.day);

    int activeDaysCount = 0;
    List<bool> runsOnDay = List.generate(7, (index) {
      final DateTime targetDate = startOfWeek.add(Duration(days: index));
      final bool hasRun = allRuns.any((run) =>
          run.startTime.year == targetDate.year &&
          run.startTime.month == targetDate.month &&
          run.startTime.day == targetDate.day);
      if (hasRun) activeDaysCount++;
      return hasRun;
    });

    Color flameColor = Colors.green;
    if (activeDaysCount > 0) {
      if (activeDaysCount <= 2) {
        flameColor = Colors.redAccent;
      } else if (activeDaysCount <= 4) {
        flameColor = Colors.orangeAccent;
      } else {
        flameColor = Colors.blueAccent;
      }
    }

    final Color cardBg = isDark ? const Color(0xFF141624) : Colors.white;
    final Color textColor = isDark ? Colors.white : const Color(0xFF1A1D26);
    final Color borderColor = isDark ? Colors.white10 : const Color(0xFFE5E7EB);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor),
        boxShadow: isDark ? [] : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Progres Sesi Mingguan', style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
              Text('$activeDaysCount Hari Aktif', style: TextStyle(color: activeDaysCount > 0 ? flameColor : Colors.grey, fontWeight: FontWeight.bold, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (index) {
              bool dayActive = runsOnDay[index];
              return Column(
                children: [
                  Text(hari[index], style: const TextStyle(color: Colors.grey, fontSize: 11)),
                  const SizedBox(height: 8),
                  Icon(
                    Icons.local_fire_department_rounded,
                    color: dayActive ? flameColor : (isDark ? Colors.white10 : const Color(0xFFD1D5DB)),
                    size: 26,
                  )
                ],
              );
            }),
          )
        ],
      ),
    );
  }

  Widget _buildHistoryTab(bool isDark, Box<RunSession> runBox) {
    final runs = runBox.values.toList().reversed.toList();
    final Color mainTextColor = isDark ? Colors.white : const Color(0xFF1A1D26);
    final Color subTextColor = isDark ? Colors.white60 : const Color(0xFF6B7280);
    final Color cardBg = isDark ? const Color(0xFF141624) : Colors.white;

    if (runs.isEmpty) {
      return Center(child: Text("Belum ada riwayat lari.", style: TextStyle(color: subTextColor)));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(20),
      itemCount: runs.length,
      itemBuilder: (context, index) {
        final session = runs[index];
        // Menggunakan path lokal hipotetis jika ditambahkan ke skema model Anda nantinya
        String? imgPath; 
        
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: isDark ? Colors.white10 : const Color(0xFFE5E7EB)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "${session.startTime.day}/${session.startTime.month}/${session.startTime.year}",
                    style: TextStyle(color: subTextColor, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.share_rounded, color: Color(0xFF22C55E), size: 20),
                    onPressed: () => _shareExistingImage(imgPath, session),
                  )
                ],
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn("Jarak", "${session.distanceKm.toStringAsFixed(2)} KM", mainTextColor),
                  _buildStatColumn("Waktu", "${(session.durationSeconds ~/ 60).toString().padLeft(2, '0')}m", mainTextColor),
                  _buildStatColumn("Kalori", "${session.calories} kcal", mainTextColor),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatColumn(String label, String value, Color textColor) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 15)),
      ],
    );
  }

  Widget _buildStatisticsTab(bool isDark, Box<RunSession> runBox) {
    final Color mainTextColor = isDark ? Colors.white : const Color(0xFF1A1D26);
    final Color cardBg = isDark ? const Color(0xFF141624) : Colors.white;
    final List<RunSession> allRuns = runBox.values.toList();

    double totalKm = allRuns.fold(0.0, (sum, item) => sum + item.distanceKm);
    int totalCalories = allRuns.fold(0, (sum, item) => sum + item.calories);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: cardBg, borderRadius: BorderRadius.circular(16)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text("Total Statistik Kalori & Jarak", style: TextStyle(color: mainTextColor, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        const Icon(Icons.local_fire_department_rounded, color: Colors.orange, size: 32),
                        const SizedBox(height: 4),
                        Text("$totalCalories Kcal", style: TextStyle(color: mainTextColor, fontSize: 18, fontWeight: FontWeight.bold)),
                        const Text("Kalori Terbakar", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    ),
                    Column(
                      children: [
                        const Icon(Icons.auto_graph_rounded, color: Colors.blue, size: 32),
                        const SizedBox(height: 4),
                        Text("${totalKm.toStringAsFixed(1)} KM", style: TextStyle(color: mainTextColor, fontSize: 18, fontWeight: FontWeight.bold)),
                        const Text("Total Jarak", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      ],
                    )
                  ],
                )
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildBadgesPlaceholder(bool isDark) {
    return Center(
      child: Text(
        "Fitur lencana segera datang!",
        style: TextStyle(color: isDark ? Colors.white60 : Colors.black54),
      ),
    );
  }

  Widget _buildStartButton() {
    return Container(
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: const Color(0xFF22C55E).withOpacity(0.15), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF22C55E),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 0,
        ),
        onPressed: handleStartRun,
        icon: const Icon(Icons.directions_run_rounded, color: Colors.white, size: 24),
        label: const Text('MULAI LARI', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5)),
      ),
    );
  }

  Widget _buildImmersiveRunningHud() {
    return Positioned(
      bottom: 40, left: 20, right: 20,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Card(
            color: const Color(0xFF0F111E).withOpacity(0.95),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: Colors.white10)),
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildHudStat(_distanceKm.toStringAsFixed(2), 'KM', Colors.white),
                  _buildHudStat('$_caloriesBurned', 'KALORI', Colors.orange),
                  _buildHudStat(_durationDisplay, 'WAKTU', const Color(0xFF22C55E)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FloatingActionButton.extended(
            backgroundColor: const Color(0xFFEF4444),
            onPressed: _stopAndCaptureSession,
            icon: const Icon(Icons.stop_rounded, color: Colors.white),
            label: const Text('SELESAI & SIMPAN', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildHudStat(String value, String label, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w500)),
      ],
    );
  }
}