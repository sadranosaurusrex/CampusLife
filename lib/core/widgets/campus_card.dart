import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

/// Base CampusLife card with optional start-edge color accent matching Figcraft.
class CampusCard extends StatelessWidget {
  const CampusCard({
    super.key,
    required this.child,
    this.onTap,
    this.accentColor,
    this.padding,
    this.backgroundColor,
    this.borderColor,
  });

  final Widget child;
  final VoidCallback? onTap;
  final Color? accentColor;
  final EdgeInsetsGeometry? padding;
  final Color? backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final bg = backgroundColor ?? cs.surfaceContainer;
    final border = borderColor ?? cs.outlineVariant;

    return Material(
      color: bg,
      borderRadius: AppRadius.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.card,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: AppRadius.card,
            border: Border.all(color: border, width: 1),
          ),
          child: Stack(
            children: [
              if (accentColor != null)
                Positioned.directional(
                  textDirection: Directionality.of(context),
                  start: 0,
                  top: 0,
                  bottom: 0,
                  width: 4.5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(color: accentColor),
                  ),
                ),
              Padding(
                padding: padding ?? AppSpacing.cardPadding,
                child: accentColor != null
                    ? Padding(
                        padding: const EdgeInsetsDirectional.only(start: 6),
                        child: child,
                      )
                    : child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
