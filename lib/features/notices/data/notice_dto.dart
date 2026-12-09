import 'package:notice_board/features/notices/domain/notice.dart';

/// Wire format of one notice (snake_case JSON).
class NoticeDto {
  const NoticeDto({
    required this.id,
    required this.category,
    required this.titleEn,
    required this.titleBn,
    required this.bodyEn,
    required this.bodyBn,
    required this.publishedAt,
    required this.isRead,
  });

  factory NoticeDto.fromJson(Map<String, dynamic> json) => NoticeDto(
        id: json['id'] as String,
        category: json['category'] as String,
        titleEn: json['title_en'] as String,
        titleBn: json['title_bn'] as String,
        bodyEn: json['body_en'] as String,
        bodyBn: json['body_bn'] as String,
        publishedAt: DateTime.parse(json['published_at'] as String),
        isRead: json['is_read'] as bool,
      );

  final String id;
  final String category;
  final String titleEn;
  final String titleBn;
  final String bodyEn;
  final String bodyBn;
  final DateTime publishedAt;
  final bool isRead;

  /// [locallyRead] is true when the local store says the notice was read.
  Notice toDomain({bool locallyRead = false}) => Notice(
        id: id,
        category: NoticeCategory.fromWire(category),
        titleEn: titleEn,
        titleBn: titleBn,
        bodyEn: bodyEn,
        bodyBn: bodyBn,
        publishedAt: publishedAt.toLocal(),
        isRead: isRead || locallyRead,
      );
}

/// Wire format of `GET /notices`.
class NoticesResponseDto {
  const NoticesResponseDto({required this.serverTime, required this.notices});

  factory NoticesResponseDto.fromJson(Map<String, dynamic> json) =>
      NoticesResponseDto(
        serverTime: DateTime.parse(json['server_time'] as String),
        notices: (json['notices'] as List<dynamic>)
            .map((item) => NoticeDto.fromJson(item as Map<String, dynamic>))
            .toList(),
      );

  final DateTime serverTime;
  final List<NoticeDto> notices;
}
