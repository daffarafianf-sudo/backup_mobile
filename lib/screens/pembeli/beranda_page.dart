import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/pantau_pesanan.dart';
import '../../core/session.dart';
import '../../core/ui.dart';
import 'pembeli_filter.dart';
import 'pembeli_frame.dart';
import 'pembeli_ui.dart';
import 'produk_card.dart';

/// Beranda pembeli: hero, kategori, Produk Terbaru, Diskon, Terlaris.
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key});

  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  final GlobalKey _kDiskon = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (Session.masuk && Session.role == 'pembeli') PantauPesanan.mulai();
  }

  @override
  void dispose() {
    PantauPesanan.henti();
    super.dispose();
  }

  void _keDiskon() {
    final c = _kDiskon.currentContext;
    if (c != null) {
      Scrollable.ensureVisible(c,
          duration: const Duration(milliseconds: 400), curve: Curves.easeInOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PembeliFrame(
      child: Loader(
        load: () => Api.get('/beranda', cache: true),
        builder: (context, d, reload) => _isi(context, d, reload),
      ),
    );
  }

  Widget _isi(BuildContext context, Map<String, dynamic> d, Future<void> Function() reload) {
    PembeliData.setKategori(d['kategori']);

    final promos = listOf(d['promos']);
    final terbaru = listOf(d['terbaru']);
    final terlaris = listOf(d['terlaris']);
    final diskon = listOf(d['diskon']);
    final kategori = listOf(d['kategori_detail']);

    return WPage(
      onRefresh: reload,
      children: [
        _Hero(
          promo: promos.isEmpty ? null : promos.first,
          onKatalog: () => bukaKatalog(context),
          onAksesoris: () =>
              bukaKatalog(context, const KatalogFilter(kategori: ['Aksesoris'])),
          onDiskon: _keDiskon,
        ),

        if (kategori.isNotEmpty) ...[
          const SizedBox(height: 26),
          _Kategori(
            data: kategori,
            onTap: (nama) => bukaKatalog(context, KatalogFilter(kategori: [nama])),
          ),
        ],

        if (terbaru.isNotEmpty) ...[
          const SizedBox(height: 26),
          WSectionHead('Produk Terbaru',
              link: 'Lihat semua', onLink: () => bukaKatalog(context)),
          WGridProduk(data: terbaru, onProduk: (id) => bukaProduk(context, id)),
        ],

        if (diskon.isNotEmpty) ...[
          SizedBox(key: _kDiskon, height: 26),
          const WSectionHead('Diskon'),
          _BannerDiskon(promo: promos.isEmpty ? <String, dynamic>{} : promos.first),
          _Scroller(data: diskon, onProduk: (id) => bukaProduk(context, id)),
        ],

        if (terlaris.isNotEmpty) ...[
          const SizedBox(height: 26),
          WSectionHead('Terlaris',
              link: 'Lihat semua',
              onLink: () => bukaKatalog(context, const KatalogFilter(urut: 'pop'))),
          WGridProduk(data: terlaris, onProduk: (id) => bukaProduk(context, id)),
        ],

        if (terbaru.isEmpty)
          const WEmpty(
              emoji: '🛍️',
              judul: 'Produk belum tersedia',
              teks: 'Silakan kembali lagi nanti.'),
      ],
    );
  }
}

// ───────────────────────── Hero (.hero / .slide) ─────────────────────────

class _SlideData {
  final String tag;
  final String judul;
  final String teks;
  final String tombol;
  final String emoji;
  final Color dari;
  final Color ke;
  final VoidCallback onTap;
  const _SlideData(this.tag, this.judul, this.teks, this.tombol, this.emoji,
      this.dari, this.ke, this.onTap);
}

class _Hero extends StatefulWidget {
  final Map<String, dynamic>? promo;
  final VoidCallback onKatalog;
  final VoidCallback onAksesoris;
  final VoidCallback onDiskon;

  const _Hero(
      {required this.promo,
      required this.onKatalog,
      required this.onAksesoris,
      required this.onDiskon});

  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  final PageController _pc = PageController();
  Timer? _timer;
  int _idx = 0;

  List<_SlideData> get _slides {
    final p = widget.promo;
    return [
      _SlideData('KOLEKSI BARU', 'Tampil Anggun,\nSetiap Hari',
          'Hijab pilihan dengan warna favoritmu.', 'Belanja Sekarang', '🧕',
          const Color(0xFFF9CAE1), const Color(0xFFF6A9CD), widget.onKatalog),
      if (p != null)
        _SlideData(
            str(p['label']).toUpperCase(),
            str(p['nama_promo']),
            'Sampai ${tglPendekW(p['berlaku_sampai'])}.',
            'Lihat Diskon',
            '🏷️',
            const Color(0xFFFBEFDA),
            const Color(0xFFF9CAE1),
            widget.onDiskon),
      _SlideData('LENGKAPI GAYAMU', 'Aksesoris\nPendamping',
          'Inner, ciput, dan aksesoris lainnya.', 'Lihat Aksesoris', '👜',
          const Color(0xFFE8D9F7), const Color(0xFFF9CAE1), widget.onAksesoris),
    ];
  }

  @override
  void initState() {
    super.initState();
    // Geser otomatis tiap 4,5 detik (heroTrack di pembeli.js)
    _timer = Timer.periodic(const Duration(milliseconds: 4500), (_) {
      if (!mounted || !_pc.hasClients) return;
      final n = _slides.length;
      _pc.animateToPage((_idx + 1) % n,
          duration: const Duration(milliseconds: 450), curve: Curves.easeInOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lebarLayar = MediaQuery.of(context).size.width;
    final tinggi = lebarLayar >= 900 ? 300.0 : (lebarLayar >= 640 ? 240.0 : 190.0);
    final pad = lebarLayar >= 640 ? 34.0 : 22.0;
    final slides = _slides;
    final aktif = math.min(_idx, slides.length - 1);

    return Column(children: [
      LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth;
        return SizedBox(
          height: tinggi,
          child: OverflowBox(
            // Jarak antar slide 12px: tiap halaman diberi 6px di kiri-kanan
            minWidth: w + 12,
            maxWidth: w + 12,
            alignment: Alignment.center,
            child: PageView(
              controller: _pc,
              onPageChanged: (i) => setState(() => _idx = i),
              children: [
                for (final s in slides)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: _slide(s, w, tinggi, pad, lebarLayar),
                  ),
              ],
            ),
          ),
        );
      }),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < slides.length; i++)
          GestureDetector(
            onTap: () => _pc.animateToPage(i,
                duration: const Duration(milliseconds: 400), curve: Curves.easeInOut),
            child: Padding(
              padding: EdgeInsets.only(left: i == 0 ? 0 : 6),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: i == aktif ? 22 : 7,
                height: 7,
                decoration: BoxDecoration(
                  color: i == aktif ? W.pink600 : W.pink200,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
      ]),
    ]);
  }

  Widget _bulat(double d) => Container(
        width: d,
        height: d,
        decoration: const BoxDecoration(
            color: Color(0x59FFFFFF), shape: BoxShape.circle),
      );

  Widget _slide(_SlideData s, double w, double h, double pad, double lebarLayar) {
    final h2 = lebarLayar >= 900 ? 34.0 : (lebarLayar >= 640 ? 28.0 : 21.0);
    final pSize = lebarLayar >= 640 ? 13.0 : 12.0;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Container(
        height: h,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: const Alignment(-0.866, -0.5),
            end: const Alignment(0.866, 0.5),
            colors: [s.dari, s.ke],
          ),
        ),
        child: Stack(children: [
          Positioned(right: -40, top: -60, child: _bulat(180)), // ::before
          Positioned(
            right: -10,
            bottom: -14,
            width: math.min(w * 0.52, 260),
            child: Transform.rotate(
              angle: 6 * math.pi / 180,
              child: Text(s.emoji,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 110, height: 1)),
            ),
          ),
          Positioned(right: 120, bottom: -40, child: _bulat(90)), // ::after
          Padding(
            padding: EdgeInsets.all(pad),
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: w * 0.56),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999)),
                      child: Text(s.tag,
                          style: W.t(10,
                              w: FontWeight.w600, color: W.pink600, ls: 1, h: 1.5)),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(s.judul,
                          style: W.t(h2, w: FontWeight.w700, h: 1.2)),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(s.teks, style: W.t(pSize, color: W.teks3)),
                    ),
                    WBtn(s.tombol, height: 36, fontSize: 12, onTap: s.onTap),
                  ],
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ───────────────────────── Kategori (.cats) ─────────────────────────

