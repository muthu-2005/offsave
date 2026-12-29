import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

abstract final class AppColors {
  static const green = Color(0xFF0A7D4F);
  static const greenDeep = Color(0xFF07573A);
  static const mint = Color(0xFFEDF7F2);
  static const ink = Color(0xFF12211A);
  static const muted = Color(0xFF5A6C62);
  static const line = Color(0xFFDBE6E0);
  static const danger = Color(0xFFB3261E);
}

abstract final class AppTheme {
  static const gutter = 20.0;
  static const radius = 18.0;

  /// Figtree is a variable font, so the weight axis is set explicitly.
  static TextStyle text(double size, int weight, {double height = 1.35, Color color = AppColors.ink}) =>
      TextStyle(
        fontFamily: 'Figtree',
        fontSize: size,
        height: height,
        color: color,
        letterSpacing: size >= 22 ? -0.4 : 0,
        fontWeight: FontWeight.values[weight ~/ 100 - 1],
        fontVariations: [FontVariation.weight(weight.toDouble())],
      );

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(seedColor: AppColors.green).copyWith(
      primary: AppColors.green,
      onPrimary: Colors.white,
      primaryContainer: AppColors.mint,
      onPrimaryContainer: AppColors.greenDeep,
      surface: Colors.white,
      onSurface: AppColors.ink,
      onSurfaceVariant: AppColors.muted,
      outline: AppColors.line,
      outlineVariant: AppColors.line,
      error: AppColors.danger,
      surfaceTint: Colors.transparent,
    );
    final button = text(16, 600);
    const buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14)));
    return ThemeData(
      colorScheme: scheme,
      fontFamily: 'Figtree',
      scaffoldBackgroundColor: Colors.white,
      textTheme: TextTheme(
        displaySmall: text(34, 700, height: 1.1),
        headlineMedium: text(26, 700, height: 1.2),
        titleLarge: text(21, 700, height: 1.25),
        titleMedium: text(16, 600),
        titleSmall: text(14, 600),
        bodyLarge: text(16, 400, height: 1.45),
        bodyMedium: text(14.5, 400, height: 1.45, color: AppColors.muted),
        bodySmall: text(13, 400, color: AppColors.muted),
        labelLarge: button,
        labelMedium: text(12.5, 600),
        labelSmall: text(11.5, 600),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: gutter,
        titleTextStyle: text(24, 700),
        systemOverlayStyle: overlay,
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line, thickness: 1, space: 1),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: Colors.white,
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: AppColors.line),
          borderRadius: BorderRadius.all(Radius.circular(radius)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(64, 52), textStyle: button, shape: buttonShape),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          textStyle: button,
          shape: buttonShape,
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48), textStyle: text(15, 600)),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(text(14.5, 600)),
          side: const WidgetStatePropertyAll(BorderSide(color: AppColors.line)),
          minimumSize: const WidgetStatePropertyAll(Size(0, 46)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.mint : Colors.white,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? AppColors.greenDeep : AppColors.muted,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.mint,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? text(12, 600, color: AppColors.greenDeep)
              : text(12, 500, color: AppColors.muted),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected) ? AppColors.green : AppColors.muted,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        titleTextStyle: text(20, 700),
        contentTextStyle: text(15, 400, height: 1.45, color: AppColors.muted),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(22))),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: text(14.5, 500, color: Colors.white),
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(14))),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.green,
        linearTrackColor: AppColors.mint,
      ),
    );
  }

  static const overlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  );
}
