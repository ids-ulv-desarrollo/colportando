import 'dart:ui';
import 'package:colportando/core/theme/app_breakpoint.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/theme/global_theme.dart';
import 'package:flutter/material.dart';

// Contenedor auth homologado con Web: gradiente nocturno, barra inferior, tarjeta glass y responsividad.
class AuthShellFormat extends StatelessWidget {
  final GlobalKey<FormState>? formKey;
  final String title;
  final String? subtitle;
  final bool showHeroTitle;
  final bool showBackButton;
  final List<Widget> children;

  const AuthShellFormat({
    super.key,
    this.formKey,
    required this.title,
    this.subtitle,
    this.showHeroTitle = false,
    this.showBackButton = true,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final isSplit = AppBreakpoint.isTablet(context);
    final isSmall = AppBreakpoint.isSmallMobile(context);

    final brandBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/logo_t.png',
              height: 48,
              excludeFromSemantics: true,
            ),
            AppSpacing.widthSmall,
            const Text(
              'Colportando',
              style: TextStyle(
                color: AppColor.white,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        if (showHeroTitle) ...[
          AppSpacing.heightMedium,
          Text(
            'Tu centro de control comienza aquí',
            style: TextStyle(
              color: AppColor.white,
              fontSize: isSplit ? 42 : (isSmall ? 26 : 32),
              fontWeight: FontWeight.w800,
              height: 1.1,
              letterSpacing: -0.6,
            ),
          ),
        ],
      ],
    );

    final card = Theme(
      data: GlobalTheme.themeDark.copyWith(
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: AppColor.white),
        ),
        inputDecorationTheme: GlobalTheme.themeDark.inputDecorationTheme
            .copyWith(fillColor: const Color(0xFF13213B)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: isSmall ? 18 : 26,
                vertical: isSmall ? 24 : 32,
              ),
              decoration: BoxDecoration(
                color: const Color(0x700B1324),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: const Color(0x38FFFFFF)),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x73020617),
                    blurRadius: 44,
                    offset: Offset(0, 20),
                  ),
                ],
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
                      style: const TextStyle(
                        color: AppColor.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (subtitle != null) ...[
                      AppSpacing.heightSmall,
                      Text(
                        subtitle!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xB3FFFFFF),
                          fontSize: 13,
                        ),
                      ),
                    ],
                    AppSpacing.heightMedium,
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return Scaffold(
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1B3463),
                  Color(0xFF0F1B33),
                  Color(0xFF0A101D),
                ],
                stops: [0.0, 0.52, 1.0],
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: isSmall ? 14 : 22,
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
          ),
          if (showBackButton && Navigator.canPop(context))
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.arrow_back_rounded,
                    color: AppColor.white,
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
  }
}
