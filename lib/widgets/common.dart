import 'package:flutter/material.dart';
import '../theme/pal.dart';

/// Kartu standar.
class HCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const HCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(Pal.web ? 18 : 20),
        border: Pal.skin == 'karyawan' ? null : Border.all(color: p.line),
        boxShadow: Pal.skin == 'karyawan' ? const [] : p.shadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Muncul dengan fade + slide, berurutan lewat [index].
class Reveal extends StatelessWidget {
  final Widget child;
  final int index;
  const Reveal({super.key, required this.child, this.index = 0});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 420 + index * 70),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, (1 - v) * 18), child: c),
      ),
      child: child,
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final String? sub;
  final Widget? trailing;
  const SectionTitle(this.title, {super.key, this.sub, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: Fx.body(15, w: FontWeight.w800, color: p.ink)),
              if (sub != null) Padding(padding: const EdgeInsets.only(top: 2), child: Text(sub!, style: Fx.body(12, color: p.muted))),
            ]),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Kontrol segmen.
class Seg extends StatelessWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;
  const Seg({super.key, required this.labels, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < labels.length; i++)
            GestureDetector(
              onTap: () => onChanged(i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == selected ? p.surface : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  boxShadow: i == selected ? const [BoxShadow(color: Color(0x24000000), blurRadius: 4, offset: Offset(0, 1))] : null,
                ),
                child: Text(labels[i], style: Fx.body(12, w: FontWeight.w700, color: i == selected ? p.accd : p.muted)),
              ),
            ),
        ],
      ),
    );
  }
}

enum PillKind { ok, warn, bad, acc, mut }

class Pill extends StatelessWidget {
  final String text;
  final PillKind kind;
  final IconData? icon;
  const Pill(this.text, {super.key, this.kind = PillKind.mut, this.icon});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    late Color bg, fg;
    switch (kind) {
      case PillKind.ok:
        bg = p.okb;
        fg = p.ok;
        break;
      case PillKind.warn:
        bg = p.warnb;
        fg = p.warn;
        break;
      case PillKind.bad:
        bg = p.badb;
        fg = p.bad;
        break;
      case PillKind.acc:
        bg = p.accs;
        fg = p.accd;
        break;
      case PillKind.mut:
        bg = p.chip;
        fg = p.muted;
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: fg), const SizedBox(width: 4)],
        Text(text, style: Fx.body(11, w: FontWeight.w700, color: fg)),
      ]),
    );
  }
}

/// Legenda yang bisa diklik untuk menyembunyikan/menampilkan seri.
class LegendChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool off;
  final VoidCallback onTap;
  const LegendChip({super.key, required this.label, required this.color, required this.off, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: off ? .45 : 1,
        child: Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: BorderRadius.circular(99),
            border: Border.all(color: p.line),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(width: 10, height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
            const SizedBox(width: 7),
            Text(label,
                style: Fx.body(12, w: FontWeight.w600, color: p.ink).copyWith(decoration: off ? TextDecoration.lineThrough : null)),
          ]),
        ),
      ),
    );
  }
}

class InfoBox extends StatelessWidget {
  final String text;
  final IconData icon;
  const InfoBox(this.text, {super.key, this.icon = Icons.info_outline_rounded});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      child: Container(
        key: ValueKey(text),
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: p.soft, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.line)),
        child: Row(children: [
          Icon(icon, size: 18, color: p.accd),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: Fx.body(12.5, color: p.ink))),
        ]),
      ),
    );
  }
}

/// Baris batang horizontal interaktif (peringkat/rincian).
class HBarRow extends StatelessWidget {
  final String label, value;
  final double fraction;
  final Color color;
  final bool active;
  final int? rank;
  final int index;
  final VoidCallback onTap;
  const HBarRow({
    super.key,
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
    required this.active,
    required this.onTap,
    this.rank,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        decoration: BoxDecoration(color: active ? p.accs : Colors.transparent, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          if (rank != null) ...[
            Container(
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(8)),
              child: Text('$rank', style: Fx.body(11, w: FontWeight.w800, color: p.muted)),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(flex: 11, child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: Fx.body(12.5, w: FontWeight.w600, color: p.ink))),
          const SizedBox(width: 8),
          Expanded(
            flex: 10,
            child: LayoutBuilder(builder: (context, c) {
              return Container(
                height: 10,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(color: p.chip, borderRadius: BorderRadius.circular(6)),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: fraction.clamp(0.0, 1.0)),
                  duration: Duration(milliseconds: 600 + index * 70),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, __) => Container(
                    width: c.maxWidth * v,
                    height: 10,
                    decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.horizontal(right: Radius.circular(5))),
                  ),
                ),
              );
            }),
          ),
          const SizedBox(width: 10),
          Text(value, style: Fx.body(12.5, w: FontWeight.w800, color: p.ink)),
        ]),
      ),
    );
  }
}

