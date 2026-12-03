import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/session.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';
import 'k_pesanan_detail_page.dart';

class KDashboardPage extends StatefulWidget {
  /// Pindah tab shell (1 = Pesanan, 3 = Stok).
  final ValueChanged<int> onGoto;
  const KDashboardPage({super.key, required this.onGoto});

  @override
  State<KDashboardPage> createState() => _KDashboardPageState();
}

class _KDashboardPageState extends State<KDashboardPage> {
  DateTime _tgl = DateTime.now();

  Future<void> _pilihTanggal() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tgl,
      firstDate: DateTime(2024),
      lastDate: DateTime.now(),
    );
    if (d != null) setState(() => _tgl = d);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final iso = tglIso(_tgl);
    return Loader(
      key: ValueKey(iso),
      load: () => Api.get('/karyawan/dashboard', query: {'tanggal': iso}),
      builder: (c, d, reload) => AutoRefresh(
        every: const Duration(seconds: 30),
        onTick: reload,
        child: Builder(builder: (c) {
        final masuk = listOf(d['pesanan_masuk']);
        final menipis = listOf(d['stok_menipis']);
        final menunggu = toInt(d['pesanan_menunggu_verifikasi']);
        return RefreshIndicator(
          onRefresh: reload,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              Text(Session.nama.isEmpty ? 'Halo!' : 'Halo, ${Session.nama}',
                  style: Fx.disp(24, color: p.ink)),
              const SizedBox(height: 12),
              Row(children: [
                IconBtn(Icons.chevron_left_rounded,
                    () => setState(() => _tgl = _tgl.subtract(const Duration(days: 1)))),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: _pilihTanggal,
                    child: Container(
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.line),
                      ),
                      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Icon(Icons.calendar_today_rounded, size: 15, color: p.accd),
                        const SizedBox(width: 8),
                        Text(tglPendek(iso),
                            style: Fx.body(13.5, w: FontWeight.w800, color: p.ink)),
                      ]),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconBtn(Icons.chevron_right_rounded, () {
                  final besok = _tgl.add(const Duration(days: 1));
                  if (!besok.isAfter(DateTime.now())) setState(() => _tgl = besok);
                }),
              ]),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: _stat(context, 'Transaksi', '${d['jumlah_transaksi']}', Icons.receipt_long_rounded)),
                const SizedBox(width: 12),
                Expanded(child: _stat(context, 'Penjualan', rp(d['total']), Icons.payments_rounded)),
              ]),
              if (menunggu > 0) ...[
                const SizedBox(height: 12),
                HCard(
                  onTap: () => widget.onGoto(1),
                  child: Row(children: [
                    Icon(Icons.fact_check_rounded, color: p.warn),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text('$menunggu pesanan menunggu verifikasi pembayaran',
                          style: Fx.body(13, w: FontWeight.w700, color: p.ink)),
                    ),
                    Icon(Icons.chevron_right_rounded, color: p.muted),
                  ]),
                ),
              ],
              const SizedBox(height: 20),
              Text('Pesanan masuk', style: Fx.disp(18, color: p.ink)),
              const SizedBox(height: 10),
              if (masuk.isEmpty)
                HCard(child: Text('Tidak ada pesanan berjalan pada tanggal ini.',
                    style: Fx.body(13, color: p.muted)))
              else
                for (final m in masuk)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: HCard(
                      padding: const EdgeInsets.all(14),
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => KPesananDetailPage(pesananId: toInt(m['id']))),
                        );
                        await reload();
                      },
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(str(m['kode']),
                                style: Fx.body(12, w: FontWeight.w800, color: p.muted)),
                            const SizedBox(height: 2),
                            Text(str(m['pelanggan'], '-'),
                                style: Fx.body(14, w: FontWeight.w700, color: p.ink)),
                          ]),
                        ),
                        Pill(str(m['label_status']), kind: kindStatus(str(m['status']))),
                      ]),
                    ),
                  ),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(child: Text('Stok menipis', style: Fx.disp(18, color: p.ink))),
                GestureDetector(
                  onTap: () => widget.onGoto(3),
                  child: Text('Kelola',
                      style: Fx.body(12.5, w: FontWeight.w700, color: p.accd)),
                ),
              ]),
              const SizedBox(height: 10),
              if (menipis.isEmpty)
                HCard(child: Text('Semua stok aman 👍', style: Fx.body(13, color: p.muted)))
              else
                for (final v in menipis)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: HCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(children: [
                        Expanded(
                          child: Text(
                              '${str(v['produk'])} (${str(v['warna'])}, ${str(v['ukuran'])})',
                              style: Fx.body(13, w: FontWeight.w600, color: p.ink)),
                        ),
                        Pill('Sisa ${v['stok']}',
                            kind: toInt(v['stok']) == 0 ? PillKind.bad : PillKind.warn),
                      ]),
                    ),
                  ),
            ],
          ),
        );
      }),
      ),
    );
  }

  Widget _stat(BuildContext context, String label, String nilai, IconData icon) {
    final p = Pal.of(context);
    return HCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, color: p.acc, size: 22),
        const SizedBox(height: 10),
        Text(nilai, style: Fx.disp(22, color: p.ink)),
        Text(label, style: Fx.body(12, color: p.muted)),
      ]),
    );
  }
}
