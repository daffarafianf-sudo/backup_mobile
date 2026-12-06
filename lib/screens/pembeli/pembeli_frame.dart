import 'package:flutter/material.dart';

import '../../core/akun_info.dart';
import '../../core/api.dart';
import '../../core/badge_keranjang.dart';
import '../../core/nav.dart';
import '../../core/session.dart';
import '../../theme/pal.dart';
import '../../widgets/ikon.dart';
import '../login_screen.dart';
import '../register_screen.dart';
import 'akun_page.dart';
import 'chatbot_panel.dart';
import 'katalog_page.dart';
import 'keranjang_page.dart';
import 'pembeli_filter.dart';
import 'pembeli_ui.dart';
import 'produk_detail_page.dart';
import '../../core/aset.dart';

/// Pembungkus SEMUA halaman pembeli, setara `layouts/pembeli.blade.php`:
/// bar atas pink (kembali, logo, cari, filter, keranjang, akun/keluar), panel filter,
/// tombol "Tanya" (chatbot) dan toast. Tidak ada navigasi bawah, sama seperti web.
class PembeliFrame extends StatefulWidget {
  final Widget child;

  /// Filter katalog yang sedang aktif (mengisi kolom cari & panel filter).
  final KatalogFilter filter;

  /// Bar bawah tetap (hanya halaman detail produk) — `.actionbar`.
  final Widget? actionBar;

  /// Konteks chatbot di halaman detail produk (`@section('chat_produk_id')`).
  final int? chatProdukId;
  final String chatProdukNama;

  /// Foto profil diberi cincin pink saat berada di halaman akun (`.avatar-btn.on`).
  final bool profilAktif;

  /// false = jangan menyapa/menyelaraskan chatbot dulu (data produk belum dimuat).
  final bool chatSiap;

  const PembeliFrame({
    super.key,
    required this.child,
    this.filter = const KatalogFilter(),
    this.actionBar,
    this.chatProdukId,
    this.chatProdukNama = '',
    this.profilAktif = false,
    this.chatSiap = true,
  });

  @override
  State<PembeliFrame> createState() => _PembeliFrameState();
}

class _PembeliFrameState extends State<PembeliFrame> {
  final GlobalKey<ScaffoldState> _sk = GlobalKey<ScaffoldState>();

  bool get _pembeli => Session.masuk && Session.role == 'pembeli';

  @override
  void initState() {
    super.initState();
    Pal.skin = 'pembeli';
    if (widget.chatSiap) {
      // Ditunda sampai selesai membangun: pemberitahuan ke frame lain tidak boleh terjadi saat build
      ChatState.selaraskan(widget.chatProdukId, widget.chatProdukNama);
    }
    if (_pembeli) {
      BadgeKeranjang.segarkan();
      AkunInfo.segarkan();
    }
  }

  Future<void> _buka(Widget halaman) => pergi(context, halaman);

  void _kembali() {
    final nav = Navigator.of(context);
    if (nav.canPop()) nav.pop();
  }

  void _cari(String q) => _buka(KatalogPage(filter: KatalogFilter(q: q.trim())));

  void _terapkanFilter(KatalogFilter f) {
    _sk.currentState?.closeEndDrawer();
    _buka(KatalogPage(filter: f));
  }

  void _keranjang() => _pembeli ? _buka(const KeranjangPage()) : _buka(const LoginScreen());

