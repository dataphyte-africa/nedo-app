import '../../../core/utils/app_date_time.dart';

class ResultSubmission {
  const ResultSubmission({
    required this.id,
    required this.formType,
    required this.resultSource,
    required this.electionName,
    required this.electionCycle,
    required this.locationName,
    required this.locationLevel,
    required this.state,
    required this.lga,
    required this.registeredVoters,
    required this.accreditedVoters,
    required this.validVotes,
    required this.rejectedVotes,
    required this.totalVotes,
    required this.partyVotes,
    required this.createdAt,
    required this.resultSheetUrls,
  });

  final int id;
  final String formType;
  final String resultSource;
  final String electionName;
  final String electionCycle;
  final String locationName;
  final String locationLevel;
  final String state;
  final String lga;
  final int registeredVoters;
  final int accreditedVoters;
  final int validVotes;
  final int rejectedVotes;
  final int totalVotes;
  final List<ResultPartyVote> partyVotes;
  final DateTime? createdAt;
  final List<String> resultSheetUrls;

  factory ResultSubmission.fromJson(Map<String, dynamic> json) {
    final election = json['election'];
    final cycle = json['election_cycle'] ?? json['cycle'];
    final location = json['location'];
    final resultSource = json['result_source']?.toString() ?? '';
    final validVotes = _intValue(json['valid_votes']);
    final rejectedVotes = _intValue(json['rejected_votes']);
    return ResultSubmission(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      formType: json['form_type']?.toString() ?? '',
      resultSource: resultSource,
      electionName: election is Map
          ? election['name']?.toString() ?? ''
          : json['election_name']?.toString() ?? '',
      electionCycle: cycle is Map
          ? cycle['name']?.toString() ?? ''
          : json['election_cycle_name']?.toString() ??
                json['cycle_name']?.toString() ??
                '',
      locationName: _locationName(json, location, resultSource),
      locationLevel: _locationLevel(json, location, resultSource),
      state:
          _nestedLocationName(location, 'state') ??
          json['state']?.toString() ??
          '',
      lga:
          _nestedLocationName(location, 'lga') ?? json['lga']?.toString() ?? '',
      registeredVoters: _intValue(json['registered_voters']),
      accreditedVoters: _intValue(json['accredited_voters']),
      validVotes: validVotes,
      rejectedVotes: rejectedVotes,
      totalVotes: _intValue(json['total_votes'] ?? validVotes + rejectedVotes),
      partyVotes: _partyVotes(
        json['party_votes'] ?? (json['payload'] as Map?)?['party_votes'],
      ),
      createdAt: parseApiDateTime(json['created_at']),
      resultSheetUrls: _mediaUrls(
        json['result_sheets'] ??
            (json['payload'] as Map?)?['result_sheets'] ??
            json['result_sheet'],
      ),
    );
  }

  static int _intValue(Object? value) {
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static List<ResultPartyVote> _partyVotes(Object? value) {
    if (value is Map) {
      return value.entries
          .map(
            (entry) => ResultPartyVote(
              party: entry.key.toString(),
              votes: _intValue(entry.value),
            ),
          )
          .where((item) => item.party.isNotEmpty)
          .toList();
    }
    if (value is! List) return const [];
    return value
        .whereType<Map>()
        .map(
          (item) => ResultPartyVote.fromJson(Map<String, dynamic>.from(item)),
        )
        .where((item) => item.party.isNotEmpty)
        .toList();
  }

  static List<String> _mediaUrls(Object? value) {
    if (value is! List) return const [];
    return value
        .map((item) {
          if (item is String) return item.trim();
          if (item is Map) {
            return (item['url'] ?? item['path'] ?? item['file_url'])
                    ?.toString()
                    .trim() ??
                '';
          }
          return '';
        })
        .where((url) => url.isNotEmpty)
        .toList(growable: false);
  }
}

String _locationName(
  Map<String, dynamic> json,
  Object? location,
  String resultSource,
) {
  if (location is Map) {
    final key = resultSource == 'registration_area'
        ? 'registration_area'
        : 'polling_unit';
    final value = location[key] ?? location['name'];
    if (value != null && value.toString().trim().isNotEmpty) {
      return _nestedName(value);
    }
  }
  return json['location_name']?.toString().trim() ?? '';
}

String _locationLevel(
  Map<String, dynamic> json,
  Object? location,
  String resultSource,
) {
  final value = json['location_level']?.toString().trim();
  if (value != null && value.isNotEmpty) return value;
  if (resultSource == 'registration_area') return 'Registration Area';
  if (resultSource == 'polling_unit') return 'Polling Unit';
  if (location is Map && location['registration_area'] != null) {
    return 'Registration Area';
  }
  return 'Polling Unit';
}

String? _nestedLocationName(Object? location, String key) {
  if (location is! Map) return null;
  final value = location[key];
  if (value == null) return null;
  final name = _nestedName(value).trim();
  return name.isEmpty ? null : name;
}

String _nestedName(Object? value) {
  if (value is Map) {
    return (value['name'] ?? value['label'] ?? value['title'] ?? '')
        .toString()
        .trim();
  }
  return value.toString().trim();
}

class ResultPartyVote {
  const ResultPartyVote({required this.party, required this.votes});

  final String party;
  final int votes;

  factory ResultPartyVote.fromJson(Map<String, dynamic> json) {
    final party = json['party'];
    final nestedParty = party is Map ? party : null;
    return ResultPartyVote(
      party:
          nestedParty?['acronym']?.toString() ??
          nestedParty?['name']?.toString() ??
          json['party_acronym']?.toString() ??
          json['party_name']?.toString() ??
          json['party']?.toString() ??
          '',
      votes: int.tryParse(json['votes']?.toString() ?? '') ?? 0,
    );
  }
}
