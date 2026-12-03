import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import '../../widgets/common.dart';

/// Daftar produk (kelola produk, UC-09).
class KProdukPage extends StatefulWidget {
  const KProdukPage({super.key});

  @override
  State<KProdukPage> createState() => _KProdukPageState();
}

class _KProdukPageState extends State<KProdukPage> {
  String _q = '';
  int _sig = 0;
  List<String> _kategori = [];

  Future<Map<String, dynamic>> _fetch(int page) async {
    final r = await Api.get('/karyawan/produk', query: {'q': _q, 'page': page});
    if (r['kategori'] is List) {
      _kategori = (r['kategori'] as List).map((e) => '$e').toList();
    }
    return r;
  }

  Future<void> _tambah() async {
    // Kategori berasal dari server (config/toko.php, sama dengan web). Bila daftar belum
    // sempat termuat (koneksi lambat), ambil dulu agar kategori tidak kosong.
    if (_kategori.isEmpty) {
      try {
        await _fetch(1);
      } catch (e) {
        toast('$e');
        return;
      }
      if (_kategori.isEmpty) {
        toast('Daftar kategori belum diterima dari server.');
        return;
      }
    }
    if (!mounted) return;
    final hasil = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => ProdukFormPage(kategori: _kategori)),
    );
    if (!mounted || hasil == null) return;
    setState(() => _sig++);
    // Produk baru: web langsung membuka detailnya agar varian (warna, ukuran, harga, stok)
    // bisa ditambahkan. Produk tanpa varian belum tampil di katalog pembeli.
    if (hasil is int) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => KProdukDetailPage(produkId: hasil)),
      );
      if (mounted) setState(() => _sig++);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaf(
      title: 'Produk',
      fab: FloatingActionButton.extended(
        backgroundColor: p.acc,
        foregroundColor: Colors.white,
        onPressed: _tambah,
        icon: const Icon(Icons.add_rounded),
        label: Text('Produk', style: Fx.body(13, w: FontWeight.w800, color: Colors.white)),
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
              hintText: 'Cari nama produk…',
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
            key: ValueKey('prod$_sig'),
            fetch: _fetch,
            listKey: 'produk',
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
            emptyText: 'Belum ada produk. Ketuk + untuk menambah.',
            item: (c, m) => HCard(
              padding: const EdgeInsets.all(12),
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => KProdukDetailPage(produkId: toInt(m['id']))),
                );
                if (mounted) setState(() => _sig++);
              },
              child: Row(children: [
                NetImg(str(m['foto_url']), width: 66, height: 66),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(str(m['nama_produk']),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Fx.body(14, w: FontWeight.w700, color: p.ink)),
                    const SizedBox(height: 2),
                    Text(
                        '${str(m['kategori'])} • ${m['jumlah_varian']} varian • stok ${m['total_stok']}',
                        style: Fx.body(11.5, color: p.muted)),
                    if (m['harga_min'] != null)
                      Text('mulai ${rp(m['harga_min'])}',
                          style: Fx.body(12.5, w: FontWeight.w800, color: p.accd)),
                  ]),
                ),
                Icon(Icons.chevron_right_rounded, color: p.muted),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

class KProdukDetailPage extends StatefulWidget {
  final int produkId;
  const KProdukDetailPage({super.key, required this.produkId});

  @override
  State<KProdukDetailPage> createState() => _KProdukDetailPageState();
}

