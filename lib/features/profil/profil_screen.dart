// lib/features/profil/profil_screen.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';

// Import provider tema global
import '../../core/providers/theme_provider.dart'; 
import '../home/screens/home_screen.dart';
import '../auth/screens/login_screen.dart'; 

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _nameController = TextEditingController();
  final User? _currentUser = FirebaseAuth.instance.currentUser;
  bool _isLoading = false;
  late bool _isNewUser;
  String? _profileUrl; 

  @override
  void initState() {
    super.initState();
    _isNewUser = _currentUser?.displayName == null || _currentUser!.displayName!.isEmpty;
    if (!_isNewUser) {
      _nameController.text = _currentUser!.displayName!;
    }
    _profileUrl = _currentUser?.photoURL;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // 🟩 CLEAN: Menghapus parameter LanguageProvider
  void _saveProfile() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nama tidak boleh kosong!')),
      );
      return;
    }
    setState(() { _isLoading = true; });
    try {
      await _currentUser?.updateDisplayName(_nameController.text.trim());
      await _currentUser?.reload(); 
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profil Berhasil Diperbarui!'), backgroundColor: Colors.green),
        );
        if (_isNewUser) {
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (context) => const HomeScreen()));
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    
    bool isDarkMode = themeProvider.themeMode == ThemeModeType.dark;
    bool isDarkUI = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        // 🟩 CLEAN: Menggunakan hardcode teks langsung
        title: Text(
          _isNewUser ? 'Atur Profil Baru' : 'Pengaturan Profil', 
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        automaticallyImplyLeading: !_isNewUser, 
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: CircleAvatar(
                  radius: 55,
                  backgroundColor: isDarkUI ? const Color(0xFF161A30) : const Color(0xFFEFEFEF),
                  backgroundImage: _profileUrl != null ? NetworkImage(_profileUrl!) : null,
                  child: _profileUrl == null ? const Icon(Icons.person_rounded, size: 55) : null,
                ),
              ),
              const SizedBox(height: 32),
              
              // Input Nama Lengkap
              TextField(
                controller: _nameController,
                style: TextStyle(color: isDarkUI ? Colors.white : Colors.black),
                decoration: InputDecoration(
                  labelText: 'Nama Lengkap', 
                  filled: true,
                  fillColor: isDarkUI ? const Color(0xFF161A30) : const Color(0xFFEFEFEF),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 24),
              
              // Tombol Simpan
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CD964), 
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
                onPressed: _isLoading ? null : _saveProfile,
                child: Text(
                  _isNewUser ? 'Simpan & Masuk Beranda' : 'Simpan Perubahan',
                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 15)
                ),
              ),
              
              if (!_isNewUser) ...[
                const SizedBox(height: 40),
                const Text(
                  'PENGATURAN APLIKASI', 
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12, letterSpacing: 0.8)
                ),
                const SizedBox(height: 12),
                
                // Switch Mode Gelap
                Card(
                  color: isDarkUI ? const Color(0xFF141624) : Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: isDarkUI ? Colors.white10 : Colors.black12.withOpacity(0.02)),
                  ),
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Mode Gelap', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                        secondary: const Icon(Icons.dark_mode_rounded, color: Colors.amber),
                        value: isDarkMode,
                        onChanged: (bool value) {
                          themeProvider.setThemeMode(value ? ThemeModeType.dark : ThemeModeType.light);
                        },
                      ),
                      const Divider(height: 1, indent: 50, endIndent: 16, color: Colors.white10),
                      
                      // Tombol Keluar Akun
                      ListTile(
                        leading: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                        title: const Text(
                          'Keluar dari Akun', 
                          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.redAccent, fontSize: 14)
                        ),
                        onTap: () async {
                          await FirebaseAuth.instance.signOut();
                          if (context.mounted) {
                            Navigator.of(context).pushAndRemoveUntil(
                              MaterialPageRoute(builder: (context) => const LoginScreen()), 
                              (route) => false,
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}