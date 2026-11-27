/// Something that can show a notification at a given time. The coordinator
/// only knows this interface, so the real Android plugin and a silent fake
/// (tests) are interchangeable.
abstract class ReminderService {
  Future<void> initialize();

  /// Asks for the notification permission (Android 13 and later).
  Future<bool> requestPermission();

  /// Shows [title] and [body] at [fireAt]. Scheduling the same [id] again
  /// replaces the earlier notification.
  Future<void> schedule({
    required String id,
    required String title,
    required String body,
    required DateTime fireAt,
  });

  Future<void> cancel(String id);
  Future<void> cancelAll();
}

/// Does nothing. Used when notifications are not available.
class NoopReminderService implements ReminderService {
  @override
  Future<void> initialize() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> schedule({
    required String id,
    required String title,
    required String body,
    required DateTime fireAt,
  }) async {}

  @override
  Future<void> cancel(String id) async {}

  @override
  Future<void> cancelAll() async {}
}
