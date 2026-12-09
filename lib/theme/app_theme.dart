import 'package:flutter/material.dart';

import 'app_colors.dart';

ThemeData buildAppTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.brand,
    primary: AppColors.brand,
    secondary: AppColors.lavender,
    surface: isDark ? Colors.black : AppColors.lavender,
    tertiary: AppColors.brand,
    brightness: brightness,
  );
  return ThemeData(
    scaffoldBackgroundColor: isDark ? Colors.black : Colors.white,
    useMaterial3: true,
    colorScheme: scheme,
    appBarTheme: const AppBarTheme(
      toolbarHeight: 50,
      backgroundColor: AppColors.brand,
      foregroundColor: Colors.white,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.brand,
      indicatorColor: Colors.white,
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return const IconThemeData(color: AppColors.brand, size: 32);
        }
        return const IconThemeData(color: Colors.white, size: 32);
      }),
    ),
    textTheme: const TextTheme(
      bodySmall: TextStyle(color: Colors.black87),
      labelSmall: TextStyle(color: Color(0xFF616161)),
    ),
  );
}
