import 'dart:math' as math;

import 'package:flutter/material.dart';

// Prueba independiente. Al importar el widget, este main no se ejecuta.
void main() {
  runApp(
    const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Row(
        children: [
          Expanded(
            child: ColportandoIntroBackground(
              brightness: Brightness.light,
              child: SizedBox.expand(),
            ),
          ),
          Expanded(
            child: ColportandoIntroBackground(
              brightness: Brightness.dark,
              child: SizedBox.expand(),
            ),
          ),
        ],
      ),
    ),
  );
}

class ColportandoIntroBackground extends StatefulWidget {
  const ColportandoIntroBackground({
    super.key,
    required this.child,
    this.brightness,
    this.loop = true,
    this.play = true,
  });

  final Widget child;
  final Brightness? brightness;

  /// true para ensayar. Usar false para una sola pasada en el arranque.
  final bool loop;
  final bool play;

  @override
  State<ColportandoIntroBackground> createState() => _BackgroundState();
}

class _BackgroundState extends State<ColportandoIntroBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this);
  bool? _reduced;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced != reduced) {
      _reduced = reduced;
      _start();
    }
  }

  @override
  void didUpdateWidget(ColportandoIntroBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.loop != widget.loop || oldWidget.play != widget.play) {
      _start();
    }
  }

  void _start() {
    _controller.stop();
    _controller.reset();
    if (!widget.play || _reduced == true) return;
    if (widget.loop) {
      _controller.repeat(period: const Duration(milliseconds: 4800));
    } else {
      _controller.duration = const Duration(milliseconds: 2800);
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.brightness ?? Theme.of(context).brightness;
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(
            painter: _DiagonalBackgroundPainter(
              mode == Brightness.dark,
              _controller,
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _DiagonalBackgroundPainter extends CustomPainter {
  _DiagonalBackgroundPainter(this.dark, this.animation)
    : super(repaint: animation);

  final Animation<double> animation;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final progress = animation.value;
    if (size.isEmpty) return;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(
      dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      BlendMode.srcOver,
    );
    // Coordenadas de la composición aprobada de 450 × 800.
    // Solo el fondo se adapta a la pantalla. Rive conserva su propio ajuste.
    canvas.scale(size.width / 450, size.height / 800);

    final wave = math.sin(math.pi * progress);
    final motion = wave * wave;
    final drift = math.sin(2 * math.pi * progress) * motion;
    const dx = [-55.0, -104.0, -150.0, 90.0];
    const dy = [66.0, 102.0, 95.0, -85.0];
    int layer = 0;

    void glow(int rgb, double x, double y, double rx, double ry, double alpha) {
      x += dx[layer] * motion;
      y += dy[layer] * motion + 24 * drift;
      rx *= 1 + 0.08 * motion;
      ry *= 1 + 0.12 * motion;
      alpha *= 0.30 * (1 + 0.14 * motion);
      layer++;
      Color stop(double factor) =>
          Color(rgb).withAlpha((255 * alpha * factor).round());
      final gradient = RadialGradient(
        radius: 0.5,
        colors: [stop(1), stop(0.64), stop(0.13), stop(0)],
        stops: const [0, 0.4, 0.77, 1],
      );
      const bounds = Rect.fromLTRB(-1, -1, 1, 1);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(-34 * math.pi / 180);
      canvas.scale(rx, ry);
      canvas.drawRect(bounds, Paint()..shader = gradient.createShader(bounds));
      canvas.restore();
    }

    if (dark) {
      glow(0xFF64748B, 245, 210, 680, 223, 0.67);
      glow(0xFF94A3B8, 253, 196, 624, 77, 0.38);
      glow(0xFFE5A823, 474, 47, 270, 99, 0.62);
      glow(0xFF64748B, 145, 787, 452, 146, 0.27);
    } else {
      glow(0xFF0071BC, 245, 210, 680, 223, 0.42);
      glow(0xFFFFFFFF, 253, 196, 624, 77, 0.67);
      glow(0xFF249E6D, 474, 47, 270, 99, 0.72);
      glow(0xFF0071BC, 145, 787, 452, 146, 0.31);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiagonalBackgroundPainter oldDelegate) =>
      dark != oldDelegate.dark || animation != oldDelegate.animation;
}
