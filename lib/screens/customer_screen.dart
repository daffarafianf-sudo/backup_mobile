import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/ui.dart' show toast;
import '../models/customer_model.dart';
import '../models/riwayat_model.dart';
import '../services/api_service.dart';
import '../theme/app_theme.dart';
import '../utils/format.dart';
import 'riwayat_screen.dart' show RiwayatDetailScreen;

/// Menu Customer (pemilik): total belanja tiap customer, dihitung dari
/// seluruh transaksi yang tersimpan di Riwayat (online + kasir/offline).
class CustomerScreen extends StatefulWidget {
  const CustomerScreen({super.key});

  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  static const _periodeLabel = [
    'Semua',
    'Bulan ini',
    '30 hari',
    '90 hari',
    'Tahun ini',
  ];
  static const _sortLabel = ['Total belanja', 'Jml transaksi', 'Terbaru'];
  // Ambang "minimal belanja" untuk memilih customer yang layak dapat reward.
  static const _minLabel = ['Semua', '≥ 250 rb', '≥ 500 rb', '≥ 1 jt', '≥ 2,5 jt'];
  static const _minNilai = [0.0, 250000.0, 500000.0, 1000000.0, 2500000.0];

  List<RiwayatItem> _all = [];
  bool _loading = true;
  String? _error;
  String _token = '';

