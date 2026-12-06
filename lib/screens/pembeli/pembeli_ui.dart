import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/ui.dart';
import '../../utils/fmt.dart';
import '../../widgets/ikon.dart';
import '../../core/aset.dart';

/// Token desain web pembeli (`public/css/pembeli.css` → `:root`).
class W {
  static const pink = Color(0xFFF9CAE1);
  static const pink200 = Color(0xFFF6B6D5);
  static const pink300 = Color(0xFFF2A0C8);
  static const pink500 = Color(0xFFE5649F);
  static const pink600 = Color(0xFFC93E83);
  static const pink100 = Color(0xFFFCE3EF);
  static const pink50 = Color(0xFFFFF5FA);
  static const cream = Color(0xFFFBEFDA);
  static const cream2 = Color(0xFFFFF8EE);
  static const ink = Color(0xFF3B2330);
  static const muted = Color(0xFF8E7482);
  static const line = Color(0xFFF0DCE6);
  static const ok = Color(0xFF3E9B7A);
  static const danger = Color(0xFFD6455D);
  static const body = Color(0xFFFFFBFD);
  static const teks2 = Color(0xFF5E4553); // .desc, .summary .row
  static const teks3 = Color(0xFF6B4B5B); // .item__var, .slide p

  /// --gutter di layar sempit.
  static const gutter = 24.0;

  /// --shadow-sm
  static const shadowSm = <BoxShadow>[
    BoxShadow(color: Color(0x1FC93E83), blurRadius: 10, offset: Offset(0, 3)),
  ];

  /// --shadow
  static const shadow = <BoxShadow>[
    BoxShadow(color: Color(0x24C93E83), blurRadius: 24, offset: Offset(0, 8)),
  ];

  /// Poppins + line-height 1.5 seperti `body` di web.
  static TextStyle t(double size,
          {FontWeight w = FontWeight.w400,
          Color color = ink,
          double h = 1.5,
          double? ls,
          TextDecoration? dec}) =>
      GoogleFonts.poppins(
          fontSize: size,
          fontWeight: w,
          color: color,
          height: h,
          letterSpacing: ls,
          decoration: dec);
}

/// "Rp12.000" — tanpa spasi, seperti `Rp{{ number_format(...) }}` di web.
String rpw(dynamic v) => 'Rp${dig(toInt(v))}';

/// "05/11/2026 14:30" — `format('d/m/Y H:i')` di web.
String tglw(dynamic iso) {
  final d = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  if (d == null) return '-';
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${dua(d.day)}/${dua(d.month)}/${d.year} ${dua(d.hour)}:${dua(d.minute)}';
}

/// "05 Nov 2026" — `format('d M Y')` di web.
String tglPendekW(dynamic s) {
  final d = DateTime.tryParse('${s ?? ''}');
  if (d == null) return '-';
  return '${d.day.toString().padLeft(2, '0')} ${kMon[d.month - 1]} ${d.year}';
}

// ───────────────────────── Tombol (.btn) ─────────────────────────

enum WBtnKind { primary, ghost, light, danger }

class WBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final String? ikon;
  final WBtnKind kind;
  final bool block;
  final bool small;
  final double? height;
  final double? fontSize;
  final double ikonSize;

  /// Lebar tetap (mis. tombol keluar bulat 40px di layar sempit).
  final double? width;

  /// Warna teks+garis untuk `.actionbar .btn--ghost` (tinta, bukan pink).
  final Color? ghostColor;

  const WBtn(this.label,
      {super.key,
      this.onTap,
      this.ikon,
      this.kind = WBtnKind.primary,
      this.block = false,
      this.small = false,
      this.height,
      this.fontSize,
      this.ikonSize = 18,
      this.width,
      this.ghostColor});

  @override
  Widget build(BuildContext context) {
    final h = height ?? (small ? 40.0 : 44.0);
    final padH = small ? 14.0 : 20.0;
    final fs = fontSize ?? (small ? 12.5 : 13.0);

    Color bg;
    Color fg;
    BoxBorder? border;
    List<BoxShadow>? shadow;
    switch (kind) {
      case WBtnKind.primary:
        bg = W.pink600;
        fg = Colors.white;
        shadow = const [
          BoxShadow(color: Color(0x59C93E83), blurRadius: 14, offset: Offset(0, 6)),
        ];
        break;
      case WBtnKind.ghost:
        fg = ghostColor ?? W.pink600;
        bg = small ? W.cream2 : Colors.white;
        border = Border.all(color: fg, width: 1.5);
        break;
      case WBtnKind.light:
        bg = Colors.white;
        fg = W.pink600;
        break;
      case WBtnKind.danger:
        bg = Colors.white;
        fg = W.danger;
        border = Border.all(color: W.danger, width: 1.5);
        break;
    }

    final isi = Row(
      mainAxisSize: block ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (ikon != null) ...[
          Ikon(ikon!, size: ikonSize, color: fg),
          if (label.isNotEmpty) const SizedBox(width: 8),
        ],
        if (label.isNotEmpty)
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: W.t(fs, w: FontWeight.w600, color: fg)),
          ),
      ],
    );

    final kotak = Container(
      height: h,
      width: width ?? (block ? double.infinity : null),
      padding: EdgeInsets.symmetric(horizontal: width != null ? 0 : padH),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: border,
        boxShadow: shadow,
      ),
      child: isi,
    );

    return Opacity(
      opacity: onTap == null ? 0.5 : 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: kotak,
      ),
    );
  }
}

/// Tombol bulat 40px (`.icon-btn`): latar krem-2, ikon 20px.
class WIconBtn extends StatelessWidget {
  final String ikon;
  final VoidCallback? onTap;
  final bool putih; // `.actionbar .icon-btn{background:#fff}`
  final bool transparan; // `.icon-btn--ghost`
  final int badge;
  final Color? warna;
  final String? semantik;

  const WIconBtn(this.ikon,
      {super.key,
      this.onTap,
      this.putih = false,
      this.transparan = false,
      this.badge = 0,
      this.warna,
      this.semantik});

  @override
  Widget build(BuildContext context) {
    final lingkaran = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: transparan ? Colors.transparent : (putih ? Colors.white : W.cream2),
      ),
      alignment: Alignment.center,
      child: Ikon(ikon, size: 20, color: warna ?? W.ink),
    );

    final isi = badge > 0
        ? SizedBox(
            width: 40,
            height: 40,
            child: Stack(clipBehavior: Clip.none, children: [
              lingkaran,
              Positioned(
                top: -3,
                right: -3,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18),
                  height: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: W.pink600,
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: const [BoxShadow(color: W.pink, spreadRadius: 2)],
                  ),
                  child: Text(badge > 99 ? '99+' : '$badge',
                      style: W.t(10, w: FontWeight.w600, color: Colors.white, h: 1.2)),
                ),
              ),
            ]),
          )
        : lingkaran;

    return Semantics(
      label: semantik,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: isi,
      ),
    );
  }
}

// ───────────────────────── Judul & seksi ─────────────────────────

/// `.page-title`
class WTitle extends StatelessWidget {
  final String text;
  const WTitle(this.text, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.only(bottom: 10),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: W.ink, width: 2)),
        ),
        child: Text(text, style: W.t(20, w: FontWeight.w700, ls: 2)),
      );
}

/// `.section__head`
class WSectionHead extends StatelessWidget {
  final String title;
  final String? link;
  final VoidCallback? onLink;
  const WSectionHead(this.title, {super.key, this.link, this.onLink});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(title.toUpperCase(),
                  style: W.t(13, w: FontWeight.w700, ls: 1.4)),
            ),
            if (link != null)
              GestureDetector(
                onTap: onLink,
                child: Text(link!,
                    style: W.t(12, w: FontWeight.w500, color: W.pink600)),
              ),
          ],
        ),
      );
}

// ───────────────────────── Kotak / ringkasan ─────────────────────────

