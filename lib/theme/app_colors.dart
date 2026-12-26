import 'package:material_ui/material_ui.dart';

/// Core color tokens for CampusGenAI Teacher App.
abstract final class AppColors {
  /// Primary brand seed color (modern royal-cobalt blue).
  static const Color brandSeed = Color(0xFF1565C0);

  /// Secondary accent used in subtle brand gradients.
  static const Color brandAccentLight = Color(0xFF1E88E5);
  static const Color brandAccentDark = Color(0xFF64B5F6);
}

/// Semantic status colors exposed through [ThemeExtension] for light and dark mode.
@immutable
class AppStatusColors extends ThemeExtension<AppStatusColors> {
  const AppStatusColors({
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.neutralContainer,
    required this.onNeutralContainer,
  });

  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color neutralContainer;
  final Color onNeutralContainer;

  static const light = AppStatusColors(
    success: Color(0xFF1B7F4B),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFD7F5E3),
    onSuccessContainer: Color(0xFF0A3D22),
    warning: Color(0xFF9A6700),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFFEFC7),
    onWarningContainer: Color(0xFF4D3200),
    neutralContainer: Color(0xFFEAECEF),
    onNeutralContainer: Color(0xFF344054),
  );

  static const dark = AppStatusColors(
    success: Color(0xFF6CD49B),
    onSuccess: Color(0xFF06391F),
    successContainer: Color(0xFF124E2E),
    onSuccessContainer: Color(0xFFC8F3DA),
    warning: Color(0xFFF3C669),
    onWarning: Color(0xFF472D00),
    warningContainer: Color(0xFF624100),
    onWarningContainer: Color(0xFFFFE8B3),
    neutralContainer: Color(0xFF2D333B),
    onNeutralContainer: Color(0xFFD0D7DE),
  );

  @override
  AppStatusColors copyWith({
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? neutralContainer,
    Color? onNeutralContainer,
  }) {
    return AppStatusColors(
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      neutralContainer: neutralContainer ?? this.neutralContainer,
      onNeutralContainer: onNeutralContainer ?? this.onNeutralContainer,
    );
  }

  @override
  AppStatusColors lerp(ThemeExtension<AppStatusColors>? other, double t) {
    if (other is! AppStatusColors) return this;
    return AppStatusColors(
      success: Color.lerp(success, other.success, t)!,
      onSuccess: Color.lerp(onSuccess, other.onSuccess, t)!,
      successContainer: Color.lerp(successContainer, other.successContainer, t)!,
      onSuccessContainer: Color.lerp(
        onSuccessContainer,
        other.onSuccessContainer,
        t,
      )!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer: Color.lerp(
        onWarningContainer,
        other.onWarningContainer,
        t,
      )!,
      neutralContainer: Color.lerp(neutralContainer, other.neutralContainer, t)!,
      onNeutralContainer: Color.lerp(
        onNeutralContainer,
        other.onNeutralContainer,
        t,
      )!,
    );
  }
}

extension AppThemeColorsX on BuildContext {
  AppStatusColors get statusColors =>
      Theme.of(this).extension<AppStatusColors>() ?? AppStatusColors.light;
}
