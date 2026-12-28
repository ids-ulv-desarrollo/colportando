import 'dart:math' as math;
import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_breakpoint.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Añade indicador obligatorio u opcional a la etiqueta cuando aún no lo incluye.
String? resolveInputLabel(String? labelText, bool isRequired) {
  if (labelText == null) return null;
  final trimmed = labelText.trim();
  if (trimmed.isEmpty) return labelText;
  if (trimmed.endsWith('*') || trimmed.toLowerCase().endsWith('(opcional)')) {
    return labelText;
  }
  return isRequired ? '$trimmed *' : '$trimmed (opcional)';
}

class InputTextFormart extends StatefulWidget {
  final String? labelText;
  final String hintText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final FocusNode? focusNode;
  final int maxLength;
  final int? maxLines;
  final int? minLines;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onPaste;
  final TextCapitalization textCapitalization;
  final bool? isRequired;
  final bool isSuccess;
  final bool isError;
  final Duration waveDelay;

  const InputTextFormart({
    this.focusNode, super.key, this.labelText, required this.hintText, this.prefixIcon, this.suffixIcon,
    this.keyboardType, this.controller, this.validator, required this.maxLength, this.maxLines = 1,
    this.minLines, this.inputFormatters, this.onChanged, this.onPaste,
    this.textCapitalization = TextCapitalization.none, this.isRequired,
    this.isSuccess = false, this.isError = false, this.waveDelay = Duration.zero,
  });

  // Cuadrícula de celdas de un carácter con pegado inteligente, validación y ola de estado.
  static Widget code({
    required int length,
    bool alphanumeric = false,
    bool isSuccess = false,
    bool isError = false,
    required ValueChanged<String> onChanged,
    String? Function(String?)? validator,
  }) => _CodeFieldGroup(
    length: length,
    alphanumeric: alphanumeric,
    isSuccess: isSuccess,
    isError: isError,
    onChanged: onChanged,
    validator: validator,
  );

  @override
  State<InputTextFormart> createState() => _InputTextFormartState();
}

class _InputTextFormartState extends State<InputTextFormart> {
  bool? _obscureText;
  FocusNode? _internalFocusNode;

  FocusNode get _focusNode =>
      widget.focusNode ?? (_internalFocusNode ??= FocusNode());

  @override
  void dispose() {
    _internalFocusNode?.dispose();
    super.dispose();
  }

  Widget _buildField(BuildContext context, bool isSingleChar, bool active) {
    if (isSingleChar) {
      _focusNode.onKeyEvent = (_, event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            (widget.controller?.text.isEmpty ?? true)) {
          FocusScope.of(context).previousFocus();
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      };
    }

    final waveColor = widget.isError ? AppColor.error : AppColor.primary;
    OutlineInputBorder? waveBorder(double width) => active
        ? OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: waveColor, width: width),
          )
        : null;
    final requiredField = widget.isRequired ?? (widget.validator != null);

    return TextFormField(
      focusNode: _focusNode,
      // Salta al siguiente campo cuando se presiona Enter.
      textInputAction: widget.maxLines == 1
          ? TextInputAction.next
          : TextInputAction.newline,
      textCapitalization: widget.textCapitalization,
      onChanged: (value) {
        // Si se pega texto largo en una celda única, delega la distribución.
        if (isSingleChar && widget.onPaste != null && value.length > 1) {
          widget.onPaste!(value);
          return;
        }
        // Avanza al escribir o retrocede al borrar cuando es campo de 1 carácter.
        if (isSingleChar) {
          if (value.isNotEmpty) {
            FocusScope.of(context).nextFocus();
          } else {
            FocusScope.of(context).previousFocus();
          }
        }
        widget.onChanged?.call(value);
      },
      // Omite el límite de 1 carácter si hay soporte de pegado para no truncar antes de distribuir.
      inputFormatters: [
        if (!(isSingleChar && widget.onPaste != null)) LengthLimitingTextInputFormatter(widget.maxLength),
        ...?widget.inputFormatters,
      ],
      textAlign: isSingleChar ? TextAlign.center : TextAlign.start,
      validator: widget.validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      style: context.textTheme.bodyLarge,
      cursorColor: context.colorScheme.onSurface,
      controller: widget.controller,
      obscureText: widget.prefixIcon == AppIcon.password
          ? _obscureText ?? true
          : false,
      keyboardType: widget.keyboardType,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      decoration: InputDecoration(
        filled: active ? true : null,
        fillColor: active ? waveColor.withValues(alpha: 0.16) : null,
        errorStyle: isSingleChar ? const TextStyle(height: 0, fontSize: 0) : null,
        enabledBorder: waveBorder(1.6),
        focusedBorder: waveBorder(1.8),
        prefixIcon: widget.prefixIcon != null
            ? Padding(padding: AppSpacing.paddingMedium, child: widget.prefixIcon)
            : null,
        labelText: resolveInputLabel(widget.labelText, requiredField),
        hintText: widget.hintText,
        suffixIcon: widget.prefixIcon == AppIcon.password
            ? ButtonFormat.icon(
                onPressed: () => setState(() {
                  _obscureText = !(_obscureText ?? true);
                }),
                icon: (_obscureText ?? true)
                    ? AppIcon.visibility
                    : AppIcon.visibilityOff,
              )
            : widget.suffixIcon,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSingleChar = widget.maxLength == 1 && widget.maxLines == 1;
    // La ola de estado solo aplica a celdas individuales con éxito o error activo.
    if (!isSingleChar || (!widget.isSuccess && !widget.isError)) {
      return _buildField(context, isSingleChar, false);
    }

    final totalMs = widget.waveDelay.inMilliseconds + 280;
    final delayRatio = widget.waveDelay.inMilliseconds / totalMs;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: totalMs),
      builder: (context, v, _) {
        final t = ((v - delayRatio) / (1 - delayRatio)).clamp(0.0, 1.0);
        // Al pasar la ola de error por la celda, limpia su contenido sin mover el foco.
        if (widget.isError && v >= delayRatio && (widget.controller?.text.isNotEmpty ?? false)) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted || !widget.isError) return;
            widget.controller?.clear();
            widget.onChanged?.call('');
          });
        }
        return Transform.translate(
          offset: Offset(0, math.sin(t * math.pi) * -9),
          child: _buildField(context, true, v >= delayRatio),
        );
      },
    );
  }
}

