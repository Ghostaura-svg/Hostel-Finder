import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Fixed selectable Hostel Finder colour palettes (chosen inside Profile → Appearance).
/// No automatic clock/time-based theme switching inside the mobile app.
enum HhPaletteId {
  day('day', 'Daytime'),
  morning('morning', 'Morning'),
  sunset('sunset', 'Sunset'),
  night('night', 'Night'),
  forest('forest', 'Forest'),
  mint('mint', 'Mint'),
  ocean('ocean', 'Ocean'),
  amber('amber', 'Amber');

  final String key;
  final String label;

  const HhPaletteId(this.key, this.label);

  static HhPaletteId fromKey(String? raw) {
    for (final p in values) {
      if (p.key == raw) return p;
    }
    return HhPaletteId.day;
  }
}

/// Dynamic palette tokens exposed via `Theme.of(context).extension<HhPaletteTokens>()`.
class HhPaletteTokens extends ThemeExtension<HhPaletteTokens> {
  final HhPaletteId id;
  final bool isDark;
  final Color ink;
  final Color muted;
  final Color hl;
  final Color hlText;
  final Color page;
  final Color surface;
  final Color subtle;
  final Color sky;
  final Color line;
  final Color tint;
  final Color glow;
  final Color night;
  final Color btnGradStart;
  final Color btnGradEnd;
  final Color btnInk;

  const HhPaletteTokens({
    required this.id,
    this.isDark = false,
    required this.ink,
    this.muted = const Color(0xFF565E5A),
    required this.hl,
    required this.hlText,
    required this.page,
    required this.surface,
    required this.subtle,
    required this.sky,
    required this.line,
    required this.tint,
    required this.glow,
    required this.night,
    required this.btnGradStart,
    required this.btnGradEnd,
    required this.btnInk,
  });

  LinearGradient get actionGradient => LinearGradient(
        begin: const Alignment(-0.9, -0.4),
        end: const Alignment(0.95, 0.5),
        colors: [btnGradStart, btnGradEnd],
      );

  LinearGradient get cardGradient => LinearGradient(
        begin: const Alignment(-0.85, -0.85),
        end: const Alignment(0.9, 0.9),
        colors: id == HhPaletteId.amber
            ? const [Color(0xFF522904), Color(0xFF874305), Color(0xFFAA5200)]
            : id == HhPaletteId.night
                ? const [Color(0xFF162A4B), Color(0xFF1E3863), Color(0xFF28497E)]
                : [night, ink, Color.lerp(ink, hl, 0.42)!],
      );

