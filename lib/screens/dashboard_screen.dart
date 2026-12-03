import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../charts/donut_chart.dart';
import '../charts/heat_spark.dart';
import '../charts/trend_chart.dart';
import '../models/day_stat.dart';
import '../models/keuangan_model.dart';
import '../models/laporan_model.dart';
import '../models/riwayat_model.dart';
import '../models/stok_model.dart';
import '../services/api_service.dart';
import '../theme/pal.dart';
import '../utils/fmt.dart';
import '../utils/format.dart' show rupiah;
import '../widgets/common.dart';
import 'promo_screen.dart';

class DashboardScreen extends StatefulWidget {
  /// Dipanggil untuk pindah tab: 1 Riwayat, 2 Keuangan, 3 Stok, 4 Laporan
  final ValueChanged<int>? onNavigate;
  const DashboardScreen({super.key, this.onNavigate});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _loading = true;
  List<RiwayatItem> _riwayat = [];
  List<CashEntry> _manual = [];
  List<LaporanProduk> _produk = [];
  StokSummary? _stok;

  int _range = 7; // 7 | 30 | 90 hari
  int _epoch = 0;
  int? _prod;
  final Set<String> _hide = {};
  bool _table = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<String> _token() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token') ?? '';
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final token = await _token();
    try {
      _manual = await KeuanganService.loadManual();
    } catch (_) {
      _manual = [];
    }

    try {
      final res = await ApiService.getRiwayat(token, tipe: 'semua');
      if (res['success'] == true) {
        _riwayat = (res['data'] as List<dynamic>)
            .map((e) => RiwayatItem.fromJson(e))
            .toList();
      }
    } catch (_) {}

    await _loadProduk(token);

    try {
      final res = await ApiService.getStok(token);
      if (res['success'] == true) {
        _stok = StokSummary.fromJson(res['summary']);
      }
    } catch (_) {}

