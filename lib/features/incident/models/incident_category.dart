class IncidentCategory {
  const IncidentCategory({
    required this.value,
    required this.label,
    required this.type,
  });

  final String value;
  final String label;
  final String type;

  Map<String, dynamic> toJson() => {
    'value': value,
    'label': label,
    'type': type,
  };

  factory IncidentCategory.fromJson(Map<String, dynamic> json) {
    return IncidentCategory(
      value: json['value']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
    );
  }
}

/// Removes repeated API categories within each report type while preserving
/// the server's first entry and original ordering. Labels are compared
/// case-insensitively so variants such as `Others` and ` others ` are treated
/// as the same dropdown option for that report type.
List<IncidentCategory> deduplicateIncidentCategories(
  Iterable<IncidentCategory> categories,
) {
  final seenValues = <String>{};
  final seenLabels = <String>{};
  final uniqueCategories = <IncidentCategory>[];

  for (final category in categories) {
    final typeKey = category.type.trim().toLowerCase();
    final normalizedValue = category.value.trim().toLowerCase();
    final normalizedLabel = category.label.trim().toLowerCase();
    if (normalizedValue.isEmpty || normalizedLabel.isEmpty) {
      continue;
    }
    final valueKey = '$typeKey:$normalizedValue';
    final labelKey = '$typeKey:$normalizedLabel';
    if (seenValues.contains(valueKey) || seenLabels.contains(labelKey)) {
      continue;
    }

    seenValues.add(valueKey);
    seenLabels.add(labelKey);
    uniqueCategories.add(category);
  }

  return uniqueCategories;
}
