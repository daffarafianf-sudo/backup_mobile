import 'package:flutter/material.dart';

import '../screens/login_screen.dart';
import '../screens/karyawan/karyawan_shell.dart';
import '../screens/main_screen.dart';
import '../screens/pembeli/pembeli_shell.dart';
import '../theme/pal.dart';
import 'api.dart';
import 'session.dart';
import 'ui.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Halaman utama sesuai peran pengguna (satu aplikasi, tiga tampilan).
Widget homeForRole(String role) {
  // Tampilan mengikuti web: pembeli = Pink Mode, karyawan = skin karyawan, pemilik = tema lama
  Pal.skin = role == 'pemilik' ? 'pemilik' : (role == 'karyawan' ? 'karyawan' : 'pembeli');
  switch (role) {
    case 'pemilik':
      return const MainScreen();
    case 'karyawan':
      return const KaryawanShell();
    default:
      return const PembeliShell();
  }
}

/// Rute halaman utama. Beranda pembeli diberi nama `beranda` agar tombol logo/kembali
/// bisa kembali ke sana walaupun aplikasi dibuka dari halaman login (mode tamu).
Route<void> ruteHome(String role) => MaterialPageRoute<void>(
      builder: (_) => homeForRole(role),
      settings: RouteSettings(name: role == 'pembeli' ? 'beranda' : 'home'),
    );

bool _keLogin = false;

/// Hapus sesi lalu kembali ke halaman login (menutup semua halaman lain).
Future<void> keLogin() async {
  if (_keLogin) return;
  _keLogin = true;
  Pal.skin = 'pembeli';
  await Session.clear();
  navigatorKey.currentState?.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const LoginScreen()),
    (r) => false,
  );
  _keLogin = false;
}

/// Keluar: cabut token di server (bila bisa) lalu ke halaman login.
Future<void> logout() async {
  try {
    await Api.post('/logout');
  } catch (_) {}
  await keLogin();
}

/// Dipanggil [Api] saat server membalas 401 (token dicabut / tidak valid).
void pasangPenangkap401() {
  Api.onUnauthorized = () {
    toast('Sesi berakhir. Silakan masuk kembali.');
    keLogin();
  };
}
