import 'package:flutter/foundation.dart';

import 'api.dart';
import 'lokal.dart';
import 'ui.dart';

/// Keranjang pengunjung yang belum masuk. Disimpan di perangkat; setelah login
/// dipindahkan ke keranjang akun di server (harga & promo dihitung ulang server).
class KeranjangLokal {
  static const _kunci = 'keranjang_tamu';

  /// Tiap item: varian_id, produk_id, produk, warna, ukuran, foto_url, harga, stok, jumlah
  static final ValueNotifier<List<Map<String, dynamic>>> item =
      ValueNotifier<List<Map<String, dynamic>>>(<Map<String, dynamic>>[]);

  static Future<void> muat() async {
    final d = await Lokal.bacaJson(_kunci);
    item.value = d is List ? listOf(d) : <Map<String, dynamic>>[];
  }

  static int jumlahBarang(List<Map<String, dynamic>> daftar) =>
      daftar.fold<int>(0, (a, e) => a + toInt(e['jumlah']));

  static int subtotal(List<Map<String, dynamic>> daftar) => daftar.fold<int>(
      0, (a, e) => a + toInt(e['harga']) * toInt(e['jumlah']));

  static Future<void> _simpan(List<Map<String, dynamic>> baru) async {
    item.value = baru;
    await Lokal.tulisJson(_kunci, baru);
  }

  /// Menambah [jumlah]; total per varian dibatasi stok. Mengembalikan jumlah akhir.
  static Future<int> tambah(Map<String, dynamic> varian, int jumlah) async {
    final id = toInt(varian['varian_id']);
    final stok = toInt(varian['stok']);
    final baru = List<Map<String, dynamic>>.from(item.value);
    final i = baru.indexWhere((e) => toInt(e['varian_id']) == id);
    var total = jumlah + (i >= 0 ? toInt(baru[i]['jumlah']) : 0);
    if (stok > 0 && total > stok) total = stok;
    final entri = Map<String, dynamic>.from(varian)..['jumlah'] = total;
    if (i >= 0) {
      baru[i] = entri;
    } else {
      baru.add(entri);
    }
    await _simpan(baru);
    return total;
  }

  static Future<void> ubah(int varianId, int jumlah) async {
    final baru = item.value
        .map((e) => toInt(e['varian_id']) == varianId
            ? (Map<String, dynamic>.from(e)..['jumlah'] = jumlah)
            : e)
        .toList();
    await _simpan(baru);
  }

  static Future<void> hapus(int varianId) => _simpan(
      item.value.where((e) => toInt(e['varian_id']) != varianId).toList());

  static Future<void> kosongkan() => _simpan(<Map<String, dynamic>>[]);

  /// Pindahkan ke keranjang akun (setelah login). Mengembalikan pesan ringkas.
  static Future<String> sinkron() async {
    final antrian = List<Map<String, dynamic>>.from(item.value);
    if (antrian.isEmpty) return '';
    var berhasil = 0;
    final gagal = <String>[];
    for (final it in antrian) {
      try {
        await Api.post('/pembeli/keranjang',
            body: {'varian_id': it['varian_id'], 'jumlah': it['jumlah']});
        berhasil++;
      } catch (e) {
        gagal.add('${str(it['produk'])}: $e');
      }
    }
    await kosongkan();
    final awal = '$berhasil barang dari keranjang tamu dipindahkan ke akunmu.';
    return gagal.isEmpty ? awal : '$awal Gagal: ${gagal.join('; ')}';
  }
}
