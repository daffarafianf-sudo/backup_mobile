import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import '../utils/format.dart';
import 'riwayat_model.dart';

/// Catatan manual (pemasukan lain / pengeluaran) yang tersimpan di server
/// (sama dengan data pengeluaran di web).
class CashEntry {
  final String id;
  final bool masuk;
  final String kategori;
  final double jumlah;
  final String catatan;
  final DateTime tanggal;

  CashEntry({
    required this.id,
    required this.masuk,
    required this.kategori,
    required this.jumlah,
    required this.catatan,
    required this.tanggal,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'masuk': masuk,
        'kategori': kategori,
        'jumlah': jumlah,
        'catatan': catatan,
        'tanggal': tanggal.toIso8601String(),
      };

  factory CashEntry.fromJson(Map<String, dynamic> j) => CashEntry(
        id: j['id'].toString(),
        masuk: j['masuk'] == true,
        kategori: j['kategori']?.toString() ?? 'Lainnya',
        jumlah: (j['jumlah'] as num).toDouble().abs(),
        catatan: j['catatan']?.toString() ?? '',
        tanggal: DateTime.parse(j['tanggal'].toString()),
      );
}

/// Kegagalan menyimpan/memuat catatan kas; [toString] berisi pesan untuk pengguna.
class KasException implements Exception {
  final String message;
  KasException(this.message);

  @override
  String toString() => message;
}

/// Satu baris arus kas gabungan (transaksi penjualan + catatan manual).
class ArusKas {
  final String id;
  final bool masuk;
  final String judul;
  final String subjudul;
  final String metode; // dipakai untuk pengelompokan pemasukan
  final String kanal; // Online / Offline / Lainnya
  final String kategori; // dipakai untuk pengelompokan pengeluaran
  final double jumlah;
  final DateTime tanggal;
  final bool manual;

  ArusKas({
    required this.id,
    required this.masuk,
    required this.judul,
    required this.subjudul,
    required this.metode,
    required this.kanal,
    required this.kategori,
    required this.jumlah,
    required this.tanggal,
    required this.manual,
  });
}

/// Ringkasan angka keuangan dari sekumpulan arus kas.
///
/// - Pendapatan kotor  = seluruh pemasukan (penjualan + pemasukan lain)
/// - Pendapatan bersih = pendapatan kotor − pengeluaran
class RingkasanKeuangan {
  final double penjualan;
  final double pemasukanLain;
  final double pengeluaran;

  const RingkasanKeuangan({
    required this.penjualan,
    required this.pemasukanLain,
    required this.pengeluaran,
  });

  double get kotor => penjualan + pemasukanLain;
  double get bersih => kotor - pengeluaran;
}

class PieSlice {
  final String label;
  final double value;
  final Color color;
  const PieSlice(this.label, this.value, this.color);
}

class KeuanganService {
  /// Kunci penyimpanan lama (sebelum catatan dipindah ke server).
  static const _legacyKey = 'keuangan_manual_v1';

  static const kategoriKeluar = [
    'Restock Barang',
    'Gaji Karyawan',
    'Sewa Tempat',
    'Listrik & Air',
    'Promosi & Iklan',
    'Operasional',
    'Lainnya',
  ];

  static const kategoriMasuk = ['Modal Tambahan', 'Pemasukan Lain'];

  static const palette = <Color>[
    Color(0xFFDE6495),
    Color(0xFF1BAF7A),
    Color(0xFF2A78D6),
    Color(0xFFEDA100),
    Color(0xFF6250D6),
    Color(0xFF14B8A6),
    Color(0xFFF97316),
    Color(0xFF64748B),
  ];

  static Future<String> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

  static String _pesan(Map<String, dynamic> res, String cadangan) =>
      res['message']?.toString() ?? cadangan;

  static Future<void>? _migrasi;

