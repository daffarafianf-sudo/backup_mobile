import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';

/// Membuka halaman bayar Midtrans (Snap) di dalam aplikasi untuk satu pesanan.
/// Mengembalikan true bila pembayaran sudah dicek ulang ke server.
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
  bool _sinkron = false;

  @override
  void initState() {
    super.initState();
    _siapkan();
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
      final html = _html(snapUrl, str(cfg['client_key']), token);
      final origin = Uri.parse(snapUrl).origin;

      final c = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setNavigationDelegate(NavigationDelegate(onNavigationRequest: _izinkan))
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

  /// Alamat web tetap di dalam layar ini. Alamat aplikasi lain (gojek://, shopeeid://,
  /// dana://, intent://, ...) dibuka di aplikasi e-wallet-nya; WebView tidak bisa membukanya sendiri.
  Future<NavigationDecision> _izinkan(NavigationRequest req) async {
    final uri = Uri.tryParse(req.url);
    final skema = uri?.scheme ?? '';
    const dalam = ['', 'http', 'https', 'about', 'data', 'blob', 'javascript'];
    if (uri == null || dalam.contains(skema)) return NavigationDecision.navigate;
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (mounted) toast('Aplikasi pembayaran tidak ditemukan di perangkat ini.');
    }
    return NavigationDecision.prevent;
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

  /// Setelah popup selesai/ditutup: cocokkan status pembayaran dengan Midtrans.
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
    if (_sinkron) return;
    _sinkron = true;
    try {
      await Api.post('/pesanan/${widget.pesananId}/midtrans/sinkron');
    } catch (_) {}
    if (!mounted) return;
    if (hasil == 'sukses') toast('Pembayaran berhasil.');
    if (hasil == 'pending') toast('Menunggu pembayaran Anda diselesaikan.');
    if (hasil == 'gagal') toast('Pembayaran gagal. Silakan coba lagi.');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final web = _web;
    // Tombol Back sama dengan "Selesai": status dicocokkan dulu ke Midtrans lewat server,
    // jadi pembayaran yang baru dilakukan langsung terbaca di halaman pesanan.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _selesai('tutup');
      },
      child: Scaf(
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
            : (web == null
                ? const Center(child: CircularProgressIndicator())
                : WebViewWidget(controller: web)),
      ),
    );
  }
}
