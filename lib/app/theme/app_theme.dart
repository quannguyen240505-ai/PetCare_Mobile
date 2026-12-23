import 'package:flutter/material.dart';
import 'package:petcare_mobile/shared/theme/layout_tokens.dart';
import 'package:petcare_mobile/shared/theme/petcare_colors.dart';

ThemeData petCareTheme({Brightness brightness = Brightness.light}) {
  final light = brightness == Brightness.light;
  final scheme = ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: PetCareColors.forest,
    primary: light ? PetCareColors.forest : const Color(0xffa8d9c3),
    onPrimary: light ? Colors.white : const Color(0xff102c21),
    primaryContainer: light ? PetCareColors.mint : const Color(0xff23483a),
    onPrimaryContainer: light ? PetCareColors.forest : const Color(0xffd4f0e3),
    surface: light ? PetCareColors.cream : const Color(0xff151e19),
    onSurface: light ? PetCareColors.ink : const Color(0xffedf4ed),
    onSurfaceVariant: light ? const Color(0xff52615a) : const Color(0xffbdccc2),
    surfaceContainerLowest: light ? Colors.white : const Color(0xff17231c),
    surfaceContainerLow: light
        ? const Color(0xfffffdf9)
        : const Color(0xff1e2a23),
    surfaceContainer: light ? const Color(0xfff8f3eb) : const Color(0xff27352d),
    outline: light ? const Color(0xff788780) : const Color(0xffa0b1a7),
    outlineVariant: light ? const Color(0xffe4dfd5) : const Color(0xff3d5045),
    tertiaryContainer: light
        ? const Color(0xfff8ecd5)
        : const Color(0xff534328),
    onTertiaryContainer: light
        ? const Color(0xff664624)
        : const Color(0xffffe2b0),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: 'Inter',
  );
  final text = base.textTheme;

  TextStyle heading(double size, double weight) => TextStyle(
    fontFamily: 'Nunito',
    fontSize: size,
    height: 1.18,
    fontVariations: [FontVariation('wght', weight)],
  );

  const body = TextStyle(fontFamily: 'Inter', height: 1.48);
  final typography = text.copyWith(
    headlineLarge: text.headlineLarge?.merge(heading(32, 850)),
    headlineMedium: text.headlineMedium?.merge(heading(28, 850)),
    headlineSmall: text.headlineSmall?.merge(heading(22, 800)),
    titleLarge: text.titleLarge?.merge(heading(22, 800)),
    titleMedium: text.titleMedium?.merge(heading(18, 800)),
    bodyLarge: text.bodyLarge?.merge(body.copyWith(fontSize: 16)),
    bodyMedium: text.bodyMedium?.merge(body.copyWith(fontSize: 14)),
    labelLarge: text.labelLarge?.copyWith(
      fontVariations: const [FontVariation('wght', 650)],
    ),
  );
  final control = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
  );
  final panel = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.panel),
  );
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppRadius.control),
    borderSide: BorderSide(color: scheme.outline),
  );
  const size = Size(0, 48);
  return base.copyWith(
    textTheme: typography,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      titleTextStyle: typography.titleLarge?.copyWith(color: scheme.onSurface),
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: outline,
      enabledBorder: outline,
      focusedBorder: outline.copyWith(
        borderSide: BorderSide(color: scheme.primary, width: 2),
      ),
      prefixIconColor: scheme.primary,
      errorMaxLines: 3,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: size,
        shape: control,
        textStyle: typography.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: size,
        shape: control,
        textStyle: typography.labelLarge,
        backgroundColor: scheme.surfaceContainerLowest,
        side: BorderSide(color: scheme.outline),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: size,
        shape: control,
        textStyle: typography.labelLarge,
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLow,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: panel.copyWith(side: BorderSide(color: scheme.outlineVariant)),
    ),
    dialogTheme: DialogThemeData(
      shape: panel,
      backgroundColor: scheme.surfaceContainerLow,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      indicatorColor: scheme.primaryContainer,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      labelTextStyle: WidgetStatePropertyAll(typography.labelMedium),
    ),
    dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: scheme.primary,
      linearTrackColor: scheme.primaryContainer,
    ),
  );
}
