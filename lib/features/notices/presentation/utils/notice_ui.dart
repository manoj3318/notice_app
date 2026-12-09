import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:notice_board/core/l10n/locale_keys.dart';
import 'package:notice_board/features/notices/domain/notice.dart';
import 'package:notice_board/features/notices/presentation/controllers/notices_state.dart';

extension NoticeCategoryUi on NoticeCategory {
  String get labelKey => switch (this) {
        NoticeCategory.exams => LocaleKeys.filtersExams,
        NoticeCategory.classes => LocaleKeys.filtersClasses,
        NoticeCategory.general => LocaleKeys.filtersGeneral,
      };

  IconData get icon => switch (this) {
        NoticeCategory.exams => Icons.campaign_outlined,
        NoticeCategory.classes => Icons.videocam_outlined,
        NoticeCategory.general => Icons.description_outlined,
      };
}

extension NoticeFilterUi on NoticeFilter {
  String get labelKey => switch (this) {
        NoticeFilter.all => LocaleKeys.filtersAll,
        NoticeFilter.unread => LocaleKeys.filtersUnread,
        NoticeFilter.exams => LocaleKeys.filtersExams,
        NoticeFilter.classes => LocaleKeys.filtersClasses,
        NoticeFilter.general => LocaleKeys.filtersGeneral,
      };
}

/// "Just now", "12 min ago", "2 h ago", "Yesterday", a weekday within the last
/// week, otherwise a short date. [now] is the server time, not the phone clock.
String formatNoticeTime(BuildContext context, DateTime published, DateTime now) {
  final locale = context.locale.toString();
  final numbers = NumberFormat.decimalPattern(locale);
  final diff = now.difference(published);

  if (diff.inMinutes < 1) return LocaleKeys.timeJustNow.tr();
  if (diff.inMinutes < 60) {
    return LocaleKeys.timeMinutesAgo.tr(args: [numbers.format(diff.inMinutes)]);
  }

  final today = DateTime(now.year, now.month, now.day);
  final publishedDay = DateTime(published.year, published.month, published.day);
  final days = today.difference(publishedDay).inDays;

  if (days <= 0) {
    return LocaleKeys.timeHoursAgo.tr(args: [numbers.format(diff.inHours)]);
  }
  if (days == 1) return LocaleKeys.timeYesterday.tr();
  if (days < 7) return DateFormat.E(locale).format(published);
  return DateFormat.MMMd(locale).format(published);
}
