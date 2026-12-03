import 'package:flutter/foundation.dart';

import 'lokal.dart';
import 'ui.dart';

Map<String, dynamic> _ringkasProduk(Map<String, dynamic> p) => {
      'id': toInt(p['id']),
      'nama_produk': str(p['nama_produk']),
      'kategori': str(p['kategori']),
      'foto_url': p['foto_url'],
      'harga_normal': toInt(p['harga_normal']),
      'harga_akhir': toInt(p['harga_akhir']),
      'persen_diskon': toInt(p['persen_diskon']),
      'total_stok': toInt(p['total_stok']),
      'terjual': toInt(p['terjual']),
    };

/// Daftar produk yang disimpan di perangkat (favorit & terakhir dilihat).
class _Daftar {
  final String kunci;
  final int maks;
  final ValueNotifier<List<Map<String, dynamic>>> data =
      ValueNotifier<List<Map<String, dynamic>>>(<Map<String, dynamic>>[]);

  _Daftar(this.kunci, this.maks);

  Future<void> muat() async {
    final d = await Lokal.bacaJson(kunci);
    data.value = d is List ? listOf(d) : <Map<String, dynamic>>[];
  }

  bool ada(int id) => data.value.any((e) => toInt(e['id']) == id);

  Future<void> _simpan(List<Map<String, dynamic>> baru) async {
    data.value = baru;
    await Lokal.tulisJson(kunci, baru);
  }

  /// Tambah di urutan pertama; bila sudah ada, dipindah ke depan.
  Future<void> depan(Map<String, dynamic> produk) async {
    final id = toInt(produk['id']);
    final baru = data.value.where((e) => toInt(e['id']) != id).toList();
    baru.insert(0, _ringkasProduk(produk));
    await _simpan(baru.take(maks).toList());
  }

  Future<void> toggle(Map<String, dynamic> produk) async {
    final id = toInt(produk['id']);
    if (ada(id)) {
      await _simpan(data.value.where((e) => toInt(e['id']) != id).toList());
    } else {
      await depan(produk);
    }
  }
}

/// Produk favorit (hati) - tersimpan di perangkat ini.
final Favorit = _Daftar('favorit', 200);

/// 10 produk yang terakhir dibuka.
final TerakhirDilihat = _Daftar('terakhir_dilihat', 10);

/// Riwayat kata kunci pencarian katalog.
class RiwayatCari {
  static const _kunci = 'riwayat_cari';

  static Future<List<String>> muat() async {
    final d = await Lokal.bacaJson(_kunci);
    return d is List ? d.map((e) => '$e').toList() : <String>[];
  }

  static Future<List<String>> catat(String kata) async {
    final t = kata.trim();
    final daftar = await muat();
    if (t.isEmpty) return daftar;
    daftar.removeWhere((e) => e.toLowerCase() == t.toLowerCase());
    daftar.insert(0, t);
    final baru = daftar.take(8).toList();
    await Lokal.tulisJson(_kunci, baru);
    return baru;
  }

  static Future<void> hapus() => Lokal.hapus(_kunci);
}
