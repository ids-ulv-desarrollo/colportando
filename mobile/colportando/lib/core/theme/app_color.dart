import 'package:flutter/material.dart';

class AppColor {
  // MODO CLARO

  // Respaldo de fondo claro (botones deshabilitados, DatePicker y fallback de ThemeData).
  static const Color background = Color(0xFFF8FAFC);
  // Superficie sólida clara (texto sobre chip activo, track de loaders y modales nativos).
  static const Color surface = Color(0xFFFFFFFF);
  // Títulos, subtítulos, íconos y texto principal en modo claro.
  static const Color black = Color(0xFF0F172A);
  // Textos secundarios, hints, bordes estándar e inactivos en modo claro.
  static const Color gray = Color(0xFF64748B);

  // MODO OSCURO

  // Respaldo de fondo oscuro (banda inferior de ContainerListTile, DatePicker y fallback de ThemeData).
  static const Color backgroundDark = Color(0xFF0F172A);
  // Superficie sólida oscura (menús nativos, track de loaders, botones deshabilitados y texto sobre chip activo).
  static const Color surfaceDark = Color(0xFF1E293B);
  // Textos secundarios, hints, bordes estándar e inactivos en modo oscuro.
  static const Color grayDark = Color(0xFF94A3B8);

  // COLORES ESTÁTICOS

  // Color principal de marca (botones primarios, FAB, estados activos, checks y avatar).
  static const Color primary = Color(0xFF249E6D);
  // Color secundario de marca (encabezados de calendario y acentos institucionales).
  static const Color secondary = Color(0xFF1E487A);
  // Textos e íconos contrastantes sobre fondos oscuros o de marca.
  static const Color white = Color(0xFFFFFFFF);
  // Estado informativo, enlaces y chips en progreso.
  static const Color info = Color(0xFF0071BC);
  // Estado de advertencia, alertas de conexión o pendiente.
  static const Color warning = Color(0xFFE5A823);
  // Estado de error, validaciones fallidas y acciones destructivas.
  static const Color error = Color(0xFFEF4444);

  // GLASSMORPHISM E INPUTS

  // Borde sutil en claro para capas flotantes (BottomBar, SideBar, Drawer, Sheets y Diálogos).
  static const Color glassBorder = Color(0x240F172A);
  // Borde sutil en oscuro para capas flotantes y divisores glass.
  static const Color glassBorderDark = Color(0x38FFFFFF);
  // Relleno translúcido en claro para campos de texto e inputs.
  static const Color glassInput = Color(0x99FFFFFF);
  // Relleno translúcido en oscuro para campos de texto e inputs.
  static const Color glassInputDark = Color(0x660F172A);

  // Determina si el tema activo es oscuro.
  static bool _isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  // Desenfoque estándar para todas las capas flotantes con glassmorphism real.
  static const double glassBlur = 20;

  // Fondo translúcido simétrico (52%) para capas flotantes con blur real (BottomBar, SideBar, Drawer, Sheets y Diálogos).
  static Color glassBg(BuildContext context) =>
      _isDark(context) ? const Color(0x851E293B) : const Color(0x85FFFFFF);
  // Borde para capas flotantes y divisores dentro de sheets.
  static Color glassStroke(BuildContext context) =>
      _isDark(context) ? glassBorderDark : glassBorder;
  // Fondo oscurecido detrás de modales y diálogos.
  static Color glassBarrierColor(BuildContext context) =>
      _isDark(context) ? const Color(0x4D0F172A) : const Color(0x240F172A);

  // Decoración glass unificada (isCard: cristal ligero sin blur; por defecto: capa flotante).
  static BoxDecoration glassDecoration(
    BuildContext context, {
    BorderRadius? borderRadius,
    BoxBorder? border,
    Color? color,
    bool isCard = false,
  }) => BoxDecoration(
    color: color ?? (isCard ? null : glassBg(context)),
    gradient: (isCard && color == null) ? cardGlassGradient(context) : null,
    borderRadius: borderRadius ?? BorderRadius.circular(24),
    border:
        border ??
        Border.all(
          color: isCard ? cardGlassStroke(context) : glassStroke(context),
        ),
    boxShadow: [
      BoxShadow(
        color: _isDark(context)
            ? const Color(0x38020617)
            : const Color(0x141E3A5F),
        blurRadius: isCard ? 16 : 20,
        offset: Offset(0, isCard ? 4 : 6),
      ),
    ],
  );

  // GRADIENTES Y SUPERFICIES

  // Degradado oscuro global (usado en Auth y fondo de toda la app en modo oscuro).
  static const LinearGradient darkBackgroundGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B3463), Color(0xFF0F1B33), Color(0xFF0A101D)],
    stops: [0.0, 0.52, 1.0],
  );

  // Degradado global de fondo según tema (claro/oscuro) en app.dart y rutas apiladas.
  static LinearGradient backgroundGradient(BuildContext context) =>
      _isDark(context)
      ? darkBackgroundGradient
      : const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD4E2F4), Color(0xFFEAEFF7), Color(0xFFF5F8FC)],
          stops: [0.0, 0.52, 1.0],
        );

  // Degradado glass ligero sin blur para tarjetas repetitivas (ContainerFormat).
  static LinearGradient cardGlassGradient(BuildContext context) =>
      LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: _isDark(context)
            ? const [Color(0x851E293B), Color(0x4D1E293B)]
            : const [Color(0x99FFFFFF), Color(0x52FFFFFF)],
      );

  // Borde especular para tarjetas de cristal ligero (ContainerFormat).
  static Color cardGlassStroke(BuildContext context) =>
      _isDark(context) ? const Color(0x2EFFFFFF) : const Color(0xCCFFFFFF);

  // Relleno tonal sutil compartido (ButtonFormat.secondary, filtros inactivos y métricas).
  static Color tonalBg(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06);
  // Borde tonal sutil compartido (ButtonFormat.secondary y filtros inactivos).
  static Color tonalBorder(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.16);

  // Fondo verde translúcido de la pestaña activa en BottomBar, SideBar y Drawer.
  static Color navActiveBg(BuildContext context) =>
      primary.withValues(alpha: _isDark(context) ? 0.20 : 0.14);
  // Borde verde sutil de la pestaña activa en BottomBar, SideBar y Drawer.
  static Color navActiveBorder(BuildContext context) =>
      primary.withValues(alpha: _isDark(context) ? 0.30 : 0.24);
  // Color de ícono y etiqueta de la pestaña activa en BottomBar, SideBar y Drawer.
  static Color navActiveFg(BuildContext context) =>
      _isDark(context) ? const Color(0xFF4ADE80) : primary;
}
