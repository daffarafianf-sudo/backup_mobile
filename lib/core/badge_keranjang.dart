import 'package:flutter/foundation.dart';

import 'api.dart';
import 'session.dart';
import 'ui.dart';

/// Jumlah barang di keranjang untuk lencana ikon tas di bar atas.
class BadgeKeranjang {
  static final ValueNotifier<int> jumlah = ValueNotifier<int>(0);

  static Future<void> segarkan() async {
    if (!Session.masuk) {
      jumlah.value = 0;
      return;
    }
    try {
      final r = await Api.get('/pembeli/keranjang');
      jumlah.value = toInt(mapOf(r['keranjang'])['jumlah_barang']);
    } catch (_) {}
  }
}