    if (mounted) setState(() => _loading = false);
  }

  Future<void> _loadProduk([String? tok]) async {
    final token = tok ?? await _token();
    final f = DateFormat('yyyy-MM-dd');
    final now = DateTime.now();
    try {
      final res = await ApiService.getLaporanProduk(
        token,
        dari: f.format(now.subtract(Duration(days: _range - 1))),
        sampai: f.format(now),
      );
      if (res['success'] == true) {
        _produk = (res['data'] as List<dynamic>)
            .map((e) => LaporanProduk.fromJson(e as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {}
  }

  Future<void> _setRange(int r) async {
    if (r == _range) return;
    setState(() {
      _range = r;
      _prod = null;
      _epoch++;
    });
    await _loadProduk();
    if (mounted) setState(() {});
  }

  // ── Agregasi dari data riwayat asli ──────────────────────────────────────
  DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  List<DayStat> _stats(int offsetDays, int len) {
    final today = _day(DateTime.now());
    final start = today.subtract(Duration(days: offsetDays + len - 1));
    final on = List<double>.filled(len, 0);
    final off = List<double>.filled(len, 0);
    final cnt = List<double>.filled(len, 0);
    for (final r in _riwayat) {
      if (!r.isPenjualan) continue;
      final i = _day(r.createdAt).difference(start).inDays;
      if (i < 0 || i >= len) continue;
      if (r.isOnline) {
        on[i] += r.total;
      } else {
        off[i] += r.total;
      }
      cnt[i] += 1;
    }
    return [
      for (var i = 0; i < len; i++)
        () {
          final d = start.add(Duration(days: i));
          return DayStat(i, d.weekday % 7, d.day, d.month - 1, on[i], off[i], cnt[i]);
        }()
    ];
  }

  double _sum(List<DayStat> l, double Function(DayStat) f) =>
      l.fold<double>(0, (a, b) => a + f(b));

  List<List<int>> _heat() {
    final h = List.generate(7, (_) => List<int>.filled(6, 0));
    final since = DateTime.now().subtract(const Duration(days: 30));
    for (final r in _riwayat) {
      if (!r.isPenjualan || r.createdAt.isBefore(since)) continue;
      final hr = r.createdAt.hour;
      if (hr < 9 || hr > 20) continue;
      h[r.createdAt.weekday - 1][((hr - 9) ~/ 2).clamp(0, 5)] += 1;
    }
    return h;
  }

  String _rangeLabel() => _range == 7 ? '7 hari' : _range == 30 ? '30 hari' : '3 bulan';

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final now = DateTime.now();
    final sl = _stats(0, _range);
    final pv = _stats(_range, _range);
    final rev = _sum(sl, (d) => d.total), revP = _sum(pv, (d) => d.total);
    final cnt = _sum(sl, (d) => d.cnt), cntP = _sum(pv, (d) => d.cnt);
    final avg = cnt == 0 ? 0.0 : rev / cnt;
    final avgP = cntP == 0 ? 0.0 : revP / cntP;
    final on = _sum(sl, (d) => d.on), off = _sum(sl, (d) => d.off);

    final start = _day(now).subtract(Duration(days: _range - 1));
    var keluar = 0.0, masukLain = 0.0;
    final keluarSpark = List<double>.filled(_range, 0);
    for (final m in _manual) {
      final i = _day(m.tanggal).difference(start).inDays;
      if (i < 0 || i >= _range) continue;
      if (m.masuk) {
        masukLain += m.jumlah;
      } else {
        keluar += m.jumlah;
        keluarSpark[i] += m.jumlah;
      }
    }

    List<double> spark(double Function(DayStat) f) {
      final step = (_range / 30).ceil();
      return [for (var i = 0; i < sl.length; i += step) f(sl[i])];
    }

    final kpis = [
      _Kpi('Pendapatan', jt(rev), pctChange(rev, revP), Icons.payments_outlined, spark((d) => d.total)),
      _Kpi('Transaksi', dig(cnt), pctChange(cnt, cntP), Icons.shopping_bag_outlined, spark((d) => d.cnt)),
      _Kpi('Rata-rata order', jt(avg), pctChange(avg, avgP), Icons.people_outline_rounded,
          spark((d) => d.cnt == 0 ? 0 : d.total / d.cnt)),
      _Kpi('Pengeluaran', jt(keluar), null, Icons.north_east_rounded, [
        for (var i = 0; i < keluarSpark.length; i += (_range / 30).ceil()) keluarSpark[i]
      ]),
    ];

    // kategori (dari laporan produk, sesuai periode)
    final palette = [p.c3, p.c4, p.c5, p.c2, p.c1, p.c0];
    final catMap = <String, double>{};
    for (final x in _produk) {
      final k = (x.kategori == null || x.kategori!.trim().isEmpty) ? 'Lainnya' : x.kategori!;
      catMap[k] = (catMap[k] ?? 0) + x.totalPendapatan;
    }
    final catKeys = catMap.keys.toList()..sort((a, b) => catMap[b]!.compareTo(catMap[a]!));
    final catColor = <String, Color>{
      for (var i = 0; i < catKeys.length; i++) catKeys[i]: palette[i % palette.length]
    };
    final catTotal = catMap.values.fold<double>(0, (a, b) => a + b);
    final cats = [
      for (final k in catKeys) DonutItem(k, catMap[k]!, jt(catMap[k]!), catColor[k]!)
    ];

    final top = ([..._produk]..sort((a, b) => b.totalPendapatan.compareTo(a.totalPendapatan)))
        .take(6)
        .toList();
    final topMax = top.isEmpty ? 1.0 : (top.first.totalPendapatan == 0 ? 1.0 : top.first.totalPendapatan);
    String topInfo() {
      if (_prod == null || _prod! >= top.length) return 'Ketuk produk untuk melihat detail.';
      final x = top[_prod!];
      final share = catTotal == 0 ? 0 : x.totalPendapatan / catTotal * 100;
      return '${x.namaProduk} · ${dig(x.totalTerjual)} pcs terjual · ${dec(share, 0)}% dari total · stok ${x.stokSekarang}';
    }

    final hour = now.hour;
    final greet = hour < 11 ? 'Selamat pagi' : hour < 15 ? 'Selamat siang' : hour < 18 ? 'Selamat sore' : 'Selamat malam';
    final sers = [('on', 'Online', p.c1), ('off', 'Offline', p.c2)];
    final recent = ([..._riwayat]..sort((a, b) => b.createdAt.compareTo(a.createdAt))).take(4).toList();
    final alertStok = (_stok?.stokHabis ?? 0) + (_stok?.hampirHabis ?? 0);

    return RefreshIndicator(
      color: Pal.pink,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          Reveal(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${kDowLong[now.weekday % 7]}, ${now.day} ${kMon[now.month - 1]} ${now.year}'.toUpperCase(), style: Fx.label(p.accd)),
              const SizedBox(height: 4),
              Text('$greet, Owner', style: Fx.disp(26, color: p.ink)),
              const SizedBox(height: 4),
              Text('Performa toko ${_rangeLabel()} terakhir', style: Fx.body(13, color: p.muted)),
            ]),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 1,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Seg(
                labels: const ['7 Hari', '30 Hari', '3 Bulan'],
                selected: _range == 7 ? 0 : _range == 30 ? 1 : 2,
                onChanged: (i) => _setRange(const [7, 30, 90][i]),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 2,
            child: _Hero(
              loading: _loading,
              rev: rev,
              delta: pctChange(rev, revP),
              rangeLabel: _rangeLabel(),
              cnt: cnt,
              avg: avg,
              on: on,
              off: off,
              masukLain: masukLain,
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 3,
            child: GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.12,
              children: [for (final k in kpis) _KpiCard(k)],
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 4,
            child: Row(children: [
              _QuickAction(icon: Icons.history_rounded, label: 'Riwayat', onTap: () => widget.onNavigate?.call(1)),
              _QuickAction(icon: Icons.account_balance_wallet_rounded, label: 'Keuangan', onTap: () => widget.onNavigate?.call(2)),
              _QuickAction(icon: Icons.inventory_2_rounded, label: 'Stok', badge: alertStok, onTap: () => widget.onNavigate?.call(3)),
              _QuickAction(
                icon: Icons.local_offer_rounded,
                label: 'Promo',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      backgroundColor: p.bg,
                      appBar: AppBar(title: const Text('Promo'), backgroundColor: p.bg),
                      body: const PromoScreen(),
                    ),
                  ),
                ),
              ),
            ]),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 5,
            child: HCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle('Tren pendapatan', sub: 'Online vs offline per hari · geser grafik untuk detail'),
                Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  for (final e in sers)
                    LegendChip(
                      label: e.$2,
                      color: e.$3,
                      off: _hide.contains(e.$1),
                      onTap: () => setState(() {
                        _hide.contains(e.$1) ? _hide.remove(e.$1) : _hide.add(e.$1);
                        _epoch++;
                      }),
                    ),
                  GestureDetector(
                    onTap: () => setState(() => _table = !_table),
                    child: Container(
                      height: 30,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(border: Border.all(color: p.line), borderRadius: BorderRadius.circular(99)),
                      child: Text(_table ? 'Lihat grafik' : 'Lihat tabel', style: Fx.body(12, w: FontWeight.w700, color: p.accd)),
                    ),
                  ),
                ]),
                const SizedBox(height: 14),
                if (_loading && _riwayat.isEmpty)
                  const SizedBox(height: 120, child: Center(child: CircularProgressIndicator(color: Pal.pink)))
                else if (rev == 0 && cnt == 0)
                  const InfoBox('Belum ada transaksi selesai pada periode ini.', icon: Icons.info_outline_rounded)
                else
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: _table
                        ? _TrendTable(key: const ValueKey('t'), days: sl)
                        : TrendChart(key: const ValueKey('c'), days: sl, hide: _hide, epoch: _epoch),
                  ),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 6,
            child: HCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionTitle('Kategori terlaris', sub: 'Porsi pendapatan ${_rangeLabel()}'),
                if (cats.isEmpty)
                  InfoBox(_loading ? 'Memuat...' : 'Belum ada data penjualan produk.')
                else
                  Center(child: DonutWithLegend(items: cats, defaultTitle: 'Total', defaultValue: jt(catTotal), defaultSub: _rangeLabel())),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 7,
            child: HCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionTitle('Produk terlaris', sub: 'Peringkat pendapatan · warna = kategori',
                    trailing: GestureDetector(
                      onTap: () => widget.onNavigate?.call(4),
                      child: Text('Lihat semua', style: Fx.body(12, w: FontWeight.w800, color: p.accd)),
                    )),
                if (top.isEmpty)
                  InfoBox(_loading ? 'Memuat...' : 'Belum ada data penjualan produk.')
                else ...[
                  for (var i = 0; i < top.length; i++)
                    HBarRow(
                      rank: i + 1,
                      index: i,
                      label: top[i].namaProduk,
                      value: jt(top[i].totalPendapatan),
                      fraction: top[i].totalPendapatan / topMax,
                      color: catColor[(top[i].kategori == null || top[i].kategori!.trim().isEmpty) ? 'Lainnya' : top[i].kategori!] ?? p.acc,
                      active: _prod == i,
                      onTap: () => setState(() => _prod = _prod == i ? null : i),
                    ),
                  const SizedBox(height: 10),
                  InfoBox(topInfo(), icon: Icons.info_outline_rounded),
                ],
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 8,
            child: HCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SectionTitle('Jam ramai toko', sub: 'Jumlah transaksi per slot · 30 hari terakhir'),
                HeatMap(heat: _heat()),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
            index: 9,
            child: HCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SectionTitle('Transaksi terbaru', sub: 'Aktivitas terakhir',
                    trailing: GestureDetector(
                      onTap: () => widget.onNavigate?.call(1),
                      child: Text('Lihat semua', style: Fx.body(12, w: FontWeight.w800, color: p.accd)),
                    )),
                if (recent.isEmpty)
                  InfoBox(_loading ? 'Memuat...' : 'Belum ada transaksi.')
                else
                  for (final t in recent) _TrxTile(t, onTap: () => widget.onNavigate?.call(1)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Kpi {
  final String label, value;
  final double? delta;
  final IconData icon;
  final List<double> spark;
  _Kpi(this.label, this.value, this.delta, this.icon, this.spark);
}

class _KpiCard extends StatelessWidget {
  final _Kpi k;
  const _KpiCard(this.k);

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final d = k.delta;
    final up = (d ?? 0) >= 0;
    return HCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(color: p.accs, borderRadius: BorderRadius.circular(10)),
              child: Icon(k.icon, size: 17, color: p.accd)),
          const Spacer(),
          if (d != null) ...[
            Icon(up ? Icons.trending_up_rounded : Icons.trending_down_rounded, size: 14, color: up ? p.ok : p.bad),
            const SizedBox(width: 3),
            Text(delta(d), style: Fx.body(11, w: FontWeight.w800, color: up ? p.ok : p.bad)),
          ],
        ]),
        const SizedBox(height: 8),
        Text(k.label.toUpperCase(), style: Fx.label(p.muted)),
        const SizedBox(height: 2),
        FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(k.value, style: Fx.disp(21, color: p.ink))),
        const Spacer(),
        Sparkline(values: k.spark, color: p.acc),
      ]),
    );
  }
}

