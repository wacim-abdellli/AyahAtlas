import 'package:flutter/material.dart';

/// Lightweight GPU-composited entrance animation (opacity + tiny vertical rise).
/// Respects system reduce-motion settings and allocates zero AnimationControllers.
class AtlasFadeSlideEntrance extends StatelessWidget {
  const AtlasFadeSlideEntrance({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 280),
    this.offsetY = 10.0,
    this.curve = Curves.easeOutCubic,
  });

  final Widget child;
  final Duration duration;
  final double offsetY;
  final Curve curve;

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduce) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: duration,
      curve: curve,
      child: child,
      builder: (_, value, built) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, (1.0 - value) * offsetY),
          child: built,
        ),
      ),
    );
  }
}
