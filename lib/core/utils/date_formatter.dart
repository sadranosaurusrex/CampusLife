import 'package:intl/intl.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'persian_utils.dart';

/// Unified Jalali (Shamsi) & Gregorian date/time formatter and week-day helpers.
/// Uses ISO Dart weekday numbering everywhere (1=Monday .. 6=Saturday, 7=Sunday).
abstract final class DateFormatter {
  static const List<String> jalaliMonthsFa = [
    'فروردین',
    'اردیبهشت',
    'خرداد',
    'تیر',
    'مرداد',
    'شهریور',
    'مهر',
    'آبان',
    'آذر',
    'دی',
    'بهمن',
    'اسفند',
  ];

  static const List<String> jalaliMonthsEn = [
    'Farvardin',
    'Ordibehesht',
    'Khordad',
    'Tir',
    'Mordad',
    'Shahrivar',
    'Mehr',
    'Aban',
    'Azar',
    'Dey',
    'Bahman',
    'Esfand',
  ];

  /// Weekday names indexed by DateTime.weekday (1=Mon .. 7=Sun).
  static String weekdayName(int weekday, {required bool isPersian, bool short = false}) {
    if (isPersian) {
      const full = {
        DateTime.saturday: 'شنبه',
        DateTime.sunday: 'یکشنبه',
        DateTime.monday: 'دوشنبه',
        DateTime.tuesday: 'سه‌شنبه',
        DateTime.wednesday: 'چهارشنبه',
        DateTime.thursday: 'پنجشنبه',
        DateTime.friday: 'جمعه',
      };
      const compact = {
        DateTime.saturday: 'ش',
        DateTime.sunday: 'ی',
        DateTime.monday: 'د',
        DateTime.tuesday: 'س',
        DateTime.wednesday: 'چ',
        DateTime.thursday: 'پ',
        DateTime.friday: 'ج',
      };
      return (short ? compact[weekday] : full[weekday]) ?? '';
    }
    const fullEn = {
      DateTime.monday: 'Monday',
      DateTime.tuesday: 'Tuesday',
      DateTime.wednesday: 'Wednesday',
      DateTime.thursday: 'Thursday',
      DateTime.friday: 'Friday',
      DateTime.saturday: 'Saturday',
      DateTime.sunday: 'Sunday',
    };
    const compactEn = {
      DateTime.monday: 'Mon',
      DateTime.tuesday: 'Tue',
      DateTime.wednesday: 'Wed',
      DateTime.thursday: 'Thu',
      DateTime.friday: 'Fri',
      DateTime.saturday: 'Sat',
      DateTime.sunday: 'Sun',
    };
    return (short ? compactEn[weekday] : fullEn[weekday]) ?? '';
  }

  /// Ordered 7-day sequence matching ISO weekday numbers starting on [weekStartDay] (6=Sat, 1=Mon).
  static List<int> orderedWeekdays(int weekStartDay) {
    if (weekStartDay == DateTime.saturday) {
      return const [
        DateTime.saturday,
        DateTime.sunday,
        DateTime.monday,
        DateTime.tuesday,
        DateTime.wednesday,
        DateTime.thursday,
        DateTime.friday,
      ];
    }
    return const [
      DateTime.monday,
      DateTime.tuesday,
      DateTime.wednesday,
      DateTime.thursday,
      DateTime.friday,
      DateTime.saturday,
      DateTime.sunday,
    ];
  }

  static String formatDate(
    DateTime dt, {
    required bool useJalali,
    required bool isPersian,
    bool includeWeekday = false,
  }) {
    if (useJalali) {
      final j = Jalali.fromDateTime(dt);
      final month = isPersian
          ? jalaliMonthsFa[j.month - 1]
          : jalaliMonthsEn[j.month - 1];
      final raw = includeWeekday
          ? '${weekdayName(dt.weekday, isPersian: isPersian)}، ${j.day} $month ${j.year}'
          : '${j.day} $month ${j.year}';
      return PersianUtils.digits(raw, isPersian: isPersian);
    }
    final pattern = includeWeekday ? 'EEE, MMM d, y' : 'MMM d, y';
    final formatted = DateFormat(pattern, isPersian ? 'fa' : 'en').format(dt);
    return PersianUtils.digits(formatted, isPersian: isPersian);
  }