class _KProdukDetailPageState extends State<KProdukDetailPage> {
  int _sig = 0;

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaf(
      title: 'Detail Produk',
      body: Loader(
        key: ValueKey('kpd$_sig'),
        load: () => Api.get('/karyawan/produk/${widget.produkId}'),
        builder: (c, data, reload) {
          final produk = mapOf(data['produk']);
          final kategori = (data['kategori'] is List)
              ? (data['kategori'] as List).map((e) => '$e').toList()
              : <String>[];
          final varians = listOf(produk['varians']);

          Future<void> ubahProduk() async {
            final ok = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                  builder: (_) => ProdukFormPage(kategori: kategori, produk: produk)),
            );
            if (ok == true) await reload();
          }

          Future<void> hapusProduk() async {
            final ya = await confirmDialog(context, 'Hapus produk?',
                'Produk beserta variannya akan dihapus. Produk yang pernah dipesan tidak bisa dihapus.',
                yes: 'Hapus', danger: true);
            if (!ya) return;
            try {
              final r = await Api.delete('/karyawan/produk/${widget.produkId}');
              toast(str(r['message'], 'Produk dihapus.'));
              if (mounted) Navigator.pop(context);
            } catch (e) {
              toast('$e');
            }
          }

          Future<void> formVarian([Map<String, dynamic>? v]) async {
            final ok = await Navigator.push<bool>(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      VarianFormPage(produkId: widget.produkId, varian: v)),
            );
            if (ok == true) await reload();
          }

          Future<void> hapusVarian(Map<String, dynamic> v) async {
            final ya = await confirmDialog(context, 'Hapus varian?',
                '${str(v['warna'])} / ${str(v['ukuran'])} akan dihapus.',
                yes: 'Hapus', danger: true);
            if (!ya) return;
            try {
              final r = await Api.delete('/karyawan/varian/${v['id']}');
              toast(str(r['message'], 'Varian dihapus.'));
            } catch (e) {
              toast('$e');
            }
            await reload();
          }

          return RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: NetImg(str(produk['foto_url']), radius: 20),
                ),
                const SizedBox(height: 14),
                Text(str(produk['nama_produk']), style: Fx.disp(22, color: p.ink)),
                const SizedBox(height: 6),
                Pill(str(produk['kategori']), kind: PillKind.acc),
                if (str(produk['deskripsi']).isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(str(produk['deskripsi']),
                      style: Fx.body(13.5, color: p.ink2, h: 1.5)),
                ],
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: ubahProduk,
                      icon: Icon(Icons.edit_rounded, size: 16, color: p.accd),
                      label: Text('Ubah', style: Fx.body(13, w: FontWeight.w800, color: p.accd)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.acc),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: hapusProduk,
                      icon: Icon(Icons.delete_outline_rounded, size: 16, color: p.bad),
                      label: Text('Hapus', style: Fx.body(13, w: FontWeight.w800, color: p.bad)),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.line),
                        minimumSize: const Size.fromHeight(46),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ]),
                const SizedBox(height: 22),
                Row(children: [
                  Expanded(child: Text('Varian', style: Fx.disp(18, color: p.ink))),
                  PinkButton(label: '+ Varian', small: true, onTap: () => formVarian()),
                ]),
                const SizedBox(height: 10),
                if (varians.isEmpty)
                  HCard(
                    child: Text('Belum ada varian. Tambahkan warna & ukuran agar produk bisa dijual.',
                        style: Fx.body(13, color: p.muted)),
                  ),
                for (final v in varians)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: HCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${str(v['warna'])} • ${str(v['ukuran'])}',
                                style: Fx.body(14, w: FontWeight.w700, color: p.ink)),
                            const SizedBox(height: 2),
                            Text('${rp(v['harga'])}  |  Stok ${v['stok']}',
                                style: Fx.body(12.5, color: p.muted)),
                            const SizedBox(height: 4),
                            Pill(
                                str(v['status_stok']).isEmpty
                                    ? '-'
                                    : str(v['status_stok'])[0].toUpperCase() +
                                        str(v['status_stok']).substring(1),
                                kind: kindStatus(str(v['status_stok']))),
                          ]),
                        ),
                        IconButton(
                            icon: Icon(Icons.edit_rounded, color: p.accd, size: 20),
                            onPressed: () => formVarian(v)),
                        IconButton(
                            icon: Icon(Icons.delete_outline_rounded, color: p.bad, size: 20),
                            onPressed: () => hapusVarian(v)),
                      ]),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Tambah / ubah produk (nama, kategori, deskripsi, foto).
