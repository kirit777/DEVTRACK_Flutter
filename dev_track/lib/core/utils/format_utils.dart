class AppFormatUtils {
  AppFormatUtils._();

  static String formatDurationMinutes(int minutes) {
    if (minutes <= 0) return '0m';
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;
    if (hours == 0) return '${remainingMinutes}m';
    if (remainingMinutes == 0) return '${hours}h';
    return '${hours}h ${remainingMinutes}m';
  }

  static String formatPercentage(double value) {
    final clamped = value.clamp(0.0, 100.0);
    if (clamped == clamped.roundToDouble()) {
      return '${clamped.toInt()}%';
    }
    return '${clamped.toStringAsFixed(1)}%';
  }

  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  static String shortId(String uuid) {
    if (uuid.length <= 8) return uuid.toUpperCase();
    return uuid.substring(0, 8).toUpperCase();
  }
}
