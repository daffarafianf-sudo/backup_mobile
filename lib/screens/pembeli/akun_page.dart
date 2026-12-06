
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/akun_info.dart';
import '../../core/api.dart';
import '../../core/nav.dart';
import '../../core/session.dart';
import '../../core/ui.dart';
import 'pembeli_frame.dart';
import 'pembeli_ui.dart';
import 'pesanan_page.dart';
import '../../core/aset.dart';

/// "AKUN": Data Diri + Ganti Password, dan kartu ringkas dengan tautan pesanan & keluar.
class AkunPage extends StatefulWidget {
  const AkunPage({super.key});

  @override
  State<AkunPage> createState() => _AkunPageState();
}

class _AkunPageState extends State<AkunPage> {
  final _nama = TextEditingController();
  final _username = TextEditingController();
  final _noHp = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _konfirmasi = TextEditingController();

  Map<String, dynamic> _user = {};
  bool _loading = true;
  bool _sibuk = false;
  String _error = '';
  XFile? _foto;
  Map<String, String> _err = {}; // pesan galat per kolom

  @override
  void initState() {
    super.initState();
    _muat();
  }

  @override
  void dispose() {
    for (final c in [_nama, _username, _noHp, _email, _password, _konfirmasi]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _muat() async {
    try {
      final r = await Api.get('/profil');
      final u = mapOf(r['user']);
      if (!mounted) return;
      setState(() {
        _user = u;
        _nama.text = str(u['nama']);
        _username.text = str(u['username']);
        _noHp.text = str(u['no_hp']);
        _email.text = str(u['email']);
        _loading = false;
        _error = '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  Future<void> _pilihFoto() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 85, maxWidth: 1400);
    if (x == null || !mounted) return;
    setState(() {
      _foto = x;
      _err.remove('foto');
    });
  }

  /// Ambil pesan galat per kolom dari respons 422 Laravel.
  Map<String, String> _galat(ApiError e) {
    final hasil = <String, String>{};
    final errors = e.body['errors'];
    if (errors is Map) {
      errors.forEach((k, v) {
        if (v is List && v.isNotEmpty) hasil['$k'] = '${v.first}';
      });
    }
    if (hasil.isEmpty) hasil['umum'] = e.message;
    return hasil;
  }

  Future<void> _simpan() async {
    if (_sibuk) return;

    // Foto diperiksa lebih dulu agar tidak ada perubahan setengah jalan
    final f = _foto;
    if (f != null) {
      final nama = f.name.toLowerCase();
      final okEkstensi = nama.endsWith('.jpg') ||
          nama.endsWith('.jpeg') ||
          nama.endsWith('.png') ||
          nama.endsWith('.webp');
      int ukuran = 0;
      try {
        ukuran = await f.length();
      } catch (_) {}
      if (!okEkstensi) {
        setState(() => _err = {'foto': 'Format foto harus jpg, jpeg, png, atau webp.'});
        return;
      }
      if (ukuran > 2 * 1024 * 1024) {
        setState(() => _err = {'foto': 'Ukuran foto maksimal 2 MB.'});
        return;
      }
    }

    setState(() {
      _sibuk = true;
      _err = {};
    });
    try {
      final body = <String, dynamic>{
        'nama': _nama.text.trim(),
        'username': _username.text.trim(),
        'email': _email.text.trim(),
        'no_hp': _noHp.text.trim().isEmpty ? null : _noHp.text.trim(),
      };
      if (_password.text.isNotEmpty) {
        body['password'] = _password.text;
        body['password_confirmation'] = _konfirmasi.text;
      }
      final r = await Api.put('/profil', body: body);
      final u = mapOf(r['user']);
      if (u['nama'] != null) {
        Session.nama = str(u['nama']);
      }

      if (f != null) {
        await Api.upload('/profil/foto', fileField: 'foto', filePath: f.path);
      }
      await AkunInfo.segarkan();

      toast('Profil berhasil diperbarui.');
      // Pembeli kembali ke Beranda setelah menyimpan
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst || r.settings.name == 'beranda');
    } on ApiError catch (e) {
      if (!mounted) return;
      final g = _galat(e);
      setState(() => _err = g);
      if (g.containsKey('umum')) toast(g['umum']!);
    } catch (e) {
      toast('$e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PembeliFrame(
      profilAktif: true,
      child: WPage(onRefresh: _muat, children: [
        const WTitle('AKUN'),
        _isi(),
      ]),
    );
  }

  Widget _isi() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator(color: W.pink600)),
      );
    }
    if (_user.isEmpty) {
      return WEmpty(
          emoji: '⚠️',
          judul: 'Gagal memuat akun',
          teks: _error,
          tombol: 'Coba lagi',
          onTap: () {
            setState(() => _loading = true);
            _muat();
          });
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // ── Data Diri ──
      WKotak(
        title: 'Data Diri',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _fotoInput(),
          WInput(label: 'Nama Lengkap', controller: _nama, error: _err['nama']),
          WInput(label: 'Username', controller: _username, error: _err['username']),
          WInput(
              label: 'No. HP',
              controller: _noHp,
              keyboard: TextInputType.phone,
              error: _err['no_hp']),
          WInput(
              label: 'Email',
              controller: _email,
              keyboard: TextInputType.emailAddress,
              error: _err['email']),

          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 12),
            child: Text('GANTI PASSWORD', style: W.t(13, w: FontWeight.w700, ls: 1.2)),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('Kosongkan jika tidak ingin mengubah password.',
                style: W.t(11.5, color: W.muted)),
          ),
          WInput(
              label: 'Password Baru',
              controller: _password,
              obscure: true,
              error: _err['password']),
          WInput(
              label: 'Konfirmasi Password Baru',
              controller: _konfirmasi,
              obscure: true),
          WBtn('Simpan Perubahan', block: true, onTap: _sibuk ? null : _simpan),
        ]),
      ),
      const SizedBox(height: 16),

      // ── kartu ringkas (.summary) ──
      WKotak(
        child: Column(children: [
          Container(
            width: 72,
            height: 72,
            margin: const EdgeInsets.only(bottom: 10),
            decoration: const BoxDecoration(shape: BoxShape.circle),
            clipBehavior: Clip.antiAlias,
            child: ValueListenableBuilder<String>(
              valueListenable: AkunInfo.foto,
              builder: (c, url, _) {
                final logo = Image.asset('assets/logo.png', fit: BoxFit.cover);
                return url.isEmpty
                    ? logo
                    : Image.network(Aset.url(url), webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                        fit: BoxFit.cover, errorBuilder: (c, e, s) => logo);
              },
            ),
          ),
          Text(str(_user['nama']), style: W.t(14, w: FontWeight.w700)),
          Text('@${str(_user['username'])}', style: W.t(11.5, color: W.muted)),
          const SizedBox(height: 14),
          WBtn('Pesanan Saya',
              kind: WBtnKind.ghost,
              block: true,
              onTap: () => pergi(context, const PesananListPage())),
          const SizedBox(height: 8),
          WBtn('Riwayat Pesanan',
              kind: WBtnKind.ghost,
              block: true,
              onTap: () => pergi(context, const PesananListPage(riwayat: true))),
          const SizedBox(height: 8),
          WBtn('Keluar', block: true, onTap: () {
            AkunInfo.kosongkan();
            logout();
          }),
        ]),
      ),
    ]);
  }

  /// `<input type=file>` Foto Profil + petunjuk + galat.
  Widget _fotoInput() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Foto Profil', style: W.t(12, w: FontWeight.w600)),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: GestureDetector(
            onTap: _pilihFoto,
            child: Row(children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFEFEF),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFBDBDBD)),
                ),
                child: Text('Pilih File', style: W.t(12)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                    _foto == null
                        ? 'Tidak ada file dipilih'
                        : _foto!.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: W.t(12)),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 4),
        Text('JPG, PNG, atau WEBP. Maksimal 2 MB.',
            style: W.t(11.5, color: W.muted)),
        if (_err['foto'] != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(_err['foto']!, style: W.t(11.5, color: W.danger)),
          ),
      ]),
    );
  }
}
