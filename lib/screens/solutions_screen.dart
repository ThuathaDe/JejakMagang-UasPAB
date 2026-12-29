import 'package:flutter/material.dart';
import '../main.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';
import 'solution_detail_screen.dart';

class SolutionsScreen extends StatefulWidget {
  final UserProfile profile;
  const SolutionsScreen({super.key, required this.profile});

  @override
  State<SolutionsScreen> createState() => _SolutionsScreenState();
}

class _SolutionsScreenState extends State<SolutionsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openCreatePost() async {
    final titleCtrl = TextEditingController();
    final detailCtrl = TextEditingController();
    final tagsCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Tanya Kendala / Error'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul kendala')),
              const SizedBox(height: 8),
              TextField(controller: detailCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Detail error / konteks')),
              const SizedBox(height: 8),
              TextField(controller: tagsCtrl, decoration: const InputDecoration(labelText: 'Tag (pisahkan koma)', hintText: 'supabase, vlan, flutter')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kPrimaryBlue),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
    if (ok == true && titleCtrl.text.trim().isNotEmpty) {
      await SupabaseService.instance.createSolutionPost(
        author: widget.profile,
        title: titleCtrl.text,
        detail: detailCtrl.text,
        tags: parseTagInput(tagsCtrl.text),
      );
    }
  }

  bool _matches(String text, List<String> tags) {
    if (_query.isEmpty) return true;
    final words = _query.toLowerCase().split(RegExp(r'\s+')).where((w) => w.length >= 2);
    final hay = '${text.toLowerCase()} ${tags.join(' ')}';
    return words.any((w) => hay.contains(w));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Peer Experience Match', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: kPrimaryBlue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.help_outline_rounded),
        label: const Text('Tanya Kendala'),
        onPressed: _openCreatePost,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
        children: [
          TextField(
            controller: _searchCtrl,
            decoration: InputDecoration(
              hintText: 'Cari solusi error / kata kunci (mis: sql, vlan, flutter)...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _searchCtrl.clear();
                        setState(() => _query = '');
                      },
                    )
                  : null,
            ),
            onChanged: (v) => setState(() => _query = v.trim()),
          ),
          const SizedBox(height: 14),
          if (_query.isNotEmpty) ...[
            const Text('Rekomendasi dari Logbook Selesai', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: kAccentTeal)),
            const SizedBox(height: 6),
            StreamBuilder<List<AttendanceItem>>(
              stream: SupabaseService.instance.streamAttendance(),
              builder: (context, snap) {
                final items = (snap.data ?? [])
                    .where((a) => a.status == 'hadir' && a.issueStatus == 'selesai' && a.activityNote.isNotEmpty)
                    .where((a) => _matches(a.activityNote, a.tags))
                    .toList();
                if (items.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text('Belum ada logbook selesai yang cocok dengan kata kunci ini.', style: TextStyle(fontSize: 12, color: Colors.black54)),
                  );
                }
                return Column(
                  children: items.take(5).map((a) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          color: kAccentTeal.withOpacity(0.05),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${a.userName}${a.companyName.isEmpty ? '' : ' • ${a.companyName}'}',
                                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: kAccentTeal),
                                ),
                                const SizedBox(height: 4),
                                Text(a.activityNote, style: const TextStyle(fontSize: 12)),
                                if (a.tags.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(a.tags.map((t) => '#$t').join(' '), style: const TextStyle(fontSize: 10, color: Colors.black54)),
                                ],
                              ],
                            ),
                          ),
                        ),
                      )).toList(),
                );
              },
            ),
            const SizedBox(height: 8),
          ],
          const Text('Diskusi Kendala & Solusi', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
          const SizedBox(height: 8),
          StreamBuilder<List<SolutionPost>>(
            stream: SupabaseService.instance.streamSolutionPosts(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final posts = (snap.data ?? [])
                  .where((p) => _matches('${p.title} ${p.detail}', p.tags))
                  .toList();
              if (posts.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: Text('Belum ada pertanyaan kendala yang cocok.', style: TextStyle(fontSize: 12, color: Colors.black54))),
                  ),
                );
              }
              return Column(
                children: posts.map((p) {
                  final solved = p.status == 'selesai';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SolutionDetailScreen(post: p, profile: widget.profile),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(child: Text(p.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14))),
                                  Text(
                                    solved ? 'SELESAI' : 'TERBUKA',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w800,
                                      color: solved ? kSuccessGreen : kWarnAmber,
                                    ),
                                  ),
                                ],
                              ),
                              if (p.detail.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(p.detail, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: Colors.black54)),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                '${p.authorName}${p.companyName.isEmpty ? '' : ' • ${p.companyName}'}',
                                style: const TextStyle(fontSize: 11, color: Colors.black54),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
