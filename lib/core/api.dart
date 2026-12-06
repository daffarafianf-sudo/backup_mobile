import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../services/api_service.dart';
import 'lokal.dart';
import 'session.dart';

/// Kesalahan dari server / jaringan. [message] siap ditampilkan ke pengguna.
class ApiError implements Exception {
  final String message;
  final int? status;
  final Map<String, dynamic> body;

  ApiError(this.message, {this.status, this.body = const {}});

  @override
  String toString() => message;
}

/// Klien HTTP untuk seluruh API Hayki (pembeli, karyawan). Token diambil dari
/// [Session]; bila server membalas 401, [onUnauthorized] dipanggil (keluar ke login).
class Api {
  static String get base => ApiService.baseUrl;

  static void Function()? onUnauthorized;

  /// true bila data yang tampil berasal dari cache karena server tidak terjangkau.
  static final ValueNotifier<bool> offline = ValueNotifier<bool>(false);

  /// Pesan yang menjelaskan PENYEBAB gagal terhubung (bukan sekadar "tidak ada koneksi").
  static String pesanGagal(Object e) {
    final alamat = base;
    if (e is TimeoutException) {
      return 'Server tidak merespons (timeout). Periksa alamat server: $alamat';
    }
    if (e is HandshakeException) {
      return 'Sertifikat HTTPS server tidak dipercaya. Pakai alamat http:// atau sertifikat yang valid. ($alamat)';
    }
    if (e is SocketException) {
      final detail = e.osError?.message ?? e.message;
      return 'Tidak dapat menjangkau server $alamat. Pastikan server menyala, alamat benar (bukan localhost di HP) dan firewall mengizinkan. [$detail]';
    }
    if (e is http.ClientException) {
      return 'Koneksi ke server terputus: ${e.message}. Bila terjadi saat mengunggah foto, kemungkinan ukuran file melebihi batas server (upload_max_filesize / post_max_size / client_max_body_size).';
    }
    if (e is FileSystemException) {
      return 'File tidak dapat dibaca: ${e.message}';
    }
    return 'Gagal menghubungi server ($alamat): ${e.runtimeType}';
  }

  /// Uji alamat server tanpa menyimpannya. Mengembalikan teks hasil untuk ditampilkan.
  /// Hasil diawali "BERHASIL" hanya bila server dapat dijangkau DAN backend sudah versi baru
  /// (login semua peran).
  static Future<String> tesServer(String alamatApi) async {
    final u = ApiService.rapikanUrl(alamatApi);
    if (u.isEmpty) return 'Alamat kosong.';
    final t = DateTime.now();
    final h = {'Accept': 'application/json'};
    try {
      final r = await http
          .get(Uri.parse('$u/ping'), headers: h)
          .timeout(const Duration(seconds: 8));
      final ms = DateTime.now().difference(t).inMilliseconds;
      Map<String, dynamic> j = {};
      try {
        final d = jsonDecode(r.body);
        if (d is Map<String, dynamic>) j = d;
      } catch (_) {}

      if (r.statusCode == 200 && j['app'] == 'hayki') {
        final nama = j['nama_toko'] == null ? '' : ' - ${j['nama_toko']}';
        return 'BERHASIL ($ms ms)$nama\nBackend versi ${j['versi']}: login pembeli, karyawan, dan pemilik didukung.';
      }

      if (r.statusCode == 404) {
        // /ping tidak ada: server hidup tetapi backend masih lama, atau alamat salah
        final r2 = await http
            .get(Uri.parse('$u/info-toko'), headers: h)
            .timeout(const Duration(seconds: 8));
        if (r2.statusCode == 200) {
          return 'Server terhubung, tetapi BACKEND BELUM DIPERBARUI (rute /api/ping tidak ada).\n'
              'Akibatnya login pembeli/karyawan ditolak ("hanya untuk pemilik").\n'
              'Salin isi folder backend/ dari paket ke proyek Laravel (timpa), lalu jalankan: php artisan route:clear';
        }
        return 'Server menjawab 404. Alamat salah: harus mengarah ke folder public Laravel + /api.';
      }

      if (r.statusCode == 200) {
        return 'Server menjawab (200) tetapi bukan API Hayki. Periksa alamat (folder public Laravel + /api).';
      }
      return 'Server menjawab kode ${r.statusCode}. Periksa alamat/rute /api.';
    } catch (e) {
      final tmp = base;
      return pesanGagal(e).replaceAll(tmp, u);
    }
  }

  static Map<String, String> _headers({bool json = true}) => {
        'Accept': 'application/json',
        if (json) 'Content-Type': 'application/json',
        if (Session.token.isNotEmpty) 'Authorization': 'Bearer ${Session.token}',
      };

