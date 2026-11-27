/// Pure logic that decides when a deadline reminder should fire.
///
/// Kept separate from the notification plugin so it can be unit tested.
class ReminderPlanner {
  const ReminderPlanner._();

  /// Lead times in minutes, longest first: 1 day, 3 hours, 1 hour, 15 minutes.
  static const List<int> leadOptionsMinutes = [1440, 180, 60, 15];

  /// Used until the student picks another one.
  static const int defaultLeadMinutes = 60;

  /// Returns when the reminder should fire, or `null` when there is no room
  /// for any reminder (deadline already passed or closer than 15 minutes).
  ///
  /// The longest lead time that is not longer than [preferredLeadMinutes] and
  /// still fits before the deadline is used; otherwise a shorter one is chosen.
  static DateTime? plan({
    required DateTime dueAt,
    required DateTime now,
    required int preferredLeadMinutes,
  }) {
    final timeUntilDue = dueAt.difference(now);
    for (final minutes in leadOptionsMinutes) {
      if (minutes > preferredLeadMinutes) continue;
      final lead = Duration(minutes: minutes);
      if (timeUntilDue > lead) return dueAt.subtract(lead);
    }
    return null;
  }
}
