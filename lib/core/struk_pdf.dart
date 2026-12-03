import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'ui.dart';

String _waktu(dynamic iso) {
  final d = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (d == null) return '-';
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(d.day)}/${dua(d.month)}/${d.year} ${dua(d.hour)}:${dua(d.minute)}';
}

/// Struk 80 mm (sama dengan struk web). Hanya huruf Latin: font bawaan PDF.
Future<Uint8List> buatStrukPdf(
    Map<String, dynamic> pesanan, Map<String, dynamic> toko) async {
  final doc = pw.Document();
  final items = listOf(pesanan['item']);
  final bayar = mapOf(pesanan['pembayaran']);

  pw.TextStyle gaya({bool tebal = false, double ukuran = 9}) => pw.TextStyle(
      fontSize: ukuran,
      fontWeight: tebal ? pw.FontWeight.bold : pw.FontWeight.normal);

  pw.Widget baris(String k, String v, {bool tebal = false}) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(k, style: gaya(tebal: tebal)),
          pw.Text(v, style: gaya(tebal: tebal)),
        ],
      );

  pw.Widget garis() => pw.Divider(height: 10);

  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.roll80,
      build: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          pw.Text(str(toko['nama'], 'HAYKI').toUpperCase(),
              textAlign: pw.TextAlign.center,
              style: gaya(tebal: true, ukuran: 12)),
          if (str(toko['alamat']).isNotEmpty)
            pw.Text(str(toko['alamat']),
                textAlign: pw.TextAlign.center, style: gaya()),
          if (str(toko['telepon']).isNotEmpty)
            pw.Text('Telp. ${str(toko['telepon'])}',
                textAlign: pw.TextAlign.center, style: gaya()),
          garis(),
          baris('No', str(pesanan['kode_pesanan'])),
          baris('Tanggal', _waktu(pesanan['tanggal'])),
          baris('Pelanggan', str(pesanan['pelanggan'], '-')),
          baris('Kasir', str(pesanan['kasir'], 'Online')),
          garis(),
          for (final it in items) ...[
            pw.Text(
                '${str(it['produk'])} (${str(it['warna'])}/${str(it['ukuran'])})',
                style: gaya(tebal: true)),
            baris('  ${it['jumlah']} x ${rp(it['harga'])}', rp(it['subtotal'])),
            pw.SizedBox(height: 3),
          ],
          garis(),
          baris('Subtotal', rp(pesanan['subtotal'])),
          if (toInt(pesanan['potongan']) > 0)
            baris(str(pesanan['promo'], 'Potongan'), '- ${rp(pesanan['potongan'])}'),
          baris('TOTAL', rp(pesanan['total_harga']), tebal: true),
          baris('Metode', str(bayar['label_metode'], '-')),
          garis(),
          pw.Text('Terima kasih sudah berbelanja!',
              textAlign: pw.TextAlign.center, style: gaya()),
        ],
      ),
    ),
  );

  return doc.save();
}
