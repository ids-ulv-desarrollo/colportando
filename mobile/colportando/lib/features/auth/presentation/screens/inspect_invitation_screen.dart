import 'package:colportando/core/router/global_route.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/utils/global_validator.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:colportando/core/widgets/overlays/snackbar_format.dart';
import 'package:colportando/features/auth/presentation/riverpod/auth_riverpod.dart';
import 'package:colportando/features/auth/presentation/screens/signup_screen.dart';
import 'package:colportando/features/auth/presentation/widgets/auth_shell_format.dart';
import 'package:colportando/features/auth/presentation/widgets/code_cells_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Pantalla para consultar una invitación recibida.
class InspectInvitationScreen extends ConsumerStatefulWidget {
  final bool cardOnly;
  final ValueChanged<SignupArguments>? onInvitationValid;
  final VoidCallback? onBack;

  const InspectInvitationScreen({
    super.key,
    this.cardOnly = false,
    this.onInvitationValid,
    this.onBack,
  });

  @override
  ConsumerState<InspectInvitationScreen> createState() =>
      _InspectInvitationScreenState();
}

class _InspectInvitationScreenState
    extends ConsumerState<InspectInvitationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  String _codeValue = '';
  bool _isSuccess = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  // Consulta la invitación y abre la pantalla de registro.
  Future<void> _handleInspect() async {
    final codeError = GlobalValidator.validateInvitationCode(_codeValue);
    if (codeError != null) {
      SnackBarFormat().show(context, codeError, isError: true);
      return;
    }

    final email = _emailController.text.trim();
    final info = await ref
        .read(authProvider.notifier)
        .inspectInvitation(email: email, code: _codeValue);
    if (!mounted || info == null) return;

    setState(() => _isSuccess = true);
    await Future.delayed(const Duration(milliseconds: 950));
    if (!mounted) return;

    final nextArgs = SignupArguments(
      email: email,
      code: _codeValue,
      clubName: info['clubName']?.toString(),
    );
    if (widget.onInvitationValid != null) {
      widget.onInvitationValid!(nextArgs);
    } else {
      Navigator.pushNamed(context, GlobalRoute.signup, arguments: nextArgs);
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
      title: "Invitación",
      subtitle: "Ingresa el código de 12 caracteres y el correo de tu invitación.",
      backLabel: "Volver a iniciar sesión",
      cardOnly: widget.cardOnly,
      onBack: widget.onBack,
      formKey: _formKey,
      children: [
        CodeCellsFormat(
          length: 12,
          alphanumeric: true,
          isSuccess: _isSuccess,
          onChanged: (value) => _codeValue = value,
        ),
        AppSpacing.heightMedium,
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
          label: "Validar",
          formKey: _formKey,
          isLoading: authState.isLoading,
          isError: authState.errorMessage != null,
          onPressed: _handleInspect,
        ),
      ],
    );
  }
}
