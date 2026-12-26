import 'package:material_ui/material_ui.dart';

/// 8dp-grid spacing scale shared across all screens and widgets.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Minimum interactive touch target (Android 48dp / iOS 44pt).
  static const double minTouchTarget = 48;

  /// Default page horizontal padding.
  static const EdgeInsets screenPadding = EdgeInsets.symmetric(
    horizontal: lg,
    vertical: xl,
  );

  /// Max readable width for auth and form cards on tablets/web.
  static const double formMaxWidth = 440;
}

/// Consistent corner radius tokens.
abstract final class AppRadii {
  static const double chip = 10;
  static const double control = 12;
  static const double card = 16;
  static const double heroCard = 24;
  static const double pill = 999;

  static BorderRadius get controlBorder => BorderRadius.circular(control);
  static BorderRadius get cardBorder => BorderRadius.circular(card);
  static BorderRadius get heroCardBorder => BorderRadius.circular(heroCard);
  static BorderRadius get pillBorder => BorderRadius.circular(pill);
}
