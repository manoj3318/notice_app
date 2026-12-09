import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:notice_board/core/l10n/locale_keys.dart';
import 'package:notice_board/core/theme/app_spacing.dart';
import 'package:notice_board/features/notices/presentation/controllers/notice_filter_controller.dart';
import 'package:notice_board/features/notices/presentation/controllers/notices_controller.dart';
import 'package:notice_board/features/notices/presentation/controllers/notices_state.dart';
import 'package:notice_board/features/notices/presentation/controllers/save_failure_events.dart';
import 'package:notice_board/features/notices/presentation/utils/notice_ui.dart';
import 'package:notice_board/features/notices/presentation/widgets/debug_sheet.dart';
import 'package:notice_board/features/notices/presentation/widgets/notice_card.dart';
import 'package:notice_board/features/notices/presentation/widgets/notice_list_skeleton.dart';
import 'package:notice_board/features/notices/presentation/widgets/state_message.dart';

enum _MenuAction { language, debug }

/// The only screen. Notices expand in place; there is no detail screen.
class NoticesScreen extends ConsumerWidget {
  const NoticesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<SaveFailureEvent?>(saveFailureEventsProvider, (previous, next) {
      if (next != null) _showSaveFailure(context, ref, next);
    });

    final async = ref.watch(noticesControllerProvider);
    final controller = ref.read(noticesControllerProvider.notifier);
    final data = async.value;
    final hasNotices = data != null && data.notices.isNotEmpty;
    final unreadCount = data?.unreadCount ?? 0;
    final canMarkAll = data != null && unreadCount > 0 && !data.markingAll;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              LocaleKeys.appTitle.tr(),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            if (unreadCount > 0) ...[
              const SizedBox(width: AppSpacing.s),
              _UnreadCount(count: unreadCount),
            ],
          ],
        ),
        actions: [
          if (hasNotices)
            TextButton(
              onPressed: canMarkAll ? controller.markAllRead : null,
              child: Text(LocaleKeys.actionsMarkAllRead.tr()),
            ),
          PopupMenuButton<_MenuAction>(
            onSelected: (action) => _onMenu(context, action),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: _MenuAction.language,
                child: Text(LocaleKeys.appLanguage.tr()),
              ),
              if (kDebugMode)
                PopupMenuItem(
                  value: _MenuAction.debug,
                  child: Text(LocaleKeys.debugMenu.tr()),
                ),
            ],
          ),
        ],
      ),
      body: async.when(
        loading: () => const NoticeListSkeleton(),
        error: (_, _) => _ErrorView(onRetry: controller.retry),
        data: (data) => _Content(data: data),
      ),
    );
  }

  void _onMenu(BuildContext context, _MenuAction action) {
    switch (action) {
      case _MenuAction.language:
        final next = context.locale.languageCode == 'bn'
            ? const Locale('en')
            : const Locale('bn');
        context.setLocale(next);
      case _MenuAction.debug:
        showDebugSheet(context);
    }
  }

  void _showSaveFailure(
    BuildContext context,
    WidgetRef ref,
    SaveFailureEvent event,
  ) {
    final controller = ref.read(noticesControllerProvider.notifier);
    final message =
        event.isBulk ? LocaleKeys.snackSaveAllFailed : LocaleKeys.snackSaveFailed;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message.tr()),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: LocaleKeys.actionsRetry.tr(),
            onPressed: () {
              if (event.isBulk) {
                controller.markAllRead();
              } else {
                controller.markRead(event.noticeId!);
              }
            },
          ),
        ),
      );
  }
}

class _Content extends ConsumerWidget {
  const _Content({required this.data});

  final NoticesData data;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final filter = ref.watch(noticeFilterControllerProvider);
    final controller = ref.read(noticesControllerProvider.notifier);

    Future<void> refresh() async {
      final ok = await controller.refresh();
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(LocaleKeys.snackRefreshFailed.tr())),
        );
      }
    }

    if (data.notices.isEmpty) {
      return RefreshIndicator(
        onRefresh: refresh,
        child: ScrollableCenter(
          child: StateMessage(
            icon: Icons.campaign_outlined,
            iconColor: colors.secondary,
            circleColor: colors.primaryContainer,
            title: LocaleKeys.statesEmptyTitle.tr(),
            body: LocaleKeys.statesEmptyBody.tr(),
          ),
        ),
      );
    }

    final visible = data.visible(filter);

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.l,
            AppSpacing.s,
            AppSpacing.l,
            0,
          ),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Wrap(
              spacing: AppSpacing.s,
              runSpacing: AppSpacing.xs,
              children: [
                for (final option in NoticeFilter.values)
                  ChoiceChip(
                    label: Text(option.labelKey.tr()),
                    selected: option == filter,
                    onSelected: (_) => ref
                        .read(noticeFilterControllerProvider.notifier)
                        .select(option),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: refresh,
            child: visible.isEmpty
                ? ScrollableCenter(child: _emptyFilterView(context, filter))
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.l,
                      AppSpacing.m,
                      AppSpacing.l,
                      AppSpacing.xxl,
                    ),
                    itemCount: visible.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.s),
                    itemBuilder: (context, index) {
                      final notice = visible[index];
                      return NoticeCard(
                        key: ValueKey(notice.id),
                        notice: notice,
                        expanded: data.expandedId == notice.id,
                        serverTime: data.serverTime,
                        onTap: () => controller.toggle(notice.id),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }

  Widget _emptyFilterView(BuildContext context, NoticeFilter filter) {
    final colors = Theme.of(context).colorScheme;

    if (filter == NoticeFilter.unread) {
      return StateMessage(
        icon: Icons.check_circle_outline,
        iconColor: colors.secondary,
        circleColor: colors.primaryContainer,
        title: LocaleKeys.statesCaughtUpTitle.tr(),
        body: LocaleKeys.statesCaughtUpBody.tr(),
      );
    }
    return StateMessage(
      icon: filter.category?.icon ?? Icons.inbox_outlined,
      iconColor: colors.secondary,
      circleColor: colors.primaryContainer,
      title: LocaleKeys.statesCategoryEmptyTitle.tr(),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: StateMessage(
        icon: Icons.warning_amber_rounded,
        iconColor: colors.error,
        circleColor: colors.error.withValues(alpha: 0.12),
        title: LocaleKeys.statesErrorTitle.tr(),
        body: LocaleKeys.statesErrorBody.tr(),
        actionLabel: LocaleKeys.actionsRetry.tr(),
        onAction: onRetry,
      ),
    );
  }
}

/// Unread count next to the title. It drops the moment a notice is opened.
class _UnreadCount extends StatelessWidget {
  const _UnreadCount({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final digits = NumberFormat.decimalPattern(context.locale.toString())
        .format(count);

    return Semantics(
      label: LocaleKeys.badgeUnreadCount.tr(args: [digits]),
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minWidth: AppSpacing.xl),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s,
            vertical: AppSpacing.xs / 2,
          ),
          decoration: BoxDecoration(
            color: colors.secondary,
            borderRadius: BorderRadius.circular(AppSpacing.radiusL),
          ),
          child: Text(
            digits,
            textAlign: TextAlign.center,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
