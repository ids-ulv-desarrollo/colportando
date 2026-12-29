import 'package:colportando/core/widgets/colportando_intro_background.dart';
import 'package:colportando/core/widgets/colportando_rive_logo.dart';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

export 'package:colportando/core/widgets/colportando_rive_logo.dart'
    show riveAssetForBrightness;

class RivePreviewScreen extends StatefulWidget {
  const RivePreviewScreen({
    super.key,
    required this.riveFactory,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final rive.Factory riveFactory;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<RivePreviewScreen> createState() => _RivePreviewScreenState();
}

class _RivePreviewScreenState extends State<RivePreviewScreen> {
  Brightness? _brightness;
  var _replayToken = 0;
  var _isLoading = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final nextBrightness = Theme.of(context).brightness;
    if (nextBrightness == _brightness) return;
    _brightness = nextBrightness;
    _isLoading = true;
  }

  void _replay() {
    setState(() {
      _isLoading = true;
      _replayToken++;
    });
  }

  void _onAnimationReady() {
    if (!mounted || !_isLoading) return;
    setState(() => _isLoading = false);
  }

  void _onAnimationError(Object error, StackTrace stackTrace) {
    debugPrintStack(stackTrace: stackTrace);
    if (!mounted || !_isLoading) return;
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final brightness = theme.brightness;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: ColportandoIntroBackground(
        brightness: brightness,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColportandoRiveLogo(
                      brightness: brightness,
                      riveFactory: widget.riveFactory,
                      replayToken: _replayToken,
                      onReady: _onAnimationReady,
                      onError: _onAnimationError,
                      loadingBuilder: (context, hasContent) => hasContent
                          ? Align(
                              alignment: Alignment.topCenter,
                              child: LinearProgressIndicator(
                                color: theme.colorScheme.primary,
                              ),
                            )
                          : Center(
                              child: CircularProgressIndicator(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                      errorBuilder: (context, error) =>
                          _errorMessage(theme, error),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    _themeChoice(ThemeMode.system, 'Sistema'),
                    _themeChoice(ThemeMode.light, 'Claro'),
                    _themeChoice(ThemeMode.dark, 'Oscuro'),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: FilledButton.icon(
                  onPressed: _isLoading ? null : _replay,
                  icon: const Icon(Icons.replay),
                  label: const Text('Reproducir nuevamente'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _themeChoice(ThemeMode mode, String label) => ChoiceChip(
    label: Text(label),
    selected: widget.themeMode == mode,
    onSelected: (selected) {
      if (selected) widget.onThemeModeChanged(mode);
    },
  );

  Widget _errorMessage(ThemeData theme, Object error) => Padding(
    padding: const EdgeInsets.all(24),
    child: SelectableText(
      'No se pudo cargar la animación de Rive.\n$error',
      textAlign: TextAlign.center,
      style: theme.textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.error,
      ),
    ),
  );
}
