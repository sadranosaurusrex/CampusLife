import 'package:flutter/material.dart';
import '../theme/app_radius.dart';

/// Official CampusLife visual logo widget sourced directly from CampusLife_Logo.png.
class CampusLogo extends StatelessWidget {
  const CampusLogo({
    super.key,
    this.size = 64,
    this.borderRadius,
    this.showShadow = false,
  });

  final double size;
  final double? borderRadius;
  final bool showShadow;

  @override
  Widget build(BuildContext context) {
    final radius = borderRadius ?? size * 0.24;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: showShadow
            ? [
                BoxShadow(
                  color: const Color(0xFF0EA5E9).withValues(alpha: 0.28),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.asset(
          'assets/images/campus_life_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
              ),
              borderRadius: BorderRadius.circular(radius),
            ),
            child: Icon(
              Icons.school_rounded,
              color: Colors.white,
              size: size * 0.52,
            ),
          ),
        ),
      ),
    );
  }
}

/// Small 36dp circular color swatch pill used across course cards & pickers.
class CourseColorDot extends StatelessWidget {
  const CourseColorDot({
    super.key,
    required this.color,
    this.size = 12,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
    );
  }
}
