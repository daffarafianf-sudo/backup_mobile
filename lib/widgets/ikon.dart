import 'package:flutter/material.dart';

/// Ikon garis yang sama persis dengan web (`resources/views/components/ikon.blade.php`):
/// kanvas 24x24, stroke 2, ujung & sambungan bulat, tanpa isi.
///
/// Path SVG yang sama dipakai di sini, sehingga bentuknya identik dengan web.
class Ikon extends StatelessWidget {
  final String n;
  final double size;
  final Color? color;
  final double stroke;

  const Ikon(this.n, {super.key, this.size = 20, this.color, this.stroke = 2});

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color ?? const Color(0xFF3B2330);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _IkonPainter(n, c, stroke)),
    );
  }
}

/// Lingkaran sebagai path (dua busur), setara `<circle cx cy r>`.
String _lingkaran(double cx, double cy, double r) =>
    'M${cx - r} ${cy}a$r $r 0 1 0 ${r * 2} 0a$r $r 0 1 0 ${-r * 2} 0';

/// Setiap ikon = daftar (path, lebar garis). Lebar garis null = bawaan.
final Map<String, List<(String, double?)>> _ikon = {
  'home': [
    ('M3 11l9-7.5 9 7.5', null),
    ('M5 10v10h5v-6h4v6h5V10', null),
  ],
  'cart': [
    (_lingkaran(9, 20, 1.4), null),
    (_lingkaran(18, 20, 1.4), null),
    ('M2 3h3l2.6 12.2a1 1 0 0 0 1 .8h8.8a1 1 0 0 0 1-.8L20 7H6', null),
  ],
  'bag': [
    ('M5 8h14l-1.2 11a2 2 0 0 1-2 1.8H8.2a2 2 0 0 1-2-1.8L5 8z', null),
    ('M9 8V6.5a3 3 0 0 1 6 0V8', null),
  ],
  'order': [
    ('M6 3h12v18l-3-2-3 2-3-2-3 2V3z', null),
    ('M9.5 8h5M9.5 12h5', null),
  ],
  'user': [
    (_lingkaran(12, 12, 9), null),
    (_lingkaran(12, 10, 3), null),
    ('M6.2 18.2c1.2-2 3.2-3.2 5.8-3.2s4.6 1.2 5.8 3.2', null),
  ],
  'logout': [
    ('M9 4H5a1 1 0 0 0-1 1v14a1 1 0 0 0 1 1h4', null),
    ('M16 8l4 4-4 4M20 12H9', null),
  ],
  'search': [
    (_lingkaran(11, 11, 7), null),
    ('M20 20l-3.5-3.5', null),
  ],
  'filter': [
    ('M4 7h10M18 7h2M4 17h2M10 17h10', null),
    (_lingkaran(16, 7, 2), null),
    (_lingkaran(8, 17, 2), null),
  ],
  'close': [('M6 6l12 12M18 6L6 18', null)],
  'back': [('M15 5l-7 7 7 7', null)],
  'plus': [('M12 5v14M5 12h14', null)],
  'minus': [('M5 12h14', null)],
  'trash': [('M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3', null)],
  'wa': [
    ('M21 11.5a8.5 8.5 0 0 1-12.6 7.4L3 20.5l1.7-5.2A8.5 8.5 0 1 1 21 11.5z', null),
    ('M9 9.5c.3 2.4 2.6 4.7 5.5 5.5l1.3-1.3-2-1-.9.7c-.8-.3-1.7-1.2-2-2l.7-.9-1-2z', null),
  ],
  // Ikon bawaan widget chatbot web (partials/chatbot.blade.php)
  'chat': [
    ('M21 11.5a8.5 8.5 0 0 1-12.4 7.55L3 20.5l1.5-4.9A8.5 8.5 0 1 1 21 11.5z', null),
    ('M8.5 11.5h.01M12 11.5h.01M15.5 11.5h.01', 2.6),
  ],
  'reset': [
    ('M4 12a8 8 0 1 0 2.6-5.9', null),
    ('M4 4v4.5h4.5', null),
  ],
  'send': [
    ('M5 12h14', null),
    ('M13 6l6 6-6 6', null),
  ],
};

class _IkonPainter extends CustomPainter {
  final String n;
  final Color color;
  final double stroke;
  _IkonPainter(this.n, this.color, this.stroke);

  static final Map<String, Path> _cache = {};

  @override
  void paint(Canvas canvas, Size size) {
    final daftar = _ikon[n];
    if (daftar == null) return;
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    for (final e in daftar) {
      final path = _cache.putIfAbsent(e.$1, () => parseSvgPath(e.$1));
      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = e.$2 ?? stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IkonPainter old) =>
      old.n != n || old.color != color || old.stroke != stroke;
}

final RegExp _token = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)');

/// Pengurai path SVG secukupnya (M L H V C A Z, absolut & relatif) untuk ikon di atas.
Path parseSvgPath(String d) {
  final t = _token.allMatches(d).map((m) => m.group(0)!).toList();
  final p = Path();
  var i = 0;
  var cmd = '';
  double x = 0, y = 0, sx = 0, sy = 0;

  bool isCmd(String s) => RegExp(r'^[A-Za-z]$').hasMatch(s);
  double num() => double.parse(t[i++]);

  while (i < t.length) {
    if (isCmd(t[i])) cmd = t[i++];
    switch (cmd) {
      case 'M':
        x = num();
        y = num();
        p.moveTo(x, y);
        sx = x;
        sy = y;
        cmd = 'L';
        break;
      case 'm':
        x += num();
        y += num();
        p.moveTo(x, y);
        sx = x;
        sy = y;
        cmd = 'l';
        break;
      case 'L':
        x = num();
        y = num();
        p.lineTo(x, y);
        break;
      case 'l':
        x += num();
        y += num();
        p.lineTo(x, y);
        break;
      case 'H':
        x = num();
        p.lineTo(x, y);
        break;
      case 'h':
        x += num();
        p.lineTo(x, y);
        break;
      case 'V':
        y = num();
        p.lineTo(x, y);
        break;
      case 'v':
        y += num();
        p.lineTo(x, y);
        break;
      case 'C':
        final c1x = num(), c1y = num(), c2x = num(), c2y = num();
        x = num();
        y = num();
        p.cubicTo(c1x, c1y, c2x, c2y, x, y);
        break;
      case 'c':
        final c1x = x + num(), c1y = y + num(), c2x = x + num(), c2y = y + num();
        final ex = x + num(), ey = y + num();
        p.cubicTo(c1x, c1y, c2x, c2y, ex, ey);
        x = ex;
        y = ey;
        break;
      case 'A':
      case 'a':
        final rx = num(), ry = num(), rot = num();
        final large = num() != 0, sweep = num() != 0;
        final ex = cmd == 'a' ? x + num() : num();
        final ey = cmd == 'a' ? y + num() : num();
        p.arcToPoint(Offset(ex, ey),
            radius: Radius.elliptical(rx, ry),
            rotation: rot,
            largeArc: large,
            clockwise: sweep);
        x = ex;
        y = ey;
        break;
      case 'Z':
      case 'z':
        p.close();
        x = sx;
        y = sy;
        break;
      default:
        i++; // perintah tak dikenal: lewati agar tidak berputar selamanya
    }
  }
  return p;
}
