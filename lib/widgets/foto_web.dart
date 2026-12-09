import 'package:flutter/material.dart';

import '../core/aset.dart';
import '../theme/app_theme.dart';

/// Gambar dari server web (foto produk, banner promo, bukti bayar, dsb.).
///
/// - Alamat dirapikan lewat [Aset.url] sehingga tetap terbuka walau server
///   mengirim `localhost` / IP lama / path relatif.
/// - Bila [url] kosong, sedang dimuat, atau gagal dibuka, yang tampil
///   [placeholder] (atau ikon gambar bawaan), bukan layar error.
class FotoWeb extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final double radius;

  /// Bila diisi, menggantikan [radius] (mis. hanya sudut atas yang melengkung).
  final BorderRadius? sudut;
  final BoxFit fit;
  final Widget? placeholder;

  const FotoWeb(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.radius = 10,
    this.sudut,
    this.fit = BoxFit.cover,
    this.placeholder,
  });

  /// Path relatif dari database biasanya berada di `storage/` (mis.
  /// "produk/a.jpg" -> "storage/produk/a.jpg"). URL penuh dan path yang sudah
  /// diawali storage/ atau images/ dibiarkan.
  static String _siapkan(String u) {
    if (u.contains('://') || u.startsWith('data:') || u.startsWith('blob:')) {
      return u;
    }
    final p = u.replaceFirst(RegExp(r'^/+'), '');
    if (p.startsWith('storage/') || p.startsWith('images/')) return p;
    return 'storage/$p';
  }

  /// Alamat akhir yang dipakai `Image.network`. Kosong bila [mentah] kosong.
  static String alamat(String? mentah) {
    final u = (mentah ?? '').trim();
    return u.isEmpty ? '' : Aset.url(_siapkan(u));
  }

  /// Buka gambar layar penuh (cubit untuk memperbesar).
  static void perbesar(BuildContext context, String? url) {
    final a = alamat(url);
    if (a.isEmpty) return;
    showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(children: [
          InteractiveViewer(
            child: Image.network(
              a,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox(
                height: 200,
                child: Center(
                  child: Icon(Icons.broken_image_outlined,
                      color: Colors.white54, size: 40),
                ),
              ),
            ),
          ),
          Positioned(
            right: 4,
            top: 4,
            child: IconButton(
              icon: const Icon(Icons.close_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _kosong() => Container(
        width: width,
        height: height,
        color: AppColors.cardAlt,
        alignment: Alignment.center,
        child: placeholder ??
            const Icon(Icons.image_outlined,
                color: AppColors.textMuted, size: 20),
      );

  @override
  Widget build(BuildContext context) {
    final a = alamat(url);
    return ClipRRect(
      borderRadius: sudut ?? BorderRadius.circular(radius),
      child: a.isEmpty
          ? _kosong()
          : Image.network(
              a,
              width: width,
              height: height,
              fit: fit,
              webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              errorBuilder: (_, __, ___) => _kosong(),
              loadingBuilder: (_, child, prog) =>
                  prog == null ? child : _kosong(),
            ),
    );
  }
}
