import 'package:flutter/material.dart';

import '../../core/koleksi_lokal.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import 'pembeli_frame.dart' show bukaProduk;
import 'produk_card.dart';

/// Produk favorit, disimpan di perangkat (tanpa perlu login).
class FavoritPage extends StatelessWidget {
  const FavoritPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaf(
      title: 'Favorit',
      body: ValueListenableBuilder<List<Map<String, dynamic>>>(
        valueListenable: Favorit.data,
        builder: (c, daftar, _) {
          if (daftar.isEmpty) {
            return const Empty(
                'Belum ada favorit.\nKetuk ikon hati pada produk untuk menyimpannya.',
                icon: Icons.favorite_border_rounded);
          }
          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text('Tersimpan di perangkat ini. Harga & stok terbaru terlihat saat produk dibuka.',
                  style: Fx.body(11.5, color: p.muted)),
            ),
            Expanded(
              child: GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 0.66,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                ),
                itemCount: daftar.length,
                itemBuilder: (_, i) => WProdukCard(
                  p: daftar[i],
                  onTap: () => bukaProduk(context, toInt(daftar[i]['id'])),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }
}
