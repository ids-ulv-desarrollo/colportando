import 'package:colportando/core/theme/app_color.dart';
import 'package:colportando/screens/rive_preview_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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

  test('decodes and advances both theme animations with Rive', () async {
    final initialization = await rive.RiveNative.init();
    final factory = switch (initialization) {
      rive.RiveNativeReady() => rive.Factory.rive,
      rive.RiveRendererUnavailable() => rive.Factory.flutter,
      rive.RiveNativeInitFailed(:final message) => fail(message),
    };

    for (final asset in [
      'assets/rive/colportando_light.riv',
      'assets/rive/colportando_dark.riv',
    ]) {
      rive.File? file;
      rive.Artboard? artboard;
      rive.StateMachine? stateMachine;
      try {
        file = await rive.File.asset(asset, riveFactory: factory);
        expect(file, isNotNull, reason: asset);

        artboard = file!.defaultArtboard();
        expect(artboard, isNotNull, reason: asset);

        stateMachine = artboard!.defaultStateMachine();
        expect(stateMachine, isNotNull, reason: asset);

        for (var frame = 0; frame < 168; frame++) {
          stateMachine!.advanceAndApply(1 / 60);
        }
      } finally {
        stateMachine?.dispose();
        artboard?.dispose();
        file?.dispose();
      }
    }
  });
}