class ProdukFormPage extends StatefulWidget {
  final List<String> kategori;
  final Map<String, dynamic>? produk;
  const ProdukFormPage({super.key, required this.kategori, this.produk});

  @override
  State<ProdukFormPage> createState() => _ProdukFormPageState();
}

class _ProdukFormPageState extends State<ProdukFormPage> {
  late final TextEditingController _nama;
  late final TextEditingController _desk;
  String? _kategori;
  String? _foto;
  bool _busy = false;

  bool get _edit => widget.produk != null;

  @override
  void initState() {
    super.initState();
    final pr = widget.produk ?? <String, dynamic>{};
    _nama = TextEditingController(text: str(pr['nama_produk']));
    _desk = TextEditingController(text: str(pr['deskripsi']));
    final k = str(pr['kategori']);
    _kategori = widget.kategori.contains(k)
        ? k
        : (widget.kategori.isNotEmpty ? widget.kategori.first : null);
  }

  @override
  void dispose() {
    _nama.dispose();
    _desk.dispose();
    super.dispose();
  }

  Future<void> _pilihFoto() async {
    final x = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 70, maxWidth: 1280);
    if (x != null) setState(() => _foto = x.path);
  }

  Future<void> _simpan() async {
    if (_nama.text.trim().isEmpty) {
      toast('Nama produk wajib diisi.');
      return;
    }
    if ((_kategori ?? '').isEmpty) {
      toast('Kategori wajib dipilih.');
      return;
    }
    setState(() => _busy = true);
    try {
      final id = widget.produk?['id'];
      final r = await Api.upload(
        _edit ? '/karyawan/produk/$id' : '/karyawan/produk',
        fields: {
          'nama_produk': _nama.text.trim(),
          'kategori': _kategori ?? '',
          'deskripsi': _desk.text.trim(),
        },
        fileField: _foto == null ? null : 'foto',
        filePath: _foto,
      );
      toast(str(r['message'], 'Produk disimpan.'));
      final idBaru = toInt(mapOf(r['produk'])['id']);
      if (mounted) Navigator.pop<Object>(context, (!_edit && idBaru > 0) ? idBaru : true);
      return;
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    final fotoLama = str(widget.produk?['foto_url']);
    return Scaf(
      title: _edit ? 'Ubah Produk' : 'Produk Baru',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          GestureDetector(
            onTap: _pilihFoto,
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: _foto != null
                    ? Image.file(File(_foto!), fit: BoxFit.cover)
                    : (fotoLama.isNotEmpty
                        ? Image.network(fotoLama, fit: BoxFit.cover,
                            errorBuilder: (c, e, s) => Container(color: p.chip))
                        : Container(
                            color: p.chip,
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                              Icon(Icons.add_photo_alternate_outlined, size: 40, color: p.muted),
                              const SizedBox(height: 6),
                              Text('Pilih foto produk', style: Fx.body(13, color: p.muted)),
                            ]),
                          )),
              ),
            ),
          ),
          if (_foto != null || fotoLama.isNotEmpty)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _pilihFoto,
                child: Text('Ganti foto', style: Fx.body(12.5, w: FontWeight.w800, color: p.accd)),
              ),
            ),
          Input(label: 'Nama produk', controller: _nama, hint: 'mis. Pashmina Ceruty'),
          const SizedBox(height: 14),
          Text('Kategori', style: Fx.body(12, w: FontWeight.w700, color: p.ink2)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final k in widget.kategori)
              ChipSel(k, selected: _kategori == k, onTap: () => setState(() => _kategori = k)),
          ]),
          Input(label: 'Deskripsi (opsional)', controller: _desk, maxLines: 4),
          const SizedBox(height: 26),
          PinkButton(label: 'SIMPAN', onTap: _simpan, busy: _busy),
        ],
      ),
    );
  }
}

