import 'package:flutter/material.dart';

/// Live Adee Foods API. The storefront and this app share the same backend.
const String kApiBase = 'https://www.adeefoods.com/api/v1';

class Brand {
  static const Color brown = Color(0xFF8A4B08);
  static const Color brownDark = Color(0xFF6D3A05);
  static const Color yellow = Color(0xFFFFB800);
  static const Color soft = Color(0xFFFFF9ED);
  static const Color ink = Color(0xFF202020);
  static const Color muted = Color(0xFF666666);
  static const Color line = Color(0xFFEAEAEA);
  static const Color red = Color(0xFFE7201D);
  static const Color green = Color(0xFF2E7D32);
}

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Brand.brown,
    primary: Brand.brown,
    secondary: Brand.yellow,
    surface: Colors.white,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.white,
    fontFamily: 'Roboto',
    visualDensity: VisualDensity.standard,
  );
}
