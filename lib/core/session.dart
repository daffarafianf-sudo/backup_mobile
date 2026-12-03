import 'package:shared_preferences/shared_preferences.dart';

import 'lokal.dart';

/// Sesi login yang disimpan di perangkat. Kunci sama dengan yang dibaca
/// layar-layar pemilik (`token`, `role`), jadi keduanya selalu sinkron.
class Session {
  static String token = '';
  static String role = ''; // pembeli | karyawan | pemilik
  static String nama = '';

  static bool get masuk => token.isNotEmpty;

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    token = prefs.getString('token') ?? '';
    role = prefs.getString('role') ?? '';
    nama = prefs.getString('nama') ?? '';

    // "Ingat saya" tidak dicentang saat login: sesi hanya berlaku selama aplikasi
    // dibuka, seperti cookie sesi di web. Saat aplikasi dibuka lagi, login diminta ulang.
    if (token.isNotEmpty && prefs.getBool('ingat') == false) {
      token = '';
      role = '';
      nama = '';
      await prefs.remove('token');
      await prefs.remove('role');
      await prefs.remove('nama');
    }
  }

  static Future<void> save({
    required String token,
    required String role,
    String nama = '',
    bool ingat = true,
  }) async {
    Session.token = token;
    Session.role = role;
    Session.nama = nama;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('role', role);
    await prefs.setString('nama', nama);
    await prefs.setBool('ingat', ingat);
  }

  static Future<void> clear() async {
    token = '';
    role = '';
    nama = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('role');
    await prefs.remove('nama');
    // Data pribadi pembeli tidak boleh terbaca akun lain di perangkat yang sama
    await Lokal.hapusJika((k) =>
        k == 'pesanan_status' || (k.startsWith('cache:') && k.contains('/pembeli/')));
  }
}