  /// Parameter berisi list dikirim sebagai `kunci[]=a&kunci[]=b` (format Laravel).
  static Uri _uri(String path, [Map<String, dynamic>? query]) {
    final q = <String, dynamic>{};
    if (query != null) {
      query.forEach((k, v) {
        if (v == null) return;
        if (v is Iterable) {
          final list = v.map((e) => '$e').toList();
          if (list.isNotEmpty) q['$k[]'] = list;
        } else if ('$v'.isNotEmpty) {
          q[k] = '$v';
        }
      });
    }
    final u = Uri.parse('$base$path');
    return q.isEmpty ? u : u.replace(queryParameters: q);
  }

  static String _pesan(Map<String, dynamic> d, int code) {
    final errors = d['errors'];
    if (errors is Map && errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return '${first.first}';
      return '$first';
    }
    final m = d['message'];
    if (m is String && m.isNotEmpty) return m;
    return 'Terjadi kesalahan (kode $code).';
  }

  static Map<String, dynamic> _handle(http.Response r) {
    var d = <String, dynamic>{};
    try {
      final j = jsonDecode(r.body);
      if (j is Map<String, dynamic>) d = j;
    } catch (_) {}
    if (r.statusCode >= 200 && r.statusCode < 300) return d;
    if (r.statusCode == 401 && Session.token.isNotEmpty) {
      final cb = onUnauthorized;
      if (cb != null) cb();
    }
    throw ApiError(_pesan(d, r.statusCode), status: r.statusCode, body: d);
  }

  static Future<Map<String, dynamic>> _kirim(
      Future<http.Response> Function() panggil) async {
    http.Response r;
    try {
      r = await panggil().timeout(const Duration(seconds: 30));
    } catch (e) {
      throw ApiError(pesanGagal(e));
    }
    return _handle(r);
  }

  /// [cache] true: hasil disimpan di perangkat dan dipakai saat tidak ada koneksi.
  static Future<Map<String, dynamic>> get(String path,
      {Map<String, dynamic>? query, bool cache = false}) async {
    final uri = _uri(path, query);
    if (!cache) {
      return _kirim(() => http.get(uri, headers: _headers()));
    }
    final kunci = 'cache:$uri';
    try {
      final d = await _kirim(() => http.get(uri, headers: _headers()));
      offline.value = false;
      await Lokal.tulisJson(kunci, d);
      return d;
    } on ApiError catch (e) {
      // status null = gagal terhubung (bukan balasan server) -> pakai cache
      if (e.status == null) {
        final tersimpan = await Lokal.bacaJson(kunci);
        if (tersimpan is Map) {
          offline.value = true;
          return Map<String, dynamic>.from(tersimpan);
        }
      }
      rethrow;
    }
  }

  static Future<Map<String, dynamic>> post(String path,
          {Map<String, dynamic>? body}) =>
      _kirim(() => http.post(_uri(path),
          headers: _headers(), body: jsonEncode(body ?? <String, dynamic>{})));

  static Future<Map<String, dynamic>> put(String path,
          {Map<String, dynamic>? body}) =>
      _kirim(() => http.put(_uri(path),
          headers: _headers(), body: jsonEncode(body ?? <String, dynamic>{})));

  static Future<Map<String, dynamic>> delete(String path) =>
      _kirim(() => http.delete(_uri(path), headers: _headers()));

  /// POST multipart (unggah foto/bukti). [fileField]/[filePath] boleh kosong.
  static Future<Map<String, dynamic>> upload(
    String path, {
    Map<String, String> fields = const {},
    String? fileField,
    String? filePath,
  }) async {
    try {
      final req = http.MultipartRequest('POST', _uri(path));
      req.headers.addAll(_headers(json: false));
      req.fields.addAll(fields);
      if (fileField != null && filePath != null) {
        if (kIsWeb) {
          // Di Web, XFile.path berupa alamat blob: (bukan file di disk), jadi
          // fromPath tidak bisa dipakai. Ambil isinya lewat HTTP lalu kirim sebagai byte.
          final isi = await http.get(Uri.parse(filePath));
          final tipe = isi.headers['content-type'] ?? '';
          final ext = tipe.contains('png') ? 'png' : (tipe.contains('webp') ? 'webp' : 'jpg');
          req.files.add(http.MultipartFile.fromBytes(fileField, isi.bodyBytes,
              filename: 'unggahan.$ext'));
        } else {
          req.files.add(await http.MultipartFile.fromPath(fileField, filePath));
        }
      }
      final sr = await req.send().timeout(const Duration(seconds: 60));
      final r = await http.Response.fromStream(sr);
      return _handle(r);
    } on ApiError {
      rethrow;
    } catch (e) {
      throw ApiError(pesanGagal(e));
    }
  }
}
