import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../utils/persian_utils.dart';

/// Shared responsive Figcraft AppBar featuring optional badge pill,
/// Search button -> GlobalSearchScreen, and Notification Bell -> NotificationsScreen.
class CampusTopBar extends StatelessWidget implements PreferredSizeWidget {
  const CampusTopBar({
    super.key,
    required this.title,
    this.subtitle,
    this.unreadCount = 0,
    this.onSearchTap,
    this.onBellTap,
    this.leading,
    this.extraActions = const [],
  });

  final String title;
  final String? subtitle;
  final int unreadCount;
  final VoidCallback? onSearchTap;
  final VoidCallback? onBellTap;
  final Widget? leading;
  final List<Widget> extraActions;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final isFa = Localizations.localeOf(context).languageCode == 'fa';

    return Material(
      color: cs.surface,
      child: SafeArea(
        bottom: false,
        child: Container(
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: cs.outlineVariant)),
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: AppSpacing.xs),
              ],
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.tt.titleLarge,
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.tt.bodySmall?.copyWith(
                          color: cs.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                  ],
                ),
              ),
              ...extraActions,
              if (onSearchTap != null)
                IconButton(
                  tooltip: isFa ? 'جستجو' : 'Search',
                  onPressed: onSearchTap,
                  icon: Icon(
                    Icons.search_rounded,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              if (onBellTap != null)
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    IconButton(
                      tooltip: isFa ? 'اعلان‌ها' : 'Notifications',
                      onPressed: onBellTap,
                      icon: Icon(
                        Icons.notifications_none_rounded,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    if (unreadCount > 0)
                      Positioned.directional(
                        textDirection: Directionality.of(context),
                        top: 6,
                        end: 6,
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 1.5,
                            ),
                            constraints: const BoxConstraints(minWidth: 16),
                            decoration: BoxDecoration(
                              color: cs.error,
                              borderRadius: BorderRadius.circular(AppRadius.full),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              PersianUtils.digits(
                                unreadCount > 9 ? '9+' : unreadCount,
                                isPersian: isFa,
                              ),
                              style: context.tt.labelSmall?.copyWith(
                                color: cs.onError,
                                fontWeight: FontWeight.w700,
                                fontSize: 9.5,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
