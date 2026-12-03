import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/badge_keranjang.dart';
import '../../core/session.dart';
import '../../core/ui.dart';
import '../../widgets/ikon.dart';
import '../login_screen.dart';
import 'checkout_page.dart';
import 'pembeli_frame.dart';
import 'pembeli_ui.dart';
import 'produk_card.dart';

/// Detail produk: pilih warna → ukuran → jumlah, lalu masukkan keranjang / beli sekarang.
class ProdukDetailPage extends StatefulWidget {
  final int id;
  const ProdukDetailPage({super.key, required this.id});

  @override
  State<ProdukDetailPage> createState() => _ProdukDetailPageState();
}

class _ProdukDetailPageState extends State<ProdukDetailPage>
    with SingleTickerProviderStateMixin {
  static String? _waCache;

  Map<String, dynamic>? _data;
  String _error = '';
  bool _loading = true;
  bool _sibuk = false;

  // pilihan pembeli (objek `sel` di pembeli.js)
  String? _warna;
  String? _ukuran;
  int _qty = 1;

  late final AnimationController _geleng =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  late final Animation<double> _gelengX = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0.0, end: -5.0), weight: 20),
    TweenSequenceItem(tween: Tween(begin: -5.0, end: 5.0), weight: 20),
    TweenSequenceItem(tween: Tween(begin: 5.0, end: -5.0), weight: 20),
    TweenSequenceItem(tween: Tween(begin: -5.0, end: 5.0), weight: 20),
    TweenSequenceItem(tween: Tween(begin: 5.0, end: 0.0), weight: 20),
  ]).animate(_geleng);

  bool get _pembeli => Session.masuk && Session.role == 'pembeli';

  Map<String, dynamic> get _produk => mapOf(_data?['produk']);
  List<Map<String, dynamic>> get _varians => listOf(_produk['varians']);

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _geleng.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final r = await Api.get('/katalog/${widget.id}', cache: true);
      if (!mounted) return;
      setState(() {
        _data = r;
        _loading = false;
        _error = '';
        _pilihAwal();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  // ───────── logika pilihan (port dari pembeli.js) ─────────

  String _u(Map<String, dynamic> v) => '${v['ukuran'] ?? ''}';
  String _w(Map<String, dynamic> v) => '${v['warna'] ?? ''}';

  Map<String, dynamic>? get _cur {
    for (final v in _varians) {
      if (_w(v) == _warna && _u(v) == _ukuran) return v;
    }
    return null;
  }

  void _pilihAwal() {
    final vs = _varians;
    if (vs.isEmpty) return;
    final pertama = vs.firstWhere((v) => toInt(v['stok']) > 0, orElse: () => vs.first);
    _warna = _w(pertama);
    _ukuran = null;
    _qty = 1;
    _segarkan();
  }

  void _segarkan() {
    final ada = _varians.where((v) => _w(v) == _warna).toList();
    final tersedia = ada.where((v) => toInt(v['stok']) > 0).toList();
    if (!tersedia.any((v) => _u(v) == _ukuran)) {
      _ukuran = tersedia.length == 1 ? _u(tersedia.first) : null; // otomatis jika cuma satu
    }
    final v = _cur;
    if (v != null) _qty = math.max(1, math.min(_qty, toInt(v['stok'])));
  }

  void _gantiWarna(String w) => setState(() {
        _warna = w;
        _segarkan();
      });

  void _gantiUkuran(String u) => setState(() {
        _ukuran = u;
        _segarkan();
      });

  void _ubahQty(int d) {
    final v = _cur;
    final maks = v != null ? toInt(v['stok']) : 99;
    setState(() {
      _qty = math.min(maks, math.max(1, _qty + d));
      _segarkan();
    });
  }

  // ───────── aksi ─────────

  Future<void> _wa() async {
    try {
      var wa = _waCache;
      if (wa == null) {
        final r = await Api.get('/info-toko');
        wa = str(r['whatsapp']);
        if (wa.isNotEmpty) _waCache = wa;
      }
      if (wa.isEmpty) {
        toast('Nomor WhatsApp toko belum tersedia.');
        return;
      }
      final teks = Uri.encodeQueryComponent('Halo, saya tertarik dengan ${str(_produk['nama_produk'])}');
      await bukaUrl('$wa?text=$teks');
    } catch (e) {
      toast('$e');
    }
  }

  Future<void> _kirim({required bool beliSekarang}) async {
    if (_sibuk) return;
    final v = _cur;
    if (v == null) {
      _geleng.forward(from: 0);
      toast('Pilih ukuran dulu ya 😊');
      return;
    }
    final stok = toInt(v['stok']);

    // "Beli Sekarang": tidak menyentuh keranjang, langsung ke checkout hanya untuk produk ini
    if (beliSekarang) {
      if (_qty > stok) {
        toast('Stok ${str(_produk['nama_produk'])} (${_w(v)}/${_u(v)}) tersisa $stok.');
        return;
      }
      await pergi(context, CheckoutPage(varianId: toInt(v['id']), jumlah: _qty));
      return;
    }

    setState(() => _sibuk = true);
    try {
      await Api.post('/pembeli/keranjang',
          body: {'varian_id': toInt(v['id']), 'jumlah': _qty});
      toast('Produk ditambahkan ke keranjang.');
      BadgeKeranjang.segarkan();
      // Web memuat ulang halaman setelah menambah: pilihan kembali ke awal
      if (mounted) setState(_pilihAwal);
    } catch (e) {
      toast('$e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  // ───────── tampilan ─────────

  Color _hex(String? h) {
    final s = (h ?? '').replaceAll('#', '');
    final n = int.tryParse(s.length == 6 ? 'FF$s' : s, radix: 16);
    return n == null ? const Color(0xFFBDB8C0) : Color(n);
  }

  @override
  Widget build(BuildContext context) {
    final p = _produk;
    final nama = str(p['nama_produk']);
    final siap = _data != null;

    return PembeliFrame(
      key: ValueKey(siap ? 'siap' : 'muat'),
      chatSiap: siap,
      chatProdukId: siap ? widget.id : null,
      chatProdukNama: nama,
      actionBar: siap ? _actionBar() : null,
      child: _loading
          ? const Center(child: CircularProgressIndicator(color: W.pink600))
          : (!siap
              ? Center(
                  child: WEmpty(
                      emoji: '⚠️',
                      judul: 'Gagal memuat produk',
                      teks: _error,
                      tombol: 'Coba lagi',
                      onTap: () {
                        setState(() => _loading = true);
                        _muat();
                      }))
              : _isi()),
    );
  }

  Widget _isi() {
    final p = _produk;
    final vs = _varians;
    final lainnya = listOf(_data!['lainnya']);

    final akhirMin = vs.isEmpty ? 0 : vs.map((v) => toInt(v['harga_akhir'])).reduce(math.min);
    final normalMin = vs.isEmpty ? 0 : vs.map((v) => toInt(v['harga'])).reduce(math.min);
    final beragam = vs.map((v) => toInt(v['harga_akhir'])).toSet().length > 1;
    final totalStok = vs.fold<int>(0, (a, v) => a + toInt(v['stok']));

    // warna unik (urut kemunculan) dan ukuran unik
    final warnaList = <Map<String, dynamic>>[];
    for (final v in vs) {
      if (!warnaList.any((x) => _w(x) == _w(v))) warnaList.add(v);
    }
    final ukuranList = <String>[];
    for (final v in vs) {
      if (!ukuranList.contains(_u(v))) ukuranList.add(_u(v));
    }

    final cur = _cur;

    // ── harga ──
    Widget harga;
    if (cur != null) {
      final akhir = toInt(cur['harga_akhir']);
      final normal = toInt(cur['harga']);
      harga = Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        children: [
          Text(rpw(akhir), style: W.t(24, w: FontWeight.w700)),
          if (akhir < normal) ...[
            Text(rpw(normal),
                style: W.t(13, color: W.muted, dec: TextDecoration.lineThrough)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
              decoration: BoxDecoration(
                  color: W.pink600, borderRadius: BorderRadius.circular(999)),
              child: Text(str(cur['promo']),
                  style: W.t(11, w: FontWeight.w600, color: Colors.white)),
            ),
          ],
        ],
      );
    } else {
      harga = Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        children: [
          Text('${beragam ? 'Mulai ' : ''}${rpw(akhirMin)}',
              style: W.t(24, w: FontWeight.w700)),
          if (akhirMin < normalMin)
            Text(rpw(normalMin),
                style: W.t(13, color: W.muted, dec: TextDecoration.lineThrough)),
        ],
      );
    }

    // ── stok ──
    final String stokTeks;
    final bool stokAda;
    if (cur != null) {
      stokTeks = '● Stok ${toInt(cur['stok'])}';
      stokAda = true;
    } else {
      stokAda = totalStok > 0;
      stokTeks = stokAda ? '● Stok tersedia' : '● Stok habis';
    }

    final ada = vs.where((v) => _w(v) == _warna).toList();

    return WPage(
      bawah: 124,
      onRefresh: _muat,
      children: [
        // ── galeri ──
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: W.shadowSm,
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(fit: StackFit.expand, children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-0.34, -0.94),
                    end: Alignment(0.34, 0.94),
                    colors: [Colors.white, Color(0xFFF7E6EE)],
                  ),
                ),
              ),
              WImg(p['foto_url'] == null ? null : '${p['foto_url']}'),
              Positioned(
                top: 12,
                left: 12,
                child: GestureDetector(
                  onTap: () {
                    final nav = Navigator.of(context);
                    if (nav.canPop()) nav.pop();
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: W.shadowSm),
                    alignment: Alignment.center,
                    child: const Ikon('back', size: 20, color: W.ink),
                  ),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 18),

        // ── info ──
        Text(str(p['nama_produk']), style: W.t(19, w: FontWeight.w600, h: 1.3)),
        Padding(padding: const EdgeInsets.only(top: 6, bottom: 4), child: harga),
        Wrap(spacing: 14, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('Terjual ${toInt(p['terjual'])}+', style: W.t(12, color: W.muted)),
          Text(stokTeks,
              style: W.t(12, w: FontWeight.w600, color: stokAda ? W.ok : W.danger)),
        ]),

        // Warna
        _label('Warna', sub: _warna),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final v in warnaList)
            GestureDetector(
              onTap: () => _gantiWarna(_w(v)),
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _w(v) == _warna ? W.pink100 : W.cream,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: _w(v) == _warna ? W.pink600 : Colors.transparent, width: 2),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: _hex('${v['hex']}'),
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0x1F000000), width: 1.5),
                  ),
                ),
              ),
            ),
        ]),

        // Ukuran
        _label('Ukuran'),
        AnimatedBuilder(
          animation: _gelengX,
          builder: (context, child) =>
              Transform.translate(offset: Offset(_gelengX.value, 0), child: child),
          child: Wrap(spacing: 8, runSpacing: 8, children: [
            for (final u in ukuranList) _ukuranTombol(u, ada),
          ]),
        ),

        // Jumlah
        _label('Jumlah'),
        Align(
          alignment: Alignment.centerLeft,
          child: WStepper(
            qty: _qty,
            onMinus: () => _ubahQty(-1),
            onPlus: () => _ubahQty(1),
          ),
        ),

        Container(
            height: 1,
            margin: const EdgeInsets.only(top: 22),
            color: W.line),
        const SizedBox(height: 26),
        const WSectionHead('Deskripsi'),
        Text(str(p['deskripsi'], 'Belum ada deskripsi.'),
            style: W.t(13, color: W.teks2, h: 1.7)),

        // ── Produk Lainnya ──
        if (lainnya.isNotEmpty) ...[
          const SizedBox(height: 26),
          WSectionHead('Produk Lainnya',
              link: 'Lihat semua', onLink: () => bukaKatalog(context)),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(2, 4, 2, 12),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (var i = 0; i < lainnya.length; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                SizedBox(
                  width: MediaQuery.of(context).size.width >= 640 ? 180 : 146,
                  child: WProdukCard(
                    p: lainnya[i],
                    onTap: () => bukaProduk(context, toInt(lainnya[i]['id'])),
                  ),
                ),
              ],
            ]),
          ),
        ],
      ],
    );
  }

  Widget _label(String t, {String? sub}) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text.rich(TextSpan(children: [
          TextSpan(text: t.toUpperCase(), style: W.t(12, w: FontWeight.w700, ls: 1)),
          if (sub != null && sub.isNotEmpty)
            TextSpan(
                text: '  $sub',
                style: W.t(12, w: FontWeight.w500, color: W.muted, ls: 0)),
        ])),
      );

  Widget _ukuranTombol(String u, List<Map<String, dynamic>> ada) {
    Map<String, dynamic>? v;
    for (final x in ada) {
      if (_u(x) == u) v = x;
    }
    final mati = v == null || toInt(v['stok']) < 1;
    final on = u == _ukuran;
    return Opacity(
      opacity: mati ? 0.35 : 1,
      child: GestureDetector(
        onTap: mati ? null : () => _gantiUkuran(u),
        child: Container(
          constraints: const BoxConstraints(minWidth: 50),
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? W.ink : Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: W.ink, width: 1.5),
          ),
          child: Text(u,
              style: W.t(12,
                  w: FontWeight.w500,
                  color: on ? Colors.white : W.ink,
                  dec: mati ? TextDecoration.lineThrough : null)),
        ),
      ),
    );
  }

  /// `.actionbar`: WhatsApp + Masukkan Keranjang + Beli Sekarang (atau "Login untuk membeli").
  Widget _actionBar() {
    final totalStok = _varians.fold<int>(0, (a, v) => a + toInt(v['stok']));
    final habis = totalStok < 1;
    final bawah = MediaQuery.of(context).padding.bottom;

    Widget isi;
    if (_pembeli) {
      isi = Row(children: [
        WIconBtn('wa', putih: true, onTap: _wa, semantik: 'Chat WhatsApp'),
        const SizedBox(width: 10),
        Expanded(
          child: WBtn('Masukkan Keranjang',
              kind: WBtnKind.ghost,
              ghostColor: W.ink,
              block: true,
              height: 42,
              onTap: habis || _sibuk ? null : () => _kirim(beliSekarang: false)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: WBtn('Beli Sekarang',
              block: true,
              height: 42,
              onTap: habis || _sibuk ? null : () => _kirim(beliSekarang: true)),
        ),
      ]);
    } else {
      isi = Row(children: [
        WIconBtn('wa', putih: true, onTap: _wa, semantik: 'Chat WhatsApp'),
        const SizedBox(width: 10),
        Expanded(
          child: WBtn('Login untuk membeli',
              block: true,
              height: 42,
              onTap: () => pergi(context, LoginScreen(kembaliProdukId: widget.id))),
        ),
      ]);
    }

    return Container(
      padding: EdgeInsets.fromLTRB(W.gutter, 10, W.gutter, 10 + bawah),
      decoration: const BoxDecoration(
        color: W.pink,
        boxShadow: [
          BoxShadow(color: Color(0x2EC93E83), blurRadius: 20, offset: Offset(0, -6)),
        ],
      ),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200 - 2 * W.gutter), child: isi),
      ),
    );
  }
}
