import 'package:flutter/material.dart';

import '../../core/ui.dart';
import '../../widgets/ikon.dart';
import 'pembeli_ui.dart';

/// Kartu produk `.card` (`pembeli/_kartu.blade.php`).
class WProdukCard extends StatelessWidget {
  final Map<String, dynamic> p;
  final VoidCallback onTap;

  const WProdukCard({super.key, required this.p, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final ada = toInt(p['total_stok']) > 0;
    final diskon = toInt(p['persen_diskon']);
    final baru = p['baru'] == true;
    final normal = toInt(p['harga_normal']);
    final akhir = toInt(p['harga_akhir']);

    Widget? tag;
    if (ada) {
      if (diskon > 0) {
        tag = _tag('-$diskon%', W.pink600);
      } else if (baru) {
        tag = _tag('Baru', W.ink);
      }
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: W.pink,
        borderRadius: BorderRadius.circular(18),
        boxShadow: W.shadowSm,
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── foto (.card__thumb, rasio 1 : 1,05) ──
        GestureDetector(
          onTap: onTap,
          child: AspectRatio(
            aspectRatio: 1 / 1.05,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: DecoratedBox(
                decoration: kThumbDeco,
                child: Stack(fit: StackFit.expand, children: [
                  WImg(p['foto_url'] == null ? null : '${p['foto_url']}'),
                  if (!ada)
                    Container(
                      color: const Color(0x9EFFFFFF),
                      alignment: Alignment.center,
                      child: Text('HABIS', style: W.t(12, w: FontWeight.w700, ls: 1)),
                    )
                  else if (tag != null)
                    Positioned(top: 8, left: 8, child: tag),
                ]),
              ),
            ),
          ),
        ),

        // ── isi (.card__body) ──
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 4),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 30),
              child: Text(str(p['nama_produk']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: W.t(11.5, w: FontWeight.w600, h: 1.3)),
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (akhir < normal)
                        Text(rpw(normal),
                            style: W.t(10,
                                color: W.muted, dec: TextDecoration.lineThrough)),
                      Text(rpw(akhir), style: W.t(12.5, w: FontWeight.w700)),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Opacity(
                  opacity: ada ? 1 : 0.4,
                  child: GestureDetector(
                    onTap: ada ? onTap : null,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration:
                          const BoxDecoration(color: W.ink, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: const Ikon('cart', size: 15, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _tag(String t, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
        decoration:
            BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
        child: Text(t, style: W.t(10, w: FontWeight.w600, color: Colors.white)),
      );
}

/// `.grid`: 2 kolom (<640), 4 kolom (≥640), 5 kolom (≥900); jarak 12 / 16.
class WGridProduk extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final void Function(int id) onProduk;

  const WGridProduk({super.key, required this.data, required this.onProduk});

  @override
  Widget build(BuildContext context) {
    final lebarLayar = MediaQuery.of(context).size.width;
    final kolom = lebarLayar >= 900 ? 5 : (lebarLayar >= 640 ? 4 : 2);
    final jarak = lebarLayar >= 640 ? 16.0 : 12.0;

    return LayoutBuilder(builder: (context, box) {
      final lebar = (box.maxWidth - jarak * (kolom - 1)) / kolom;
      return Wrap(
        spacing: jarak,
        runSpacing: jarak,
        children: [
          for (final p in data)
            SizedBox(
              width: lebar,
              child: WProdukCard(p: p, onTap: () => onProduk(toInt(p['id']))),
            ),
        ],
      );
    });
  }
}
