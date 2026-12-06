import 'package:flutter/material.dart';

import '../../core/api.dart';
import '../../core/ui.dart';
import '../../theme/pal.dart';
import 'pembeli_frame.dart' show bukaProduk;

class _Msg {
  final bool user;
  final String text;
  final List<Map<String, dynamic>> produk;
  const _Msg(this.user, this.text, [this.produk = const []]);
}

/// Asisten produk: tanya harga, stok, warna, ukuran, promo, cara pesan.
class ChatbotPage extends StatefulWidget {
  const ChatbotPage({super.key});

  @override
  State<ChatbotPage> createState() => _ChatbotPageState();
}

class _ChatbotPageState extends State<ChatbotPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final List<_Msg> _msgs = [
    const _Msg(false,
        'Halo! Aku asisten Hayki 😊 Tanyakan harga, stok, warna, ukuran, atau promo produk ya.'),
  ];
  List<String> _saran = ['Produk terlaris', 'Ada promo apa?', 'Hijab di bawah 50 ribu', 'Cara pesan'];
  int? _konteks;
  bool _busy = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _kebawah() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _kirim(String teks) async {
    final t = teks.trim();
    if (t.isEmpty || _busy) return;

    // Beberapa pesan terakhir (maks 8) supaya "yang tadi" dimengerti server.
    final riwayat = _msgs
        .skip(1)
        .toList()
        .reversed
        .take(8)
        .toList()
        .reversed
        .map((m) => {
              'r': m.user ? 'user' : 'bot',
              't': m.text.length > 1000 ? m.text.substring(0, 1000) : m.text,
            })
        .toList();

    setState(() {
      _msgs.add(_Msg(true, t));
      _input.clear();
      _saran = [];
      _busy = true;
    });
    _kebawah();

    try {
      final r = await Api.post('/chatbot', body: {
        'pesan': t,
        'konteks_produk_id': _konteks,
        'riwayat': riwayat,
      });
      if (!mounted) return;
      setState(() {
        _msgs.add(_Msg(false, str(r['jawaban'], '...'), listOf(r['produk'])));
        _saran = (r['saran'] is List)
            ? (r['saran'] as List).map((e) => '$e').toList()
            : <String>[];
        final k = r['konteks_produk_id'];
        _konteks = k == null ? null : toInt(k);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _msgs.add(_Msg(false, 'Maaf, ada kendala: $e')));
    }
    if (mounted) setState(() => _busy = false);
    _kebawah();
  }

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Scaf(
      title: 'Tanya Hayki',
      body: Column(children: [
        Expanded(
          child: ListView.builder(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            itemCount: _msgs.length + (_busy ? 1 : 0),
            itemBuilder: (c, i) {
              if (i >= _msgs.length) {
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text('Mengetik…', style: Fx.body(12.5, color: p.muted)),
                  ),
                );
              }
              final m = _msgs[i];
              return Column(
                crossAxisAlignment:
                    m.user ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.78),
                    decoration: BoxDecoration(
                      color: m.user ? p.acc : p.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: m.user ? null : Border.all(color: p.line),
                    ),
                    child: Text(m.text,
                        style: Fx.body(13.5,
                            color: m.user ? Colors.white : p.ink, h: 1.4)),
                  ),
                  if (m.produk.isNotEmpty)
                    SizedBox(
                      height: 112,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.only(top: 10),
                        itemCount: m.produk.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 10),
                        itemBuilder: (_, k) {
                          final pr = m.produk[k];
                          return GestureDetector(
                            onTap: () => bukaProduk(context, toInt(pr['id'])),
                            child: Container(
                              width: 230,
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: p.surface,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: p.line),
                              ),
                              child: Row(children: [
                                NetImg(str(pr['foto']), width: 80, height: 80, radius: 12),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(str(pr['nama']),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: Fx.body(12.5,
                                                w: FontWeight.w700, color: p.ink)),
                                        const SizedBox(height: 4),
                                        Text(
                                            pr['beragam'] == true
                                                ? 'mulai ${rp(pr['harga'])}'
                                                : rp(pr['harga']),
                                            style: Fx.body(12.5,
                                                w: FontWeight.w800, color: p.accd)),
                                        Text(
                                            pr['tersedia'] == true ? 'Tersedia' : 'Habis',
                                            style: Fx.body(11,
                                                color: pr['tersedia'] == true
                                                    ? p.ok
                                                    : p.bad)),
                                      ]),
                                ),
                              ]),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        if (_saran.isNotEmpty)
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _saran.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) =>
                  ChipSel(_saran[i], selected: false, onTap: () => _kirim(_saran[i])),
            ),
          ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 10, 10),
          decoration: BoxDecoration(
            color: p.surface,
            border: Border(top: BorderSide(color: p.line)),
          ),
          child: SafeArea(
            top: false,
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  maxLength: 300,
                  textInputAction: TextInputAction.send,
                  onSubmitted: _kirim,
                  style: Fx.body(14, color: p.ink),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'Tulis pertanyaan…',
                    hintStyle: Fx.body(14, color: p.muted),
                    filled: true,
                    fillColor: p.soft,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(99),
                        borderSide: BorderSide(color: p.line)),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(99),
                        borderSide: BorderSide(color: p.line)),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                onPressed: _busy ? null : () => _kirim(_input.text),
                icon: Icon(Icons.send_rounded, color: p.acc),
              ),
            ]),
          ),
        ),
      ]),
    );
  }
}
