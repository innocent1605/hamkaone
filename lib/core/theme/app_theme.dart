import 'package:flutter/material.dart';

/// Token warna neumorphism dari style.md bagian 7. Dipakai semua komponen
/// lewat `context.hk` supaya mode terang dan gelap bersumber dari satu tempat.
@immutable
class HkColors extends ThemeExtension<HkColors> {
  const HkColors({
    required this.bg,
    required this.light,
    required this.dark,
    required this.text,
    required this.muted,
    required this.line,
    required this.primary,
    required this.ok,
    required this.okBg,
    required this.warn,
    required this.warnBg,
    required this.bad,
    required this.badBg,
    required this.second,
    required this.secondBg,
  });

  final Color bg, light, dark, text, muted, line, primary;
  final Color ok, okBg, warn, warnBg, bad, badBg, second, secondBg;

  static const lightMode = HkColors(
    bg: Color(0xFFE6EAF3),
    light: Color(0xFFFFFFFF),
    dark: Color(0xFFC3CADB),
    text: Color(0xFF0F172A),
    muted: Color(0xFF5B6B82),
    line: Color(0xFFCFD6E4),
    primary: Color(0xFF2563EB),
    ok: Color(0xFF15803D),
    okBg: Color(0xFFD5F5E0),
    warn: Color(0xFFB45309),
    warnBg: Color(0xFFFDEBC4),
    bad: Color(0xFFB91C1C),
    badBg: Color(0xFFFBD9D9),
    second: Color(0xFF0369A1),
    secondBg: Color(0xFFD9ECF8),
  );

  static const darkMode = HkColors(
    bg: Color(0xFF2E3440),
    light: Color(0xFF3B4352),
    dark: Color(0xFF20252E),
    text: Color(0xFFF0F3F8),
    muted: Color(0xFFB4BDCC),
    line: Color(0xFF465063),
    primary: Color(0xFF82AAFF),
    ok: Color(0xFF34D399),
    okBg: Color(0xFF113B33),
    warn: Color(0xFFFBBF24),
    warnBg: Color(0xFF45340F),
    bad: Color(0xFFFB7185),
    badBg: Color(0xFF4A1A2A),
    second: Color(0xFF22D3EE),
    secondBg: Color(0xFF0E3A47),
  );

  @override
  HkColors copyWith() => this;

  // Perpindahan tema tidak dianimasikan, jadi lerp cukup memilih salah satu sisi.
  @override
  HkColors lerp(ThemeExtension<HkColors>? other, double t) =>
      other is HkColors && t >= 0.5 ? other : this;
}

extension HkContext on BuildContext {
  HkColors get hk => Theme.of(this).extension<HkColors>()!;

  /// Breakpoint desktop 900 dp (style.md bagian 7).
  bool get isDesktop => MediaQuery.sizeOf(this).width >= 900;
}

class AppTheme {
  static final light = _build(HkColors.lightMode, Brightness.light);
  static final dark = _build(HkColors.darkMode, Brightness.dark);

  static ThemeData _build(HkColors c, Brightness b) {
    final onPrimary = b == Brightness.dark ? const Color(0xFF0B1220) : Colors.white;
    return ThemeData(
      useMaterial3: true,
      brightness: b,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      dividerColor: c.line,
      extensions: [c],
      colorScheme: ColorScheme(
        brightness: b,
        primary: c.primary,
        onPrimary: onPrimary,
        secondary: c.primary,
        onSecondary: onPrimary,
        secondaryContainer: c.primary.withAlpha(45),
        onSecondaryContainer: c.primary,
        error: c.bad,
        onError: onPrimary,
        surface: c.bg,
        onSurface: c.text,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.text,
        contentTextStyle: TextStyle(color: c.bg, fontSize: 14),
      ),
    );
  }
}
