import 'package:dio/dio.dart';
import 'package:notice_board/features/notices/data/notice_dto.dart';

/// Thin typed wrapper over the four endpoints in the brief.
class NoticeApi {
  NoticeApi(this._dio);

  final Dio _dio;

  /// `GET /notices` or `GET /notices?filter=unread`.
  Future<NoticesResponseDto> getNotices({bool unreadOnly = false}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/notices',
      queryParameters: unreadOnly ? {'filter': 'unread'} : null,
    );
    return NoticesResponseDto.fromJson(response.data!);
  }

  /// `POST /notices/{id}/read`.
  Future<void> markRead(String id) async {
    await _dio.post<Map<String, dynamic>>('/notices/$id/read');
  }

  /// `POST /notices/read-all`. Returns how many notices were updated.
  Future<int> markAllRead() async {
    final response =
        await _dio.post<Map<String, dynamic>>('/notices/read-all');
    return response.data!['updated'] as int;
  }
}
