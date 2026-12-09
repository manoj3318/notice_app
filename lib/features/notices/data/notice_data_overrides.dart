import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:notice_board/core/debug/debug_providers.dart';
import 'package:notice_board/features/notices/data/mock_notice_adapter.dart';
import 'package:notice_board/features/notices/data/notice_api.dart';
import 'package:notice_board/features/notices/data/notice_repository_impl.dart';
import 'package:notice_board/features/notices/data/read_state_store.dart';
import 'package:notice_board/features/notices/domain/notice_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Wires the data layer into the domain provider. Called once from main.dart,
/// which is the only place allowed to know about both layers.
List<Override> noticeDataOverrides(SharedPreferences prefs) => [
      noticeRepositoryProvider.overrideWith((ref) {
        final dio = Dio(BaseOptions(baseUrl: 'https://mock.notice101.local'))
          ..httpClientAdapter = MockNoticeAdapter(
            debugSwitch: ref.watch(debugFailureSwitchProvider),
            loadJson: () => rootBundle.loadString('assets/mock/notices.json'),
          );
        return NoticeRepositoryImpl(
          api: NoticeApi(dio),
          store: ReadStateStore(prefs),
        );
      }),
    ];