  int _periode = 0;
  int _sort = 0;
  int _min = 0;
  final _searchCtrl = TextEditingController();
  String _q = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString('token') ?? '';
      final res = await ApiService.getRiwayat(_token, tipe: 'semua');
      if (!mounted) return;
      if (res['success'] == true) {
        setState(() {
          _all = (res['data'] as List<dynamic>)
              .map((e) => RiwayatItem.fromJson(e))
              .toList();
          _loading = false;
        });
      } else {
        setState(() {
          _error = res['message']?.toString() ?? 'Gagal memuat data';
          _loading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  DateTime? get _dari {
    final n = DateTime.now();
    final hariIni = DateTime(n.year, n.month, n.day);
    switch (_periode) {
      case 1:
        return DateTime(n.year, n.month, 1);
      case 2:
        return hariIni.subtract(const Duration(days: 29));
      case 3:
        return hariIni.subtract(const Duration(days: 89));
      case 4:
        return DateTime(n.year, 1, 1);
      default:
        return null;
    }
  }

  CustomerRekap get _rekap {
    final dari = _dari;
    return rekapCustomer(
      dari == null ? _all : _all.where((r) => !r.createdAt.isBefore(dari)),
    );
  }

  List<CustomerStat> _tampil(CustomerRekap rekap) {
    final q = _q.trim().toLowerCase();
    final list = rekap.customer.where((c) {
      if (c.total < _minNilai[_min]) return false;
      return q.isEmpty || c.key.contains(q);
    }).toList();
    switch (_sort) {
      case 1:
        list.sort((a, b) => b.transaksi != a.transaksi
            ? b.transaksi.compareTo(a.transaksi)
            : b.total.compareTo(a.total));
        break;
      case 2:
        list.sort((a, b) => b.terakhir!.compareTo(a.terakhir!));
        break;
      default:
        list.sort((a, b) => b.total.compareTo(a.total));
    }
    return list;
  }

  String _csvSel(String s) => '"${s.replaceAll('"', '""')}"';

  /// Salin daftar yang sedang tampil sebagai CSV (bisa ditempel ke Excel/Sheets).
  Future<void> _salinCsv(List<CustomerStat> list) async {
    if (list.isEmpty) {
      toast('Tidak ada data untuk disalin.');
      return;
    }
    String tgl(DateTime? d) => d == null
        ? ''
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    final b = StringBuffer()
      ..writeln('Nama,Total Belanja,Jumlah Transaksi,Rata-rata,Online,Offline,Belanja Terakhir');
    for (final c in list) {
      b.writeln([
        _csvSel(c.nama),
        c.total.round(),
        c.transaksi,
        c.rataRata.round(),
        c.online,
        c.offline,
        tgl(c.terakhir),
      ].join(','));
    }
    await Clipboard.setData(ClipboardData(text: b.toString()));
    toast('Data ${list.length} customer disalin (format CSV).');
  }

  @override
  Widget build(BuildContext context) {
    final rekap = _loading || _error != null
        ? CustomerRekap(const [], 0, 0)
        : _rekap;
    final list = _tampil(rekap);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text('Customer',
            style: GoogleFonts.fraunces(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
        actions: [
          IconButton(
            tooltip: 'Salin data (CSV)',
            icon: const Icon(Icons.copy_all_rounded,
                color: AppColors.textSecondary, size: 21),
            onPressed: _loading ? null : () => _salinCsv(list),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.accent))
          : _error != null
              ? _pesanError()
              : RefreshIndicator(
                  color: AppColors.accent,
                  backgroundColor: AppColors.surface,
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                    children: [
                      _ringkasan(rekap, list),
                      const SizedBox(height: 14),
                      _cari(),
                      const SizedBox(height: 12),
                      _barisFilter('Periode', _periodeLabel, _periode,
                          (i) => setState(() => _periode = i)),
                      _barisFilter('Urutkan', _sortLabel, _sort,
                          (i) => setState(() => _sort = i)),
                      _barisFilter('Min. belanja', _minLabel, _min,
                          (i) => setState(() => _min = i)),
                      const SizedBox(height: 8),
                      if (list.isEmpty)
                        _kosong(rekap)
                      else
                        for (var i = 0; i < list.length; i++)
                          _kartu(list[i], i + 1),
                      if (rekap.tanpaNama > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${rekap.tanpaNama} transaksi (${rupiah(rekap.totalTanpaNama)}) '
                            'tidak punya nama pelanggan sehingga tidak masuk daftar ini.',
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                height: 1.4,
                                color: AppColors.textMuted),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }

  Widget _pesanError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded,
                size: 48, color: AppColors.textMuted),
            const SizedBox(height: 12),
            Text(_error!,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 13, color: AppColors.textSecondary)),
            const SizedBox(height: 14),
            OutlinedButton(onPressed: _load, child: const Text('Coba lagi')),
          ]),
        ),
      );

  Widget _kosong(CustomerRekap rekap) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(children: [
          const Icon(Icons.groups_outlined,
              size: 52, color: AppColors.textMuted),
          const SizedBox(height: 12),
          Text(
            rekap.customer.isEmpty
                ? 'Belum ada customer pada periode ini'
                : 'Tidak ada customer yang cocok dengan filter',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
                fontSize: 14, color: AppColors.textSecondary),
          ),
        ]),
      );

  Widget _ringkasan(CustomerRekap rekap, List<CustomerStat> list) {
    final total = list.fold<double>(0, (s, c) => s + c.total);
    final rata = list.isEmpty ? 0.0 : total / list.length;

    Widget kotak(String label, String nilai) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.white.withOpacity(0.85))),
            const SizedBox(height: 3),
            Text(nilai,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ]),
        );

    return Container(
      decoration: BoxDecoration(
        gradient: AppColors.heroGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.pink,
      ),
      child: HeroOrbs(
        radius: 22,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(children: [
            kotak('CUSTOMER', '${list.length}'),
            kotak('TOTAL BELANJA', rupiahCompact(total)),
            kotak('RATA-RATA', rupiahCompact(rata)),
          ]),
        ),
      ),
    );
  }

  Widget _cari() => Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.soft,
        ),
        child: TextField(
          controller: _searchCtrl,
          onChanged: (v) => setState(() => _q = v),
          style: GoogleFonts.plusJakartaSans(
              fontSize: 13, color: AppColors.textPrimary),
          decoration: InputDecoration(
            hintText: 'Cari nama customer...',
            hintStyle: GoogleFonts.plusJakartaSans(
                fontSize: 13, color: AppColors.textMuted),
            prefixIcon: const Icon(Icons.search_rounded,
                color: AppColors.textMuted, size: 18),
            suffixIcon: _q.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.close_rounded,
                        color: AppColors.textMuted, size: 16),
                    onPressed: () {
                      _searchCtrl.clear();
                      setState(() => _q = '');
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          ),
        ),
      );

  Widget _barisFilter(String judul, List<String> label, int aktif,
      void Function(int) onPilih) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        SizedBox(
          width: 78,
          child: Text(judul,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted)),
        ),
        Expanded(
          child: SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: label.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final on = i == aktif;
                return GestureDetector(
                  onTap: () => onPilih(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: on ? AppColors.accent : AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: on ? AppColors.accent : AppColors.border),
                    ),
                    child: Text(label[i],
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: on ? Colors.white : AppColors.textSecondary)),
                  ),
                );
              },
            ),
          ),
        ),
      ]),
    );
  }

  Widget _kartu(CustomerStat c, int urut) {
    final inisial = c.nama.isEmpty
        ? '?'
        : String.fromCharCode(c.nama.runes.first).toUpperCase();
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => CustomerDetailScreen(stat: c, token: _token)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.soft,
        ),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: AppColors.goldGradient,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Text(inisial,
                style: GoogleFonts.fraunces(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('#$urut  ${c.nama}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary)),
              const SizedBox(height: 3),
              Text(
                '${c.transaksi} transaksi • terakhir ${tanggalPendek(c.terakhir!)}',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5, color: AppColors.textMuted),
              ),
            ]),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text(rupiah(c.total),
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentDark)),
            Text('rata² ${rupiahCompact(c.rataRata)}',
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 10.5, color: AppColors.textMuted)),
          ]),
        ]),
      ),
    );
  }
}

