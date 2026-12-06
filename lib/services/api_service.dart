import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  /// Alamat API Laravel.
  ///
  /// Bisa diganti tanpa mengubah kode:
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api
  ///
  /// Bila tidak diisi:
  ///  - Android emulator → 10.0.2.2 (alias localhost milik komputer)
  ///  - Chrome / desktop / iOS simulator → 127.0.0.1
  /// HP fisik wajib memakai --dart-define dengan IP LAN komputer.
  static const String _envUrl = String.fromEnvironment('API_BASE_URL');

  /// Alamat yang disimpan pengguna lewat Pengaturan Server (menimpa semua bawaan).
  static String? _urlPengguna;

  static String get baseUrl {
    final u = _urlPengguna;
    if (u != null && u.isNotEmpty) return u;
    return urlBawaan;
  }

  /// Muat alamat server yang tersimpan (dipanggil sekali saat aplikasi mulai).
  static Future<void> muatServer() async {
    final prefs = await SharedPreferences.getInstance();
    _urlPengguna = prefs.getString('server_url');
  }

  /// Simpan alamat server. Kosong = kembali ke alamat bawaan.
  /// Akhiran /api ditambahkan otomatis bila belum ada.
  static Future<void> aturServer(String? url) async {
    final prefs = await SharedPreferences.getInstance();
    final bersih = rapikanUrl(url ?? '');
    if (bersih.isEmpty) {
      _urlPengguna = null;
      await prefs.remove('server_url');
    } else {
      _urlPengguna = bersih;
      await prefs.setString('server_url', bersih);
    }
  }

  static String rapikanUrl(String url) {
    var u = url.trim();
    if (u.isEmpty) return '';
    if (!u.startsWith('http://') && !u.startsWith('https://')) u = 'http://$u';
    while (u.endsWith('/')) {
      u = u.substring(0, u.length - 1);
    }
    if (!u.endsWith('/api')) u = '$u/api';
    return u;
  }

  // Satu ekspresi (tanpa jalur "lewat tanpa return") agar tidak bisa memicu
  // error "A non-null value must be returned" di compiler mana pun.
  static String get urlBawaan => _envUrl.isNotEmpty
      ? _envUrl
      : ((!kIsWeb && defaultTargetPlatform == TargetPlatform.android)
          ? 'http://10.0.2.2:8000/api'
          : 'http://127.0.0.1:8000/api');

  static Map<String, String> _auth(String token) => {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      };

  /// Server selalu membalas JSON, tapi bila server error/HTML tetap
  /// dikembalikan sebagai {success:false, message} agar layar tidak crash.
  static Map<String, dynamic> _decode(http.Response r) {
    try {
      final d = jsonDecode(r.body);
      if (d is Map<String, dynamic>) return d;
    } catch (_) {}
    return {
      'success': false,
      'message': 'Respons server tidak valid (${r.statusCode})',
    };
  }

  // ── Auth ─────────────────────────────────────────────────────────────────────
  /// [email] boleh berisi email atau username.
  ///
  /// Server (Api\AuthController) menerima field `login` dan membalas
  /// `{token, user}` bila berhasil atau `{message}` + status 4xx bila gagal,
  /// tanpa field `success`. Hasilnya dinormalisasi ke bentuk yang dipakai
  /// layar: `{success: true, token, user}` / `{success: false, message}`.
  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final response = await http.post(
      Uri.parse('$baseUrl/login'),
      headers: {'Accept': 'application/json'},
      body: {'login': email, 'password': password},
    );
    final d = _decode(response);
    if (response.statusCode == 200 && d['token'] != null) {
      return {...d, 'success': true};
    }
    // 401 = kredensial salah, 403 = bukan akun pemilik, 422 = form kosong.
    return {
      'success': false,
      'message': d['message']?.toString() ?? 'Login gagal (${response.statusCode})',
    };
  }

  /// Memeriksa token tersimpan saat aplikasi dibuka.
  /// Mengembalikan status HTTP (200 = valid, 401 = dicabut/tidak dikenal),
  /// atau null bila server tidak terjangkau (token tidak dianggap rusak).
  static Future<int?> cekToken(String token) async {
    try {
      final r = await http
          .get(Uri.parse('$baseUrl/me'), headers: _auth(token))
          .timeout(const Duration(seconds: 6));
      return r.statusCode;
    } catch (_) {
      return null;
    }
  }

  /// Mencabut token di server. Gagal koneksi diabaikan: token lokal tetap dihapus.
  static Future<void> logout(String token) async {
    try {
      await http.post(Uri.parse('$baseUrl/logout'), headers: _auth(token));
    } catch (_) {}
  }

  // ── Riwayat ───────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getRiwayat(
    String token, {
    String tipe = 'semua',
    String? dari,
    String? sampai,
    String? q,
  }) async {
    final params = <String, String>{'tipe': tipe};
    if (dari != null) params['dari'] = dari;
    if (sampai != null) params['sampai'] = sampai;
    if (q != null && q.isNotEmpty) params['q'] = q;

    final uri = Uri.parse('$baseUrl/riwayat').replace(queryParameters: params);
    return _decode(await http.get(uri, headers: _auth(token)));
  }

  static Future<Map<String, dynamic>> getRiwayatDetailPesanan(
      String token, int id) async {
    return _decode(await http.get(
      Uri.parse('$baseUrl/riwayat/pesanan/$id'),
      headers: _auth(token),
    ));
  }

  static Future<Map<String, dynamic>> getRiwayatDetailTransaksi(
      String token, int id) async {
    return _decode(await http.get(
      Uri.parse('$baseUrl/riwayat/transaksi/$id'),
      headers: _auth(token),
    ));
  }

  // ── Stok ──────────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getStok(
    String token, {
    String? filter, // 'habis' | 'hampir_habis' | 'aman'
    String? q,
  }) async {
    final params = <String, String>{};
    if (filter != null && filter.isNotEmpty) params['filter'] = filter;
    if (q != null && q.isNotEmpty) params['q'] = q;

    final uri = Uri.parse('$baseUrl/stok').replace(queryParameters: params);
    return _decode(await http.get(uri, headers: _auth(token)));
  }

  static Future<Map<String, dynamic>> tambahStok(
    String token,
    int varianId,
    int jumlah,
  ) async {
    return _decode(await http.patch(
      Uri.parse('$baseUrl/stok/$varianId/tambah'),
      headers: _auth(token),
      body: {'jumlah': jumlah.toString()},
    ));
  }

  // ── Promo ─────────────────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getPromos(String token) async {
    return _decode(
        await http.get(Uri.parse('$baseUrl/promo'), headers: _auth(token)));
  }

  // ── Promo: karyawan ajukan promo baru ─────────────────────────────────────────
  // CATATAN: aplikasi ini hanya untuk pemilik, dan server belum menyediakan
  // endpoint ini (pengajuan promo dilakukan karyawan lewat web).
  static Future<Map<String, dynamic>> ajukanPromo(
    String token, {
    required String namaPromo,
    String? deskripsi,
    required double diskon,
    required String tipeDiskon,
    double minPembelian = 0,
    required String tanggalMulai,
    required String tanggalSelesai,
  }) async {
    return _decode(await http.post(
      Uri.parse('$baseUrl/promo'),
      headers: _auth(token),
      body: {
        'nama_promo': namaPromo,
        if (deskripsi != null && deskripsi.isNotEmpty) 'deskripsi': deskripsi,
        'diskon': diskon.toString(),
        'tipe_diskon': tipeDiskon,
        'min_pembelian': minPembelian.toString(),
        'tanggal_mulai': tanggalMulai,
        'tanggal_selesai': tanggalSelesai,
      },
    ));
  }

  // ── Promo: pemilik setujui ────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> approvePromo(
      String token, int promoId) async {
    return _decode(await http.put(
      Uri.parse('$baseUrl/promo/$promoId/approve'),
      headers: _auth(token),
    ));
  }

  // ── Promo: pemilik tolak ──────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> rejectPromo(
      String token, int promoId) async {
    return _decode(await http.put(
      Uri.parse('$baseUrl/promo/$promoId/reject'),
      headers: _auth(token),
    ));
  }

  // ── Laporan Produk Terjual ────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getLaporanProduk(
    String token, {
    String? dari,
    String? sampai,
    String? q,
    String sort = 'terjual_desc',
  }) async {
    final params = <String, String>{'sort': sort};
    if (dari != null && dari.isNotEmpty) params['dari'] = dari;
    if (sampai != null && sampai.isNotEmpty) params['sampai'] = sampai;
    if (q != null && q.isNotEmpty) params['q'] = q;

    final uri =
        Uri.parse('$baseUrl/laporan/produk').replace(queryParameters: params);
    return _decode(await http.get(uri, headers: _auth(token)));
  }

  // ── Kas: pemasukan lain & pengeluaran (tersimpan di server) ───────────────────
  static Future<Map<String, dynamic>> getKas(String token) async {
    return _decode(
        await http.get(Uri.parse('$baseUrl/kas'), headers: _auth(token)));
  }

  static Future<Map<String, dynamic>> tambahKas(
    String token, {
    required bool masuk,
    required String kategori,
    required int jumlah,
    required String catatan,
    required DateTime tanggal,
  }) async {
    String dua(int n) => n.toString().padLeft(2, '0');
    return _decode(await http.post(
      Uri.parse('$baseUrl/kas'),
      headers: _auth(token),
      body: {
        'jenis': masuk ? 'masuk' : 'keluar',
        'kategori': kategori,
        'jumlah': jumlah.toString(),
        'catatan': catatan,
        'tanggal': '${tanggal.year}-${dua(tanggal.month)}-${dua(tanggal.day)}',
      },
    ));
  }

  static Future<Map<String, dynamic>> hapusKas(String token, String id) async {
    return _decode(await http.delete(
      Uri.parse('$baseUrl/kas/$id'),
      headers: _auth(token),
    ));
  }
}
