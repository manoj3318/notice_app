import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'save_failure_events.g.dart';

/// Tells the screen that a save was rolled back, so it can show a snackbar
/// with Retry. [noticeId] is null when Mark all read failed.
///
/// Each failure creates a new object, so listeners fire every time.
class SaveFailureEvent {
  const SaveFailureEvent({this.noticeId});

  final String? noticeId;

  bool get isBulk => noticeId == null;
}

@Riverpod(keepAlive: true)
class SaveFailureEvents extends _$SaveFailureEvents {
  @override
  SaveFailureEvent? build() => null;

  void emit(SaveFailureEvent event) => state = event;
}