/// Count-up angka dengan format kustom.
class CountText extends StatelessWidget {
  final double value;
  final String Function(double) format;
  final TextStyle style;
  const CountText({super.key, required this.value, required this.format, required this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(format(v), style: style),
    );
  }
}

class IconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  const IconBtn(this.icon, this.onTap, {super.key, this.tooltip});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: p.line)),
            child: Icon(icon, size: 20, color: p.ink),
          ),
        ),
      ),
    );
  }
}

class PinkButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final bool small;
  final bool busy;
  const PinkButton({super.key, required this.label, required this.onTap, this.icon, this.small = false, this.busy = false});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Container(
        height: small ? 40 : 52,
        padding: EdgeInsets.symmetric(horizontal: small ? 16 : 0),
        width: small ? null : double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(Pal.web ? 999 : (small ? 12 : 15)),
          color: Pal.web ? Pal.of(context).acc : null,
          gradient: Pal.web
              ? null
              : const LinearGradient(colors: [Color(0xFFE97AA8), Color(0xFFDE6495), Color(0xFFC94E83)]),
          boxShadow: [
            BoxShadow(
              color: Pal.web ? Pal.of(context).acc.withOpacity(0.35) : const Color(0x59DE6495),
              blurRadius: Pal.web ? 14 : 22,
              offset: Offset(0, Pal.web ? 6 : 9),
            ),
          ],
        ),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (busy)
            const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
          else ...[
            if (icon != null) ...[Icon(icon, size: 18, color: Colors.white), const SizedBox(width: 8)],
            Text(label, style: Fx.body(small ? 12.5 : 14, w: Pal.web ? FontWeight.w600 : FontWeight.w800, color: Colors.white, ls: Pal.web ? 0.3 : 0.6)),
          ],
        ]),
      ),
    );
  }
}

/// Bottom sheet bertema.
Future<T?> showHSheet<T>(BuildContext context, Widget Function(BuildContext) builder) {
  final p = Pal.of(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: p.surface,
    barrierColor: p.scrim,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (c) => Padding(
      padding: EdgeInsets.fromLTRB(22, 10, 22, 22 + MediaQuery.of(c).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(child: Container(width: 40, height: 4, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: p.line, borderRadius: BorderRadius.circular(4)))),
          builder(c),
        ]),
      ),
    ),
  );
}

class HField extends StatelessWidget {
  final String label, hint;
  final TextEditingController controller;
  final TextInputType? keyboard;
  const HField({super.key, required this.label, required this.hint, required this.controller, this.keyboard});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: Fx.body(12, w: FontWeight.w700, color: p.ink2)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: keyboard,
          style: Fx.body(14, color: p.ink),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: Fx.body(14, color: p.muted),
            filled: true,
            fillColor: p.soft,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.acc, width: 1.6)),
          ),
        ),
      ]),
    );
  }
}

class SearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const SearchField({super.key, required this.hint, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return TextField(
      onChanged: onChanged,
      style: Fx.body(14, color: p.ink),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: Fx.body(14, color: p.muted),
        prefixIcon: Icon(Icons.search_rounded, color: p.muted),
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.line)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.acc, width: 1.6)),
      ),
    );
  }
}

/// Header halaman.
class PageHead extends StatelessWidget {
  final String eyebrow, title, sub;
  final Widget? trailing;
  const PageHead({super.key, required this.eyebrow, required this.title, required this.sub, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = Pal.of(context);
    return Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(eyebrow.toUpperCase(), style: Fx.label(p.accd)),
          const SizedBox(height: 4),
          Text(title, style: Fx.disp(28, color: p.ink)),
          const SizedBox(height: 4),
          Text(sub, style: Fx.body(13, color: p.muted)),
        ]),
      ),
      if (trailing != null) trailing!,
    ]);
  }
}
