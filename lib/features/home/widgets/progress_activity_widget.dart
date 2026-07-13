import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ProgressActivityWidget extends StatefulWidget {
  final double overallProgress;
  final int sisaAktivitas;
  final Color primaryBlue;
  final Color textDark;
  final bool isDark;

  const ProgressActivityWidget({
    super.key,
    required this.overallProgress,
    required this.sisaAktivitas,
    required this.primaryBlue,
    required this.textDark,
    required this.isDark,
  });

  @override
  State<ProgressActivityWidget> createState() => _ProgressActivityWidgetState();
}

class _ProgressActivityWidgetState extends State<ProgressActivityWidget> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  String _getFormattedDate() {
    return DateFormat('EEEE, d MMMM yyyy').format(DateTime.now());
  }

  Map<String, dynamic> _getDynamicTheme(bool isDark) {
    final hour = DateTime.now().hour;

    if (hour >= 19 || hour < 5) {
      return {
        'bgGradient': isDark
            ? const LinearGradient(colors: [Color(0xFF070A1E), Color(0xFF0F122C)], begin: Alignment.topLeft, end: Alignment.bottomRight)
            : const LinearGradient(colors: [Color(0xFF0F1123), Color(0xFF1E2246)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        'mountainBack': const Color(0xFF2C3266).withOpacity(isDark ? 0.25 : 0.4),
        'mountainFront': const Color(0xFF3D458C).withOpacity(isDark ? 0.35 : 0.5),
        'weatherIcon': Icons.dark_mode_rounded,
        'weatherText': '24°C • Malam Sunyi',
        'mainTextColor': Colors.white,
        'subTextColor': Colors.white.withOpacity(0.7),
      };
    } else if (hour >= 15 && hour < 19) {
      return {
        'bgGradient': isDark
            ? const LinearGradient(colors: [Color(0xFF241216), Color(0xFF3B191E)], begin: Alignment.topLeft, end: Alignment.bottomRight)
            : const LinearGradient(colors: [Color(0xFFFFF1F2), Color(0xFFFFEDD5)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        'mountainBack': isDark ? const Color(0xFF9E3F4B).withOpacity(0.2) : const Color(0xFFFDBA74).withOpacity(0.5),
        'mountainFront': isDark ? const Color(0xFFE11D48).withOpacity(0.3) : const Color(0xFFF97316).withOpacity(0.35),
        'weatherIcon': Icons.wb_twighlight,
        'weatherText': '28°C • Sore Hangat',
        'mainTextColor': isDark ? Colors.white : widget.textDark,
        'subTextColor': isDark ? Colors.grey[300] : const Color(0xFF6B7280),
      };
    } else if (hour >= 11 && hour < 15) {
      return {
        'bgGradient': isDark
            ? const LinearGradient(colors: [Color(0xFF061F30), Color(0xFF0B3350)], begin: Alignment.topLeft, end: Alignment.bottomRight)
            : const LinearGradient(colors: [Color(0xFFE0F2FE), Color(0xFFE0E7FF)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        'mountainBack': isDark ? const Color(0xFF0EA5E9).withOpacity(0.15) : const Color(0xFF93C5FD).withOpacity(0.5),
        'mountainFront': isDark ? const Color(0xFF38BDF8).withOpacity(0.25) : const Color(0xFF3B82F6).withOpacity(0.35),
        'weatherIcon': Icons.wb_sunny_rounded,
        'weatherText': '32°C • Siang Terik',
        'mainTextColor': isDark ? Colors.white : widget.textDark,
        'subTextColor': isDark ? Colors.grey[300] : const Color(0xFF6B7280),
      };
    } else {
      return {
        'bgGradient': isDark
            ? const LinearGradient(colors: [Color(0xFF062421), Color(0xFF0C3D37)], begin: Alignment.topLeft, end: Alignment.bottomRight)
            : const LinearGradient(colors: [Color(0xFFECFDF5), Color(0xFFE0F2FE)], begin: Alignment.topLeft, end: Alignment.bottomRight),
        'mountainBack': isDark ? const Color(0xFF10B981).withOpacity(0.15) : const Color(0xFFA7F3D0).withOpacity(0.5),
        'mountainFront': isDark ? const Color(0xFF34D399).withOpacity(0.25) : const Color(0xFF059669).withOpacity(0.25),
        'weatherIcon': Icons.wb_cloudy_rounded,
        'weatherText': '26°C • Pagi Sejuk',
        'mainTextColor': isDark ? Colors.white : widget.textDark,
        'subTextColor': isDark ? Colors.grey[300] : const Color(0xFF6B7280),
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool overrideDark = widget.isDark;
    final dynamicStyle = _getDynamicTheme(overrideDark);
    final int progressPercent = (widget.overallProgress * 100).toInt();
    final hour = DateTime.now().hour;
    final bool isNight = hour >= 19 || hour < 5;

    // 🟢 FIX KOTAK KUNING: Jika MALAM hari di LIGHT MODE, paksa teks aksen menjadi PUTIH 
    // agar kontras dan terbaca jelas di atas kartu gelap malam, tidak lagi berwarna biru!
    final Color classicAccentColor = isNight && !overrideDark
        ? Colors.white
        : (overrideDark ? const Color(0xFF22C55E) : widget.primaryBlue);
    
    final Color mainTxtColor = dynamicStyle['mainTextColor'] as Color;
    final Color subTxtColor = dynamicStyle['subTextColor'] as Color;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 500),
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: dynamicStyle['bgGradient'] as Gradient,
          boxShadow: overrideDark ? [
            BoxShadow(color: classicAccentColor.withOpacity(0.02), blurRadius: 20, spreadRadius: 2)
          ] : [],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: MountainBackgroundPainter(
                  color: dynamicStyle['mountainBack'] as Color,
                  isBackLayer: true,
                ),
              ),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: MountainBackgroundPainter(
                  color: dynamicStyle['mountainFront'] as Color,
                  isBackLayer: false,
                  accentColor: classicAccentColor,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.calendar_today_rounded, color: classicAccentColor, size: 14),
                          const SizedBox(width: 6),
                          Text(
                            _getFormattedDate(),
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: subTxtColor),
                          ),
                        ],
                      ),
                      AnimatedBuilder(
                        animation: _pulseController,
                        builder: (context, child) {
                          return Opacity(
                            opacity: 0.8 + (_pulseController.value * 0.2),
                            child: child,
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: overrideDark ? Colors.white.withOpacity(0.06) : Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: overrideDark ? Colors.white10 : Colors.white24),
                          ),
                          child: Row(
                            children: [
                              Icon(dynamicStyle['weatherIcon'] as IconData, color: classicAccentColor, size: 15),
                              const SizedBox(width: 5),
                              Text(
                                dynamicStyle['weatherText'] as String,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: mainTxtColor),
                              ),
                            ],
                          ),
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$progressPercent%',
                            style: TextStyle(
                              fontSize: 46, 
                              fontWeight: FontWeight.bold, 
                              color: classicAccentColor, 
                              height: 1,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Progress Hari Ini',
                            style: TextStyle(fontSize: 13, color: subTxtColor, fontWeight: FontWeight.w700, letterSpacing: 0.2),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: overrideDark ? Colors.white.withOpacity(0.08) : Colors.white.withOpacity(0.2), 
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: overrideDark ? Colors.white10 : Colors.white30, 
                            width: 1
                          ),
                        ),
                        child: Text(
                          widget.sisaAktivitas > 0 ? '${widget.sisaAktivitas} aktivitas lagi' : 'Selesai semua! 🎉',
                          style: TextStyle(fontSize: 11, color: classicAccentColor, fontWeight: FontWeight.bold),
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 16),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: widget.overallProgress,
                      minHeight: 8,
                      backgroundColor: overrideDark ? Colors.white.withOpacity(0.08) : Colors.white.withOpacity(0.3),
                      valueColor: AlwaysStoppedAnimation<Color>(classicAccentColor),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MountainBackgroundPainter extends CustomPainter {
  final Color color;
  final bool isBackLayer;
  final Color? accentColor;

  MountainBackgroundPainter({required this.color, required this.isBackLayer, this.accentColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final path = Path();

    if (isBackLayer) {
      path.moveTo(0, size.height);
      path.lineTo(0, size.height * 0.7);
      path.lineTo(size.width * 0.3, size.height * 0.45);
      path.lineTo(size.width * 0.65, size.height * 0.85);
      path.lineTo(size.width * 0.8, size.height * 0.6);
      path.lineTo(size.width, size.height * 0.75);
      path.lineTo(size.width, size.height);
      path.close();
      canvas.drawPath(path, paint);
    } else {
      path.moveTo(size.width * 0.2, size.height);
      path.lineTo(size.width * 0.45, size.height * 0.65);
      
      double peakX = size.width * 0.72;
      double peakY = size.height * 0.28;
      path.lineTo(peakX, peakY);
      
      path.lineTo(size.width, size.height * 0.75);
      path.lineTo(size.width, size.height);
      path.close();
      canvas.drawPath(path, paint);

      final activeAccent = accentColor ?? const Color(0xFF22C55E);
      
      final flagPaint = Paint()
        ..color = activeAccent.withOpacity(0.8)
        ..style = PaintingStyle.fill;

      final polePaint = Paint()
        ..color = activeAccent.withOpacity(0.6)
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke;

      canvas.drawLine(Offset(peakX, peakY), Offset(peakX, peakY - 18), polePaint);
      
      final flagPath = Path();
      flagPath.moveTo(peakX, peakY - 18);
      flagPath.lineTo(peakX + 14, peakY - 13);
      flagPath.lineTo(peakX, peakY - 8);
      flagPath.close();
      canvas.drawPath(flagPath, flagPaint);
    }
  }

  @override
  bool shouldRepaint(covariant MountainBackgroundPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.isBackLayer != isBackLayer;
  }
}