import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';

/// Kelola promo (UC-15): ajukan, ubah, hapus. Persetujuan oleh pemilik.
class KPromoPage extends StatefulWidget {
  const KPromoPage({super.key});

  @override
  State<KPromoPage> createState() => _KPromoPageState();
}

class _KPromoPageState extends State<KPromoPage> {
  String _q = '';
  int _sig = 0;
  List<Map<String, dynamic>> _produks = [];

  Future<Map<String, dynamic>> _fetch(int page) async {
    final r = await Api.get('/karyawan/promo', query: {'q': _q, 'page': page});
    _produks = listOf(r['produks']);
    return r;
  }

  Future<void> _form([Map<String, dynamic>? promo]) async {
    if (_produks.isEmpty) {
      try {
        _produks = listOf((await Api.get('/karyawan/promo'))['produks']);
      } catch (_) {}
    }
    if (!mounted) return;
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => PromoFormPage(produks: _produks, promo: promo)),
    );
    if (ok == true && mounted) setState(() => _sig++);
  }

  Future<void> _hapus(Map<String, dynamic> m) async {
    final ya = await confirmDialog(context, 'Hapus promo?', str(m['nama_promo']),
        yes: 'Hapus', danger: true);
    if (!ya) return;
    try {
      final r = await Api.delete('/karyawan/promo/${m['id']}');
      toast(str(r['message'], 'Promo dihapus.'));
      if (mounted) setState(() => _sig++);
    } catch (e) {
      toast('$e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaf(
      title: 'Promo',
      fab: FloatingActionButton.extended(
        backgroundColor: p.acc,
        foregroundColor: Colors.white,
        onPressed: () => _form(),
        icon: const Icon(Icons.add_rounded),
        label: Text('Ajukan Promo', style: Fx.body(13, w: FontWeight.w800, color: Colors.white)),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
          child: TextField(
            textInputAction: TextInputAction.search,
            onSubmitted: (v) => setState(() {
              _q = v.trim();
              _sig++;
            }),
            style: Fx.body(14, color: p.ink),
            decoration: InputDecoration(
              hintText: 'Cari nama promo…',
              hintStyle: Fx.body(14, color: p.muted),
              prefixIcon: Icon(Icons.search_rounded, color: p.muted),
              filled: true,
              fillColor: p.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: p.line)),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: p.line)),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: p.acc, width: 1.6)),
            ),
          ),
        ),
        Expanded(
          child: PagedList(
            key: ValueKey('promo$_sig'),
            fetch: _fetch,
            listKey: 'promos',
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
            emptyText: 'Belum ada promo. Ketuk tombol di bawah untuk mengajukan.',
            item: (c, m) {
              final bisa = m['dapat_diubah'] == true;
              return HCard(
                padding: const EdgeInsets.all(14),
                onTap: bisa ? () => _form(m) : null,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(str(m['nama_promo']),
                          style: Fx.body(14.5, w: FontWeight.w800, color: p.ink)),
                    ),
                    Pill(str(m['label_status']), kind: kindStatus(str(m['status']))),
                  ]),
                  const SizedBox(height: 4),
                  Text('Potongan ${str(m['label_diskon'])} • ${str(m['label_cakupan'])}',
                      style: Fx.body(12.5, color: p.ink2)),
                  Text('${tglPendek(m['tanggal_mulai'])} – ${tglPendek(m['tanggal_selesai'])}',
                      style: Fx.body(11.5, color: p.muted)),
                  if (bisa)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => _hapus(m),
                        icon: Icon(Icons.delete_outline_rounded, size: 16, color: p.bad),
                        label: Text('Hapus', style: Fx.body(12, w: FontWeight.w800, color: p.bad)),
                      ),
                    )
                  else
                    Text('Sudah disetujui — tidak dapat diubah.',
                        style: Fx.body(11.5, color: p.muted)),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

class PromoFormPage extends StatefulWidget {
  final List<Map<String, dynamic>> produks;
  final Map<String, dynamic>? promo;
  const PromoFormPage({super.key, required this.produks, this.promo});

  @override
  State<PromoFormPage> createState() => _PromoFormPageState();
}

class _PromoFormPageState extends State<PromoFormPage> {
  late final TextEditingController _nama;
  late final TextEditingController _diskon;
  String _jenis = 'persen';
  String _cakupan = 'semua';
  final Set<int> _produkIds = {};
  late DateTime _mulai;
  late DateTime _selesai;
  bool _busy = false;

  bool get _edit => widget.promo != null;

