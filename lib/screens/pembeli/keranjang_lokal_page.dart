import 'package:flutter/material.dart';

import '../../core/keranjang_lokal.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';
import '../login_screen.dart';
import 'pembeli_frame.dart' show bukaProduk;

/// Keranjang untuk pengunjung yang belum masuk (tersimpan di perangkat).
class KeranjangLokalPage extends StatelessWidget {
  final VoidCallback onBelanja;
  const KeranjangLokalPage({super.key, required this.onBelanja});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return ValueListenableBuilder<List<Map<String, dynamic>>>(
      valueListenable: KeranjangLokal.item,
      builder: (c, items, _) {
        if (items.isEmpty) {
          return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            const Empty('Keranjang masih kosong.', icon: Icons.shopping_bag_outlined),
            PinkButton(label: 'MULAI BELANJA', small: true, onTap: onBelanja),
          ]);
        }
        return Column(children: [
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              itemCount: items.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final it = items[i];
                final id = toInt(it['varian_id']);
                return HCard(
                  padding: const EdgeInsets.all(12),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    GestureDetector(
                      onTap: () => bukaProduk(context, toInt(it['produk_id'])),
                      child: NetImg(str(it['foto_url']), width: 78, height: 78),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(str(it['produk']),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Fx.body(13.5, w: FontWeight.w700, color: p.ink)),
                        Text('${str(it['warna'])} • ${str(it['ukuran'])}',
                            style: Fx.body(12, color: p.muted)),
                        const SizedBox(height: 4),
                        Text(rp(it['harga']),
                            style: Fx.body(13.5, w: FontWeight.w800, color: p.accd)),
                        const SizedBox(height: 8),
                        Row(children: [
                          Qty(
                            value: toInt(it['jumlah']),
                            max: toInt(it['stok']) < 1 ? 1 : toInt(it['stok']),
                            onChanged: (n) => KeranjangLokal.ubah(id, n),
                          ),
                          const Spacer(),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(Icons.delete_outline_rounded, color: p.bad),
                            onPressed: () => KeranjangLokal.hapus(id),
                          ),
                        ]),
                      ]),
                    ),
                  ]),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(top: BorderSide(color: p.line)),
            ),
            child: SafeArea(
              top: false,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                KV('Estimasi (${KeranjangLokal.jumlahBarang(items)} barang)',
                    rp(KeranjangLokal.subtotal(items)),
                    bold: true),
                const SizedBox(height: 4),
                Text('Promo & stok dihitung ulang saat checkout.',
                    style: Fx.body(11.5, color: p.muted)),
                const SizedBox(height: 10),
                PinkButton(
                  label: 'MASUK UNTUK CHECKOUT',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                ),
              ]),
            ),
          ),
        ]);
      },
    );
  }
}
