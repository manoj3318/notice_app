import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:notice_board/features/notices/domain/notice.dart';

part 'notices_state.freezed.dart';

/// The filter chips. One can be selected at a time, as in the wireframe.
enum NoticeFilter {
  all,
  unread,
  exams,
  classes,
  general;

  NoticeCategory? get category => switch (this) {
        NoticeFilter.exams => NoticeCategory.exams,
        NoticeFilter.classes => NoticeCategory.classes,
        NoticeFilter.general => NoticeCategory.general,
        _ => null,
      };
}

@freezed
abstract class NoticesData with _$NoticesData {
  const factory NoticesData({
    required List<Notice> notices,
    required DateTime serverTime,

    /// The notice that is open (expanded) right now, if any.
    String? expandedId,

    /// Notices opened in the current view. They stay visible in the Unread
    /// filter so a card does not vanish while it is being read.
    @Default(<String>{}) Set<String> pinnedIds,

    /// Notices whose save is still in flight (double tap guard).
    @Default(<String>{}) Set<String> savingIds,

    /// True while Mark all read is being saved.
    @Default(false) bool markingAll,
  }) = _NoticesData;

  const NoticesData._();

  int get unreadCount => notices.where((n) => !n.isRead).length;

  List<Notice> visible(NoticeFilter filter) => switch (filter) {
        NoticeFilter.all => notices,
        NoticeFilter.unread => notices
            .where((n) => !n.isRead || pinnedIds.contains(n.id))
            .toList(),
        _ => notices.where((n) => n.category == filter.category).toList(),
      };
}
