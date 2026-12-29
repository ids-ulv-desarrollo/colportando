import 'dart:async';

import 'package:colportando/core/widgets/colportando_startup_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'waits for theme restoration and keeps app content mounted through fade',
    (tester) async {
      final launch = ColportandoLaunch();
      var childMounts = 0;
      var childDisposals = 0;
      var logoBuilds = 0;
      var readyCalls = 0;

      Widget buildApp({required bool themeReady, Key? overlayKey}) =>
          MaterialApp(
            home: ColportandoStartupOverlay(
              key: overlayKey,
              launch: launch,
              themeReady: themeReady,
              logoBuilder: (context, brightness, onReady, onFinished, onError) {
                logoBuilds++;
                return _FakeLogo(
                  onReady: () {
                    readyCalls++;
                    onReady();
                  },
                  onFinished: onFinished,
                );
              },
              child: _TrackedChild(
                onMount: () => childMounts++,
                onDispose: () => childDisposals++,
              ),
            ),
          );

      await tester.pumpWidget(buildApp(themeReady: false));
      expect(childMounts, 1);
      expect(logoBuilds, 0);

      await tester.pump(const Duration(seconds: 3));
      expect(logoBuilds, 0);
      expect(childDisposals, 0);

      await tester.pumpWidget(buildApp(themeReady: true));
      await tester.pump();
      expect(logoBuilds, greaterThan(0));

      await tester.pump(const Duration(milliseconds: 2800));
      expect(readyCalls, 1);
      expect(childDisposals, 0);
      expect(find.byType(_TrackedChild), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 180));
      final completedLogoBuilds = logoBuilds;
      expect(childDisposals, 0);
      expect(find.byType(_TrackedChild), findsOneWidget);

      await tester.pumpWidget(
        buildApp(
          themeReady: true,
          overlayKey: const ValueKey('second-overlay'),
        ),
      );
      await tester.pump();
      expect(childMounts, 2);
      expect(childDisposals, 1);
      expect(logoBuilds, completedLogoBuilds);
      expect(readyCalls, 1);
      expect(find.byType(_FakeLogo), findsNothing);
    },
  );
}

class _FakeLogo extends StatefulWidget {
  const _FakeLogo({required this.onReady, required this.onFinished});

  final VoidCallback onReady;
  final VoidCallback onFinished;

  @override
  State<_FakeLogo> createState() => _FakeLogoState();
}

class _FakeLogoState extends State<_FakeLogo> {
  Timer? _finishTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onReady();
      _finishTimer = Timer(
        const Duration(milliseconds: 2800),
        widget.onFinished,
      );
    });
  }

  @override
  void dispose() {
    _finishTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _TrackedChild extends StatefulWidget {
  const _TrackedChild({required this.onMount, required this.onDispose});

  final VoidCallback onMount;
  final VoidCallback onDispose;

  @override
  State<_TrackedChild> createState() => _TrackedChildState();
}

class _TrackedChildState extends State<_TrackedChild> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  void dispose() {
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}
