import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../main.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class CvRecapScreen extends StatelessWidget {
  final UserProfile profile;
  const CvRecapScreen({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CV Otomatis & Rekap', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      body: StreamBuilder<List<AttendanceItem>>(
        stream: SupabaseService.instance.streamAttendance(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final all = snap.data ?? [];
          final data = profile.isPembimbing
              ? all
              : all.where((e) => e.userId == profile.id).toList();

          final hadir = data.where((e) => e.status == 'hadir').length;
          final izin = data.where((e) => e.status == 'izin').length;
          final sakit = data.where((e) => e.status == 'sakit').length;
          final solved = data.where((e) => e.status == 'hadir' && e.issueStatus == 'selesai').length;
          final approved = data.where((e) => e.reviewStatus == 'disetujui').length;

          final Map<String, int> skillCount = {};
          for (final item in data) {
            for (final t in item.tags) {
              skillCount[t] = (skillCount[t] ?? 0) + 1;
            }
          }
          final topSkills = skillCount.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          final company = profile.companyName.isEmpty ? 'Tempat Magang / PKL' : profile.companyName;
          final skillListText = topSkills.isEmpty
              ? '-'
              : topSkills.take(5).map((e) => e.key).join(', ');

          final cvText = StringBuffer()
            ..writeln('RINGKASAN PENGALAMAN MAGANG / PKL')
            ..writeln('Nama        : ${profile.nama}')
            ..writeln('NIM/NIS     : ${profile.nimAtauNis.isEmpty ? '-' : profile.nimAtauNis}')
            ..writeln('Instansi    : $company')
            ..writeln('')
            ..writeln('Poin CV:')
            ..writeln('- Menyelesaikan $hadir hari kehadiran aktif ($approved hari terverifikasi pembimbing) di $company.')
            ..writeln('- Menangani dan menyelesaikan $solved catatan aktivitas/kendala lapangan.')
            ..writeln('- Skill yang diterapkan: $skillListText.')
            ..toString();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(child: _Box(label: 'Hadir', value: '$hadir', color: kSuccessGreen)),
                  const SizedBox(width: 8),
                  Expanded(child: _Box(label: 'Izin', value: '$izin', color: kWarnAmber)),
                  const SizedBox(width: 8),
                  Expanded(child: _Box(label: 'Sakit', value: '$sakit', color: kDangerRed)),
                ],
              ),
              const SizedBox(height: 14),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Draf Poin CV Otomatis', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(height: 8),
                      Text(cvText.toString(), style: const TextStyle(fontSize: 12)),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: kPrimaryBlue),
                          icon: const Icon(Icons.copy_rounded, size: 16),
                          label: const Text('Salin Poin CV'),
                          onPressed: () async {
                            await Clipboard.setData(ClipboardData(text: cvText.toString()));
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Poin CV berhasil disalin.')),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const Text('Top Skill dari Logbook', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
              const SizedBox(height: 8),
              if (topSkills.isEmpty)
                const Card(child: Padding(padding: EdgeInsets.all(18), child: Center(child: Text('Tambahkan tag skill saat absen agar terhitung otomatis.', style: TextStyle(fontSize: 12, color: Colors.black54)))))
              else
                ...topSkills.take(6).map((e) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          title: Text('#${e.key}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          trailing: Text('${e.value}x tercatat', style: const TextStyle(fontWeight: FontWeight.w800, color: kAccentTeal)),
                        ),
                      ),
                    )),
            ],
          );
        },
      ),
    );
  }
}

class _Box extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _Box({required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        child: Column(
          children: [
            Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 2),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}
