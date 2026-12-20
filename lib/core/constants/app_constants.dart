import 'package:flutter/cupertino.dart';

class AppConstants {
  // Accent
  static const Color primaryColor = Color(0xFF7B61FF);
  static const Color accentPinkColor = Color(0xFFFF5FA2);
  static const Color primarySurfaceColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFEDEBFF),
    darkColor: Color(0xFF232244),
  );

  // Surfaces
  static const Color backgroundColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFF5F7FC),
    darkColor: Color(0xFF0B0E14),
  );
  static const Color chromeBackgroundColor =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFF8FAFD),
        darkColor: Color(0xFF10141C),
      );
  static const Color surfaceColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFFFFF),
    darkColor: Color(0xFF171C25),
  );
  static const Color elevatedSurfaceColor =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFF0F4FA),
        darkColor: Color(0xFF1E2531),
      );
  static const Color tertiarySurfaceColor =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFE6ECF6),
        darkColor: Color(0xFF273042),
      );
  static const Color fieldBackgroundColor =
      CupertinoDynamicColor.withBrightness(
        color: Color(0xFFF3F6FB),
        darkColor: Color(0xFF10151D),
      );
  static const Color overlayColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF0F172A),
    darkColor: Color(0xFF000000),
  );

  // Text
  static const Color textColor = CupertinoColors.label;
  static const Color textSecondaryColor = CupertinoColors.secondaryLabel;
  static const Color textTertiaryColor = CupertinoColors.tertiaryLabel;

  // Borders
  static const Color borderColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFD8E0ED),
    darkColor: Color(0xFF303949),
  );
  static const Color strongBorderColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFC7D2E4),
    darkColor: Color(0xFF445063),
  );
  static const Color sectionLabelColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF7082A1),
    darkColor: Color(0xFF8596B5),
  );
  static const Color successColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFF218C5B),
    darkColor: Color(0xFF42B883),
  );
  static const Color successSurfaceColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFE7F5ED),
    darkColor: Color(0xFF163428),
  );
  static const Color warningSurfaceColor = CupertinoDynamicColor.withBrightness(
    color: Color(0xFFFFF3D9),
    darkColor: Color(0xFF403313),
  );

  // Text Styles
  static const TextStyle headingStyle = TextStyle(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    color: textColor,
  );

  static const TextStyle bodyStyle = TextStyle(fontSize: 16, color: textColor);

  // Padding
  static const double defaultPadding = 16.0;

  static Brightness keyboardAppearance(BuildContext context) {
    return CupertinoTheme.brightnessOf(context);
  }

  static Color resolve(BuildContext context, Color color) {
    return CupertinoDynamicColor.maybeResolve(color, context) ?? color;
  }

  static Color background(BuildContext context) =>
      resolve(context, backgroundColor);
  static Color chromeBackground(BuildContext context) =>
      resolve(context, chromeBackgroundColor);
  static Color surface(BuildContext context) => resolve(context, surfaceColor);
  static Color elevatedSurface(BuildContext context) =>
      resolve(context, elevatedSurfaceColor);
  static Color tertiarySurface(BuildContext context) =>
      resolve(context, tertiarySurfaceColor);
  static Color fieldBackground(BuildContext context) =>
      resolve(context, fieldBackgroundColor);
  static Color primarySurface(BuildContext context) =>
      resolve(context, primarySurfaceColor);
  static Color textPrimary(BuildContext context) => resolve(context, textColor);
  static Color textSecondary(BuildContext context) =>
      resolve(context, textSecondaryColor);
  static Color textTertiary(BuildContext context) =>
      resolve(context, textTertiaryColor);
  static Color border(BuildContext context) => resolve(context, borderColor);
  static Color strongBorder(BuildContext context) =>
      resolve(context, strongBorderColor);
  static Color sectionLabel(BuildContext context) =>
      resolve(context, sectionLabelColor);
  static Color overlay(BuildContext context) => resolve(context, overlayColor);

  static List<BoxShadow> cardShadow(BuildContext context) {
    final isDark = CupertinoTheme.brightnessOf(context) == Brightness.dark;
    return [
      BoxShadow(
        color: (isDark ? CupertinoColors.black : const Color(0xFF172033))
            .withValues(alpha: isDark ? 0.22 : 0.08),
        blurRadius: isDark ? 18 : 24,
        offset: Offset(0, isDark ? 10 : 12),
      ),
    ];
  }

  // ── Brand (v1.1) ──
  /// Ana vurgu gradyanı: CTA butonları, seçili kartlar, rozetler.
  static const LinearGradient accentGradient = LinearGradient(
    colors: [Color(0xFF7B61FF), Color(0xFFB45CF0), Color(0xFFFF5FA2)],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Onboarding ve paywall gibi her zaman koyu görünen ekranlar.
  static const Color immersiveBackground = Color(0xFF0B0B12);
  static const Color immersiveSurface = Color(0xFF17171F);
  static const Color immersiveBorder = Color(0xFF2A2A36);

  // Köşe yarıçapları
  static const double radiusS = 12;
  static const double radiusM = 16;
  static const double radiusL = 24;
}
