import 'riwayat_model.dart';

/// Rekap belanja satu customer (gabungan transaksi online + offline).
class CustomerStat {
  final String key; // nama yang sudah dinormalisasi (huruf kecil, spasi rapi)
  final String nama; // nama untuk ditampilkan
  double total = 0;
  int transaksi = 0;
  int online = 0;
  int offline = 0;
  DateTime? pertama;
  DateTime? terakhir;
  final List<RiwayatItem> riwayat = [];

  CustomerStat(this.key, this.nama);

  double get rataRata => transaksi == 0 ? 0 : total / transaksi;

  void _tambah(RiwayatItem r) {
    total += r.total;
    transaksi++;
    if (r.isOnline) {
      online++;
    } else {
      offline++;
    }
    if (pertama == null || r.createdAt.isBefore(pertama!)) pertama = r.createdAt;
    if (terakhir == null || r.createdAt.isAfter(terakhir!)) terakhir = r.createdAt;
    riwayat.add(r);
  }
}

class CustomerRekap {
  final List<CustomerStat> customer;

  /// Transaksi yang tidak punya nama (tidak bisa dikaitkan ke customer).
  final int tanpaNama;
  final double totalTanpaNama;

  CustomerRekap(this.customer, this.tanpaNama, this.totalTanpaNama);
}

/// "Bu  Rina " dan "bu rina" dianggap customer yang sama.
String normalisasiNama(String? s) =>
    (s ?? '').trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();

bool _namaKosong(String k) => k.isEmpty || k == '-' || k == 'null';

/// Menjumlahkan belanja per customer. Hanya transaksi yang dihitung sebagai
/// penjualan ([RiwayatItem.isPenjualan]: diproses/selesai) yang ikut; transaksi
/// dibatalkan atau belum dibayar tidak menambah total belanja.
CustomerRekap rekapCustomer(Iterable<RiwayatItem> data) {
  final peta = <String, CustomerStat>{};
  var tanpaNama = 0;
  var totalTanpaNama = 0.0;

  for (final r in data) {
    if (!r.isPenjualan) continue;
    final k = normalisasiNama(r.pembeli);
    if (_namaKosong(k)) {
      tanpaNama++;
      totalTanpaNama += r.total;
      continue;
    }
    final nama = r.pembeli!.trim().replaceAll(RegExp(r'\s+'), ' ');
    peta.putIfAbsent(k, () => CustomerStat(k, nama))._tambah(r);
  }

  final list = peta.values.toList();
  for (final c in list) {
    c.riwayat.sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
  return CustomerRekap(list, tanpaNama, totalTanpaNama);
}
