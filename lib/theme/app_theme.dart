import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // ── Backgrounds ───────────────────────────────────────────────────────
  static const Color bg      = Color(0xFFFCF6F9); // soft blush white
  static const Color surface = Color(0xFFFFFFFF); // white
  static const Color card    = Color(0xFFFFFFFF); // white card
  static const Color cardAlt = Color(0xFFF9E9F0); // subtle pink chip

  // ── Pink Accents (DE6495) ─────────────────────────────────────────────
  static const Color accent      = Color(0xFFDE6495);
  static const Color accentLight = Color(0xFFF08CB5);
  static const Color accentDark  = Color(0xFFB02F6C);

  // ── Text ─────────────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF201318);
  static const Color textSecondary = Color(0xFF4D3A43);
  static const Color textMuted     = Color(0xFF7A6670);

  // ── Semantic ─────────────────────────────────────────────────────────
  static const Color success = Color(0xFF1BAF7A);
  static const Color danger  = Color(0xFFD64545);
  static const Color warning = Color(0xFFD99000);

  // ── Border ───────────────────────────────────────────────────────────
  static const Color border = Color(0xFFF1E3EA);

  // ── Gradients ────────────────────────────────────────────────────────
  /// (nama dipertahankan agar semua layar tetap memakainya) — kini gradien pink.
  static const LinearGradient goldGradient = LinearGradient(
    colors: [Color(0xFFE97AA8), Color(0xFFDE6495), Color(0xFFC94E83)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Gradien kartu utama (hero).
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFFF08CB5), Color(0xFFDE6495), Color(0xFFA82D68)],
    stops: [0, 0.45, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFFEF9FB)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient bgGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), Color(0xFFFEF9FB)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class AppShadows {
  static List<BoxShadow> get soft => [
        BoxShadow(
          color: const Color(0xFF3C1428).withOpacity(0.04),
          blurRadius: 2,
          offset: const Offset(0, 1),
        ),
        BoxShadow(
          color: const Color(0xFF3C1428).withOpacity(0.07),
          blurRadius: 26,
          offset: const Offset(0, 10),
        ),
      ];

  static List<BoxShadow> get pink => [
        BoxShadow(
          color: AppColors.accent.withOpacity(0.35),
          blurRadius: 36,
          offset: const Offset(0, 16),
        ),
      ];
}

/// Dekorasi lingkaran lembut untuk kartu hero (hanya tampilan).
class HeroOrbs extends StatelessWidget {
  final Widget child;
  final double radius;
  const HeroOrbs({super.key, required this.child, this.radius = 26});

  @override
  Widget build(BuildContext context) {
    Widget orb(double s) => Container(
          width: s,
          height: s,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.12),
          ),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        children: [
          Positioned(right: -70, top: -100, child: orb(260)),
          Positioned(left: 120, bottom: -90, child: orb(160)),
          child,
        ],
      ),
    );
  }
}

class AppTheme {
  static ThemeData get dark {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.bg,
      primaryColor: AppColors.accent,
      colorScheme: const ColorScheme.light(
        primary: AppColors.accent,
        secondary: AppColors.accentLight,
        surface: AppColors.surface,
        error: AppColors.danger,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(ThemeData.light().textTheme).copyWith(
        displayLarge: GoogleFonts.fraunces(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: GoogleFonts.fraunces(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
        titleLarge: GoogleFonts.plusJakartaSans(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w700,
        ),
        bodyMedium: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary),
        bodySmall: GoogleFonts.plusJakartaSans(color: AppColors.textMuted),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: GoogleFonts.fraunces(
          color: AppColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: AppColors.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFFEF9FB),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.accent, width: 1.6),
        ),
        labelStyle: GoogleFonts.plusJakartaSans(color: AppColors.textSecondary),
        hintStyle: GoogleFonts.plusJakartaSans(color: AppColors.textMuted),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            fontSize: 15,
            letterSpacing: 0.6,
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: AppColors.accent),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.surface,
        selectedItemColor: AppColors.accent,
        unselectedItemColor: AppColors.textMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
