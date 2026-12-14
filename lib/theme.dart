import 'package:flutter/material.dart';

const Color kBrand = Color(0xFF0F3D33);
const Color kBrandSoft = Color(0xFF0F6E5C);
const Color kBg = Color(0xFFF6F7F6);
const Color kLine = Color(0xFFECEEEC);
const Color kMuted = Color(0xFF667085);
const Color kInk = Color(0xFF101828);

const Map<String, String> kStatusLabels = {
  'new': 'جديد',
  'in_progress': 'جاري التوصيل',
  'done': 'تم التوصيل',
  'cancelled': 'ملغي',
};

Color statusColor(String s) {
  switch (s) {
    case 'in_progress':
      return const Color(0xFF175CD3);
    case 'done':
      return const Color(0xFF067647);
    case 'cancelled':
      return kMuted;
    default:
      return const Color(0xFFB54708);
  }
}

Color statusBg(String s) {
  switch (s) {
    case 'in_progress':
      return const Color(0xFFEAF1FF);
    case 'done':
      return const Color(0xFFE6F6EC);
    case 'cancelled':
      return const Color(0xFFF0F1F0);
    default:
      return const Color(0xFFFDF3E3);
  }
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kBrand);
  const radius = BorderRadius.all(Radius.circular(14));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme.copyWith(primary: kBrand, secondary: kBrandSoft),
    scaffoldBackgroundColor: kBg,
    appBarTheme: const AppBarTheme(
      backgroundColor: kBrand,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: true,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: Color(0xFFE7EFEC),
      labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: kLine)),
      enabledBorder: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide(color: kLine)),
      focusedBorder: OutlineInputBorder(
          borderRadius: radius, borderSide: BorderSide(color: kBrand, width: 1.6)),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

BoxDecoration cardDecoration() => BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: kLine),
    );
