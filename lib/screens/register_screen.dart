import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/nav.dart';
import '../core/ui.dart';
import '../theme/pal.dart';
import 'login_screen.dart';
import 'pembeli/pembeli_ui.dart';

/// Halaman "Buat Akun Baru" — mengikuti `auth/register.blade.php`.
/// Peran dipaksa 'pembeli' oleh server. Seperti di web, setelah daftar pengguna
/// diarahkan ke halaman login (tidak langsung masuk).
class RegisterScreen extends StatefulWidget {
  /// true = dibuka dari halaman login, jadi "Masuk" cukup kembali ke sana.
  final bool dariLogin;
  const RegisterScreen({super.key, this.dariLogin = false});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nama = TextEditingController();
  final _username = TextEditingController();
  final _hp = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();

  bool _busy = false;
  bool _lihat1 = false;
  bool _lihat2 = false;
  Map<String, String> _err = {};

  @override
  void initState() {
    super.initState();
    Pal.skin = 'pembeli';
  }

  @override
  void dispose() {
    for (final c in [_nama, _username, _hp, _email, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _daftar() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _err = {};
    });
    try {
      await Api.post('/register', body: {
        'nama': _nama.text.trim(),
        'username': _username.text.trim(),
        'email': _email.text.trim(),
        'no_hp': _hp.text.trim().isEmpty ? null : _hp.text.trim(),
        'password': _pass.text,
        'password_confirmation': _pass2.text,
      });
      toast('Registrasi berhasil. Silakan login.');
      if (!mounted) return;
      _keLogin();
    } on ApiError catch (e) {
      final g = <String, String>{};
      final errors = e.body['errors'];
      if (errors is Map) {
        errors.forEach((k, v) {
          if (v is List && v.isNotEmpty) g['$k'] = '${v.first}';
        });
      }
      if (g.isEmpty) {
        toast(e.message);
      } else if (mounted) {
        setState(() => _err = g);
      }
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  void _keLogin() {
    if (widget.dariLogin && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()));
    }
  }

  void _keBeranda() {
    Navigator.of(context).pushAndRemoveUntil(ruteHome('pembeli'), (r) => false);
  }

  /// `.reg__field`: label, kolom isian (tinggi 46, radius 14) dan pesan galat.
  Widget _kolom(String label, TextEditingController c, String hint,
      {String? galat,
      TextInputType? tipe,
      bool sandi = false,
      bool? lihat,
      VoidCallback? onLihat}) {
    return _Isian(
      label: label,
      controller: c,
      hint: hint,
      galat: galat,
      tipe: tipe,
      sandi: sandi && !(lihat ?? false),
      tombol: sandi ? ((lihat ?? false) ? 'Sembunyi' : 'Lihat') : null,
      onTombol: onLihat,
    );
  }

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.of(context).size.width;
    final dua = lebar > 520; // grid 2 kolom di layar lebar

    final nama = _kolom('Nama Lengkap', _nama, 'Nama lengkap kamu', galat: _err['nama']);
    final user = _kolom('Username', _username, 'huruf/angka, tanpa spasi',
        galat: _err['username']);
    final hp = _kolom('No. HP', _hp, '08xxxxxxxxxx', galat: _err['no_hp'], tipe: TextInputType.phone);
    final email = _kolom('Email', _email, 'nama@email.com',
        galat: _err['email'], tipe: TextInputType.emailAddress);

