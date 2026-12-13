import 'package:flutter/material.dart';

/// Semantic colors and surface tokens derived directly from the NeuroGuard
/// logo's medical navy (#072B5F / #0E3E6B) and clinical cyan-teal (#04909F / #1CB2BB).
@immutable
class ClinicalColors extends ThemeExtension<ClinicalColors> {
  const ClinicalColors({
    required this.canvas,
    required this.sidebar,
    required this.surface,
    required this.surfaceElevated,
    required this.surfaceSubtle,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.navy,
    required this.viewerBackdrop,
    required this.noTumor,
    required this.glioma,
    required this.meningioma,
    required this.pituitary,
    required this.warningBg,
    required this.warningBorder,
    required this.warningText,
  });

  final Color canvas;
  final Color sidebar;
  final Color surface;
  final Color surfaceElevated;
  final Color surfaceSubtle;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color navy;
  final Color viewerBackdrop;
  final Color noTumor;
  final Color glioma;
  final Color meningioma;
  final Color pituitary;
  final Color warningBg;
  final Color warningBorder;
  final Color warningText;

  static const ClinicalColors dark = ClinicalColors(
    canvas: Color(0xFF060D19),
    sidebar: Color(0xFF091324),
    surface: Color(0xFF0E1B30),
    surfaceElevated: Color(0xFF132541),
    surfaceSubtle: Color(0xFF0B1628),
    border: Color(0xFF1D3354),
    borderStrong: Color(0xFF2B4B78),
    textPrimary: Color(0xFFF0F6FC),
    textSecondary: Color(0xFFB4C6DC),
    textMuted: Color(0xFF7D95B3),
    accent: Color(0xFF1CC6D1),
    accentSoft: Color(0x1F1CC6D1),
    navy: Color(0xFF072B5F),
    viewerBackdrop: Color(0xFF03070E),
    noTumor: Color(0xFF10B981),
    glioma: Color(0xFFF43F5E),
    meningioma: Color(0xFFF59E0B),
    pituitary: Color(0xFFFB923C),
    warningBg: Color(0xFF101D2F),
    warningBorder: Color(0xFF223B5E),
    warningText: Color(0xFFBDD0E6),
  );

