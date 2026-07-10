class LocationOption {
  const LocationOption({required this.id, required this.name, this.lgaId});

  final int id;
  final String name;
  final int? lgaId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    if (lgaId != null) 'lga_id': lgaId,
  };

  factory LocationOption.fromJson(Map<String, dynamic> json) {
    return LocationOption(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      lgaId: int.tryParse(json['lga_id']?.toString() ?? ''),
    );
  }
}
