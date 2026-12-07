import 'package:flutter/material.dart';

import './app_colors.dart';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: kBrand,
    primary: kBrand,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'sans',
    scaffoldBackgroundColor: kBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: kLine,
      centerTitle: false,
      titleTextStyle:
          TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: kInk),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: kLine),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: kBrand.withValues(alpha: 0.12),
      elevation: 8,
      shadowColor: Colors.black26,
      height: 68,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? kBrand : kMuted)),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontSize: 12,
          fontWeight:
              states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? kBrand : kMuted)),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: kBrand,
      unselectedLabelColor: kMuted,
      labelStyle: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
      unselectedLabelStyle:
          TextStyle(fontWeight: FontWeight.w500, fontSize: 13.5),
      indicatorColor: kBrand,
      dividerColor: kLine,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) =>
          s.contains(WidgetState.selected) ? kBrand : const Color(0xFFCBD5CE)),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kBrand,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 46),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: kBrand),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      hintStyle: const TextStyle(color: kMuted),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kLine)),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: kBrand, width: 1.6)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: Color(0xFFDC2626))),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      backgroundColor: kInk,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titleTextStyle: const TextStyle(
          fontSize: 18, fontWeight: FontWeight.w800, color: kInk),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    ),
    listTileTheme: const ListTileThemeData(
      iconColor: kMuted,
      textColor: kInk,
      titleTextStyle: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: kInk),
      subtitleTextStyle: TextStyle(fontSize: 13, color: kMuted),
    ),
    dividerTheme: const DividerThemeData(color: kLine, thickness: 1, space: 1),
    chipTheme: ChipThemeData(
      backgroundColor: kBrandTint,
      labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: kInk),
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: kBrand),
    timePickerTheme: TimePickerThemeData(
      dialHandColor: kBrand,
      hourMinuteTextColor: kBrand,
      dayPeriodColor: kBrand.withValues(alpha: 0.12),
    ),
  );
}
