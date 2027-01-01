import 'package:material_ui/material_ui.dart';

enum CockpitThemeId {
  amoledNight('AMOLED Night'),
  daylightContrast('Daylight High-Contrast');

  const CockpitThemeId(this.label);
  final String label;
}

enum AccentSwatchId {
  bladeRed('Blade Red', Color(0xFFFF1E3C), Color(0xFF050608)),
  apexOrange('Apex Orange', Color(0xFFFF7A00), Color(0xFF050608)),
  nitroLime('Nitro Lime', Color(0xFFB8FF00), Color(0xFF050608)),
  trackCyan('Track Cyan', Color(0xFF00E5FF), Color(0xFF050608)),
  stealthWhite('Stealth White', Color(0xFFFFFFFF), Color(0xFF050608));

  const AccentSwatchId(this.label, this.color, this.onContrast);
  final String label;
  final Color color;
  final Color onContrast;
}

enum SpeedUnit {
  kmh('KM/H', '100'),
  mph('MPH', '60');

  const SpeedUnit(this.label, this.accelLabel);
  final String label;
  final String accelLabel;
}

class CockpitPalette {
  const CockpitPalette({
    required this.bg,
    required this.panel,
    required this.panelStrong,
    required this.border,
    required this.textPrimary,
    required this.textSoft,
    required this.textDim,
    required this.tickOff,
    required this.trackBg,
    required this.accent,
    required this.accentOnContrast,
    required this.ok,
    required this.warn,
    required this.danger,
    required this.isDark,
  });

  final Color bg;
  final Color panel;
  final Color panelStrong;
  final Color border;
  final Color textPrimary;
  final Color textSoft;
  final Color textDim;
  final Color tickOff;
  final Color trackBg;
  final Color accent;
  final Color accentOnContrast;
  final Color ok;
  final Color warn;
  final Color danger;
  final bool isDark;

  factory CockpitPalette.resolve(
    CockpitThemeId theme,
    AccentSwatchId swatch,
  ) {
    if (theme == CockpitThemeId.daylightContrast) {
      return CockpitPalette(
        bg: const Color(0xFFE7ECF2),
        panel: const Color(0xEBFFFFFF),
        panelStrong: const Color(0xFAFFFFFF),
        border: const Color(0x2E0F172A),
        textPrimary: const Color(0xFF07090C),
        textSoft: const Color(0xFF334155),
        textDim: const Color(0xFF64748B),
        tickOff: const Color(0x210F172A),
        trackBg: const Color(0x1F0F172A),
        accent: swatch.color == const Color(0xFFFFFFFF)
            ? const Color(0xFF0F172A)
            : swatch.color,
        accentOnContrast: Colors.white,
        ok: const Color(0xFF059669),
        warn: const Color(0xFFD97706),
        danger: const Color(0xFFFF1E3C),
        isDark: false,
      );
    }

    return CockpitPalette(
      bg: const Color(0xFF050608),
      panel: const Color(0xC70E1117),
      panelStrong: const Color(0xEB0A0C10),
      border: const Color(0x22FFFFFF),
      textPrimary: const Color(0xFFF8FAFC),
      textSoft: const Color(0xFF94A3B8),
      textDim: const Color(0xFF525D6F),
      tickOff: const Color(0x1CFFFFFF),
      trackBg: const Color(0x14FFFFFF),
      accent: swatch.color,
      accentOnContrast: swatch.onContrast,
      ok: const Color(0xFF00E5A0),
      warn: const Color(0xFFFF8A00),
      danger: const Color(0xFFFF1E3C),
      isDark: true,
    );
  }
}

class AppSettings {
  const AppSettings({
    this.themeId = CockpitThemeId.amoledNight,
    this.accentId = AccentSwatchId.bladeRed,
    this.unit = SpeedUnit.kmh,
  });

  final CockpitThemeId themeId;
  final AccentSwatchId accentId;
  final SpeedUnit unit;

  CockpitPalette get palette => CockpitPalette.resolve(themeId, accentId);

  AppSettings copyWith({
    CockpitThemeId? themeId,
    AccentSwatchId? accentId,
    SpeedUnit? unit,
  }) {
    return AppSettings(
      themeId: themeId ?? this.themeId,
      accentId: accentId ?? this.accentId,
      unit: unit ?? this.unit,
    );
  }
}
