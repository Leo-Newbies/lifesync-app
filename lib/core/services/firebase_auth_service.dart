import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  // ─── 1. LOGIN PAKAI EMAIL & PASSWORD ───
  Future<User?> signInWithEmail(String email, String password) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      print("Eror: Email atau Password kosong, batal kirim ke Firebase.");
      return null;
    }

    try {
      UserCredential credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return credential.user;
    } catch (e) {
      print("Eror Email Login: $e");
      return null;
    }
  }

  // ─── 2. LOGIN PAKAI AKUN GOOGLE ───
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.authenticate();
      if (googleUser == null) return null; // User membatalkan login

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      // Wajib masukkan idToken biar jalurnya sah & gak merah
      final AuthCredential credential = GoogleAuthProvider.credential(
        idToken: googleAuth.idToken
      );

      UserCredential userCredential = await _auth.signInWithCredential(credential);
      return userCredential.user;
    } catch (e) {
      print("Eror Google Sign-In: $e");
      return null;
    }
  }

  // ─── 3. LOGIN PAKAI NOMOR TELEPON (KIRIM OTP) ───
  Future<void> verifyPhoneNumber(
    String phoneNumber,
    Function(String) onCodeSent,
    Function(FirebaseAuthException) onVerificationFailed,
  ) async {
    if (phoneNumber.trim().isEmpty) return;

    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber.trim(),
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: onVerificationFailed,
        codeSent: (String verificationId, int? resendToken) {
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {},
      );
    } catch (e) {
      print("Eror Phone Verification: $e");
    }
  }
  
// ─── 4. KODE BARU: DAFTAR AKUN BARU PAKAI EMAIL ───
  Future<User?> signUpWithEmail(String email, String password) async {
    if (email.trim().isEmpty || password.trim().isEmpty) {
      print("Eror: Email atau Password kosong, pendaftaran dibatalkan.");
      return null;
    }

    try {
      // Menggunakan createUserWithEmailAndPassword untuk membuat akun baru di Firebase
      UserCredential credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      return credential.user;
    } catch (e) {
      print("Eror Email Register: $e");
      return null;
    }
  }
  // ─── LOGOUT / SIGN OUT ───
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}