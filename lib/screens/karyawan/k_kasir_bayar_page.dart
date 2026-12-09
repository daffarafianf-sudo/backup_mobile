import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/metode_bayar.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';
import '../shared/midtrans_screen.dart';

/// Rincian belanja kasir + metode bayar. Menutup halaman dengan id pesanan
/// (int) bila transaksi tersimpan, atau null bila hanya kembali.
class KKasirBayarPage extends StatefulWidget {
  final Map<int, Map<String, dynamic>> items;
  final List<Map<String, dynamic>> metode;
  const KKasirBayarPage({super.key, required this.items, required this.metode});

  @override
  State<KKasirBayarPage> createState() => _KKasirBayarPageState();
}

class _KKasirBayarPageState extends State<KKasirBayarPage> {
  late final Map<int, Map<String, dynamic>> _items;
  final _nama = TextEditingController();
  late final List<Map<String, dynamic>> _metode;
  String _kode = '';
  Map<String, dynamic> _ringkasan = {};
  bool _hitung = true;
  bool _busy = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _items = widget.items;
    // Sama dengan halaman transaksi toko di web; CASH jadi pilihan awal
    _metode = metodeKasir(widget.metode);
    _kode = 'tunai';
    _muatRingkasan();
  }

  @override
  void dispose() {
    _nama.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> get _body => _items.entries
      .map((e) => {'varian_id': e.key, 'jumlah': toInt(e.value['jumlah'])})
      .toList();

  Future<void> _muatRingkasan() async {
    if (_items.isEmpty) {
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() {
      _hitung = true;
      _error = '';
    });
    try {
      final r = await Api.post('/karyawan/toko/ringkasan', body: {'items': _body});
      if (!mounted) return;
      setState(() {
        _ringkasan = mapOf(r['ringkasan']);
        _hitung = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _hitung = false;
      });
    }
  }

  void _ubah(int id, int n) {
    setState(() => _items[id]!['jumlah'] = n);
    _muatRingkasan();
  }

  void _hapus(int id) {
    setState(() => _items.remove(id));
    _muatRingkasan();
  }

  Future<void> _simpan() async {
    if (_kode.isEmpty) {
      toast('Pilih metode pembayaran.');
      return;
    }
    setState(() => _busy = true);
    try {
      final r = await Api.post('/karyawan/toko', body: {
        'items': _body,
        'metode': _kode,
        'nama_pelanggan': _nama.text.trim().isEmpty ? null : _nama.text.trim(),
      });
      final id = toInt(mapOf(r['pesanan'])['id']);
      toast(str(r['message'], 'Transaksi disimpan.'));
      if (r['bayar_midtrans'] == true && mounted) {
        await bayarMidtrans(context, id);
      }
      if (mounted) Navigator.pop(context, id);
      return;
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final promo = mapOf(_ringkasan['promo']);
    final masalah = _ringkasan['ada_masalah_stok'] == true;
    return Scaf(
      title: 'Pembayaran Kasir',
      body: Column(children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              for (final e in _items.entries)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: HCard(
                    padding: const EdgeInsets.all(12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(str(mapOf(e.value['varian'])['produk']),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Fx.body(13.5, w: FontWeight.w700, color: p.ink)),
                          Text(
                              '${str(mapOf(e.value['varian'])['warna'])} • ${str(mapOf(e.value['varian'])['ukuran'])}',
                              style: Fx.body(11.5, color: p.muted)),
                          Text(rp(mapOf(e.value['varian'])['harga_akhir']),
                              style: Fx.body(12.5, w: FontWeight.w800, color: p.accd)),
                        ]),
                      ),
                      Qty(
                        value: toInt(e.value['jumlah']),
                        max: toInt(mapOf(e.value['varian'])['stok']),
                        onChanged: (n) => _ubah(e.key, n),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.delete_outline_rounded, color: p.bad),
                        onPressed: () => _hapus(e.key),
                      ),
                    ]),
                  ),
                ),
              Input(
                  label: 'Nama pelanggan (opsional)',
                  controller: _nama,
                  hint: 'mis. Bu Rina'),
              const SizedBox(height: 18),
              Text('Metode pembayaran', style: Fx.disp(18, color: p.ink)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in _metode)
                  ChipSel(str(m['label']),
                      selected: _kode == str(m['kode']),
                      onTap: () => setState(() => _kode = str(m['kode']))),
              ]),
              if (_kode == 'midtrans')
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                      'Setelah disimpan, layar pembayaran Midtrans akan terbuka (QRIS, e-wallet, VA).',
                      style: Fx.body(12, color: p.muted, h: 1.4)),
                ),
            ],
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
              if (_error.isNotEmpty)
                Text(_error, style: Fx.body(12.5, w: FontWeight.w700, color: p.bad))
              else if (_hitung)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2.4)),
                )
              else ...[
                KV('Subtotal', rp(_ringkasan['subtotal'])),
                if (toInt(_ringkasan['potongan']) > 0)
                  KV(str(promo['nama_promo'], 'Promo'),
                      '- ${rp(_ringkasan['potongan'])}',
                      color: p.ok),
                KV('Total', rp(_ringkasan['total']), bold: true),
              ],
              const SizedBox(height: 10),
              Opacity(
                opacity: (_hitung || masalah || _error.isNotEmpty) ? 0.45 : 1,
                child: IgnorePointer(
                  ignoring: _hitung || masalah || _error.isNotEmpty,
                  child: PinkButton(
                      label: masalah ? 'STOK TIDAK CUKUP' : 'SIMPAN TRANSAKSI',
                      onTap: _simpan,
                      busy: _busy),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
