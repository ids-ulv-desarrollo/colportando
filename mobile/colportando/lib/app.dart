import 'dart:async';

import 'package:colportando/core/network/network_validator.dart';
import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/global_theme.dart';
import 'package:colportando/core/theme/theme_reveal_format.dart';
import 'package:colportando/core/theme/theme_riverpod.dart';
import 'package:colportando/core/widgets/colportando_rive_logo.dart';
import 'package:colportando/core/widgets/colportando_startup_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rive/rive.dart' as rive;

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

// Evita la deformación elástica del contenido en Android manteniendo un rebote suave.
class _SmoothScrollBehavior extends MaterialScrollBehavior {
  const _SmoothScrollBehavior();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();
  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;
}

class MainApp extends ConsumerWidget {
  const MainApp({
    super.key,
    required this.launch,
    required this.riveInitialization,
  });

  final ColportandoLaunch launch;
  final Future<rive.RiveNativeInit> riveInitialization;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final themeReady = ref.watch(themeModeReadyProvider);

    return ThemeRevealFormat(
      child: MaterialApp(
        navigatorKey: rootNavigatorKey,
        title: "Colportando",
        debugShowCheckedModeBanner: false,
        scrollBehavior: const _SmoothScrollBehavior(),
        themeMode: themeMode,
        theme: GlobalTheme.themeLight,
        darkTheme: GlobalTheme.themeDark,
        builder: (context, child) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return ColportandoStartupOverlay(
            launch: launch,
            themeReady: themeReady,
            logoBuilder: (context, brightness, onReady, onFinished, onError) =>
                _StartupRiveLogo(
                  initialization: riveInitialization,
                  brightness: brightness,
                  onReady: onReady,
                  onFinished: onFinished,
                  onError: onError,
                ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppColor.backgroundGradient(context),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0.85, -0.75),
                            radius: 1.1,
                            colors: [
                              AppColor.primary.withValues(
                                alpha: isDark ? 0.08 : 0.04,
                              ),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  NetworkValidator(screen: child ?? const SizedBox.shrink()),
                ],
              ),
            ),
          );
        },
        initialRoute: GlobalRoute.initial,
        routes: GlobalRoute.routes,
      ),
    );
  }
}

class _StartupRiveLogo extends StatelessWidget {
  const _StartupRiveLogo({
    required this.initialization,
    required this.brightness,
    required this.onReady,
    required this.onFinished,
    required this.onError,
  });

  final Future<rive.RiveNativeInit> initialization;
  final Brightness brightness;
  final VoidCallback onReady;
  final VoidCallback onFinished;
  final VoidCallback onError;

  @override
  Widget build(BuildContext context) => FutureBuilder<rive.RiveNativeInit>(
    future: initialization,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        debugPrint('Rive initialization failed: ${snapshot.error}');
        scheduleMicrotask(onError);
        return const SizedBox.expand();
      }

      final initialization = snapshot.data;
      if (initialization == null) return const SizedBox.expand();

      final riveFactory = switch (initialization) {
        rive.RiveNativeReady() => rive.Factory.rive,
        rive.RiveRendererUnavailable(:final reason) => _fallbackFactory(reason),
        rive.RiveNativeInitFailed(:final message) => _reportFailure(
          message,
          onError,
        ),
      };

      if (riveFactory == null) return const SizedBox.expand();
      return ColportandoRiveLogo(
        brightness: brightness,
        riveFactory: riveFactory,
        onReady: onReady,
        onFinished: onFinished,
        onError: (error, stackTrace) => onError(),
        logStartupTiming: true,
      );
    },
  );

  rive.Factory _fallbackFactory(String reason) {
    debugPrint('Rive renderer unavailable: $reason. Using Flutter renderer.');
    return rive.Factory.flutter;
  }

  rive.Factory? _reportFailure(String message, VoidCallback onError) {
    debugPrint('Rive initialization failed: $message');
    scheduleMicrotask(onError);
    return null;
  }
}
