class IncidentSubmission {
  const IncidentSubmission({
    required this.id,
    required this.formType,
    required this.resultSource,
    required this.electionName,
    required this.category,
    required this.description,
    required this.incidenceTime,
    required this.createdAt,
  });

  final int id;
  final String formType;
  final String resultSource;
  final String electionName;
  final String category;
  final String description;
  final String incidenceTime;
  final DateTime? createdAt;

  factory IncidentSubmission.fromJson(Map<String, dynamic> json) {
    final election = json['election'];
    return IncidentSubmission(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      formType: json['form_type']?.toString() ?? '',
      resultSource: json['result_source']?.toString() ?? '',
      electionName: election is Map
          ? election['name']?.toString() ?? ''
          : json['election_name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      incidenceTime: json['incidence_time']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}
