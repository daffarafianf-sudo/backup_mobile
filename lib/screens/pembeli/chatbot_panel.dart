import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../widgets/ikon.dart';
import 'pembeli_ui.dart';

const String kNamaToko = 'Kiki Hijab Shop';

/// Satu pesan di percakapan (`{r, t, produk, aksi}` di chatbot.js).
class ChatMsg {
  final String r; // 'user' | 'bot'
  final String t;
  final List<Map<String, dynamic>> produk;
  final Map<String, dynamic>? aksi;
  const ChatMsg(this.r, this.t, {this.produk = const [], this.aksi});
}

/// Keadaan percakapan yang dipakai bersama semua halaman selama aplikasi berjalan
/// (setara `sessionStorage['hayki_chatbot_v1']` di web).
class ChatState {
  static const int maksPesan = 40;
  static const List<String> saranAwal = [
    'Produk terlaris',
    'Ada promo apa?',
    'Hijab di bawah 50 ribu',
    'Cara pesan'
  ];
  static const List<String> saranProduk = [
    'Stoknya ada?',
    'Warna apa saja?',
    'Ukurannya apa saja?',
    'Ada promo apa?'
  ];

  static bool buka = false;
  static List<ChatMsg> pesan = [];
  static List<String> saran = [];
  static int? ctx;
  static bool sibuk = false;
  static bool mengetik = false;

  /// Naik setiap kali ada perubahan → widget menggambar ulang.
  static final ValueNotifier<int> berubah = ValueNotifier<int>(0);
  /// Bila dipanggil saat build (mis. dari initState halaman baru), pemberitahuan
  /// ditunda sampai frame selesai agar widget lain tidak di-setState di tengah build.
  static void _ping() {
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) => berubah.value++);
    } else {
      berubah.value++;
    }
  }

  static void _tambah(ChatMsg m) {
    pesan.add(m);
    if (pesan.length > maksPesan) pesan = pesan.sublist(pesan.length - maksPesan);
    _ping();
  }

  static void _setSaran(List<String> s) {
    saran = s;
    _ping();
  }

  static void sapaAwal(int? produkId, String produkNama) {
    if (produkId != null) {
      ctx = produkId;
      _tambah(ChatMsg('bot',
          'Halo kak! 🌸 Saya asisten virtual $kNamaToko.\nKakak sedang melihat ${produkNama.isEmpty ? 'produk ini' : produkNama}. Mau tanya apa soal produk ini?'));
      _setSaran(saranProduk);
    } else {
      _tambah(const ChatMsg('bot',
          'Halo kak! 🌸 Saya asisten virtual $kNamaToko.\nSaya bisa bantu cek harga, stok, warna, ukuran, dan promo produk. Mau cari apa hari ini?'));
      _setSaran(saranAwal);
    }
  }

  /// Dipanggil tiap halaman pembeli dibuka (bagian "Mulai" di chatbot.js).
  static void selaraskan(int? produkId, String produkNama) {
    if (pesan.isEmpty) {
      sapaAwal(produkId, produkNama);
    } else if (produkId != null && ctx != produkId) {
      // Pindah ke produk lain di tengah percakapan: arahkan konteks ke produk ini
      ctx = produkId;
      pesan.add(ChatMsg('bot',
          'Sekarang kakak melihat ${produkNama.isEmpty ? 'produk ini' : produkNama}. Mau tanya apa soal produk ini?'));
      saran = saranProduk;
      _ping();
    }
  }

  static void atur(bool b) {
    buka = b;
    _ping();
  }

  static void reset(int? produkId, String produkNama) {
    pesan = [];
    saran = [];
    ctx = null;
    sibuk = false;
    mengetik = false;
    buka = true;
    sapaAwal(produkId, produkNama);
  }

  static Future<void> kirim(String teks) async {
    teks = teks.trim();
    if (teks.isEmpty || sibuk) return;

    sibuk = true;
    // Beberapa pesan sebelumnya agar pertanyaan lanjutan dipahami
    final riwayat = pesan
        .skip(pesan.length > 6 ? pesan.length - 6 : 0)
        .map((m) => {
              'r': m.r == 'user' ? 'user' : 'bot',
              't': m.t.length > 1000 ? m.t.substring(0, 1000) : m.t,
            })
        .toList();
    _tambah(ChatMsg('user', teks));
    saran = [];
    mengetik = true;
    _ping();

    Map<String, dynamic> balasan;
    try {
      balasan = await Api.post('/chatbot', body: {
        'pesan': teks,
        'konteks_produk_id': ctx,
        'riwayat': riwayat,
      });
    } on ApiError catch (e) {
      if (e.status == null) {
        balasan = {
          'jawaban':
              'Tidak bisa terhubung ke toko. Periksa koneksi internet kakak lalu coba lagi ya 🙏'
        };
      } else if (e.status == 422) {
        balasan = {
          'jawaban': e.message.isNotEmpty
              ? e.message
              : 'Pertanyaannya belum bisa kami baca, coba tulis ulang ya.'
        };
      } else if (e.status == 429) {
        balasan = {
          'jawaban':
              'Pertanyaannya terlalu cepat, kak. Tunggu sebentar lalu coba lagi ya 🙏'
        };
      } else {
        balasan = {
          'jawaban': 'Maaf, asisten sedang bermasalah. Coba lagi sebentar lagi ya 🙏'
        };
      }
    } catch (_) {
      balasan = {
        'jawaban': 'Maaf, asisten sedang bermasalah. Coba lagi sebentar lagi ya 🙏'
      };
    }

    mengetik = false;
    final k = balasan['konteks_produk_id'];
    if (k != null && toInt(k) > 0) ctx = toInt(k);
    final aksi = balasan['aksi'];
    _tambah(ChatMsg(
      'bot',
      str(balasan['jawaban'], '…'),
      produk: listOf(balasan['produk']),
      aksi: aksi is Map ? Map<String, dynamic>.from(aksi) : null,
    ));
    final sr = balasan['saran'];
    _setSaran(sr is List ? sr.map((e) => '$e').toList() : <String>[]);
    sibuk = false;
    _ping();
  }
}

