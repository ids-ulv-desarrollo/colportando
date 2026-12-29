import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

const _darkAsset = 'assets/rive/colportando_dark.riv';
const _lightAsset = 'assets/rive/colportando_light.riv';
const _startupPlaybackDurationSeconds = 2.8;

String riveAssetForBrightness(Brightness brightness) =>
    brightness == Brightness.dark ? _darkAsset : _lightAsset;

typedef RiveLogoLoadingBuilder =
    Widget Function(BuildContext context, bool hasContent);
typedef RiveLogoErrorBuilder =
    Widget Function(BuildContext context, Object error);
typedef RiveLogoErrorCallback =
    void Function(Object error, StackTrace stackTrace);

class ColportandoRiveLogo extends StatefulWidget {
  const ColportandoRiveLogo({
    super.key,
    required this.brightness,
    required this.riveFactory,
    this.replayToken = 0,
    this.onReady,
    this.onFinished,
    this.onError,
    this.logStartupTiming = false,
    this.loadingBuilder,
    this.errorBuilder,
  });

  final Brightness brightness;
  final rive.Factory riveFactory;
  final int replayToken;
  final VoidCallback? onReady;
  final VoidCallback? onFinished;
  final RiveLogoErrorCallback? onError;
  final bool logStartupTiming;
  final RiveLogoLoadingBuilder? loadingBuilder;
  final RiveLogoErrorBuilder? errorBuilder;

  @override
  State<ColportandoRiveLogo> createState() => _ColportandoRiveLogoState();
}

class _ColportandoRiveLogoState extends State<ColportandoRiveLogo> {
  String? _assetPath;
  rive.File? _file;
  rive.RiveWidgetController? _controller;
  Object? _loadError;
  var _loadGeneration = 0;
  var _isLoading = true;
  Duration? _fileLoadDuration;
  var _playbackElapsedSeconds = 0.0;
  var _playbackFrameCount = 0;
  var _nextProgressLogSeconds = 1;
  var _playbackStarted = false;
  var _playbackFinished = false;

  @override
  void initState() {
    super.initState();
    final assetPath = riveAssetForBrightness(widget.brightness);
    _assetPath = assetPath;
    _resetPlaybackTiming();
    unawaited(_loadAnimation(assetPath, ++_loadGeneration));
  }

  @override
  void didUpdateWidget(ColportandoRiveLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextAsset = riveAssetForBrightness(widget.brightness);
    if (nextAsset == _assetPath &&
        oldWidget.riveFactory == widget.riveFactory &&
        oldWidget.replayToken == widget.replayToken) {
      return;
    }

    if (widget.logStartupTiming) {
      debugPrint(
        '[ColportandoStartup] rive-controller-reload '
        'at=${DateTime.now().toIso8601String()} '
        'oldAsset=${_assetPath ?? 'none'} newAsset=$nextAsset '
        'factoryChanged=${oldWidget.riveFactory != widget.riveFactory} '
        'replayChanged=${oldWidget.replayToken != widget.replayToken}',
      );
    }
    _assetPath = nextAsset;
    _loadError = null;
    _isLoading = true;
    _resetPlaybackTiming();
    unawaited(_loadAnimation(nextAsset, ++_loadGeneration));
  }

  void _resetPlaybackTiming() {
    _fileLoadDuration = null;
    _playbackElapsedSeconds = 0;
    _playbackFrameCount = 0;
    _nextProgressLogSeconds = 1;
    _playbackStarted = false;
    _playbackFinished = false;
  }

