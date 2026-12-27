import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';

/// Helper class for date formatting and manipulation
///
/// Based on Ionic Utils.ts getReadableDate method
class DateHelper {
  /// Converts a date string to a human-readable German format
  ///
  /// Returns:
  /// - "Heute" for today
  /// - "Morgen" for tomorrow
  /// - "Gestern" for yesterday
  /// - "Mo, 19. Feb" for other dates
  static String getReadableDate(String dateStr) {
    final date = DateTime.parse(dateStr);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final compareDate = DateTime(date.year, date.month, date.day);

    // I18N_INFRA: other languages use intl (German output stays unchanged)
    if (currentLanguage() != 'de') {
      final l10n = l10nWithoutContext;
      if (compareDate == today) return l10n.teamOrgTodayCap;
      if (compareDate == today.add(const Duration(days: 1))) {
        return l10n.teamOrgTomorrow;
      }
      if (compareDate == today.subtract(const Duration(days: 1))) {
        return l10n.homeDashboardYesterday;
      }
      return DateFormat('EEE, d MMM', currentIntlLocale()).format(date);
    }

    // Check for special cases
    if (compareDate == today) {
      return 'Heute';
    } else if (compareDate == today.add(const Duration(days: 1))) {
      return 'Morgen';
    } else if (compareDate == today.subtract(const Duration(days: 1))) {
      return 'Gestern';
    }

    // Format: "Mo, 19. Feb"
    final weekday = _getWeekdayName(date.weekday);
    final day = date.day;
    final month = _getMonthName(date.month);

    return '$weekday, $day. $month';
  }

  /// Formats a date with full month name: "19. Februar 2024"
  static String getFullDate(DateTime date) {
    if (currentLanguage() != 'de') {
      return DateFormat('d MMMM y', currentIntlLocale()).format(date);
    }
    final day = date.day;
    final month = _getFullMonthName(date.month);
    final year = date.year;

    return '$day. $month $year';
  }

  /// Formats a date with short format: "19.02.2024"
  static String getShortDate(DateTime date) {
    if (currentLanguage() != 'de') return DateFormat(dateFmt()).format(date);
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year;

    return '$day.$month.$year';
  }

  /// Formats time: "14:30"
  static String getTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  /// Formats date and time: "19.02.2024 14:30"
  static String getDateTime(DateTime date) {
    return '${getShortDate(date)} ${getTime(date)}';
  }

  /// Returns short weekday name (Mo, Di, Mi, etc.)
  static String _getWeekdayName(int weekday) {
    const names = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
    return names[weekday - 1];
  }

  /// Returns abbreviated month name
  static String _getMonthName(int month) {
    const names = [
      'Jan',
      'Feb',
      'Mär',
      'Apr',
      'Mai',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Okt',
      'Nov',
      'Dez'
    ];
    return names[month - 1];
  }

  /// Returns full month name
  static String _getFullMonthName(int month) {
    const names = [
      'Januar',
      'Februar',
      'März',
      'April',
      'Mai',
      'Juni',
      'Juli',
      'August',
      'September',
      'Oktober',
      'November',
      'Dezember'
    ];
    return names[month - 1];
  }

  /// Checks if a date is in the past
  static bool isPast(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final compareDate = DateTime(date.year, date.month, date.day);

    return compareDate.isBefore(today);
  }

  /// Checks if a date is in the future
  static bool isFuture(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final compareDate = DateTime(date.year, date.month, date.day);

    return compareDate.isAfter(today);
  }

  /// Checks if a date is today
  static bool isToday(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final compareDate = DateTime(date.year, date.month, date.day);

    return compareDate == today;
  }

  /// "2026-03-07" (local calendar day, no time / timezone).
  static String isoDay(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Local start of the day of [value] as UTC ISO string, like Ionic
  /// `dayjs(value).startOf('day').toISOString()`.
  ///
  /// [value] may be a calendar day ("2026-11-10", read as local) or a full
  /// ISO timestamp ("2026-11-09T23:00:00.000Z", converted to local first).
  /// Null when [value] can't be parsed.
  static String? localDayStartUtcIso(String value) {
    final parsed = DateTime.tryParse(value);
    if (parsed == null) return null;
    final local = parsed.toLocal();
    return DateTime(local.year, local.month, local.day).toUtc().toIso8601String();
  }

  /// "19:00" from a DB time like "19:00:00" (shorter values unchanged).
  ///
  /// Older Termin types store their times as a whole timestamp, e.g.
  /// "2025-11-25T18:30:00" (Ionic wrote ISO strings): the time of day is
  /// taken from it, converted to local time when it carries a zone.
  static String hhmm(String time) {
    if (time.contains('T') || RegExp(r'^\d{4}-\d{2}-\d{2} ').hasMatch(time)) {
      final parsed = DateTime.tryParse(time);
      if (parsed != null) {
        final t = parsed.isUtc ? parsed.toLocal() : parsed;
        return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
      }
    }
    return time.length >= 5 ? time.substring(0, 5) : time;
  }
}
