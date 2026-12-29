import 'dart:async';

import 'package:colportando/app.dart';
import 'package:colportando/core/widgets/colportando_startup_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rive/rive.dart' as rive;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final launch = ColportandoLaunch();
  debugPrint(
    '[ColportandoStartup] rive-init-start '
    'at=${DateTime.now().toIso8601String()}',
  );
  final riveInitialization = Future.sync(rive.RiveNative.init);
  unawaited(
    riveInitialization.then(
      (initialization) {
        final result = switch (initialization) {
          rive.RiveNativeReady() => 'ready; renderer=rive',
          rive.RiveRendererUnavailable(:final reason) =>
            'renderer-unavailable; fallback=flutter; reason=$reason',
          rive.RiveNativeInitFailed(:final message) =>
            'failed; message=$message',
        };
        debugPrint(
          '[ColportandoStartup] rive-init-result '
          'at=${DateTime.now().toIso8601String()} result=$result',
        );
      },
      onError: (Object error, StackTrace stackTrace) {
        debugPrint(
          '[ColportandoStartup] rive-init-error '
          'at=${DateTime.now().toIso8601String()} error=$error',
        );
        debugPrintStack(stackTrace: stackTrace);
      },
    ),
  );
  runApp(
    ProviderScope(
      child: MainApp(launch: launch, riveInitialization: riveInitialization),
    ),
  );
}
