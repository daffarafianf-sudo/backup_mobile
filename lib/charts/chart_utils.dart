import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/pal.dart';

/// Kurva monoton (cubic Hermite) agar tidak "overshoot" antar titik.
Path monoPath(List<Offset> pts) {
  final path = Path();
  final n = pts.length;
  if (n == 0) return path;
  path.moveTo(pts[0].dx, pts[0].dy);
  if (n == 1) return path;
  final dx = List<double>.filled(n - 1, 0);
  final m = List<double>.filled(n - 1, 0);
  for (var i = 0; i < n - 1; i++) {
    dx[i] = pts[i + 1].dx - pts[i].dx;
    m[i] = dx[i] == 0 ? 0 : (pts[i + 1].dy - pts[i].dy) / dx[i];
  }
  final t = List<double>.filled(n, 0);
  t[0] = m[0];
  t[n - 1] = m[n - 2];
  for (var i = 1; i < n - 1; i++) {
    t[i] = (m[i - 1] * m[i] <= 0) ? 0 : (m[i - 1] + m[i]) / 2;
  }
  for (var i = 0; i < n - 1; i++) {
    if (m[i] == 0) {
      t[i] = 0;
      t[i + 1] = 0;
    } else {
      final a = t[i] / m[i], b = t[i + 1] / m[i];
      final q = a * a + b * b;
      if (q > 9) {
        final k = 3 / math.sqrt(q);
        t[i] = k * a * m[i];
        t[i + 1] = k * b * m[i];
      }
    }
  }
  for (var i = 0; i < n - 1; i++) {
    final h = dx[i] / 3;
    path.cubicTo(pts[i].dx + h, pts[i].dy + t[i] * h, pts[i + 1].dx - h, pts[i + 1].dy - t[i + 1] * h, pts[i + 1].dx, pts[i + 1].dy);
  }
  return path;
}

class TipRow {
  final Color color;
  final String name, value;
  const TipRow(this.color, this.name, this.value);
}

TextPainter tp(String s, TextStyle st, {TextAlign align = TextAlign.left, double maxW = double.infinity}) {
  final p = TextPainter(text: TextSpan(text: s, style: st), textDirection: TextDirection.ltr, textAlign: align, maxLines: 1, ellipsis: '…');
  p.layout(maxWidth: maxW);
  return p;
}

/// Menggambar tooltip (judul, baris berwarna, total opsional) di dekat [anchor].
void paintTooltip(Canvas canvas, Size bounds, Offset anchor, String title, List<TipRow> rows, Pal p,
    {String? totalLabel, String? totalValue, double top = 4}) {
  final titleSt = Fx.body(11, w: FontWeight.w600, color: p.muted);
  final nameSt = Fx.body(12, w: FontWeight.w500, color: p.ink);
  final valSt = Fx.body(12, w: FontWeight.w800, color: p.ink);
  final tt = tp(title, titleSt);
  var w = tt.width;
  final names = <TextPainter>[], vals = <TextPainter>[];
  for (final r in rows) {
    final a = tp(r.name, nameSt), b = tp(r.value, valSt);
    names.add(a);
    vals.add(b);
    w = math.max(w, 22 + a.width + 16 + b.width);
  }
  TextPainter? tl, tv;
  if (totalLabel != null) {
    tl = tp(totalLabel, valSt);
    tv = tp(totalValue ?? '', valSt);
    w = math.max(w, tl.width + 16 + tv.width);
  }
  const pad = 12.0, rowH = 20.0;
  final bw = w + pad * 2;
  final bh = pad + tt.height + 6 + rows.length * rowH + (tl != null ? 10 : 0) + pad - 2;
  var x = anchor.dx + 14;
  if (x + bw > bounds.width - 2) x = anchor.dx - 14 - bw;
  x = x.clamp(2.0, math.max(2.0, bounds.width - bw - 2)).toDouble();
  final rect = RRect.fromRectAndRadius(Rect.fromLTWH(x, top, bw, bh), const Radius.circular(14));
  canvas.drawShadow(Path()..addRRect(rect), Colors.black.withOpacity(p.dark ? .8 : .45), 14, true);
  canvas.drawRRect(rect, Paint()..color = p.surface);
  canvas.drawRRect(rect, Paint()..color = p.line..style = PaintingStyle.stroke..strokeWidth = 1);
  var y = top + pad;
  tt.paint(canvas, Offset(x + pad, y));
  y += tt.height + 6;
  for (var i = 0; i < rows.length; i++) {
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x + pad, y + rowH / 2 - 1.5, 14, 3), const Radius.circular(2)), Paint()..color = rows[i].color);
    names[i].paint(canvas, Offset(x + pad + 22, y + (rowH - names[i].height) / 2));
    vals[i].paint(canvas, Offset(x + bw - pad - vals[i].width, y + (rowH - vals[i].height) / 2));
    y += rowH;
  }
  if (tl != null && tv != null) {
    y += 4;
    canvas.drawLine(Offset(x + pad, y), Offset(x + bw - pad, y), Paint()..color = p.line);
    y += 6;
    tl.paint(canvas, Offset(x + pad, y));
    tv.paint(canvas, Offset(x + bw - pad - tv.width, y));
  }
}

/// Garis grid + label sumbu Y (4 interval).
void paintYAxis(Canvas canvas, Rect plot, double step, double maxV, Pal p, String Function(double) fmt) {
  final grid = Paint()..color = p.line..strokeWidth = 1;
  for (var i = 0; i <= 4; i++) {
    final y = plot.top + plot.height * i / 4;
    canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), grid);
    final t = tp(fmt(maxV - step * i), Fx.body(10.5, color: p.muted), align: TextAlign.right);
    t.paint(canvas, Offset(plot.left - 8 - t.width, y - t.height / 2));
  }
}
