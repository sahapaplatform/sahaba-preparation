import 'package:flutter/material.dart';

// Sahaba green identity (sampled from the logo). Change the brand color here only.

const kBrand = Color(0xFF0F6944);
const kBrandSoft = Color(0x1A0F6944);
const kBrandTint = Color(0xFFEFF6F1); // card/section fill on the brand side
const kInk = Color(0xFF1A2B22); // near-black with a green cast
const kMuted = Color(0xFF6B7A71);
const kLine = Color(0xFFE4EAE6); // hairline borders
const kBg = Color(0xFFF4F7F5); // app background

const kAmberSoft = Color(0xFFFFF3E0); // warning banner fill
const kAmberInk = Color(0xFF8A5A00); // warning banner text
const kDangerSoft = Color(0xFFFDECEC); // error banner fill
const kDangerInk = Color(0xFF9B1C1C); // error banner text
const kDanger = Color(0xFFDC2626); // destructive action / expired
const kWarn = Color(0xFFD97706); // near-expiry
const kDangerTint = Color(0xFFFEF2F2); // blocked-phone row fill

// Order status colors (used by the orders tab and the order sheet pill).
Color statusColor(String s) => switch (s) {
      'new' => const Color(0xFFD97706),
      'confirmed' => const Color(0xFF2563EB),
      'preparing' => const Color(0xFF7C3AED),
      'ready' => kBrand,
      'out_for_delivery' => const Color(0xFF0E7490),
      'delivered' => const Color(0xFF4B5563),
      'cancelled' => const Color(0xFFDC2626),
      _ => kMuted,
    };

// One place for the small colored pill used for statuses.
Widget statusPill(String label, Color color, {double fontSize = 12}) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: fontSize, fontWeight: FontWeight.w700, color: color)),
    );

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

// Shared branded app bar: سحابة logo next to the screen title.
PreferredSizeWidget brandedAppBar(String title, {PreferredSizeWidget? bottom}) {
  return AppBar(
    title: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/logo.png', height: 30),
        const SizedBox(width: 10),
        Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
      ],
    ),
    bottom: bottom,
  );
}
