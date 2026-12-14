import 'package:flutter/material.dart';

/// ألوان التطبيق. غيرها من هنا وهتتغير في كل الشاشات.
class AppColors {
  static const backgroundTop = Color(0xFFF3EFFF); // خلفية: بنفسجي فاتح
  static const backgroundBottom = Color(0xFFFFF1E6); // خلفية: خوخي فاتح
  static const card = Colors.white;
  static const cardBorder = Color(0xFFE3DCFF);
  static const accent = Color(0xFF6C4DF6); // اللون الأساسي (بنفسجي)
  static const tint = Color(0xFFEDE9FF); // خلفيات خفيفة
  static const ink = Color(0xFF1E1B3A); // لون الكتابة

  // ألوان مستويات النقط
  static const teal = Color(0xFF0E9F8E); // 200
  static const orange = Color(0xFFFF9F1C); // 400
  static const coral = Color(0xFFF04A58); // 600

  static Color levelColor(int points) => switch (points) {
        200 => teal,
        400 => orange,
        _ => coral,
      };

  static Color onLevelColor(int points) =>
      points == 400 ? ink : Colors.white;
}

ThemeData buildAppTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.accent,
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFFE2DAFF),
    onPrimaryContainer: AppColors.ink,
    secondaryContainer: const Color(0xFFFFE3A3),
    onSecondaryContainer: AppColors.ink,
    surface: Colors.white,
    onSurface: AppColors.ink,
    surfaceContainerLow: Colors.white,
    error: AppColors.coral,
  );

  final textTheme = ThemeData(brightness: Brightness.light).textTheme.apply(
        bodyColor: AppColors.ink,
        displayColor: AppColors.ink,
      );

  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.bold);

  return ThemeData(
    colorScheme: colors,
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: AppColors.ink,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: buttonShape,
        textStyle: buttonText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: buttonShape,
        side: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
    ),
  );
}
