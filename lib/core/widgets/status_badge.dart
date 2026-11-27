import 'package:flutter/material.dart';
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final AcademicTaskStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ext = context.appColors;
    final strings = AppStrings.of(context);
    final palette = switch (status) {
      AcademicTaskStatus.notStarted => ext.notStarted,
      AcademicTaskStatus.inProgress => ext.inProgress,
      AcademicTaskStatus.completed => ext.completed,
      AcademicTaskStatus.overdue => ext.overdue,
      AcademicTaskStatus.extended => ext.extended,
    };

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: AppRadius.chip,
        border: Border.all(color: palette.border, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: palette.foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              strings.statusLabel(status),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.tt.labelMedium?.copyWith(
                color: palette.foreground,
                fontSize: compact ? 10.5 : 11.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
