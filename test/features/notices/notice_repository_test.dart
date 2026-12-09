import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:notice_board/core/debug/debug_failure_switch.dart';
import 'package:notice_board/features/notices/data/mock_notice_adapter.dart';
import 'package:notice_board/features/notices/data/notice_api.dart';
import 'package:notice_board/features/notices/data/notice_repository_impl.dart';
import 'package:notice_board/features/notices/data/read_state_store.dart';
import 'package:notice_board/features/notices/domain/notice_failure.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _seed = '''
{
  "notices": [
    {"id": "old", "category": "general", "title_en": "Old", "title_bn": "Old",
     "body_en": "B", "body_bn": "B", "minutes_ago": 100, "is_read": true},
    {"id": "new", "category": "exams", "title_en": "New", "title_bn": "New",
     "body_en": "B", "body_bn": "B", "minutes_ago": 10, "is_read": false},
    {"id": "mid", "category": "classes", "title_en": "Mid", "title_bn": "Mid",
     "body_en": "B", "body_bn": "B", "minutes_ago": 50, "is_read": false}
  ]
}
''';

Future<
    ({
      NoticeRepositoryImpl repository,
      NoticeApi api,
      DebugFailureSwitch failures,
      ReadStateStore store,
    })> _build() async {
  final failures = DebugFailureSwitch();
  final dio = Dio(BaseOptions(baseUrl: 'https://mock.test'))
    ..httpClientAdapter = MockNoticeAdapter(
      debugSwitch: failures,
      loadJson: () async => _seed,
      loadLatency: Duration.zero,
      saveLatency: Duration.zero,
    );
  final api = NoticeApi(dio);
  final store = ReadStateStore(await SharedPreferences.getInstance());
  return (
    repository: NoticeRepositoryImpl(api: api, store: store),
    api: api,
    failures: failures,
    store: store,
  );
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('fetch returns notices newest first with a server time', () async {
    final t = await _build();
    final feed = await t.repository.fetchNotices();

    expect(feed.notices.map((n) => n.id), ['new', 'mid', 'old']);
    final newest = feed.notices.first;
    expect(
      feed.serverTime.difference(newest.publishedAt).inMinutes,
      inInclusiveRange(9, 11),
    );
  });

  test('markRead is kept by the mock server and the local store', () async {
    final t = await _build();
    await t.repository.markRead('new');

    final feed = await t.repository.fetchNotices();
    expect(feed.notices.firstWhere((n) => n.id == 'new').isRead, isTrue);
    expect(t.store.readIds(), {'new'});
  });

  test('a failed save throws once, saves nothing, then works again', () async {
    final t = await _build();
    t.failures.failNextSave = true;

    await expectLater(
      t.repository.markRead('new'),
      throwsA(
        isA<NoticeFailure>()
            .having((e) => e.type, 'type', NoticeFailureType.save),
      ),
    );
    expect(t.store.readIds(), isEmpty);

    await t.repository.markRead('new');
    expect(t.store.readIds(), {'new'});
  });

  test('a failed load throws once, then works again', () async {
    final t = await _build();
    t.failures.failNextLoad = true;

    await expectLater(
      t.repository.fetchNotices(),
      throwsA(
        isA<NoticeFailure>()
            .having((e) => e.type, 'type', NoticeFailureType.load),
      ),
    );
    expect((await t.repository.fetchNotices()).notices, hasLength(3));
  });

  test('read state saved on the device survives a restart', () async {
    SharedPreferences.setMockInitialValues({
      'notice_read_ids': ['mid'],
    });
    final t = await _build();

    final feed = await t.repository.fetchNotices();
    expect(feed.notices.firstWhere((n) => n.id == 'mid').isRead, isTrue);
    expect(feed.notices.firstWhere((n) => n.id == 'new').isRead, isFalse);
  });

  test('markAllRead updates the server and persists every id', () async {
    final t = await _build();
    await t.repository.markAllRead(['new', 'mid']);

    expect(t.store.readIds(), {'new', 'mid'});
    final feed = await t.repository.fetchNotices();
    expect(feed.notices.every((n) => n.isRead), isTrue);
  });

  test('the unread filter only returns unread notices', () async {
    final t = await _build();
    final response = await t.api.getNotices(unreadOnly: true);
    expect(response.notices.map((n) => n.id).toSet(), {'new', 'mid'});
  });

  test('the empty switch returns an empty list', () async {
    final t = await _build();
    t.failures.emptyResponse = true;
    expect((await t.repository.fetchNotices()).notices, isEmpty);
  });
}