  static String formatShortDate(
    DateTime dt, {
    required bool useJalali,
    required bool isPersian,
  }) {
    if (useJalali) {
      final j = Jalali.fromDateTime(dt);
      final month = isPersian
          ? jalaliMonthsFa[j.month - 1]
          : jalaliMonthsEn[j.month - 1];
      return PersianUtils.digits('${j.day} $month', isPersian: isPersian);
    }
    final formatted = DateFormat('MMM d', 'en').format(dt);
    return PersianUtils.digits(formatted, isPersian: isPersian);
  }

  static String formatTime(DateTime dt, {required bool isPersian}) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return PersianUtils.digits('$hh:$mm', isPersian: isPersian);
  }

  static String formatHhMm(String hhMm, {required bool isPersian}) {
    return PersianUtils.digits(hhMm, isPersian: isPersian);
  }

  static String formatDateTime(
    DateTime dt, {
    required bool useJalali,
    required bool isPersian,
  }) {
    final d = formatDate(dt, useJalali: useJalali, isPersian: isPersian);
    final t = formatTime(dt, isPersian: isPersian);
    return isPersian ? '$d - ساعت $t' : '$d at $t';
  }

  static String formatMonthYear(
    DateTime dt, {
    required bool useJalali,
    required bool isPersian,
  }) {
    if (useJalali) {
      final j = Jalali.fromDateTime(dt);
      final month = isPersian
          ? jalaliMonthsFa[j.month - 1]
          : jalaliMonthsEn[j.month - 1];
      return PersianUtils.digits('$month ${j.year}', isPersian: isPersian);
    }
    final formatted = DateFormat('MMMM y', 'en').format(dt);
    return PersianUtils.digits(formatted, isPersian: isPersian);
  }

  static String formatCountdown(
    DateTime target,
    DateTime now, {
    required bool isPersian,
  }) {
    final diff = target.difference(now);
    if (diff.isNegative) {
      final abs = diff.abs();
      if (abs.inDays >= 1) {
        final d = PersianUtils.digits(abs.inDays, isPersian: isPersian);
        return isPersian ? '$d روز تأخیر' : '${abs.inDays}d overdue';
      }
      final h = abs.inHours.clamp(1, 23);
      return PersianUtils.digits(
        isPersian ? '$h ساعت تأخیر' : '${h}h overdue',
        isPersian: isPersian,
      );
    }
    if (diff.inDays >= 1) {
      final d = PersianUtils.digits(diff.inDays, isPersian: isPersian);
      return isPersian ? '$d روز مانده' : '${diff.inDays}d left';
    }
    if (diff.inHours >= 1) {
      final h = PersianUtils.digits(diff.inHours, isPersian: isPersian);
      return isPersian ? '$h ساعت مانده' : '${diff.inHours}h left';
    }
    final m = diff.inMinutes.clamp(1, 59);
    return PersianUtils.digits(
      isPersian ? '$m دقیقه مانده' : '${m}m left',
      isPersian: isPersian,
    );
  }

  static bool isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Returns all DateTime days of the visible Jalali or Gregorian calendar month.
  static List<DateTime> monthDays(DateTime anchor, {required bool useJalali}) {
    if (useJalali) {
      final j = Jalali.fromDateTime(anchor);
      final len = j.monthLength;
      return List.generate(
        len,
        (idx) => Jalali(j.year, j.month, idx + 1).toDateTime(),
      );
    }
    final nextMonth = anchor.month == 12
        ? DateTime(anchor.year + 1, 1, 1)
        : DateTime(anchor.year, anchor.month + 1, 1);
    final len = nextMonth.subtract(const Duration(days: 1)).day;
    return List.generate(
      len,
      (idx) => DateTime(anchor.year, anchor.month, idx + 1),
    );
  }

  static DateTime addMonths(
    DateTime anchor,
    int delta, {
    required bool useJalali,
  }) {
    if (useJalali) {
      final j = Jalali.fromDateTime(anchor);
      final totalMonths = j.year * 12 + (j.month - 1) + delta;
      final newYear = totalMonths ~/ 12;
      final newMonth = (totalMonths % 12) + 1;
      final target = Jalali(newYear, newMonth, 1);
      final day = j.day.clamp(1, target.monthLength);
      return Jalali(newYear, newMonth, day).toDateTime();
    }
    final targetMonth = anchor.month + delta;
    final base = DateTime(anchor.year, targetMonth, 1);
    final nextM = DateTime(base.year, base.month + 1, 1);
    final maxDay = nextM.subtract(const Duration(days: 1)).day;
    return DateTime(base.year, base.month, anchor.day.clamp(1, maxDay));
  }
}
