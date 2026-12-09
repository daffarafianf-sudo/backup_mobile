import 'ui.dart';

/// Satu pilihan metode pembayaran yang ditampilkan di aplikasi.
class MetodeBayar {
  final String kode; // kode yang dikirim ke server
  final String label;
  final String ket; // keterangan kecil di samping label
  const MetodeBayar(this.kode, this.label, [this.ket = '']);
}

/// Metode di checkout pembeli, sama dengan checkout web:
/// Bayar Online (Midtrans, hanya bila server menyediakannya) → Transfer Bank →
/// QRIS Toko. Server hanya menerima ketiga kode ini.
List<MetodeBayar> metodePembeli(List<Map<String, dynamic>> dariServer) {
  final midtransSiap = dariServer.any((m) => str(m['kode']) == 'midtrans');
  return [
    if (midtransSiap)
      const MetodeBayar('midtrans', 'Bayar Online', '(QRIS, Virtual Account, E-Wallet, Kartu)'),
    const MetodeBayar('transfer', 'Transfer Bank', '(upload bukti)'),
    const MetodeBayar('qris', 'QRIS Toko', '(upload bukti)'),
  ];
}

/// Metode di kasir toko, sama dengan halaman transaksi toko di web:
/// - Midtrans aktif  → ONLINE (Midtrans) dan CASH
/// - Midtrans belum  → QRIS, BANK, dan CASH
/// CASH (kode `tunai`) adalah pilihan awal.
List<Map<String, dynamic>> metodeKasir(List<Map<String, dynamic>> dariServer) {
  final midtransSiap = dariServer.any((m) => str(m['kode']) == 'midtrans');
  return midtransSiap
      ? [
          {'kode': 'midtrans', 'label': 'ONLINE'},
          {'kode': 'tunai', 'label': 'CASH'},
        ]
      : [
          {'kode': 'qris', 'label': 'QRIS'},
          {'kode': 'transfer', 'label': 'BANK'},
          {'kode': 'tunai', 'label': 'CASH'},
        ];
}