  @override
  Widget build(BuildContext context) {
    final bawah = MediaQuery.of(context).padding.bottom;
    final adaBar = widget.actionBar != null;

    return Scaffold(
      key: _sk,
      backgroundColor: W.body,
      drawerScrimColor: const Color(0x733B2330),
      endDrawer: FilterDrawer(
        awal: widget.filter,
        onTutup: () => _sk.currentState?.closeEndDrawer(),
        onTerapkan: _terapkanFilter,
      ),
      body: Stack(children: [
        const Positioned.fill(child: WLatar()),
        Column(children: [
          _TopBar(
            q: widget.filter.q,
            pembeli: _pembeli,
            masuk: Session.masuk,
            profilAktif: widget.profilAktif,
            onKembali: _kembali,
            onBeranda: () {
              // Logo → beranda: kembali ke akar tumpukan halaman
              Navigator.of(context).popUntil((r) => r.isFirst || r.settings.name == 'beranda');
            },
            onCari: _cari,
            onFilter: () => _sk.currentState?.openEndDrawer(),
            onKeranjang: _keranjang,
            onAkun: () => _buka(const AkunPage()),
            onKeluar: () {
              AkunInfo.kosongkan();
              logout();
            },
            onDaftar: () => _buka(const RegisterScreen()),
            onMasuk: () => _buka(const LoginScreen()),
          ),
          ValueListenableBuilder<bool>(
            valueListenable: Api.offline,
            builder: (c, off, _) => off
                ? Container(
                    width: double.infinity,
                    color: W.cream,
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
                    child: Text('Mode offline: menampilkan data terakhir yang tersimpan.',
                        textAlign: TextAlign.center,
                        style: W.t(11.5, w: FontWeight.w600, color: const Color(0xFF8A6100))),
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(child: widget.child),
          if (adaBar) widget.actionBar!,
        ]),

        // Chatbot: tombol "Tanya" atau jendela percakapan
        ValueListenableBuilder<int>(
          valueListenable: ChatState.berubah,
          builder: (context, _, __) {
            if (ChatState.buka) {
              return Positioned.fill(
                child: ChatPanel(
                  produkId: widget.chatProdukId,
                  produkNama: widget.chatProdukNama,
                  onBukaProduk: (id) => _buka(ProdukDetailPage(id: id)),
                ),
              );
            }
            return Positioned(
              right: MediaQuery.of(context).size.width >= 560 ? 20 : 16,
              bottom: (adaBar ? 76.0 : 20.0) + bawah,
              child: ChatFab(onTap: () => ChatState.atur(true)),
            );
          },
        ),
      ]),
    );
  }
}

/// Pindah halaman (setara membuka tautan di web). Saat kembali, lencana keranjang
/// disegarkan karena web memuat ulang halaman pada tombol kembali.
Future<void> pergi(BuildContext context, Widget halaman) async {
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => halaman));
  if (Session.masuk && Session.role == 'pembeli') BadgeKeranjang.segarkan();
}

void bukaProduk(BuildContext context, int id) => pergi(context, ProdukDetailPage(id: id));

void bukaKatalog(BuildContext context, [KatalogFilter f = const KatalogFilter()]) =>
    pergi(context, KatalogPage(filter: f));

/// Isi halaman dengan margin `.container` (24px kiri-kanan, atas 16, bawah 40 + 32 ruang bawah).
class WPage extends StatelessWidget {
  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final double bawah;
  final ScrollController? controller;

  const WPage(
      {super.key,
      required this.children,
      this.onRefresh,
      this.bawah = 72,
      this.controller});

  @override
  Widget build(BuildContext context) {
    final isi = SingleChildScrollView(
      controller: controller,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(W.gutter, 16, W.gutter, bawah),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200 - 2 * W.gutter),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ),
      ),
    );
    if (onRefresh == null) return isi;
    return RefreshIndicator(color: W.pink600, onRefresh: onRefresh!, child: isi);
  }
}

// ───────────────────────── Bar atas (.topbar) ─────────────────────────

class _TopBar extends StatefulWidget {
  final String q;
  final bool pembeli;
  final bool masuk;
  final bool profilAktif;
  final VoidCallback onKembali;
  final VoidCallback onBeranda;
  final ValueChanged<String> onCari;
  final VoidCallback onFilter;
  final VoidCallback onKeranjang;
  final VoidCallback onAkun;
  final VoidCallback onKeluar;
  final VoidCallback onDaftar;
  final VoidCallback onMasuk;

  const _TopBar({
    required this.q,
    required this.pembeli,
    required this.masuk,
    required this.profilAktif,
    required this.onKembali,
    required this.onBeranda,
    required this.onCari,
    required this.onFilter,
    required this.onKeranjang,
    required this.onAkun,
    required this.onKeluar,
    required this.onDaftar,
    required this.onMasuk,
  });

