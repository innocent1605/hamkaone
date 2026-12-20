import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/format.dart';

bool _reduceMotion(BuildContext c) => MediaQuery.disableAnimationsOf(c);

/// Teks angka yang menghitung naik dari 0 ke nilainya (mis. `12` atau
/// `Rp 190.000`). Kalau nilainya berubah, angka bergeser dari nilai lama ke
/// nilai baru. Teks yang bukan angka/rupiah ditampilkan apa adanya.
class CountUpText extends StatelessWidget {
  const CountUpText(this.text, {super.key, this.style, this.duration = const Duration(milliseconds: 800)});

  final String text;
  final TextStyle? style;
  final Duration duration;

  static final _pattern = RegExp(r'^(Rp )?(\d{1,3}(\.\d{3})*|\d+)$');

  @override
  Widget build(BuildContext context) {
    final m = _pattern.firstMatch(text);
    if (m == null || _reduceMotion(context)) return Text(text, style: style);
    final money = m.group(1) != null;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: digits(text).toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (_, v, __) {
        final n = v.round();
        return Text(money ? rp(n) : '$n', style: style);
      },
    );
  }
}

/// Memunculkan anak dengan fade + geser tipis ke atas. [index] memberi jeda
/// bertahap (maks 8 langkah) supaya deretan kartu muncul satu per satu.
class AppearIn extends StatefulWidget {
  const AppearIn({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<AppearIn> createState() => _AppearInState();
}

class _AppearInState extends State<AppearIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 380));
  late final Animation<double> _curve = CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  late final Animation<Offset> _slide = Tween(begin: const Offset(0, .08), end: Offset.zero).animate(_curve);
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    final ms = math.min(widget.index, 8) * 45;
    if (ms == 0) {
      _c.forward();
    } else {
      _timer = Timer(Duration(milliseconds: ms), () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return widget.child;
    return FadeTransition(opacity: _curve, child: SlideTransition(position: _slide, child: widget.child));
  }
}

/// Angka yang berganti dengan efek geser: naik saat bertambah, turun saat berkurang.
class AnimatedNumberSwap extends StatefulWidget {
  const AnimatedNumberSwap(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  State<AnimatedNumberSwap> createState() => _AnimatedNumberSwapState();
}

class _AnimatedNumberSwapState extends State<AnimatedNumberSwap> {
  int _dir = 1;

  @override
  void didUpdateWidget(AnimatedNumberSwap old) {
    super.didUpdateWidget(old);
    final a = int.tryParse(old.text), b = int.tryParse(widget.text);
    if (a != null && b != null && a != b) _dir = b > a ? 1 : -1;
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion(context)) return Text(widget.text, style: widget.style);
    final current = ValueKey<String>(widget.text);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      transitionBuilder: (child, anim) {
        final incoming = child.key == current;
        final begin = Offset(0, (incoming ? _dir : -_dir) * .6);
        return FadeTransition(
          opacity: anim,
          child: SlideTransition(position: Tween(begin: begin, end: Offset.zero).animate(anim), child: child),
        );
      },
      child: Text(widget.text, key: current, style: widget.style),
    );
  }
}
