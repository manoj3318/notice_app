import 'package:notice_board/features/notices/data/notice_api.dart';
import 'package:notice_board/features/notices/data/read_state_store.dart';
import 'package:notice_board/features/notices/domain/notice_failure.dart';
import 'package:notice_board/features/notices/domain/notice_repository.dart';

class NoticeRepositoryImpl implements NoticeRepository {
  NoticeRepositoryImpl({required NoticeApi api, required ReadStateStore store})
      : _api = api,
        _store = store;

  final NoticeApi _api;
  final ReadStateStore _store;

  @override
  Future<NoticeFeed> fetchNotices() async {
    try {
      final response = await _api.getNotices();
      final locallyRead = _store.readIds();
      final notices = response.notices
          .map((dto) => dto.toDomain(locallyRead: locallyRead.contains(dto.id)))
          .toList()
        ..sort((a, b) => b.publishedAt.compareTo(a.publishedAt));
      return (serverTime: response.serverTime.toLocal(), notices: notices);
    } on Exception {
      throw const NoticeFailure(NoticeFailureType.load);
    }
  }

  @override
  Future<void> markRead(String id) async {
    try {
      await _api.markRead(id);
      await _store.addAll([id]);
    } on Exception {
      throw const NoticeFailure(NoticeFailureType.save);
    }
  }

  @override
  Future<void> markAllRead(List<String> ids) async {
    try {
      await _api.markAllRead();
      await _store.addAll(ids);
    } on Exception {
      throw const NoticeFailure(NoticeFailureType.save);
    }
  }
}
