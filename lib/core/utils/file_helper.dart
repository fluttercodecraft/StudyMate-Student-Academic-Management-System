/// File and string formatting helpers.
class FileHelper {
  FileHelper._();

  /// Formats bytes as "850 B", "12.4 KB", or "2.1 MB".
  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  /// Returns the uppercase first character of [name], or [fallback].
  static String firstInitial(String name, {String fallback = '?'}) {
    final trimmed = name.trim();
    return trimmed.isEmpty ? fallback : trimmed[0].toUpperCase();
  }
}

