class CoordinatorObserver {
  const CoordinatorObserver({
    required this.id,
    required this.name,
    required this.profileImageUrl,
    required this.contributionsCount,
    required this.registrationAreaId,
    required this.registrationArea,
    this.email = '',
    this.phone = '',
    this.state = '',
    this.stateId,
    this.lga = '',
    this.lgaId,
    this.lastActiveAt,
    this.lastSubmissionAt,
    this.stats,
  });

  final int id;
  final String name;
  final String? profileImageUrl;
  final int contributionsCount;
  final int? registrationAreaId;
  final String registrationArea;
  final String email;
  final String phone;
  final String state;
  final int? stateId;
  final String lga;
  final int? lgaId;
  final DateTime? lastActiveAt;
  final DateTime? lastSubmissionAt;
  final CoordinatorObserverStats? stats;

  factory CoordinatorObserver.fromJson(Map<String, dynamic> json) {
    return CoordinatorObserver(
      id: _intValue(json['id']) ?? 0,
      name: json['name']?.toString().trim() ?? '',
      profileImageUrl: _stringValue(json['profile_image_url']),
      contributionsCount: _intValue(json['contributions_count']) ?? 0,
      registrationAreaId: _intValue(json['registration_area_id']),
      registrationArea: json['registration_area']?.toString().trim() ?? '',
      email: json['email']?.toString().trim() ?? '',
      phone: json['phone_number']?.toString().trim() ?? '',
      state: json['state']?.toString().trim() ?? '',
      stateId: _intValue(json['state_id']),
      lga: json['lga']?.toString().trim() ?? '',
      lgaId: _intValue(json['lga_id']),
      lastActiveAt: _dateTimeValue(json['last_active_at']),
      lastSubmissionAt: _dateTimeValue(json['last_submission_at']),
      stats: json['stats'] is Map
          ? CoordinatorObserverStats.fromJson(
              Map<String, dynamic>.from(json['stats'] as Map),
            )
          : null,
    );
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }

  static String? _stringValue(Object? value) {
    final normalized = value?.toString().trim() ?? '';
    return normalized.isEmpty ? null : normalized;
  }

  static DateTime? _dateTimeValue(Object? value) {
    final raw = value?.toString().trim() ?? '';
    return raw.isEmpty ? null : DateTime.tryParse(raw);
  }
}

class CoordinatorObserverStats {
  const CoordinatorObserverStats({
    required this.totalSubmissions,
    required this.electionUpdateSubmissions,
    required this.electionUpdatePhasesWithSubmissions,
    required this.electionUpdateTotalPhases,
    required this.results,
    required this.incidents,
  });

  final int totalSubmissions;
  final int electionUpdateSubmissions;
  final int electionUpdatePhasesWithSubmissions;
  final int electionUpdateTotalPhases;
  final int results;
  final int incidents;

  factory CoordinatorObserverStats.fromJson(Map<String, dynamic> json) {
    final updates = json['election_updates'] is Map
        ? Map<String, dynamic>.from(json['election_updates'] as Map)
        : <String, dynamic>{};
    return CoordinatorObserverStats(
      totalSubmissions: _intValue(json['total_submissions']) ?? 0,
      electionUpdateSubmissions: _intValue(updates['submissions']) ?? 0,
      electionUpdatePhasesWithSubmissions:
          _intValue(updates['phases_with_submissions']) ?? 0,
      electionUpdateTotalPhases: _intValue(updates['total_phases']) ?? 0,
      results: _intValue(json['results']) ?? 0,
      incidents: _intValue(json['incidents']) ?? 0,
    );
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}

class CoordinatorObserverPage {
  const CoordinatorObserverPage({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<CoordinatorObserver> items;
  final int currentPage;
  final int lastPage;
  final int total;

  bool get hasNextPage => currentPage < lastPage;

  factory CoordinatorObserverPage.fromJson(Object? response) {
    final root = response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
    final rawItems = root['data'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (item) => CoordinatorObserver.fromJson(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList()
        : <CoordinatorObserver>[];
    final meta = root['meta'] is Map
        ? Map<String, dynamic>.from(root['meta'] as Map)
        : <String, dynamic>{};

    return CoordinatorObserverPage(
      items: items,
      currentPage: _intValue(meta['current_page']) ?? 1,
      lastPage: _intValue(meta['last_page']) ?? 1,
      total: _intValue(meta['total']) ?? items.length,
    );
  }

  CoordinatorObserverPage append(CoordinatorObserverPage next) {
    return CoordinatorObserverPage(
      items: [...items, ...next.items],
      currentPage: next.currentPage,
      lastPage: next.lastPage,
      total: next.total,
    );
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}

class CoordinatorSummary {
  const CoordinatorSummary({
    required this.stateId,
    required this.stateName,
    required this.observers,
    required this.submissions,
    required this.registrationAreasCovered,
  });

  final int? stateId;
  final String stateName;
  final int observers;
  final int submissions;
  final int registrationAreasCovered;

  factory CoordinatorSummary.fromJson(Object? response) {
    final root = response is Map
        ? Map<String, dynamic>.from(response)
        : <String, dynamic>{};
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : root;
    final state = data['state'] is Map
        ? Map<String, dynamic>.from(data['state'] as Map)
        : <String, dynamic>{};
    return CoordinatorSummary(
      stateId: _intValue(state['id']),
      stateName: state['name']?.toString().trim() ?? '',
      observers: _intValue(data['observers']) ?? 0,
      submissions: _intValue(data['submissions']) ?? 0,
      registrationAreasCovered:
          _intValue(data['registration_areas_covered']) ?? 0,
    );
  }

  static int? _intValue(Object? value) {
    if (value is int) return value;
    return int.tryParse(value?.toString() ?? '');
  }
}
