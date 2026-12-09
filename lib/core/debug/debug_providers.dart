import 'package:notice_board/core/debug/debug_failure_switch.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'debug_providers.g.dart';

@Riverpod(keepAlive: true)
DebugFailureSwitch debugFailureSwitch(Ref ref) {
  final failureSwitch = DebugFailureSwitch();
  ref.onDispose(failureSwitch.dispose);
  return failureSwitch;
}
