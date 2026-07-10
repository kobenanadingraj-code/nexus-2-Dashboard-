import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Design tokens repris 1:1 des variables CSS du mockup HTML
/// (CityFlow_AI_UIUX_MVP.html : root { --bg, --surface, --teal, ... }).
/// Dupliqué depuis cityflow_citizen_app par choix (projets indépendants) —
/// si les deux évoluent, envisager un package Dart partagé (design_system).
class AppColors {
  AppColors._();

  static const bg = Color(0xFF0E1A28);
  static const surface = Color(0xFF152A3D);
  static const surface2 = Color(0xFF1C3349);
  static const surface3 = Color(0xFF24405A);
  static const line = Color(0x1AEAF1F7);
  static const text = Color(0xFFEAF1F7);
  static const muted = Color(0xFF8CA3B8);

  static const teal = Color(0xFF2FBF8F);
  static const amber = Color(0xFFF5A623);
  static const coral = Color(0xFFE8564F);
  static const blue = Color(0xFF3AAED8);

  static const flowGradient = LinearGradient(
    colors: [teal, amber, coral],
    stops: [0.0, 0.55, 1.0],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

class AppTheme {
  AppTheme._();

  static TextTheme _textTheme(TextTheme base) {
    return base
        .copyWith(
          headlineSmall: GoogleFonts.spaceGrotesk(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
          titleMedium: GoogleFonts.spaceGrotesk(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
          titleSmall: GoogleFonts.spaceGrotesk(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
          ),
          bodyMedium: GoogleFonts.inter(
            fontSize: 13,
            color: AppColors.muted,
            height: 1.45,
          ),
          bodySmall: GoogleFonts.inter(
            fontSize: 11.5,
            color: AppColors.muted,
          ),
        )
        .apply(bodyColor: AppColors.text, displayColor: AppColors.text);
  }

  static TextStyle mono({
    double fontSize = 11,
    FontWeight fontWeight = FontWeight.w500,
    Color color = AppColors.muted,
    double letterSpacing = 0.4,
  }) {
    return GoogleFonts.ibmPlexMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static ThemeData get darkTheme {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.teal,
        secondary: AppColors.blue,
        surface: AppColors.surface,
        error: AppColors.coral,
      ),
      textTheme: _textTheme(base.textTheme),
      cardColor: AppColors.surface2,
      dividerColor: AppColors.line,
      dataTableTheme: DataTableThemeData(
        headingTextStyle: GoogleFonts.ibmPlexMono(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.muted,
          letterSpacing: 0.4,
        ),
        dataTextStyle: GoogleFonts.inter(
          fontSize: 12.5,
          color: AppColors.text,
        ),
        dividerThickness: 1,
      ),
    );
  }
}
