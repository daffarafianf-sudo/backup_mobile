import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/badge_keranjang.dart';
import '../../core/ui.dart';
import 'pembeli_frame.dart';
import 'pembeli_ui.dart';
import 'pesanan_page.dart';

/// Checkout: ringkasan item, metode pembayaran, total, Buat Pesanan.
/// Bila [varianId] diisi = "Beli Sekarang" (hanya produk itu, keranjang tidak dipakai).
class CheckoutPage extends StatefulWidget {
  final int? varianId;
  final int jumlah;
  const CheckoutPage({super.key, this.varianId, this.jumlah = 1});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  bool _loading = true;
  bool _sibuk = false;
  String _error = '';

  List<Map<String, dynamic>> _items = [];
  Map<String, dynamic>? _promo;
  int _subtotal = 0;
  int _potongan = 0;
  bool _masalahStok = false;
  bool _midtransSiap = false;
  String _metode = 'transfer';

  bool get _langsung => widget.varianId != null;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      Map<String, dynamic> ringkas;
      Map<String, dynamic> r;
      if (_langsung) {
        r = await Api.get('/pembeli/beli-langsung/ringkasan',
            query: {'varian_id': widget.varianId, 'jumlah': widget.jumlah});
        ringkas = mapOf(r['ringkasan']);
        _items = [mapOf(ringkas['item'])];
        _masalahStok = ringkas['stok_cukup'] != true;
      } else {
        r = await Api.get('/pembeli/checkout');
        ringkas = mapOf(r['keranjang']);
        _items = listOf(ringkas['item']);
        _masalahStok = ringkas['ada_masalah_stok'] == true;
        if (_items.isEmpty) {
          // Web: kembali ke keranjang dengan pesan "Keranjang masih kosong."
          toast('Keranjang masih kosong.');
          if (mounted) Navigator.of(context).maybePop();
          return;
        }
      }
      _subtotal = toInt(ringkas['subtotal']);
      _potongan = toInt(ringkas['potongan']);
      final p = ringkas['promo'];
      _promo = p is Map ? Map<String, dynamic>.from(p) : null;
      _midtransSiap =
          listOf(r['metode_pembayaran']).any((m) => str(m['kode']) == 'midtrans');
      _metode = _midtransSiap ? 'midtrans' : 'transfer';
      if (!mounted) return;
      setState(() {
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

  Future<void> _buat() async {
    if (_sibuk || _masalahStok) return;
    setState(() => _sibuk = true);
    try {
      final r = _langsung
          ? await Api.post('/pembeli/beli-langsung', body: {
              'varian_id': widget.varianId,
              'jumlah': widget.jumlah,
              'metode': _metode,
            })
          : await Api.post('/pembeli/checkout', body: {'metode': _metode});
      toast('Pesanan berhasil dibuat. Silakan lakukan pembayaran.');
      BadgeKeranjang.segarkan();
      final id = toInt(mapOf(r['pesanan'])['id']);
      if (!mounted) return;
      // Midtrans: jendela pembayaran langsung dibuka di halaman pesanan
      await Navigator.of(context).pushReplacement(MaterialPageRoute(
        builder: (_) => PesananDetailPage(id: id, bayarSekarang: _metode == 'midtrans'),
      ));
    } on ApiError catch (e) {
      toast(e.message);
      // Stok tidak cukup dsb.: web mengembalikan ke produk / keranjang
      if (e.status == 422 && mounted) Navigator.of(context).maybePop();
    } catch (e) {
      toast('$e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PembeliFrame(
      child: WPage(onRefresh: _muat, children: [
        const WTitle('CHECKOUT'),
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
    if (_error.isNotEmpty) {
      return WEmpty(
          emoji: '⚠️',
          judul: 'Gagal memuat checkout',
          teks: _error,
          tombol: 'Coba lagi',
          onTap: () {
            setState(() {
              _loading = true;
              _error = '';
            });
            _muat();
          });
    }

    final total = _subtotal - _potongan;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (_masalahStok)
        WAlert(
          bahaya: true,
          child: Wrap(children: [
            const Text('Ada produk yang stoknya tidak mencukupi. '),
            GestureDetector(
              onTap: () => Navigator.of(context).maybePop(),
              child: Text(
                  _langsung ? 'Kembali ke produk' : 'Sesuaikan jumlah di keranjang',
                  style: W.t(12.5,
                      color: W.danger, dec: TextDecoration.underline)),
            ),
            const Text('.'),
          ]),
        ),

      for (var i = 0; i < _items.length; i++) ...[
        if (i > 0) const SizedBox(height: 12),
        _item(_items[i]),
      ],
      const SizedBox(height: 12),

      // ── metode pembayaran (.kotak) ──
      WKotak(
        title: 'Metode Pembayaran',
        child: Column(children: [
          if (_midtransSiap)
            WRadio(
              on: _metode == 'midtrans',
              onTap: () => setState(() => _metode = 'midtrans'),
              label: Text.rich(TextSpan(children: [
                TextSpan(text: 'Bayar Online ', style: W.t(13)),
                TextSpan(
                    text: '(QRIS, Virtual Account, E-Wallet, Kartu)',
                    style: W.t(13 * 0.8, color: W.muted)),
              ])),
            ),
          WRadio(
            on: _metode == 'transfer',
            onTap: () => setState(() => _metode = 'transfer'),
            label: Text('Transfer Bank (upload bukti)', style: W.t(13)),
          ),
          WRadio(
            on: _metode == 'qris',
            onTap: () => setState(() => _metode = 'qris'),
            label: Text('QRIS Toko (upload bukti)', style: W.t(13)),
          ),
        ]),
      ),
      const SizedBox(height: 16),

      // ── ringkasan (.summary) ──
      WKotak(
        title: 'Ringkasan',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          WRow('Subtotal', rpw(_subtotal)),
          if (_promo != null)
            WRow('${str(_promo!['nama_promo'])} (${str(_promo!['label'])})',
                '− ${rpw(_potongan)}',
                warna: W.ok),
          WTotal('Total Pembayaran', rpw(total)),
          const SizedBox(height: 14),
          WBtn('Buat Pesanan',
              block: true, onTap: (_masalahStok || _sibuk) ? null : _buat),
          const SizedBox(height: 8),
          WBtn('Kembali',
              kind: WBtnKind.ghost,
              block: true,
              onTap: () => Navigator.of(context).maybePop()),
        ]),
      ),
    ]);
  }

  Widget _item(Map<String, dynamic> it) {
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
          Container(
            width: 86,
            height: 86,
            decoration: kThumbDeco.copyWith(borderRadius: BorderRadius.circular(12)),
            clipBehavior: Clip.antiAlias,
            child: WImg(it['foto_url'] == null ? null : '${it['foto_url']}'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(str(it['produk']), style: W.t(13, w: FontWeight.w600, h: 1.3)),
              const SizedBox(height: 2),
              Text('${str(it['warna'])} · ${str(it['ukuran'])}',
                  style: W.t(11, color: W.teks3)),
              if (it['kena_promo'] == true)
                Text('✓ Kena promo', style: W.t(11, color: W.ok)),
              if (!cukup)
                Text('Stok tidak cukup (sisa ${toInt(it['stok'])})',
                    style: W.t(11, color: W.danger)),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${toInt(it['jumlah'])} × ${rpw(it['harga'])}',
                      style: W.t(11, color: W.teks3)),
                  Text(rpw(it['subtotal']), style: W.t(13, w: FontWeight.w700)),
                ],
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}
