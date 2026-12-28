import 'package:colportando/core/router/main_navigation_screen.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/display/circular_loading.dart';
import 'package:colportando/core/widgets/display/error_http_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/auth/presentation/screens/auth_flow_screen.dart';
import 'package:colportando/features/workspace/presentation/riverpod/workspace_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Encargado de dirigir a la pantalla principal o de inicio de sesión según el estado de la sesión.
class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);

    if (authState.isInitializing) {
      return const _AuthGateLoadingView(message: 'Verificando sesión...');
    }

    if (!authState.isAuthenticated) {
      return const AuthFlowScreen();
    }

    final workspaceState = ref.watch(workspaceProvider);
    if (workspaceState.workspace == null) {
      if (workspaceState.errorMessage != null) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: AppSpacing.paddingMedium,
              child: ErrorHttpFormat(
                message: workspaceState.errorMessage!,
                onRetry: () =>
                    ref.read(workspaceProvider.notifier).getContext(),
              ),
            ),
          ),
        );
      }
      return const _AuthGateLoadingView(message: 'Preparando tu espacio...');
    }

    return const MainNavigationScreen();
  }
}

class _AuthGateLoadingView extends StatelessWidget {
  final String message;

  const _AuthGateLoadingView({required this.message});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: AppSpacing.paddingMedium,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/logo_t.png',
                height: 72,
                excludeFromSemantics: true,
              ),
              AppSpacing.heightMedium,
              TextFormat.title('Colportando', fontWeight: FontWeight.bold),
              AppSpacing.heightMedium,
              AppSpacing.heightSmall,
              const CircularLoading(),
              AppSpacing.heightMedium,
              TextFormat.bodySecondary(message, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
