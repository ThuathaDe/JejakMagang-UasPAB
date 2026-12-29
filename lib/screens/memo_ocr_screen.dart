import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import '../main.dart';
import '../models/app_models.dart';
import '../services/supabase_service.dart';
import '../widgets/full_image_viewer.dart';

class MemoOcrScreen extends StatefulWidget {
  final UserProfile profile;
  const MemoOcrScreen({super.key, required this.profile});

  @override
  State<MemoOcrScreen> createState() => _MemoOcrScreenState();
}

class _MemoOcrScreenState extends State<MemoOcrScreen> {
  final _picker = ImagePicker();
  final _searchCtrl = TextEditingController();
  String _query = '';
  bool _scanning = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanImage(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      imageQuality: 80,
      maxWidth: 1280,
    );
    if (picked == null) return;

    setState(() => _scanning = true);
    String extracted = '';
    try {
      final inputImage = InputImage.fromFilePath(picked.path);
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final recognized = await recognizer.processImage(inputImage);
      extracted = recognized.text.trim();
      await recognizer.close();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membaca teks: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }

    if (!mounted) return;
    await _saveMemoDialog(extracted, File(picked.path));
  }

  Future<void> _saveMemoDialog(String initialText, File imageFile) async {
    final titleCtrl = TextEditingController();
    final textCtrl = TextEditingController(text: initialText);
    final tagsCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Simpan Hasil Scan Memo'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Image.file(
                  imageFile,
                  width: double.infinity,
                  height: 120,
                  fit: BoxFit.cover,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Judul memo'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: textCtrl,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Teks hasil OCR (bisa diedit)',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: tagsCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tag (pisahkan koma)',
                  hintText: 'briefing, jaringan, sql',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kPrimaryBlue),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (ok != true ||
        titleCtrl.text.trim().isEmpty ||
        textCtrl.text.trim().isEmpty) {
      return;
    }

    setState(() => _scanning = true);
    try {
      final imageUrl = await SupabaseService.instance.uploadMemoPhoto(
        file: imageFile,
        userId: widget.profile.id,
      );
      await SupabaseService.instance.saveMemo(
        owner: widget.profile,
        title: titleCtrl.text,
        ocrText: textCtrl.text,
        imageUrl: imageUrl,
        tags: parseTagInput(tagsCtrl.text),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal upload foto/simpan memo: $e')),
      );
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Scan Memo (OCR Offline)',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: kPrimaryBlue),
                  icon: const Icon(Icons.camera_alt_outlined),
                  label: const Text('Kamera'),
                  onPressed:
                      _scanning ? null : () => _scanImage(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.photo_library_outlined),
                  label: const Text('Galeri'),
                  onPressed:
                      _scanning ? null : () => _scanImage(ImageSource.gallery),
                ),
              ),
            ],
          ),
          if (_scanning) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
            const SizedBox(height: 4),
            const Text(
              'Memproses foto & teks...',
              style: TextStyle(fontSize: 11, color: Colors.black54),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            controller: _searchCtrl,
            decoration: const InputDecoration(
              hintText: 'Cari isi teks / tag memo...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
          ),
          const SizedBox(height: 14),
          StreamBuilder<List<MemoNote>>(
            stream: SupabaseService.instance.streamMemos(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              final notes = (snap.data ?? []).where((n) {
                if (!widget.profile.isPembimbing &&
                    n.ownerId != widget.profile.id) {
                  return false;
                }
                if (_query.isEmpty) return true;
                final hay =
                    '${n.title} ${n.ocrText} ${n.tags.join(' ')}'.toLowerCase();
                return hay.contains(_query);
              }).toList();

              if (notes.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(22),
                    child: Center(
                      child: Text(
                        'Belum ada memo hasil scan.',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ),
                  ),
                );
              }
              return Column(
                children: notes
                    .map(
                      (n) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        n.title,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                        color: kDangerRed,
                                      ),
                                      onPressed: () => SupabaseService.instance
                                          .deleteMemo(n.id),
                                    ),
                                  ],
                                ),
                                if (n.imageUrl.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  GestureDetector(
                                    onTap: () => FullImageViewer.open(
                                      context,
                                      n.imageUrl,
                                      title: n.title,
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.network(
                                        n.imageUrl,
                                        width: double.infinity,
                                        height: 180,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const SizedBox(
                                          height: 60,
                                          child: Center(
                                            child: Text('Foto gagal dimuat'),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                ],
                                Text(
                                  n.ocrText,
                                  style: const TextStyle(fontSize: 12),
                                ),
                                if (n.tags.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    n.tags.map((t) => '#$t').join(' '),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: kAccentTeal,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}