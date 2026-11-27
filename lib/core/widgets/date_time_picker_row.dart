import 'package:flutter/material.dart';
import 'package:shamsi_date/shamsi_date.dart' hide DateFormatter;
import '../l10n/app_strings.dart';
import '../theme/app_colors.dart';
import '../theme/app_radius.dart';
import '../theme/app_spacing.dart';
import '../utils/date_formatter.dart';
import '../utils/persian_utils.dart';

/// Opens either a custom Jalali (Shamsi) calendar dialog or Material Gregorian picker
/// followed optionally by TimePicker, preserving user's calendar preference.
Future<DateTime?> showCampusDateTimePicker({
  required BuildContext context,
  required DateTime initialDateTime,
  required bool useJalali,
  required bool isPersian,
  DateTime? firstDate,
  DateTime? lastDate,
  bool includeTime = true,
}) async {
  DateTime? pickedDate;
  if (useJalali) {
    pickedDate = await showDialog<DateTime>(
      context: context,
      builder: (ctx) => _JalaliDatePickerDialog(
        initialDate: initialDateTime,
        firstDate: firstDate ?? DateTime(2020, 1, 1),
        lastDate: lastDate ?? DateTime(2035, 12, 31),
        isPersian: isPersian,
      ),
    );
  } else {
    pickedDate = await showDatePicker(
      context: context,
      initialDate: initialDateTime,
      firstDate: firstDate ?? DateTime(2020, 1, 1),
      lastDate: lastDate ?? DateTime(2035, 12, 31),
    );
  }
  if (pickedDate == null || !context.mounted) return null;
  if (!includeTime) {
    return DateTime(pickedDate.year, pickedDate.month, pickedDate.day);
  }

  final pickedTime = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initialDateTime),
  );
  if (pickedTime == null) {
    return DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      initialDateTime.hour,
      initialDateTime.minute,
    );
  }
  return DateTime(
    pickedDate.year,
    pickedDate.month,
    pickedDate.day,
    pickedTime.hour,
    pickedTime.minute,
  );
}

class _JalaliDatePickerDialog extends StatefulWidget {
  const _JalaliDatePickerDialog({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.isPersian,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final bool isPersian;

  @override
  State<_JalaliDatePickerDialog> createState() => _JalaliDatePickerDialogState();
}

class _JalaliDatePickerDialogState extends State<_JalaliDatePickerDialog> {
  late Jalali _cursorMonth;
  late Jalali _selected;

  @override
  void initState() {
    super.initState();
    _selected = Jalali.fromDateTime(widget.initialDate);
    _cursorMonth = Jalali(_selected.year, _selected.month, 1);
  }

  void _shiftMonth(int delta) {
    final total = _cursorMonth.year * 12 + (_cursorMonth.month - 1) + delta;
    final y = total ~/ 12;
    final m = (total % 12) + 1;
    setState(() => _cursorMonth = Jalali(y, m, 1));
  }

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final strings = AppStrings.of(context);
    final firstJ = Jalali.fromDateTime(widget.firstDate);
    final lastJ = Jalali.fromDateTime(widget.lastDate);
    final daysInMonth = _cursorMonth.monthLength;
    // Saturday=0 offset for Iranian week grid: Sat(6)->0, Sun(7)->1, Mon(1)->2 ... Fri(5)->6
    final firstWeekday = _cursorMonth.toDateTime().weekday;
    final leadingBlanks = (firstWeekday - DateTime.saturday) % 7;

    final monthName = widget.isPersian
        ? DateFormatter.jalaliMonthsFa[_cursorMonth.month - 1]
        : DateFormatter.jalaliMonthsEn[_cursorMonth.month - 1];

    return AlertDialog(
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      title: Row(
        children: [
          Expanded(
            child: Text(
              PersianUtils.digits(
                '$monthName ${_cursorMonth.year}',
                isPersian: widget.isPersian,
              ),
              style: context.tt.titleMedium,
            ),
          ),
          IconButton(
            onPressed: () => _shiftMonth(-1),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          IconButton(
            onPressed: () => _shiftMonth(1),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
      content: SizedBox(
        width: 310,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: DateFormatter.orderedWeekdays(DateTime.saturday).map((wd) {
                return Expanded(
                  child: Center(
                    child: Text(
                      DateFormatter.weekdayName(
                        wd,
                        isPersian: widget.isPersian,
                        short: true,
                      ),
                      style: context.tt.labelMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: AppSpacing.xs),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: leadingBlanks + daysInMonth,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemBuilder: (ctx, index) {
                if (index < leadingBlanks) return const SizedBox.shrink();
                final dayNum = index - leadingBlanks + 1;
                final current = Jalali(_cursorMonth.year, _cursorMonth.month, dayNum);
                final dt = current.toDateTime();
                final disabled = current.compareTo(firstJ) < 0 ||
                    current.compareTo(lastJ) > 0;
                final isSelected = current.year == _selected.year &&
                    current.month == _selected.month &&
                    current.day == _selected.day;
                final isToday = DateFormatter.isSameDay(dt, DateTime.now());

                return InkWell(
                  onTap: disabled ? null : () => setState(() => _selected = current),
                  borderRadius: BorderRadius.circular(AppRadius.full),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? cs.primary
                          : (isToday ? cs.primaryContainer : Colors.transparent),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      PersianUtils.digits(dayNum, isPersian: widget.isPersian),
                      style: context.tt.bodyMedium?.copyWith(
                        color: isSelected
                            ? cs.onPrimary
                            : (disabled
                                ? cs.onSurface.withValues(alpha: 0.3)
                                : cs.onSurface),
                        fontWeight:
                            isSelected || isToday ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selected.toDateTime()),
          child: Text(strings.confirm),
        ),
      ],
    );
  }
}

/// Reusable clickable date/time field matching CampusLife InputDecoration style.
class DateTimePickerTile extends StatelessWidget {
  const DateTimePickerTile({
    super.key,
    required this.label,
    required this.value,
    required this.useJalali,
    required this.isPersian,
    required this.onTap,
    this.includeTime = true,
  });

  final String label;
  final DateTime value;
  final bool useJalali;
  final bool isPersian;
  final VoidCallback onTap;
  final bool includeTime;

  @override
  Widget build(BuildContext context) {
    final cs = context.cs;
    final formatted = includeTime
        ? DateFormatter.formatDateTime(
            value,
            useJalali: useJalali,
            isPersian: isPersian,
          )
        : DateFormatter.formatDate(
            value,
            useJalali: useJalali,
            isPersian: isPersian,
          );

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.input,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(
            Icons.calendar_today_rounded,
            size: 18,
            color: cs.primary,
          ),
        ),
        child: Text(
          formatted,
          style: context.tt.bodyLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
