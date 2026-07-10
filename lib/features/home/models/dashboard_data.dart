class DashboardData {
  const DashboardData({
    required this.contributor,
    required this.stats,
    required this.recentSubmissions,
  });

  final DashboardContributor contributor;
  final DashboardStats stats;
  final List<DashboardSubmission> recentSubmissions;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      contributor: DashboardContributor.fromJson(
        Map<String, dynamic>.from(json['contributor'] as Map? ?? const {}),
      ),
      stats: DashboardStats.fromJson(
        Map<String, dynamic>.from(json['stats'] as Map? ?? const {}),
      ),
      recentSubmissions: (json['recent_submissions'] as List? ?? const [])
          .whereType<Map>()
          .map(
            (item) =>
                DashboardSubmission.fromJson(Map<String, dynamic>.from(item)),
          )
          .toList(),
    );
  }
}

class DashboardContributor {
  const DashboardContributor({
    required this.name,
    required this.email,
    required this.phoneNumber,
    required this.gender,
    required this.state,
    required this.lga,
    required this.registrationArea,
  });

  final String name;
  final String email;
  final String phoneNumber;
  final String gender;
  final String state;
  final String lga;
  final String registrationArea;

  factory DashboardContributor.fromJson(Map<String, dynamic> json) {
    return DashboardContributor(
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      lga: json['lga']?.toString() ?? '',
      registrationArea: json['registration_area']?.toString() ?? '',
    );
  }
}

class DashboardStats {
  const DashboardStats({
    required this.totalSubmissions,
    required this.electionDataCount,
    required this.incidentReportCount,
  });

  final int totalSubmissions;
  final int electionDataCount;
  final int incidentReportCount;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalSubmissions:
          int.tryParse(json['total_submissions']?.toString() ?? '') ?? 0,
      electionDataCount:
          int.tryParse(json['election_data_count']?.toString() ?? '') ?? 0,
      incidentReportCount:
          int.tryParse(json['incident_report_count']?.toString() ?? '') ?? 0,
    );
  }
}

class DashboardSubmission {
  const DashboardSubmission({
    required this.id,
    required this.formType,
    required this.resultSource,
    required this.electionName,
    required this.category,
    required this.description,
    required this.createdAt,
  });

  final int id;
  final String formType;
  final String resultSource;
  final String electionName;
  final String category;
  final String description;
  final DateTime? createdAt;

  factory DashboardSubmission.fromJson(Map<String, dynamic> json) {
    final election = json['election'];
    return DashboardSubmission(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      formType: json['form_type']?.toString() ?? '',
      resultSource: json['result_source']?.toString() ?? '',
      electionName: election is Map
          ? election['name']?.toString() ?? ''
          : json['election_name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }
}