/// `.kotak` dan `.summary`: kartu putih, garis pink 1,5px, radius 22.
class WKotak extends StatelessWidget {
  final String? title;
  final Widget child;
  final EdgeInsetsGeometry margin;
  const WKotak({super.key, this.title, required this.child, this.margin = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: margin,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: W.pink, width: 1.5),
          boxShadow: W.shadowSm,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(title!.toUpperCase(),
                    style: W.t(13, w: FontWeight.w700, ls: 1.2)),
              ),
            child,
          ],
        ),
      );
}

/// Baris `.summary .row` / `.baris`: kiri–kanan.
class WRow extends StatelessWidget {
  final String kiri;
  final String kanan;
  final Color? warna;
  final double vPad;
  final bool tebalKanan;
  const WRow(this.kiri, this.kanan,
      {super.key, this.warna, this.vPad = 5, this.tebalKanan = false});

  @override
  Widget build(BuildContext context) {
    final c = warna ?? W.teks2;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: vPad),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: Text(kiri, style: W.t(13, color: c))),
          const SizedBox(width: 12),
          Text(kanan,
              textAlign: TextAlign.right,
              style: W.t(13, color: c, w: tebalKanan ? FontWeight.w700 : FontWeight.w400)),
        ],
      ),
    );
  }
}

/// `.summary .total`: garis putus-putus di atas, tebal 16px.
class WTotal extends StatelessWidget {
  final String kiri;
  final String kanan;
  const WTotal(this.kiri, this.kanan, {super.key});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 8),
        child: CustomPaint(
          painter: _DashedTop(W.pink200),
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(kiri, style: W.t(16, w: FontWeight.w700)),
                Text(kanan, style: W.t(16, w: FontWeight.w700)),
              ],
            ),
          ),
        ),
      );
}

class _DashedTop extends CustomPainter {
  final Color color;
  _DashedTop(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0.75), Offset((x + 4.5).clamp(0, size.width), 0.75), p);
      x += 8;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedTop old) => old.color != color;
}

// ───────────────────────── Status (.status--*) ─────────────────────────

/// Nada lencana untuk status pesanan & pembayaran (sama dengan `warnaStatus()` di web).
String nadaStatus(String s) {
  switch (s) {
    case 'menunggu_pembayaran':
      return 'warning';
    case 'menunggu_verifikasi':
      return 'info';
    case 'diproses':
      return 'primary';
    case 'selesai':
    case 'lunas':
      return 'success';
    case 'ditolak':
    case 'gagal':
      return 'danger';
    default:
      return 'secondary'; // dibatalkan, belum_dibayar, kedaluwarsa, dll.
  }
}

class WStatus extends StatelessWidget {
  final String label;
  final String nada;
  const WStatus(this.label, this.nada, {super.key});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    switch (nada) {
      case 'warning':
        bg = const Color(0xFFFFF1CC);
        fg = const Color(0xFF8A6100);
        break;
      case 'info':
        bg = const Color(0xFFDCEFFB);
        fg = const Color(0xFF1B5E8C);
        break;
      case 'primary':
        bg = W.pink100;
        fg = W.pink600;
        break;
      case 'success':
        bg = const Color(0xFFDDF3EA);
        fg = const Color(0xFF2B7A5E);
        break;
      case 'danger':
        bg = const Color(0xFFFBE0E5);
        fg = W.danger;
        break;
      default:
        bg = const Color(0xFFECE7EA);
        fg = const Color(0xFF6D5E66);
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: W.t(11, w: FontWeight.w600, color: fg)),
    );
  }
}

// ───────────────────────── Alert (.alert) ─────────────────────────

class WAlert extends StatelessWidget {
  final Widget child;
  final bool bahaya;
  const WAlert({super.key, required this.child, this.bahaya = false});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bahaya ? const Color(0xFFFBE0E5) : W.cream2,
          borderRadius: BorderRadius.circular(14),
          border: bahaya ? null : Border.all(color: W.cream, width: 1.5),
        ),
        child: DefaultTextStyle(
          style: W.t(12.5, color: bahaya ? W.danger : W.ink),
          child: child,
        ),
      );
}

