import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'login_screen.dart';
import '../../home/screens/home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

//MENGGUNAKAN SingleTickerProviderStateMixin untuk mengaktifkan AnimationController
class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();

    // 1. Setup Durasi Animasi (1.5 detik)
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    // 2. Animasi Memudar (Fade In) dari transparansi 0.0 ke 1.0
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeIn),
    );

    // 3. Animasi Membesar (Scale) dari ukuran 0.6 ke 1.0 dengan efek membal lembut
    _scaleAnimation = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutBack),
    );

    // 4. Mulai Putar Animasi
    _controller.forward();

    // 5. Tunggu 3 Detik (Pamer animasi + Cek Firebase) lalu pindah halaman
    Future.delayed(const Duration(seconds: 3), () {
      _checkAuthAndNavigate();
    });
  }

  //Cek status login & kelengkapan nama di background
  void _checkAuthAndNavigate() {
    User? user = FirebaseAuth.instance.currentUser;

    if (!mounted) return;

    if (user == null) {
      // Jalur A: Belum login -> Lari ke halaman Login
      Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (context) => const LoginScreen())
      );
    } else if (user.displayName == null || user.displayName!.isEmpty) {
      // Jalur B: Sudah login tapi belum setup nama -> Oper ke Setup Profil
      Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (context) => const HomeScreen())//
      );
    } else {
      // Jalur C: User lama & profil lengkap -> Langsung kebut ke Home
      Navigator.pushReplacement(
        context, MaterialPageRoute(builder: (context) => const HomeScreen())
      );
    }
  }

  @override
  void dispose() {
    _controller.dispose(); // Matikan controller biar gak boros RAM HP
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Background putih sesuai desain baru
      body: Center(
        child: FadeTransition(
          opacity: _fadeAnimation, // Gabungkan efek memudar
          child: ScaleTransition(
            scale: _scaleAnimation, // Gabungkan efek membesar
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // 🏃‍♂️ LOGO ASLI DARI ASSET (sama kayak yang dipakai native splash)
                Image.asset(
                  'assets/images/splashscreen.png',
                  width: 90,
                  height: 90,
                ),
                const SizedBox(height: 24),
                // NAMA APLIKASI
                const Text(
                  "LifeSync",
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF161A30), // Warna gelap biar kebaca di background putih
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Sync Your Life, Own Your Pace",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}