class _Hero extends StatelessWidget {
  final bool loading;
  final double rev, delta, cnt, avg, on, off, masukLain;
  final String rangeLabel;
  const _Hero({
    required this.loading,
    required this.rev,
    required this.delta,
    required this.rangeLabel,
    required this.cnt,
    required this.avg,
    required this.on,
    required this.off,
    required this.masukLain,
  });

  @override
  Widget build(BuildContext context) {
    final onShare = rev == 0 ? 0.0 : (on / rev).clamp(0.0, 1.0);
    Widget stat(String l, String v) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(.16),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(.28))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l, style: Fx.body(10.5, color: Colors.white.withOpacity(.9))),
              const SizedBox(height: 2),
              FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: Fx.body(14.5, w: FontWeight.w800, color: Colors.white))),
            ]),
          ),
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
              center: Alignment.topLeft,
              radius: 1.6,
              colors: [Color(0xFFF08CB5), Color(0xFFDE6495), Color(0xFFA82D68)],
              stops: [0, .45, 1]),
          boxShadow: [BoxShadow(color: Color(0x59DE6495), blurRadius: 40, offset: Offset(0, 18))],
        ),
        child: Stack(children: [
          Positioned(right: -70, top: -100, child: _Orb(260)),
          Positioned(left: 140, bottom: -90, child: _Orb(160)),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(color: Colors.white.withOpacity(.22), borderRadius: BorderRadius.circular(99)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(delta >= 0 ? Icons.trending_up_rounded : Icons.trending_down_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 6),
                  Text('${_d(delta)} dari periode sebelumnya', style: Fx.body(12, w: FontWeight.w700, color: Colors.white)),
                ]),
              ),
              const SizedBox(height: 10),
              loading
                  ? const SizedBox(
                      height: 40,
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))))
                  : FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: CountText(value: rev, format: (v) => rupiah(v), style: Fx.disp(36, color: Colors.white))),
              const SizedBox(height: 6),
              Text('Total pendapatan $rangeLabel · online + offline', style: Fx.body(12.5, color: Colors.white.withOpacity(.92))),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.16),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white.withOpacity(.28))),
                child: Row(children: [
                  SizedBox(
                    width: 78,
                    height: 78,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: onShare),
                      duration: const Duration(milliseconds: 1000),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => Stack(alignment: Alignment.center, children: [
                        SizedBox(width: 78, height: 78, child: CircularProgressIndicator(value: 1, strokeWidth: 8, color: Colors.white.withOpacity(.28))),
                        SizedBox(width: 78, height: 78, child: CircularProgressIndicator(value: v, strokeWidth: 8, strokeCap: StrokeCap.round, color: Colors.white)),
                        Text('${(v * 100).round()}%', style: Fx.body(16, w: FontWeight.w800, color: Colors.white)),
                      ]),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Kontribusi online', style: Fx.body(14, w: FontWeight.w800, color: Colors.white)),
                      const SizedBox(height: 2),
                      Text('${jt(on)} online · ${jt(off)} offline', style: Fx.body(12, color: Colors.white.withOpacity(.92))),
                    ]),
                  ),
                ]),
              ),
              const SizedBox(height: 10),
              Row(children: [
                stat('Transaksi', dig(cnt)),
                const SizedBox(width: 8),
                stat('Rata-rata order', jt(avg)),
                const SizedBox(width: 8),
                stat('Pemasukan lain', jt(masukLain)),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }

  String _d(double v) => delta_(v);
}

