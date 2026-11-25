class AppElection {
  const AppElection({
    required this.id,
    required this.name,
    required this.type,
    required this.electionDate,
    required this.status,
    this.electionId,
    this.electionCycleIds = const [],
  });

  final int id;
  final String name;
  final String type;
  final DateTime? electionDate;
  final String status;
  final int? electionId;
  final List<int> electionCycleIds;

  bool get isOpen => status.trim().toLowerCase() == 'open';

  bool get isActive {
    final normalizedStatus = status.trim().toLowerCase();
    return normalizedStatus == 'active' || normalizedStatus == 'open';
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'election_date': electionDate?.toIso8601String(),
    'status': status,
    if (electionId != null) 'election_id': electionId,
    if (electionCycleIds.isNotEmpty) 'election_cycle_ids': electionCycleIds,
  };

  factory AppElection.fromJson(Map<String, dynamic> json) {
    final nestedElection = json['election'];
    final nestedElectionId = nestedElection is Map
        ? nestedElection['id']
        : nestedElection;
    final rawCycleIds = json['election_cycle_ids'];
    return AppElection(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      name: json['name']?.toString() ?? '',
      type: json['type']?.toString() ?? json['cycle_type']?.toString() ?? '',
      electionDate: DateTime.tryParse(
        json['election_date']?.toString() ??
            json['polling_date']?.toString() ??
            '',
      ),
      status: json['status']?.toString() ?? '',
      electionId: int.tryParse(
        json['election_id']?.toString() ?? nestedElectionId?.toString() ?? '',
      ),
      electionCycleIds: rawCycleIds is List
          ? rawCycleIds
                .map((value) => int.tryParse(value.toString()))
                .whereType<int>()
                .toList()
          : const [],
    );
  }
}
