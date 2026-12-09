import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:notice_board/core/debug/debug_failure_switch.dart';

/// A fake server, plugged into Dio as its [HttpClientAdapter].
///
/// Endpoints (same shapes as the brief):
/// - `GET  /notices`               -> `{server_time, notices: [...]}`
/// - `GET  /notices?filter=unread` -> same shape, unread only
/// - `POST /notices/{id}/read`     -> `{id, is_read: true}`
/// - `POST /notices/read-all`      -> `{updated: <count>}`
///
/// Read flags live in memory here, so the next GET returns the new state. The
/// seed file stores `minutes_ago`; each response turns it into an ISO
/// `published_at` relative to `server_time`, so the demo data never goes stale.
class MockNoticeAdapter implements HttpClientAdapter {
  MockNoticeAdapter({
    required this.debugSwitch,
    required this.loadJson,
    this.loadLatency = const Duration(seconds: 5),
    this.saveLatency = const Duration(milliseconds: 500),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final DebugFailureSwitch debugSwitch;

  /// Returns the seed JSON text (the asset file in the app, a string in tests).
  final Future<String> Function() loadJson;
  final Duration loadLatency;
  final Duration saveLatency;
  final DateTime Function() _clock;

  static final _readPath = RegExp(r'^/notices/([^/]+)/read$');

  Future<List<Map<String, Object?>>>? _seed;

  Future<List<Map<String, Object?>>> _notices() => _seed ??= _readSeed();

  Future<List<Map<String, Object?>>> _readSeed() async {
    final decoded = jsonDecode(await loadJson()) as Map<String, dynamic>;
    return (decoded['notices'] as List<dynamic>)
        .map((item) => Map<String, Object?>.from(item as Map))
        .toList();
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final isGet = options.method.toUpperCase() == 'GET';
    await Future<void>.delayed(isGet ? loadLatency : saveLatency);

    final path = options.uri.path;
    if (isGet && path == '/notices') {
      return _getNotices(options);
    }
    if (!isGet) {
      return _postSave(path);
    }
    return _json({'error': 'not_found'}, 404);
  }

  Future<ResponseBody> _getNotices(RequestOptions options) async {
    if (debugSwitch.consumeLoadFailure()) {
      return _json({'error': 'mock_failure'}, 503);
    }
    final now = _clock();
    final unreadOnly = options.uri.queryParameters['filter'] == 'unread';
    final items = await _notices();
    final wire = debugSwitch.emptyResponse
        ? <Map<String, Object?>>[]
        : items
            .where((n) => !unreadOnly || n['is_read'] == false)
            .map((n) => _toWire(n, now))
            .toList();
    return _json(
      {'server_time': now.toUtc().toIso8601String(), 'notices': wire},
      200,
    );
  }

  Future<ResponseBody> _postSave(String path) async {
    if (debugSwitch.consumeSaveFailure()) {
      return _json({'error': 'mock_failure'}, 500);
    }
    final items = await _notices();

    if (path == '/notices/read-all') {
      var updated = 0;
      for (final notice in items) {
        if (notice['is_read'] == false) {
          notice['is_read'] = true;
          updated++;
        }
      }
      return _json({'updated': updated}, 200);
    }

    final match = _readPath.firstMatch(path);
    if (match == null) {
      return _json({'error': 'not_found'}, 404);
    }
    final id = match.group(1)!;
    final found = items.where((n) => n['id'] == id);
    if (found.isEmpty) {
      return _json({'error': 'not_found'}, 404);
    }
    found.first['is_read'] = true;
    return _json({'id': id, 'is_read': true}, 200);
  }

  Map<String, Object?> _toWire(Map<String, Object?> notice, DateTime now) {
    final wire = Map<String, Object?>.of(notice)..remove('minutes_ago');
    final minutesAgo = notice['minutes_ago']! as int;
    wire['published_at'] =
        now.subtract(Duration(minutes: minutesAgo)).toUtc().toIso8601String();
    return wire;
  }

  ResponseBody _json(Object body, int status) => ResponseBody.fromString(
        jsonEncode(body),
        status,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );

  @override
  void close({bool force = false}) {}
}
