import 'dart:ui' show FontFeature;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Palet warna Hayki — aksen utama #DE6495.
class Pal {
  final bool dark;
  final Color bg, surface, soft, ink, ink2, muted, line, acc, accd, accs, chip;
  final Color c1, c2, c3, c4, c5, c0;
  final Color ok, okb, warn, warnb, bad, badb, scrim;

  /// Warna latar bar atas & kartu produk (pink web), dan warna kartu umum.
  final Color brand, card;

  const Pal({
    required this.dark,
    required this.bg,
    required this.surface,
    required this.soft,
    required this.ink,
    required this.ink2,
    required this.muted,
    required this.line,
    required this.acc,
    required this.accd,
    required this.accs,
    required this.chip,
    required this.c1,
    required this.c2,
    required this.c3,
    required this.c4,
    required this.c5,
    required this.c0,
    required this.ok,
    required this.okb,
    required this.warn,
    required this.warnb,
    required this.bad,
    required this.badb,
    required this.scrim,
    required this.brand,
    required this.card,
  });

  static const Color pink = Color(0xFFDE6495);

  static const Pal light = Pal(
    dark: false,
    bg: Color(0xFFFCF6F9),
    surface: Color(0xFFFFFFFF),
    soft: Color(0xFFFEF9FB),
    ink: Color(0xFF201318),
    ink2: Color(0xFF4D3A43),
    muted: Color(0xFF7A6670),
    line: Color(0xFFF1E3EA),
    acc: pink,
    accd: Color(0xFFB02F6C),
    accs: Color(0x21DE6495),
    chip: Color(0xFFF9E9F0),
    c1: pink,
    c2: Color(0xFF2A78D6),
    c3: Color(0xFFEDA100),
    c4: Color(0xFF1BAF7A),
    c5: Color(0xFF6250D6),
    c0: Color(0xFFA79CA2),
    ok: Color(0xFF17703F),
    okb: Color(0xFFE1F4E9),
    warn: Color(0xFF7A5200),
    warnb: Color(0xFFFDF0CC),
    bad: Color(0xFF9B1C1C),
    badb: Color(0xFFFBE1E1),
    scrim: Color(0x73201318),
    brand: Color(0xFFF9E9F0),
    card: Color(0xFFFFFFFF),
  );

  static const Pal darkP = Pal(
    dark: true,
    bg: Color(0xFF130C10),
    surface: Color(0xFF1C1318),
    soft: Color(0xFF22171D),
    ink: Color(0xFFF8EEF2),
    ink2: Color(0xFFD8C6CE),
    muted: Color(0xFFA8949D),
    line: Color(0xFF32232B),
    acc: pink,
    accd: Color(0xFFF08CB5),
    accs: Color(0x2EDE6495),
    chip: Color(0xFF2B1B23),
    c1: pink,
    c2: Color(0xFF3987E5),
    c3: Color(0xFFC98500),
    c4: Color(0xFF199E70),
    c5: Color(0xFF9085E9),
    c0: Color(0xFF7C6F76),
    ok: Color(0xFF6FD39A),
    okb: Color(0xFF15301F),
    warn: Color(0xFFF2C45A),
    warnb: Color(0xFF362A0C),
    bad: Color(0xFFFF9A9A),
    badb: Color(0xFF3A1717),
    scrim: Color(0x99000000),
    brand: Color(0xFF2B1B23),
    card: Color(0xFF1C1318),
  );


  /// Skin yang sedang aktif: 'pembeli' | 'karyawan' | 'pemilik'.
  /// Pembeli & karyawan meniru tampilan web (Poppins, pink); pemilik tetap tema lama.
  static String skin = 'pembeli';

  static bool get web => skin != 'pemilik';

