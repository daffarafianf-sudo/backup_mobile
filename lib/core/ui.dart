import 'dart:async';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/pal.dart';
import '../screens/pengaturan_server_screen.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import 'aset.dart';

// ───────────────────────── Helper data JSON ─────────────────────────

void toast(String msg) {
  // Toast hanya pemberitahuan: kegagalan menampilkannya (mis. plugin belum siap di
  // Web) tidak boleh menghentikan alur pembayaran / simpan yang memanggilnya.
  try {
    if (Pal.skin == 'pembeli') {
      // Toast web pembeli: pil gelap (--ink), teks putih 12,5px
      Fluttertoast.showToast(
          msg: msg,
          backgroundColor: const Color(0xFF3B2330),
          textColor: Colors.white,
          fontSize: 12.5);
    } else {
      Fluttertoast.showToast(msg: msg);
    }
  } catch (_) {}
}

int toInt(dynamic v) {
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}') ?? 0;
}

String str(dynamic v, [String alt = '']) {
  if (v == null) return alt;
  final s = '$v';
  return s.isEmpty ? alt : s;
}

Map<String, dynamic> mapOf(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};

List<Map<String, dynamic>> listOf(dynamic v) {
  if (v is! List) return <Map<String, dynamic>>[];
  return v.map((e) => mapOf(e)).toList();
}

String rp(dynamic v) => rupiah(toInt(v));

/// ISO-8601 dari server -> "12 Nov • 14:30" (waktu lokal perangkat).
String tgl(dynamic iso) {
  final d = DateTime.tryParse('${iso ?? ''}');
  return d == null ? '-' : tanggalJam(d.toLocal());
}

String tglPendek(dynamic s) {
  final d = DateTime.tryParse('${s ?? ''}');
  return d == null ? '-' : tanggalPendek(d);
}

String tglIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Warna lencana untuk status pesanan / pembayaran / promo.
PillKind kindStatus(String s) {
  switch (s) {
    case 'selesai':
    case 'lunas':
    case 'disetujui':
    case 'aman':
      return PillKind.ok;
    case 'menunggu_pembayaran':
    case 'belum_dibayar':
    case 'menunggu':
    case 'menipis':
      return PillKind.warn;
    case 'menunggu_verifikasi':
    case 'diproses':
      return PillKind.acc;
    case 'dibatalkan':
    case 'ditolak':
    case 'habis':
    case 'kedaluwarsa':
      return PillKind.bad;
    default:
      return PillKind.mut;
  }
}

// ───────────────────────── Kerangka halaman ─────────────────────────

/// Scaffold standar untuk halaman yang dibuka dari halaman lain.
class Scaf extends StatelessWidget {
  final String title;
  final Widget body;
  final List<Widget>? actions;
  final Widget? fab;
  final Widget? bottom;

  const Scaf({
    super.key,
    required this.title,
    required this.body,
    this.actions,
    this.fab,
    this.bottom,
  });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: Pal.web ? p.brand : p.bg,
        surfaceTintColor: Colors.transparent,
        shadowColor: const Color(0x40C93E83),
        elevation: Pal.web ? 3 : 0,
        scrolledUnderElevation: Pal.web ? 3 : 0,
        iconTheme: IconThemeData(color: p.ink),
        title: Text(title, style: Fx.disp(Pal.web ? 17 : 20, color: p.ink)),
        actions: actions,
      ),
      body: body,
      floatingActionButton: fab,
      bottomNavigationBar: bottom,
    );
  }
}

class Empty extends StatelessWidget {
  final String text;
  final IconData icon;
  const Empty(this.text, {super.key, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 52, color: p.muted.withOpacity(0.5)),
          const SizedBox(height: 12),
          Text(text,
              textAlign: TextAlign.center,
              style: Fx.body(13.5, color: p.muted, h: 1.4)),
        ]),
      ),
    );
  }
}

class ErrorBox extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const ErrorBox(this.message, {super.key, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.cloud_off_rounded, size: 48, color: p.muted),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: Fx.body(13.5, color: p.ink2, h: 1.4)),
          const SizedBox(height: 16),
          PinkButton(label: 'COBA LAGI', small: true, onTap: onRetry),
          if (message.contains('server'))
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PengaturanServerScreen()),
              ),
              child: Text('Pengaturan server',
                  style: Fx.body(12.5, w: FontWeight.w600, color: p.accd)),
            ),
        ]),
      ),
    );
  }
}

/// Memuat satu endpoint lalu menggambar hasilnya. [builder] menerima fungsi
/// `reload` untuk menyegarkan data (mis. setelah aksi).
class Loader extends StatefulWidget {
  final Future<Map<String, dynamic>> Function() load;
  final Widget Function(BuildContext context, Map<String, dynamic> data,
      Future<void> Function() reload) builder;

  const Loader({super.key, required this.load, required this.builder});

  @override
  State<Loader> createState() => _LoaderState();
}

