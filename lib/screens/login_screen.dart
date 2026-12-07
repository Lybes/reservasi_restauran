import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/tabebuya_brand.dart';
import '../theme/app_colors.dart';
import 'package:flutter/material.dart';

import '../utils/ui.dart';
import 'admin/admin_main_screen.dart';
import 'main_screen.dart';
import 'registrasi_screen.dart';

/// Padanan AuthActivity + LoginFragment.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Palet
  static const _bg = AppColors.pageBg;
  static const _ink = AppColors.textDark;
  static const _muted = AppColors.textMuted;
  static const _accent = AppColors.primary;
  static const _line = AppColors.divider;

  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _passwordFocus = FocusNode();
  bool _hidePassword = true;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  
Future<void> _submit() async {
  if (_loading) return;

  final email = _emailCtrl.text.trim();
  final password = _passwordCtrl.text;

  if (email.isEmpty || password.isEmpty) {
    showMessage(context, 'Email dan Password harus diisi.');
    return;
  }

  setState(() => _loading = true);

  try {
    // Login menggunakan Firebase Authentication
    final credential = await FirebaseAuth.instance
        .signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final uid = credential.user!.uid;

    // Mengambil data pengguna dari Firestore
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .get();

    if (!mounted) return;

    if (!userDoc.exists) {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;
      showMessage(context, 'Data pengguna tidak ditemukan.');
      return;
    }

    final role = userDoc.data()?['role'];

    // Navigasi berdasarkan role pengguna
    if (role == 'admin') {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const AdminMainScreen(),
        ),
      );
    } else if (role == 'pelanggan' || role == 'user') {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => const MainScreen(),
        ),
      );
    } else {
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;
      showMessage(context, 'Role pengguna tidak valid.');
    }
  } on FirebaseAuthException catch (e) {
    if (!mounted) return;

    String message = 'Login gagal. Silakan coba lagi.';

    if (e.code == 'user-not-found') {
      message = 'Akun tidak ditemukan.';
    } else if (e.code == 'wrong-password' ||
        e.code == 'invalid-credential') {
      message = 'Email atau password salah.';
    } else if (e.code == 'invalid-email') {
      message = 'Format email tidak valid.';
    } else if (e.code == 'network-request-failed') {
      message = 'Periksa koneksi internet Anda.';
    } else if (e.code == 'too-many-requests') {
      message = 'Terlalu banyak percobaan login.';
    }

    showMessage(context, message);
  } catch (e) {
    await FirebaseAuth.instance.signOut();

    if (!mounted) return;
    showMessage(context, 'Terjadi kesalahan: $e');
  } finally {
    if (mounted) {
      setState(() => _loading = false);
    }
  }
}


  /// Buka halaman daftar. Kalau berhasil daftar, email otomatis terisi di login.
  Future<void> _openRegister() async {
    final email = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const RegisterScreen()),
    );
    if (email != null && mounted) {
      _emailCtrl.text = email;
      _passwordCtrl.clear();
      _passwordFocus.requestFocus();
    }
  }

  InputDecoration _fieldDecoration(String label, {Widget? suffix}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _muted, fontSize: 14),
      floatingLabelStyle: const TextStyle(color: _accent, fontSize: 13),
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
      enabledBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: _line),
      ),
      focusedBorder: const UnderlineInputBorder(
        borderSide: BorderSide(color: _accent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: LayoutBuilder(builder: (context, bounds) {
          final wide = bounds.maxWidth >= 840;
          final photo = ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset('assets/images/indoor.png',
                fit: BoxFit.cover, excludeFromSemantics: true),
          );
          final form = Center(
              child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TabebuyaBrand(),
                    if (!wide) ...[
                      const SizedBox(height: 24),
                      SizedBox(
                          width: double.infinity, height: 144, child: photo),
                    ],
                    const SizedBox(height: 30),
                    const Text(
                      'Meja favoritmu\nsudah menunggu.',
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontSize: 34,
                        height: 1.2,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Masuk untuk melihat reservasi dan memesan tempat.',
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: _muted,
                      ),
                    ),
                    const SizedBox(height: 36),
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => _passwordFocus.requestFocus(),
                      cursorColor: _accent,
                      style: const TextStyle(color: _ink),
                      decoration: _fieldDecoration('Email'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordCtrl,
                      focusNode: _passwordFocus,
                      obscureText: _hidePassword,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _submit(),
                      cursorColor: _accent,
                      style: const TextStyle(color: _ink),
                      decoration: _fieldDecoration(
                        'Password',
                        suffix: IconButton(
                          splashRadius: 20,
                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                            size: 20,
                            color: _muted,
                          ),
                          onPressed: () => setState(
                            () => _hidePassword = !_hidePassword,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        onPressed: _loading ? null : _submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: _accent,
                          disabledBackgroundColor:
                              _accent.withValues(alpha: 0.6),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Masuk',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.4,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Belum punya akun? ',
                              style: TextStyle(color: _muted, fontSize: 13),
                            ),
                            GestureDetector(
                              onTap: _openRegister,
                              child: const Text(
                                'Daftar',
                                style: TextStyle(
                                  color: _accent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ]),
            ),
          ));
          if (!wide) return form;
          return Padding(
              padding: const EdgeInsets.all(24),
              child: Row(children: [
                Expanded(child: SizedBox.expand(child: photo)),
                Expanded(child: form),
              ]));
        }),
      ),
    );
  }
}
