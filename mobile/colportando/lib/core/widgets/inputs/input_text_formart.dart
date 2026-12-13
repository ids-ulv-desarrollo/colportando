import 'package:colportando/core/extensions/theme_extensions.dart';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_icon.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/inputs/button_format.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  final bool isSuccess;

  const InputTextFormart({
    this.focusNode, super.key, this.labelText, required this.hintText, this.prefixIcon, this.suffixIcon,
    this.keyboardType, this.controller, this.validator, required this.maxLength, this.maxLines = 1,
    this.minLines, this.inputFormatters, this.onChanged, this.onPaste,
    this.textCapitalization = TextCapitalization.none, this.isSuccess = false,
  });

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

  @override
  Widget build(BuildContext context) {
    final isSingleChar = widget.maxLength == 1 && widget.maxLines == 1;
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
      // Centra el texto si no tiene ícono.
      textAlign: widget.maxLength == 1 ? .center : .start,

      validator: widget.validator,
      // AutovalidateMode para que valide mientras se escribe.
      autovalidateMode: AutovalidateMode.onUserInteraction,
      style: context.textTheme.bodyLarge,
      cursorColor: context.colorScheme.onSurface,
      controller: widget.controller,
      //Censura el texto cuando se tiene un ícono de contraseña.
      obscureText: widget.prefixIcon == AppIcon.password
          ? _obscureText ?? true
          : false,
      keyboardType: widget.keyboardType,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      decoration: InputDecoration(
        filled: widget.isSuccess ? true : null,
        fillColor: widget.isSuccess ? AppColor.primary.withValues(alpha: 0.16) : null,
        enabledBorder: widget.isSuccess ? OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColor.primary, width: 1.6)) : null,
        focusedBorder: widget.isSuccess ? OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: AppColor.primary, width: 1.8)) : null,
        prefixIcon: widget.prefixIcon != null
            ? Padding(
                padding: AppSpacing.paddingMedium,
                child: widget.prefixIcon,
              )
            : null,
        labelText: widget.labelText,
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
}