  @override
  State<_TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<_TopBar> {
  late final TextEditingController _cari = TextEditingController(text: widget.q);
  final FocusNode _fn = FocusNode();

  @override
  void initState() {
    super.initState();
    _fn.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _cari.dispose();
    _fn.dispose();
    super.dispose();
  }

  Widget _kembali() =>
      WIconBtn('back', onTap: widget.onKembali, semantik: 'Kembali');

  Widget _merek(bool lebar) => GestureDetector(
        onTap: widget.onBeranda,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Image.asset('assets/logo.png', height: 46, width: 46, fit: BoxFit.contain),
          if (lebar) ...[
            const SizedBox(width: 8),
            Text(kNamaToko, style: W.t(16, w: FontWeight.w700, ls: 0.2)),
          ],
        ]),
      );

  Widget _kolomCari() => Container(
        height: 40,
        padding: const EdgeInsets.only(left: 16, right: 6),
        decoration: BoxDecoration(
          color: W.cream2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
              color: _fn.hasFocus ? W.pink500 : Colors.transparent, width: 1.5),
        ),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _cari,
              focusNode: _fn,
              textInputAction: TextInputAction.search,
              onSubmitted: widget.onCari,
              cursorColor: W.pink600,
              style: W.t(13),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Cari produk...',
                hintStyle: W.t(13, color: const Color(0xFFB59BA9)),
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => widget.onCari(_cari.text),
            child: const SizedBox(
              width: 32,
              height: 32,
              child: Center(child: Ikon('search', size: 18, color: W.pink600)),
            ),
          ),
        ]),
      );

  Widget _filter() => WIconBtn('filter', onTap: widget.onFilter, semantik: 'Filter produk');

  Widget _keranjang() => ValueListenableBuilder<int>(
        valueListenable: BadgeKeranjang.jumlah,
        builder: (c, n, _) => WIconBtn('bag',
            onTap: widget.onKeranjang,
            badge: widget.pembeli ? n : 0,
            semantik: 'Keranjang'),
      );

  Widget _avatar() => ValueListenableBuilder<String>(
        valueListenable: AkunInfo.foto,
        builder: (c, url, _) {
          final logo = Image.asset('assets/logo.png', fit: BoxFit.cover);
          return GestureDetector(
            onTap: widget.onAkun,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: widget.profilAktif ? W.pink600 : Colors.white,
                      spreadRadius: 2),
                  BoxShadow(
                      color: widget.profilAktif
                          ? const Color(0x59C93E83)
                          : const Color(0x40C93E83),
                      blurRadius: 8,
                      offset: const Offset(0, 2)),
                ],
              ),
              child: ClipOval(
                child: url.isEmpty
                    ? logo
                    : Image.network(Aset.url(url), webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => logo,
                        loadingBuilder: (c, child, p) => p == null ? child : logo),
              ),
            ),
          );
        },
      );

  Widget _keluar(bool lebar) => lebar
      ? WBtn('Keluar', small: true, ikon: 'logout', ikonSize: 16, onTap: widget.onKeluar)
      : WBtn('',
          small: true,
          ikon: 'logout',
          ikonSize: 16,
          width: 40,
          onTap: widget.onKeluar);

  List<Widget> _auth(bool lebar) {
    if (widget.masuk) {
      return [_avatar(), SizedBox(width: lebar ? 10 : 8), _keluar(lebar)];
    }
    return [
      WBtn('Daftar', small: true, kind: WBtnKind.ghost, onTap: widget.onDaftar),
      SizedBox(width: lebar ? 10 : 8),
      WBtn('Masuk', small: true, onTap: widget.onMasuk),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final lebar = MediaQuery.of(context).size.width >= 560;
    final gap = lebar ? 10.0 : 8.0;

    Widget isi;
    if (lebar) {
      // Satu baris seperti web
      isi = ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Row(children: [
          _kembali(),
          SizedBox(width: gap),
          _merek(true),
          SizedBox(width: gap),
          Expanded(child: _kolomCari()),
          SizedBox(width: gap),
          _filter(),
          SizedBox(width: gap),
          _keranjang(),
          SizedBox(width: gap),
          ..._auth(true),
        ]),
      );
    } else {
      // Ponsel: elemen sama, disusun dua baris agar kolom cari tetap lega
      isi = Column(mainAxisSize: MainAxisSize.min, children: [
        Row(children: [
          _kembali(),
          SizedBox(width: gap),
          _merek(false),
          const Spacer(),
          ..._auth(false),
        ]),
        SizedBox(height: gap),
        Row(children: [
          Expanded(child: _kolomCari()),
          SizedBox(width: gap),
          _filter(),
          SizedBox(width: gap),
          _keranjang(),
        ]),
      ]);
    }

    return Container(
      decoration: const BoxDecoration(
        color: W.pink,
        boxShadow: [
          BoxShadow(color: Color(0x26C93E83), blurRadius: 16, offset: Offset(0, 2)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: W.gutter, vertical: 10),
            child: isi,
          ),
        ),
      ),
    );
  }
}
