import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';

/// Kelola stok (UC-10): lihat kondisi stok & tambah restock.
class KStokPage extends StatefulWidget {
  const KStokPage({super.key});

  @override
  State<KStokPage> createState() => _KStokPageState();
}

class _KStokPageState extends State<KStokPage> {
  String _q = '';
  String? _status; // habis | menipis | aman
  int _sig = 0;

  void _ubah(VoidCallback f) => setState(() {
        f();
        _sig++;
      });

  Future<void> _restock(Map<String, dynamic> v) async {
    final s = await inputDialog(
      context,
      'Tambah stok',
      '${str(v['produk'])} (${str(v['warna'])}/${str(v['ukuran'])}) — jumlah masuk',
      keyboard: TextInputType.number,
    );
    if (s == null) return;
    final n = int.tryParse(s);
    if (n == null || n < 1) {
      toast('Masukkan jumlah restock yang valid (angka ≥ 1).');
      return;
    }
    try {
      final r = await Api.post('/karyawan/stok/${v['id']}/restock', body: {'jumlah': n});
      toast(str(r['message'], 'Stok ditambah.'));
      if (mounted) setState(() => _sig++);
    } catch (e) {
      toast('$e');
    }
  }

  Widget _ringkas(BuildContext context, String label, dynamic nilai, Color warna) {
    final p = Pal.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: p.line),
        ),
        child: Column(children: [
          Text('$nilai', style: Fx.disp(20, color: warna)),
          Text(label, style: Fx.body(11, color: p.muted)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
        child: TextField(
          textInputAction: TextInputAction.search,
          onSubmitted: (v) => _ubah(() => _q = v.trim()),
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
      SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            ChipSel('Semua', selected: _status == null, onTap: () => _ubah(() => _status = null)),
            const SizedBox(width: 8),
            ChipSel('Habis', selected: _status == 'habis', onTap: () => _ubah(() => _status = 'habis')),
            const SizedBox(width: 8),
            ChipSel('Menipis', selected: _status == 'menipis', onTap: () => _ubah(() => _status = 'menipis')),
            const SizedBox(width: 8),
            ChipSel('Aman', selected: _status == 'aman', onTap: () => _ubah(() => _status = 'aman')),
          ],
        ),
      ),
      const SizedBox(height: 6),
      Expanded(
        child: PagedList(
          key: ValueKey('stok$_sig'),
          fetch: (page) => Api.get('/karyawan/stok',
              query: {'q': _q, 'status': _status, 'page': page}),
          listKey: 'varians',
          emptyText: 'Tidak ada varian yang cocok.',
          header: (c, root) {
            final r = mapOf(root['ringkasan']);
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: Row(children: [
                _ringkas(context, 'Varian', r['total_varian'], p.ink),
                const SizedBox(width: 8),
                _ringkas(context, 'Total stok', r['total_stok'], p.ink),
                const SizedBox(width: 8),
                _ringkas(context, 'Menipis', r['menipis'], p.warn),
                const SizedBox(width: 8),
                _ringkas(context, 'Habis', r['habis'], p.bad),
              ]),
            );
          },
          item: (c, v) => HCard(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(str(v['produk']),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Fx.body(14, w: FontWeight.w700, color: p.ink)),
                  Text('${str(v['warna'])} • ${str(v['ukuran'])}',
                      style: Fx.body(12, color: p.muted)),
                  const SizedBox(height: 6),
                  Row(children: [
                    Pill(str(v['status_stok']).isEmpty
                        ? '-'
                        : str(v['status_stok'])[0].toUpperCase() +
                            str(v['status_stok']).substring(1),
                        kind: kindStatus(str(v['status_stok']))),
                    if (str(v['tanggal_restock']).isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Text('Restock ${tglPendek(v['tanggal_restock'])}',
                          style: Fx.body(11, color: p.muted)),
                    ],
                  ]),
                ]),
              ),
              Column(children: [
                Text('${v['stok']}', style: Fx.disp(24, color: p.ink)),
                const SizedBox(height: 4),
                PinkButton(label: '+ Restock', small: true, onTap: () => _restock(v)),
              ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}

/// Riwayat perubahan stok (UC-10 / FR-27).
class KRiwayatStokPage extends StatefulWidget {
  const KRiwayatStokPage({super.key});

  @override
  State<KRiwayatStokPage> createState() => _KRiwayatStokPageState();
}

class _KRiwayatStokPageState extends State<KRiwayatStokPage> {
  String _q = '';
  String? _arah; // masuk | keluar
  int _sig = 0;

  void _ubah(VoidCallback f) => setState(() {
        f();
        _sig++;
      });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaf(
      title: 'Riwayat Stok',
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: TextField(
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => _ubah(() => _q = v.trim()),
            style: Fx.body(14, color: p.ink),
            decoration: InputDecoration(
              hintText: 'Cari nama produk…',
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
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Row(children: [
            ChipSel('Semua', selected: _arah == null, onTap: () => _ubah(() => _arah = null)),
            const SizedBox(width: 8),
            ChipSel('Masuk', selected: _arah == 'masuk', onTap: () => _ubah(() => _arah = 'masuk')),
            const SizedBox(width: 8),
            ChipSel('Keluar', selected: _arah == 'keluar', onTap: () => _ubah(() => _arah = 'keluar')),
          ]),
        ),
        Expanded(
          child: PagedList(
            key: ValueKey('rs$_sig'),
            fetch: (page) =>
                Api.get('/karyawan/stok/riwayat', query: {'q': _q, 'arah': _arah, 'page': page}),
            listKey: 'riwayat',
            emptyText: 'Belum ada catatan stok.',
            item: (c, r) {
              final lama = toInt(r['stok_lama']);
              final baru = toInt(r['stok_baru']);
              final naik = baru > lama;
              return HCard(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  Icon(naik ? Icons.south_west_rounded : Icons.north_east_rounded,
                      color: naik ? p.ok : p.bad),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(str(r['produk']),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Fx.body(13.5, w: FontWeight.w700, color: p.ink)),
                      Text('${str(r['warna'])} • ${str(r['ukuran'])}',
                          style: Fx.body(11.5, color: p.muted)),
                      Text(
                          '${str(r['keterangan'], '-')} • ${str(r['oleh'], '-')} • ${tgl(r['waktu'])}',
                          style: Fx.body(11, color: p.muted)),
                    ]),
                  ),
                  Text('$lama → $baru',
                      style: Fx.body(13.5, w: FontWeight.w800, color: naik ? p.ok : p.bad)),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}
