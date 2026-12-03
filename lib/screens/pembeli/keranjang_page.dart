import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/badge_keranjang.dart';
import '../../core/ui.dart';
import '../../widgets/ikon.dart';
import 'checkout_page.dart';
import 'pembeli_frame.dart';
import 'pembeli_ui.dart';

/// Keranjang belanja: daftar item, ubah jumlah, hapus, ringkasan, tombol Checkout.
class KeranjangPage extends StatefulWidget {
  const KeranjangPage({super.key});

  @override
  State<KeranjangPage> createState() => _KeranjangPageState();
}

class _KeranjangPageState extends State<KeranjangPage> {
  Map<String, dynamic>? _k; // `keranjang` dari API
  bool _loading = true;
  bool _sibuk = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _muat();
  }

  void _terapkan(Map<String, dynamic> r) {
    final k = mapOf(r['keranjang']);
    BadgeKeranjang.jumlah.value = toInt(k['jumlah_barang']);
    _k = k;
  }

  Future<void> _muat() async {
    try {
      final r = await Api.get('/pembeli/keranjang');
      if (!mounted) return;
      setState(() {
        _terapkan(r);
        _loading = false;
        _error = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  Future<void> _aksi(Future<Map<String, dynamic>> Function() fn) async {
    if (_sibuk) return;
    setState(() => _sibuk = true);
    try {
      final r = await fn();
      toast(str(r['message']));
      if (mounted) setState(() => _terapkan(r));
    } catch (e) {
      toast('$e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _ubah(Map<String, dynamic> it, int jumlah) => _aksi(
      () => Api.put('/pembeli/keranjang/${toInt(it['id'])}', body: {'jumlah': jumlah}));

  void _hapus(Map<String, dynamic> it) =>
      _aksi(() => Api.delete('/pembeli/keranjang/${toInt(it['id'])}'));

  Future<void> _checkout() async {
    await pergi(context, const CheckoutPage());
    if (mounted) _muat(); // web memuat ulang halaman saat kembali
  }

  @override
  Widget build(BuildContext context) {
    return PembeliFrame(
      child: WPage(onRefresh: _muat, children: [
        const WTitle('KERANJANG'),
        _isi(),
      ]),
    );
  }

  Widget _isi() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator(color: W.pink600)),
      );
    }
    final k = _k;
    if (k == null) {
      return WEmpty(
          emoji: '⚠️',
          judul: 'Gagal memuat keranjang',
          teks: _error,
          tombol: 'Coba lagi',
          onTap: () {
            setState(() => _loading = true);
            _muat();
          });
    }
    final items = listOf(k['item']);
    if (items.isEmpty) {
      return WEmpty(
        emoji: '🛍️',
        judul: 'Keranjangmu masih kosong',
        teks: 'Yuk cari hijab favoritmu dulu!',
        tombol: 'Mulai Belanja',
        onTap: () => bukaKatalog(context),
      );
    }

    final subtotal = toInt(k['subtotal']);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      for (var i = 0; i < items.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        _item(items[i]),
      ],
      const SizedBox(height: 16),
      // ── ringkasan (.summary) ──
      WKotak(
        title: 'Ringkasan Belanja',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          WRow('Total barang', '${toInt(k['jumlah_barang'])} item'),
          WRow('Subtotal', rpw(subtotal)),
          const WRow('Promo', 'Dihitung saat checkout'),
          WTotal('Total', rpw(subtotal)),
          const SizedBox(height: 14),
          WBtn('Checkout', block: true, onTap: _checkout),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: Text('Pembayaran lewat transfer bank atau QRIS.',
                textAlign: TextAlign.center, style: W.t(11, color: W.muted)),
          ),
        ]),
      ),
    ]);
  }

  Widget _item(Map<String, dynamic> it) {
    final id = toInt(it['produk_id']);
    final jumlah = toInt(it['jumlah']);
    final stok = toInt(it['stok']);
    final cukup = it['stok_cukup'] == true;

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: W.pink,
        borderRadius: BorderRadius.circular(18),
        boxShadow: W.shadowSm,
      ),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          GestureDetector(
            onTap: () => bukaProduk(context, id),
            child: Container(
              width: 86,
              height: 86,
              decoration: kThumbDeco.copyWith(borderRadius: BorderRadius.circular(12)),
              clipBehavior: Clip.antiAlias,
              child: WImg(it['foto_url'] == null ? null : '${it['foto_url']}'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => bukaProduk(context, id),
                      child: Text(str(it['produk']),
                          style: W.t(13, w: FontWeight.w600, h: 1.3)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sibuk ? null : () => _hapus(it),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                          color: Color(0xB3FFFFFF), shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child: const Ikon('trash', size: 16, color: W.danger),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text('${str(it['warna'])} · ${str(it['ukuran'])}',
                  style: W.t(11, color: W.teks3)),
              if (!cukup)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text('Stok tersisa $stok', style: W.t(11, color: W.danger)),
                ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(rpw(it['subtotal']), style: W.t(13, w: FontWeight.w700)),
                  WStepper(
                    qty: jumlah,
                    onMinus: (jumlah <= 1 || _sibuk) ? null : () => _ubah(it, jumlah - 1),
                    onPlus: (jumlah >= stok || _sibuk) ? null : () => _ubah(it, jumlah + 1),
                  ),
                ],
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
