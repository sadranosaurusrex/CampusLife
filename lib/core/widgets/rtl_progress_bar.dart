import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';

/// Direction-aware linear progress bar matching Figcraft RTL spec
/// (fills from the right in RTL, from the left in LTR).
class DirectionalProgressBar extends StatelessWidget {
  const DirectionalProgressBar({
    super.key,
    required this.value,
    this.color,
    this.backgroundColor,
    this.height = 7,
  });

  final double value;
  final Color? color;
  final Color? backgroundColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final clamped = value.clamp(0.0, 1.0);
    final fill = color ?? cs.primary;
    final track = backgroundColor ?? cs.surfaceContainerHigh;

    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        color: track,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      clipBehavior: Clip.antiAlias,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: clamped),
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          builder: (context, animatedValue, _) {
            return FractionallySizedBox(
              widthFactor: animatedValue,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(AppRadius.full),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
