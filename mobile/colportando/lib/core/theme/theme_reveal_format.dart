import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

// Envuelve la app para revelar el cambio de tema mediante un círculo expansivo desde el toque.
class ThemeRevealFormat extends StatefulWidget {
  final Widget child;
  const ThemeRevealFormat({super.key, required this.child});

  static Future<void> run(
    BuildContext context, {
    required Offset origin,
    required VoidCallback onSwitch,
  }) async {
    final state = context.findAncestorStateOfType<_ThemeRevealFormatState>();
    if (state == null) {
      onSwitch();
      return;
    }
    await state._trigger(origin, onSwitch);
  }

  @override
  State<ThemeRevealFormat> createState() => _ThemeRevealFormatState();
}

class _ThemeRevealFormatState extends State<ThemeRevealFormat>
    with SingleTickerProviderStateMixin {
  final _boundaryKey = GlobalKey();
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
  );
  ui.Image? _snapshot;
  Offset _origin = Offset.zero;

  @override
  void dispose() {
    _snapshot?.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _trigger(Offset origin, VoidCallback onSwitch) async {
    if (_controller.isAnimating) return;
    final boundary =
        _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) {
      onSwitch();
      return;
    }

    final dpr = MediaQuery.devicePixelRatioOf(context);
    final image = await boundary.toImage(pixelRatio: dpr);
    if (!mounted) {
      image.dispose();
      return;
    }

    setState(() {
      _snapshot?.dispose();
      _snapshot = image;
      _origin = origin;
    });
    onSwitch();
    await _controller.forward(from: 0);
    if (mounted) {
      setState(() {
        _snapshot?.dispose();
        _snapshot = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      textDirection: TextDirection.ltr,
      children: [
        RepaintBoundary(key: _boundaryKey, child: widget.child),
        if (_snapshot != null)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, _) {
                  final t = Curves.easeInOutCubic.transform(_controller.value);
                  return ClipPath(
                    clipper: _InvertedCircleClipper(_origin, t),
                    child: RawImage(image: _snapshot, fit: BoxFit.cover),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}

class _InvertedCircleClipper extends CustomClipper<Path> {
  final Offset origin;
  final double progress;
  const _InvertedCircleClipper(this.origin, this.progress);

  @override
  Path getClip(Size size) {
    final maxDx = math.max(origin.dx, size.width - origin.dx);
    final maxDy = math.max(origin.dy, size.height - origin.dy);
    final maxRadius = math.sqrt(maxDx * maxDx + maxDy * maxDy);
    final radius = maxRadius * progress;

    return Path()
      ..addRect(Offset.zero & size)
      ..addOval(Rect.fromCircle(center: origin, radius: radius))
      ..fillType = PathFillType.evenOdd;
  }

  @override
  bool shouldReclip(_InvertedCircleClipper old) =>
      old.progress != progress || old.origin != origin;
}
