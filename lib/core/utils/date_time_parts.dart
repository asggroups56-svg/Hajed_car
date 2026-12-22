/// Splits a combined date-time value such as `2026-12-20T10:47:47` into its
/// date and time parts so they can be displayed as separate fields.
class DateTimeParts {
  final String date;
  final String time;

  const DateTimeParts({required this.date, this.time = ''});

  bool get hasDate => date.isNotEmpty;
  bool get hasTime => time.isNotEmpty;

  static DateTimeParts split(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return const DateTimeParts(date: '');

    final separatorMatch = RegExp(r'[T\s]').firstMatch(trimmed);
    if (separatorMatch == null) return DateTimeParts(date: trimmed);

    final date = trimmed.substring(0, separatorMatch.start).trim();
    final time = trimmed.substring(separatorMatch.end).trim();
    return DateTimeParts(date: date, time: time);
  }
}
