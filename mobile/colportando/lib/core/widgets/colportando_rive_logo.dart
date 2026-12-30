import 'dart:async';

import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

const _darkAsset = 'assets/rive/colportando_dark.riv';
const _lightAsset = 'assets/rive/colportando_light.riv';

String riveAssetForBrightness(Brightness brightness) =>
    brightness == Brightness.dark ? _darkAsset : _lightAsset;

// Carga y muestra el archivo Rive correspondiente al brillo activo.
class ColportandoRiveLogo extends StatefulWidget {
  const ColportandoRiveLogo({
    super.key,
    required this.brightness,
    required this.riveFactory,
    this.onReady,
    this.onError,
  });

  final Brightness brightness;
  final rive.Factory riveFactory;
  final VoidCallback? onReady;
  final void Function(Object error, StackTrace stackTrace)? onError;

  @override
  State<ColportandoRiveLogo> createState() => _ColportandoRiveLogoState();
}

class _ColportandoRiveLogoState extends State<ColportandoRiveLogo> {
  String? _assetPath;
  rive.File? _file;
  rive.RiveWidgetController? _controller;
  var _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _assetPath = riveAssetForBrightness(widget.brightness);
    unawaited(_loadAnimation(_assetPath!, ++_loadGeneration));
  }

  @override
  void didUpdateWidget(ColportandoRiveLogo oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextAsset = riveAssetForBrightness(widget.brightness);
    if (nextAsset == _assetPath && oldWidget.riveFactory == widget.riveFactory) {
      return;
    }
    _assetPath = nextAsset;
    unawaited(_loadAnimation(nextAsset, ++_loadGeneration));
  }

  Future<void> _loadAnimation(String assetPath, int generation) async {
    rive.File? candidateFile;
    rive.RiveWidgetController? candidateController;

    try {
      final file = await rive.File.asset(assetPath, riveFactory: widget.riveFactory);
      if (file == null) throw StateError('Rive no pudo decodificar $assetPath.');
      candidateFile = file;

      final controller = rive.RiveWidgetController(file);
      candidateController = controller;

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
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        previousController?.dispose();
        previousFile?.dispose();
        if (mounted && generation == _loadGeneration) widget.onReady?.call();
      });
    } catch (error, stackTrace) {
      candidateController?.dispose();
      candidateFile?.dispose();
      if (!mounted || generation != _loadGeneration) return;
      widget.onError?.call(error, stackTrace);
    }
  }

  @override
  void dispose() {
    _loadGeneration++;
    _controller?.dispose();
    _file?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (controller == null) return const SizedBox.expand();
    return rive.RiveWidget(
      key: ValueKey(controller),
      controller: controller,
      fit: rive.Fit.contain,
      alignment: Alignment.center,
    );
  }
}
