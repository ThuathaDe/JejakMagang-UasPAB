import 'package:flutter/material.dart';

class FullImageViewer extends StatelessWidget {
  final String imageUrl;
  final String title;

  const FullImageViewer({
    super.key,
    required this.imageUrl,
    this.title = 'Foto',
  });

  static void open(BuildContext context, String imageUrl, {String title = 'Foto'}) {
    if (imageUrl.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FullImageViewer(imageUrl: imageUrl, title: title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(title, style: const TextStyle(fontSize: 16)),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            },
            errorBuilder: (_, __, ___) => const Text(
              'Foto gagal dimuat',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ),
      ),
    );
  }
}