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

String formatTimeOfDay(int hour, int minute) {
  final displayHour = hour % 12 == 0 ? 12 : hour % 12;
  final period = hour >= 12 ? 'PM' : 'AM';
  return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
}

String formatTimeString(String value) {
  final raw = value.trim();
  if (raw.isEmpty) return value;

  final parsedDate = parseApiDateTime(raw);
  if (parsedDate != null && raw.contains(RegExp(r'[-T/]'))) {
    final adjusted = toGmtPlusOne(parsedDate);
    return formatTimeOfDay(adjusted.hour, adjusted.minute);
  }

  final match = RegExp(r'^(\d{1,2}):(\d{2})\s*([aApP][mM])?$').firstMatch(raw);
  if (match == null) return value;

  var hour = int.tryParse(match.group(1)!) ?? 0;
  final minute = int.tryParse(match.group(2)!) ?? 0;
  final period = match.group(3)?.toUpperCase();
  if (period == 'PM' && hour < 12) hour += 12;
  if (period == 'AM' && hour == 12) hour = 0;
  return formatTimeOfDay(hour, minute);
}
