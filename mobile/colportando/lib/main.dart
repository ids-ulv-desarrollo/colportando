import 'package:colportando/app.dart';
import 'package:colportando/core/widgets/colportando_startup_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:rive/rive.dart' as rive;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final launch = ColportandoLaunch();
  final riveInitialization = Future.sync(rive.RiveNative.init);
  runApp(
    ProviderScope(
      child: MainApp(launch: launch, riveInitialization: riveInitialization),
    ),
  );
}