class _Kategori extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final void Function(String nama) onTap;
  const _Kategori({required this.data, required this.onTap});

  Widget _tile(Map<String, dynamic> k) {
    final nama = str(k['nama']);
    return GestureDetector(
      onTap: () => onTap(nama),
      child: SizedBox(
        width: 76,
        child: Column(children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: W.cream,
              borderRadius: BorderRadius.circular(20),
              boxShadow: W.shadowSm,
            ),
            clipBehavior: Clip.antiAlias,
            child: WImg(str(k['foto_url']).isEmpty ? null : str(k['foto_url'])),
          ),
          const SizedBox(height: 8),
          Text(nama,
              textAlign: TextAlign.center,
              style: W.t(11, w: FontWeight.w500, color: W.teks3)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final n = data.length;
    return LayoutBuilder(builder: (context, box) {
      const jarak = 20.0;
      final perlu = n * 76 + (n - 1) * jarak + 8;
      // Muat: kolom sama lebar (1fr); tidak muat: geser ke samping
      if (perlu <= box.maxWidth) {
        final cw = (box.maxWidth - 8 - jarak * (n - 1)) / n;
        return Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 4, 12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) const SizedBox(width: jarak),
              SizedBox(width: cw, child: Center(child: _tile(data[i]))),
            ],
          ]),
        );
      }
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(4, 6, 4, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < n; i++) ...[
            if (i > 0) const SizedBox(width: jarak),
            _tile(data[i]),
          ],
        ]),
      );
    });
  }
}

