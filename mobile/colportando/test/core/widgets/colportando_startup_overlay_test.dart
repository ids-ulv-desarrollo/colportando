import 'package:colportando/core/widgets/colportando_startup_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'plays immediately, keeps app mounted through fade, and does not replay',
    (tester) async {
      final launch = ColportandoLaunch();
      var childMounts = 0;
      var childDisposals = 0;
      var logoBuilds = 0;

      Widget buildApp({Key? overlayKey}) => MaterialApp(
        home: ColportandoStartupOverlay(
          key: overlayKey,
          launch: launch,
          logoBuilder: (context, brightness, onReady, onError) {
            logoBuilds++;
            return _FakeLogo(onReady: onReady);
          },
          child: _TrackedChild(
            onMount: () => childMounts++,
            onDispose: () => childDisposals++,
          ),
        ),
      );

      await tester.pumpWidget(buildApp());
      expect(childMounts, 1);
      expect(logoBuilds, greaterThan(0));

      await tester.pump(kColportandoIntroDuration);
      expect(childDisposals, 0);
      expect(find.byType(_FakeLogo), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 180));
      expect(childDisposals, 0);
      expect(find.byType(_FakeLogo), findsNothing);
      expect(find.byType(_TrackedChild), findsOneWidget);

      final completedLogoBuilds = logoBuilds;
      await tester.pumpWidget(
        buildApp(overlayKey: const ValueKey('second-overlay')),
      );
      await tester.pump();
      expect(childMounts, 2);
      expect(childDisposals, 1);
      expect(logoBuilds, completedLogoBuilds);
      expect(find.byType(_FakeLogo), findsNothing);
    },
  );

  testWidgets('removes overlay on load timeout when onReady never fires', (tester) async {
    final launch = ColportandoLaunch();
    await tester.pumpWidget(
      MaterialApp(
        home: ColportandoStartupOverlay(
          launch: launch,
          logoBuilder: (context, brightness, onReady, onError) =>
              const SizedBox.expand(),
          child: const Text('App'),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 8));
    expect(find.text('App'), findsOneWidget);
  });

  testWidgets('removes overlay on error', (tester) async {
    final launch = ColportandoLaunch();
    await tester.pumpWidget(
      MaterialApp(
        home: ColportandoStartupOverlay(
          launch: launch,
          logoBuilder: (context, brightness, onReady, onError) {
            onError();
            return const SizedBox.expand();
          },
          child: const Text('App'),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('App'), findsOneWidget);
  });

  testWidgets('skips overlay when animations are disabled', (tester) async {
    final launch = ColportandoLaunch();
    var logoBuilds = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: ColportandoStartupOverlay(
            launch: launch,
            logoBuilder: (context, brightness, onReady, onError) {
              logoBuilds++;
              return const SizedBox.expand();
            },
            child: const Text('App'),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(logoBuilds, 0);
    expect(find.text('App'), findsOneWidget);
  });
}

class _FakeLogo extends StatefulWidget {
  const _FakeLogo({required this.onReady});

  final VoidCallback onReady;

  @override
  State<_FakeLogo> createState() => _FakeLogoState();
}

class _FakeLogoState extends State<_FakeLogo> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onReady();
    });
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
