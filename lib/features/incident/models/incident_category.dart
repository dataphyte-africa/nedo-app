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

/// Removes repeated API categories while preserving the server's first entry
/// and original ordering. Labels are compared case-insensitively so variants
/// such as `Others` and ` others ` are treated as the same dropdown option.
List<IncidentCategory> deduplicateIncidentCategories(
  Iterable<IncidentCategory> categories,
) {
  final seenValues = <String>{};
  final seenLabels = <String>{};
  final uniqueCategories = <IncidentCategory>[];

  for (final category in categories) {
    final valueKey = category.value.trim().toLowerCase();
    final labelKey = category.label.trim().toLowerCase();
    if (valueKey.isEmpty || labelKey.isEmpty) {
      continue;
    }
    if (seenValues.contains(valueKey) || seenLabels.contains(labelKey)) {
      continue;
    }

    seenValues.add(valueKey);
    seenLabels.add(labelKey);
    uniqueCategories.add(category);
  }

  return uniqueCategories;
}
