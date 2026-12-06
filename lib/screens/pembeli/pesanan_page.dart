import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api.dart';
import '../../core/pantau_pesanan.dart';
import '../../core/ui.dart';
import '../shared/midtrans_screen.dart';
import 'pembeli_frame.dart';
import 'pembeli_ui.dart';
import '../../core/aset.dart';

// ═════════════════════════ Daftar pesanan ═════════════════════════

/// "PESANAN" dengan pil Berjalan / Riwayat (`pembeli/pesanan/index` & `riwayat`).
class PesananListPage extends StatefulWidget {
  final bool riwayat;
  const PesananListPage({super.key, this.riwayat = false});

  @override
  State<PesananListPage> createState() => _PesananListPageState();
}

class _PesananListPageState extends State<PesananListPage> {
  late bool _riwayat = widget.riwayat;
  final ScrollController _sc = ScrollController();
  int _page = 1;
  bool _loading = true;
  String _error = '';
  Map<String, dynamic>? _data; // paginator

  @override
  void initState() {
    super.initState();
    PantauPesanan.belumDilihat.value = 0;
    _muat();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  Future<void> _muat() async {
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final r = await Api.get(
          _riwayat ? '/pembeli/pesanan/riwayat' : '/pembeli/pesanan',
          query: {'page': _page > 1 ? _page : null},
          cache: true);
      if (!mounted) return;
      setState(() {
        _data = mapOf(r['pesanan']);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  void _ganti(bool riwayat) {
    if (riwayat == _riwayat) return;
    _riwayat = riwayat;
    _page = 1;
    _data = null;
    _muat();
  }

  void _keHalaman(int p) {
    _page = p;
    _muat();
    if (_sc.hasClients) _sc.jumpTo(0);
  }

  Future<void> _buka(int id) async {
    await pergi(context, PesananDetailPage(id: id, dariDaftar: true));
    if (mounted) _muat(); // web memuat ulang saat kembali
  }

  @override
  Widget build(BuildContext context) {
    return PembeliFrame(
      child: WPage(controller: _sc, onRefresh: _muat, children: [
        const WTitle('PESANAN'),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 16),
          child: Row(children: [
            WPill('Berjalan', on: !_riwayat, onTap: () => _ganti(false)),
            const SizedBox(width: 14),
            WPill('Riwayat', on: _riwayat, onTap: () => _ganti(true)),
          ]),
        ),
        _isi(),
      ]),
    );
  }

  Widget _isi() {
    if (_loading && _data == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 60),
        child: Center(child: CircularProgressIndicator(color: W.pink600)),
      );
    }
    final d = _data;
    if (d == null) {
      return WEmpty(
          emoji: '⚠️',
          judul: 'Gagal memuat pesanan',
          teks: _error,
          tombol: 'Coba lagi',
          onTap: _muat);
    }
    final data = listOf(d['data']);
    if (data.isEmpty) {
      return WEmpty(
        emoji: '📦',
        judul: _riwayat
            ? 'Belum ada riwayat pesanan.'
            : 'Tidak ada pesanan yang sedang berjalan.',
        teks: '',
        tombol: 'Belanja Sekarang',
        onTap: () => bukaKatalog(context),
      );
    }
    return Opacity(
      opacity: _loading ? 0.5 : 1,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (var i = 0; i < data.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          _kartu(data[i]),
        ],
        WPager(
          page: toInt(d['current_page']),
          last: toInt(d['last_page']),
          onPage: _keHalaman,
        ),
      ]),
    );
  }

  Widget _kartu(Map<String, dynamic> p) {
    final status = str(p['status']);
    return GestureDetector(
      onTap: () => _buka(toInt(p['id'])),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: W.pink,
          borderRadius: BorderRadius.circular(18),
          boxShadow: W.shadowSm,
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(str(p['kode_pesanan']),
                    style: W.t(13, w: FontWeight.w700, h: 1.3)),
              ),
              const SizedBox(width: 8),
              WStatus(str(p['label_status'], status), nadaStatus(status)),
            ],
          ),
          const SizedBox(height: 2),
          Text(tglw(p['tanggal']), style: W.t(11, color: W.teks3)),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(rpw(p['total_harga']), style: W.t(13, w: FontWeight.w700)),
              Text(str(p['label_pembayaran']), style: W.t(11, color: W.teks3)),
            ],
          ),
        ]),
      ),
    );
  }
}

