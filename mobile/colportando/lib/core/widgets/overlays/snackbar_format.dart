import 'dart:async';
import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/theme/app_spacing.dart';
import 'package:colportando/core/widgets/display/text_format.dart';
import 'package:colportando/main.dart';
import 'package:flutter/material.dart';

// Toast superior en Overlay raíz para verse incluso sobre BottomSheetFormat y DialogFormat.
class SnackBarFormat {
  static OverlayEntry? _entry;
  static Timer? _timer;

  void show(
    final BuildContext context,
    final String message, {
    final bool? isError,
  }) {
    final overlay =
        rootNavigatorKey.currentState?.overlay ??
        Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _timer?.cancel();
    _entry?.remove();

    final error = isError == true;
    _entry = OverlayEntry(
      builder: (_) => Positioned(
        top: 10,
        left: 16,
        right: 16,
        child: SafeArea(
          bottom: false,
          child: IgnorePointer(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: error ? AppColor.error : AppColor.primary,
                  borderRadius: AppSpacing.borderMedium,
                ),
                child: Row(
                  children: [
                    Icon(
                      error
                          ? Icons.error_outline_rounded
                          : Icons.check_circle_outline_rounded,
                      color: AppColor.white,
                      size: 20,
                    ),
                    AppSpacing.widthSmall,
                    Expanded(child: TextFormat.bodyWhite(message)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_entry!);
    _timer = Timer(const Duration(milliseconds: 4000), () {
      _entry?.remove();
      _entry = null;
    });
  }
}