// ───────────────────────── Stepper (.stepper) ─────────────────────────

class WStepper extends StatelessWidget {
  final int qty;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;
  const WStepper({super.key, required this.qty, this.onMinus, this.onPlus});

  Widget _tombol(String ikon, VoidCallback? fn) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: fn,
        child: Opacity(
          opacity: fn == null ? 0.35 : 1,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Center(child: Ikon(ikon, size: 16, color: W.pink600)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: W.line, width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          _tombol('minus', onMinus),
          Container(
            constraints: const BoxConstraints(minWidth: 30),
            alignment: Alignment.center,
            child: Text('$qty', style: W.t(13, w: FontWeight.w600)),
          ),
          _tombol('plus', onPlus),
        ]),
      );
}

// ───────────────────────── Kosong (.empty) ─────────────────────────

class WEmpty extends StatelessWidget {
  final String emoji;
  final String judul;
  final String teks;
  final String? tombol;
  final VoidCallback? onTap;
  const WEmpty(
      {super.key,
      required this.emoji,
      required this.judul,
      required this.teks,
      this.tombol,
      this.onTap});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 50, horizontal: 20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 54, height: 1.2)),
          const SizedBox(height: 10),
          Text(judul, textAlign: TextAlign.center, style: W.t(16, w: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(teks,
              textAlign: TextAlign.center, style: W.t(12.5, color: W.muted)),
          if (tombol != null) ...[
            const SizedBox(height: 16),
            WBtn(tombol!, onTap: onTap),
          ],
        ]),
      );
}

// ───────────────────────── Pil & pager ─────────────────────────

/// `.pill`
class WPill extends StatelessWidget {
  final String label;
  final bool on;
  final bool nonaktif;
  final VoidCallback? onTap;
  const WPill(this.label, {super.key, this.on = false, this.nonaktif = false, this.onTap});

  @override
  Widget build(BuildContext context) => Opacity(
        opacity: nonaktif ? 0.45 : 1,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: nonaktif ? null : onTap,
          child: Container(
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? W.pink600 : W.cream,
              borderRadius: BorderRadius.circular(999),
              boxShadow: on
                  ? const [
                      BoxShadow(
                          color: Color(0x4DC93E83), blurRadius: 10, offset: Offset(0, 4))
                    ]
                  : null,
            ),
            child: Text(label,
                style: W.t(12, w: FontWeight.w500, color: on ? Colors.white : W.ink)),
          ),
        ),
      );
}

/// `pembeli/_pager.blade.php`
class WPager extends StatelessWidget {
  final int page;
  final int last;
  final ValueChanged<int> onPage;
  const WPager({super.key, required this.page, required this.last, required this.onPage});

  @override
  Widget build(BuildContext context) {
    if (last <= 1) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          WPill('‹ Sebelumnya',
              nonaktif: page <= 1, onTap: () => onPage(page - 1)),
          const SizedBox(width: 12),
          Text('Hal. $page / $last', style: W.t(12, color: W.muted)),
          const SizedBox(width: 12),
          WPill('Berikutnya ›',
              nonaktif: page >= last, onTap: () => onPage(page + 1)),
        ],
      ),
    );
  }
}

// ───────────────────────── Gambar ─────────────────────────

/// Gambar produk/foto; bila kosong tampil "Tanpa Foto" seperti `Produk::foto_url` di web.
class WImg extends StatelessWidget {
  final String? url;
  final BoxFit fit;
  const WImg(this.url, {super.key, this.fit = BoxFit.cover});

  Widget _kosong() => Container(
        color: const Color(0xFFF7EDF2),
        alignment: Alignment.center,
        child: Text('Tanpa Foto', style: W.t(11, color: W.muted)),
      );

  @override
  Widget build(BuildContext context) {
    final u = url;
    if (u == null || u.isEmpty) return _kosong();
    return Image.network(
      Aset.url(u), webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (c, e, s) => _kosong(),
      loadingBuilder: (c, child, prog) => prog == null
          ? child
          : Container(color: const Color(0xFFF7EDF2)),
    );
  }
}