// ═════════════════════════ Detail pesanan ═════════════════════════

class PesananDetailPage extends StatefulWidget {
  final int id;

  /// true = buka jendela pembayaran Midtrans otomatis (`bayar_sekarang` di web).
  final bool bayarSekarang;

  /// true = halaman ini dibuka dari daftar pesanan, jadi "Kembali" cukup menutup halaman.
  final bool dariDaftar;

  const PesananDetailPage(
      {super.key, required this.id, this.bayarSekarang = false, this.dariDaftar = false});

  @override
  State<PesananDetailPage> createState() => _PesananDetailPageState();
}

class _PesananDetailPageState extends State<PesananDetailPage> with WidgetsBindingObserver {
  Map<String, dynamic>? _p;
  bool _loading = true;
  bool _sibuk = false;
  bool _otomatis = false;
  String _error = '';
  String _pesanMid = '';
  String _errBukti = '';
  XFile? _bukti;

  // Pemantauan status Midtrans (VA/QRIS/e-wallet dibayar di luar aplikasi)
  Timer? _pantauan;
  bool _membayar = false; // layar Midtrans sedang terbuka → jangan ganggu
  int _putaran = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _pantauan = Timer.periodic(const Duration(seconds: 8), (_) => _pantau());
    _muat(sinkron: true);
  }

  @override
  void dispose() {
    _pantauan?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Selama pesanan menunggu pembayaran Midtrans, cocokkan statusnya ke server
  /// secara berkala (berhenti sendiri setelah ± 20 menit).
  void _pantau() {
    final p = _p;
    if (!mounted || _membayar || _sibuk || p == null || !_menungguMidtrans(p)) {
      _putaran = 0;
      return;
    }
    if (++_putaran > 150) return;
    _muat(sinkron: true, senyap: true);
  }

  /// Kembali dari aplikasi e-wallet / m-banking → cek status segera.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final p = _p;
    if (state == AppLifecycleState.resumed &&
        mounted &&
        !_membayar &&
        p != null &&
        _menungguMidtrans(p)) {
      _muat(sinkron: true, senyap: true);
    }
  }

  Future<void> _muat({bool sinkron = false, bool senyap = false}) async {
    try {
      var r = await Api.get('/pembeli/pesanan/${widget.id}');
      var p = mapOf(r['pesanan']);

      // Web menyinkronkan status Midtrans setiap kali halaman dibuka
      if (sinkron && _menungguMidtrans(p)) {
        try {
          await Api.post('/pesanan/${widget.id}/midtrans/sinkron');
          r = await Api.get('/pembeli/pesanan/${widget.id}');
          p = mapOf(r['pesanan']);
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _p = p;
        _loading = false;
        _error = '';
      });

      if (widget.bayarSekarang && !_otomatis && _menungguMidtrans(p)) {
        _otomatis = true;
        _bayar();
      }
    } catch (e) {
      if (!mounted || senyap) return; // pemantauan latar belakang tidak boleh mengganti halaman dengan error
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  bool _menungguMidtrans(Map<String, dynamic> p) =>
      str(p['status']) == 'menunggu_pembayaran' &&
      str(mapOf(p['pembayaran'])['metode']) == 'midtrans';

  Future<void> _bayar() async {
    setState(() {
      _pesanMid = 'Menyiapkan pembayaran…';
      _membayar = true;
    });
    await bayarMidtrans(context, widget.id);
    if (!mounted) return;
    setState(() {
      _pesanMid = '';
      _membayar = false;
    });
    // Sinkron lagi: tombol Back dari layar Midtrans tidak lewat "Selesai"
    await _muat(sinkron: true);
  }

  Future<void> _cekStatus() async {
    if (_sibuk) return;
    setState(() {
      _sibuk = true;
      _pesanMid = 'Memeriksa status…';
    });
    final awal = str(_p?['status']);
    try {
      final r = await Api.post('/pesanan/${widget.id}/midtrans/sinkron');
      if (str(r['status']) != awal) {
        if (mounted) setState(() => _pesanMid = '');
        await _muat();
      } else if (mounted) {
        setState(() => _pesanMid = 'Status belum berubah.');
      }
    } catch (_) {
      if (mounted) setState(() => _pesanMid = 'Status belum berubah.');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _pilihBukti() async {
    final sumber = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (c) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_rounded, color: W.pink600),
            title: Text('Ambil foto dengan kamera', style: W.t(13)),
            onTap: () => Navigator.pop(c, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_rounded, color: W.pink600),
            title: Text('Pilih dari galeri', style: W.t(13)),
            onTap: () => Navigator.pop(c, ImageSource.gallery),
          ),
        ]),
      ),
    );
    if (sumber == null) return;
    final x = await ImagePicker()
        .pickImage(source: sumber, imageQuality: 70, maxWidth: 1280);
    if (x == null || !mounted) return;
    setState(() {
      _bukti = x;
      _errBukti = '';
    });
  }

  Future<void> _unggah() async {
    final x = _bukti;
    if (x == null) {
      setState(() => _errBukti = 'Pilih file bukti pembayaran.');
      return;
    }
    if (_sibuk) return;
    setState(() => _sibuk = true);
    try {
      final r = await Api.upload('/pembeli/pesanan/${widget.id}/bukti',
          fileField: 'bukti', filePath: x.path);
      toast(str(r['message']));
      _bukti = null;
      await _muat();
    } catch (e) {
      if (mounted) setState(() => _errBukti = '$e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  Future<void> _batal() async {
    final ya = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        content: Text('Batalkan pesanan ini?', style: W.t(14)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text('Batal', style: W.t(13, color: W.muted))),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text('OK', style: W.t(13, w: FontWeight.w600, color: W.pink600))),
        ],
      ),
    );
    if (ya != true || _sibuk) return;
    setState(() => _sibuk = true);
    try {
      final r = await Api.post('/pembeli/pesanan/${widget.id}/batal');
      toast(str(r['message']));
      await _muat();
    } catch (e) {
      toast('$e');
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  void _kembali() {
    final nav = Navigator.of(context);
    if (widget.dariDaftar && nav.canPop()) {
      nav.pop();
      return;
    }
    final selesai = ['selesai', 'dibatalkan'].contains(str(_p?['status']));
    nav.pushReplacement(MaterialPageRoute(
        builder: (_) => PesananListPage(riwayat: selesai)));
  }

  // ───────── tampilan ─────────

  @override
  Widget build(BuildContext context) {
    return PembeliFrame(
      child: WPage(onRefresh: _muat, children: [
        const WTitle('PESANAN'),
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
    final p = _p;
    if (p == null) {
      return WEmpty(
          emoji: '⚠️',
          judul: 'Gagal memuat pesanan',
          teks: _error,
          tombol: 'Coba lagi',
          onTap: () {
            setState(() => _loading = true);
            _muat();
          });
    }

    final status = str(p['status']);
    final items = listOf(p['item']);
    final bayar = p['pembayaran'] is Map ? mapOf(p['pembayaran']) : null;
    final potongan = toInt(p['potongan']);

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // ── kepala pesanan ──
      WKotak(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(str(p['kode_pesanan']), style: W.t(14, w: FontWeight.w700)),
                  Text(tglw(p['tanggal']), style: W.t(11.5, color: W.muted)),
                ]),
              ),
              const SizedBox(width: 8),
              WStatus(str(p['label_status'], status), nadaStatus(status)),
            ],
          ),
          if (status == 'dibatalkan' && str(p['alasan_batal']).isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text('Alasan pembatalan: ${str(p['alasan_batal'])}',
                  style: W.t(12.5, color: W.danger)),
            ),
        ]),
      ),
      const SizedBox(height: 12),

      // ── barang ──
      for (final it in items) ...[
        _item(it),
        const SizedBox(height: 12),
      ],

      // ── pembayaran ──
      if (bayar != null) ...[
        _pembayaran(p, bayar),
        const SizedBox(height: 16),
      ],

      // ── ringkasan ──
      WKotak(
        title: 'Ringkasan',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (potongan > 0) ...[
            WRow('Subtotal', rpw(p['subtotal'])),
            WRow('Promo ${str(p['promo'])}', '− ${rpw(potongan)}', warna: W.ok),
          ],
          WTotal('Total', rpw(p['total_harga'])),
          const SizedBox(height: 14),
          WBtn('Kembali', kind: WBtnKind.ghost, block: true, onTap: _kembali),
          if (status == 'menunggu_pembayaran') ...[
            const SizedBox(height: 8),
            WBtn('Batalkan Pesanan',
                kind: WBtnKind.danger, block: true, onTap: _sibuk ? null : _batal),
          ],
        ]),
      ),
    ]);
  }

  Widget _item(Map<String, dynamic> it) {
    final pid = toInt(it['produk_id']);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: W.pink,
        borderRadius: BorderRadius.circular(18),
        boxShadow: W.shadowSm,
      ),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          GestureDetector(
            onTap: pid > 0 ? () => bukaProduk(context, pid) : null,
            child: Container(
              width: 86,
              height: 86,
              decoration: kThumbDeco.copyWith(borderRadius: BorderRadius.circular(12)),
              clipBehavior: Clip.antiAlias,
              child: WImg(it['foto_url'] == null ? null : '${it['foto_url']}'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(str(it['produk']), style: W.t(13, w: FontWeight.w600, h: 1.3)),
              const SizedBox(height: 2),
              Text('${str(it['warna'])} · ${str(it['ukuran'])}',
                  style: W.t(11, color: W.teks3)),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${toInt(it['jumlah'])} × ${rpw(it['harga'])}',
                      style: W.t(11, color: W.teks3)),
                  Text(rpw(it['subtotal']), style: W.t(13, w: FontWeight.w700)),
                ],
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _baris(String kiri, Widget kanan) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(kiri, style: W.t(13)),
            const SizedBox(width: 12),
            Flexible(child: kanan),
          ],
        ),
      );

  Widget _tebal(String t) =>
      Text(t, textAlign: TextAlign.right, style: W.t(13, w: FontWeight.w700));

  /// Teks beralur dengan potongan tebal (`<b>`).
  Widget _rich(List<InlineSpan> s) =>
      Text.rich(TextSpan(children: s, style: W.t(12.5, color: W.ink)));

  TextSpan _b(String t) => TextSpan(text: t, style: W.t(12.5, w: FontWeight.w700));

  Widget _pembayaran(Map<String, dynamic> p, Map<String, dynamic> bayar) {
    final status = str(p['status']);
    final metode = str(bayar['metode']);
    final sp = str(bayar['status']);
    final total = rpw(p['total_harga']);
    final midtrans = metode == 'midtrans';
    final labelJenis = str(bayar['label_jenis']);

    final isi = <Widget>[
      _baris('Metode', _tebal(str(bayar['label_metode']))),
      _baris('Status',
          Align(
              alignment: Alignment.centerRight,
              child: WStatus(str(bayar['label_status'], sp), nadaStatus(sp)))),
      if (midtrans && labelJenis.isNotEmpty) _baris('Dibayar lewat', _tebal(labelJenis)),
    ];

    if (midtrans) {
      // ── Pembayaran online (Midtrans) ──
      if (status == 'menunggu_pembayaran') {
        final batas = str(bayar['kedaluwarsa_pada']);
        isi.addAll([
          if (sp == 'ditolak')
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: WAlert(
                  bahaya: true,
                  child: Text('Pembayaran sebelumnya gagal. Silakan coba lagi.')),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: WAlert(
              child: _rich([
                const TextSpan(text: 'Bayar '),
                _b(total),
                const TextSpan(
                    text: ' lewat QRIS, Virtual Account bank, e-wallet, atau kartu.'),
                if (batas.isNotEmpty) ...[
                  const TextSpan(text: '\nBatas pembayaran: '),
                  _b(tglw(batas)),
                ],
              ]),
            ),
          ),
          WBtn('Bayar Sekarang', block: true, onTap: _sibuk ? null : _bayar),
          const SizedBox(height: 8),
          WBtn('Saya sudah bayar, cek status',
              kind: WBtnKind.ghost, block: true, onTap: _sibuk ? null : _cekStatus),
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(_pesanMid, style: W.t(11.5, color: W.muted)),
          ),
        ]);
      } else if (sp == 'lunas') {
        final tb = str(bayar['tanggal_bayar']);
        isi.add(Padding(
          padding: const EdgeInsets.only(top: 10),
          child: WAlert(
            child: Text(
                'Pembayaran diterima${tb.isNotEmpty ? ' pada ${tglw(tb)}' : ''}. Terima kasih!'),
          ),
        ));
      }
    } else if (status != 'dibatalkan') {
      // ── Transfer bank / QRIS toko: unggah bukti ──
      final info = bayar['info'] is Map ? mapOf(bayar['info']) : <String, dynamic>{};
      if (p['bisa_upload_bukti'] == true) {
        isi.addAll([
          if (sp == 'ditolak')
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: WAlert(
                  bahaya: true,
                  child: Text('Bukti pembayaran ditolak. Silakan unggah ulang.')),
            ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: WAlert(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (metode == 'qris') ...[
                    _rich([
                      const TextSpan(text: 'Bayar '),
                      _b(total),
                      const TextSpan(
                          text: ' lewat QRIS toko, lalu unggah bukti pembayaran.'),
                    ]),
                    if (str(info['qris_url']).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Center(
                          child: SizedBox(
                            width: 200,
                            child: Image.network(Aset.url(str(info['qris_url'])), webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                                errorBuilder: (c, e, s) => const SizedBox()),
                          ),
                        ),
                      ),
                  ] else
                    _rich([
                      const TextSpan(text: 'Transfer '),
                      _b(total),
                      const TextSpan(text: ' ke:\n'),
                      TextSpan(text: '${str(info['bank'])} — '),
                      _b(str(info['nomor_rekening'])),
                      TextSpan(text: ' a.n. ${str(info['atas_nama'])}'),
                    ]),
                ],
              ),
            ),
          ),
          _formUnggah(),
        ]);
      }

      final bukti = str(bayar['bukti_url']);
      if (bukti.isNotEmpty) {
        isi.add(Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Bukti terunggah: ${tglw(bayar['tanggal_bayar'])}',
                style: W.t(11.5, color: W.muted)),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () => bukaUrl(bukti),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 160,
                  child: Image.network(Aset.url(bukti), webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                      errorBuilder: (c, e, s) => const SizedBox(height: 60)),
                ),
              ),
            ),
          ]),
        ));
      }
    }

    return WKotak(
      title: 'Pembayaran',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: isi),
    );
  }

  Widget _formUnggah() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Text('Upload Bukti Pembayaran', style: W.t(12, w: FontWeight.w600)),
      ),
      GestureDetector(
        onTap: _pilihBukti,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: W.pink50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: W.line, width: 1.5),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFEFEFEF),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('Pilih File', style: W.t(12)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                  _bukti == null
                      ? 'Tidak ada file dipilih'
                      : _bukti!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: W.t(12, color: _bukti == null ? W.muted : W.ink)),
            ),
          ]),
        ),
      ),
      if (_errBukti.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(_errBukti, style: W.t(11.5, color: W.danger)),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 12),
        child: Text('Format jpg/png/webp, maksimal 2 MB.',
            style: W.t(11.5, color: W.muted)),
      ),
      WBtn('Upload', block: true, onTap: _sibuk ? null : _unggah),
    ]);
  }
}
