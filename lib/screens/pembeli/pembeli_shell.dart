import 'package:flutter/material.dart';

import 'beranda_page.dart';

/// Pintu masuk tampilan pembeli (dipakai [homeForRole] dan mode tamu di halaman login).
/// Seperti web, tidak ada navigasi bawah: semua halaman dibuka dari bar atas dan
/// tombol di dalam halaman (beranda → katalog → produk → keranjang → checkout → pesanan → akun).
class PembeliShell extends StatelessWidget {
  const PembeliShell({super.key});

  @override
  Widget build(BuildContext context) => const BerandaPage();
}
