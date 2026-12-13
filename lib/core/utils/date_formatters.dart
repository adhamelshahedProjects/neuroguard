/// Deterministic, zero-dependency clinical timestamp formatters.
class DateFormatters {
  const DateFormatters._();

  static const List<String> _months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static String _two(int v) => v.toString().padLeft(2, '0');

  /// Example: `Dec 13, 2026 · 16:42`
  static String clinicalTimestamp(DateTime dt) {
    final local = dt.toLocal();
    final m = _months[local.month - 1];
    return '$m ${local.day}, ${local.year} · ${_two(local.hour)}:${_two(local.minute)}';
  }

  /// Example: `2026-12-13 16:42:09`
  static String reportTimestamp(DateTime dt) {
    final local = dt.toLocal();
    return '${local.year}-${_two(local.month)}-${_two(local.day)} '
        '${_two(local.hour)}:${_two(local.minute)}:${_two(local.second)}';
  }

  /// Example: `20261213_164209`
  static String fileTimestamp(DateTime dt) {
    final local = dt.toLocal();
    return '${local.year}${_two(local.month)}${_two(local.day)}_'
        '${_two(local.hour)}${_two(local.minute)}${_two(local.second)}';
  }

  /// Relative summary for scan history cards.
  static String shortDate(DateTime dt) {
    final local = dt.toLocal();
    final now = DateTime.now();
    if (local.year == now.year &&
        local.month == now.month &&
        local.day == now.day) {
      return 'Today, ${_two(local.hour)}:${_two(local.minute)}';
    }
    return '${_months[local.month - 1]} ${local.day}, ${_two(local.hour)}:${_two(local.minute)}';
  }

  /// Sanitizes a filename stem for cross-platform report exports.
  static String sanitizeStem(String fileName) {
    final dot = fileName.lastIndexOf('.');
    final stem = dot > 0 ? fileName.substring(0, dot) : fileName;
    final cleaned = stem.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_').trim();
    if (cleaned.isEmpty) return 'mri_scan';
    return cleaned.length > 36 ? cleaned.substring(0, 36) : cleaned;
  }
}