/// Latar miring `linear-gradient(160deg,#fff,#F7EDF2)` untuk thumbnail.
const BoxDecoration kThumbDeco = BoxDecoration(
  gradient: LinearGradient(
    begin: Alignment(-0.34, -0.94),
    end: Alignment(0.34, 0.94),
    colors: [Colors.white, Color(0xFFF7EDF2)],
  ),
);

// ───────────────────────── Input (.field / .input) ─────────────────────────

class WInput extends StatefulWidget {
  final String? label;
  final TextEditingController controller;
  final String? hint;
  final String? error;
  final TextInputType? keyboard;
  final bool obscure;
  final bool enabled;
  final int? maxLength;
  final Widget? suffix;
  final TextInputAction? action;
  final ValueChanged<String>? onSubmit;
  final bool pill; // true: tanpa bingkai bawaan (untuk dipakai dalam wadah lain)

  const WInput(
      {super.key,
      this.label,
      required this.controller,
      this.hint,
      this.error,
      this.keyboard,
      this.obscure = false,
      this.enabled = true,
      this.maxLength,
      this.suffix,
      this.action,
      this.onSubmit,
      this.pill = false});

  @override
  State<WInput> createState() => _WInputState();
}

class _WInputState extends State<WInput> {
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
    OutlineInputBorder garis(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: 1.5),
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.label != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(widget.label!, style: W.t(12, w: FontWeight.w600)),
            ),
          SizedBox(
            height: 44,
            child: TextField(
              controller: widget.controller,
              focusNode: _fn,
              enabled: widget.enabled,
              obscureText: widget.obscure,
              keyboardType: widget.keyboard,
              maxLength: widget.maxLength,
              textInputAction: widget.action,
              onSubmitted: widget.onSubmit,
              textAlignVertical: TextAlignVertical.center,
              style: W.t(13),
              cursorColor: W.pink600,
              decoration: InputDecoration(
                counterText: '',
                isDense: true,
                filled: true,
                fillColor: fokus ? Colors.white : W.pink50,
                hintText: widget.hint,
                hintStyle: W.t(13, color: const Color(0xFFB59BA9)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                suffixIcon: widget.suffix,
                enabledBorder: garis(W.line),
                disabledBorder: garis(W.line),
                focusedBorder: garis(W.pink500),
                border: garis(W.line),
              ),
            ),
          ),
          if (widget.error != null && widget.error!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(widget.error!, style: W.t(11.5, color: W.danger)),
            ),
        ],
      ),
    );
  }
}

// ───────────────────────── Radio (.radio) ─────────────────────────

/// Baris pilihan bulat seperti `.radio` di web: lingkaran 18px, tepi #B9A2AF, aktif pink.
class WRadio extends StatelessWidget {
  final Widget label;
  final bool on;
  final VoidCallback onTap;
  const WRadio({super.key, required this.label, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: on ? W.pink600 : const Color(0xFFB9A2AF), width: 1.5),
              ),
              alignment: Alignment.center,
              child: on
                  ? Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                          color: W.pink600, shape: BoxShape.circle))
                  : null,
            ),
            const SizedBox(width: 10),
            Expanded(child: label),
          ]),
        ),
      );
}

/// Latar `body` web: dua gradasi radial pink di atas #FFFBFD.
class WLatar extends StatelessWidget {
  const WLatar({super.key});

  @override
  Widget build(BuildContext context) => Stack(children: [
        Container(color: W.body),
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(1.0, -1.15),
              radius: 1.25,
              colors: [W.pink100, Color(0x00FCE3EF)],
              stops: [0.0, 0.6],
            ),
          ),
        ),
        Container(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(-1.15, -0.3),
              radius: 1.0,
              colors: [W.pink50, Color(0x00FFF5FA)],
              stops: [0.0, 0.6],
            ),
          ),
        ),
      ]);
}

