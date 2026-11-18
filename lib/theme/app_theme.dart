import 'package:flutter/material.dart';

/// Palet modern perpaduan MyBCA (biru) dan Jenius (cyan/toska).
///
/// Latar sangat terang (#F4F7FA) membuat kartu putih terlihat lebih kontras,
/// sementara aksen biru-toska dipakai pada saldo dan tombol aksi utama.
/// Indikator kategori tetap memakai warna masing-masing agar rapi.
class AppColors {
  static const primary = Color(0xFF0060AF);
  static const primaryLight = Color(0xFF00A8E8);
  static const primaryTint = Color(0xFFE4F3FC);
  static const accent = Color(0xFF00A8E8);
  static const accentTint = Color(0xFFE0F7FD);
  static const bg = Color(0xFFF4F7FA);
  static const income = Color(0xFF12A594);
  static const expense = Color(0xFFE15759);
  static const textPrimary = Color(0xFF102A43);
  static const textSecondary = Color.fromARGB(255, 29, 49, 70);
  static const border = Color(0xFFDEE7EF);

  /// Gradasi lembut untuk kartu Sisa Saldo dan tombol aksi utama.
  static const gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [primary, primaryLight],
  );

  static const gradientSoft = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF0A6FC4), Color(0xFF16B8E8)],
  );
}

/// Bayangan tipis & elegan (subtle shadow) di atas latar terang.
const List<BoxShadow> cardShadow = [
  BoxShadow(
    color: Color(0x12102743),
    blurRadius: 18,
    spreadRadius: 0,
    offset: Offset(0, 6),
  ),
];

/// Bayangan lebih dalam khusus kartu gradasi.
const List<BoxShadow> elevatedShadow = [
  BoxShadow(
    color: Color(0x260060AF),
    blurRadius: 22,
    spreadRadius: -4,
    offset: Offset(0, 10),
  ),
];

/// Durasi mikro (<150ms) untuk tekanan tombol, sheet, dan transisi halus.
const Duration microDuration = Duration(milliseconds: 120);

/// Gerak halus untuk konten yang masuk (sheet/notifikasi).
const Curve microCurve = Curves.easeOutCubic;

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.primary,
    secondary: AppColors.primaryLight,
    surface: Colors.white,
  );

  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor: AppColors.bg,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    ),
    cardTheme: const CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(28)),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.bg,
      foregroundColor: AppColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: AppColors.textPrimary,
        fontSize: 19,
        fontWeight: FontWeight.w700,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
      ),
      labelStyle: const TextStyle(color: AppColors.textSecondary),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.primary,
        side: const BorderSide(color: AppColors.border),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.textPrimary,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      contentTextStyle: const TextStyle(color: Colors.white),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: AppColors.primaryTint,
      elevation: 0,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppColors.primary : AppColors.textSecondary,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? AppColors.primary : AppColors.textSecondary,
        );
      }),
    ),
  );
}
