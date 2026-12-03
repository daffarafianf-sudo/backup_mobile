import 'package:flutter/material.dart';
import '../theme/pal.dart';
import '../utils/fmt.dart';
import '../widgets/common.dart';
import 'chart_utils.dart';

/// Peta panas jam ramai (hari × slot jam). Ketuk sel untuk detail.
class HeatMap extends StatefulWidget {
  /// Matriks 7 (Sen..Min) x 6 slot jam (09,11,13,15,17,19): jumlah transaksi.
  final List<List<int>> heat;
  const HeatMap({super.key, required this.heat});

  @override
  State<HeatMap> createState() => _HeatMapState();
}

class _HeatMapState extends State<HeatMap> {
  int? _r, _c;
  static const _cols = [9, 11, 13, 15, 17, 19];
  static const _dayIdx = [1, 2, 3, 4, 5, 6, 0]; // Sen..Min

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final h = widget.heat;
    var mn = 999, mx = 0, mr = 0, mc = 0;
    for (var r = 0; r < 7; r++) {
      for (var c = 0; c < 6; c++) {
        final v = h[r][c];
        if (v < mn) mn = v;
        if (v > mx) {
          mx = v;
          mr = r;
          mc = c;
        }
      }
    }
    String slot(int c) => '${_cols[c].toString().padLeft(2, '0')}.00–${(_cols[c] + 2).toString().padLeft(2, '0')}.00';
    final info = _r == null
        ? (mx == 0 ? 'Belum ada transaksi pada periode ini' : 'Puncak: ${kDowLong[_dayIdx[mr]]} ${slot(mc)} ($mx transaksi)')
        : '${kDowLong[_dayIdx[_r!]]} · ${slot(_c!)} · ${h[_r!][_c!]} transaksi';
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const SizedBox(width: 34),
        for (final c in _cols) Expanded(child: Center(child: Text(c.toString().padLeft(2, '0'), style: Fx.body(10.5, color: p.muted)))),
      ]),
      const SizedBox(height: 4),
      for (var r = 0; r < 7; r++)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(children: [
            SizedBox(width: 34, child: Text(kDowShort[_dayIdx[r]], style: Fx.body(10.5, w: FontWeight.w700, color: p.muted))),
            for (var c = 0; c < 6; c++)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    if (_r == r && _c == c) {
                      _r = null;
                      _c = null;
                    } else {
                      _r = r;
                      _c = c;
                    }
                  }),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: 300 + (r * 6 + c) * 12),
                    builder: (_, v, __) => Opacity(
                      opacity: v,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        height: 34,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: p.acc.withOpacity(.08 + .92 * (h[r][c] - mn) / (mx == mn ? 1 : (mx - mn))),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: (_r == r && _c == c) ? p.ink : Colors.transparent, width: 2),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      const SizedBox(height: 8),
      Row(children: [
        Text('Sepi', style: Fx.body(11, color: p.muted)),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
            height: 8,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(6), gradient: LinearGradient(colors: [p.acc.withOpacity(.08), p.acc])),
          ),
        ),
        const SizedBox(width: 8),
        Text('Ramai', style: Fx.body(11, color: p.muted)),
      ]),
      const SizedBox(height: 12),
      InfoBox(info, icon: Icons.schedule_rounded),
    ]);
  }
}

/// Garis mini untuk kartu KPI.
class Sparkline extends StatelessWidget {
  final List<double> values;
  final Color color;
  const Sparkline({super.key, required this.values, required this.color});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, t, __) => CustomPaint(size: const Size(double.infinity, 34), painter: _SparkPainter(values, color, t)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  final List<double> v;
  final Color color;
  final double t;
  _SparkPainter(this.v, this.color, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    var mn = v.first, mx = v.first;
    for (final x in v) {
      if (x < mn) mn = x;
      if (x > mx) mx = x;
    }
    final span = (mx - mn) == 0 ? 1.0 : (mx - mn);
    final pts = [for (var i = 0; i < v.length; i++) Offset(i / (v.length - 1) * size.width, size.height - 4 - (v[i] - mn) / span * (size.height - 8))];
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * t, size.height));
    final line = monoPath(pts);
    final area = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withOpacity(.25), color.withOpacity(0)]).createShader(Offset.zero & size));
    canvas.drawPath(line, Paint()..color = color..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SparkPainter o) => o.t != t || o.v != v;
}
