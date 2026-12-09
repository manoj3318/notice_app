import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:notice_board/core/l10n/locale_keys.dart';
import 'package:notice_board/core/theme/app_spacing.dart';
import 'package:notice_board/features/notices/domain/notice.dart';
import 'package:notice_board/features/notices/presentation/utils/notice_ui.dart';

/// One notice. Unread cards are bold, tinted, bordered and carry a "New" label
/// with a dot, so they stand out without relying on colour alone. Read cards
/// use a lighter weight and muted text. Tapping opens the card in place.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.notice,
    required this.expanded,
    required this.serverTime,
    required this.onTap,
  });

  final Notice notice;
  final bool expanded;
  final DateTime serverTime;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final unread = !notice.isRead;
    final language = context.locale.languageCode;

    final title = notice.title(language);
    final body = notice.body(language);
    final time = formatNoticeTime(context, notice.publishedAt, serverTime);
    final category = notice.category.labelKey.tr();
    final status = (unread ? LocaleKeys.a11yUnread : LocaleKeys.a11yRead).tr();
    final spoken = [status, title, time, category, if (expanded) body]
        .join('. ');

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSpacing.radiusM),
      side: BorderSide(
        color: unread ? colors.primary : colors.outlineVariant,
        width: unread ? 1.5 : 1,
      ),
    );
    final animationTime = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);

    return Semantics(
      button: true,
      expanded: expanded,
      label: spoken,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: unread ? colors.primaryContainer : colors.surface,
        shape: shape,
        child: InkWell(
          onTap: onTap,
          customBorder: shape,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.m),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: AppSpacing.iconBox,
                  height: AppSpacing.iconBox,
                  decoration: BoxDecoration(
                    color: unread
                        ? colors.surface
                        : colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusM),
                  ),
                  child: Icon(
                    notice.category.icon,
                    color: unread ? colors.secondary : colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: AppSpacing.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight:
                              unread ? FontWeight.w700 : FontWeight.w500,
                          color: unread
                              ? colors.onSurface
                              : colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        '$time · $category',
                        style: theme.textTheme.bodySmall
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      AnimatedSize(
                        duration: animationTime,
                        curve: Curves.easeOut,
                        alignment: Alignment.topCenter,
                        child: expanded
                            ? Padding(
                                padding:
                                    const EdgeInsets.only(top: AppSpacing.s),
                                child: SizedBox(
                                  width: double.infinity,
                                  child: Text(
                                    body,
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(color: colors.onSurface),
                                  ),
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.s),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (unread) const NewBadge(),
                    Icon(
                      expanded ? Icons.expand_less : Icons.expand_more,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The "New" label: a dot plus text, so it is readable without colour.
class NewBadge extends StatelessWidget {
  const NewBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s,
        vertical: AppSpacing.xs / 2,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusL),
        border: Border.all(color: colors.secondary),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 8, color: colors.secondary),
          const SizedBox(width: AppSpacing.xs),
          Text(
            LocaleKeys.badgeNew.tr(),
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.secondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
