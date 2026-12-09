import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../core/nav.dart';
import '../theme/app_theme.dart';

import 'customer_screen.dart';
import 'dashboard_screen.dart';
import 'keuangan_screen.dart';
import 'laporan_screen.dart';
import 'promo_screen.dart';
import 'riwayat_screen.dart';
import 'stok_screen.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int currentIndex = 0;

  static const _titles = ['Beranda', 'Riwayat', 'Keuangan', 'Stok', 'Laporan'];
  static const _icons = [
    Icons.home_rounded,
    Icons.history_rounded,
    Icons.account_balance_wallet_rounded,
    Icons.inventory_2_rounded,
    Icons.bar_chart_rounded,
  ];

  Future<void> _logout() => logout();

  void _openPromo() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: AppColors.bg,
          appBar: AppBar(
            title: const Text('Promo'),
            backgroundColor: AppColors.bg,
          ),
          body: const PromoScreen(),
        ),
      ),
    );
  }

  void _openCustomer() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const CustomerScreen()),
    );
  }

  Widget _body() {
    switch (currentIndex) {
      case 0:
        return DashboardScreen(
            onNavigate: (i) => setState(() => currentIndex = i));
      case 1:
        return const RiwayatScreen();
      case 2:
        return const KeuanganScreen();
      case 3:
        return const StokScreen();
      default:
        return const LaporanScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: AppColors.goldGradient,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.accent.withOpacity(0.4),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Center(
                child: Text('H',
                    style: GoogleFonts.fraunces(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Colors.white)),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              _titles[currentIndex],
              style: GoogleFonts.fraunces(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Customer',
            icon: const Icon(Icons.groups_rounded,
                color: AppColors.textSecondary, size: 23),
            onPressed: _openCustomer,
          ),
          IconButton(
            tooltip: 'Promo',
            icon: const Icon(Icons.local_offer_outlined,
                color: AppColors.textSecondary, size: 22),
            onPressed: _openPromo,
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout_rounded,
                color: AppColors.textSecondary, size: 20),
            onPressed: _logout,
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: KeyedSubtree(key: ValueKey(currentIndex), child: _body()),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          border: const Border(top: BorderSide(color: AppColors.border)),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF3C1428).withOpacity(0.06),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 6, 4),
            child: Row(
              children: List.generate(_titles.length, (i) {
                final active = i == currentIndex;
                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => setState(() => currentIndex = i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AnimatedScale(
                            scale: active ? 1.15 : 1,
                            duration: const Duration(milliseconds: 220),
                            child: Icon(_icons[i],
                                size: 23,
                                color: active
                                    ? AppColors.accentDark
                                    : AppColors.textMuted),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _titles[i],
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: active
                                  ? AppColors.accentDark
                                  : AppColors.textMuted,
                            ),
                          ),
                          const SizedBox(height: 3),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 220),
                            width: active ? 18 : 0,
                            height: 3,
                            decoration: BoxDecoration(
                              color: AppColors.accent,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
