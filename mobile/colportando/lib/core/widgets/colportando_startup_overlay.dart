import 'dart:async';

import 'package:flutter/material.dart';

import 'colportando_intro_background.dart';

/// Crear una vez en main(), antes de runApp, y pasar a MainApp.
/// No crear en build ni persistir en almacenamiento.
class ColportandoLaunch {
  bool _claimed = false;

  bool _claim() {
    if (_claimed) return false;
    _claimed = true;
    return true;
  }
}

/// El reproductor llama a onReady cuando empieza la reproducción real.
/// Llama a onError si no puede cargar o reproducir el recurso.
typedef IntroLogoBuilder =
    Widget Function(
      BuildContext context,
      Brightness brightness,
      VoidCallback onReady,
      VoidCallback onFinished,
      VoidCallback onError,
    );

/// Montar al final del builder de MaterialApp, encima del contenido existente.
/// La primera capa del Stack permanece montada, incluso al terminar la intro.
class ColportandoStartupOverlay extends StatefulWidget {
  const ColportandoStartupOverlay({
    super.key,
    required this.launch,
    required this.child,
    required this.logoBuilder,
    this.themeReady = true,
  });

  final ColportandoLaunch launch;
  final Widget child;
  final IntroLogoBuilder logoBuilder;
  final bool themeReady;

  @override
  State<ColportandoStartupOverlay> createState() =>
      _ColportandoStartupOverlayState();
}

class _ColportandoStartupOverlayState extends State<ColportandoStartupOverlay> {
  bool _visible = false;
  bool _playbackStarted = false;
  bool _fading = false;
  Brightness? _brightness;
  Stopwatch? _playbackStopwatch;
  Timer? _loadTimeout;
  Timer? _fadeTimer;

  @override
  void initState() {
    super.initState();
    _visible = widget.launch._claim();
    if (_visible && widget.themeReady) _startLoadTimeout();
  }

  @override
  void didUpdateWidget(ColportandoStartupOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_visible && !oldWidget.themeReady && widget.themeReady) {
      _startLoadTimeout();
    }
  }

  void _startLoadTimeout() {
    _loadTimeout?.cancel();
    // Solo protege la carga; la duración de reproducción se mide en los ticks de Rive.
    _loadTimeout = Timer(
      const Duration(seconds: 15),
      () => _remove(reason: 'load-timeout'),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_visible && MediaQuery.disableAnimationsOf(context)) {
      _loadTimeout?.cancel();
      _logDisappearance('reduced-motion');
      _visible = false;
    }
  }

  void _ready() {
    if (!mounted || !_visible || _playbackStarted) return;
    _playbackStarted = true;
    _loadTimeout?.cancel();
    _playbackStopwatch = Stopwatch()..start();
    debugPrint(
      '[ColportandoStartup] playback-started '
      'at=${DateTime.now().toIso8601String()}',
    );
    setState(() {});
  }

  void _finished() {
    if (!mounted || !_visible || !_playbackStarted || _fading) return;
    debugPrint(
      '[ColportandoStartup] final-fade-start '
      'at=${DateTime.now().toIso8601String()} '
      'playbackWallMs=${_playbackStopwatch?.elapsedMilliseconds}',
    );
    setState(() => _fading = true);
    _fadeTimer = Timer(
      const Duration(milliseconds: 180),
      () => _remove(reason: 'playback-finished'),
    );
  }

  void _error() {
    // El reproductor también puede notificar un error durante build.
    scheduleMicrotask(() => _remove(reason: 'rive-error'));
  }

  void _logDisappearance(String reason) {
    debugPrint(
      '[ColportandoStartup] intro-disappeared '
      'reason=$reason at=${DateTime.now().toIso8601String()} '
      'playbackWallMs=${_playbackStopwatch?.elapsedMilliseconds}',
    );
  }

  void _remove({required String reason}) {
    _loadTimeout?.cancel();
    _fadeTimer?.cancel();
    if (!mounted || !_visible) return;
    _logDisappearance(reason);
    setState(() => _visible = false);
  }

  @override
  void dispose() {
    _loadTimeout?.cancel();
    _fadeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_visible && widget.themeReady) {
      _brightness ??= theme.brightness;
    }
    final mode = _brightness;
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
              duration: const Duration(milliseconds: 180),
              child: mode == null
                  ? ColoredBox(color: theme.scaffoldBackgroundColor)
                  : ColportandoIntroBackground(
                      brightness: mode,
                      loop: false,
                      play: _playbackStarted,
                      child: Builder(
                        builder: (context) => widget.logoBuilder(
                          context,
                          mode,
                          _ready,
                          _finished,
                          _error,
                        ),
                      ),
                    ),
            ),
          ),
      ],
    );
  }
}