class _LoaderState extends State<Loader> {
  Map<String, dynamic>? _data;
  String _error = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final d = await widget.load();
      if (!mounted) return;
      setState(() {
        _data = d;
        _error = '';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (_data != null) {
        toast('$e');
        return;
      }
      setState(() {
        _error = '$e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final d = _data;
    if (d == null) {
      return ErrorBox(_error, onRetry: () {
        setState(() => _loading = true);
        _reload();
      });
    }
    return widget.builder(context, d, _reload);
  }
}

/// Daftar berhalaman (paginator Laravel: data/current_page/last_page).
/// Ganti `key` untuk memuat ulang dari awal saat filter berubah.
class PagedList extends StatefulWidget {
  /// Mengembalikan JSON akar respons untuk halaman [page].
  final Future<Map<String, dynamic>> Function(int page) fetch;

  /// Kunci di JSON akar yang berisi paginator, mis. `pesanan`.
  final String listKey;
  final Widget Function(BuildContext context, Map<String, dynamic> item) item;
  final Widget Function(BuildContext context, Map<String, dynamic> root)? header;
  final String emptyText;
  final int columns;
  final double aspect;
  final EdgeInsets padding;

  const PagedList({
    super.key,
    required this.fetch,
    required this.listKey,
    required this.item,
    this.header,
    this.emptyText = 'Belum ada data.',
    this.columns = 1,
    this.aspect = 0.7,
    this.padding = const EdgeInsets.fromLTRB(16, 8, 16, 24),
  });

  @override
  State<PagedList> createState() => PagedListState();
}

class PagedListState extends State<PagedList> {
  final ScrollController _sc = ScrollController();
  final List<Map<String, dynamic>> _items = [];
  Map<String, dynamic> _root = {};
  int _page = 0;
  int _last = 1;
  bool _loading = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _sc.addListener(_onScroll);
    _next();
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_sc.hasClients) return;
    if (_sc.position.pixels > _sc.position.maxScrollExtent - 300) _next();
  }

  Future<void> reload() async {
    _items.clear();
    _page = 0;
    _last = 1;
    _error = '';
    await _next();
  }

  Future<void> _next() async {
    if (_loading || _page >= _last) return;
    setState(() {
      _loading = true;
      _error = '';
    });
    try {
      final root = await widget.fetch(_page + 1);
      final pg = mapOf(root[widget.listKey]);
      if (!mounted) return;
      setState(() {
        if (_page == 0) _root = root;
        _items.addAll(listOf(pg['data']));
        final cur = toInt(pg['current_page']);
        _page = cur > _page ? cur : _page + 1;
        final last = toInt(pg['last_page']);
        _last = last < 1 ? 1 : last;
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

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);

    if (_items.isEmpty && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_items.isEmpty && _error.isNotEmpty) {
      return ErrorBox(_error, onRetry: reload);
    }

    final slivers = <Widget>[];
    final h = widget.header;
    if (h != null && _page > 0) {
      slivers.add(SliverToBoxAdapter(child: h(context, _root)));
    }

    if (_items.isEmpty) {
      slivers.add(SliverFillRemaining(
        hasScrollBody: false,
        child: Empty(widget.emptyText),
      ));
    } else if (widget.columns > 1) {
      slivers.add(SliverPadding(
        padding: widget.padding,
        sliver: SliverGrid(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: widget.columns,
            childAspectRatio: widget.aspect,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
          ),
          delegate: SliverChildBuilderDelegate(
            (c, i) => widget.item(c, _items[i]),
            childCount: _items.length,
          ),
        ),
      ));
    } else {
      slivers.add(SliverPadding(
        padding: widget.padding,
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate(
            (c, i) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: widget.item(c, _items[i]),
            ),
            childCount: _items.length,
          ),
        ),
      ));
    }

    slivers.add(SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: _loading
            ? const Center(
                child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4)))
            : (_error.isNotEmpty
                ? Center(
                    child: TextButton(
                        onPressed: _next,
                        child: Text('Gagal memuat. Ketuk untuk ulangi.',
                            style: Fx.body(12.5, color: p.bad))))
                : const SizedBox.shrink()),
      ),
    ));

    return RefreshIndicator(
      onRefresh: reload,
      child: CustomScrollView(
        controller: _sc,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: slivers,
      ),
    );
  }
}

// ───────────────────────── Komponen kecil ─────────────────────────

/// Gambar dari server dengan placeholder bila kosong/gagal.
class NetImg extends StatelessWidget {
  final String? url;
  final double? width;
  final double? height;
  final double radius;
  const NetImg(this.url,
      {super.key, this.width, this.height, this.radius = 14});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final holder = Container(
      width: width,
      height: height,
      color: p.chip,
      child: Icon(Icons.image_outlined, color: p.muted.withOpacity(0.6)),
    );
    final u = url;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: (u == null || u.isEmpty)
          ? holder
          : Image.network(
              Aset.url(u), webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
              width: width,
              height: height,
              fit: BoxFit.cover,
              errorBuilder: (c, e, s) => holder,
              loadingBuilder: (c, child, prog) => prog == null ? child : holder,
            ),
    );
  }
}

