class PollingUnit {
  const PollingUnit({
    required this.id,
    required this.name,
    required this.puCode,
    required this.registrationAreaId,
    required this.wardId,
  });

  final int id;
  final String name;
  final String puCode;
  final int registrationAreaId;
  final int wardId;

  String get displayName => puCode.isEmpty ? name : '$puCode - $name';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'pu_code': puCode,
    'registration_area_id': registrationAreaId,
    'ward_id': wardId,
  };

  factory PollingUnit.fromJson(Map<String, dynamic> json) {
    return PollingUnit(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      puCode: json['pu_code']?.toString() ?? '',
      registrationAreaId:
          int.tryParse(json['registration_area_id']?.toString() ?? '') ?? 0,
      wardId: int.tryParse(json['ward_id']?.toString() ?? '') ?? 0,
    );
  }
}
