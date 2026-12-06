import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';

/// Membuka halaman bayar Midtrans (Snap) di dalam aplikasi untuk satu pesanan.
/// Token dibuat oleh server web (kunci Midtrans tidak pernah ada di aplikasi).
/// Mengembalikan true bila layar ditutup setelah status dicek ulang ke server.
Future<bool> bayarMidtrans(BuildContext context, int pesananId) async {
  final r = await Navigator.push<bool>(
    context,
    MaterialPageRoute(builder: (_) => MidtransScreen(pesananId: pesananId)),
  );
  return r == true;
}

class MidtransScreen extends StatefulWidget {
  final int pesananId;
  const MidtransScreen({super.key, required this.pesananId});

  @override
  State<MidtransScreen> createState() => _MidtransScreenState();
}

class _MidtransScreenState extends State<MidtransScreen> {
  WebViewController? _web;
  String _error = '';
  bool _menyinkron = false;
  bool _pending = false;
  bool _tertutup = false;

  // Mode browser (Web / Windows / macOS / Linux)
  String? _urlBayar;
  Timer? _pantauan;

  /// WebView hanya ada di Android & iOS. Di Chrome/Web dan desktop, memakainya
  /// menghasilkan "A platform implementation for webview_flutter has not been set".
  static bool get _bisaWebView =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _siapkan();
  }

  @override
  void dispose() {
    _pantauan?.cancel();
    super.dispose();
  }

  Future<void> _siapkan() async {
    try {
      final cfg = await Api.get('/midtrans/config');
      if (cfg['siap'] != true) {
        throw ApiError('Pembayaran online belum diaktifkan di server.');
      }
      final t = await Api.post('/pesanan/${widget.pesananId}/midtrans/token');
      final token = str(t['token']);
      if (token.isEmpty) throw ApiError('Token pembayaran tidak diterima.');

      final snapUrl = str(cfg['snap_url']);

      if (!_bisaWebView) {
        // Halaman bayar resmi Midtrans (sandbox/produksi mengikuti snap_url dari server)
        if (!mounted) return;
        setState(() => _urlBayar = '${Uri.parse(snapUrl).origin}/snap/v4/redirection/$token');
        _pantauan?.cancel();
        _pantauan = Timer.periodic(const Duration(seconds: 6), (_) => _periksa());
        return;
      }

      final html = _html(snapUrl, str(cfg['client_key']), token);
      final origin = Uri.parse(snapUrl).origin;

      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(
          onNavigationRequest: _tangani,
          onWebResourceError: (WebResourceError e) {
            // Hanya kegagalan halaman utama yang fatal; iframe Snap mengurus dirinya sendiri.
            if (e.isForMainFrame == true) _selesai('muatgagal');
          },
        ))
        ..addJavaScriptChannel('Hayki',
            onMessageReceived: (JavaScriptMessage m) => _selesai(m.message))
        ..loadHtmlString(html, baseUrl: origin);

      if (!mounted) return;
      setState(() => _web = c);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    }
  }

  String _html(String snapUrl, String clientKey, String token) {
    final t = jsonEncode(token);
    return '''<!doctype html><html><head>
<meta name="viewport" content="width=device-width, initial-scale=1">
<script src="$snapUrl" data-client-key="$clientKey" onerror="Hayki.postMessage('muatgagal')"></script>
</head><body style="font-family:sans-serif;text-align:center;padding:32px;color:#7A6670">
Memuat halaman pembayaran…
<script>
function kirim(s){ Hayki.postMessage(s); }
window.addEventListener('load', function () {
  if (typeof snap === 'undefined') { kirim('muatgagal'); return; }
  snap.pay($t, {
    onSuccess: function(){ kirim('sukses'); },
    onPending: function(){ kirim('pending'); },
    onError:   function(){ kirim('gagal'); },
    onClose:   function(){ kirim('tutup'); }
  });
});
</script></body></html>''';
  }

  // ───────────── Mode browser (Web / desktop) ─────────────

  /// Harus dipanggil dari ketukan tombol (bukan otomatis) agar tidak diblokir popup blocker.
  Future<void> _bukaDiBrowser() async {
    final u = _urlBayar;
    if (u == null) return;
    try {
      final ok = await launchUrl(Uri.parse(u),
          mode: LaunchMode.externalApplication, webOnlyWindowName: '_blank');
      if (!ok) toast('Tidak dapat membuka halaman pembayaran.');
    } catch (_) {
      toast('Tidak dapat membuka halaman pembayaran.');
    }
  }

  /// Cek berkala ke server (yang bertanya ke Midtrans); keluar sendiri bila status berubah.
  Future<void> _periksa() async {
    if (_menyinkron || _tertutup) return;
    _menyinkron = true;
    try {
      final r = await Api.post('/pesanan/${widget.pesananId}/midtrans/sinkron');
      final st = str(r['status']);
      if (st.isNotEmpty && st != 'menunggu_pembayaran' && mounted && !_tertutup) {
        _tertutup = true;
        _pantauan?.cancel();
        toast(st == 'dibatalkan'
            ? 'Pembayaran tidak berhasil atau kedaluwarsa.'
            : 'Pembayaran diterima.');
        Navigator.pop(context, true);
      }
    } catch (_) {
      // dicoba lagi pada putaran berikutnya
    } finally {
      _menyinkron = false;
    }
  }

  Widget _panelBrowser(Pal p) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.payments_rounded, size: 56, color: p.accd),
              const SizedBox(height: 14),
              Text('Selesaikan pembayaran di Midtrans',
                  textAlign: TextAlign.center,
                  style: Fx.body(16, w: FontWeight.w800, color: p.accd)),
              const SizedBox(height: 8),
              Text(
                'Halaman pembayaran akan terbuka di tab/browser baru. '
                'Setelah membayar, kembali ke sini — status pesanan diperbarui otomatis.',
                textAlign: TextAlign.center,
                style: Fx.body(13, color: p.accd.withValues(alpha: 0.8)),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _bukaDiBrowser,
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('Buka halaman pembayaran'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.accd,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => _selesai('tutup'),
                  child: const Text('Saya sudah membayar / Cek status'),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 8),
                  Text('Menunggu pembayaran…',
                      style: Fx.body(12, color: p.accd.withValues(alpha: 0.7))),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────── Aplikasi e-wallet (GoPay, ShopeePay, dll.) ─────────────

  /// Link seperti gojek://... atau intent://... tidak bisa dibuka WebView;
  /// serahkan ke aplikasi terkait di perangkat.
  NavigationDecision _tangani(NavigationRequest req) {
    final uri = Uri.tryParse(req.url);
    if (uri == null) return NavigationDecision.navigate;
    const aman = {'http', 'https', 'about', 'data', 'blob', 'javascript', 'file'};
    if (uri.scheme.isEmpty || aman.contains(uri.scheme)) {
      return NavigationDecision.navigate;
    }
    _bukaAplikasiLuar(req.url);
    return NavigationDecision.prevent;
  }

  Future<void> _bukaAplikasiLuar(String url) async {
    var target = url;
    if (url.startsWith('intent://')) {
      // intent://host/path#Intent;scheme=gojek;package=...;end  →  gojek://host/path
      final skema = RegExp(r'scheme=([^;]+);').firstMatch(url)?.group(1);
      final tubuh = url.substring('intent://'.length).split('#Intent').first;
      if (skema != null) target = '$skema://$tubuh';
    }
    try {
      final ok = await launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
      if (!ok) toast('Aplikasi pembayaran tidak ditemukan di perangkat ini.');
    } catch (_) {
      toast('Aplikasi pembayaran tidak ditemukan di perangkat ini.');
    }
  }

  // ───────────── Hasil pembayaran ─────────────

  Future<void> _sinkronkan() async {
    if (_menyinkron) return;
    _menyinkron = true;
    try {
      await Api.post('/pesanan/${widget.pesananId}/midtrans/sinkron');
    } catch (_) {
      // Webhook Midtrans atau cek status berikutnya akan menyusul.
    } finally {
      _menyinkron = false;
    }
  }

  /// Dipanggil dari snap.js (sukses / pending / gagal / tutup) dan tombol "Selesai".
  Future<void> _selesai(String hasil) async {
    if (hasil == 'muatgagal') {
      // snap.js tidak terunduh: perangkat tanpa internet / alamat Snap salah
      if (mounted) {
        setState(() {
          _web = null;
          _error =
              'Halaman pembayaran Midtrans tidak dapat dimuat. Periksa koneksi internet perangkat lalu coba lagi.';
        });
      }
      return;
    }

    // Pending (mis. nomor VA sudah terbit): simpan statusnya tetapi biarkan
    // layar terbuka agar pembeli sempat membaca/menyalin petunjuk bayar.
    if (hasil == 'pending') {
      await _sinkronkan();
      if (!mounted) return;
      setState(() => _pending = true);
      return;
    }

    // Gagal: biarkan terbuka, Snap menawarkan coba lagi / ganti metode.
    if (hasil == 'gagal') {
      await _sinkronkan();
      toast('Pembayaran gagal. Silakan coba lagi.');
      return;
    }

    // sukses / tutup / tombol Selesai: cocokkan dengan Midtrans lalu keluar.
    if (_tertutup) return;
    _tertutup = true;
    await _sinkronkan();
    if (!mounted) return;
    if (hasil == 'sukses') {
      toast('Pembayaran berhasil.');
    } else if (_pending) {
      toast('Menunggu pembayaran Anda diselesaikan.');
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final web = _web;
    return Scaf(
      title: 'Pembayaran',
      actions: [
        TextButton(
          onPressed: () => _selesai('tutup'),
          child: Text('Selesai', style: Fx.body(13, w: FontWeight.w800, color: p.accd)),
        ),
      ],
      body: _error.isNotEmpty
          ? ErrorBox(_error, onRetry: () {
              setState(() => _error = '');
              _siapkan();
            })
          : (_urlBayar != null
              ? _panelBrowser(p)
              : web == null
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  children: [
                    if (_pending)
                      Container(
                        width: double.infinity,
                        color: p.accd.withValues(alpha: 0.10),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Text(
                          'Pesanan tercatat. Selesaikan pembayaran sesuai petunjuk, lalu tekan Selesai.',
                          style: Fx.body(12, w: FontWeight.w600, color: p.accd),
                        ),
                      ),
                    Expanded(child: WebViewWidget(controller: web)),
                  ],
                )),
    );
  }
}
