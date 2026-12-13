import 'package:flutter/material.dart';

class AppColor {
  // MODO CLARO

  // Fondo general de las pantallas (Scaffold, vistas completas)
  static const Color background = Color(0xFFF8FAFC);
  // Fondo para cards, contenedores e inputs (Tarjetas, textfields filled, shimmers)
  static const Color surface = Color(0xFFFFFFFF);
  // Íconos, títulos, subtítulos y texto principal
  static const Color black = Color(0xFF0F172A);
  // Texto secundario, bordes e inactivos (Placeholders/hinttext, dividers)
  static const Color gray = Color(0xFF64748B);

  // MODO OSCURO

  // Fondo general de las pantallas en modo oscuro (Scaffold, vistas completas)
  static const Color backgroundDark = Color(0xFF0F172A);
  // Fondo para cards, contenedores e inputs en modo oscuro (Tarjetas, textfields filled, dialogs)
  static const Color surfaceDark = Color(0xFF1E293B);
  // Texto secundario, bordes e inactivos en modo oscuro (Placeholders/hinttext, dividers)
  static const Color grayDark = Color(0xFF94A3B8);

  // COLORES ESTÁTICOS

  // Color principal de marca (Botones principales, FloatingActionButton, checks activos, éxito)
  static const Color primary = Color(0xFF249E6D);
  // Color secundario de marca (AppBar, BottomAppBar, tabs, menús)
  static const Color secondary = Color(0xFF1E487A);
  // Textos e íconos contrastantes (Texto principal en modo oscuro, textos sobre primary/secondary)
  static const Color white = Color(0xFFFFFFFF);

  // Estados del sistema (Información, enlaces, chips en progreso, tooltips)
  static const Color info = Color(0xFF0071BC);
  // Estados del sistema (Advertencias, stock bajo, alertas de conexión/offline)
  static const Color warning = Color(0xFFE5A823);
  // Estados del sistema (Errores, validaciones de formularios, acciones destructivas)
  static const Color error = Color(0xFFEF4444);

  // Superficie, borde, barrier e input glassmorphism reutilizables (homologados con Web).
  static const Color glassSurface = Color(0x9EFFFFFF);
  static const Color glassSurfaceDark = Color(0x731E293B);
  static const Color glassBorder = Color(0x240F172A);
  static const Color glassBorderDark = Color(0x38FFFFFF);
  static const Color glassBarrier = Color(0x240F172A);
  static const Color glassBarrierDark = Color(0x4D0F172A);
  static const Color glassInput = Color(0x99FFFFFF);
  static const Color glassInputDark = Color(0x660F172A);

  static Color glassBg(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? glassSurfaceDark : glassSurface;

  static Color glassStroke(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? glassBorderDark : glassBorder;

  static Color glassBarrierColor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? glassBarrierDark : glassBarrier;

  static Color glassInputBg(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? glassInputDark : glassInput;
}
