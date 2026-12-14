import 'package:material_ui/material_ui.dart';

import 'app_spacing.dart';

abstract final class AppColors {
  static const deepNavy = Color(0xFF102A43);
  static const oceanBlue = Color(0xFF1677A8);
  static const lightOceanBlue = Color(0xFF8CD3F0);
  static const warmIvory = Color(0xFFF7F3EA);
  static const white = Color(0xFFFFFFFF);
  static const lightCanvas = Color(0xFFF6F9FB);
  static const darkSurface = Color(0xFF142A3D);
  static const darkBackground = Color(0xFF081522);
  static const darkElevatedSurface = Color(0xFF1B344A);
  static const mutedText = Color(0xFF526477);
}

abstract final class AppTheme {
  static ThemeData get light => _create(Brightness.light);
  static ThemeData get dark => _create(Brightness.dark);

  static ThemeData _create(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.oceanBlue,
          brightness: brightness,
          primary: isLight ? AppColors.deepNavy : AppColors.lightOceanBlue,
          onPrimary: isLight ? AppColors.white : AppColors.deepNavy,
          secondary: isLight ? AppColors.oceanBlue : AppColors.lightOceanBlue,
          onSecondary: isLight ? AppColors.white : AppColors.deepNavy,
          tertiary: isLight ? AppColors.oceanBlue : AppColors.lightOceanBlue,
          surface: isLight ? AppColors.lightCanvas : AppColors.darkBackground,
        ).copyWith(
          onSurface: isLight ? AppColors.deepNavy : AppColors.white,
          onSurfaceVariant: isLight
              ? AppColors.mutedText
              : const Color(0xFFCBD8E2),
          surfaceContainerLowest: isLight
              ? AppColors.white
              : AppColors.darkBackground,
          surfaceContainerLow: isLight
              ? const Color(0xFFFBFCFD)
              : AppColors.darkSurface,
          surfaceContainer: isLight ? AppColors.white : AppColors.darkSurface,
          surfaceContainerHigh: isLight
              ? const Color(0xFFF0F4F7)
              : AppColors.darkElevatedSurface,
          surfaceContainerHighest: isLight
              ? AppColors.warmIvory
              : AppColors.darkElevatedSurface,
          outline: isLight ? const Color(0xFFB8C5CE) : const Color(0xFF60788B),
          outlineVariant: isLight
              ? const Color(0xFFD9E1E7)
              : const Color(0xFF344C60),
          inverseSurface: isLight ? AppColors.darkSurface : AppColors.white,
          inversePrimary: isLight
              ? AppColors.lightOceanBlue
              : AppColors.deepNavy,
          error: isLight ? const Color(0xFFB3261E) : const Color(0xFFFFB4AB),
        );
    final baseTextTheme = ThemeData(
      brightness: brightness,
      useMaterial3: true,
    ).textTheme;
    final textTheme = baseTextTheme
        .copyWith(
          displayLarge: baseTextTheme.displayLarge?.copyWith(
            fontFamily: 'serif',
          ),
          displayMedium: baseTextTheme.displayMedium?.copyWith(
            fontFamily: 'serif',
          ),
          displaySmall: baseTextTheme.displaySmall?.copyWith(
            fontFamily: 'serif',
          ),
          headlineLarge: baseTextTheme.headlineLarge?.copyWith(
            fontFamily: 'serif',
          ),
          headlineMedium: baseTextTheme.headlineMedium?.copyWith(
            fontFamily: 'serif',
          ),
          headlineSmall: baseTextTheme.headlineSmall?.copyWith(
            fontFamily: 'serif',
          ),
          titleLarge: baseTextTheme.titleLarge?.copyWith(fontFamily: 'serif'),
          bodyLarge: baseTextTheme.bodyLarge?.copyWith(height: 1.5),
          bodyMedium: baseTextTheme.bodyMedium?.copyWith(height: 1.45),
        )
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: scheme.surface,
      iconTheme: IconThemeData(color: scheme.onSurfaceVariant),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: isLight ? 1 : 0,
        shadowColor: AppColors.deepNavy.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 1,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.large),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.large),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surfaceContainer,
        indicatorColor: scheme.secondary.withValues(
          alpha: isLight ? 0.14 : 0.24,
        ),
        elevation: 2,
        height: 76,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.medium),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.medium),
          ),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.secondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.small),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: scheme.onSurfaceVariant),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        contentPadding: const EdgeInsets.all(AppSpacing.medium),
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIconColor: scheme.onSurfaceVariant,
        suffixIconColor: scheme.onSurfaceVariant,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.medium),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      visualDensity: VisualDensity.standard,
    );
  }
}
