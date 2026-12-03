import 'package:flutter/material.dart';
import 'package:printing/printing.dart';

import '../../core/api.dart';
import '../../core/struk_pdf.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';

/// Struk transaksi (UC-13): tampil, cetak ke printer, atau bagikan sebagai PDF.
class KStrukPage extends StatelessWidget {
  final Map<String, dynamic> pesanan;
  const KStrukPage({super.key, required this.pesanan});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final items = listOf(pesanan['item']);
    final bayar = mapOf(pesanan['pembayaran']);
    final kode = str(pesanan['kode_pesanan']);

    Widget garis() => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text('- ' * 24,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: Fx.body(12, color: p.muted)),
        );

    return Scaf(
      title: 'Struk',
      body: Loader(
        load: () => Api.get('/info-toko'),
        builder: (c, toko, reload) => Column(children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: p.line),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(str(toko['nama'], 'Hayki'),
                        textAlign: TextAlign.center,
                        style: Fx.disp(20, color: Colors.black)),
                    Text(str(toko['alamat']),
                        textAlign: TextAlign.center,
                        style: Fx.body(11.5, color: Colors.black54)),
                    if (str(toko['telepon']).isNotEmpty)
                      Text('Telp. ${str(toko['telepon'])}',
                          textAlign: TextAlign.center,
                          style: Fx.body(11.5, color: Colors.black54)),
                    garis(),
                    KV('No.', kode),
                    KV('Tanggal', tgl(pesanan['tanggal'])),
                    KV('Pelanggan', str(pesanan['pelanggan'], '-')),
                    KV('Kasir', str(pesanan['kasir'], 'Online')),
                    garis(),
                    for (final it in items) ...[
                      Text(str(it['produk']),
                          style: Fx.body(13, w: FontWeight.w700, color: Colors.black)),
                      Row(children: [
                        Expanded(
                          child: Text(
                              '${str(it['warna'])}/${str(it['ukuran'])}  ${it['jumlah']} × ${rp(it['harga'])}',
                              style: Fx.body(12, color: Colors.black54)),
                        ),
                        Text(rp(it['subtotal']),
                            style: Fx.body(12.5, w: FontWeight.w700, color: Colors.black)),
                      ]),
                      const SizedBox(height: 6),
                    ],
                    garis(),
                    KV('Subtotal', rp(pesanan['subtotal'])),
                    if (toInt(pesanan['potongan']) > 0)
                      KV(str(pesanan['promo'], 'Potongan'),
                          '- ${rp(pesanan['potongan'])}'),
                    KV('TOTAL', rp(pesanan['total_harga']), bold: true),
                    KV('Metode', str(bayar['label_metode'], '-')),
                    garis(),
                    Text('Terima kasih sudah berbelanja!',
                        textAlign: TextAlign.center,
                        style: Fx.body(12.5, color: Colors.black54)),
                  ]),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(top: BorderSide(color: p.line)),
            ),
            child: SafeArea(
              top: false,
              child: Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      try {
                        final bytes = await buatStrukPdf(pesanan, toko);
                        await Printing.sharePdf(
                            bytes: bytes, filename: 'struk-$kode.pdf');
                      } catch (e) {
                        toast('$e');
                      }
                    },
                    icon: Icon(Icons.ios_share_rounded, size: 18, color: p.accd),
                    label: Text('Bagikan PDF',
                        style: Fx.body(13, w: FontWeight.w800, color: p.accd)),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      side: BorderSide(color: p.acc),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: PinkButton(
                    label: 'CETAK',
                    icon: Icons.print_rounded,
                    onTap: () async {
                      try {
                        await Printing.layoutPdf(
                          name: 'struk-$kode',
                          onLayout: (format) => buatStrukPdf(pesanan, toko),
                        );
                      } catch (e) {
                        toast('$e');
                      }
                    },
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}