String delta_(double v) => delta(v);

class _Orb extends StatelessWidget {
  final double size;
  const _Orb(this.size);
  @override
  Widget build(BuildContext context) =>
      Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white.withOpacity(.12)));
}

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int badge;
  const _QuickAction({required this.icon, required this.label, required this.onTap, this.badge = 0});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Column(children: [
          Stack(clipBehavior: Clip.none, children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                  color: p.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: p.line), boxShadow: p.shadow),
              child: Icon(icon, color: p.accd, size: 24),
            ),
            if (badge > 0)
              Positioned(
                right: -4,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: Pal.pink, borderRadius: BorderRadius.circular(10)),
                  child: Text('$badge', style: Fx.body(10, w: FontWeight.w800, color: Colors.white)),
                ),
              ),
          ]),
          const SizedBox(height: 8),
          Text(label, style: Fx.body(12, w: FontWeight.w600, color: p.ink2)),
        ]),
      ),
    );
  }
}

class _TrxTile extends StatelessWidget {
  final RiwayatItem t;
  final VoidCallback onTap;
  const _TrxTile(this.t, {required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final kind = t.isSelesai ? PillKind.ok : t.isDibatalkan ? PillKind.bad : PillKind.warn;
    final nama = (t.pembeli == null || t.pembeli!.isEmpty) ? (t.isOnline ? 'Pelanggan online' : 'Pelanggan toko') : t.pembeli!;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: t.isOnline ? p.c2.withOpacity(.14) : p.accs, borderRadius: BorderRadius.circular(13)),
            child: Icon(t.isOnline ? Icons.public_rounded : Icons.storefront_rounded, size: 20, color: t.isOnline ? p.c2 : p.accd),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(nama, maxLines: 1, overflow: TextOverflow.ellipsis, style: Fx.body(13.5, w: FontWeight.w700, color: p.ink)),
              const SizedBox(height: 2),
              Text('${t.itemsPreview.isEmpty ? t.kode : t.itemsPreview} · ${DateFormat('d MMM HH:mm').format(t.createdAt)}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: Fx.body(12, color: p.muted)),
            ]),
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(rupiah(t.total), style: Fx.body(13.5, w: FontWeight.w800, color: p.ink)),
            const SizedBox(height: 4),
            Pill(t.statusLabel.isEmpty ? t.status : t.statusLabel, kind: kind),
          ]),
        ]),
      ),
    );
  }
}

