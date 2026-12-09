import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_board/core/debug/debug_providers.dart';
import 'package:notice_board/core/l10n/locale_keys.dart';
import 'package:notice_board/core/theme/app_spacing.dart';
import 'package:notice_board/features/notices/presentation/controllers/notices_controller.dart';

/// Debug-only bottom sheet for showing the error state, the empty state and
/// the save rollback on demand.
Future<void> showDebugSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const _DebugSheet(),
  );
}

class _DebugSheet extends ConsumerWidget {
  const _DebugSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final failures = ref.watch(debugFailureSwitchProvider);

    return SafeArea(
      child: ListenableBuilder(
        listenable: failures,
        builder: (context, _) => Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.l,
            0,
            AppSpacing.l,
            AppSpacing.l,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                LocaleKeys.debugTitle.tr(),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(LocaleKeys.debugFailNextLoad.tr()),
                value: failures.failNextLoad,
                onChanged: (value) => failures.failNextLoad = value,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(LocaleKeys.debugFailNextSave.tr()),
                value: failures.failNextSave,
                onChanged: (value) => failures.failNextSave = value,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(LocaleKeys.debugEmptyResponse.tr()),
                value: failures.emptyResponse,
                onChanged: (value) => failures.emptyResponse = value,
              ),
              const SizedBox(height: AppSpacing.s),
              FilledButton.tonal(
                onPressed: () {
                  Navigator.of(context).pop();
                  ref.read(noticesControllerProvider.notifier).retry();
                },
                child: Text(LocaleKeys.debugReload.tr()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
