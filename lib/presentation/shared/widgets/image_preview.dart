import 'package:flutter/material.dart';
import 'app_icon.dart';
import '../../../core/theme/warna_kuisin.dart';

/// Pratinjau gambar layar penuh yang bisa dicubit untuk zoom.
///
/// Bingkai selalu pas dengan gambar: tidak memakai [Dialog] (yang punya
/// ukuran dan sudut sendiri), dan zoom tidak boleh di bawah 1× supaya
/// gambar tidak menyusut lebih kecil dari bingkainya.
Future<void> showImagePreview(BuildContext context, String url) {
  return showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (_) => ImagePreview(image: NetworkImage(url)),
  );
}

class ImagePreview extends StatelessWidget {
  const ImagePreview({super.key, required this.image});

  final ImageProvider image;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Stack(
        children: [
          // Ketuk area gelap di luar gambar tetap menutup (diteruskan ke barrier).
          Center(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 64, 16, 16),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 5,
                  child: Image(
                    image: image,
                    fit: BoxFit.contain,
                    loadingBuilder: (_, child, progress) => progress == null
                        ? child
                        : const SizedBox(
                            width: 64,
                            height: 64,
                            child: Center(
                              child: CircularProgressIndicator(color: Colors.white),
                            ),
                          ),
                    errorBuilder: (_, __, ___) => Container(
                      padding: const EdgeInsets.all(20),
                      color: context.warna.permukaan,
                      child: const Text('Gagal memuat gambar.'),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Material(
              color: Colors.black54,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Tutup',
                icon: const AppIcon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
