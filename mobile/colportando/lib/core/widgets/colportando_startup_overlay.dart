import 'dart:async';

import 'package:colportando/core/theme/app_color.dart';
import 'package:flutter/material.dart';

// Duración única de la animación de arranque desde que Rive está listo.
const kColportandoIntroDuration = Duration(milliseconds: 4500);
const _kFadeDuration = Duration(milliseconds: 180);
const _kLoadTimeout = Duration(seconds: 8);

// Crear una vez en main() antes de runApp y pasar a MainApp.
class ColportandoLaunch {
  bool _claimed = false;

  bool _claim() {
    if (_claimed) return false;
    _claimed = true;
    return true;
  }
}

typedef IntroLogoBuilder = Widget Function(
  BuildContext context,
  Brightness brightness,
  VoidCallback onReady,
  VoidCallback onError,
);

// Montar en el builder de MaterialApp manteniendo el hijo montado durante la intro.
class ColportandoStartupOverlay extends StatefulWidget {
  const ColportandoStartupOverlay({
    super.key,
    required this.launch,
    required this.child,
    required this.logoBuilder,
    this.duration = kColportandoIntroDuration,
  });

  final ColportandoLaunch launch;
  final Widget child;
  final IntroLogoBuilder logoBuilder;
  final Duration duration;

  @override
  State<ColportandoStartupOverlay> createState() =>
      _ColportandoStartupOverlayState();
}

class _ColportandoStartupOverlayState extends State<ColportandoStartupOverlay> {
  bool _visible = false;
  bool _playbackStarted = false;
  bool _fading = false;
  Brightness? _brightness;
  Timer? _loadTimeout;
  Timer? _durationTimer;
  Timer? _fadeTimer;

  @override
  void initState() {
    super.initState();
    _visible = widget.launch._claim();
    if (_visible) _loadTimeout = Timer(_kLoadTimeout, _remove);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_visible && MediaQuery.disableAnimationsOf(context)) {
      _cancelTimers();
      _visible = false;
    }
  }

  void _ready() {
    if (!mounted || !_visible || _playbackStarted) return;
    _playbackStarted = true;
    _loadTimeout?.cancel();
    _durationTimer = Timer(widget.duration, _startFadeOut);
  }

  void _startFadeOut() {
    if (!mounted || !_visible || _fading) return;
    setState(() => _fading = true);
    _fadeTimer = Timer(_kFadeDuration, _remove);
  }

  void _error() => scheduleMicrotask(_remove);

  void _cancelTimers() {
    _loadTimeout?.cancel();
    _durationTimer?.cancel();
    _fadeTimer?.cancel();
  }

  void _remove() {
    _cancelTimers();
    if (!mounted || !_visible) return;
    setState(() => _visible = false);
  }

  @override
  void dispose() {
    _cancelTimers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_visible) _brightness ??= Theme.of(context).brightness;
    final mode = _brightness ?? Theme.of(context).brightness;
    final isDark = mode == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(
          excluding: _visible,
          child: ExcludeFocus(
            excluding: _visible,
            child: IgnorePointer(ignoring: _visible, child: widget.child),
          ),
        ),
        if (_visible)
          AbsorbPointer(
            child: AnimatedOpacity(
              opacity: _fading ? 0 : 1,
              duration: _kFadeDuration,
              child: DecoratedBox(
                // Mismo fondo base que la app para una transición continua al terminar el splash.
                decoration: BoxDecoration(
                  gradient: AppColor.backgroundGradient(context),
                ),
                child: DecoratedBox(
                  // Halo radial centrado de acento (secondary en oscuro, primary en claro).
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 0.95,
                      colors: isDark
                          ? [
                              AppColor.secondary.withValues(alpha: 0.45),
                              AppColor.secondary.withValues(alpha: 0.14),
                              Colors.transparent,
                            ]
                          : [
                              AppColor.primary.withValues(alpha: 0.22),
                              AppColor.primary.withValues(alpha: 0.08),
                              Colors.transparent,
                            ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                  child: Builder(
                    builder: (context) => widget.logoBuilder(
                      context,
                      mode,
                      _ready,
                      _error,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
