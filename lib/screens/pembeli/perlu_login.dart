import 'package:flutter/material.dart';

import '../../core/session.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';
import '../login_screen.dart';
import '../register_screen.dart';

/// Pengunjung (tanpa token) boleh melihat katalog; fitur belanja butuh akun.
/// Mengembalikan true bila sudah masuk. Bila belum, membuka halaman login.
Future<bool> pastikanLogin(BuildContext context) async {
  if (Session.masuk) return true;
  toast('Masuk dulu untuk berbelanja.');
  await Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => const LoginScreen()),
  );
  return false;
}

class PerluLogin extends StatelessWidget {
  final String pesan;
  const PerluLogin({super.key, required this.pesan});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.lock_outline_rounded, size: 52, color: p.muted.withOpacity(0.6)),
          const SizedBox(height: 12),
          Text(pesan,
              textAlign: TextAlign.center,
              style: Fx.body(13.5, color: p.muted, h: 1.4)),
          const SizedBox(height: 18),
          PinkButton(
            label: 'MASUK',
            small: true,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterScreen()),
            ),
            child: Text('Buat akun baru',
                style: Fx.body(13, w: FontWeight.w800, color: p.accd)),
          ),
        ]),
      ),
    );
  }
}
