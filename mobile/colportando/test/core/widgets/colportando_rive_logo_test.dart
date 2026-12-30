import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/core/widgets/colportando_rive_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('selects the Rive asset that matches the effective brightness', () {
    expect(
      riveAssetForBrightness(Brightness.light),
      'assets/rive/colportando_light.riv',
    );
    expect(
      riveAssetForBrightness(Brightness.dark),
      'assets/rive/colportando_dark.riv',
    );
  });

  test('uses the configured Colportando background color tokens', () {
    expect(AppColor.background, const Color(0xFFF8FAFC));
    expect(AppColor.backgroundDark, const Color(0xFF0F172A));
  });
}
