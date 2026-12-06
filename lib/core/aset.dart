import '../services/api_service.dart';

/// Merapikan alamat gambar/aset yang datang dari server web (foto produk,
/// foto profil, bukti bayar, QRIS) supaya selalu bisa dibuka dari perangkat ini.
///
/// Kenapa perlu: server membentuk URL dari alamat yang dipakai saat request,
/// tetapi URL bisa juga berasal dari tempat lain, misalnya:
///  - server dibuka lewat `localhost`/`127.0.0.1` (APP_URL bawaan Laravel),
///    padahal emulator harus `10.0.2.2` dan HP fisik harus IP LAN,
///  - favorit di HP menyimpan URL lama, lalu IP komputer berganti,
///  - server di belakang proxy HTTPS tetapi menulis `http://`.
/// Semua kasus itu diarahkan ke alamat server yang sedang dipakai aplikasi.
class Aset {
  Aset._();

  /// Alamat dasar web (tanpa akhiran `/api`), mis. `http://10.0.2.2:8000`
  /// atau `http://host/Hayki/public` bila dipasang di subfolder.
  static String get akar {
    var b = ApiService.baseUrl.trim();
    while (b.endsWith('/')) {
      b = b.substring(0, b.length - 1);
    }
    if (b.endsWith('/api')) b = b.substring(0, b.length - 4);
    return b;
  }

  /// Folder publik yang dilayani web. Hanya URL yang melewati salah satunya
  /// yang ditulis ulang; URL luar (CDN, dsb.) dibiarkan apa adanya.
  static const List<String> _segmen = ['/storage/', '/images/'];

  static bool _hostLokal(String host) {
    final h = host.toLowerCase();
    if (h == 'localhost' || h == '0.0.0.0' || h == '::1' || h == '10.0.2.2') {
      return true;
    }
    if (h.startsWith('127.') || h.startsWith('192.168.') || h.startsWith('10.')) {
      return true;
    }
    final m = RegExp(r'^172\.(\d{1,3})\.').firstMatch(h);
    if (m != null) {
      final n = int.tryParse(m.group(1)!) ?? 0;
      return n >= 16 && n <= 31;
    }
    return h.endsWith('.local');
  }

  /// Hasil siap dipakai untuk `Image.network`. Kosong bila [mentah] kosong.
  static String url(String? mentah) {
    final s = (mentah ?? '').trim();
    if (s.isEmpty) return '';
    final kecil = s.toLowerCase();
    if (kecil.startsWith('data:') ||
        kecil.startsWith('blob:') ||
        kecil.startsWith('file:')) {
      return s;
    }

    // Path relatif dari server: "storage/produk/a.jpg" atau "/storage/produk/a.jpg"
    if (!s.contains('://')) {
      return '$akar/${s.replaceFirst(RegExp(r'^/+'), '')}';
    }

    final u = Uri.tryParse(s);
    final api = Uri.tryParse(akar);
    if (u == null || api == null || u.host.isEmpty) return s;

    final sama = u.scheme == api.scheme && u.authority == api.authority;
    if (sama) return s;

    final perluDitulis =
        _hostLokal(u.host) || u.host == api.host || u.scheme == 'http';
    if (!perluDitulis) return s;

    final path = u.path;
    for (final seg in _segmen) {
      final i = path.indexOf(seg);
      if (i >= 0) {
        final sisa = path.substring(i);
        return '$akar$sisa${u.hasQuery ? '?${u.query}' : ''}';
      }
    }
    return s;
  }
}
