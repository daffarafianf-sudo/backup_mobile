import 'package:flutter/material.dart';

import '../theme/pal.dart';

/// Bar navigasi bawah bergaya Hayki, dipakai shell pembeli & karyawan.
class BottomTabs extends StatelessWidget {
  final List<String> labels;
  final List<IconData> icons;
  final int index;
  final ValueChanged<int> onTap;

  /// Angka lencana per indeks tab (0/tidak ada = tanpa lencana).
  final Map<int, int> badges;

  const BottomTabs({
    super.key,
    required this.labels,
    required this.icons,
    required this.index,
    required this.onTap,
    this.badges = const {},
  });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.line)),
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
            children: List.generate(labels.length, (i) {
              final active = i == index;
              final badge = badges[i] ?? 0;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => onTap(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Stack(clipBehavior: Clip.none, children: [
                        Icon(icons[i],
                            size: 23, color: active ? p.accd : p.muted),
                        if (badge > 0)
                          Positioned(
                            right: -9,
                            top: -5,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1),
                              decoration: BoxDecoration(
                                color: p.bad,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(badge > 99 ? '99+' : '$badge',
                                  style: Fx.body(9,
                                      w: FontWeight.w800,
                                      color: Colors.white)),
                            ),
                          ),
                      ]),
                      const SizedBox(height: 3),
                      Text(labels[i],
                          style: Fx.body(10,
                              w: FontWeight.w700,
                              color: active ? p.accd : p.muted)),
                      const SizedBox(height: 3),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: active ? 18 : 0,
                        height: 3,
                        decoration: BoxDecoration(
                          color: p.acc,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ]),
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
