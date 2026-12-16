import 'dart:math' as math;
import 'package:colportando/features/auth/presentation/screens/forgot_password_screen.dart';
import 'package:colportando/features/auth/presentation/screens/inspect_invitation_screen.dart';
import 'package:colportando/features/auth/presentation/screens/reset_password_screen.dart';
import 'package:colportando/features/auth/presentation/screens/signin_screen.dart';
import 'package:colportando/features/auth/presentation/screens/signup_screen.dart';
import 'package:colportando/features/auth/presentation/widgets/auth_shell_format.dart';
import 'package:flutter/material.dart';

enum _AuthStep { login, forgot, reset, invitation, signup }

// Contenedor unificado de Auth donde solo la tarjeta glass gira 180° en 3D como en Web.
class AuthFlowScreen extends StatefulWidget {
  const AuthFlowScreen({super.key});

  @override
  State<AuthFlowScreen> createState() => _AuthFlowScreenState();
}

class _AuthFlowScreenState extends State<AuthFlowScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  _AuthStep _currentStep = _AuthStep.login;
  _AuthStep _targetStep = _AuthStep.login;
  bool _forward = true;
  String _resetEmail = '';
  SignupArguments _signupArgs = const SignupArguments(email: '', code: '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _flipTo(_AuthStep next, {bool forward = true}) async {
    if (_controller.isAnimating || next == _currentStep) return;
    setState(() {
      _targetStep = next;
      _forward = forward;
    });
    await _controller.forward(from: 0);
    if (!mounted) return;
    setState(() => _currentStep = _targetStep);
    _controller.reset();
  }

  void _handleBack() {
    switch (_currentStep) {
      case _AuthStep.reset:
        _flipTo(_AuthStep.forgot, forward: false);
      case _AuthStep.signup:
        _flipTo(_AuthStep.invitation, forward: false);
      case _AuthStep.forgot:
      case _AuthStep.invitation:
        _flipTo(_AuthStep.login, forward: false);
      case _AuthStep.login:
        break;
    }
  }

  Widget _buildStep(_AuthStep step) {
    return switch (step) {
      _AuthStep.login => SigninScreen(
        key: const ValueKey('login'),
        cardOnly: true,
        onForgotPassword: () => _flipTo(_AuthStep.forgot),
        onInspectInvitation: () => _flipTo(_AuthStep.invitation),
      ),
      _AuthStep.forgot => ForgotPasswordScreen(
        key: const ValueKey('forgot'),
        cardOnly: true,
        onCodeSent: (email) {
          _resetEmail = email;
          _flipTo(_AuthStep.reset);
        },
        onBack: () => _flipTo(_AuthStep.login, forward: false),
      ),
      _AuthStep.reset => ResetPasswordScreen(
        key: const ValueKey('reset'),
        cardOnly: true,
        email: _resetEmail,
        onSuccess: () => _flipTo(_AuthStep.login, forward: false),
        onBack: () => _flipTo(_AuthStep.forgot, forward: false),
      ),
      _AuthStep.invitation => InspectInvitationScreen(
        key: const ValueKey('invitation'),
        cardOnly: true,
        onInvitationValid: (args) {
          _signupArgs = args;
          _flipTo(_AuthStep.signup);
        },
        onBack: () => _flipTo(_AuthStep.login, forward: false),
      ),
      _AuthStep.signup => SignupScreen(
        key: const ValueKey('signup'),
        cardOnly: true,
        arguments: _signupArgs,
        onSuccess: () => _flipTo(_AuthStep.login, forward: false),
        onBack: () => _flipTo(_AuthStep.invitation, forward: false),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final flipper = AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(_controller.value);
        final isSecondHalf = t >= 0.5;
        final step = isSecondHalf ? _targetStep : _currentStep;
        final dir = _forward ? 1.0 : -1.0;
        final angle = isSecondHalf ? -dir * (1.0 - t) * math.pi : dir * t * math.pi;
        final scale = 1.0 - (0.05 * math.sin(t * math.pi));

        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..scaleByDouble(scale, scale, 1.0, 1.0)
            ..rotateY(angle),
          child: _buildStep(step),
        );
      },
    );

    return PopScope(
      canPop: _currentStep == _AuthStep.login,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: AuthShellFormat.buildPage(
        context,
        showHeroTitle: _targetStep == _AuthStep.login,
        card: flipper,
      ),
    );
  }
}
