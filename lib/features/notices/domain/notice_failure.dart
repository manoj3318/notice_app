enum NoticeFailureType { load, save }

/// The only error the presentation layer sees. It carries no raw message, so
/// nothing technical can leak into the UI.
class NoticeFailure implements Exception {
  const NoticeFailure(this.type);

  final NoticeFailureType type;

  @override
  String toString() => 'NoticeFailure($type)';
}
