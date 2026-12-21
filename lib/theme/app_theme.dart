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
    // All popups: screen wide, pushed to the top, 6px outside /
    // 6px inside horizontal padding.
    dialogTheme: const DialogThemeData(
      alignment: Alignment.topCenter,
      insetPadding: EdgeInsets.fromLTRB(6, 12, 6, 12),
      titlePadding: EdgeInsets.fromLTRB(6, 12, 6, 0),
      contentPadding: EdgeInsets.fromLTRB(6, 12, 6, 0),
      actionsPadding: EdgeInsets.fromLTRB(6, 0, 6, 6),
    ),
    textTheme: const TextTheme(
      bodySmall: TextStyle(color: Colors.black87),
      labelSmall: TextStyle(color: Color(0xFF616161)),
    ),
  );
}
