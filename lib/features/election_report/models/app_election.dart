class AppElection {
  const AppElection({
    required this.id,
    required this.name,
    required this.type,
    required this.electionDate,
    required this.status,
  });

  final int id;
  final String name;
  final String type;
  final DateTime? electionDate;
  final String status;

  bool get isActive => status.trim().toLowerCase() == 'active';

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'election_date': electionDate?.toIso8601String(),
    'status': status,
  };

  factory AppElection.fromJson(Map<String, dynamic> json) {
    return AppElection(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? '',
      electionDate: DateTime.tryParse(json['election_date']?.toString() ?? ''),
      status: json['status']?.toString() ?? '',
    );
  }
}
