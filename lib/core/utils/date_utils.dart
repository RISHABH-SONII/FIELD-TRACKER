import 'package:intl/intl.dart';

/// Date and time formatting helpers for FieldTrack.
class AppDateUtils {
  AppDateUtils._();

  static final DateFormat _headerDateFormat = DateFormat('EEEE, MMM d');
  static final DateFormat _timeFormat = DateFormat('h:mm a');
  static final DateFormat _fullDateTimeFormat = DateFormat(
    'MMM d, yyyy • h:mm a',
  );

  /// Returns a time-appropriate greeting for the dashboard header.
  static String greeting([DateTime? now]) {
    final hour = (now ?? DateTime.now()).hour;
    if (hour < 12) {
      return 'Good morning';
    }
    if (hour < 17) {
      return 'Good afternoon';
    }
    return 'Good evening';
  }

  /// Formats a date for the dashboard header, e.g. "Monday, Dec 21".
  static String formatHeaderDate([DateTime? date]) {
    return _headerDateFormat.format(date ?? DateTime.now());
  }

  /// Formats a timestamp for visit cards, e.g. "10:42 AM".
  static String formatVisitTime(DateTime dateTime) {
    return _timeFormat.format(dateTime.toLocal());
  }

  /// Formats a full date and time for visit details.
  static String formatFullDateTime(DateTime dateTime) {
    return _fullDateTimeFormat.format(dateTime.toLocal());
  }

  /// Returns the local start of day (00:00:00.000) for [date].
  static DateTime startOfDay(DateTime date) {
    final local = date.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  /// Returns the exclusive end of day (next day 00:00:00.000) for [date].
  static DateTime endOfDayExclusive(DateTime date) {
    return startOfDay(date).add(const Duration(days: 1));
  }
}
