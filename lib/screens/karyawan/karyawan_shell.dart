import 'package:flutter/material.dart';

import '../../theme/pal.dart';
import '../../widgets/bottom_tabs.dart';
import '../../widgets/web_topbar.dart';
import 'k_dashboard_page.dart';
import 'k_kasir_page.dart';
import 'k_menu_page.dart';
import 'k_pesanan_page.dart';
import 'k_stok_page.dart';

/// Tampilan karyawan (skin karyawan web): Beranda, Pesanan, Kasir, Stok, Menu.
class KaryawanShell extends StatefulWidget {
  const KaryawanShell({super.key});

  @override
  State<KaryawanShell> createState() => _KaryawanShellState();
}

class _KaryawanShellState extends State<KaryawanShell> {
  static const _labels = ['Beranda', 'Pesanan', 'Kasir', 'Stok', 'Menu'];
  static const _icons = [
    Icons.dashboard_rounded,
    Icons.receipt_long_rounded,
    Icons.point_of_sale_rounded,
    Icons.inventory_2_rounded,
    Icons.menu_rounded,
  ];

  int _i = 0;

  @override
  void initState() {
    super.initState();
    Pal.skin = 'karyawan';
  }

  Widget _halaman() {
    switch (_i) {
      case 0:
        return KDashboardPage(onGoto: (i) => setState(() => _i = i));
      case 1:
        return const KPesananPage();
      case 2:
        return const KKasirPage();
      case 3:
        return const KStokPage();
      default:
        return const KMenuPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: Column(children: [
        WebTopBar(title: 'Kiki Hijab Shop  •  ${_labels[_i]}'),
        Expanded(child: KeyedSubtree(key: ValueKey(_i), child: _halaman())),
      ]),
      bottomNavigationBar: BottomTabs(
        labels: _labels,
        icons: _icons,
        index: _i,
        onTap: (i) => setState(() => _i = i),
      ),
    );
  }
}
