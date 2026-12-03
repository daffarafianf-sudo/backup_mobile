import 'package:flutter/material.dart';
import '../models/day_stat.dart';
import '../theme/pal.dart';
import '../utils/fmt.dart';
import 'chart_utils.dart';

/// Grafik area/garis online vs offline. Geser atau ketuk untuk detail harian.
class TrendChart extends StatefulWidget {
  final List<DayStat> days;
  final Set<String> hide;
  final int epoch;
  final double height;
  const TrendChart({super.key, required this.days, required this.hide, required this.epoch, this.height = 270});

  @override
  State<TrendChart> createState() => _TrendChartState();
}

class _TrendChartState extends State<TrendChart> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  int? _hv;

  @override
  void didUpdateWidget(TrendChart old) {
    super.didUpdateWidget(old);
    if (old.epoch != widget.epoch) {
      _hv = null;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pick(double dx, double w) {
    const left = 46.0;
    final n = widget.days.length;
    final fr = ((dx - left) / (w - left - 6)).clamp(0.0, 1.0);
    final i = (fr * (n - 1)).round();
    if (i != _hv) setState(() => _hv = i);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _pick(d.localPosition.dx, w),
        onHorizontalDragStart: (d) => _pick(d.localPosition.dx, w),
        onHorizontalDragUpdate: (d) => _pick(d.localPosition.dx, w),
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            size: Size(w, widget.height),
            painter: _TrendPainter(widget.days, widget.hide, Curves.easeOutCubic.transform(_c.value), _hv, p),
          ),
        ),
      );
    });
  }
}

class _TrendPainter extends CustomPainter {
  final List<DayStat> days;
  final Set<String> hide;
  final double t;
  final int? hv;
  final Pal p;
  _TrendPainter(this.days, this.hide, this.t, this.hv, this.p);

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(46, 10, size.width - 6, size.height - 26);
    final series = <_S>[
      if (!hide.contains('on')) _S('on', 'Online', p.c1, (d) => d.on),
      if (!hide.contains('off')) _S('off', 'Offline', p.c2, (d) => d.off),
    ];
    var mx = 0.0;
    for (final d in days) {
      for (final s in series) {
        if (s.f(d) > mx) mx = s.f(d);
      }
    }
    final sc = niceScale(mx, 4);
    paintYAxis(canvas, plot, sc[1], sc[0], p, axisLabel);
    final n = days.length;
    double xAt(int i) => plot.left + plot.width * i / (n - 1);
    double yAt(double v) => plot.bottom - v / sc[0] * plot.height;

    // label X
    final nx = n <= 7 ? 7 : 6;
    for (var j = 0; j < nx; j++) {
      final i = (j * (n - 1) / (nx - 1)).round();
      final lt = tp(days[i].label, Fx.body(10.5, color: p.muted));
      var x = xAt(i) - lt.width / 2;
      if (j == 0) x = plot.left;
      if (j == nx - 1) x = plot.right - lt.width;
      lt.paint(canvas, Offset(x, plot.bottom + 8));
    }

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, plot.left + plot.width * t + 2, size.height));
    for (final s in series) {
      final pts = [for (var i = 0; i < n; i++) Offset(xAt(i), yAt(s.f(days[i])))];
      final line = monoPath(pts);
      final area = Path.from(line)
        ..lineTo(plot.right, plot.bottom)
        ..lineTo(plot.left, plot.bottom)
        ..close();
      canvas.drawPath(
          area,
          Paint()
            ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [s.color.withOpacity(.28), s.color.withOpacity(0)])
                .createShader(plot));
      canvas.drawPath(line, Paint()..color = s.color..style = PaintingStyle.stroke..strokeWidth = 2.2..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    }
    canvas.restore();

    if (hv != null && hv! < n) {
      final i = hv!, d = days[i], x = xAt(i);
      canvas.drawLine(Offset(x, plot.top), Offset(x, plot.bottom), Paint()..color = p.muted.withOpacity(.55)..strokeWidth = 1);
      for (final s in series) {
        final o = Offset(x, yAt(s.f(d)));
        canvas.drawCircle(o, 6.5, Paint()..color = p.surface);
        canvas.drawCircle(o, 4.5, Paint()..color = s.color);
      }
      var total = 0.0;
      for (final s in series) {
        total += s.f(d);
      }
      paintTooltip(canvas, size, Offset(x, plot.top), '${kDowLong[d.dow]}, ${d.label} 2026',
          [for (final s in series) TipRow(s.color, s.name, jt(s.f(d)))], p,
          totalLabel: 'Total', totalValue: jt(total));
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter o) => o.t != t || o.hv != hv || o.days != days || o.hide.length != hide.length || o.p != p || o.hide.join() != hide.join();
}

class _S {
  final String k, name;
  final Color color;
  final double Function(DayStat) f;
  _S(this.k, this.name, this.color, this.f);
}
