// final c = context.colors;
// color : c.background


import 'package:flutter/material.dart';



@immutable
class AppColors {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.ink,
    required this.inkSoft,
    required this.muted,
    required this.outline,
    required this.outlineStrong,
    required this.primary,
    required this.primaryHover,
    required this.onPrimary,
    required this.primaryWash,
    required this.danger,
    required this.dangerWash,
    required this.success,
    required this.brandTop,
    required this.brandBottom,
    required this.chartBar,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;

  final Color ink;
  final Color inkSoft;
  final Color muted;

  final Color outline;
  final Color outlineStrong;

  final Color primary;
  final Color primaryHover;
  final Color onPrimary;
  final Color primaryWash;

  final Color danger;
  final Color dangerWash;
  final Color success;

  final Color brandTop;
  final Color brandBottom;



  final Color chartBar;

  static const light = AppColors(
    background:    Color(0xFFF1F4F6),
    surface:       Color(0xFFFFFFFF),
    surfaceMuted:  Color(0xFFF7F9FA),
    ink:           Color(0xFF101820),
    inkSoft:       Color(0xFF37474F),
    muted:         Color(0xFF697C86),
    outline:       Color(0xFFDCE4E8),
    outlineStrong: Color(0xFFC3CFD5),
    primary:       Color(0xFFB35F0A),
    primaryHover:  Color(0xFF97500A),
    onPrimary:     Color(0xFFFFFFFF),
    primaryWash:   Color(0xFFFBF0E4),
    danger:        Color(0xFFB3392B),
    dangerWash:    Color(0xFFFBEBE9),
    success:       Color(0xFF167240),
    brandTop:      Color(0xFF16232C),
    brandBottom:   Color(0xFF0A1218),
    chartBar:      Color(0xFFB35F0A),
  );

  static const dark = AppColors(
    background:    Color(0xFF0B1216),
    surface:       Color(0xFF141D23),
    surfaceMuted:  Color(0xFF1A252C),
    ink:           Color(0xFFE6EEF2),
    inkSoft:       Color(0xFFBFCED6),
    muted:         Color(0xFF869BA5),
    outline:       Color(0xFF243138),
    outlineStrong: Color(0xFF35464F),
    primary:       Color(0xFFE7913C),
    primaryHover:  Color(0xFFF2A659),
    onPrimary:     Color(0xFF231303),
    primaryWash:   Color(0xFF2B1E12),
    danger:        Color(0xFFE8776A),
    dangerWash:    Color(0xFF2E1A18),
    success:       Color(0xFF4FC085),
    brandTop:      Color(0xFF17242E),
    brandBottom:   Color(0xFF090F14),
    chartBar:      Color(0xFFD07A2A),
  );
}

extension AppColorsX on BuildContext {
  AppColors get colors =>
      Theme.of(this).brightness == Brightness.dark ? AppColors.dark : AppColors.light;
}
