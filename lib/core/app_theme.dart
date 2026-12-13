import 'package:material_ui/material_ui.dart';

class AppTheme {
  static const headingFont = 'Manrope';
  static const bodyFont = 'Inter';

  static const seed = Color(0xff125644);
  static const ink = Color(0xff102b25);
  static const leaf = Color(0xff164e3f);
  static const accent = Color(0xffe8b96b);
  static const cream = Color(0xfffcfaf6);

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    Color tone(int light, int night) => Color(dark ? night : light);
    final scheme =
        ColorScheme.fromSeed(seedColor: seed, brightness: brightness).copyWith(
      primary: tone(0xff17604d, 0xff94dbc1),
      onPrimary: tone(0xfffcfdf4, 0xff0b3026),
      primaryContainer: tone(0xffe4f0e9, 0xff244334),
      onPrimaryContainer: tone(0xff15392e, 0xffc0f2dc),
      secondary: tone(0xff655034, 0xfff1ca89),
      secondaryContainer: tone(0xfff4e8ce, 0xff473722),
      onSecondaryContainer: tone(0xff4c3b20, 0xfff8ddb1),
      tertiary: tone(0xff8b4b38, 0xfff0ad97),
      tertiaryContainer: tone(0xfff8e4dc, 0xff513129),
      onTertiaryContainer: tone(0xff542a1e, 0xffffdace),
      surface: tone(0xffffffff, 0xff141815),
      surfaceContainerLow: tone(0xfffcfaf6, 0xff181e1a),
      surfaceContainer: tone(0xffffffff, 0xff1c231e),
      surfaceContainerHigh: tone(0xfff4f2ee, 0xff252e28),
      onSurface: tone(0xff17221d, 0xffeef4ec),
      onSurfaceVariant: tone(0xff505d55, 0xffacbeb0),
      outline: tone(0xff718076, 0xff8b9f92),
      outlineVariant: tone(0xffe1e5de, 0xff36443b),
      surfaceContainerLowest: tone(0xffffffff, 0xff111512),
      surfaceContainerHighest: tone(0xffedece7, 0xff2b352e),
      surfaceTint: Colors.transparent,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: bodyFont,
      fontFamilyFallback: const ['InterCurrency'],
    );
    final text = base.textTheme;
    final border = OutlineInputBorder(
      borderSide: BorderSide(color: scheme.outlineVariant),
      borderRadius: BorderRadius.circular(17),
    );
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surface,
      canvasColor: scheme.surface,
      dialogTheme: DialogThemeData(
          backgroundColor: scheme.surfaceContainer,
          surfaceTintColor: Colors.transparent),
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: scheme.surfaceContainer,
          surfaceTintColor: Colors.transparent),
      textTheme: text.copyWith(
        displayLarge: text.displayLarge?.copyWith(
          fontFamily: headingFont,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.9,
          height: 1.08,
        ),
        displayMedium: text.displayMedium?.copyWith(
          fontFamily: headingFont,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.7,
          height: 1.08,
        ),
        displaySmall: text.displaySmall?.copyWith(
          fontFamily: headingFont,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.6,
          height: 1.08,
        ),
        headlineLarge: text.headlineLarge?.copyWith(
          fontFamily: headingFont,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.1,
          height: 1.12,
        ),
        headlineMedium: text.headlineMedium?.copyWith(
          fontFamily: headingFont,
          fontWeight: FontWeight.w800,
          letterSpacing: -.8,
          height: 1.12,
        ),
        headlineSmall: text.headlineSmall?.copyWith(
          fontFamily: headingFont,
          fontWeight: FontWeight.w800,
          letterSpacing: -.48,
        ),
        titleLarge: text.titleLarge?.copyWith(
          fontFamily: headingFont,
          fontWeight: FontWeight.w700,
          letterSpacing: -.28,
        ),
        titleMedium: text.titleMedium?.copyWith(
          fontFamily: headingFont,
          fontWeight: FontWeight.w600,
          letterSpacing: -.1,
        ),
        titleSmall: text.titleSmall?.copyWith(fontFamily: headingFont),
        bodyMedium: text.bodyMedium?.copyWith(height: 1.4, letterSpacing: .02),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontFamily: headingFont,
          fontWeight: FontWeight.w800,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainer,
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
            borderSide: BorderSide(color: scheme.primary, width: 1.4)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 17, vertical: 17),
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainer,
        elevation: 0,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 51),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 49),
          side: BorderSide(color: scheme.outlineVariant),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      chipTheme: ChipThemeData(
        side: BorderSide(color: scheme.outlineVariant),
        backgroundColor: scheme.surfaceContainer,
        selectedColor: scheme.primaryContainer,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      ),
      dividerTheme: DividerThemeData(color: scheme.outlineVariant),
    );
  }
}
