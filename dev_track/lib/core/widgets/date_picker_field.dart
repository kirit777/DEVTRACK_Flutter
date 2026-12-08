import 'package:flutter/material.dart';
import 'package:dev_track/core/constants/app_constants.dart';
import 'package:dev_track/core/theme/app_theme.dart';
import 'package:dev_track/core/utils/date_utils.dart';

class DatePickerField extends StatelessWidget {
  const DatePickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.dateFormat = 'MMM d, yyyy',
    this.firstDate,
    this.lastDate,
    this.placeholder = 'Select date',
  });

  final String label;
  final DateTime? value;
  final ValueChanged<DateTime?> onChanged;
  final String dateFormat;
  final DateTime? firstDate;
  final DateTime? lastDate;
  final String placeholder;

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final initial = value ?? now;
    final minDate = firstDate ?? DateTime(2000);
    final maxDate = lastDate ?? DateTime(2100);

    final clampedInitial = initial.isBefore(minDate)
        ? minDate
        : (initial.isAfter(maxDate) ? maxDate : initial);

    final picked = await showDatePicker(
      context: context,
      initialDate: clampedInitial,
      firstDate: minDate,
      lastDate: maxDate,
    );
    if (picked != null) {
      onChanged(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.textTheme.labelMedium),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _pickDate(context),
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: AppConstants.spaceSm),
            decoration: BoxDecoration(
              color: colors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppConstants.radiusMd),
              border: Border.all(color: colors.border, width: 1),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 16,
                  color: value != null ? colors.accent : colors.textMuted,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    value != null
                        ? AppDateUtils.formatDate(value, pattern: dateFormat)
                        : placeholder,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: value != null ? colors.textPrimary : colors.textMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (value != null)
                  IconButton(
                    tooltip: 'Clear date',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    icon: Icon(
                      Icons.close_rounded,
                      size: 16,
                      color: colors.textMuted,
                    ),
                    onPressed: () => onChanged(null),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