class _CodeFieldGroup extends StatefulWidget {
  final int length;
  final bool alphanumeric;
  final bool isSuccess;
  final bool isError;
  final ValueChanged<String> onChanged;
  final String? Function(String?)? validator;

  const _CodeFieldGroup({
    required this.length,
    this.alphanumeric = false,
    this.isSuccess = false,
    this.isError = false,
    required this.onChanged,
    this.validator,
  });

  @override
  State<_CodeFieldGroup> createState() => _CodeFieldGroupState();
}

class _CodeFieldGroupState extends State<_CodeFieldGroup> {
  late final _controllers = List.generate(widget.length, (_) => TextEditingController());
  late final _focusNodes = List.generate(widget.length, (_) => FocusNode());
  late final _prev = List.filled(widget.length, '');

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  String _clean(String raw) {
    final cleaned = raw.replaceAll(RegExp(widget.alphanumeric ? r'[^A-Za-z0-9]' : r'[^0-9]'), '');
    final text = widget.alphanumeric ? cleaned.toUpperCase() : cleaned;
    return text.length > widget.length ? text.substring(0, widget.length) : text;
  }

  void _emit() {
    final raw = _clean(_controllers.map((c) => c.text.trim()).join());
    if (!widget.alphanumeric) {
      widget.onChanged(raw);
      return;
    }
    final chunks = [
      for (var i = 0; i < raw.length; i += 4)
        raw.substring(i, math.min(i + 4, raw.length)),
    ];
    widget.onChanged(chunks.join('-'));
  }

  void _setCell(int idx, String ch) {
    _controllers[idx].value = TextEditingValue(
      text: ch,
      selection: TextSelection.collapsed(offset: ch.length),
    );
    _prev[idx] = ch;
  }

  void _handlePaste(int startIdx, String raw) {
    final clean = _clean(raw);
    if (clean.isEmpty) {
      _setCell(startIdx, '');
      _emit();
      return;
    }
    // Reemplaza la celda si ya tenía 1 carácter y se escribió otro encima.
    if (_prev[startIdx].length == 1 && clean.length == 2) {
      _setCell(startIdx, clean.startsWith(_prev[startIdx]) ? clean[1] : clean[0]);
      if (startIdx + 1 < widget.length) {
        _focusNodes[startIdx + 1].requestFocus();
      } else {
        _focusNodes[startIdx].unfocus();
      }
      _emit();
      return;
    }
    final origin = (clean.length >= widget.length || startIdx + clean.length > widget.length) ? 0 : startIdx;
    for (var i = 0; i < clean.length && origin + i < widget.length; i++) {
      _setCell(origin + i, clean[i]);
    }
    final nextIdx = origin + clean.length;
    if (nextIdx < widget.length) {
      _focusNodes[nextIdx].requestFocus();
    } else {
      FocusScope.of(context).unfocus();
    }
    _emit();
  }

  @override
  Widget build(BuildContext context) {
    final gap = AppBreakpoint.isSmallMobile(context) ? 6.0 : 8.0;
    final rows = (widget.length / 4).ceil();
    final formatter = FilteringTextInputFormatter.allow(
      RegExp(widget.alphanumeric ? r'[A-Za-z0-9]' : r'[0-9]'),
    );

    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Column(
        children: [
          for (var r = 0; r < rows; r++) ...[
            if (r > 0) AppSpacing.heightSmall,
            Row(
              children: [
                for (var c = 0; c < 4; c++) ...[
                  if (c > 0) SizedBox(width: gap),
                  _cell(r * 4 + c, formatter),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _cell(int idx, TextInputFormatter formatter) {
    if (idx >= widget.length) return const Expanded(child: SizedBox.shrink());
    return Expanded(
      child: InputTextFormart(
        controller: _controllers[idx],
        focusNode: _focusNodes[idx],
        hintText: '*',
        maxLength: 1,
        keyboardType: widget.alphanumeric ? TextInputType.text : TextInputType.number,
        textCapitalization: widget.alphanumeric ? TextCapitalization.characters : TextCapitalization.none,
        isSuccess: widget.isSuccess,
        isError: widget.isError,
        waveDelay: Duration(milliseconds: idx * 55),
        validator: widget.validator ?? (val) => (val == null || val.trim().isEmpty) ? '' : null,
        inputFormatters: [formatter],
        onChanged: (val) {
          _setCell(idx, widget.alphanumeric ? val.toUpperCase() : val);
          _emit();
        },
        onPaste: (raw) => _handlePaste(idx, raw),
      ),
    );
  }
}
