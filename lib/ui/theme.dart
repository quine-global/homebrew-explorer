import 'package:material_ui/material_ui.dart';

/// The app's colours: mint, with ice blue, like the website.
///
/// Set by hand where it shows, as a scheme made from a seed alone comes out
/// a greyish green with a hard red.
ThemeData appTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  const mint = Color(0xFFA8EBCC);
  const onMint = Color(0xFF0A3A2A);

  // For small text, which the brighter primary is too pale for.
  final text = light ? const Color(0xFF0B7455) : mint;

  final seeded = ColorScheme.fromSeed(
    seedColor: const Color(0xFF5FD3A8),
    brightness: brightness,
  );
  final scheme = light
      ? seeded.copyWith(
          surface: const Color(0xFFF1FCFA),
          surfaceContainer: const Color(0xFFFAFFFE),
          surfaceContainerHigh: const Color(0xFFFAFFFE),
          surfaceContainerHighest: const Color(0xFFDCF3EC),
          primary: const Color(0xFF129C79),
          onPrimaryContainer: text,
          secondaryContainer: const Color(0xFFB4F0D6),
          onSecondaryContainer: onMint,
          tertiary: const Color(0xFF23708F),
          tertiaryContainer: const Color(0xFF1F7CA3),
          onTertiaryContainer: Colors.white,
          error: const Color(0xFFB0435E),
          errorContainer: const Color(0xFFFBE6EA),
          onErrorContainer: const Color(0xFF5C1A2C),
          outlineVariant: const Color(0xFFBFE6DA),
        )
      : seeded.copyWith(
          surface: const Color(0xFF0B1715),
          surfaceContainer: const Color(0xFF142622),
          surfaceContainerHigh: const Color(0xFF142622),
          surfaceContainerHighest: const Color(0xFF1E3831),
          primary: mint,
          onPrimary: onMint,
          onPrimaryContainer: text,
          secondaryContainer: const Color(0xFF1D5C47),
          onSecondaryContainer: const Color(0xFFD2F8E8),
          tertiary: const Color(0xFFA9DDF3),
          tertiaryContainer: const Color(0xFFA9DDF3),
          onTertiaryContainer: const Color(0xFF0B3344),
          error: const Color(0xFFF2A9B9),
          errorContainer: const Color(0xFF4A2230),
          onErrorContainer: const Color(0xFFFBDCE3),
          outlineVariant: const Color(0xFF24423A),
        );

  return ThemeData(
    colorScheme: scheme,
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        // Null leaves a disabled button its usual grey.
        backgroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? null : mint,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? null : onMint,
        ),
        iconColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.disabled) ? null : onMint,
        ),
        overlayColor: WidgetStatePropertyAll(onMint.withValues(alpha: .08)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: text),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(foregroundColor: text),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? mint : null,
      ),
      checkColor: const WidgetStatePropertyAll(onMint),
    ),
    listTileTheme: ListTileThemeData(
      selectedColor: text,
      iconColor: WidgetStateColor.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.onSurfaceVariant,
      ),
    ),
    tabBarTheme: TabBarThemeData(labelColor: text),
    // Only counts what can be upgraded: news, not an error.
    badgeTheme: BadgeThemeData(
      backgroundColor: scheme.tertiaryContainer,
      textColor: scheme.onTertiaryContainer,
    ),
  );
}
