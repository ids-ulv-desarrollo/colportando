import 'package:colportando/core/network/network_validator.dart';
import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/global_theme.dart';
import 'package:colportando/core/theme/theme_reveal_format.dart';
import 'package:colportando/core/theme/theme_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);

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
          return DecoratedBox(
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
          );
        },
        initialRoute: GlobalRoute.initial,
        routes: GlobalRoute.routes,
      ),
    );
  }
}
