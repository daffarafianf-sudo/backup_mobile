import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'pembeli_ui.dart';

/// Daftar yang dipakai bersama seluruh halaman pembeli.
class PembeliData {
  /// Kategori toko (`config('toko.kategori')`). Diperbarui dari respons API;
  /// nilai awal sama dengan konfigurasi bawaan web.
  static List<String> kategori = [
    'Pashmina',
    'Segi Empat',
    'Bergo Instan',
    'Inner & Ciput',
    'Aksesoris',
  ];

  /// Ukuran filter dibuat tetap, sama dengan web (AppServiceProvider).
  static const List<String> ukuran = ['S', 'M', 'L', 'XL', 'All Size'];

  static void setKategori(dynamic v) {
    if (v is List && v.isNotEmpty) kategori = v.map((e) => '$e').toList();
  }
}

/// Parameter katalog: `?q=&min=&max=&kategori[]=&ukuran[]=&stok=&urut=`.
class KatalogFilter {
  final String q;
  final int? min;
  final int? max;
  final List<String> kategori;
  final List<String> ukuran;
  final String stok; // all | ready | out
  final String urut; // new | pop | low | high | az

  const KatalogFilter({
    this.q = '',
    this.min,
    this.max,
    this.kategori = const [],
    this.ukuran = const [],
    this.stok = 'all',
    this.urut = 'new',
  });

  KatalogFilter denganUrut(String u) => KatalogFilter(
      q: q, min: min, max: max, kategori: kategori, ukuran: ukuran, stok: stok, urut: u);

  /// Parameter untuk `GET /katalog` (halaman 1 bila [page] kosong).
  Map<String, dynamic> query(int page) => {
        'q': q,
        'min': min,
        'max': max,
        'kategori': kategori,
        'ukuran': ukuran,
        'stok': stok == 'all' ? null : stok,
        'urut': urut == 'new' ? null : urut,
        'page': page > 1 ? page : null,
      };
}

/// Panel filter yang meluncur dari kanan (`.drawer`), sama untuk semua halaman.
class FilterDrawer extends StatefulWidget {
  /// Nilai filter saat ini (q & urut dipertahankan, sisanya menjadi isian awal).
  final KatalogFilter awal;
  final VoidCallback onTutup;
  final ValueChanged<KatalogFilter> onTerapkan;

  const FilterDrawer(
      {super.key, required this.awal, required this.onTutup, required this.onTerapkan});

  @override
  State<FilterDrawer> createState() => _FilterDrawerState();
}

class _FilterDrawerState extends State<FilterDrawer> {
  late final TextEditingController _min =
      TextEditingController(text: widget.awal.min?.toString() ?? '');
  late final TextEditingController _max =
      TextEditingController(text: widget.awal.max?.toString() ?? '');
  late final Set<String> _kategori = {...widget.awal.kategori};
  late final Set<String> _ukuran = {...widget.awal.ukuran};
  late String _stok = widget.awal.stok;

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  int? _angka(String s) {
    final t = s.replaceAll(RegExp(r'[^0-9]'), '');
    if (t.isEmpty) return null;
    return int.tryParse(t);
  }

  void _terapkan() {
    widget.onTerapkan(KatalogFilter(
      q: widget.awal.q,
      urut: widget.awal.urut,
      min: _angka(_min.text),
      max: _angka(_max.text),
      kategori: PembeliData.kategori.where(_kategori.contains).toList(),
      ukuran: PembeliData.ukuran.where(_ukuran.contains).toList(),
      stok: _stok,
    ));
  }

  /// Tombol Reset = tautan ke katalog hanya dengan q & urut (filter lain dihapus).
  void _reset() => widget.onTerapkan(KatalogFilter(q: widget.awal.q, urut: widget.awal.urut));

