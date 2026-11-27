import 'package:flutter/material.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_colors.dart';

String formatExamTypeLabel(AppStrings strings, String examType) {
  switch (examType) {
    case 'final':
      return strings.examTypeFinal;
    case 'quiz':
      return strings.examTypeQuiz;
    case 'midterm':
    default:
      return strings.examTypeMidterm;
  }
}

Color eventCategoryColor(BuildContext context, String category) {
  final cs = context.cs;
  final ext = context.appColors;
  switch (category) {
    case 'academic':
      return cs.primary;
    case 'workshop':
      return cs.secondary;
    case 'seminar':
      return cs.tertiary;
    case 'cultural':
      return ext.warning;
    case 'sports':
      return ext.success;
    case 'personal':
      return const Color(0xFFE11D48);
    default:
      return cs.onSurfaceVariant;
  }
}

IconData eventCategoryIcon(String category) {
  switch (category) {
    case 'academic':
      return Icons.school_outlined;
    case 'workshop':
      return Icons.build_circle_outlined;
    case 'seminar':
      return Icons.campaign_outlined;
    case 'cultural':
      return Icons.palette_outlined;
    case 'sports':
      return Icons.sports_soccer_outlined;
    case 'personal':
      return Icons.person_outline_rounded;
    default:
      return Icons.event_outlined;
  }
}
