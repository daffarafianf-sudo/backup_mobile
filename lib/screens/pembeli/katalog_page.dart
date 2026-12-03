import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import 'pembeli_filter.dart';
import 'pembeli_frame.dart';
import 'pembeli_ui.dart';
import 'produk_card.dart';

/// Daftar produk dengan pencarian, filter, urutan dan halaman (`katalog/index.blade.php`).
class KatalogPage extends StatefulWidget {
  final KatalogFilter filter;
  const KatalogPage({super.key, this.filter = const KatalogFilter()});

  @override
  State<KatalogPage> createState() => _KatalogPageState();
}

class _KatalogPageState extends State<KatalogPage> {
  static const _urutan = {
    'new': 'Terbaru',
    'pop': 'Terlaris',
    'low': 'Harga terendah',
    'high': 'Harga tertinggi',
    'az': 'Nama A–Z',
  };

  late KatalogFilter _f = widget.filter;
  final ScrollController _sc = ScrollController();
  int _page = 1;
  bool _loading = true;
  String _error = '';
  Map<String, dynamic>? _produk; // paginator Laravel

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final r = await Api.get('/katalog', query: _f.query(_page), cache: true);
      PembeliData.setKategori(r['kategori']);
      if (!mounted) return;
      setState(() {
        _produk = mapOf(r['produk']);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _keHalaman(int p) {
    _page = p;
    _muat();
    if (_sc.hasClients) _sc.jumpTo(0);
  }

  void _urut(String u) {
    // Mengubah urutan = membuka ulang katalog di halaman 1 (page dihapus)
    _f = _f.denganUrut(u);
    _page = 1;
    _muat();
  }

  Widget _pilihUrut() {
    return PopupMenuButton<String>(
      onSelected: _urut,
      color: Colors.white,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      itemBuilder: (c) => [
        for (final e in _urutan.entries)
          PopupMenuItem<String>(
            value: e.key,
            height: 40,
            child: Text(e.value,
                style: W.t(12,
                    w: e.key == _f.urut ? FontWeight.w600 : FontWeight.w400,
                    color: e.key == _f.urut ? W.pink600 : W.ink)),
          ),
      ],
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: W.line, width: 1.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_urutan[_f.urut] ?? 'Terbaru', style: W.t(12, color: W.ink)),
          const SizedBox(width: 6),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: W.muted),
        ]),
      ),
    );
  }

  Widget _isi() {
    if (_loading && _produk == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator(color: W.pink600)),
      );
    }
    if (_produk == null) {
      return WEmpty(
        emoji: '⚠️',
        judul: 'Gagal memuat produk',
        teks: _error,
        tombol: 'Coba lagi',
        onTap: _muat,
      );
    }
    final data = listOf(_produk!['data']);
    if (data.isEmpty) {
      return WEmpty(
        emoji: '🔍',
        judul: 'Produk tidak ditemukan',
        teks: 'Coba ubah kata kunci atau reset filter kamu.',
        tombol: 'Reset',
        onTap: () => bukaKatalog(context),
      );
    }
    return Opacity(
      opacity: _loading ? 0.5 : 1,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        WGridProduk(data: data, onProduk: (id) => bukaProduk(context, id)),
        WPager(
          page: toInt(_produk!['current_page']),
          last: toInt(_produk!['last_page']),
          onPage: _keHalaman,
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = toInt(_produk?['total']);
    return PembeliFrame(
      filter: _f,
      child: WPage(
        controller: _sc,
        onRefresh: _muat,
        children: [
          const WTitle('PRODUK'),
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$total produk', style: W.t(12, color: W.muted)),
                _pilihUrut(),
              ],
            ),
          ),
          _isi(),
        ],
      ),
    );
  }
}
