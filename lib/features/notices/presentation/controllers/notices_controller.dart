import 'package:notice_board/features/notices/domain/notice.dart';
import 'package:notice_board/features/notices/domain/notice_failure.dart';
import 'package:notice_board/features/notices/domain/notice_repository.dart';
import 'package:notice_board/features/notices/presentation/controllers/notices_state.dart';
import 'package:notice_board/features/notices/presentation/controllers/save_failure_events.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notices_controller.g.dart';

@riverpod
class NoticesController extends _$NoticesController {
  @override
  Future<NoticesData> build() => _load();

  Future<NoticesData> _load() async {
    final feed = await ref.read(noticeRepositoryProvider).fetchNotices();
    return NoticesData(notices: feed.notices, serverTime: feed.serverTime);
  }

  /// Retry after a failed load, or a debug reload. Shows the skeletons again.
  Future<void> retry() async {
    state = const AsyncLoading<NoticesData>();
    state = await AsyncValue.guard(_load);
  }

  /// Pull to refresh. Keeps the current list on screen if it fails.
  /// Returns false when the refresh failed.
  Future<bool> refresh() async {
    try {
      final fresh = await _load();
      state = AsyncData(fresh.copyWith(expandedId: state.value?.expandedId));
      return true;
    } on NoticeFailure {
      return false;
    }
  }

  /// Called when the filter chip changes.
  void clearPinned() {
    _update((d) => d.copyWith(pinnedIds: const <String>{}));
  }

  /// Tap on a card: open it in place and mark it read, or close it.
  Future<void> toggle(String id) async {
    final data = state.value;
    if (data == null) return;
    if (data.expandedId == id) {
      _update((d) => d.copyWith(expandedId: null));
      return;
    }
    _update((d) => d.copyWith(expandedId: id));
    await markRead(id);
  }

  /// Optimistic: the item turns read and the badge drops at once. If the save
  /// fails the item goes back to unread and a snackbar offers Retry.
  Future<void> markRead(String id) async {
    final data = state.value;
    if (data == null || data.markingAll || data.savingIds.contains(id)) return;
    final notice = data.notices.where((n) => n.id == id).firstOrNull;
    if (notice == null || notice.isRead) return;

    _update(
      (d) => d.copyWith(
        notices: _setRead(d.notices, {id}, read: true),
        savingIds: {...d.savingIds, id},
        pinnedIds: {...d.pinnedIds, id},
      ),
    );

    try {
      await ref.read(noticeRepositoryProvider).markRead(id);
      _update((d) => d.copyWith(savingIds: _without(d.savingIds, id)));
    } on NoticeFailure {
      _update(
        (d) => d.copyWith(
          notices: _setRead(d.notices, {id}, read: false),
          savingIds: _without(d.savingIds, id),
          pinnedIds: _without(d.pinnedIds, id),
          expandedId: d.expandedId == id ? null : d.expandedId,
        ),
      );
      ref
          .read(saveFailureEventsProvider.notifier)
          .emit(SaveFailureEvent(noticeId: id));
    }
  }

  /// Optimistic Mark all read, with the same rollback as [markRead].
  Future<void> markAllRead() async {
    final data = state.value;
    if (data == null || data.markingAll) return;
    final ids = {
      for (final notice in data.notices)
        if (!notice.isRead) notice.id,
    };
    if (ids.isEmpty) return;

    _update(
      (d) => d.copyWith(
        notices: _setRead(d.notices, ids, read: true),
        pinnedIds: const <String>{},
        markingAll: true,
      ),
    );

    try {
      await ref.read(noticeRepositoryProvider).markAllRead(ids.toList());
      _update((d) => d.copyWith(markingAll: false));
    } on NoticeFailure {
      _update(
        (d) => d.copyWith(
          notices: _setRead(d.notices, ids, read: false),
          markingAll: false,
        ),
      );
      ref.read(saveFailureEventsProvider.notifier).emit(
            const SaveFailureEvent(),
          );
    }
  }

  void _update(NoticesData Function(NoticesData current) change) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData(change(current));
  }

  List<Notice> _setRead(
    List<Notice> notices,
    Set<String> ids, {
    required bool read,
  }) =>
      [
        for (final notice in notices)
          if (ids.contains(notice.id)) notice.copyWith(isRead: read) else notice,
      ];

  Set<String> _without(Set<String> ids, String id) => {...ids}..remove(id);
}
