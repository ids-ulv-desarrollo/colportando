import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/auth/presentation/widgets/auth_shell_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SigninScreen extends ConsumerStatefulWidget {
  final bool cardOnly;
  final VoidCallback? onForgotPassword;
  final VoidCallback? onInspectInvitation;

  const SigninScreen({
    super.key,
    this.cardOnly = false,
    this.onForgotPassword,
    this.onInspectInvitation,
  });

  @override
  ConsumerState<SigninScreen> createState() => _SigninScreenState();
}

class _SigninScreenState extends ConsumerState<SigninScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Método para manejar el inicio de sesión.
  void _handleLogin() {
    ref
        .read(authProvider.notifier)
        .login(
          email: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    // No redibuja la vista; se ejecuta algo puntual (mostrar alertas) cuando el estado cambia.
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final authState = ref.watch(authProvider);

    return AuthShellFormat(
      formKey: _formKey,
      title: "Iniciar sesión",
      subtitle: "Ingresa tus credenciales para continuar.",
      showHeroTitle: true,
      showBackButton: false,
      cardOnly: widget.cardOnly,
      children: [
        InputTextFormart(
          controller: _emailController,
          labelText: "Correo electrónico",
          hintText: "correo@ejemplo.com",
          prefixIcon: AppIcon.email,
          keyboardType: TextInputType.emailAddress,
          maxLength: 100,
          validator: GlobalValidator.validateEmail,
        ),
        AppSpacing.heightMedium,
        InputTextFormart(
          controller: _passwordController,
          labelText: "Contraseña",
          hintText: "••••••••",
          prefixIcon: AppIcon.password,
          maxLength: 50,
          validator: GlobalValidator.validatePassword,
        ),
        Align(
          alignment: Alignment.centerRight,
          child: ButtonFormat.text(
            label: "¿Olvidaste tu contraseña?",
            onPressed: () {
              if (!authState.isLoading) {
                if (widget.onForgotPassword != null) {
                  widget.onForgotPassword!();
                } else {
                  Navigator.pushNamed(context, GlobalRoute.forgotPassword);
                }
              }
            },
          ),
        ),
        AppSpacing.heightMedium,
        ButtonFormat.primary(
          label: "Acceso",
          formKey: _formKey,
          isLoading: authState.isLoading,
          isError: authState.errorMessage != null,
          onPressed: _handleLogin,
        ),
        AppSpacing.heightMedium,
        AppSpacing.heightMedium,
        TextFormat.bodySecondary("¿Tienes una invitación?", textAlign: .center),
        AppSpacing.heightSmall,
        ButtonFormat.secondary(
          label: "Crear cuenta",
          onPressed: widget.onInspectInvitation ??
              () => Navigator.pushNamed(context, GlobalRoute.inspectInvitation),
        ),
      ],
    );
  }
}
