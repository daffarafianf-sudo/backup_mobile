import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/ui.dart';
import '../services/api_service.dart';
import '../theme/pal.dart';
import '../widgets/common.dart';

/// Atur alamat server Laravel langsung dari aplikasi (tanpa build ulang) dan
/// uji apakah server bisa dijangkau.
class PengaturanServerScreen extends StatefulWidget {
  const PengaturanServerScreen({super.key});

  @override
  State<PengaturanServerScreen> createState() => _PengaturanServerScreenState();
}

class _PengaturanServerScreenState extends State<PengaturanServerScreen> {
  late final TextEditingController _url =
      TextEditingController(text: ApiService.baseUrl);
  String _hasil = '';
  bool _uji = false;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _tes() async {
    setState(() {
      _uji = true;
      _hasil = '';
    });
    final r = await Api.tesServer(_url.text);
    if (mounted) {
      setState(() {
        _hasil = r;
        _uji = false;
      });
    }
  }

  Future<void> _simpan() async {
    await ApiService.aturServer(_url.text);
    toast('Alamat server disimpan: ${ApiService.baseUrl}');
    if (mounted) setState(() => _url.text = ApiService.baseUrl);
  }

  Future<void> _reset() async {
    await ApiService.aturServer('');
    toast('Kembali ke alamat bawaan.');
    if (mounted) setState(() => _url.text = ApiService.baseUrl);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final berhasil = _hasil.startsWith('BERHASIL');
    return Scaf(
      title: 'Pengaturan Server',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text('Alamat API Laravel yang dipakai aplikasi ini.',
              style: Fx.body(12.5, color: p.muted)),
          Input(
              label: 'Alamat server',
              controller: _url,
              hint: 'http://10.0.2.2:8000/api',
              keyboard: TextInputType.url),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ChipSel('Emulator Android', selected: false,
                onTap: () => setState(() => _url.text = 'http://10.0.2.2:8000/api')),
            ChipSel('Komputer / iOS Simulator', selected: false,
                onTap: () => setState(() => _url.text = 'http://127.0.0.1:8000/api')),
          ]),
          const SizedBox(height: 18),
          PinkButton(label: 'TES KONEKSI', onTap: _tes, busy: _uji),
          if (_hasil.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: berhasil ? p.okb : p.badb,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(_hasil,
                  style: Fx.body(12.5,
                      w: FontWeight.w600, color: berhasil ? p.ok : p.bad, h: 1.4)),
            ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _reset,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  side: BorderSide(color: p.line),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                child: Text('Reset', style: Fx.body(13, w: FontWeight.w600, color: p.ink2)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: _simpan,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  side: BorderSide(color: p.acc),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                ),
                child: Text('Simpan', style: Fx.body(13, w: FontWeight.w600, color: p.accd)),
              ),
            ),
          ]),
          const SizedBox(height: 24),
          Text('Panduan alamat', style: Fx.disp(16, color: p.ink)),
          const SizedBox(height: 8),
          Text(
              '• Emulator Android: http://10.0.2.2:8000/api\n'
              '• HP fisik (satu Wi-Fi dengan komputer): http://IP-KOMPUTER:8000/api\n'
              '  Jalankan server dengan: php artisan serve --host=0.0.0.0 --port=8000\n'
              '• Laragon (Apache/Nginx): alamat virtual host hanya dikenal komputer. '
              'Dari HP pakai IP komputer, mis. http://192.168.1.5/Hayki_2.0/public/api, '
              'dan izinkan port 80 di Windows Firewall.\n'
              '• Akhiran /api ditambahkan otomatis bila belum ada.',
              style: Fx.body(12, color: p.ink2, h: 1.55)),
        ],
      ),
    );
  }
}
