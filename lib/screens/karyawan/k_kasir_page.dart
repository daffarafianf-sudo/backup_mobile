import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';
import 'k_kasir_bayar_page.dart';
import 'k_pesanan_detail_page.dart';

/// Kasir: pilih varian yang stoknya ada, kumpulkan di daftar belanja, lalu bayar.
class KKasirPage extends StatefulWidget {
  const KKasirPage({super.key});

  @override
  State<KKasirPage> createState() => _KKasirPageState();
}

class _KKasirPageState extends State<KKasirPage> {
  String _q = '';
  int _sig = 0;
  List<Map<String, dynamic>> _metode = [];

  /// varian_id -> {varian: data varian, jumlah: n}
  final Map<int, Map<String, dynamic>> _cart = {};

  int get _jumlahBarang =>
      _cart.values.fold<int>(0, (a, e) => a + toInt(e['jumlah']));

  int get _estimasi => _cart.values.fold<int>(
      0,
      (a, e) =>
          a + toInt(mapOf(e['varian'])['harga_akhir']) * toInt(e['jumlah']));

  void _tambah(Map<String, dynamic> v) {
    final id = toInt(v['id']);
    final sekarang = _cart.containsKey(id) ? toInt(_cart[id]!['jumlah']) : 0;
    if (sekarang + 1 > toInt(v['stok'])) {
      toast('Stok ${str(v['produk'])} (${str(v['warna'])}/${str(v['ukuran'])}) hanya ${v['stok']}.');
      return;
    }
    setState(() => _cart[id] = {'varian': v, 'jumlah': sekarang + 1});
  }

  Future<Map<String, dynamic>> _fetch(int page) async {
    final r = await Api.get('/karyawan/toko/varian', query: {'q': _q, 'page': page});
    if (mounted && _metode.isEmpty) {
      setState(() => _metode = listOf(r['metode']));
    }
    return r;
  }

  Future<void> _bayar() async {
    final hasil = await Navigator.push<int>(
      context,
      MaterialPageRoute(
        builder: (_) => KKasirBayarPage(
          items: _cart, // peta yang sama: perubahan jumlah/hapus ikut tersimpan
          metode: _metode,
        ),
      ),
    );
    if (!mounted) return;
    if (hasil == null) {
      // kembali dari halaman bayar: tampilkan jumlah terbaru
      setState(() => _sig++);
      return;
    }
    setState(() {
      _cart.clear();
      _sig++;
    });
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => KPesananDetailPage(pesananId: hasil)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
        child: TextField(
          textInputAction: TextInputAction.search,
          onSubmitted: (v) => setState(() {
            _q = v.trim();
            _sig++;
          }),
          style: Fx.body(14, color: p.ink),
          decoration: InputDecoration(
            hintText: 'Cari produk, warna, ukuran…',
            hintStyle: Fx.body(14, color: p.muted),
            prefixIcon: Icon(Icons.search_rounded, color: p.muted),
            filled: true,
            fillColor: p.surface,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.line)),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.line)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: p.acc, width: 1.6)),
          ),
        ),
      ),
      Expanded(
        child: PagedList(
          key: ValueKey('kasir$_sig'),
          fetch: _fetch,
          listKey: 'varians',
          emptyText: 'Tidak ada varian dengan stok tersedia.',
          item: (c, v) {
            final id = toInt(v['id']);
            final n = _cart.containsKey(id) ? toInt(_cart[id]!['jumlah']) : 0;
            final promo = str(v['promo']);
            return HCard(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                NetImg(str(v['foto_url']), width: 54, height: 54, radius: 12),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(str(v['produk']),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Fx.body(13.5, w: FontWeight.w700, color: p.ink)),
                    Text('${str(v['warna'])} • ${str(v['ukuran'])}  |  Stok ${v['stok']}',
                        style: Fx.body(11.5, color: p.muted)),
                    const SizedBox(height: 3),
                    Row(children: [
                      Text(rp(v['harga_akhir']),
                          style: Fx.body(13, w: FontWeight.w800, color: p.accd)),
                      if (toInt(v['harga_akhir']) < toInt(v['harga'])) ...[
                        const SizedBox(width: 6),
                        Text(rp(v['harga']),
                            style: Fx.body(11, color: p.muted)
                                .copyWith(decoration: TextDecoration.lineThrough)),
                      ],
                      if (promo.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Pill(promo, kind: PillKind.ok),
                      ],
                    ]),
                  ]),
                ),
                const SizedBox(width: 8),
                if (n > 0)
                  Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                        color: p.accs, borderRadius: BorderRadius.circular(99)),
                    child: Text('$n',
                        style: Fx.body(12, w: FontWeight.w800, color: p.accd)),
                  ),
                IconBtn(Icons.add_rounded, () => _tambah(v)),
              ]),
            );
          },
        ),
      ),
      if (_cart.isNotEmpty)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(top: BorderSide(color: p.line)),
          ),
          child: SafeArea(
            top: false,
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('$_jumlahBarang barang',
                      style: Fx.body(12, color: p.muted)),
                  Text(rp(_estimasi),
                      style: Fx.disp(20, color: p.ink)),
                ]),
              ),
              PinkButton(label: 'BAYAR', small: true, icon: Icons.shopping_cart_checkout_rounded, onTap: _bayar),
            ]),
          ),
        ),
    ]);
  }
}
