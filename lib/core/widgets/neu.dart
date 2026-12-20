import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../theme/app_theme.dart';
import '../theme/theme_controller.dart';
import '../utils/format.dart';

TextStyle hkText(BuildContext c, {double size = 14, FontWeight weight = FontWeight.w400, bool muted = false, Color? color}) =>
    TextStyle(fontSize: size, fontWeight: weight, color: color ?? (muted ? c.hk.muted : c.hk.text));

void toast(BuildContext context, String msg) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(content: Text(msg)));
}

Future<bool> confirmDialog(BuildContext context, String title, String body, String ok, {bool danger = false}) async {
  final c = context.hk;
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: c.bg,
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ok, style: TextStyle(color: danger ? c.bad : c.primary)),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Mobile: bottom sheet. Desktop (>= 900 dp): dialog tengah selebar 520 dp.
Future<void> showAdaptiveSheet(BuildContext context, WidgetBuilder builder) {
  final c = context.hk;
  if (context.isDesktop) {
    return showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: c.bg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: builder(ctx)),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: c.bg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => SafeArea(child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(20, 20, 20, 24), child: builder(ctx))),
  );
}

/// Kotak neumorphism. `inset` meniru efek tekan dengan gradien karena Flutter
/// tidak punya inner shadow bawaan.
class NeuBox extends StatelessWidget {
  const NeuBox({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 20,
    this.inset = false,
    this.selected = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final bool inset;

  /// Cekung + sorotan warna utama untuk item yang sedang dipilih.
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final r = BorderRadius.circular(radius);
    final deco = selected
        ? BoxDecoration(
            borderRadius: r,
            // Item terpilih: cekung + rona warna utama + garis tepi supaya jelas
            // berbeda, terutama di mode terang yang kontrasnya rendah.
            border: Border.all(color: c.primary.withAlpha(150), width: 1.4),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(Color.lerp(c.bg, c.dark, .6)!, c.primary, .10)!,
                Color.lerp(Color.lerp(c.bg, c.light, .6)!, c.primary, .06)!,
              ],
            ),
            boxShadow: [BoxShadow(color: c.primary.withAlpha(45), blurRadius: 12, spreadRadius: 1)],
          )
        : inset
            ? BoxDecoration(
                borderRadius: r,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(c.bg, c.dark, .6)!, Color.lerp(c.bg, c.light, .6)!],
                ),
              )
            : BoxDecoration(
            color: c.bg,
            borderRadius: r,
            boxShadow: [
              BoxShadow(color: c.dark, offset: const Offset(6, 6), blurRadius: 14),
              BoxShadow(color: c.light, offset: const Offset(-6, -6), blurRadius: 14),
            ],
          );
    final box = Container(padding: padding, decoration: deco, child: child);
    if (onTap == null) return box;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: box);
  }
}

class NeuIconButton extends StatelessWidget {
  const NeuIconButton({super.key, required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        button: true,
        child: NeuBox(
          radius: 24,
          padding: EdgeInsets.zero,
          onTap: onTap,
          child: SizedBox(width: 48, height: 48, child: Icon(icon, color: context.hk.text, size: 22)),
        ),
      );
}

class ThemeButton extends StatelessWidget {
  const ThemeButton({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return NeuIconButton(
      icon: dark ? Icons.wb_sunny_outlined : Icons.dark_mode_outlined,
      label: dark ? 'Ganti ke mode terang' : 'Ganti ke mode gelap',
      onTap: () => context.read<ThemeController>().set(dark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}

class HkChip extends StatelessWidget {
  const HkChip(this.label, {super.key, required this.selected, required this.onTap, this.dropdown = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Tampilkan panah kecil untuk chip yang membuka dropdown.
  final bool dropdown;

  @override
  Widget build(BuildContext context) => NeuBox(
        radius: 12,
        selected: selected,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        onTap: onTap,
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: hkText(context, size: 13.5, weight: FontWeight.w600, color: selected ? context.hk.primary : context.hk.muted)),
              if (dropdown) ...[
                const SizedBox(width: 2),
                Icon(Icons.arrow_drop_down, size: 20, color: selected ? context.hk.primary : context.hk.muted),
              ],
            ],
          ),
        ),
      );
}

class ChipSelect extends StatelessWidget {
  const ChipSelect({super.key, required this.options, required this.value, required this.onChanged, this.allowClear = false});
  final List<String> options;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool allowClear;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final o in options) HkChip(o, selected: o == value, onTap: () => onChanged(allowClear && o == value ? null : o)),
        ],
      );
}

enum TagKind { plain, ok, warn, bad, second }

class Tag extends StatelessWidget {
  const Tag(this.label, {super.key, this.kind = TagKind.plain});
  final String label;
  final TagKind kind;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final (fg, bg) = switch (kind) {
      TagKind.ok => (c.ok, c.okBg),
      TagKind.warn => (c.warn, c.warnBg),
      TagKind.bad => (c.bad, c.badBg),
      TagKind.second => (c.second, c.secondBg),
      TagKind.plain => (c.muted, Color.lerp(c.bg, c.dark, .5)!),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: fg, fontSize: 12.5, fontWeight: FontWeight.w600)),
    );
  }
}

