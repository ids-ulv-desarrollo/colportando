import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/auth/presentation/widgets/auth_shell_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla para solicitar el código de recuperación de contraseña.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  final bool fromProfile;
  final String? initialEmail;
  final bool cardOnly;
  final ValueChanged<String>? onCodeSent;
  final VoidCallback? onBack;

  const ForgotPasswordScreen({
    super.key,
    this.fromProfile = false,
    this.initialEmail,
    this.cardOnly = false,
    this.onCodeSent,
    this.onBack,
  });

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.initialEmail != null && widget.initialEmail!.isNotEmpty) {
      _emailController.text = widget.initialEmail!;
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  // Solicita el código de restablecimiento mediante authProvider.
  Future<void> _handleRequestCode() async {
    final email = _emailController.text.trim();
    final isRequested = await ref
        .read(authProvider.notifier)
        .requestPasswordReset(email: email);
    if (!mounted) return;

    if (isRequested) {
      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      if (widget.onCodeSent != null) {
        widget.onCodeSent!(email);
      } else {
        Navigator.pushNamed(
          context,
          GlobalRoute.resetPassword,
          arguments: email,
        );
        Navigator.pushNamed(
          context,
          GlobalRoute.resetPassword,
          arguments: {'email': email, 'fromProfile': widget.fromProfile},
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authProvider, (previous, next) {
      if (next.errorMessage != null &&
          next.errorMessage != previous?.errorMessage) {
        SnackBarFormat().show(context, next.errorMessage!, isError: true);
      }
    });

    final authState = ref.watch(authProvider);

    return AuthShellFormat(
      title: "Recuperar contraseña",
      subtitle: "Ingresa tu correo para recibir el código de 8 dígitos.",
      backLabel: widget.fromProfile
          ? "Volver al perfil"
          : "Volver a iniciar sesión",
      cardOnly: widget.cardOnly,
      onBack: widget.onBack,
      formKey: _formKey,
      children: [
        InputTextFormart(
          controller: _emailController,
          labelText: "Correo electrónico",
          hintText: "correo@ejemplo.com",
          prefixIcon: AppIcon.email,
          keyboardType: TextInputType.emailAddress,
          maxLength: 320,
          validator: GlobalValidator.validateEmail,
        ),
        AppSpacing.heightMedium,
        ButtonFormat.primary(
          label: "Enviar código",
          formKey: _formKey,
          isLoading: authState.isLoading,
          isError: authState.errorMessage != null,
          onPressed: _handleRequestCode,
        ),
      ],
    );
  }
}
