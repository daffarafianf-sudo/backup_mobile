import '../utils/fmt.dart';

/// Agregat penjualan per hari (dihitung dari data riwayat API).
class DayStat {
  final int i, dow, day, month;
  final double on, off, cnt;
  const DayStat(this.i, this.dow, this.day, this.month, this.on, this.off, this.cnt);
  double get total => on + off;
  String get label => '$day ${kMon[month]}';
}