/// Stepper jumlah − n +.
class Qty extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  const Qty({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 1000,
  });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget btn(IconData i, bool aktif, VoidCallback f) => InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: aktif ? f : null,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: p.chip,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(i, size: 16, color: aktif ? p.ink : p.muted),
          ),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: [
      btn(Icons.remove_rounded, value > min, () => onChanged(value - 1)),
      SizedBox(
        width: 38,
        child: Center(
            child: Text('$value',
                style: Fx.body(14, w: FontWeight.w800, color: p.ink))),
      ),
      btn(Icons.add_rounded, value < max, () => onChanged(value + 1)),
    ]);
  }
}

/// Chip pilihan (filter, warna, ukuran).
class ChipSel extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  const ChipSel(this.label, {super.key, required this.selected, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? p.accs : p.surface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(color: selected ? p.acc : p.line),
        ),
        child: Text(label,
            style: Fx.body(12.5,
                w: FontWeight.w700,
                color: onTap == null ? p.muted.withOpacity(0.6) : (selected ? p.accd : p.ink2))),
      ),
    );
  }
}

/// Kolom isian bertema (mendukung password, banyak baris, prefix).
class Input extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboard;
  final bool obscure;
  final int maxLines;
  final String? prefix;
  final Widget? suffix;
  final ValueChanged<String>? onChanged;
  final bool enabled;

  const Input({
    super.key,
    required this.label,
    required this.controller,
    this.hint = '',
    this.keyboard,
    this.obscure = false,
    this.maxLines = 1,
    this.prefix,
    this.suffix,
    this.onChanged,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w));
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: Fx.body(12, w: FontWeight.w700, color: p.ink2)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          obscureText: obscure,
          maxLines: obscure ? 1 : maxLines,
          enabled: enabled,
          onChanged: onChanged,
          style: Fx.body(14, color: p.ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: Fx.body(14, color: p.muted),
            prefixText: prefix,
            suffixIcon: suffix,
            filled: true,
            fillColor: p.soft,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            border: b(p.line),
            enabledBorder: b(p.line),
            disabledBorder: b(p.line),
            focusedBorder: b(p.acc, 1.6),
          ),
        ),
      ]),
    );
  }
}

/// Baris "label ........ nilai".
class KV extends StatelessWidget {
  final String k;
  final String v;
  final bool bold;
  final Color? color;
  const KV(this.k, this.v, {super.key, this.bold = false, this.color});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: Text(k,
                style: Fx.body(13,
                    color: bold ? p.ink : p.muted,
                    w: bold ? FontWeight.w800 : FontWeight.w500))),
        const SizedBox(width: 12),
        Flexible(
          child: Text(v,
              textAlign: TextAlign.right,
              style: Fx.body(bold ? 15 : 13,
                  w: bold ? FontWeight.w800 : FontWeight.w600,
                  color: color ?? p.ink)),
        ),
      ]),
    );
  }
}

Future<bool> confirmDialog(BuildContext context, String title, String msg,
    {String yes = 'Ya', bool danger = false}) async {
  final p = Pal.of(context);
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title, style: Fx.disp(20, color: p.ink)),
      content: Text(msg, style: Fx.body(13.5, color: p.ink2, h: 1.4)),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('Batal', style: Fx.body(13, color: p.muted))),
        TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(yes,
                style: Fx.body(13,
                    w: FontWeight.w800, color: danger ? p.bad : p.accd))),
      ],
    ),
  );
  return r == true;
}

/// Dialog satu isian angka/teks. Mengembalikan null bila dibatalkan.
Future<String?> inputDialog(BuildContext context, String title, String label,
    {TextInputType? keyboard, String initial = ''}) async {
  final p = Pal.of(context);
  final ctrl = TextEditingController(text: initial);
  final r = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: Text(title, style: Fx.disp(20, color: p.ink)),
      content: Input(label: label, controller: ctrl, keyboard: keyboard),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text('Batal', style: Fx.body(13, color: p.muted))),
        TextButton(
            onPressed: () => Navigator.pop(c, ctrl.text.trim()),
            child: Text('Simpan',
                style: Fx.body(13, w: FontWeight.w800, color: p.accd))),
      ],
    ),
  );
  return r;
}

/// Membuka tautan di aplikasi luar (WhatsApp, telepon, browser).
Future<void> bukaUrl(String url) async {
  try {
    final ok = await launchUrl(Uri.parse(url),
        mode: LaunchMode.externalApplication);
    if (!ok) toast('Tidak dapat membuka tautan.');
  } catch (_) {
    toast('Tidak dapat membuka tautan.');
  }
}

/// Memanggil [onTick] berkala selama halaman terbuka (pengganti polling web).
class AutoRefresh extends StatefulWidget {
  final Future<void> Function() onTick;
  final Duration every;
  final Widget child;

  const AutoRefresh({
    super.key,
    required this.onTick,
    required this.child,
    this.every = const Duration(seconds: 30),
  });

  @override
  State<AutoRefresh> createState() => _AutoRefreshState();
}

class _AutoRefreshState extends State<AutoRefresh> {
  Timer? _timer;
  bool _jalan = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.every, (_) async {
      if (!mounted || _jalan) return;
      _jalan = true;
      try {
        await widget.onTick();
      } catch (_) {}
      _jalan = false;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
