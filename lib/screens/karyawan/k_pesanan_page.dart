import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';
import 'k_pesanan_detail_page.dart';

/// Daftar pesanan untuk karyawan (online + transaksi kasir).
class KPesananPage extends StatefulWidget {
  const KPesananPage({super.key});

  @override
  State<KPesananPage> createState() => _KPesananPageState();
}

class _KPesananPageState extends State<KPesananPage> {
  int _tab = 0;
  String _q = '';
  String? _jenis; // online | toko
  int _sig = 0;

  void _ubah(VoidCallback f) => setState(() {
        f();
        _sig++;
      });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
        child: Row(children: [
          Seg(
            labels: const ['Berjalan', 'Riwayat'],
            selected: _tab,
            onChanged: (i) => _ubah(() => _tab = i),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: TextField(
          textInputAction: TextInputAction.search,
          onSubmitted: (v) => _ubah(() => _q = v.trim()),
          style: Fx.body(14, color: p.ink),
          decoration: InputDecoration(
            hintText: 'Cari kode atau nama pelanggan…',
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
          ChipSel('Semua', selected: _jenis == null, onTap: () => _ubah(() => _jenis = null)),
          const SizedBox(width: 8),
          ChipSel('Online', selected: _jenis == 'online', onTap: () => _ubah(() => _jenis = 'online')),
          const SizedBox(width: 8),
          ChipSel('Toko', selected: _jenis == 'toko', onTap: () => _ubah(() => _jenis = 'toko')),
        ]),
      ),
      Expanded(
        child: PagedList(
          key: ValueKey('kp$_tab$_sig'),
          fetch: (page) => Api.get(
              _tab == 0 ? '/karyawan/pesanan' : '/karyawan/pesanan/riwayat',
              query: {'q': _q, 'jenis': _jenis, 'page': page}),
          listKey: 'pesanan',
          emptyText: _tab == 0 ? 'Tidak ada pesanan berjalan.' : 'Belum ada riwayat.',
          header: (c, root) {
            final n = toInt(root['menunggu_verifikasi']);
            if (n <= 0 || _tab != 0) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(children: [
                Icon(Icons.fact_check_rounded, size: 18, color: p.warn),
                const SizedBox(width: 8),
                Text('$n menunggu verifikasi pembayaran',
                    style: Fx.body(12.5, w: FontWeight.w700, color: p.warn)),
              ]),
            );
          },
          item: (c, m) => HCard(
            padding: const EdgeInsets.all(14),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => KPesananDetailPage(pesananId: toInt(m['id']))),
              );
              if (mounted) setState(() => _sig++);
            },
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(str(m['kode_pesanan']),
                      style: Fx.body(12, w: FontWeight.w800, color: p.muted)),
                ),
                Pill(str(m['label_status']), kind: kindStatus(str(m['status']))),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                Expanded(
                  child: Text(str(m['pelanggan'], '-'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Fx.body(14, w: FontWeight.w700, color: p.ink)),
                ),
                Pill(str(m['jenis']) == 'toko' ? 'Toko' : 'Online', kind: PillKind.mut),
              ]),
              const SizedBox(height: 6),
              Row(children: [
                Text('${m['jumlah_item']} barang • ${tgl(m['tanggal'])}',
                    style: Fx.body(11.5, color: p.muted)),
                const Spacer(),
                Text(rp(m['total_harga']),
                    style: Fx.body(13.5, w: FontWeight.w800, color: p.accd)),
              ]),
            ]),
          ),
        ),
      ),
    ]);
  }
}
