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
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla para confirmar el código recibido y definir la nueva contraseña.
class ResetPasswordScreen extends ConsumerStatefulWidget {
  final String? email;

  const ResetPasswordScreen({super.key, this.email});

  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCells = List.generate(8, (_) => TextEditingController());
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    for (final c in _codeCells) {
      c.dispose();
    }
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String get _codeValue => _codeCells.map((c) => c.text.trim()).join();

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

    SnackBarFormat().show(
      context,
      "Contraseña actualizada. Inicia sesión con tu nueva contraseña",
    );
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.pushNamedAndRemoveUntil(
      context,
      GlobalRoute.initial,
      (route) => false,
    );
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
    final email =
        widget.email ??
        (ModalRoute.of(context)?.settings.arguments as String?) ??
        '';

    Widget otpCell(int idx) {
      return Expanded(
        child: AnimatedScale(
          scale: _codeCells[idx].text.isNotEmpty ? 1.03 : 1.0,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutBack,
          child: InputTextFormart(
            controller: _codeCells[idx],
            hintText: "•",
            keyboardType: TextInputType.number,
            maxLength: 1,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => setState(() {}),
          ),
        ),
      );
    }

    return AuthShellFormat(
      title: "Restablecer contraseña",
      subtitle: "Se envió un código a $email.",
      formKey: _formKey,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              otpCell(i),
              if (i < 3) AppSpacing.widthSmall,
            ],
          ],
        ),
        AppSpacing.heightSmall,
        Row(
          children: [
            for (var i = 4; i < 8; i++) ...[
              otpCell(i),
              if (i < 7) AppSpacing.widthSmall,
            ],
          ],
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
