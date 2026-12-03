import 'package:flutter/foundation.dart';

import 'api.dart';
import 'session.dart';
import 'ui.dart';

/// Data akun untuk bar atas pembeli: foto profil (`auth()->user()->foto_url` di web).
class AkunInfo {
  /// URL foto profil; kosong = pakai logo toko (sama dengan `User::foto_url` di web).
  static final ValueNotifier<String> foto = ValueNotifier<String>('');
  static final ValueNotifier<Map<String, dynamic>> user =
      ValueNotifier<Map<String, dynamic>>(<String, dynamic>{});

  static bool _sedang = false;

  static Future<void> segarkan() async {
    if (!Session.masuk) {
      foto.value = '';
      user.value = <String, dynamic>{};
      return;
    }
    if (_sedang) return;
    _sedang = true;
    try {
      final r = await Api.get('/profil');
      final u = mapOf(r['user']);
      user.value = u;
      foto.value = str(u['foto_url']);
    } catch (_) {
      // gagal diam-diam: foto bawaan tetap tampil
    } finally {
      _sedang = false;
    }
  }

  static void kosongkan() {
    foto.value = '';
    user.value = <String, dynamic>{};
  }
}
