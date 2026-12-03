/// Format angka gaya Indonesia (titik ribuan, koma desimal).
String dig(num n) {
  final s = n.round().abs().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return (n < 0 ? '-' : '') + b.toString();
}

String dec(num x, int d) {
  var s = x.toStringAsFixed(d);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  return s.replaceAll('.', ',');
}

/// Ringkas: Rp3,5 jt / Rp120 rb / Rp1,2 M
String jt(num n) {
  final a = n.abs();
  final sign = n < 0 ? '-' : '';
  if (a >= 1e9) return '${sign}Rp${dec(a / 1e9, 2)} M';
  if (a >= 1e6) return '${sign}Rp${dec(a / 1e6, a >= 1e8 ? 0 : 1)} jt';
  if (a >= 1e3) return '${sign}Rp${dec(a / 1e3, 0)} rb';
  return '${sign}Rp${a.round()}';
}

/// Label sumbu: 2,5 jt / 500 rb
String axisLabel(num n) {
  if (n == 0) return '0';
  if (n >= 1e6) return '${dec(n / 1e6, 1)} jt';
  return '${dec(n / 1e3, 0)} rb';
}

String delta(double p) => '${p >= 0 ? '+' : '−'}${dec(p.abs(), 1)}%';

double pctChange(num a, num b) => b == 0 ? 0 : (a - b) / b * 100;

const List<String> kMon = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
const List<String> kDowShort = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
const List<String> kDowLong = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

/// Skala sumbu "cantik": mengembalikan [max, step] untuk n interval.
List<double> niceScale(double maxV, int n) {
  if (maxV <= 0) return [n.toDouble(), 1];
  final raw = maxV / n;
  var pw = 1.0;
  while (pw * 10 <= raw) {
    pw *= 10;
  }
  while (pw > raw) {
    pw /= 10;
  }
  var st = pw;
  for (final c in const [1.0, 2.0, 2.5, 5.0, 10.0]) {
    st = c * pw;
    if (st >= raw) break;
  }
  return [st * n, st];
}
