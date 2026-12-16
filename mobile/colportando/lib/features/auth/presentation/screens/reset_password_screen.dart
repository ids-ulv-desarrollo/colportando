import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/inputs/password_strength_format.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/auth/presentation/widgets/auth_shell_format.dart';
import 'package:colportando/features/auth/presentation/widgets/code_cells_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla para confirmar el código recibido y definir la nueva contraseña.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  final String? email;
  final bool fromProfile;
  final bool cardOnly;
  final VoidCallback? onSuccess;
  final VoidCallback? onBack;

  const ResetPasswordScreen({
    super.key,
    this.email,
    this.fromProfile = false,
    this.cardOnly = false,
    this.onSuccess,
    this.onBack,
  });

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  String _codeValue = '';
  bool _isSuccess = false;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Confirma el cambio y regresa al inicio de sesión.
  Future<void> _handleResetPassword(String email) async {
    final codeError = GlobalValidator.validateEightDigitCode(_codeValue);
    if (codeError != null) {
      SnackBarFormat().show(context, codeError, isError: true);
      return;
    }

    final isUpdated = await ref
        .read(authProvider.notifier)
        .confirmPasswordReset(
          email: email,
          code: _codeValue,
          newPassword: _newPasswordController.text,
        );
    if (!mounted || !isUpdated) return;

    setState(() => _isSuccess = true);
    SnackBarFormat().show(
      context,
      "Contraseña actualizada. Inicia sesión con tu nueva contraseña",
    );
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    if (widget.onSuccess != null) {
      widget.onSuccess!();
    } else {
      Navigator.pushNamedAndRemoveUntil(
        context,
        GlobalRoute.initial,
        (route) => false,
      );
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
    final args = ModalRoute.of(context)?.settings.arguments;
    final email = widget.email ??
        (args is Map ? args['email']?.toString() : args?.toString()) ??
        '';

    return AuthShellFormat(
      title: "Restablecer contraseña",
      subtitle: "Se envió un código a $email.",
      backLabel: "Cambiar correo",
      cardOnly: widget.cardOnly,
      onBack: widget.onBack,
      formKey: _formKey,
      children: [
        CodeCellsFormat(
          length: 8,
          isSuccess: _isSuccess,
          onChanged: (value) => _codeValue = value,
        ),
        AppSpacing.heightMedium,
        InputTextFormart(
          controller: _newPasswordController,
          labelText: "Nueva contraseña",
          hintText: "••••••••",
          prefixIcon: AppIcon.password,
          maxLength: 256,
          validator: GlobalValidator.validatePassword,
        ),
        PasswordStrengthFormat(controller: _newPasswordController),
        AppSpacing.heightMedium,
        InputTextFormart(
          controller: _confirmPasswordController,
          labelText: "Confirmar contraseña",
          hintText: "••••••••",
          prefixIcon: AppIcon.password,
          maxLength: 256,
          validator: (value) => GlobalValidator.validateConfirmPassword(
            value,
            _newPasswordController.text,
          ),
        ),
        AppSpacing.heightMedium,
        ButtonFormat.primary(
          label: "Restablecer contraseña",
          formKey: _formKey,
          isLoading: authState.isLoading,
          isError: authState.errorMessage != null,
          onPressed: () => _handleResetPassword(email),
        ),
      ],
    );
  }
}
