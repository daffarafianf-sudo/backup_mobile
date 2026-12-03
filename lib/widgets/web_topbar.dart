import 'package:flutter/material.dart';

import '../theme/pal.dart';

/// Tombol bulat di bar atas (seperti .icon-btn di web), dengan lencana angka opsional.
class TopIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final int badge;
  final String? tooltip;
  const TopIcon(this.icon, this.onTap, {super.key, this.badge = 0, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Tooltip(
      message: tooltip ?? '',
      child: GestureDetector(
        onTap: onTap,
        child: Stack(clipBehavior: Clip.none, children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: p.soft, shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: p.ink),
          ),
          if (badge > 0)
            Positioned(
              right: -3,
              top: -3,
              child: Container(
                constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.acc,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: p.brand, width: 2),
                ),
                child: Text(badge > 99 ? '99+' : '$badge',
                    style: Fx.body(10, w: FontWeight.w600, color: Colors.white)),
              ),
            ),
        ]),
      ),
    );
  }
}

/// Logo toko bulat dengan cincin putih (seperti .brand__logo di web).
class LogoToko extends StatelessWidget {
  final double size;
  const LogoToko({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: const [
          BoxShadow(color: Color(0x59C93E83), blurRadius: 10, offset: Offset(0, 4)),
        ],
        border: Border.all(color: Colors.white, width: 3),
      ),
      child: ClipOval(
        child: Image.asset('assets/logo.png', fit: BoxFit.cover,
            errorBuilder: (c, e, s) => const Icon(Icons.storefront_rounded)),
      ),
    );
  }
}

/// Bar atas pink seperti `.topbar` di web: logo, kolom cari berbentuk pil
/// (pembeli) atau judul (karyawan), dan tombol aksi di kanan.
class WebTopBar extends StatefulWidget {
  final String? title;
  final bool cari;
  final String cariAwal;
  final ValueChanged<String>? onCari;
  final List<Widget> aksi;

  const WebTopBar({
    super.key,
    this.title,
    this.cari = false,
    this.cariAwal = '',
    this.onCari,
    this.aksi = const [],
  });

  @override
  State<WebTopBar> createState() => _WebTopBarState();
}

class _WebTopBarState extends State<WebTopBar> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.cariAwal);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.brand,
        boxShadow: const [
          BoxShadow(color: Color(0x26C93E83), blurRadius: 16, offset: Offset(0, 2)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(children: [
            const LogoToko(),
            const SizedBox(width: 10),
            Expanded(
              child: widget.cari
                  ? Container(
                      height: 40,
                      padding: const EdgeInsets.only(left: 16, right: 4),
                      decoration: BoxDecoration(
                        color: p.soft,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(children: [
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (v) => widget.onCari?.call(v.trim()),
                            style: Fx.body(13, color: p.ink),
                            decoration: InputDecoration.collapsed(
                              hintText: 'Cari produk...',
                              hintStyle: Fx.body(13, color: const Color(0xFFB59BA9)),
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.search_rounded, color: p.acc, size: 20),
                          onPressed: () => widget.onCari?.call(_ctrl.text.trim()),
                        ),
                      ]),
                    )
                  : Text(widget.title ?? 'Kiki Hijab Shop',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Fx.disp(17, color: p.ink)),
            ),
            for (final a in widget.aksi) ...[const SizedBox(width: 10), a],
          ]),
        ),
      ),
    );
  }
}
