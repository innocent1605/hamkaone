import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/widgets/neu.dart';

/// Layar pembuka ±2 detik (bisa di-tap untuk langsung lanjut): logo
/// neumorphism yang "bernapas" (timbul ↔ tenggelam) dan tiga titik yang
/// bergantian tertekan. Tanpa teks status.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2000))
    ..repeat();
  Timer? _timer;
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), _finish);
  }

  void _finish() {
    if (_done) return;
    _done = true;
    _timer?.cancel();
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    return Scaffold(
      backgroundColor: c.bg,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _finish,
        child: Center(
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, _) {
              // 0..1..0 halus untuk efek napas.
              final breath = (1 - math.cos(_anim.value * 2 * math.pi)) / 2;
              final d = 4 + 8 * breath;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: c.bg,
                      borderRadius: BorderRadius.circular(34),
                      boxShadow: [
                        BoxShadow(
                            color: c.dark,
                            offset: Offset(d, d),
                            blurRadius: d * 2.2),
                        BoxShadow(
                            color: c.light,
                            offset: Offset(-d, -d),
                            blurRadius: d * 2.2),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Text('H',
                        style: TextStyle(
                            fontSize: 52,
                            fontWeight: FontWeight.w800,
                            color: c.primary
                                .withAlpha(160 + (95 * breath).round()))),
                  ),
                  const SizedBox(height: 36),
                  Text('HamkaOne',
                      style: hkText(context, size: 26, weight: FontWeight.w700)
                          .copyWith(letterSpacing: .4)),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [for (var i = 0; i < 3; i++) _dot(c, i)],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _dot(HkColors c, int i) {
    final phase = ((_anim.value * 3 - i) % 3);
    final on = phase < 1 ? math.sin(phase * math.pi) : 0.0;
    return Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.symmetric(horizontal: 7),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Color.lerp(c.bg, c.primary, on)!,
        boxShadow: [
          BoxShadow(
              color: c.dark,
              offset: Offset(2 - 2 * on, 2 - 2 * on),
              blurRadius: 4),
          BoxShadow(
              color: c.light,
              offset: Offset(-2 + 2 * on, -2 + 2 * on),
              blurRadius: 4),
        ],
      ),
    );
  }
}
