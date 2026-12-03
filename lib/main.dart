import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/api.dart';
import 'core/nav.dart';
import 'core/session.dart';
import 'screens/login_screen.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.muatServer();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  pasangPenangkap401();
  runApp(const HaykiApp());
}

/// Satu aplikasi Hayki untuk pembeli, karyawan, dan pemilik.
class HaykiApp extends StatelessWidget {
  const HaykiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Hayki',
      theme: AppTheme.dark,
      home: const _AuthGate(),
    );
  }
}

/// Layar pembuka: bila token tersimpan masih berlaku, langsung masuk ke
/// tampilan sesuai peran (pembeli / karyawan / pemilik) tanpa login ulang.
/// Login hanya diminta bila belum pernah login, sudah logout, atau token
/// dicabut di server.
class _AuthGate extends StatefulWidget {
  const _AuthGate();

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  late final Future<bool> _sudahLogin;

  @override
  void initState() {
    super.initState();
    _sudahLogin = _cek();
  }

  Future<bool> _cek() async {
    await Session.load();
    const peran = ['pembeli', 'karyawan', 'pemilik'];
    if (Session.token.isEmpty || !peran.contains(Session.role)) return false;

    // Selama cek awal, 401 ditangani di sini (bukan oleh penangkap global).
    final penangkap = Api.onUnauthorized;
    Api.onUnauthorized = null;
    try {
      await Api.get('/me').timeout(const Duration(seconds: 6));
    } on ApiError catch (e) {
      // 401/403: token dicabut. Kesalahan lain (mis. tanpa koneksi): tetap masuk.
      if (e.status == 401 || e.status == 403) {
        await Session.clear();
        return false;
      }
    } catch (_) {
    } finally {
      Api.onUnauthorized = penangkap;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _sudahLogin,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snap.data == true ? homeForRole(Session.role) : const LoginScreen();
      },
    );
  }
}