class WarnBox extends StatelessWidget {
  const WarnBox(this.text, {super.key, this.severe = false});
  final String text;
  final bool severe;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final fg = severe ? c.bad : c.warn;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: severe ? c.badBg : c.warnBg, borderRadius: BorderRadius.circular(12)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: fg, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: TextStyle(color: fg, fontSize: 13, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, required this.onPressed, this.icon, this.danger = false});
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final fg = Theme.of(context).brightness == Brightness.dark ? const Color(0xFF0B1220) : Colors.white;
    return Material(
      color: danger ? c.bad : c.primary,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed,
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[Icon(icon, color: fg, size: 20), const SizedBox(width: 8)],
              Flexible(child: Text(label, style: TextStyle(color: fg, fontSize: 15, fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis)),
            ],
          ),
        ),
      ),
    );
  }
}

class SoftButton extends StatelessWidget {
  const SoftButton(this.label, {super.key, required this.onPressed, this.icon, this.color});
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fg = color ?? context.hk.text;
    return NeuBox(
      radius: 14,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      onTap: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, color: fg, size: 20), const SizedBox(width: 8)],
          Flexible(child: Text(label, style: TextStyle(color: fg, fontSize: 14.5, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
  }
}

class HkTextField extends StatelessWidget {
  const HkTextField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.number = false,
    this.money = false,
    this.decimal = false,
    this.maxLength,
    this.maxLines = 1,
    this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final bool number, money, decimal;
  final int? maxLength;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 16, bottom: 8), child: Text(label, style: hkText(context, size: 13, weight: FontWeight.w500, muted: true))),
        NeuBox(
          inset: true,
          radius: 12,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: TextField(
            controller: controller,
            maxLength: maxLength,
            maxLines: maxLines,
            onChanged: onChanged,
            keyboardType: decimal
                ? const TextInputType.numberWithOptions(decimal: true)
                : (number || money)
                    ? TextInputType.number
                    : (maxLines > 1 ? TextInputType.multiline : TextInputType.text),
            inputFormatters: [
              if (money) RupiahFormatter() else if (decimal) FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')) else if (number) FilteringTextInputFormatter.digitsOnly,
            ],
            style: hkText(context, size: 15),
            decoration: InputDecoration(border: InputBorder.none, hintText: hint, counterText: '', hintStyle: TextStyle(color: c.muted)),
          ),
        ),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(top: 24, bottom: 12), child: Text(text, style: hkText(context, size: 15, weight: FontWeight.w600)));
}

class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.subtitle, this.actions = const []});
  final String title;
  final String? subtitle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Row(
          children: [
            if (Navigator.of(context).canPop())
              Padding(padding: const EdgeInsets.only(right: 12), child: NeuIconButton(icon: Icons.arrow_back, label: 'Kembali', onTap: () => Navigator.of(context).pop())),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: hkText(context, size: 22, weight: FontWeight.w600)),
                  if (subtitle != null) Text(subtitle!, style: hkText(context, size: 13, muted: true)),
                ],
              ),
            ),
            for (final a in actions) Padding(padding: const EdgeInsets.only(left: 10), child: a),
          ],
        ),
      );
}

/// Isi halaman yang bisa di-scroll. `narrow` membatasi lebar 720 dp di tengah
/// untuk halaman form dan detail.
class HkPage extends StatelessWidget {
  const HkPage({super.key, required this.children, this.narrow = false});
  final List<Widget> children;
  final bool narrow;

  @override
  Widget build(BuildContext context) => ListView(
        padding: EdgeInsets.all(context.isDesktop ? 32 : 20),
        children: narrow && !context.isDesktop
            ? [Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)))]
            : children,
      );
}

/// Halaman shell memakai `HkPage` langsung; halaman yang dibuka lewat
/// Navigator.push dibungkus Scaffold sendiri.
Widget hkPage(BuildContext context, List<Widget> children, {bool narrow = false}) {
  final page = HkPage(narrow: narrow, children: children);
  return Navigator.of(context).canPop() ? Scaffold(body: SafeArea(child: page)) : page;
}

/// Grid kartu: jumlah kolom menyesuaikan lebar (kartu minimal `minWidth`).
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.children, this.minWidth = 340, this.gap = 14});
  final List<Widget> children;
  final double minWidth, gap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, box) {
          final cols = ((box.maxWidth + gap) / (minWidth + gap)).floor().clamp(1, 6).toInt();
          final w = (box.maxWidth - gap * (cols - 1)) / cols;
          return Wrap(spacing: gap, runSpacing: gap, children: [for (final c in children) SizedBox(width: w, child: c)]);
        },
      );
}

class EmptyNote extends StatelessWidget {
  const EmptyNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.symmetric(vertical: 32), child: Center(child: Text(text, textAlign: TextAlign.center, style: hkText(context, muted: true))));
}

Future<T?> pushPage<T>(BuildContext context, Widget page) =>
    Navigator.of(context).push<T>(MaterialPageRoute<T>(builder: (_) => page));