// ───────────────────────── Banner diskon (.promo) ─────────────────────────

class _BannerDiskon extends StatefulWidget {
  final Map<String, dynamic> promo;
  const _BannerDiskon({required this.promo});

  @override
  State<_BannerDiskon> createState() => _BannerDiskonState();
}

class _BannerDiskonState extends State<_BannerDiskon> {
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  /// Akhir hari pada tanggal berakhir promo (`->endOfDay()` di BerandaController).
  DateTime _akhir() {
    final d = DateTime.tryParse(str(widget.promo['berakhir']));
    if (d == null) return DateTime.now();
    return DateTime(d.year, d.month, d.day, 23, 59, 59);
  }

  @override
  Widget build(BuildContext context) {
    var s = _akhir().difference(DateTime.now()).inSeconds;
    if (s < 0) s = 0;
    String dua(int n) => n.toString().padLeft(2, '0');
    final jam = dua(s ~/ 3600);
    final menit = dua((s % 3600) ~/ 60);
    final detik = dua(s % 60);

    Widget kotak(String angka, String label) => Container(
          constraints: const BoxConstraints(minWidth: 42),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0x38FFFFFF),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(angka,
                style: W.t(15, w: FontWeight.w700, color: Colors.white, h: 1.1)),
            Text(label, style: W.t(9, color: const Color(0xE6FFFFFF), h: 1.5)),
          ]),
        );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment(-0.94, -0.34),
          end: Alignment(0.94, 0.34),
          colors: [W.pink500, W.pink600],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(str(widget.promo['nama_promo']),
                  style: W.t(17, w: FontWeight.w700, color: Colors.white)),
              Text('Berakhir dalam',
                  style: W.t(11.5, color: const Color(0xE6FFFFFF))),
            ]),
          ),
          const SizedBox(width: 12),
          Row(mainAxisSize: MainAxisSize.min, children: [
            kotak(jam, 'Jam'),
            const SizedBox(width: 6),
            kotak(menit, 'Menit'),
            const SizedBox(width: 6),
            kotak(detik, 'Detik'),
          ]),
        ],
      ),
    );
  }
}

// ───────────────────────── Deretan geser (.scroller) ─────────────────────────

class _Scroller extends StatelessWidget {
  final List<Map<String, dynamic>> data;
  final void Function(int id) onProduk;
  const _Scroller({required this.data, required this.onProduk});

  @override
  Widget build(BuildContext context) {
    final lebarKartu = MediaQuery.of(context).size.width >= 640 ? 180.0 : 146.0;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 12),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < data.length; i++) ...[
          if (i > 0) const SizedBox(width: 12),
          SizedBox(
            width: lebarKartu,
            child: WProdukCard(
                p: data[i], onTap: () => onProduk(toInt(data[i]['id']))),
          ),
        ],
      ]),
    );
  }
}
