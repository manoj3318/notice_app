import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_board/features/notices/domain/notice.dart';
import 'package:notice_board/features/notices/domain/notice_failure.dart';
import 'package:notice_board/features/notices/domain/notice_repository.dart';
import 'package:notice_board/features/notices/presentation/controllers/notice_filter_controller.dart';
import 'package:notice_board/features/notices/presentation/controllers/notices_controller.dart';
import 'package:notice_board/features/notices/presentation/controllers/notices_state.dart';
import 'package:notice_board/features/notices/presentation/controllers/save_failure_events.dart';

Notice _notice(String id, {bool isRead = false, NoticeCategory? category}) =>
    Notice(
      id: id,
      category: category ?? NoticeCategory.general,
      titleEn: 'Title $id',
      titleBn: 'Title $id',
      bodyEn: 'Body $id',
      bodyBn: 'Body $id',
      publishedAt: DateTime(2026, 12, 9, 10),
      isRead: isRead,
    );

class _FakeRepository implements NoticeRepository {
  _FakeRepository({this.failSave = false});

  bool failSave;
  int markReadCalls = 0;
  int markAllCalls = 0;

  /// While set, saves wait here, so a test can act mid-save.
  Completer<void>? gate;

  final notices = [
    _notice('a'),
    _notice('b'),
    _notice('c', isRead: true, category: NoticeCategory.exams),
  ];

  @override
  Future<NoticeFeed> fetchNotices() async =>
      (serverTime: DateTime(2026, 12, 9, 12), notices: List.of(notices));

  @override
  Future<void> markRead(String id) async {
    markReadCalls++;
    await gate?.future;
    if (failSave) throw const NoticeFailure(NoticeFailureType.save);
  }

  @override
  Future<void> markAllRead(List<String> ids) async {
    markAllCalls++;
    await gate?.future;
    if (failSave) throw const NoticeFailure(NoticeFailureType.save);
  }
}

({ProviderContainer container, NoticesController controller}) _setUp(
  _FakeRepository repository,
) {
  final container = ProviderContainer(
    overrides: [noticeRepositoryProvider.overrideWithValue(repository)],
  );
  addTearDown(container.dispose);
  // Keep the auto-dispose providers alive for the whole test.
  container.listen(noticesControllerProvider, (_, _) {});
  container.listen(noticeFilterControllerProvider, (_, _) {});
  return (
    container: container,
    controller: container.read(noticesControllerProvider.notifier),
  );
}

NoticesData _data(ProviderContainer container) =>
    container.read(noticesControllerProvider).requireValue;

bool _isRead(ProviderContainer container, String id) =>
    _data(container).notices.firstWhere((n) => n.id == id).isRead;

void main() {
  test('marking read is optimistic: the item and the badge change at once',
      () async {
    final repository = _FakeRepository()..gate = Completer<void>();
    final t = _setUp(repository);
    await t.container.read(noticesControllerProvider.future);
    expect(_data(t.container).unreadCount, 2);

    final saving = t.controller.markRead('a');

    // The save has not finished yet, but the UI state already changed.
    expect(_isRead(t.container, 'a'), isTrue);
    expect(_data(t.container).unreadCount, 1);

    repository.gate!.complete();
    await saving;
    expect(_isRead(t.container, 'a'), isTrue);
    expect(_data(t.container).savingIds, isEmpty);
  });

  test('a failed save rolls back, collapses the card and reports the failure',
      () async {
    final repository = _FakeRepository(failSave: true);
    final t = _setUp(repository);
    await t.container.read(noticesControllerProvider.future);

    await t.controller.toggle('a');

    expect(_isRead(t.container, 'a'), isFalse);
    expect(_data(t.container).unreadCount, 2);
    expect(_data(t.container).expandedId, isNull);
    expect(_data(t.container).savingIds, isEmpty);

    final event = t.container.read(saveFailureEventsProvider);
    expect(event, isNotNull);
    expect(event!.noticeId, 'a');
    expect(event.isBulk, isFalse);
  });

  test('retrying after a failed save marks the item read', () async {
    final repository = _FakeRepository(failSave: true);
    final t = _setUp(repository);
    await t.container.read(noticesControllerProvider.future);

    await t.controller.markRead('a');
    expect(_isRead(t.container, 'a'), isFalse);

    repository.failSave = false;
    await t.controller.markRead('a');
    expect(_isRead(t.container, 'a'), isTrue);
  });

  test('a second tap during a save is ignored', () async {
    final repository = _FakeRepository()..gate = Completer<void>();
    final t = _setUp(repository);
    await t.container.read(noticesControllerProvider.future);

    final first = t.controller.markRead('a');
    final second = t.controller.markRead('a');
    repository.gate!.complete();
    await Future.wait([first, second]);

    expect(repository.markReadCalls, 1);
  });

  test('toggle opens a card, marks it read, and a second tap closes it',
      () async {
    final t = _setUp(_FakeRepository());
    await t.container.read(noticesControllerProvider.future);

    await t.controller.toggle('a');
    expect(_data(t.container).expandedId, 'a');
    expect(_isRead(t.container, 'a'), isTrue);

    await t.controller.toggle('a');
    expect(_data(t.container).expandedId, isNull);
    expect(_isRead(t.container, 'a'), isTrue);
  });

  test('mark all read updates every notice, and rolls back on failure',
      () async {
    final repository = _FakeRepository();
    final t = _setUp(repository);
    await t.container.read(noticesControllerProvider.future);

    await t.controller.markAllRead();
    expect(_data(t.container).unreadCount, 0);
    expect(repository.markAllCalls, 1);

    final failing = _FakeRepository(failSave: true);
    final f = _setUp(failing);
    await f.container.read(noticesControllerProvider.future);

    await f.controller.markAllRead();
    expect(_data(f.container).unreadCount, 2);
    expect(_data(f.container).markingAll, isFalse);
    expect(f.container.read(saveFailureEventsProvider)!.isBulk, isTrue);
  });

  test('a second Mark all read during a save is ignored', () async {
    final repository = _FakeRepository()..gate = Completer<void>();
    final t = _setUp(repository);
    await t.container.read(noticesControllerProvider.future);

    final first = t.controller.markAllRead();
    final second = t.controller.markAllRead();
    repository.gate!.complete();
    await Future.wait([first, second]);

    expect(repository.markAllCalls, 1);
  });

  test('an opened notice stays in the Unread view until the filter changes',
      () async {
    final t = _setUp(_FakeRepository());
    await t.container.read(noticesControllerProvider.future);

    t.container
        .read(noticeFilterControllerProvider.notifier)
        .select(NoticeFilter.unread);
    await t.controller.toggle('a');

    final visibleIds = _data(t.container)
        .visible(NoticeFilter.unread)
        .map((n) => n.id)
        .toList();
    expect(visibleIds, ['a', 'b']);

    t.container
        .read(noticeFilterControllerProvider.notifier)
        .select(NoticeFilter.all);
    t.container
        .read(noticeFilterControllerProvider.notifier)
        .select(NoticeFilter.unread);
    expect(
      _data(t.container).visible(NoticeFilter.unread).map((n) => n.id),
      ['b'],
    );
  });

  test('category filters only show that category', () async {
    final t = _setUp(_FakeRepository());
    await t.container.read(noticesControllerProvider.future);

    final exams = _data(t.container).visible(NoticeFilter.exams);
    expect(exams.map((n) => n.id), ['c']);
  });
}