  /// "Pink Mode" - public/css/pembeli.css
  static const Pal webPembeli = Pal(
    dark: false,
    bg: Color(0xFFFFFBFD),
    surface: Color(0xFFFFFFFF),
    soft: Color(0xFFFFF8EE),
    ink: Color(0xFF3B2330),
    ink2: Color(0xFF6B4B5B),
    muted: Color(0xFF8E7482),
    line: Color(0xFFF0DCE6),
    acc: Color(0xFFC93E83),
    accd: Color(0xFFB8327A),
    accs: Color(0xFFFCE3EF),
    chip: Color(0xFFFCE3EF),
    c1: Color(0xFFC93E83),
    c2: Color(0xFF2A78D6),
    c3: Color(0xFFEDA100),
    c4: Color(0xFF3E9B7A),
    c5: Color(0xFF6250D6),
    c0: Color(0xFFA79CA2),
    ok: Color(0xFF2B7A5E),
    okb: Color(0xFFE0F3EB),
    warn: Color(0xFF8A5A00),
    warnb: Color(0xFFFDF0CC),
    bad: Color(0xFFD6455D),
    badb: Color(0xFFFCE4E8),
    scrim: Color(0x733B2330),
    brand: Color(0xFFF9CAE1),
    card: Color(0xFFFFFFFF),
  );

  /// Skin karyawan - public/css/karyawan.css (putih, kartu pink, tombol slate)
  static const Pal webKaryawan = Pal(
    dark: false,
    bg: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    soft: Color(0xFFFFF0F7),
    ink: Color(0xFF111111),
    ink2: Color(0xFF3A3A3A),
    muted: Color(0xFF6B5A63),
    line: Color(0xFFEBC0D6),
    acc: Color(0xFF8AA9B9),
    accd: Color(0xFF4F7587),
    accs: Color(0xFFE3EDF2),
    chip: Color(0xFFFFF0F7),
    c1: Color(0xFFE0609A),
    c2: Color(0xFF3B9BE0),
    c3: Color(0xFFFF8C00),
    c4: Color(0xFF198754),
    c5: Color(0xFF6250D6),
    c0: Color(0xFFA79CA2),
    ok: Color(0xFF198754),
    okb: Color(0xFFDDF3E8),
    warn: Color(0xFF8A5A00),
    warnb: Color(0xFFFDF0CC),
    bad: Color(0xFFC0392B),
    badb: Color(0xFFFBE1E1),
    scrim: Color(0x73111111),
    brand: Color(0xFFFAC8E3),
    card: Color(0xFFFAC8E3),
  );

  static Pal of(BuildContext context) {
    if (skin == 'pembeli') return webPembeli;
    if (skin == 'karyawan') return webKaryawan;
    return Theme.of(context).brightness == Brightness.dark ? darkP : light;
  }

  List<BoxShadow> get shadow => dark
      ? const [BoxShadow(color: Color(0x59000000), blurRadius: 28, offset: Offset(0, 10))]
      : const [
          BoxShadow(color: Color(0x0A3C1428), blurRadius: 2, offset: Offset(0, 1)),
          BoxShadow(color: Color(0x123C1428), blurRadius: 26, offset: Offset(0, 10)),
        ];
}

/// Gaya teks.
class Fx {
  static const _tab = [FontFeature.tabularFigures()];

  static TextStyle body(double size, {FontWeight w = FontWeight.w500, Color? color, double? h, double? ls}) =>
      Pal.web
          ? GoogleFonts.poppins(fontSize: size, fontWeight: w, color: color, height: h, letterSpacing: ls)
          : GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: w,
        color: color,
        height: h,
        letterSpacing: ls,
        fontFeatures: _tab,
      );

  static TextStyle disp(double size, {Color? color, double ls = -0.4}) => Pal.web
      ? GoogleFonts.poppins(fontSize: size, fontWeight: FontWeight.w700, color: color, letterSpacing: 0, height: 1.2)
      : GoogleFonts.fraunces(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: ls,
        height: 1.1,
        fontFeatures: _tab,
      );

  static TextStyle label(Color color) => Pal.web
      ? GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: color,
        )
      : GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.9,
          color: color,
        );
}