  @override
  void initState() {
    super.initState();
    final m = widget.promo ?? <String, dynamic>{};
    _nama = TextEditingController(text: str(m['nama_promo']));
    _diskon = TextEditingController(text: _edit ? '${toInt(m['diskon'])}' : '');
    if (_edit) {
      _jenis = str(m['jenis_diskon'], 'persen');
      _cakupan = str(m['cakupan'], 'semua');
      if (m['produk_ids'] is List) {
        for (final id in (m['produk_ids'] as List)) {
          _produkIds.add(toInt(id));
        }
      }
    }
    final hariIni = DateTime.now();
    final awal = DateTime(hariIni.year, hariIni.month, hariIni.day);
    _mulai = DateTime.tryParse(str(m['tanggal_mulai'])) ?? awal;
    _selesai = DateTime.tryParse(str(m['tanggal_selesai'])) ?? awal.add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _nama.dispose();
    _diskon.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal(bool mulai) async {
    final d = await showDatePicker(
      context: context,
      initialDate: mulai ? _mulai : _selesai,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (d == null) return;
    setState(() {
      if (mulai) {
        _mulai = d;
        if (_selesai.isBefore(d)) _selesai = d;
      } else {
        _selesai = d;
      }
    });
  }

  Future<void> _simpan() async {
    setState(() => _busy = true);
    try {
      final body = <String, dynamic>{
        'nama_promo': _nama.text.trim(),
        'jenis_diskon': _jenis,
        'diskon': int.tryParse(_diskon.text.trim()) ?? _diskon.text.trim(),
        'cakupan': _cakupan,
        'produk_ids': _cakupan == 'produk' ? _produkIds.toList() : <int>[],
        'tanggal_mulai': tglIso(_mulai),
        'tanggal_selesai': tglIso(_selesai),
      };
      final r = _edit
          ? await Api.put('/karyawan/promo/${widget.promo!['id']}', body: body)
          : await Api.post('/karyawan/promo', body: body);
      toast(str(r['message'], 'Promo disimpan.'));
      if (mounted) Navigator.pop(context, true);
      return;
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    Widget tanggal(String label, DateTime d, bool mulai) => Expanded(
          child: GestureDetector(
            onTap: () => _pilihTanggal(mulai),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.soft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.line),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(label, style: Fx.body(11.5, color: p.muted)),
                const SizedBox(height: 2),
                Text(tanggalPendekLokal(d),
                    style: Fx.body(13.5, w: FontWeight.w800, color: p.ink)),
              ]),
            ),
          ),
        );

    return Scaf(
      title: _edit ? 'Ubah Promo' : 'Ajukan Promo',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text('Promo akan menunggu persetujuan pemilik toko.',
              style: Fx.body(12.5, color: p.muted)),
          Input(label: 'Nama promo', controller: _nama, hint: 'mis. Diskon Akhir Tahun'),
          const SizedBox(height: 14),
          Text('Jenis potongan', style: Fx.body(12, w: FontWeight.w700, color: p.ink2)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            ChipSel('Persen (%)', selected: _jenis == 'persen', onTap: () => setState(() => _jenis = 'persen')),
            ChipSel('Nominal (Rp)', selected: _jenis == 'nominal', onTap: () => setState(() => _jenis = 'nominal')),
          ]),
          Input(
              label: _jenis == 'persen' ? 'Besar potongan (1–100 %)' : 'Besar potongan (Rp)',
              controller: _diskon,
              keyboard: TextInputType.number),
          const SizedBox(height: 14),
          Text('Berlaku untuk', style: Fx.body(12, w: FontWeight.w700, color: p.ink2)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            ChipSel('Semua produk', selected: _cakupan == 'semua', onTap: () => setState(() => _cakupan = 'semua')),
            ChipSel('Produk tertentu', selected: _cakupan == 'produk', onTap: () => setState(() => _cakupan = 'produk')),
          ]),
          if (_cakupan == 'produk') ...[
            const SizedBox(height: 10),
            Container(
              constraints: const BoxConstraints(maxHeight: 260),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.line),
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final pr in widget.produks)
                    CheckboxListTile(
                      dense: true,
                      activeColor: p.acc,
                      value: _produkIds.contains(toInt(pr['id'])),
                      title: Text(str(pr['nama_produk']), style: Fx.body(13, color: p.ink)),
                      onChanged: (v) => setState(() {
                        final id = toInt(pr['id']);
                        if (v == true) {
                          _produkIds.add(id);
                        } else {
                          _produkIds.remove(id);
                        }
                      }),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(children: [
            tanggal('Mulai', _mulai, true),
            const SizedBox(width: 12),
            tanggal('Selesai', _selesai, false),
          ]),
          const SizedBox(height: 26),
          PinkButton(label: _edit ? 'SIMPAN & AJUKAN ULANG' : 'AJUKAN PROMO', onTap: _simpan, busy: _busy),
        ],
      ),
    );
  }
}

String tanggalPendekLokal(DateTime d) => tglPendek(tglIso(d));
