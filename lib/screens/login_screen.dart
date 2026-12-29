import 'package:flutter/material.dart';
import '../main.dart';
import '../services/supabase_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _namaCtrl = TextEditingController();
  final _nimCtrl = TextEditingController();
  final _companyCtrl = TextEditingController();
  bool _isRegister = false;
  bool _loading = false;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _namaCtrl.dispose();
    _nimCtrl.dispose();
    _companyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_emailCtrl.text.trim().isEmpty || _passCtrl.text.isEmpty) return;
    setState(() => _loading = true);
    try {
      if (_isRegister) {
        await SupabaseService.instance.signUp(
          email: _emailCtrl.text,
          password: _passCtrl.text,
          nama: _namaCtrl.text.isEmpty ? 'Peserta' : _namaCtrl.text,
          nimAtauNis: _nimCtrl.text,
          companyName: _companyCtrl.text,
        );
      } else {
        await SupabaseService.instance.signIn(_emailCtrl.text, _passCtrl.text);
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.work_history_rounded, size: 52, color: kPrimaryBlue),
                const SizedBox(height: 12),
                const Text(
                  'MagangFlow',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Absensi, Peer Experience Match, OCR Memo & Generator CV',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
                const SizedBox(height: 24),
                if (_isRegister) ...[
                  TextField(controller: _namaCtrl, decoration: const InputDecoration(labelText: 'Nama Lengkap')),
                  const SizedBox(height: 10),
                  TextField(controller: _nimCtrl, decoration: const InputDecoration(labelText: 'NIM / NIS')),
                  const SizedBox(height: 10),
                  TextField(controller: _companyCtrl, decoration: const InputDecoration(labelText: 'Tempat Magang / PKL')),
                  const SizedBox(height: 10),
                ],
                TextField(controller: _emailCtrl, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')),
                const SizedBox(height: 10),
                TextField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kPrimaryBlue, padding: const EdgeInsets.symmetric(vertical: 14)),
                  onPressed: _loading ? null : _submit,
                  child: _loading
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(_isRegister ? 'Daftar Akun' : 'Masuk'),
                ),
                TextButton(
                  onPressed: () => setState(() => _isRegister = !_isRegister),
                  child: Text(_isRegister ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
