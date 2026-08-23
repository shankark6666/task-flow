import 'package:intl/intl.dart';

/// Date presentation in one place, so "12 Feb" never becomes "Feb 12" on the
/// next screen. Wire formatting lives here too — the fixture stores due dates
/// as plain `yyyy-MM-dd`, and only this file needs to know that.
class AppDateFormat {
  const AppDateFormat._();

  static final _wire = DateFormat('yyyy-MM-dd');
  static final _short = DateFormat('d MMM');
  static final _shortWithYear = DateFormat('d MMM yyyy');
  static final _dateTime = DateFormat('d MMM yyyy, HH:mm');

  static String wire(DateTime date) => _wire.format(date);

  static DateTime? tryParseWire(String? value) {
    if (value == null || value.isEmpty) return null;
    return DateTime.tryParse(value);
  }

  /// Drops the year for dates in the current year — it is noise on a list.
  static String short(DateTime date, {DateTime? now}) {
    final today = now ?? DateTime.now();
    return date.year == today.year ? _short.format(date) : _shortWithYear.format(date);
  }

  static String full(DateTime date) => _shortWithYear.format(date);

  static String dateTime(DateTime date) => _dateTime.format(date);

  /// "Today", "Tomorrow", "3 days ago" — relative where it helps, absolute
  /// where it does not.
  static String relativeDay(DateTime date, {DateTime? now}) {
    final today = _dayOnly(now ?? DateTime.now());
    final target = _dayOnly(date);
    final days = target.difference(today).inDays;
    return switch (days) {
      0 => 'Today',
      1 => 'Tomorrow',
      -1 => 'Yesterday',
      < 0 when days > -7 => '${-days} days ago',
      > 0 when days < 7 => 'In $days days',
      _ => short(date, now: now),
    };
  }

  /// "2 hours ago" for activity timestamps.
  static String timeAgo(DateTime date, {DateTime? now}) {
    final elapsed = (now ?? DateTime.now()).difference(date);
    if (elapsed.inMinutes < 1) return 'Just now';
    if (elapsed.inMinutes < 60) return '${elapsed.inMinutes}m ago';
    if (elapsed.inHours < 24) return '${elapsed.inHours}h ago';
    if (elapsed.inDays < 7) return '${elapsed.inDays}d ago';
    return full(date);
  }

  static DateTime _dayOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
