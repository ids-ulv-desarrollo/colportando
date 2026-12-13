import 'dart:math' as math;
import 'package:colportando/core/theme/app_breakpoint.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/inputs/input_text_formart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// Cuadrícula responsiva de celdas OTP/invitación con pegado inteligente y ola verde de éxito.
class CodeCellsFormat extends StatefulWidget {
  final int length;
  final bool alphanumeric;
  final bool isSuccess;
  final ValueChanged<String> onChanged;

  const CodeCellsFormat({
    super.key,
    required this.length,
    this.alphanumeric = false,
    this.isSuccess = false,
    required this.onChanged,
  });

  @override
  State<CodeCellsFormat> createState() => _CodeCellsFormatState();
}

class _CodeCellsFormatState extends State<CodeCellsFormat>
    with SingleTickerProviderStateMixin {
  late final _controllers = List.generate(
    widget.length,
    (_) => TextEditingController(),
  );
  late final _focusNodes = List.generate(widget.length, (_) => FocusNode());
  late final _prev = List.filled(widget.length, '');
  late final _wave = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 420 + widget.length * 45),
  );

  @override
  void didUpdateWidget(covariant CodeCellsFormat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSuccess && !oldWidget.isSuccess) _wave.forward(from: 0);
    if (!widget.isSuccess && oldWidget.isSuccess) _wave.reset();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    for (final f in _focusNodes) {
      f.dispose();
    }
    _wave.dispose();
    super.dispose();
  }

  String _clean(String raw) {
    final cleaned = raw.replaceAll(
      RegExp(widget.alphanumeric ? r'[^A-Za-z0-9]' : r'[^0-9]'),
      '',
    );
    final text = widget.alphanumeric ? cleaned.toUpperCase() : cleaned;
    return text.length > widget.length
        ? text.substring(0, widget.length)
        : text;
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
    // Reemplaza la celda si ya tenía 1 carácter y el usuario escribió otro encima.
    if (_prev[startIdx].length == 1 && clean.length == 2) {
      _setCell(
        startIdx,
        clean.startsWith(_prev[startIdx]) ? clean[1] : clean[0],
      );
      if (startIdx + 1 < widget.length) {
        _focusNodes[startIdx + 1].requestFocus();
      } else {
        _focusNodes[startIdx].unfocus();
      }
      _emit();
      setState(() {});
      return;
    }
    final origin =
        (clean.length >= widget.length ||
            startIdx + clean.length > widget.length)
        ? 0
        : startIdx;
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
    setState(() {});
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
      child: AnimatedBuilder(
        animation: _wave,
        builder: (context, _) => Column(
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
      ),
    );
  }

  Widget _cell(int idx, TextInputFormatter formatter) {
    if (idx >= widget.length) return const Expanded(child: SizedBox.shrink());
    final start = (idx * 0.55) / widget.length;
    final t = widget.isSuccess
        ? Curves.easeOutCubic.transform(
            ((_wave.value - start) / 0.45).clamp(0.0, 1.0),
          )
        : 0.0;

    return Expanded(
      child: Transform.translate(
        offset: Offset(
          0,
          widget.isSuccess ? math.sin(t * math.pi) * -9.0 : 0.0,
        ),
        child: AnimatedScale(
          scale: _controllers[idx].text.isNotEmpty ? 1.03 : 1.0,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOutBack,
          child: InputTextFormart(
            controller: _controllers[idx],
            focusNode: _focusNodes[idx],
            hintText: "•",
            maxLength: 1,
            keyboardType: widget.alphanumeric
                ? TextInputType.text
                : TextInputType.number,
            textCapitalization: widget.alphanumeric
                ? TextCapitalization.characters
                : TextCapitalization.none,
            isSuccess: widget.isSuccess && t > 0.12,
            inputFormatters: [formatter],
            onChanged: (val) {
              _setCell(idx, widget.alphanumeric ? val.toUpperCase() : val);
              _emit();
              setState(() {});
            },
            onPaste: (raw) => _handlePaste(idx, raw),
          ),
        ),
      ),
    );
  }
}
