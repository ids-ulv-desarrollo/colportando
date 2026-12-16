import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_breakpoint.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

// Contenedor auth homologado: fondo global claro/oscuro, tarjeta glass unificada y barra inferior.
class AuthShellFormat extends StatelessWidget {
  final GlobalKey<FormState>? formKey;
  final String title;
  final String? subtitle;
  final bool showBackButton;
  final bool cardOnly;
  final String backLabel;
  final VoidCallback? onBack;
  final List<Widget> children;

  const AuthShellFormat({
    super.key,
    this.formKey,
    required this.title,
    this.subtitle,
    this.showBackButton = true,
    this.cardOnly = false,
    this.backLabel = 'Volver',
    this.onBack,
    required this.children,
  });

  // Construye únicamente la tarjeta glass reutilizable tanto en flujo 3D como en pantalla completa.
  static Widget buildCard(
    BuildContext context, {
    GlobalKey<FormState>? formKey,
    required String title,
    String? subtitle,
    bool showBackButton = true,
    String backLabel = 'Volver',
    VoidCallback? onBack,
    required List<Widget> children,
  }) {
    final isSmall = AppBreakpoint.isSmallMobile(context);
    final onSurface = context.colorScheme.onSurface;
    final canGoBack = onBack != null || Navigator.canPop(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? 18 : 26,
          vertical: isSmall ? 24 : 32,
        ),
        decoration: AppColor.glassDecoration(
          context,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: onSurface,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null) ...[
                AppSpacing.heightSmall,
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: context.colorScheme.onSurfaceVariant,
                    fontSize: 13,
                  ),
                ),
              ],
              AppSpacing.heightMedium,
              ...children,
              if (showBackButton && canGoBack) ...[
                AppSpacing.heightSmall,
                ButtonFormat.secondary(
                  label: backLabel,
                  onPressed: onBack ?? () => Navigator.pop(context),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // Marco fijo compartido: marca, tarjeta y barra inferior de estado.
  static Widget buildPage(
    BuildContext context, {
    required Widget card,
  }) {
    final isSplit = AppBreakpoint.isTablet(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imagoAsset = isDark
        ? 'assets/images/Imago N.svg'
        : 'assets/images/Imago.svg';

    final brandBlock = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isSplit ? 560 : double.infinity),
      child: AspectRatio(
        aspectRatio: 3,
        child: SvgPicture.asset(
          imagoAsset,
          fit: BoxFit.contain,
          excludeFromSemantics: true,
        ),
      ),
    );

    final scaffold = Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isSplit ? 24 : 16,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: AppBreakpoint.desktopMaxWidth,
                  ),
                  child: isSplit
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(child: brandBlock),
                            const SizedBox(width: 48),
                            Expanded(child: Center(child: card)),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            brandBlock,
                            const SizedBox(height: 24),
                            card,
                          ],
                        ),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColor.primary,
                    AppColor.info,
                    AppColor.warning,
                    AppColor.error,
                  ],
                  stops: [0.0, 0.34, 0.68, 1.0],
                ),
              ),
            ),
          ),
        ],
      ),
    );

    // Pinta el fondo opaco cuando se empuja como ruta independiente (ej. desde Perfil) para evitar transparencias al deslizar.
    if (Scaffold.maybeOf(context) != null) return scaffold;
    return DecoratedBox(
      decoration: BoxDecoration(gradient: AppColor.backgroundGradient(context)),
      child: scaffold,
    );
  }

  @override
  Widget build(BuildContext context) {
    final card = buildCard(
      context,
      formKey: formKey,
      title: title,
      subtitle: subtitle,
      showBackButton: showBackButton,
      backLabel: backLabel,
      onBack: onBack,
      children: children,
    );
    if (cardOnly) return card;
    return buildPage(context, card: card);
  }
}