// ───────────────────────── Tombol melayang "Tanya" ─────────────────────────

class ChatFab extends StatelessWidget {
  final VoidCallback onTap;
  const ChatFab({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          height: 46,
          padding: const EdgeInsets.only(left: 13, right: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [W.pink500, W.pink600],
            ),
            boxShadow: const [
              BoxShadow(color: Color(0x61C93E83), blurRadius: 22, offset: Offset(0, 8)),
            ],
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            const Ikon('chat', size: 22, color: Colors.white),
            const SizedBox(width: 7),
            Text('Tanya',
                style: W.t(13, w: FontWeight.w600, color: Colors.white, h: 1)),
          ]),
        ),
      );
}

// ───────────────────────── Jendela percakapan ─────────────────────────

class ChatPanel extends StatefulWidget {
  final int? produkId;
  final String produkNama;
  final void Function(int produkId) onBukaProduk;

  const ChatPanel(
      {super.key,
      this.produkId,
      this.produkNama = '',
      required this.onBukaProduk});

  @override
  State<ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<ChatPanel> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _sc = ScrollController();

  @override
  void initState() {
    super.initState();
    ChatState.berubah.addListener(_onUbah);
    _gulir();
  }

  @override
  void dispose() {
    ChatState.berubah.removeListener(_onUbah);
    _input.dispose();
    _sc.dispose();
    super.dispose();
  }

  void _onUbah() {
    if (!mounted) return;
    setState(() {});
    _gulir();
  }