    return Scaffold(
      backgroundColor: W.body,
      body: Stack(children: [
        const Positioned.fill(child: WLatar()),
        SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  // ── kepala ──
                  GestureDetector(
                    onTap: _keBeranda,
                    child: Container(
                      width: 84,
                      height: 84,
                      padding: const EdgeInsets.all(6),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(color: W.pink, spreadRadius: 4),
                          BoxShadow(
                              color: Color(0x24C93E83), blurRadius: 24, offset: Offset(0, 8)),
                        ],
                      ),
                      child: ClipOval(
                          child: Image.asset('assets/logo.png', fit: BoxFit.contain)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Buat Akun Baru', style: W.t(24, w: FontWeight.w700, ls: 0.5)),
                  const SizedBox(height: 2),
                  Text('Daftar untuk mulai belanja hijab favoritmu',
                      style: W.t(13, color: W.muted)),
                  const SizedBox(height: 18),

                  // ── kartu ──
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: W.pink, width: 1.5),
                      boxShadow: W.shadow,
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      nama,
                      const SizedBox(height: 14),
                      if (dua)
                        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Expanded(child: user),
                          const SizedBox(width: 14),
                          Expanded(child: hp),
                        ])
                      else ...[
                        user,
                        const SizedBox(height: 14),
                        hp,
                      ],
                      const SizedBox(height: 14),
                      email,
                      const SizedBox(height: 14),
                      _kolom('Password', _pass, 'Minimal 8 karakter',
                          galat: _err['password'],
                          sandi: true,
                          lihat: _lihat1,
                          onLihat: () => setState(() => _lihat1 = !_lihat1)),
                      const SizedBox(height: 14),
                      _kolom('Konfirmasi Password', _pass2, 'Ulangi password',
                          sandi: true,
                          lihat: _lihat2,
                          onLihat: () => setState(() => _lihat2 = !_lihat2)),
                      const SizedBox(height: 20),
                      WBtn('Daftar', block: true, onTap: _busy ? null : _daftar),
                      const SizedBox(height: 16),
                      Center(
                        child: Text.rich(TextSpan(
                          style: W.t(13, color: W.muted),
                          children: [
                            const TextSpan(text: 'Sudah punya akun? '),
                            WidgetSpan(
                              alignment: PlaceholderAlignment.baseline,
                              baseline: TextBaseline.alphabetic,
                              child: GestureDetector(
                                onTap: _keLogin,
                                child: Text('Masuk',
                                    style: W.t(13, w: FontWeight.w600, color: W.pink600)),
                              ),
                            ),
                          ],
                        )),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Kolom isian halaman daftar: tinggi 46, radius 14, cincin fokus pink, tombol Lihat/Sembunyi.
class _Isian extends StatefulWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final String? galat;
  final TextInputType? tipe;
  final bool sandi;
  final String? tombol;
  final VoidCallback? onTombol;

  const _Isian(
      {required this.label,
      required this.controller,
      required this.hint,
      this.galat,
      this.tipe,
      this.sandi = false,
      this.tombol,
      this.onTombol});

  @override
  State<_Isian> createState() => _IsianState();
}

class _IsianState extends State<_Isian> {
  final FocusNode _fn = FocusNode();

  @override
  void initState() {
    super.initState();
    _fn.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _fn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fokus = _fn.hasFocus;
    final ada = widget.galat != null && widget.galat!.isNotEmpty;
    final warnaTepi = ada ? W.danger : (fokus ? W.pink500 : W.line);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(widget.label, style: W.t(12, w: FontWeight.w600)),
      ),
      Container(
        height: 46,
        decoration: BoxDecoration(
          color: fokus ? Colors.white : W.pink50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: warnaTepi, width: 1.5),
          boxShadow: fokus && !ada
              ? const [BoxShadow(color: Color(0x26E5649F), spreadRadius: 4)]
              : null,
        ),
        padding: const EdgeInsets.only(left: 14, right: 6),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: _fn,
              obscureText: widget.sandi,
              keyboardType: widget.tipe,
              cursorColor: W.pink600,
              style: W.t(13.5),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: widget.hint,
                hintStyle: W.t(13.5, color: const Color(0xFFB59BA9)),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (widget.tombol != null)
            GestureDetector(
              onTap: widget.onTombol,
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                child: Text(widget.tombol!,
                    style: W.t(11.5, w: FontWeight.w600, color: W.pink600)),
              ),
            ),
        ]),
      ),
      if (ada)
        Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(widget.galat!, style: W.t(11.5, color: W.danger)),
        ),
    ]);
  }
}
