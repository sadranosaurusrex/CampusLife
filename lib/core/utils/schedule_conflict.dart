/// Time parsing & overlap detection for weekly timetable sessions.
abstract final class ScheduleConflictUtils {
  /// Parses "HH:MM" into minutes since 00:00 (returns -1 if malformed).
  static int parseMinutes(String hhMm) {
    final parts = hhMm.split(':');
    if (parts.length != 2) return -1;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return -1;
    }
    return h * 60 + m;
  }

  static String formatMinutes(int minutes) {
    final clamped = minutes.clamp(0, 23 * 60 + 59);
    final h = (clamped ~/ 60).toString().padLeft(2, '0');
    final m = (clamped % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Half-open overlap rule: touching edges (e.g. 10:00 end and 10:00 start) do NOT conflict.
  static bool intervalsOverlap({
    required String startA,
    required String endA,
    required String startB,
    required String endB,
  }) {
    final sA = parseMinutes(startA);
    final eA = parseMinutes(endA);
    final sB = parseMinutes(startB);
    final eB = parseMinutes(endB);
    if (sA < 0 || eA < 0 || sB < 0 || eB < 0) return false;
    return sA < eB && sB < eA;
  }

  /// Finds all item IDs participating in any same-day overlap.
  static Set<int> findConflictingIds(
    List<({int id, int dayOfWeek, String startTime, String endTime})> sessions,
  ) {
    final conflicting = <int>{};
    for (var i = 0; i < sessions.length; i++) {
      for (var j = i + 1; j < sessions.length; j++) {
        final a = sessions[i];
        final b = sessions[j];
        if (a.dayOfWeek != b.dayOfWeek) continue;
        if (intervalsOverlap(
          startA: a.startTime,
          endA: a.endTime,
          startB: b.startTime,
          endB: b.endTime,
        )) {
          conflicting.add(a.id);
          conflicting.add(b.id);
        }
      }
    }
    return conflicting;
  }
}