  /// Catatan manual dari server. Melempar [KasException] bila gagal dimuat.
  static Future<List<CashEntry>> loadManual() async {
    final token = await _token();
    // Satu proses migrasi saja walau dipanggil dari beberapa layar sekaligus
    _migrasi ??= _pindahkanDataLokal(token).whenComplete(() => _migrasi = null);
    await _migrasi;

    final Map<String, dynamic> res;
    try {
      res = await ApiService.getKas(token);
    } catch (_) {
      throw KasException('Tidak dapat terhubung ke server');
    }
    if (res['success'] != true) {
      throw KasException(_pesan(res, 'Gagal memuat catatan kas'));
    }
    return (res['data'] as List<dynamic>)
        .map((e) => CashEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// Simpan catatan baru ke server; mengembalikan catatan dengan id dari server.
  static Future<CashEntry> tambah(CashEntry e) async {
    final token = await _token();
    final Map<String, dynamic> res;
    try {
      res = await ApiService.tambahKas(
        token,
        masuk: e.masuk,
        kategori: e.kategori,
        jumlah: e.jumlah.round(),
        catatan: e.catatan,
        tanggal: e.tanggal,
      );
    } catch (_) {
      throw KasException('Tidak dapat terhubung ke server');
    }
    if (res['success'] != true) {
      throw KasException(_pesan(res, 'Gagal menyimpan catatan'));
    }
    return CashEntry.fromJson(res['data'] as Map<String, dynamic>);
  }

  static Future<void> hapus(String id) async {
    final token = await _token();
    final Map<String, dynamic> res;
    try {
      res = await ApiService.hapusKas(token, id);
    } catch (_) {
      throw KasException('Tidak dapat terhubung ke server');
    }
    if (res['success'] != true) {
      throw KasException(_pesan(res, 'Gagal menghapus catatan'));
    }
  }

  /// Catatan yang dulu tersimpan hanya di perangkat dikirim sekali ke server.
  /// Yang gagal dikirim tetap disimpan di perangkat (tidak hilang) dan dicoba
  /// lagi pada pemuatan berikutnya.
  static Future<void> _pindahkanDataLokal(String token) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_legacyKey);
    if (raw == null || raw.isEmpty) return;

    List<CashEntry> lokal;
    try {
      lokal = (jsonDecode(raw) as List<dynamic>)
          .map((e) => CashEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      await prefs.remove(_legacyKey); // rusak dan tidak bisa dipulihkan
      return;
    }

    // Pemasukan lebih dulu (supaya saldo cukup untuk pengeluaran), lalu urut tanggal
    lokal.sort((a, b) {
      if (a.masuk != b.masuk) return a.masuk ? -1 : 1;
      return a.tanggal.compareTo(b.tanggal);
    });

    final gagal = <CashEntry>[];
    for (final e in lokal) {
      try {
        final res = await ApiService.tambahKas(
          token,
          masuk: e.masuk,
          kategori: e.kategori,
          jumlah: e.jumlah.round(),
          catatan: e.catatan,
          tanggal: e.tanggal,
        );
        if (res['success'] != true) gagal.add(e);
      } catch (_) {
        gagal.add(e);
      }
    }

    if (gagal.isEmpty) {
      await prefs.remove(_legacyKey);
    } else {
      await prefs.setString(
          _legacyKey, jsonEncode(gagal.map((e) => e.toJson()).toList()));
    }
  }

  static String _cap(String s) {
    if (s.isEmpty || s == '-') return 'Lainnya';
    return s[0].toUpperCase() + s.substring(1);
  }

  /// Gabungkan transaksi selesai + catatan manual, terbaru di atas.
  static List<ArusKas> merge(
      List<RiwayatItem> riwayat, List<CashEntry> manual) {
    final out = <ArusKas>[];
    for (final r in riwayat) {
      if (!r.isPenjualan) continue;
      out.add(ArusKas(
        id: 'trx_${r.tipe}_${r.id}',
        masuk: true,
        judul: r.kode,
        subjudul: r.itemsPreview.isNotEmpty
            ? r.itemsPreview
            : (r.pembeli ?? 'Penjualan'),
        metode: _cap(r.metodeBayar),
        kanal: r.isOnline ? 'Online' : 'Offline',
        kategori: 'Penjualan',
        jumlah: r.total,
        tanggal: r.createdAt,
        manual: false,
      ));
    }
    for (final m in manual) {
      out.add(ArusKas(
        id: m.id,
        masuk: m.masuk,
        judul: m.catatan.isNotEmpty ? m.catatan : m.kategori,
        subjudul: m.kategori,
        metode: m.kategori,
        kanal: 'Lainnya',
        kategori: m.kategori,
        jumlah: m.jumlah,
        tanggal: m.tanggal,
        manual: true,
      ));
    }
    out.sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return out;
  }

  static RingkasanKeuangan ringkas(List<ArusKas> items) {
    var penjualan = 0.0;
    var lain = 0.0;
    var keluar = 0.0;
    for (final it in items) {
      if (!it.masuk) {
        keluar += it.jumlah;
      } else if (it.manual) {
        lain += it.jumlah;
      } else {
        penjualan += it.jumlah;
      }
    }
    return RingkasanKeuangan(
        penjualan: penjualan, pemasukanLain: lain, pengeluaran: keluar);
  }

  /// Saldo seluruh waktu (bukan per periode): total pemasukan − total
  /// pengeluaran. Inilah batas maksimal pengeluaran baru.
  static double saldo(List<RiwayatItem> riwayat, List<CashEntry> manual) =>
      ringkas(merge(riwayat, manual)).bersih;

  /// Mengembalikan pesan error, atau null jika catatan valid.
  /// Jumlah harus > 0, dan pengeluaran tidak boleh melebihi [saldo].
  static String? validasi({
    required bool masuk,
    required double jumlah,
    required double saldo,
  }) {
    if (jumlah.isNaN || jumlah <= 0) return 'Jumlah harus lebih dari Rp 0';
    if (!masuk && jumlah > saldo) {
      final double sisa = saldo > 0 ? saldo : 0.0;
      return sisa > 0
          ? 'Melebihi saldo tersedia (${rupiah(sisa)})'
          : 'Belum ada saldo tersedia. Catat pemasukan dulu.';
    }
    return null;
  }

  /// Menghapus pemasukan manual tidak boleh membuat saldo menjadi negatif.
  static bool bolehHapus({
    required bool masuk,
    required double jumlah,
    required double saldo,
  }) =>
      !masuk || saldo - jumlah >= 0;

  /// [mode]: 'metode' | 'kanal' (pemasukan) atau 'kategori' (pengeluaran).
  static List<PieSlice> group(List<ArusKas> items, String mode) {
    final map = <String, double>{};
    for (final it in items) {
      final key = mode == 'metode'
          ? it.metode
          : mode == 'kanal'
              ? it.kanal
              : it.kategori;
      map[key] = (map[key] ?? 0) + it.jumlah;
    }
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final slices = <PieSlice>[];
    for (var i = 0; i < entries.length; i++) {
      slices.add(PieSlice(
          entries[i].key, entries[i].value, palette[i % palette.length]));
    }
    return slices;
  }
}
