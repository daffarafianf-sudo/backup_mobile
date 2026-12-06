import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';
import '../shared/midtrans_screen.dart';
import 'k_struk_page.dart';
import '../../core/aset.dart';

/// Detail pesanan untuk karyawan: verifikasi/tolak bukti, selesai, bayar Midtrans, struk.
class KPesananDetailPage extends StatelessWidget {
  final int pesananId;
  final bool bayarOtomatis;
  const KPesananDetailPage(
      {super.key, required this.pesananId, this.bayarOtomatis = false});

  @override
  Widget build(BuildContext context) {
    return Scaf(
      title: 'Detail Pesanan',
      body: Loader(
        load: () => Api.get('/karyawan/pesanan/$pesananId'),
        builder: (c, data, reload) {
          final status = str(mapOf(data['pesanan'])['status']);
          final aktif = status != 'selesai' && status != 'dibatalkan';
          return AutoRefresh(
            every: const Duration(seconds: 20),
            onTick: () async {
              if (aktif) await reload();
            },
            child: _Body(
              pesanan: mapOf(data['pesanan']),
              reload: reload,
              bayarOtomatis: bayarOtomatis,
            ),
          );
        },
      ),
    );
  }
}

class _Body extends StatefulWidget {
  final Map<String, dynamic> pesanan;
  final Future<void> Function() reload;
  final bool bayarOtomatis;
  const _Body(
      {required this.pesanan, required this.reload, required this.bayarOtomatis});

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  bool _busy = false;
  bool _otomatisSudah = false;

  int get _id => toInt(widget.pesanan['id']);

  @override
  void initState() {
    super.initState();
    if (widget.bayarOtomatis) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_otomatisSudah && mounted) _bayar();
      });
    }
  }

  Future<void> _bayar() async {
    _otomatisSudah = true;
    await bayarMidtrans(context, _id);
    await widget.reload();
  }

  Future<void> _aksi(String jalur, {String? konfirmasi, bool bahaya = false}) async {
    if (konfirmasi != null) {
      final ya = await confirmDialog(context, 'Konfirmasi', konfirmasi,
          yes: 'Lanjut', danger: bahaya);
      if (!ya) return;
    }
    setState(() => _busy = true);
    try {
      final r = await Api.post('/karyawan/pesanan/$_id/$jalur');
      toast(str(r['message'], 'Berhasil.'));
    } catch (e) {
      toast('$e');
    }
    await widget.reload();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final d = widget.pesanan;
    final bayar = mapOf(d['pembayaran']);
    final status = str(d['status']);
    final items = listOf(d['item']);

    return RefreshIndicator(
      onRefresh: widget.reload,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          HCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(str(d['kode_pesanan']), style: Fx.disp(19, color: p.ink))),
                Pill(str(d['label_status']), kind: kindStatus(status)),
              ]),
              const SizedBox(height: 6),
              KV('Pelanggan', str(d['pelanggan'], '-')),
              if (str(d['no_hp']).isNotEmpty) KV('No. HP', str(d['no_hp'])),
              KV('Jenis', str(d['jenis']) == 'toko' ? 'Transaksi toko' : 'Pesanan online'),
              if (str(d['kasir']).isNotEmpty) KV('Kasir', str(d['kasir'])),
              KV('Waktu', tgl(d['tanggal'])),
              if (status == 'dibatalkan' && str(d['alasan_batal']).isNotEmpty)
                KV('Alasan batal', str(d['alasan_batal']), color: p.bad),
            ]),
          ),
          const SizedBox(height: 12),
          HCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Produk', style: Fx.disp(17, color: p.ink)),
              const SizedBox(height: 10),
              for (final it in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    NetImg(str(it['foto_url']), width: 48, height: 48, radius: 12),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(str(it['produk']),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Fx.body(13, w: FontWeight.w700, color: p.ink)),
                        Text(
                            '${str(it['warna'])} • ${str(it['ukuran'])}  ${it['jumlah']} × ${rp(it['harga'])}',
                            style: Fx.body(11.5, color: p.muted)),
                      ]),
                    ),
                    Text(rp(it['subtotal']),
                        style: Fx.body(13, w: FontWeight.w800, color: p.ink)),
                  ]),
                ),
              const Divider(height: 20),
              KV('Subtotal', rp(d['subtotal'])),
              if (toInt(d['potongan']) > 0)
                KV(str(d['promo'], 'Promo'), '- ${rp(d['potongan'])}', color: p.ok),
              KV('Total', rp(d['total_harga']), bold: true),
            ]),
          ),
          const SizedBox(height: 12),
          if (bayar.isNotEmpty)
            HCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text('Pembayaran', style: Fx.disp(17, color: p.ink))),
                  Pill(str(bayar['label_status']), kind: kindStatus(str(bayar['status']))),
                ]),
                const SizedBox(height: 8),
                KV('Metode', str(bayar['label_metode'])),
                if (bayar['tanggal_bayar'] != null) KV('Dibayar', tgl(bayar['tanggal_bayar'])),
                if (str(bayar['bukti_url']).isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Bukti pembayaran',
                      style: Fx.body(12.5, w: FontWeight.w800, color: p.ink2)),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () => showDialog<void>(
                      context: context,
                      builder: (c) => Dialog(
                        child: InteractiveViewer(child: Image.network(Aset.url(str(bayar['bukti_url'])), webHtmlElementStrategy: WebHtmlElementStrategy.fallback)),
                      ),
                    ),
                    child: NetImg(str(bayar['bukti_url']), height: 220, width: double.infinity),
                  ),
                ],
              ]),
            ),
          const SizedBox(height: 16),
          if (d['bisa_verifikasi'] == true) ...[
            PinkButton(
                label: 'VERIFIKASI PEMBAYARAN',
                icon: Icons.verified_rounded,
                busy: _busy,
                onTap: () => _aksi('verifikasi',
                    konfirmasi: 'Pastikan bukti pembayaran sesuai total. Lanjutkan verifikasi?')),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _aksi('tolak',
                      konfirmasi: 'Tolak bukti ini? Pembeli akan diminta mengunggah ulang.',
                      bahaya: true),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                side: BorderSide(color: p.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              child: Text('Tolak Bukti', style: Fx.body(14, w: FontWeight.w800, color: p.bad)),
            ),
          ],
          if (d['bisa_selesai'] == true)
            PinkButton(
                label: 'TANDAI SELESAI',
                icon: Icons.check_circle_rounded,
                busy: _busy,
                onTap: () => _aksi('selesai',
                    konfirmasi: 'Pesanan sudah diserahkan/dikirim ke pembeli?')),
          if (d['midtrans'] == true) ...[
            PinkButton(label: 'BAYAR (MIDTRANS)', icon: Icons.qr_code_2_rounded, onTap: _bayar),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: _busy
                  ? null
                  : () => _aksi('batal',
                      konfirmasi: 'Batalkan pesanan ini dan kembalikan stok?', bahaya: true),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                side: BorderSide(color: p.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
              child: Text('Batalkan Pesanan',
                  style: Fx.body(14, w: FontWeight.w800, color: p.bad)),
            ),
          ],
          if (d['bisa_struk'] == true) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => KStrukPage(pesanan: d)),
              ),
              icon: Icon(Icons.receipt_rounded, color: p.accd, size: 18),
              label: Text('Lihat Struk', style: Fx.body(14, w: FontWeight.w800, color: p.accd)),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
                side: BorderSide(color: p.acc),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