/// Tambah / ubah varian (warna, ukuran, harga, stok).
class VarianFormPage extends StatefulWidget {
  final int produkId;
  final Map<String, dynamic>? varian;
  const VarianFormPage({super.key, required this.produkId, this.varian});

  @override
  State<VarianFormPage> createState() => _VarianFormPageState();
}

class _VarianFormPageState extends State<VarianFormPage> {
  late final TextEditingController _warna;
  late final TextEditingController _ukuran;
  late final TextEditingController _harga;
  late final TextEditingController _stok;
  final _ket = TextEditingController();
  final _tgl = TextEditingController();
  bool _busy = false;

  bool get _edit => widget.varian != null;

  @override
  void initState() {
    super.initState();
    final v = widget.varian ?? <String, dynamic>{};
    _warna = TextEditingController(text: str(v['warna']));
    _ukuran = TextEditingController(text: str(v['ukuran']));
    _harga = TextEditingController(text: _edit ? '${toInt(v['harga'])}' : '');
    _stok = TextEditingController(text: _edit ? '${toInt(v['stok'])}' : '0');
    _tgl.text = str(v['tanggal_restock']);
  }

  @override
  void dispose() {
    _warna.dispose();
    _ukuran.dispose();
    _harga.dispose();
    _stok.dispose();
    _ket.dispose();
    _tgl.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final sekarang = DateTime.now();
    final awal = DateTime.tryParse(_tgl.text) ?? sekarang;
    final d = await showDatePicker(
      context: context,
      initialDate: awal,
      firstDate: DateTime(2020),
      lastDate: DateTime(sekarang.year + 5),
    );
    if (d == null) return;
    String dua(int n) => n.toString().padLeft(2, '0');
    setState(() => _tgl.text = '${d.year}-${dua(d.month)}-${dua(d.day)}');
  }

  Future<void> _simpan() async {
    setState(() => _busy = true);
    try {
      final body = <String, dynamic>{
        'warna': _warna.text.trim(),
        'ukuran': _ukuran.text.trim(),
        'harga': int.tryParse(_harga.text.trim()) ?? _harga.text.trim(),
        'stok': int.tryParse(_stok.text.trim()) ?? _stok.text.trim(),
        'keterangan': _ket.text.trim().isEmpty ? null : _ket.text.trim(),
        // Kosong = server mengisi hari ini bila stok bertambah (sama seperti di web)
        'tanggal_restock': _tgl.text.trim().isEmpty ? null : _tgl.text.trim(),
      };
      final r = _edit
          ? await Api.put('/karyawan/varian/${widget.varian!['id']}', body: body)
          : await Api.post('/karyawan/produk/${widget.produkId}/varian', body: body);
      toast(str(r['message'], 'Varian disimpan.'));
      if (mounted) Navigator.pop(context, true);
      return;
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaf(
      title: _edit ? 'Ubah Varian' : 'Varian Baru',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Input(label: 'Warna', controller: _warna, hint: 'mis. Dusty Pink'),
          Input(label: 'Ukuran', controller: _ukuran, hint: 'mis. 110x110 / All Size'),
          Input(
              label: 'Harga',
              controller: _harga,
              keyboard: TextInputType.number,
              prefix: 'Rp '),
          Input(label: 'Stok', controller: _stok, keyboard: TextInputType.number),
          GestureDetector(
            onTap: _pilihTanggal,
            child: AbsorbPointer(
              child: Input(
                label: 'Tanggal restock (opsional)',
                controller: _tgl,
                hint: 'Ketuk untuk memilih tanggal',
                suffix: const Icon(Icons.calendar_today_rounded, size: 18),
              ),
            ),
          ),
          Input(
              label: 'Keterangan perubahan stok (opsional)',
              controller: _ket,
              hint: 'mis. Stok opname'),
          const SizedBox(height: 26),
          PinkButton(label: 'SIMPAN', onTap: _simpan, busy: _busy),
        ],
      ),
    );
  }
}