class _TrendTable extends StatelessWidget {
  final List<DayStat> days;
  const _TrendTable({super.key, required this.days});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final rows = days.reversed.toList();
    final h = Fx.body(11, w: FontWeight.w700, color: p.muted);
    return SizedBox(
      height: 290,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(children: [
            Expanded(flex: 4, child: Text('Tanggal', style: h)),
            Expanded(flex: 3, child: Text('Online', textAlign: TextAlign.right, style: h)),
            Expanded(flex: 3, child: Text('Offline', textAlign: TextAlign.right, style: h)),
            Expanded(flex: 3, child: Text('Total', textAlign: TextAlign.right, style: h)),
          ]),
        ),
        Divider(height: 1, color: p.line),
        Expanded(
          child: ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, __) => Divider(height: 1, color: p.line),
            itemBuilder: (_, i) {
              final d = rows[i];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(children: [
                  Expanded(flex: 4, child: Text('${kDowShort[d.dow]}, ${d.label}', style: Fx.body(12, color: p.ink))),
                  Expanded(flex: 3, child: Text(jt(d.on), textAlign: TextAlign.right, style: Fx.body(12, color: p.ink))),
                  Expanded(flex: 3, child: Text(jt(d.off), textAlign: TextAlign.right, style: Fx.body(12, color: p.ink))),
                  Expanded(flex: 3, child: Text(jt(d.total), textAlign: TextAlign.right, style: Fx.body(12, w: FontWeight.w800, color: p.ink))),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}
