const gmtPlusOneOffset = Duration(hours: 1);

DateTime? parseApiDateTime(Object? value) {
  final raw = value?.toString().trim() ?? '';
  if (raw.isEmpty) return null;
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return null;

  final hasTimezone = RegExp(
    r'(Z|[+-]\d{2}:?\d{2})$',
    caseSensitive: false,
  ).hasMatch(raw);
  if (hasTimezone) return parsed.toUtc();

  return DateTime.utc(
    parsed.year,
    parsed.month,
    parsed.day,
    parsed.hour,
    parsed.minute,
    parsed.second,
    parsed.millisecond,
    parsed.microsecond,
  );
}

DateTime toGmtPlusOne(DateTime value) => value.toUtc().add(gmtPlusOneOffset);

String formatGmtPlusOne(DateTime value, {bool twelveHour = true}) {
  final adjusted = toGmtPlusOne(value);
  final minute = adjusted.minute.toString().padLeft(2, '0');
  if (!twelveHour) {
    final hour = adjusted.hour.toString().padLeft(2, '0');
    final day = adjusted.day.toString().padLeft(2, '0');
    final month = adjusted.month.toString().padLeft(2, '0');
    return '$day/$month/${adjusted.year} $hour:$minute';
  }
  final hour = adjusted.hour % 12 == 0 ? 12 : adjusted.hour % 12;
  final period = adjusted.hour >= 12 ? 'PM' : 'AM';
  return '${adjusted.day}/${adjusted.month}/${adjusted.year} $hour:$minute $period';
}