  static const ClinicalColors light = ClinicalColors(
    canvas: Color(0xFFF3F6FA),
    sidebar: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF8FAFD),
    surfaceSubtle: Color(0xFFEBF1F7),
    border: Color(0xFFD5E0EC),
    borderStrong: Color(0xFFB0C4DA),
    textPrimary: Color(0xFF0B1C33),
    textSecondary: Color(0xFF364D68),
    textMuted: Color(0xFF5D7490),
    accent: Color(0xFF047885),
    accentSoft: Color(0x1704909F),
    navy: Color(0xFF072B5F),
    viewerBackdrop: Color(0xFF050B14),
    noTumor: Color(0xFF059669),
    glioma: Color(0xFFDC2626),
    meningioma: Color(0xFFD97706),
    pituitary: Color(0xFFEA580C),
    warningBg: Color(0xFFEAF2F8),
    warningBorder: Color(0xFFC5D7E8),
    warningText: Color(0xFF233B57),
  );

  @override
  ClinicalColors copyWith({
    Color? canvas,
    Color? sidebar,
    Color? surface,
    Color? surfaceElevated,
    Color? surfaceSubtle,
    Color? border,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentSoft,
    Color? navy,
    Color? viewerBackdrop,
    Color? noTumor,
    Color? glioma,
    Color? meningioma,
    Color? pituitary,
    Color? warningBg,
    Color? warningBorder,
    Color? warningText,
  }) {
    return ClinicalColors(
      canvas: canvas ?? this.canvas,
      sidebar: sidebar ?? this.sidebar,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      border: border ?? this.border,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSoft: accentSoft ?? this.accentSoft,
      navy: navy ?? this.navy,
      viewerBackdrop: viewerBackdrop ?? this.viewerBackdrop,
      noTumor: noTumor ?? this.noTumor,
      glioma: glioma ?? this.glioma,
      meningioma: meningioma ?? this.meningioma,
      pituitary: pituitary ?? this.pituitary,
      warningBg: warningBg ?? this.warningBg,
      warningBorder: warningBorder ?? this.warningBorder,
      warningText: warningText ?? this.warningText,
    );
  }

  @override
  ClinicalColors lerp(ThemeExtension<ClinicalColors>? other, double t) {
    if (other is! ClinicalColors) return this;
    return ClinicalColors(
      canvas: Color.lerp(canvas, other.canvas, t)!,
      sidebar: Color.lerp(sidebar, other.sidebar, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      surfaceSubtle: Color.lerp(surfaceSubtle, other.surfaceSubtle, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      navy: Color.lerp(navy, other.navy, t)!,
      viewerBackdrop: Color.lerp(viewerBackdrop, other.viewerBackdrop, t)!,
      noTumor: Color.lerp(noTumor, other.noTumor, t)!,
      glioma: Color.lerp(glioma, other.glioma, t)!,
      meningioma: Color.lerp(meningioma, other.meningioma, t)!,
      pituitary: Color.lerp(pituitary, other.pituitary, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      warningBorder: Color.lerp(warningBorder, other.warningBorder, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
    );
  }
}

extension ClinicalThemeContext on BuildContext {
  ClinicalColors get clinical =>
      Theme.of(this).extension<ClinicalColors>() ?? ClinicalColors.dark;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}

class ClinicalTheme {
  const ClinicalTheme._();

  static ThemeData dark() => _build(Brightness.dark, ClinicalColors.dark);

  static ThemeData light() => _build(Brightness.light, ClinicalColors.light);

  static ThemeData _build(Brightness brightness, ClinicalColors c) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: isDark ? const Color(0xFF03141E) : Colors.white,
      primaryContainer: isDark ? const Color(0xFF0A3A4A) : const Color(0xFFCFF2F5),
      onPrimaryContainer: isDark ? const Color(0xFFBEF6FA) : const Color(0xFF033B44),
      secondary: isDark ? const Color(0xFF3B82F6) : c.navy,
      onSecondary: Colors.white,
      secondaryContainer: isDark ? const Color(0xFF102A54) : const Color(0xFFDCE8F7),
      onSecondaryContainer: isDark ? const Color(0xFFD4E4FA) : const Color(0xFF072B5F),
      error: c.glioma,
      onError: Colors.white,
      surface: c.surface,
      onSurface: c.textPrimary,
      onSurfaceVariant: c.textSecondary,
      outline: c.border,
      outlineVariant: c.border.withValues(alpha: 0.6),
    );

    final baseText =
        (isDark ? ThemeData.dark() : ThemeData.light()).textTheme.apply(
              bodyColor: c.textPrimary,
              displayColor: c.textPrimary,
            );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: c.canvas,
      dividerColor: c.border,
      textTheme: baseText.copyWith(
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: c.textPrimary,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
          color: c.textPrimary,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
          color: c.textPrimary,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: -0.1,
          color: c.textPrimary,
        ),
        titleSmall: baseText.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: c.textPrimary,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          height: 1.45,
          color: c.textSecondary,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          height: 1.4,
          color: c.textMuted,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.1,
        ),
        labelSmall: baseText.labelSmall?.copyWith(
          fontWeight: FontWeight.w600,
          letterSpacing: 0.4,
          color: c.textMuted,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.sidebar,
        foregroundColor: c.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: Border(bottom: BorderSide(color: c.border)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.accent,
          foregroundColor: isDark ? const Color(0xFF03141E) : Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textPrimary,
          side: BorderSide(color: c.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 13.5,
          ),
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.accent,
        inactiveTrackColor: c.borderStrong.withValues(alpha: 0.55),
        thumbColor: c.accent,
        overlayColor: c.accent.withValues(alpha: 0.16),
        trackHeight: 4,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return isDark ? const Color(0xFF03141E) : Colors.white;
          }
          return c.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return c.accent;
          return c.surfaceSubtle;
        }),
        trackOutlineColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.transparent;
          return c.borderStrong;
        }),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.surfaceElevated,
        contentTextStyle: TextStyle(color: c.textPrimary, fontSize: 13.5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: c.borderStrong),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A3154) : const Color(0xFF0B1C33),
          borderRadius: BorderRadius.circular(6),
        ),
        textStyle: const TextStyle(color: Colors.white, fontSize: 12),
      ),
      extensions: <ThemeExtension<dynamic>>[c],
    );
  }
}
