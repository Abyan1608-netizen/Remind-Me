import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

const cream = Color(0xFFEFE8DD);
const cardBg = Color(0xFFF8F4ED);
const ink = Color(0xFF303841);
const inkSoft = Color(0xFF4A5560);
const teal = Color(0xFF76ABAE);
const orange = Color(0xFFFF5722);
const lineGrey = Color(0xFF6B7480);
const dotGrey = Color(0xFFCFC6B4);

OutlineInputBorder _border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: c, width: 2),
    );

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: cream,
    colorScheme: ColorScheme.fromSeed(
      seedColor: teal,
      brightness: Brightness.light,
    ).copyWith(
      primary: ink,
      onPrimary: cream,
      secondary: teal,
      onSecondary: ink,
      surface: cream,
      onSurface: ink,
    ),
  );
  return base.copyWith(
    textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme)
        .apply(bodyColor: ink, displayColor: ink),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: cardBg,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      border: _border(lineGrey),
      enabledBorder: _border(lineGrey),
      focusedBorder: _border(ink),
      hintStyle: const TextStyle(color: inkSoft, fontWeight: FontWeight.w600),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ink,
      height: 72,
      indicatorColor: teal,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 13,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w700,
            color: s.contains(WidgetState.selected) ? teal : cream,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected) ? ink : cream,
          )),
    ),
  );
}
