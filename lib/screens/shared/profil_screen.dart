import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api.dart';
import '../../core/nav.dart';
import '../../core/session.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';

/// Profil & ganti password. Dipakai semua peran (/api/profil).
class ProfilScreen extends StatelessWidget {
  const ProfilScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaf(
      title: 'Profil Saya',
      body: Loader(
        load: () => Api.get('/profil'),
        builder: (c, data, reload) => _ProfilForm(user: mapOf(data['user'])),
      ),
    );
  }
}

class _ProfilForm extends StatefulWidget {
  final Map<String, dynamic> user;
  const _ProfilForm({required this.user});

  @override
  State<_ProfilForm> createState() => _ProfilFormState();
}

class _ProfilFormState extends State<_ProfilForm> {
  late final TextEditingController _nama;
  late final TextEditingController _username;
  late final TextEditingController _email;
  late final TextEditingController _hp;
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _busy = false;
  String _fotoUrl = '';

  @override
  void initState() {
    super.initState();
    _fotoUrl = str(widget.user['foto_url']);
    _nama = TextEditingController(text: str(widget.user['nama']));
    _username = TextEditingController(text: str(widget.user['username']));
    _email = TextEditingController(text: str(widget.user['email']));
    _hp = TextEditingController(text: str(widget.user['no_hp']));
  }

  @override
  void dispose() {
    _nama.dispose();
    _username.dispose();
    _email.dispose();
    _hp.dispose();
    _pass.dispose();
    _pass2.dispose();
    super.dispose();
  }

  Future<void> _gantiFoto() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1000);
    if (x == null || !mounted) return;
    setState(() => _busy = true);
    try {
      final r = await Api.upload('/profil/foto',
          fileField: 'foto', filePath: x.path);
      toast(str(r['message'], 'Foto profil diperbarui.'));
      setState(() => _fotoUrl = str(mapOf(r['user'])['foto_url']));
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _simpan() async {
    setState(() => _busy = true);
    try {
      final body = <String, dynamic>{
        'nama': _nama.text.trim(),
        'username': _username.text.trim(),
        'email': _email.text.trim(),
        'no_hp': _hp.text.trim().isEmpty ? null : _hp.text.trim(),
      };
      if (_pass.text.isNotEmpty) {
        body['password'] = _pass.text;
        body['password_confirmation'] = _pass2.text;
      }
      final r = await Api.put('/profil', body: body);
      toast(str(r['message'], 'Profil diperbarui.'));
      Session.nama = str(mapOf(r['user'])['nama'], Session.nama);
      _pass.clear();
      _pass2.clear();
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final role = str(widget.user['role']);
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 32),
      children: [
        Row(children: [
          GestureDetector(
            onTap: _busy ? null : _gantiFoto,
            child: Stack(clipBehavior: Clip.none, children: [
              NetImg(_fotoUrl, width: 64, height: 64, radius: 32),
              Positioned(
                right: -2,
                bottom: -2,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: p.acc,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.bg, width: 2),
                  ),
                  child: const Icon(Icons.camera_alt_rounded,
                      size: 12, color: Colors.white),
                ),
              ),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(str(widget.user['nama']),
                  style: Fx.disp(20, color: p.ink),
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 4),
              Pill(role.isEmpty ? '-' : role[0].toUpperCase() + role.substring(1),
                  kind: PillKind.acc),
            ]),
          ),
        ]),
        Input(label: 'Nama lengkap', controller: _nama),
        Input(label: 'Username', controller: _username),
        Input(
            label: 'Email',
            controller: _email,
            keyboard: TextInputType.emailAddress),
        Input(label: 'No. HP', controller: _hp, keyboard: TextInputType.phone),
        const SizedBox(height: 22),
        Text('Ganti password (kosongkan bila tidak diganti)',
            style: Fx.body(12.5, w: FontWeight.w700, color: p.ink2)),
        Input(label: 'Password baru', controller: _pass, obscure: true, hint: 'minimal 8 karakter'),
        Input(label: 'Ulangi password baru', controller: _pass2, obscure: true),
        const SizedBox(height: 26),
        PinkButton(label: 'SIMPAN PERUBAHAN', onTap: _simpan, busy: _busy),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () async {
            if (await confirmDialog(context, 'Keluar', 'Keluar dari akun ini?',
                yes: 'Keluar', danger: true)) {
              await logout();
            }
          },
          icon: Icon(Icons.logout_rounded, color: p.bad, size: 18),
          label: Text('Keluar', style: Fx.body(14, w: FontWeight.w800, color: p.bad)),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(50),
            side: BorderSide(color: p.line),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          ),
        ),
      ],
    );
  }
}
