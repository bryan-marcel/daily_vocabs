import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

class MelyColors {
  static const plum = Color(0xFF4A2C6D);
  static const plumLight = Color(0xFFC9B3F0);
  static const coral = Color(0xFFFF7A6B);
  static const coralDeep = Color(0xFF4A1B0C);
  static const coralSoft = Color(0xFFFFE3DE);
  static const coralText = Color(0xFF993C1D);
  static const lilac = Color(0xFFE9E1F5);
  static const cream = Color(0xFFFBF7F2);
  static const ink = Color(0xFF1E1726);
  static const inkMuted = Color(0xFF6B5C7A);
  static const darkBg = Color(0xFF16121C);
  static const darkSurface = Color(0xFF221B2B);
  static const darkSurfaceHigh = Color(0xFF2D2438);
}

class AppTheme {
  static ThemeData light() => _build(_lightScheme);
  static ThemeData dark() => _build(_darkScheme);

  /// Style for English words and idioms (serif).
  static TextStyle word(
    BuildContext context, {
    double size = 28,
    Color? color,
  }) {
    return GoogleFonts.fraunces(
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.15,
      color: color ?? Theme.of(context).colorScheme.onSurface,
    );
  }

  static const _lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: MelyColors.plum,
    onPrimary: MelyColors.cream,
    primaryContainer: MelyColors.lilac,
    onPrimaryContainer: MelyColors.plum,
    secondary: MelyColors.coral,
    onSecondary: MelyColors.coralDeep,
    secondaryContainer: MelyColors.coralSoft,
    onSecondaryContainer: MelyColors.coralText,
    error: Color(0xFFB3261E),
    onError: Colors.white,
    surface: MelyColors.cream,
    onSurface: MelyColors.ink,
    onSurfaceVariant: MelyColors.inkMuted,
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFF7F2EC),
    surfaceContainer: Color(0xFFF3EDF3),
    surfaceContainerHigh: Color(0xFFEEE6F2),
    surfaceContainerHighest: MelyColors.lilac,
    outline: Color(0xFFCFC4DA),
    outlineVariant: MelyColors.lilac,
    inverseSurface: MelyColors.ink,
    onInverseSurface: MelyColors.cream,
  );

  static const _darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: MelyColors.plumLight,
    onPrimary: Color(0xFF2A1840),
    primaryContainer: Color(0xFF3A2654),
    onPrimaryContainer: MelyColors.lilac,
    secondary: MelyColors.coral,
    onSecondary: MelyColors.coralDeep,
    secondaryContainer: Color(0xFF5A2A20),
    onSecondaryContainer: MelyColors.coralSoft,
    error: Color(0xFFF2B8B5),
    onError: Color(0xFF601410),
    surface: MelyColors.darkBg,
    onSurface: Color(0xFFEDE6F3),
    onSurfaceVariant: Color(0xFFB4A8C2),
    surfaceContainerLowest: Color(0xFF110E16),
    surfaceContainerLow: Color(0xFF1C1724),
    surfaceContainer: MelyColors.darkSurface,
    surfaceContainerHigh: MelyColors.darkSurfaceHigh,
    surfaceContainerHighest: Color(0xFF382E45),
    outline: Color(0xFF5C5068),
    outlineVariant: Color(0xFF3A3145),
    inverseSurface: Color(0xFFEDE6F3),
    onInverseSurface: MelyColors.ink,
  );

  static ThemeData _build(ColorScheme s) {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: s,
      scaffoldBackgroundColor: s.surface,
    );

    final body = GoogleFonts.plusJakartaSansTextTheme(base.textTheme);
    final serif = GoogleFonts.frauncesTextTheme(base.textTheme);

    final text = body
        .copyWith(
          displayLarge: serif.displayLarge,
          displayMedium: serif.displayMedium,
          displaySmall: serif.displaySmall,
          headlineLarge: serif.headlineLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          headlineMedium: serif.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          headlineSmall: serif.headlineSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          titleLarge: body.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          titleMedium: body.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          labelLarge: body.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        )
        .apply(bodyColor: s.surface, displayColor: s.onSurface);

    return base.copyWith(
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: s.surface,
        foregroundColor: s.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.fraunces(
          fontSize: 26,
          fontWeight: FontWeight.w600,
          color: s.primary,
        ),
      ),
      cardTheme: CardThemeData(
        color: s.surfaceContainerLowest,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadiusGeometry.circular(20),
          side: BorderSide(color: s.outlineVariant),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          side: BorderSide(color: s.outline),
          textStyle: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: s.secondary,
        foregroundColor: s.onSecondary,
        shape: const StadiumBorder(),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: const StadiumBorder(),
        side: BorderSide(color: s.outlineVariant),
        backgroundColor: s.surfaceContainerLow,
        selectedColor: s.primaryContainer,
        labelStyle: GoogleFonts.plusJakartaSans(
          fontWeight: FontWeight.w600,
          color: s.onSurface,
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        iconColor: s.primary,
      ),
      dividerTheme: DividerThemeData(
        color: s.outlineVariant,
        space: 1,
        thickness: 1,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: s.secondary,
        linearTrackColor: s.primaryContainer,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? s.onPrimary : null,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (st) => st.contains(WidgetState.selected) ? s.primary : null,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: s.inverseSurface,
        contentTextStyle: GoogleFonts.plusJakartaSans(
          color: s.onInverseSurface,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: s.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
    );
  }
}
