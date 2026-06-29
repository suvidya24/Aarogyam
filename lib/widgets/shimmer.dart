import 'dart:math' as math;

import 'package:flutter/material.dart';

class Shimmer extends StatefulWidget {
  const Shimmer({
    super.key,
    required this.child,
    this.baseColor,
    this.highlightColor,
  });

  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = widget.baseColor ?? Theme.of(context).colorScheme.surfaceContainerHighest;
    final highlight = widget.highlightColor ?? Theme.of(context).colorScheme.surface;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final dx = (t * 2) - 1;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (rect) {
            final gradient = LinearGradient(
              begin: Alignment(-1 + dx, -0.3),
              end: Alignment(1 + dx, 0.3),
              colors: [
                base.withValues(alpha: 0.55),
                highlight.withValues(alpha: 0.85),
                base.withValues(alpha: 0.55),
              ],
              stops: const [0.35, 0.5, 0.65],
              transform: GradientRotation(math.pi / 10),
            );
            return gradient.createShader(rect);
          },
          child: widget.child,
        );
      },
    );
  }
}

