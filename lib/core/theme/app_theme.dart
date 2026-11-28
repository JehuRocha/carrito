import 'package:flutter/material.dart';

/// ─── PALETA ────────────────────────────────────────────────────────────────
/// Dark-racing dashboard: fondo casi negro, acentos neón cyan/verde y rojos
/// de alerta. Texto siempre sobre fondo oscuro para máxima legibilidad
/// bajo luz solar intensa de pista.
class AppColors {
  AppColors._();

  // Fondos
  static const bg = Color(0xFF0A0C10);
  static const surface = Color(0xFF13161D);
  static const card = Color(0xFF1A1E28);
  static const cardBorder = Color(0xFF252A38);

  // Acentos primarios
  static const cyan = Color(0xFF00E5FF);
  static const cyanDim = Color(0xFF0097A7);
  static const green = Color(0xFF00E676);
  static const greenDim = Color(0xFF388E3C);

  // Alertas / motores
  static const amber = Color(0xFFFFAB00);
  static const red = Color(0xFFFF1744);
  static const redDim = Color(0xFF7F0000);

  // Texto
  static const textPrimary = Color(0xFFECEFF1);
  static const textSecondary = Color(0xFF78909C);
  static const textDisabled = Color(0xFF37474F);

  // Sensores
  static const sensorOn = cyan;
  static const sensorOff = Color(0xFF1E2832);
  static const sensorBorderOn = Color(0xFF00B8D4);
  static const sensorBorderOff = Color(0xFF263238);

  // Gradiente de error (negativo=izq=azul / positivo=der=naranja)
  static const errorLeft = Color(0xFF448AFF);
  static const errorRight = Color(0xFFFF6D00);
  static const errorCenter = Color(0xFF263238);

  // Motor izquierdo / derecho
  static const motorL = Color(0xFF64FFDA);
  static const motorR = Color(0xFFFF6E40);

  // PID correction
  static const pidPositive = Color(0xFFFF6D00);
  static const pidNegative = Color(0xFF448AFF);

  // STOP
  static const stop = Color(0xFFFF1744);
  static const stopGlow = Color(0x80FF1744);
}

class AppTheme {
  AppTheme._();

  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.cyan,
          secondary: AppColors.green,
          surface: AppColors.surface,
          error: AppColors.red,
        ),
        fontFamily: 'RobotoMono',
        useMaterial3: true,
        cardTheme: CardThemeData(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: AppColors.cardBorder, width: 1),
          ),
          elevation: 0,
          margin: EdgeInsets.zero,
        ),
        dividerColor: AppColors.cardBorder,
        textTheme: const TextTheme(
          bodyMedium: TextStyle(color: AppColors.textPrimary),
          bodySmall: TextStyle(color: AppColors.textSecondary),
        ),
      );
}
