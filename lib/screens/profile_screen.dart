import 'package:flutter/material.dart';
import '../main.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class ProfileScreen extends StatefulWidget {
  final UserProfile profile;
  final ValueChanged<UserProfile> onUpdated;

  const ProfileScreen({
    super.key,
    required this.profile,
    required this.onUpdated,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _companyCtrl;
  late final TextEditingController _supervisorCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _companyCtrl = TextEditingController(text: widget.profile.companyName);
    _supervisorCtrl =
        TextEditingController(text: widget.profile.supervisorName);
  }

  @override
  void dispose() {
    _companyCtrl.dispose();
    _supervisorCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await SupabaseService.instance.updateMyProfileInfo(
        companyName: _companyCtrl.text,
        supervisorName: widget.profile.isPembimbing
            ? widget.profile.supervisorName
            : _supervisorCtrl.text,
      );
      final refreshed = await SupabaseService.instance.fetchMyProfile();
      if (!mounted) return;
      if (refreshed != null) widget.onUpdated(refreshed);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profil berhasil disimpan.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal simpan profil: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final isPembimbing = p.isPembimbing;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Profil',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () => SupabaseService.instance.signOut(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.nama,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isPembimbing
                        ? 'Role: Pembimbing'
                        : 'NIM/NIS: ${p.nimAtauNis.isEmpty ? '-' : p.nimAtauNis} • Role: Peserta',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  if (isPembimbing) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Minta peserta mengisi nama pembimbing persis: "${p.nama}"',
                      style: const TextStyle(
                        fontSize: 11,
                        color: kPrimaryBlue,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isPembimbing ? 'Instansi / Kampus' : 'Tempat Magang / PKL',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _companyCtrl,
                    decoration: InputDecoration(
                      hintText: isPembimbing
                          ? 'Contoh: Polman Babel'
                          : 'Contoh: PT Timah Tbk / Diskominfo',
                    ),
                  ),
                  if (!isPembimbing) ...[
                    const SizedBox(height: 14),
                    const Text(
                      'Nama Pembimbing',
                      style:
                          TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Isi sama persis dengan nama akun pembimbing kamu.',
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _supervisorCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Contoh: Budi Setiono',
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kPrimaryBlue),
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? 'Menyimpan...' : 'Simpan'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}