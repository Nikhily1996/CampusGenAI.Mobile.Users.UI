import 'package:material_ui/material_ui.dart';

/// Shared typography hierarchy and helpers for CampusGenAI Teacher App.
abstract final class AppTypography {
  static TextTheme buildTextTheme(TextTheme base, ColorScheme colorScheme) {
    return base.copyWith(
      headlineSmall: base.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: colorScheme.onSurface,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: colorScheme.onSurface,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        height: 1.45,
        color: colorScheme.onSurface,
      ),
      bodySmall: base.bodySmall?.copyWith(
        height: 1.4,
        color: colorScheme.onSurfaceVariant,
      ),
      labelLarge: base.labelLarge?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0.1,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    );
  }

  /// Applies tabular numerals for aligned marks, roll numbers, and counts.
  static TextStyle? tabular(TextStyle? style) {
    return style?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