  Future<void> _loadAnimation(String assetPath, int generation) async {
    final loadStopwatch = Stopwatch()..start();
    if (widget.logStartupTiming) {
      debugPrint(
        '[ColportandoStartup] rive-load-start '
        'asset=$assetPath at=${DateTime.now().toIso8601String()}',
      );
    }
    rive.File? candidateFile;
    rive.RiveWidgetController? candidateController;

    try {
      final file = await rive.File.asset(
        assetPath,
        riveFactory: widget.riveFactory,
      );
      if (file == null) {
        throw StateError('Rive no pudo decodificar el archivo $assetPath.');
      }
      final fileLoadDuration = loadStopwatch.elapsed;
      if (widget.logStartupTiming) {
        debugPrint(
          '[ColportandoStartup] rive-file-loaded '
          'asset=$assetPath at=${DateTime.now().toIso8601String()} '
          'loadMs=${fileLoadDuration.inMilliseconds}',
        );
      }
      candidateFile = file;

      final controller = _StartupRiveWidgetController(
        file,
        logAdvances: widget.logStartupTiming,
        onAdvance: (elapsedSeconds, needsAdvance, controllerActive) =>
            _handleRiveAdvance(
              generation,
              elapsedSeconds,
              needsAdvance,
              controllerActive: controllerActive,
            ),
      );
      candidateController = controller;
      _logRiveStructure(file, controller);
      if (widget.logStartupTiming) {
        debugPrint(
          '[ColportandoStartup] rive-controller-created '
          'at=${DateTime.now().toIso8601String()} '
          'controller=${identityHashCode(controller)} '
          'artboard=${controller.artboard.name} '
          'stateMachine=${controller.stateMachine.name} '
          'active=${controller.active}',
        );
      }

      if (!mounted || generation != _loadGeneration) {
        controller.dispose();
        file.dispose();
        return;
      }

      final previousController = _controller;
      final previousFile = _file;
      setState(() {
        _controller = controller;
        _file = file;
        _fileLoadDuration = fileLoadDuration;
        _loadError = null;
        _isLoading = false;
      });
      if (previousController != null || previousFile != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          previousController?.dispose();
          previousFile?.dispose();
        });
      }
    } catch (error, stackTrace) {
      candidateController?.dispose();
      candidateFile?.dispose();
      debugPrint('Failed to load $assetPath: $error');
      debugPrintStack(stackTrace: stackTrace);
      if (widget.logStartupTiming) {
        debugPrint(
          '[ColportandoStartup] rive-load-failed '
          'asset=$assetPath at=${DateTime.now().toIso8601String()} '
          'loadMs=${loadStopwatch.elapsedMilliseconds} error=$error',
        );
      }

      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loadError = error;
        _isLoading = false;
      });
      widget.onError?.call(error, stackTrace);
    }
  }

  void _handleRiveAdvance(
    int generation,
    double elapsedSeconds,
    bool needsAdvance, {
    required bool controllerActive,
  }) {
    if (!mounted || generation != _loadGeneration || elapsedSeconds <= 0) {
      return;
    }

    _playbackElapsedSeconds += elapsedSeconds;
    _playbackFrameCount++;

    if (!_playbackStarted) {
      _playbackStarted = true;
      if (widget.logStartupTiming) {
        debugPrint(
          '[ColportandoStartup] rive-playback-start '
          'asset=$_assetPath at=${DateTime.now().toIso8601String()} '
          'loadMs=${_fileLoadDuration?.inMilliseconds} '
          'firstAdvanceMs=${(elapsedSeconds * 1000).round()} '
          'needsAdvance=$needsAdvance',
        );
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || generation != _loadGeneration) return;
        widget.onReady?.call();
      });
    }

    if (widget.logStartupTiming &&
        _playbackElapsedSeconds >= _nextProgressLogSeconds) {
      debugPrint(
        '[ColportandoStartup] rive-advance '
        'elapsedMs=${(_playbackElapsedSeconds * 1000).round()} '
        'frames=$_playbackFrameCount needsAdvance=$needsAdvance '
        'controllerActive=$controllerActive',
      );
      _nextProgressLogSeconds = _playbackElapsedSeconds.floor() + 1;
    }

    // La máquina Luau sigue solicitando avances y no emite un evento de fin.
    if (!_playbackFinished &&
        _playbackElapsedSeconds >= _startupPlaybackDurationSeconds) {
      _playbackFinished = true;
      if (widget.logStartupTiming) {
        debugPrint(
          '[ColportandoStartup] rive-playback-finished '
          'at=${DateTime.now().toIso8601String()} '
          'advancedMs=${(_playbackElapsedSeconds * 1000).round()} '
          'frames=$_playbackFrameCount needsAdvance=$needsAdvance',
        );
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || generation != _loadGeneration) return;
        widget.onFinished?.call();
      });
    }
  }

  void _logRiveStructure(rive.File file, rive.RiveWidgetController controller) {
    final artboard = file.artboard(controller.artboard.name);
    final stateMachineNames = <String>[];
    final temporaryMachines = <rive.StateMachine>[];
    try {
      if (artboard != null) {
        for (var index = 0; index < artboard.stateMachineCount(); index++) {
          final machine = artboard.stateMachineAt(index);
          if (machine != null) {
            temporaryMachines.add(machine);
            stateMachineNames.add(machine.name);
          }
        }
      }

      debugPrint('Rive artboards found: ${file.artboardNames.join(', ')}');
      debugPrint('Rive artboard selected: ${controller.artboard.name}');
      debugPrint(
        'Rive state machines found on "${controller.artboard.name}": '
        '${stateMachineNames.join(', ')}',
      );
      debugPrint(
        'Rive state machine selected: ${controller.stateMachine.name}',
      );
    } finally {
      for (final machine in temporaryMachines) {
        machine.dispose();
      }
      artboard?.dispose();
    }
  }

  @override
  void dispose() {
    if (widget.logStartupTiming && _controller != null) {
      debugPrint(
        '[ColportandoStartup] rive-controller-disposed '
        'at=${DateTime.now().toIso8601String()} '
        'controller=${identityHashCode(_controller!)} '
        'frames=$_playbackFrameCount '
        'advancedMs=${(_playbackElapsedSeconds * 1000).round()}',
      );
    }
    _loadGeneration++;
    _controller?.dispose();
    _file?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final error = _loadError;
    final loadingBuilder = widget.loadingBuilder;
    final errorBuilder = widget.errorBuilder;
    final loading = _isLoading
        ? loadingBuilder?.call(context, controller != null)
        : null;
    final errorWidget = error == null
        ? null
        : errorBuilder?.call(context, error);

    if (controller == null) {
      if (error != null) {
        return errorBuilder?.call(context, error) ?? const SizedBox.expand();
      }
      return loading ?? const SizedBox.expand();
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        rive.RiveWidget(
          key: ValueKey(controller),
          controller: controller,
          fit: rive.Fit.contain,
          alignment: Alignment.center,
        ),
        ?loading,
        ?errorWidget,
      ],
    );
  }
}

