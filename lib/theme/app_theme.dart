import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

ThemeData appTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: const Color(0xFF0D0B1E),
    colorScheme: const ColorScheme.dark(
        primary: Color(0xFF9B6DFF), secondary: Color(0xFF6EE7F9),
        tertiary: Color(0xFFFBBF24), surface: Color(0xFF1A1633)),
  );
  return base.copyWith(
    textTheme: GoogleFonts.outfitTextTheme(base.textTheme),
    appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0D0B1E)),
    cardTheme: CardThemeData(
      color: const Color(0xCC1A1633),
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0x559B6DFF))),
    ),
  );
}
