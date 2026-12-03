import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/nav.dart';
import '../core/session.dart';
import '../core/ui.dart';
import '../theme/pal.dart';
import 'pembeli/produk_detail_page.dart';
import 'pengaturan_server_screen.dart';
import 'register_screen.dart';

/// Satu-satunya halaman login. Tampilannya mengikuti halaman login web:
/// panel pink berisi logo + panel slate berisi formulir. Server mengirim `role`
/// (pembeli / karyawan / pemilik) dan aplikasi membuka tampilan yang sesuai.
class LoginScreen extends StatefulWidget {
  /// Dibuka dari tombol "Login untuk membeli": setelah masuk, kembali ke produk itu
  /// (setara `?redirect=` di web).
  final int? kembaliProdukId;
  const LoginScreen({super.key, this.kembaliProdukId});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const _pink = Color(0xFFFAC8E3);
  static const _slate = Color(0xFF8AA9B9);

  final TextEditingController _user = TextEditingController();
  final TextEditingController _pass = TextEditingController();
  bool _sembunyi = true;
  bool _busy = false;
  bool _ingat = true; // "Ingat saya"
  String _errLogin = '';
  String _errPass = '';

  @override
  void initState() {
    super.initState();
    Pal.skin = 'pembeli';
  }

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final u = _user.text.trim();
    // Pesan galat tampil di bawah kolomnya, seperti di web
    setState(() {
      _errLogin = u.isEmpty ? 'Username atau email wajib diisi.' : '';
      _errPass = _pass.text.isEmpty ? 'Password wajib diisi.' : '';
    });
    if (u.isEmpty || _pass.text.isEmpty) return;
    setState(() => _busy = true);
    try {
      final r = await Api.post('/login', body: {'login': u, 'password': _pass.text});
      final user = r['user'];
      final token = '${r['token'] ?? ''}';
      final role = user is Map ? '${user['role'] ?? ''}' : '';
      final nama = user is Map ? '${user['nama'] ?? ''}' : '';
      if (token.isEmpty || role.isEmpty) {
        toast('Respons login tidak valid.');
      } else {
        await Session.save(token: token, role: role, nama: nama, ingat: _ingat);
        toast('Login berhasil');
        if (mounted) {
          final kembali = widget.kembaliProdukId;
          final nav = Navigator.of(context);
          nav.pushAndRemoveUntil(ruteHome(role), (route) => false);
          if (kembali != null && role == 'pembeli') {
            nav.push(MaterialPageRoute<void>(
                builder: (_) => ProdukDetailPage(id: kembali)));
          }
        }
      }
    } catch (e) {
      final pesan = '$e';
      if (pesan.contains('aplikasi pemilik')) {
        await _dialogBackendLama();
      } else if (mounted) {
        // Seperti web: galat login muncul di bawah kolom Username
        setState(() => _errLogin = pesan);
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  /// Server masih memakai AuthController lama yang menolak selain pemilik.
  Future<void> _dialogBackendLama() async {
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('Server belum diperbarui', style: Fx.disp(18, color: Colors.black)),
        content: Text(
            'Server yang dipakai aplikasi ini masih versi lama: login hanya untuk pemilik.\n\n'
            'Salin isi folder backend/ dari paket ke proyek Laravel Anda (timpa file), lalu jalankan '
            'php artisan route:clear dan coba lagi. Pastikan juga alamat server di Pengaturan Server '
            'mengarah ke proyek yang sama.',
            style: Fx.body(13, color: Colors.black87, h: 1.45)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text('Tutup', style: Fx.body(13, color: Colors.black54)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(c);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PengaturanServerScreen()),
              );
            },
            child: Text('Tes server', style: Fx.body(13, w: FontWeight.w700, color: Colors.black)),
          ),
        ],
      ),
    );
  }

  InputDecoration _dekor({Widget? suffix}) {
    OutlineInputBorder b() => OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Colors.black, width: 1),
        );
    return InputDecoration(
      filled: true,
      fillColor: _pink,
      suffixIcon: suffix,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: b(),
      enabledBorder: b(),
      focusedBorder: b(),
    );
  }

  Widget _galat(String t) => t.isEmpty
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(t, style: Fx.body(12.5, color: const Color(0xFFDC3545))),
        );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Text(t, style: Fx.body(14, w: FontWeight.w500, color: Colors.black)),
      );

  @override
  Widget build(BuildContext context) {
    final tinggi = MediaQuery.of(context).size.height;
    return Scaffold(
      backgroundColor: _slate,
      body: Column(children: [
        // Panel kiri/atas di web: pink + logo
        Container(
          width: double.infinity,
          height: tinggi * 0.30 < 190 ? 190 : tinggi * 0.30,
          color: _pink,
          child: SafeArea(
            bottom: false,
            child: Stack(children: [
              Center(
                child: Image.asset('assets/logo.png',
                    width: 150,
                    errorBuilder: (c, e, s) => const Icon(Icons.storefront_rounded, size: 80)),
              ),
              Positioned(
                right: 6,
                top: 4,
                child: IconButton(
                  tooltip: 'Pengaturan server',
                  icon: const Icon(Icons.settings_rounded, color: Colors.black54),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const PengaturanServerScreen()),
                  ),
                ),
              ),
            ]),
          ),
        ),
        // Panel kanan/bawah di web: slate + form
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 20, 28, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Login',
                  style: Fx.body(36.8, w: FontWeight.w700, color: Colors.black)),
              _label('Username'),
              TextField(
                controller: _user,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                style: Fx.body(14, color: Colors.black),
                decoration: _dekor(),
              ),
              _galat(_errLogin),
              _label('Password'),
              TextField(
                controller: _pass,
                obscureText: _sembunyi,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _busy ? null : _login(),
                style: Fx.body(14, color: Colors.black),
                decoration: _dekor(
                  suffix: IconButton(
                    icon: Icon(
                        _sembunyi
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: Colors.black54),
                    onPressed: () => setState(() => _sembunyi = !_sembunyi),
                  ),
                ),
              ),
              _galat(_errPass),
              const SizedBox(height: 16),
              // Ingat saya (form-check Bootstrap)
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => _ingat = !_ingat),
                child: Row(children: [
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: _ingat ? const Color(0xFF0D6EFD) : Colors.white,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                          color: _ingat ? const Color(0xFF0D6EFD) : const Color(0x40000000)),
                    ),
                    alignment: Alignment.center,
                    child: _ingat
                        ? const Icon(Icons.check_rounded, size: 14, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Text('Ingat saya', style: Fx.body(14, color: Colors.black)),
                ]),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _busy ? null : _login,
                child: Container(
                  height: 50,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: _pink,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.black),
                    boxShadow: const [
                      BoxShadow(color: Color(0x66000000), blurRadius: 3, offset: Offset(0, 2)),
                    ],
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.black))
                      : Text('Login',
                          style: Fx.body(17, w: FontWeight.w600, color: Colors.black)),
                ),
              ),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('Belum punya akun? ',
                    style: Fx.body(13, color: Colors.black)),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen(dariLogin: true)),
                  ),
                  child: Text('Daftar',
                      style: Fx.body(13, w: FontWeight.w600, color: Colors.black)
                          .copyWith(decoration: TextDecoration.underline)),
                ),
              ]),
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    ruteHome('pembeli'),
                  ),
                  child: Text('Lihat katalog tanpa masuk',
                      style: Fx.body(13, w: FontWeight.w500, color: Colors.black87)),
                ),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
