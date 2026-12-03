import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan JSON sederhana di perangkat (cache, favorit, keranjang tamu, dll).
class Lokal {
  static Future<dynamic> bacaJson(String kunci) async {
    final p = await SharedPreferences.getInstance();
    final s = p.getString(kunci);
    if (s == null || s.isEmpty) return null;
    try {
      return jsonDecode(s);
    } catch (_) {
      return null;
    }
  }

  static Future<void> tulisJson(String kunci, Object? nilai) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(kunci, jsonEncode(nilai));
  }

  static Future<void> hapus(String kunci) async {
    final p = await SharedPreferences.getInstance();
    await p.remove(kunci);
  }

  /// Hapus semua kunci yang memenuhi [cocok] (mis. cache data pribadi saat logout).
  static Future<void> hapusJika(bool Function(String kunci) cocok) async {
    final p = await SharedPreferences.getInstance();
    for (final k in p.getKeys().toList()) {
      if (cocok(k)) await p.remove(k);
    }
  }
}
