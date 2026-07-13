import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeHeaderWidget extends StatelessWidget {
  final double overallProgress;
  final Color textDark;
  final Color textGrey;

  const HomeHeaderWidget({
    super.key,
    required this.overallProgress,
    required this.textDark,
    required this.textGrey,
  });

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 5) return 'Selamat Malam, 🌙';
    if (hour < 11) return 'Selamat Pagi, ☀️';
    if (hour < 15) return 'Selamat Siang, 🌤️';
    if (hour < 18) return 'Selamat Sore, 🌇';
    return 'Selamat Malam, 🌙';
  }

  String _getMotivationalSubtitle() {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Awali pagimu dengan olahraga & rencanakan budget terbaik!';
    if (hour < 15) return 'Tetap produktif, pantau kalori lari dan pengeluaranmu!';
    if (hour < 18) return 'Sore yang cerah untuk jogging bersama teman-teman!';
    return 'Waktunya istirahat dan evaluasi pencapaian harimu!';
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    String userName = currentUser?.displayName ?? 'User';
    String? userPhoto = currentUser?.photoURL;
    bool isDark = Theme.of(context).brightness == Brightness.dark;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 800),
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 20 * (1 - value)),
            child: child,
          ),
        );
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // KIRI: Teks Greeting & Nama Dinamis
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getGreeting(),
                  style: TextStyle(color: textGrey, fontSize: 13, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 4),
                Text(
                  userName,
                  style: TextStyle(color: textDark, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 0.2),
                ),
                const SizedBox(height: 4),
                Text(
                  _getMotivationalSubtitle(),
                  style: TextStyle(color: textGrey, fontSize: 11, height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          
          // KANAN: Eksklusif Notifikasi & Ring Progress Foto Profil
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 🔔 NOTIFIKASI DENGAN BADGE RED-DOT ELEGAN
              Stack(
                children: [
                  IconButton(
                    icon: Icon(Icons.notifications_none_rounded, color: textDark, size: 26),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text('Belum ada notifikasi baru hari ini.'),
                          backgroundColor: isDark ? const Color(0xFF3C5CE8) : Colors.black87,
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFFEF4444), // Merah mencolok untuk alert
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 8),
              
              // 👤 FOTO PROFIL DENGAN OVERALL PROGRESS INDICATOR RING
              Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 46,
                    height: 46,
                    child: CircularProgressIndicator(
                      value: overallProgress,
                      color: const Color(0xFF22C55E), // Hijau aktivitas
                      backgroundColor: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.withOpacity(0.1),
                      strokeWidth: 2.5,
                    ),
                  ),
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.grey.withOpacity(0.3),
                    backgroundImage: userPhoto != null ? NetworkImage(userPhoto) : null,
                    child: userPhoto == null ? const Icon(Icons.person, color: Colors.white, size: 18) : null,
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}