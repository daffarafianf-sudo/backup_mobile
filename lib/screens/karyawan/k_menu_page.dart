import 'package:flutter/material.dart';

import '../../core/nav.dart';
import '../../core/session.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';
import '../shared/profil_screen.dart';
import 'k_produk_page.dart';
import 'k_promo_page.dart';
import 'k_stok_page.dart';

class KMenuPage extends StatelessWidget {
  const KMenuPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget tile(IconData icon, String judul, String sub, VoidCallback onTap,
        {Color? warna}) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: HCard(
          onTap: onTap,
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: p.accs,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: warna ?? p.accd),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(judul, style: Fx.body(14.5, w: FontWeight.w800, color: warna ?? p.ink)),
                Text(sub, style: Fx.body(12, color: p.muted)),
              ]),
            ),
            Icon(Icons.chevron_right_rounded, color: p.muted),
          ]),
        ),
      );
    }

    void buka(Widget w) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => w));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        Text(Session.nama.isEmpty ? 'Karyawan' : Session.nama,
            style: Fx.disp(22, color: p.ink)),
        const SizedBox(height: 14),
        tile(Icons.inventory_rounded, 'Produk', 'Tambah, ubah, hapus produk & varian',
            () => buka(const KProdukPage())),
        tile(Icons.local_offer_rounded, 'Promo', 'Ajukan promo untuk disetujui pemilik',
            () => buka(const KPromoPage())),
        tile(Icons.history_rounded, 'Riwayat Stok', 'Catatan stok masuk & keluar',
            () => buka(const KRiwayatStokPage())),
        tile(Icons.person_rounded, 'Profil', 'Data akun & ganti password',
            () => buka(const ProfilScreen())),
        tile(Icons.logout_rounded, 'Keluar', 'Keluar dari akun ini', () async {
          if (await confirmDialog(context, 'Keluar', 'Keluar dari akun ini?',
              yes: 'Keluar', danger: true)) {
            await logout();
          }
        }, warna: p.bad),
      ],
    );
  }
}
