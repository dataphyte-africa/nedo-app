class Party {
  const Party({required this.id, required this.name, required this.acronym});

  final int id;
  final String name;
  final String acronym;

  String get displayName => acronym.isEmpty ? name : '$acronym - $name';

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'acronym': acronym};

  factory Party.fromJson(Map<String, dynamic> json) {
    return Party(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      acronym: json['acronym']?.toString() ?? '',
    );
  }
}