// ─── Detail customer ─────────────────────────────────────────────────────────

class CustomerDetailScreen extends StatelessWidget {
  final CustomerStat stat;
  final String token;

  const CustomerDetailScreen(
      {super.key, required this.stat, required this.token});

  @override
  Widget build(BuildContext context) {
    Widget info(String label, String nilai) => Expanded(
          child: Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 10.5, color: AppColors.textMuted)),
              const SizedBox(height: 3),
              Text(nilai,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary)),
            ]),
          ),
        );

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(stat.nama,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.fraunces(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          Container(
            decoration: BoxDecoration(
              gradient: AppColors.heroGradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: AppShadows.pink,
            ),
            child: HeroOrbs(
              radius: 22,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SizedBox(
                  width: double.infinity,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('TOTAL BELANJA',
                        style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withOpacity(0.85))),
                    const SizedBox(height: 4),
                    Text(rupiah(stat.total),
                        style: GoogleFonts.fraunces(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                  ]),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            info('Transaksi', '${stat.transaksi}x'),
            info('Rata-rata', rupiahCompact(stat.rataRata)),
            info('Online / Offline', '${stat.online} / ${stat.offline}'),
          ]),
          const SizedBox(height: 8),
          Text(
            'Pertama belanja ${tanggalPendek(stat.pertama!)} • terakhir ${tanggalPendek(stat.terakhir!)}',
            style: GoogleFonts.plusJakartaSans(
                fontSize: 11.5, color: AppColors.textMuted),
          ),
          const SizedBox(height: 18),
          Text('Riwayat transaksi',
              style: GoogleFonts.fraunces(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 10),
          for (final r in stat.riwayat)
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => RiwayatDetailScreen(item: r, token: token)),
              ),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(children: [
                  Icon(
                    r.isOnline
                        ? Icons.phone_iphone_rounded
                        : Icons.storefront_rounded,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(r.kode,
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary)),
                      Text(tanggalJam(r.createdAt),
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 11, color: AppColors.textMuted)),
                    ]),
                  ),
                  Text(rupiah(r.total),
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary)),
                ]),
              ),
            ),
        ],
      ),
    );
  }
}
