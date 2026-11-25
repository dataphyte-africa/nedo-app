import '../../../core/utils/app_date_time.dart';

class DashboardData {
  const DashboardData({
    required this.contributor,
    this.observationArea,
    required this.stats,
    required this.recentSubmissions,
  });

  final DashboardContributor contributor;
  final DashboardObservationArea? observationArea;
  final DashboardStats stats;
  final List<DashboardSubmission> recentSubmissions;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    return DashboardData(
      contributor: DashboardContributor.fromJson(
        Map<String, dynamic>.from(json['contributor'] as Map? ?? const {}),
      ),
      observationArea: json['observation_area'] is Map
          ? DashboardObservationArea.fromJson(
              Map<String, dynamic>.from(json['observation_area'] as Map),
            )
          : null,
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

class DashboardObservationArea {
  const DashboardObservationArea({
    required this.level,
    required this.id,
    required this.name,
    required this.state,
    required this.stateId,
    required this.lga,
    required this.lgaId,
    required this.registrationArea,
    required this.registrationAreaId,
  });

  final String level;
  final int id;
  final String name;
  final String state;
  final int? stateId;
  final String lga;
  final int? lgaId;
  final String registrationArea;
  final int? registrationAreaId;

  factory DashboardObservationArea.fromJson(Map<String, dynamic> json) {
    return DashboardObservationArea(
      level: json['level']?.toString() ?? '',
      id: _intValue(json['id']),
      name: json['name']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      stateId: _nullableInt(json['state_id']),
      lga: json['lga']?.toString() ?? '',
      lgaId: _nullableInt(json['lga_id']),
      registrationArea: json['registration_area']?.toString() ?? '',
      registrationAreaId: _nullableInt(json['registration_area_id']),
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
    required this.pollingUnit,
    this.profileImageUrl,
  });

  final String name;
  final String email;
  final String phoneNumber;
  final String gender;
  final String state;
  final String lga;
  final String registrationArea;
  final String pollingUnit;
  final String? profileImageUrl;

  factory DashboardContributor.fromJson(Map<String, dynamic> json) {
    return DashboardContributor(
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      phoneNumber: json['phone_number']?.toString() ?? '',
      gender: json['gender']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      lga: json['lga']?.toString() ?? '',
      registrationArea: json['registration_area']?.toString() ?? '',
      pollingUnit: _locationName(
        json['polling_unit'] ?? json['polling_unit_name'],
      ),
      profileImageUrl: _nullableString(
        json['profile_image_url'] ?? json['profileImageUrl'],
      ),
    );
  }
}

String _locationName(Object? value) {
  if (value is Map) {
    final name = value['name']?.toString() ?? '';
    final code = value['pu_code']?.toString() ?? '';
    if (code.isNotEmpty && name.isNotEmpty) return '$code - $name';
    return name.isNotEmpty ? name : code;
  }
  return value?.toString() ?? '';
}

String? _nullableString(Object? value) {
  final normalized = value?.toString().trim() ?? '';
  return normalized.isEmpty ? null : normalized;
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
    final hasSeparateUpdateIncidentCounts =
        json.containsKey('election_incident_count') ||
        json.containsKey('election_update_count');
    final incidentReportCount = hasSeparateUpdateIncidentCounts
        ? _intValue(json['election_incident_count']) +
              _intValue(json['election_update_count'])
        : _intValue(json['incident_count'] ?? json['incident_report_count']);

    return DashboardStats(
      totalSubmissions: _intValue(json['total_submissions']),
      electionDataCount: _intValue(
        json['election_result_count'] ?? json['election_data_count'],
      ),
      incidentReportCount: incidentReportCount,
    );
  }
}

int _intValue(Object? value) => int.tryParse(value?.toString() ?? '') ?? 0;

int? _nullableInt(Object? value) => int.tryParse(value?.toString() ?? '');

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

  String get displayTitle => switch (normalizedFormType) {
    'election_update' => 'Election Update',
    'election_result' || 'election_data' || 'result' => 'Election Result',
    'election_incident' => 'Election Incident',
    'incident_report' => 'Incident Report',
    'incident' => 'Incident',
    'report' => 'Report',
    _ => 'Submission',
  };

  bool get isElectionResult {
    final normalized = normalizedFormType;
    return normalized == 'result' ||
        normalized == 'election_data' ||
        normalized == 'election_result' ||
        (normalized.contains('election') && normalized.contains('result'));
  }

  bool get isIncidentReport {
    final normalized = normalizedFormType;
    return normalized == 'election_incident' ||
        normalized == 'incident' ||
        normalized == 'incident_report' ||
        normalized == 'report';
  }

  String get normalizedFormType =>
      formType.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  factory DashboardSubmission.fromJson(Map<String, dynamic> json) {
    final election = json['election'];
    return DashboardSubmission(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      formType:
          json['form_type']?.toString() ??
          json['type']?.toString() ??
          json['submission_type']?.toString() ??
          '',
      resultSource: json['result_source']?.toString() ?? '',
      electionName: election is Map
          ? election['name']?.toString() ?? ''
          : json['election_name']?.toString() ?? '',
      category: json['category']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      createdAt: parseApiDateTime(json['created_at']),
    );
  }
}
