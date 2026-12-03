import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/pal.dart';
import '../utils/fmt.dart';
import 'chart_utils.dart';

class BarSeries {
  final String name;
  final Color color;
  const BarSeries(this.name, this.color);
}

class BarGroup {
  final String label, title;
  final List<double> values; // sejajar dengan series yang ditampilkan
  const BarGroup(this.label, this.title, this.values);
}

/// Diagram batang berkelompok. Ketuk atau geser untuk melihat detail.
class GroupedBarChart extends StatefulWidget {
  final List<BarGroup> groups;
  final List<BarSeries> series;
  final int epoch;
  final double height;
  final String? footerLabel;
  final String Function(BarGroup)? footer;
  const GroupedBarChart({
    super.key,
    required this.groups,
    required this.series,
    required this.epoch,
    this.height = 250,
    this.footerLabel,
    this.footer,
  });

  @override
  State<GroupedBarChart> createState() => _GroupedBarChartState();
}

class _GroupedBarChartState extends State<GroupedBarChart> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  int? _sel;

  @override
  void didUpdateWidget(GroupedBarChart old) {
    super.didUpdateWidget(old);
    if (old.epoch != widget.epoch) {
      _sel = null;
      _c.forward(from: 0);
    }
    if (_sel != null && _sel! >= widget.groups.length) _sel = null;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _pick(double dx, double w) {
    const left = 46.0;
    final n = widget.groups.length;
    final fr = (dx - left) / (w - left - 6);
    if (fr < 0 || fr > 1) return;
    final i = (fr * n).floor().clamp(0, n - 1).toInt();
    if (i != _sel) setState(() => _sel = i);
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
            painter: _BarPainter(widget, _c.value, _sel, p),
          ),
        ),
      );
    });
  }
}

class _BarPainter extends CustomPainter {
  final GroupedBarChart w;
  final double t;
  final int? sel;
  final Pal p;
  _BarPainter(this.w, this.t, this.sel, this.p);

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTRB(46, 10, size.width - 6, size.height - 26);
    final n = w.groups.length, k = w.series.length;
    var mx = 0.0;
    for (final g in w.groups) {
      for (final v in g.values) {
        if (v > mx) mx = v;
      }
    }
    final sc = niceScale(mx, 4);
    paintYAxis(canvas, plot, sc[1], sc[0], p, axisLabel);
    final gw = plot.width / n;

    for (var i = 0; i < n; i++) {
      final cx = plot.left + gw * (i + .5);
      if (sel == i) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTRB(plot.left + gw * i + 1, plot.top, plot.left + gw * (i + 1) - 1, plot.bottom), const Radius.circular(10)),
            Paint()..color = p.accs);
      }
      final lt = tp(w.groups[i].label, Fx.body(10.5, color: p.muted));
      lt.paint(canvas, Offset(cx - lt.width / 2, plot.bottom + 8));

      final bw = math.min(26.0, (gw - 8) / k - 3);
      final total = bw * k + 3 * (k - 1);
      final prog = Curves.easeOutCubic.transform(((t * (1 + n * .08)) - i * .08).clamp(0.0, 1.0));
      for (var j = 0; j < k; j++) {
        final v = w.groups[i].values[j];
        final h = math.max(2.0, v / sc[0] * plot.height * prog);
        final x = cx - total / 2 + j * (bw + 3);
        canvas.drawRRect(
          RRect.fromRectAndCorners(Rect.fromLTWH(x, plot.bottom - h, bw, h), topLeft: const Radius.circular(4), topRight: const Radius.circular(4)),
          Paint()..color = w.series[j].color,
        );
      }
    }

    if (sel != null && sel! < n) {
      final g = w.groups[sel!];
      final cx = plot.left + gw * (sel! + .5);
      paintTooltip(
        canvas,
        size,
        Offset(cx, plot.top),
        g.title,
        [for (var j = 0; j < k; j++) TipRow(w.series[j].color, w.series[j].name, jt(g.values[j]))],
        p,
        totalLabel: w.footer != null ? w.footerLabel : null,
        totalValue: w.footer != null ? w.footer!(g) : null,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarPainter o) => true;
}
