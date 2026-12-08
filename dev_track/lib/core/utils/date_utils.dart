import 'package:intl/intl.dart';

class AppDateUtils {
  AppDateUtils._();

  static String formatDate(DateTime? date, {String pattern = 'MMM d, yyyy'}) {
    if (date == null) return 'Not set';
    return DateFormat(pattern).format(date);
  }

  static String formatDateTime(
    DateTime? date, {
    String datePattern = 'MMM d, yyyy',
    bool use24Hour = false,
  }) {
    if (date == null) return 'Not set';
    final timePattern = use24Hour ? 'HH:mm' : 'h:mm a';
    return DateFormat('$datePattern • $timePattern').format(date);
  }

  static String formatRelative(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final diff = reference.difference(date);

    if (diff.isNegative) {
      final ahead = date.difference(reference);
      if (ahead.inMinutes < 60) return 'In ${ahead.inMinutes}m';
      if (ahead.inHours < 24) return 'In ${ahead.inHours}h';
      if (ahead.inDays == 1) return 'Tomorrow';
      if (ahead.inDays < 7) return 'In ${ahead.inDays}d';
      return formatDate(date);
    }

    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return formatDate(date);
  }

  static String formatDayGroupHeader(DateTime date, {DateTime? now}) {
    final reference = now ?? DateTime.now();
    final today = DateTime(reference.year, reference.month, reference.day);
    final target = DateTime(date.year, date.month, date.day);
    final difference = today.difference(target).inDays;

    if (difference == 0) return 'Today';
    if (difference == 1) return 'Yesterday';
    if (difference > 1 && difference < 7) {
      return DateFormat('EEEE').format(date);
    }
    return DateFormat('MMMM d, yyyy').format(date);
  }

  static bool isOverdue(DateTime? dueDate, {bool isCompleted = false}) {
    if (dueDate == null || isCompleted) return false;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    return dueDate.isBefore(todayStart);
  }

  static int inclusiveDaysBetween(DateTime start, DateTime end) {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final days = e.difference(s).inDays + 1;
    return days < 1 ? 1 : days;
  }
}
