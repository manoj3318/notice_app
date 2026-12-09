import 'package:notice_board/features/notices/domain/notice.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notice_repository.g.dart';

typedef NoticeFeed = ({DateTime serverTime, List<Notice> notices});

abstract interface class NoticeRepository {
  /// All notices, newest first. Throws a [NoticeFailure] on failure.
  Future<NoticeFeed> fetchNotices();

  /// Marks one notice read. Throws a [NoticeFailure] if the save fails.
  Future<void> markRead(String id);

  /// Marks the given notices read. Throws a [NoticeFailure] if the save fails.
  Future<void> markAllRead(List<String> ids);
}

/// Overridden once, in main.dart, with the real implementation. Tests override
/// it with a fake. Keeping the provider here means screens never import the
/// data layer.
@Riverpod(keepAlive: true)
NoticeRepository noticeRepository(Ref ref) => throw UnimplementedError(
      'Override noticeRepositoryProvider with a NoticeRepository.',
    );