  static HhPaletteTokens forPalette(HhPaletteId id) {
    switch (id) {
      case HhPaletteId.morning:
        const ink = Color(0xFF123D35);
        const hl = Color(0xFFF09A19);
        const btn = Color(0xFF087F67);
        return const HhPaletteTokens(
          id: HhPaletteId.morning,
          ink: ink,
          muted: Color(0xFF425D57),
          hl: hl,
          hlText: Color(0xFFC4680A),
          page: Color(0xFFF6FCFA),
          surface: Color(0xFFFFFFFF),
          subtle: Color(0xFFE7F4F0),
          sky: Color(0xFFD9F0FA),
          line: Color(0xFFCDE2DC),
          tint: Color(0xFFE6F5F0),
          glow: Color(0xFFFFD76A),
          night: Color(0xFF0C2A24),
          btnGradStart: btn,
          btnGradEnd: Color(0xFF0A9377),
          btnInk: Colors.white,
        );
      case HhPaletteId.sunset:
        const ink = Color(0xFF24172E);
        const hl = Color(0xFFB83E10);
        return const HhPaletteTokens(
          id: HhPaletteId.sunset,
          ink: ink,
          muted: Color(0xFF56425E),
          hl: hl,
          hlText: Color(0xFFA6340E),
          page: Color(0xFFFFEFE2),
          surface: Color(0xFFFFFBF7),
          subtle: Color(0xFFF8E2D4),
          sky: Color(0xFFFFC1A3),
          line: Color(0xFFE4C6B8),
          tint: Color(0xFFFDE5D8),
          glow: Color(0xFFFF8F5A),
          night: Color(0xFF1B1226),
          btnGradStart: Color(0xFFCC4A16),
          btnGradEnd: hl,
          btnInk: Colors.white,
        );
      case HhPaletteId.night:
        return const HhPaletteTokens(
          id: HhPaletteId.night,
          isDark: true,
          ink: Color(0xFFF3F6FF),
          muted: Color(0xFFB7C5DC),
          hl: Color(0xFFFFB454),
          hlText: Color(0xFFFFC173),
          page: Color(0xFF091426),
          surface: Color(0xFF10203B),
          subtle: Color(0xFF162A4B),
          sky: Color(0xFF1D3762),
          line: Color(0xFF263F68),
          tint: Color(0xFF1C3357),
          glow: Color(0xFFFFD47D),
          night: Color(0xFF070F1E),
          btnGradStart: Color(0xFFFFB85E),
          btnGradEnd: Color(0xFFFFAA45),
          btnInk: Color(0xFF0D1524),
        );
      case HhPaletteId.forest:
        const ink = Color(0xFF0B1F17);
        const hl = Color(0xFF16A34A);
        return HhPaletteTokens(
          id: id,
          ink: ink,
          muted: const Color(0xFF42594F),
          hl: hl,
          hlText: const Color(0xFF15803D),
          page: const Color(0xFFF1FAF6),
          surface: const Color(0xFFFFFFFF),
          subtle: const Color(0xFFE6F4EC),
          sky: const Color(0xFFD7F2E3),
          line: ink.withValues(alpha: 0.16),
          tint: Color.lerp(Colors.white, hl, 0.11)!,
          glow: Color.lerp(Colors.white, hl, 0.60)!,
          night: Color.lerp(Colors.black, ink, 0.82)!,
          btnGradStart: ink,
          btnGradEnd: const Color(0xFF15803D),
          btnInk: Colors.white,
        );
      case HhPaletteId.ocean:
        const ink = Color(0xFF0A1F3D);
        const hl = Color(0xFF2563EB);
        return HhPaletteTokens(
          id: id,
          ink: ink,
          muted: const Color(0xFF465A76),
          hl: hl,
          hlText: hl,
          page: const Color(0xFFF5F8FF),
          surface: const Color(0xFFFFFFFF),
          subtle: const Color(0xFFEAF0FE),
          sky: const Color(0xFFDDE8FF),
          line: ink.withValues(alpha: 0.16),
          tint: Color.lerp(Colors.white, hl, 0.11)!,
          glow: Color.lerp(Colors.white, hl, 0.60)!,
          night: Color.lerp(Colors.black, ink, 0.82)!,
          btnGradStart: ink,
          btnGradEnd: hl,
          btnInk: Colors.white,
        );
      case HhPaletteId.mint:
        const ink = Color(0xFF07332E);
        const hl = Color(0xFF0D9488);
        return HhPaletteTokens(
          id: id,
          ink: ink,
          muted: const Color(0xFF3E615C),
          hl: hl,
          hlText: const Color(0xFF0F766E),
          page: const Color(0xFFEFFCF8),
          surface: const Color(0xFFFFFFFF),
          subtle: const Color(0xFFE2F6F0),
          sky: const Color(0xFFD2F3EA),
          line: ink.withValues(alpha: 0.16),
          tint: Color.lerp(Colors.white, hl, 0.11)!,
          glow: Color.lerp(Colors.white, hl, 0.60)!,
          night: Color.lerp(Colors.black, ink, 0.82)!,
          btnGradStart: ink,
          btnGradEnd: hl,
          btnInk: Colors.white,
        );
      case HhPaletteId.amber:
        const ink = Color(0xFF0F172A);
        const hl = Color(0xFFF59E0B);
        return HhPaletteTokens(
          id: id,
          ink: ink,
          muted: const Color(0xFF5A5344),
          hl: hl,
          hlText: const Color(0xFF874305),
          page: const Color(0xFFFFF9E6),
          surface: const Color(0xFFFFFFFF),
          subtle: const Color(0xFFFEF2CC),
          sky: const Color(0xFFFFEAB0),
          line: ink.withValues(alpha: 0.16),
          tint: Color.lerp(Colors.white, hl, 0.14)!,
          glow: Color.lerp(Colors.white, hl, 0.60)!,
          night: Color.lerp(Colors.black, ink, 0.82)!,
          btnGradStart: const Color(0xFFFFCA55),
          btnGradEnd: hl,
          btnInk: ink,
        );
      case HhPaletteId.day:
        return const HhPaletteTokens(
          id: HhPaletteId.day,
          ink: Color(0xFF003B29),
          muted: Color(0xFF565E5A),
          hl: Color(0xFFFF7900),
          hlText: Color(0xFFD96400),
          page: Color(0xFFFFFAF4),
          surface: Color(0xFFFFFFFF),
          subtle: Color(0xFFFBF2E8),
          sky: Color(0xFFFFE5CA),
          line: Color(0xFFEADFD3),
          tint: Color(0xFFFFF0E0),
          glow: Color(0xFFFFD458),
          night: Color(0xFF00291C),
          btnGradStart: Color(0xFFFF881A),
          btnGradEnd: Color(0xFFE86A00),
          btnInk: Colors.white,
        );
    }
  }

