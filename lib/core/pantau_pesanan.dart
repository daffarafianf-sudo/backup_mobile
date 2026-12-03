import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'lokal.dart';
import 'session.dart';
import 'ui.dart';

/// Memantau status pesanan pembeli selama aplikasi terbuka. Bila status berubah
/// (mis. pembayaran diverifikasi) tampil pemberitahuan di dalam aplikasi.
class PantauPesanan {
  /// Jumlah perubahan yang belum dilihat (lencana di tab Pesanan).
  static final ValueNotifier<int> belumDilihat = ValueNotifier<int>(0);

  static Timer? _timer;
  static bool _jalan = false;

  static void mulai() {
    henti();
    _cek();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) => _cek());
  }

  static void henti() {
    _timer?.cancel();
    _timer = null;
  }

  static Future<void> _cek() async {
    if (_jalan || !Session.masuk) return;
    _jalan = true;
    try {
      final tersimpan = await Lokal.bacaJson('pesanan_status');
      final lama = <String, String>{};
      if (tersimpan is Map) {
        tersimpan.forEach((k, v) => lama['$k'] = '$v');
      }

      final baru = <String, String>{};
      final label = <String, String>{};
      final kode = <String, String>{};
      for (final jalur in ['/pembeli/pesanan', '/pembeli/pesanan/riwayat']) {
        final r = await Api.get(jalur);
        for (final p in listOf(mapOf(r['pesanan'])['data'])) {
          final id = '${p['id']}';
          baru[id] = str(p['status']);
          label[id] = str(p['label_status']);
          kode[id] = str(p['kode_pesanan']);
        }
      }

      // Putaran pertama hanya mencatat; pemberitahuan baru muncul setelahnya
      if (tersimpan is Map) {
        var n = 0;
        baru.forEach((id, st) {
          if (lama.containsKey(id) && lama[id] != st) {
            n++;
            toast('Pesanan ${kode[id]}: ${label[id]}');
          }
        });
        if (n > 0) belumDilihat.value += n;
      }
      await Lokal.tulisJson('pesanan_status', baru);
    } catch (_) {}
    _jalan = false;
  }
}
