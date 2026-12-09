import 'package:notice_board/features/notices/presentation/controllers/notices_controller.dart';
import 'package:notice_board/features/notices/presentation/controllers/notices_state.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'notice_filter_controller.g.dart';

@riverpod
class NoticeFilterController extends _$NoticeFilterController {
  @override
  NoticeFilter build() => NoticeFilter.all;

  void select(NoticeFilter filter) {
    if (filter == state) return;
    state = filter;
    ref.read(noticesControllerProvider.notifier).clearPinned();
  }
}