  @override
  HhPaletteTokens copyWith({
    HhPaletteId? id,
    bool? isDark,
    Color? ink,
    Color? muted,
    Color? hl,
    Color? hlText,
    Color? page,
    Color? surface,
    Color? subtle,
    Color? sky,
    Color? line,
    Color? tint,
    Color? glow,
    Color? night,
    Color? btnGradStart,
    Color? btnGradEnd,
    Color? btnInk,
  }) {
    return HhPaletteTokens(
      id: id ?? this.id,
      isDark: isDark ?? this.isDark,
      ink: ink ?? this.ink,
      muted: muted ?? this.muted,
      hl: hl ?? this.hl,
      hlText: hlText ?? this.hlText,
      page: page ?? this.page,
      surface: surface ?? this.surface,
      subtle: subtle ?? this.subtle,
      sky: sky ?? this.sky,
      line: line ?? this.line,
      tint: tint ?? this.tint,
      glow: glow ?? this.glow,
      night: night ?? this.night,
      btnGradStart: btnGradStart ?? this.btnGradStart,
      btnGradEnd: btnGradEnd ?? this.btnGradEnd,
      btnInk: btnInk ?? this.btnInk,
    );
  }

  @override
  HhPaletteTokens lerp(ThemeExtension<HhPaletteTokens>? other, double t) {
    if (other is! HhPaletteTokens) return this;
    return HhPaletteTokens(
      id: t < 0.5 ? id : other.id,
      isDark: t < 0.5 ? isDark : other.isDark,
      ink: Color.lerp(ink, other.ink, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      hl: Color.lerp(hl, other.hl, t)!,
      hlText: Color.lerp(hlText, other.hlText, t)!,
      page: Color.lerp(page, other.page, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      subtle: Color.lerp(subtle, other.subtle, t)!,
      sky: Color.lerp(sky, other.sky, t)!,
      line: Color.lerp(line, other.line, t)!,
      tint: Color.lerp(tint, other.tint, t)!,
      glow: Color.lerp(glow, other.glow, t)!,
      night: Color.lerp(night, other.night, t)!,
      btnGradStart: Color.lerp(btnGradStart, other.btnGradStart, t)!,
      btnGradEnd: Color.lerp(btnGradEnd, other.btnGradEnd, t)!,
      btnInk: Color.lerp(btnInk, other.btnInk, t)!,
    );
  }
}

/// Core semantic color constants synced with Hostel Finder's warm forest/amber identity.
class HhColors {
  static const navy = Color(0xFF003B29);
  static const navyMid = Color(0xFF0D4E38);
  static const teal = Color(0xFFFF7900);
  static const tealDark = Color(0xFFD96400);
  static const tealSoft = Color(0xFFFFF0E0);
  static const tealDeepText = Color(0xFF003B29);
  static const tealSubText = Color(0xFF47504B);

  static const bg = Color(0xFFFFFAF4);
  static const soft = Color(0xFFFBF2E8);
  static const ink = Color(0xFF003B29);
  static const body = Color(0xFF3B433F);
  static const muted = Color(0xFF565E5A);
  static const placeholder = Color(0xFF8B847C);
  static const line = Color(0xFFEADFD3);
  static const dashed = Color(0xFFD9CBB9);
  static const chevron = Color(0xFFA2978C);

  static const ok = Color(0xFF0C6E4D);
  static const okBg = Color(0xFFE6F5EE);

  static const amber = Color(0xFFE67E22);
  static const amberBg = Color(0xFFFEF3C7);
  static const amberText = Color(0xFF92400E);
  static const bedsAmberText = Color(0xFFB45309);

  static const inspectBg = Color(0xFFFFF8EA);
  static const inspectBorder = Color(0xFFF3E2B8);
  static const inspectText = Color(0xFF7A5A14);

  static const red = Color(0xFFC62828);
  static const redBg = Color(0xFFFEF2F2);
  static const redBorder = Color(0xFFFECACA);
  static const redText = Color(0xFFB91C1C);
  static const redErr = Color(0xFFC62828);

  static const ownerIconBg = Color(0xFFFFF0E0);
  static const cream = Color(0xFFFFFAF4);
  static const cardMutedLight = Color(0xFFD9DFDB);
}

class HhShadows {
  static const List<BoxShadow> card = [
    BoxShadow(
      color: Color(0x0D003B29),
      blurRadius: 6,
      offset: Offset(0, 1),
    ),
    BoxShadow(
      color: Color(0x12003B29),
      blurRadius: 20,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> pill = [
    BoxShadow(
      color: Color(0x12000000),
      blurRadius: 6,
      offset: Offset(0, 2),
    ),
    BoxShadow(
      color: Color(0x1F000000),
      blurRadius: 26,
      offset: Offset(0, 10),
    ),
  ];

  static const List<BoxShadow> tealButton = [
    BoxShadow(
      color: Color(0x2E9C4300),
      blurRadius: 0,
      offset: Offset(0, 3),
    ),
    BoxShadow(
      color: Color(0x38FF7900),
      blurRadius: 20,
      offset: Offset(0, 8),
    ),
  ];

  static const List<BoxShadow> profileCard = [
    BoxShadow(
      color: Color(0x33003B29),
      blurRadius: 28,
      offset: Offset(0, 14),
    ),
  ];
}

class HhTheme {
  static const LinearGradient profileGradient = LinearGradient(
    begin: Alignment(-0.85, -0.85),
    end: Alignment(0.9, 0.9),
    stops: [0.0, 0.65, 1.0],
    colors: [Color(0xFF00261A), Color(0xFF003B29), Color(0xFF0D5C43)],
  );

  static HhPaletteTokens of(BuildContext context) {
    return Theme.of(context).extension<HhPaletteTokens>() ??
        HhPaletteTokens.forPalette(HhPaletteId.day);
  }

  static TextStyle displayStyle({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w700,
    Color? color,
    double letterSpacing = -0.4,
    double? height,
    bool tabular = false,
  }) {
    return GoogleFonts.outfit(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
    );
  }

  static ThemeData build([HhPaletteId paletteId = HhPaletteId.day]) {
    final p = HhPaletteTokens.forPalette(paletteId);
    final baseText = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: p.ink,
      displayColor: p.ink,
    );

    final textTheme = baseText.copyWith(
      displayLarge: GoogleFonts.outfit(
        textStyle: baseText.displayLarge,
        color: p.ink,
        fontWeight: FontWeight.w800,
      ),
      headlineMedium: GoogleFonts.outfit(
        textStyle: baseText.headlineMedium,
        color: p.ink,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: GoogleFonts.outfit(
        textStyle: baseText.titleLarge,
        color: p.ink,
        fontWeight: FontWeight.w700,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: p.isDark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: p.page,
      colorScheme: p.isDark
          ? ColorScheme.dark(
              primary: p.hl,
              secondary: p.ink,
              surface: p.surface,
              error: HhColors.red,
              onPrimary: p.btnInk,
              onSecondary: p.page,
              onSurface: p.ink,
            )
          : ColorScheme.light(
              primary: p.hl,
              secondary: p.ink,
              surface: p.surface,
              error: HhColors.red,
              onPrimary: p.btnInk,
              onSecondary: Colors.white,
              onSurface: p.ink,
            ),
      textTheme: textTheme,
      dividerColor: p.line,
      splashFactory: InkSparkle.splashFactory,
      extensions: [p],
    );
  }
}

String formatPkr(int amount) {
  final s = amount.toString();
  final buf = StringBuffer();
  for (int i = 0; i < s.length; i++) {
    final rev = s.length - i;
    buf.write(s[i]);
    if (rev > 1 && rev % 3 == 1) {
      buf.write(',');
    }
  }
  return 'Rs ${buf.toString()}';
}