  @override
  Widget build(BuildContext context) {
    final lebar = math.min(MediaQuery.of(context).size.width * 0.86, 380.0);
    final bawah = MediaQuery.of(context).padding.bottom;

    return Drawer(
      width: lebar,
      backgroundColor: Colors.white,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(24), bottomLeft: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        // ── kepala ──
        Container(
          padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: W.line)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('FILTER', style: W.t(15, w: FontWeight.w700, ls: 2)),
                  WIconBtn('close',
                      transparan: true, onTap: widget.onTutup, semantik: 'Tutup filter'),
                ],
              ),
            ),
          ),
        ),

        // ── isi ──
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _grup('Harga', _harga()),
              _grup(
                  'Kategori',
                  Column(children: [
                    for (final k in PembeliData.kategori)
                      _cek(k, _kategori.contains(k), () {
                        setState(() {
                          _kategori.contains(k) ? _kategori.remove(k) : _kategori.add(k);
                        });
                      }),
                  ])),
              _grup('Ukuran', _ukuranGrid()),
              _grup(
                  'Ketersediaan',
                  Column(children: [
                    for (final o in const [
                      ['all', 'Semua'],
                      ['ready', 'Tersedia'],
                      ['out', 'Habis'],
                    ])
                      _radio(o[1], _stok == o[0], () => setState(() => _stok = o[0])),
                  ]),
                  garis: false),
            ]),
          ),
        ),

        // ── kaki ──
        Container(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 14 + bawah),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: W.line)),
          ),
          child: Row(children: [
            Expanded(child: WBtn('Reset', kind: WBtnKind.ghost, block: true, onTap: _reset)),
            const SizedBox(width: 10),
            Expanded(child: WBtn('Terapkan', block: true, onTap: _terapkan)),
          ]),
        ),
      ]),
    );
  }

  Widget _grup(String judul, Widget isi, {bool garis = true}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          border: garis ? const Border(bottom: BorderSide(color: W.line)) : null,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(judul.toUpperCase(), style: W.t(12, w: FontWeight.w700, ls: 1)),
          ),
          isi,
        ]),
      );

  Widget _harga() => Row(children: [
        Expanded(child: _kolomHarga(_min, 'Harga minimal')),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Text('-', style: TextStyle(color: W.muted)),
        ),
        Expanded(child: _kolomHarga(_max, 'Harga maksimal')),
      ]);

  Widget _kolomHarga(TextEditingController c, String hint) {
    OutlineInputBorder garis(Color w) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: w, width: 1.5));
    return SizedBox(
      height: 40,
      child: TextField(
        controller: c,
        keyboardType: TextInputType.number,
        textAlignVertical: TextAlignVertical.center,
        cursorColor: W.pink600,
        style: W.t(13),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: W.pink50,
          hintText: hint,
          hintStyle: W.t(13, color: const Color(0xFFB59BA9)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          enabledBorder: garis(W.line),
          focusedBorder: garis(W.pink500),
          border: garis(W.line),
        ),
      ),
    );
  }

  Widget _ukuranGrid() => LayoutBuilder(builder: (context, box) {
        final w = (box.maxWidth - 16) / 3;
        return Wrap(spacing: 8, runSpacing: 8, children: [
          for (final u in PembeliData.ukuran)
            GestureDetector(
              onTap: () => setState(() {
                _ukuran.contains(u) ? _ukuran.remove(u) : _ukuran.add(u);
              }),
              child: Container(
                width: w,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _ukuran.contains(u) ? W.ink : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: W.ink, width: 1.5),
                ),
                child: Text(u,
                    style: W.t(12,
                        w: FontWeight.w500,
                        color: _ukuran.contains(u) ? Colors.white : W.ink)),
              ),
            ),
        ]);
      });

  Widget _cek(String teks, bool on, VoidCallback fn) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: fn,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: on ? W.pink600 : Colors.transparent,
                borderRadius: BorderRadius.circular(5),
                border: Border.all(
                    color: on ? W.pink600 : const Color(0xFFB9A2AF), width: 1.5),
              ),
              alignment: Alignment.center,
              child: on
                  ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 10),
            Flexible(child: Text(teks, style: W.t(13))),
          ]),
        ),
      );

  Widget _radio(String teks, bool on, VoidCallback fn) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: fn,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: on ? W.pink600 : const Color(0xFFB9A2AF), width: 1.5),
              ),
              alignment: Alignment.center,
              child: on
                  ? Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                          color: W.pink600, shape: BoxShape.circle))
                  : null,
            ),
            const SizedBox(width: 10),
            Text(teks, style: W.t(13)),
          ]),
        ),
      );
}
