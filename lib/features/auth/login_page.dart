import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/services/app_store.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/neu.dart';
import '../shell/shell_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage>
    with SingleTickerProviderStateMixin {
  Role _role = Role.admin;
  String _pin = '';
  String? _error;
  String? _flash; // tombol yang baru diketuk, dipakai untuk animasi ketukan
  Timer? _flashTimer;
  bool _locked = false; // input dikunci singkat selama animasi PIN salah
  late final AnimationController _shake = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void dispose() {
    _flashTimer?.cancel();
    _shake.dispose();
    super.dispose();
  }

  void _press(String k) {
    if (_locked) return;
    HapticFeedback.lightImpact();
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 140), () {
      if (mounted) setState(() => _flash = null);
    });
    setState(() {
      _flash = k;
      _error = null;
      if (k == '⌫') {
        if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
      } else if (_pin.length < 6) {
        _pin += k;
      }
    });
  }

  void _enter() {
    if (_locked || _pin.length < 4) return;
    HapticFeedback.lightImpact();
    resetSession(context);
    final err = context.read<AppStore>().login(_role, _pin);
    if (err != null) {
      // Titik PIN memerah dan bergoyang dulu, baru dikosongkan.
      HapticFeedback.heavyImpact();
      setState(() {
        _error = err;
        _locked = true;
      });
      _shake.forward(from: 0).whenComplete(() {
        if (!mounted) return;
        setState(() {
          _pin = '';
          _locked = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'];
    return Scaffold(
      body: SafeArea(
        child: Focus(
          autofocus: true,
          onKeyEvent: (_, e) {
            if (e is! KeyDownEvent) return KeyEventResult.ignored;
            final ch = e.character;
            if (ch != null && RegExp(r'^\d$').hasMatch(ch)) {
              _press(ch);
            } else if (e.logicalKey == LogicalKeyboardKey.backspace) {
              _press('⌫');
            } else if (e.logicalKey == LogicalKeyboardKey.enter) {
              _enter();
            } else {
              return KeyEventResult.ignored;
            }
            return KeyEventResult.handled;
          },
          child: Stack(
            children: [
              Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 380),
                    child: NeuBox(
                      radius: 28,
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('HamkaOne',
                              style: hkText(context,
                                  size: 26, weight: FontWeight.w700)),
                          const SizedBox(height: 4),
                          Text(storeName,
                              style: hkText(context, size: 13, muted: true)),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              for (final r in Role.values)
                                Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                        right: r == Role.staf ? 0 : 8),
                                    child: HkChip(r.short,
                                        selected: r == _role,
                                        onTap: () => setState(() {
                                              _role = r;
                                              _pin = '';
                                              _error = null;
                                            })),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 22),
                          Text('Masukkan PIN (4 sampai 6 digit)',
                              style: hkText(context, size: 13, muted: true)),
                          const SizedBox(height: 14),
                          AnimatedBuilder(
                            animation: _shake,
                            builder: (_, child) => Transform.translate(
                              offset: Offset(
                                  math.sin(_shake.value * math.pi * 6) *
                                      12 *
                                      (1 - _shake.value),
                                  0),
                              child: child,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < 6; i++)
                                  AnimatedScale(
                                    scale: i < _pin.length ? 1 : 0.8,
                                    duration: const Duration(milliseconds: 180),
                                    curve: Curves.easeOutBack,
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 150),
                                      width: 14,
                                      height: 14,
                                      margin: const EdgeInsets.symmetric(
                                          horizontal: 6),
                                      decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: i < _pin.length
                                              ? (_error != null
                                                  ? c.bad
                                                  : c.primary)
                                              : Color.lerp(
                                                  c.bg, c.dark, .7)),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(
                            height: 34,
                            child: Center(
                                child: Text(_error ?? '',
                                    style: TextStyle(
                                        color: c.bad, fontSize: 12.5))),
                          ),
                          GridView.count(
                            crossAxisCount: 3,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.6,
                            children: [
                              for (final k in keys)
                                k.isEmpty
                                    ? const SizedBox.shrink()
                                    : _KeyButton(
                                        label: k,
                                        flash: _flash == k,
                                        onTap: () => _press(k),
                                      ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Opacity(
                              opacity: _pin.length < 4 ? .45 : 1,
                              child: PrimaryButton('Masuk', onPressed: _enter)),
                          const SizedBox(height: 14),
                          Text('PIN demo: Owner dan Admin 1234, Staf 4821',
                              textAlign: TextAlign.center,
                              style: hkText(context, size: 12, muted: true)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const Positioned(top: 16, right: 16, child: ThemeButton()),
            ],
          ),
        ),
      ),
    );
  }
}


/// Tombol angka keypad dengan animasi ketukan: mengecil sedikit, berubah
/// cekung, dan angkanya menyala warna utama saat ditekan. [flash] dipakai
/// agar ketikan dari keyboard fisik juga tampil sebagai ketukan.
class _KeyButton extends StatefulWidget {
  const _KeyButton({required this.label, required this.onTap, this.flash = false});
  final String label;
  final VoidCallback onTap;
  final bool flash;

  @override
  State<_KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<_KeyButton> {
  bool _down = false;

  Future<void> _release() async {
    // Tahan sebentar supaya ketukan cepat tetap terlihat.
    await Future<void>.delayed(const Duration(milliseconds: 90));
    if (mounted) setState(() => _down = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.hk;
    final pressed = _down || widget.flash;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _down = true),
      onTapUp: (_) {
        widget.onTap();
        _release();
      },
      onTapCancel: () => setState(() => _down = false),
      child: AnimatedScale(
        scale: pressed ? 0.9 : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: NeuBox(
          radius: 14,
          padding: EdgeInsets.zero,
          selected: pressed,
          child: Center(
            child: AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 90),
              style: hkText(context,
                  size: 19,
                  weight: FontWeight.w600,
                  color: pressed ? c.primary : c.text),
              child: Text(widget.label),
            ),
          ),
        ),
      ),
    );
  }
}

// Dokumentasi: Halaman autentikasi pengguna
