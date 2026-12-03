import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/pal.dart';
import '../utils/fmt.dart';

class DonutItem {
  final String name, display;
  final double value;
  final Color color;
  const DonutItem(this.name, this.value, this.display, this.color);
}

/// Donat interaktif + legenda. Ketuk segmen atau baris legenda untuk menyorot.
class DonutWithLegend extends StatefulWidget {
  final List<DonutItem> items;
  final String defaultTitle, defaultValue, defaultSub;
  final bool showPercent;
  const DonutWithLegend({
    super.key,
    required this.items,
    required this.defaultTitle,
    required this.defaultValue,
    required this.defaultSub,
    this.showPercent = true,
  });

  @override
  State<DonutWithLegend> createState() => _DonutWithLegendState();
}

class _DonutWithLegendState extends State<DonutWithLegend> {
  int? _sel;

  double get _total {
    var s = 0.0;
    for (final i in widget.items) {
      s += i.value;
    }
    return s == 0 ? 1 : s;
  }

  void _tap(Offset local, double size) {
    final c = Offset(size / 2, size / 2);
    final d = local - c;
    final r = d.distance;
    if (r < size * .22 || r > size * .5) {
      setState(() => _sel = null);
      return;
    }
    var a = math.atan2(d.dy, d.dx) + math.pi / 2; // mulai dari atas
    if (a < 0) a += 2 * math.pi;
    final frac = a / (2 * math.pi);
    var cum = 0.0;
    for (var i = 0; i < widget.items.length; i++) {
      cum += widget.items[i].value / _total;
      if (frac <= cum) {
        setState(() => _sel = _sel == i ? null : i);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    const size = 190.0;
    final sel = (_sel != null && _sel! < widget.items.length) ? widget.items[_sel!] : null;
    return Column(children: [
      GestureDetector(
        onTapDown: (d) => _tap(d.localPosition, size),
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(alignment: Alignment.center, children: [
            TweenAnimationBuilder<double>(
              key: ValueKey(widget.items.map((e) => e.value).join(',')),
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => CustomPaint(size: const Size(size, size), painter: _DonutPainter(widget.items, _total, _sel, v, p)),
            ),
            IgnorePointer(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text((sel?.name ?? widget.defaultTitle).toUpperCase(), style: Fx.label(p.muted)),
                const SizedBox(height: 2),
                Text(sel?.display ?? widget.defaultValue, style: Fx.disp(22, color: p.ink)),
                const SizedBox(height: 2),
                Text(sel != null ? '${dec(sel.value / _total * 100, 1)}% dari total' : widget.defaultSub, style: Fx.body(11, color: p.muted)),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 14),
      for (var i = 0; i < widget.items.length; i++)
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _sel = _sel == i ? null : i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: _sel == i ? p.accs : Colors.transparent, borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: widget.items[i].color, borderRadius: BorderRadius.circular(3))),
              const SizedBox(width: 9),
              Expanded(child: Text(widget.items[i].name, style: Fx.body(12.5, w: FontWeight.w600, color: p.ink))),
              Text(widget.items[i].display, style: Fx.body(12.5, w: FontWeight.w800, color: p.ink)),
              if (widget.showPercent) SizedBox(width: 48, child: Text('${dec(widget.items[i].value / _total * 100, 1)}%', textAlign: TextAlign.right, style: Fx.body(11.5, color: p.muted))),
            ]),
          ),
        ),
    ]);
  }
}

class _DonutPainter extends CustomPainter {
  final List<DonutItem> items;
  final double total, anim;
  final int? sel;
  final Pal p;
  _DonutPainter(this.items, this.total, this.sel, this.anim, this.p);

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    const r = 70.0 * 190 / 180;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(c, r, Paint()..color = p.chip..style = PaintingStyle.stroke..strokeWidth = 23);
    var start = -math.pi / 2;
    for (var i = 0; i < items.length; i++) {
      final sweepFull = items[i].value / total * 2 * math.pi;
      final gap = items.length > 1 ? 0.035 : 0.0;
      final sweep = math.max(0.01, (sweepFull - gap) * anim);
      final active = sel == i;
      canvas.drawArc(
        rect,
        start + gap / 2,
        sweep,
        false,
        Paint()
          ..color = items[i].color.withOpacity(sel == null || active ? 1 : .35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = active ? 29 : 23
          ..strokeCap = StrokeCap.butt,
      );
      start += sweepFull * anim;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) => true;
}
