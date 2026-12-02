import 'package:flutter/material.dart';

enum NivelUrgencia { verde, amarelo, vermelho }

class AppTheme {
  // Cores do Semáforo de Alertas
  static const Color semaforoVerde = Color(0xFF1B873F);
  static const Color semaforoVerdeBg = Color(0xFFE6F4EA);

  static const Color semaforoAmarelo = Color(0xFFB26A00);
  static const Color semaforoAmareloBg = Color(0xFFFEF7E0);

  static const Color semaforoVermelho = Color(0xFFC5221F);
  static const Color semaforoVermelhoBg = Color(0xFFFCE8E6);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0D47A1),
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 0),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(double.infinity, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
    );
  }

  static Color corTextoUrgencia(NivelUrgencia nivel) {
    switch (nivel) {
      case NivelUrgencia.verde:
        return semaforoVerde;
      case NivelUrgencia.amarelo:
        return semaforoAmarelo;
      case NivelUrgencia.vermelho:
        return semaforoVermelho;
    }
  }

  static Color corFundoUrgencia(NivelUrgencia nivel) {
    switch (nivel) {
      case NivelUrgencia.verde:
        return semaforoVerdeBg;
      case NivelUrgencia.amarelo:
        return semaforoAmareloBg;
      case NivelUrgencia.vermelho:
        return semaforoVermelhoBg;
    }
  }
}
