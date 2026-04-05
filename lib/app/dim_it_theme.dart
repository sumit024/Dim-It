import 'package:flutter/material.dart';

abstract final class DimItTheme {
  static const Color background = Color(0xFF12141F);
  static const Color cardSurface = Color(0xFF2A2D3A);

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        surface: cardSurface,
        primary: Colors.white,
        onPrimary: Colors.black,
        onSurface: Colors.white,
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 3,
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 10),
        overlayShape: RoundSliderOverlayShape(overlayRadius: 18),
      ),
    );
  }
}
