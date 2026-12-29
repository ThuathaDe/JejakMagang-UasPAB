import 'package:flutter/material.dart';
import '../main.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';

class SolutionDetailScreen extends StatefulWidget {
  final SolutionPost post;
  final UserProfile profile;
  const SolutionDetailScreen({super.key, required this.post, required this.profile});

  @override
  State<SolutionDetailScreen> createState() => _SolutionDetailScreenState();
}

class _SolutionDetailScreenState extends State<SolutionDetailScreen> {
  final _replyCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendReply() async {
    if (_replyCtrl.text.trim().isEmpty) return;
    setState(() => _sending = true);
    try {
      await SupabaseService.instance.addReply(
        postId: widget.post.id,
        author: widget.profile,
        content: _replyCtrl.text,
      );
      _replyCtrl.clear();
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.post;
    final canManage = p.authorId == widget.profile.id || widget.profile.isPembimbing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Kendala', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        actions: [
          if (canManage && p.status != 'selesai')
            TextButton(
              onPressed: () async {
                await SupabaseService.instance.markPostSolved(p.id);
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Tandai Selesai'),
            ),
          if (canManage)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: kDangerRed),
              onPressed: () async {
                await SupabaseService.instance.deleteSolutionPost(p.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text(
                          '${p.authorName}${p.companyName.isEmpty ? '' : ' • ${p.companyName}'}',
                          style: const TextStyle(fontSize: 11, color: Colors.black54),
                        ),
                        const SizedBox(height: 10),
                        Text(p.detail.isEmpty ? '-' : p.detail, style: const TextStyle(fontSize: 13)),
                        if (p.tags.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(p.tags.map((t) => '#$t').join(' '), style: const TextStyle(fontSize: 11, color: kAccentTeal, fontWeight: FontWeight.w700)),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text('Solusi & Tanggapan', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                const SizedBox(height: 8),
                StreamBuilder<List<SolutionReply>>(
                  stream: SupabaseService.instance.streamReplies(p.id),
                  builder: (context, snap) {
                    final replies = snap.data ?? [];
                    if (replies.isEmpty) {
                      return const Card(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Center(child: Text('Belum ada solusi yang dikirim.', style: TextStyle(fontSize: 12, color: Colors.black54))),
                        ),
                      );
                    }
                    return Column(
                      children: replies.map((r) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${r.authorName}${r.companyName.isEmpty ? '' : ' • ${r.companyName}'}',
                                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(r.content, style: const TextStyle(fontSize: 13)),
                                  ],
                                ),
                              ),
                            ),
                          )).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _replyCtrl,
                      decoration: const InputDecoration(hintText: 'Tulis langkah solusi...'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: kPrimaryBlue),
                    onPressed: _sending ? null : _sendReply,
                    child: const Icon(Icons.send_rounded, size: 18),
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