  void _gulir() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_sc.hasClients) return;
      _sc.animateTo(_sc.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180), curve: Curves.easeOut);
    });
  }

  void _kirim(String teks) {
    if (ChatState.sibuk) return;
    _input.clear();
    ChatState.kirim(teks);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final tablet = MediaQuery.of(context).size.width >= 560;
      final bawah = MediaQuery.of(context).padding.bottom;
      // Ponsel: tinggi min(78% layar, 640). Lebar ≥560: 380 x min(600, layar-40)
      final tinggi = tablet
          ? math.min(600.0, box.maxHeight - 40)
          : math.min(box.maxHeight * 0.78, 640.0);

      final panel = Container(
        height: tinggi,
        width: tablet ? 380 : double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: W.line),
          boxShadow: const [
            BoxShadow(color: Color(0x473B2330), blurRadius: 50, offset: Offset(0, 18)),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          _kepala(),
          Expanded(child: _log()),
          _chips(),
          _form(),
        ]),
      );

      return Align(
        alignment: tablet ? Alignment.bottomRight : Alignment.bottomCenter,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              tablet ? 0 : 8, 0, tablet ? 20 : 8, (tablet ? 20 : 8) + bawah),
          child: panel,
        ),
      );
    });
  }

  Widget _kepala() => Container(
        color: W.pink,
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(children: [
          Container(
            width: 40,
            height: 40,
            padding: const EdgeInsets.all(3),
            decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
            child: ClipOval(
              child: Image.asset('assets/logo.png', fit: BoxFit.contain),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Asisten $kNamaToko',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: W.t(14, w: FontWeight.w600, h: 1.25)),
                Text('Jawaban otomatis dari data produk',
                    style: W.t(11, color: const Color(0xFF7A5568), h: 1.25)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          _hbtn('reset', () {
            _input.clear();
            ChatState.reset(widget.produkId, widget.produkNama);
          }),
          const SizedBox(width: 10),
          _hbtn('close', () => ChatState.atur(false)),
        ]),
      );

  Widget _hbtn(String ikon, VoidCallback fn) => GestureDetector(
        onTap: fn,
        child: Container(
          width: 34,
          height: 34,
          decoration: const BoxDecoration(
              shape: BoxShape.circle, color: Color(0xA6FFFFFF)),
          alignment: Alignment.center,
          child: Ikon(ikon, size: 18, color: W.ink),
        ),
      );

  Widget _log() {
    final msgs = ChatState.pesan;
    final n = msgs.length + (ChatState.mengetik ? 1 : 0);
    return Container(
      color: W.pink50,
      child: ListView.separated(
        controller: _sc,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        itemCount: n,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          if (i >= msgs.length) return _mengetik();
          return _pesan(msgs[i]);
        },
      ),
    );
  }

  Widget _pesan(ChatMsg m) {
    final user = m.r == 'user';
    final gelembung = Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: user ? null : Colors.white,
        gradient: user
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [W.pink500, W.pink600])
            : null,
        border: user ? null : Border.all(color: W.line),
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(user ? 16 : 5),
          topRight: Radius.circular(user ? 5 : 16),
          bottomLeft: const Radius.circular(16),
          bottomRight: const Radius.circular(16),
        ),
      ),
      child: Text(m.t, style: W.t(13, color: user ? Colors.white : W.ink)),
    );

    final aksi = m.aksi;
    final urlAksi = aksi == null ? '' : str(aksi['url']);

    return LayoutBuilder(builder: (context, box) {
      return Align(
        alignment: user ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: box.maxWidth * 0.88),
          child: Column(
            crossAxisAlignment:
                user ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              gelembung,
              if (m.produk.isNotEmpty) ...[
                const SizedBox(height: 7),
                SizedBox(
                  width: math.min(290, box.maxWidth * 0.88),
                  child: Column(children: [
                    for (var j = 0; j < m.produk.length; j++) ...[
                      if (j > 0) const SizedBox(height: 7),
                      _kartu(m.produk[j]),
                    ],
                  ]),
                ),
              ],
              if (urlAksi.startsWith('https://')) ...[
                const SizedBox(height: 7),
                GestureDetector(
                  onTap: () => bukaUrl(urlAksi),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF25A857),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const Ikon('wa', size: 16, color: Colors.white),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(str(aksi!['label'], 'Chat Admin via WhatsApp'),
                            style: W.t(12.5, w: FontWeight.w600, color: Colors.white)),
                      ),
                    ]),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _kartu(Map<String, dynamic> p) {
    final diskon = toInt(p['diskon']);
    final tersedia = p['tersedia'] == true;
    final beragam = p['beragam'] == true;
    final id = toInt(p['id']);

    final harga = <InlineSpan>[
      TextSpan(text: '${beragam ? 'Mulai ' : ''}${rpw(p['harga'])}'),
      if (diskon > 0) ...[
        const TextSpan(text: '  '),
        TextSpan(
            text: rpw(p['harga_normal']),
            style: W.t(11,
                color: W.muted, dec: TextDecoration.lineThrough)),
        const TextSpan(text: '  '),
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
            decoration: BoxDecoration(
                color: W.pink600, borderRadius: BorderRadius.circular(999)),
            child: Text('-$diskon%',
                style: W.t(10, w: FontWeight.w600, color: Colors.white, h: 1.4)),
          ),
        ),
      ],
    ];

    return GestureDetector(
      onTap: id <= 0
          ? null
          : () {
              // Pindah ke halaman produk: tutup chat dulu agar produknya terlihat
              ChatState.atur(false);
              widget.onBukaProduk(id);
            },
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: W.line),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 54,
              height: 54,
              child: Container(
                color: W.pink100,
                child: WImg(str(p['foto']).isEmpty ||
                        str(p['foto']).startsWith('data:')
                    ? null
                    : str(p['foto'])),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(str(p['nama']),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: W.t(12.5, w: FontWeight.w600, h: 1.3)),
                const SizedBox(height: 2),
                Text.rich(
                  TextSpan(
                      children: harga,
                      style: W.t(12.5, w: FontWeight.w700, color: W.pink600)),
                ),
                const SizedBox(height: 2),
                Text(tersedia ? '● Stok tersedia' : '● Stok habis',
                    style: W.t(10.5, color: tersedia ? W.ok : W.danger)),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _mengetik() => Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: W.line),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(5),
              topRight: Radius.circular(16),
              bottomLeft: Radius.circular(16),
              bottomRight: Radius.circular(16),
            ),
          ),
          child: const _TigaTitik(),
        ),
      );

  Widget _chips() {
    final s = ChatState.saran;
    if (s.isEmpty) return const SizedBox.shrink();
    return Container(
      decoration: const BoxDecoration(
        color: W.pink50,
        border: Border(top: BorderSide(color: W.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          for (var i = 0; i < s.length; i++) ...[
            if (i > 0) const SizedBox(width: 7),
            GestureDetector(
              onTap: () => _kirim(s[i]),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: W.pink500),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(s[i],
                    style: W.t(12, w: FontWeight.w500, color: W.pink600, h: 1)),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _form() {
    final tablet = MediaQuery.of(context).size.width >= 560;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: W.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(children: [
        Expanded(
          child: SizedBox(
            height: 42,
            child: TextField(
              controller: _input,
              maxLength: 300,
              textInputAction: TextInputAction.send,
              onSubmitted: _kirim,
              textAlignVertical: TextAlignVertical.center,
              cursorColor: W.pink600,
              style: W.t(tablet ? 13 : 16, h: 1),
              decoration: InputDecoration(
                counterText: '',
                isDense: true,
                filled: true,
                fillColor: W.pink50,
                hintText: 'Tanya harga, stok, promo…',
                hintStyle: W.t(tablet ? 13 : 16, color: const Color(0xFFB59BA9), h: 1),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: W.line)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: W.pink500)),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(999),
                    borderSide: const BorderSide(color: W.line)),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Opacity(
          opacity: ChatState.sibuk ? 0.5 : 1,
          child: GestureDetector(
            onTap: ChatState.sibuk ? null : () => _kirim(_input.text),
            child: Container(
              width: 42,
              height: 42,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [W.pink500, W.pink600]),
              ),
              alignment: Alignment.center,
              child: const Ikon('send', size: 20, color: Colors.white),
            ),
          ),
        ),
      ]),
    );
  }
}

/// Tiga titik "sedang mengetik" (`.chat-typing`, animasi cbDot 1 dtk).
class _TigaTitik extends StatefulWidget {
  const _TigaTitik();

  @override
  State<_TigaTitik> createState() => _TigaTitikState();
}

class _TigaTitikState extends State<_TigaTitik> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < 3; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            _titik(i * 0.15),
          ],
        ]),
      );

  Widget _titik(double jeda) {
    final f = ((_c.value - jeda) % 1.0 + 1.0) % 1.0;
    double naik;
    if (f < 0.4) {
      naik = f / 0.4;
    } else if (f < 0.8) {
      naik = 1 - (f - 0.4) / 0.4;
    } else {
      naik = 0;
    }
    return Transform.translate(
      offset: Offset(0, -3 * naik),
      child: Opacity(
        opacity: 0.3 + 0.7 * naik,
        child: Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(color: W.pink500, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