base class _StartupRiveWidgetController extends rive.RiveWidgetController {
  _StartupRiveWidgetController(
    super.file, {
    required this.onAdvance,
    required this.logAdvances,
  }) {
    if (logAdvances) {
      stateMachine.addEventListener(_logEvent);
    }
  }

  final void Function(double elapsedSeconds, bool needsAdvance, bool active)
  onAdvance;
  final bool logAdvances;
  var _loggedInitialAdvances = 0;
  var _advanceElapsedSeconds = 0.0;
  var _nextAdvanceLogSeconds = 0.5;

  @override
  bool advance(double elapsedSeconds) {
    final needsAdvance = super.advance(elapsedSeconds);
    onAdvance(elapsedSeconds, needsAdvance, active);
    if (logAdvances && elapsedSeconds > 0) {
      _advanceElapsedSeconds += elapsedSeconds;
      if (_loggedInitialAdvances < 3) {
        _loggedInitialAdvances++;
        debugPrint(
          '[ColportandoStartup] rive-frame '
          'controller=${identityHashCode(this)} '
          'frame=$_loggedInitialAdvances '
          'deltaMs=${(elapsedSeconds * 1000).round()} '
          'needsAdvance=$needsAdvance active=$active',
        );
      }
      if (_advanceElapsedSeconds >= _nextAdvanceLogSeconds) {
        debugPrint(
          '[ColportandoStartup] rive-frame-progress '
          'controller=${identityHashCode(this)} '
          'elapsedMs=${(_advanceElapsedSeconds * 1000).round()} '
          'needsAdvance=$needsAdvance active=$active',
        );
        _nextAdvanceLogSeconds = _advanceElapsedSeconds + 0.5;
      }
    }
    return needsAdvance;
  }

  void _logEvent(rive.Event event) {
    debugPrint(
      '[ColportandoStartup] rive-event '
      'name=${event.name} type=${event.type} '
      'secondsDelay=${event.secondsDelay}',
    );
  }

  @override
  void dispose() {
    if (logAdvances) {
      stateMachine.removeEventListener(_logEvent);
    }
    super.dispose();
  }
}
