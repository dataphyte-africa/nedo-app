import '../../../core/utils/app_date_time.dart';

class ResultSubmission {
  const ResultSubmission({
    required this.id,
    required this.formType,
    required this.resultSource,
    required this.electionName,
    required this.registeredVoters,
    required this.accreditedVoters,
    required this.validVotes,
    required this.rejectedVotes,
    required this.partyVotes,
    required this.createdAt,
    required this.resultSheetUrls,
  });

  final int id;
  final String formType;
  final String resultSource;
  final String electionName;
  final int registeredVoters;
  final int accreditedVoters;
  final int validVotes;
  final int rejectedVotes;
  final List<ResultPartyVote> partyVotes;
  final DateTime? createdAt;
  final List<String> resultSheetUrls;

  factory ResultSubmission.fromJson(Map<String, dynamic> json) {
    final election = json['election'];
    return ResultSubmission(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      formType: json['form_type']?.toString() ?? '',
      resultSource: json['result_source']?.toString() ?? '',
      electionName: election is Map
          ? election['name']?.toString() ?? ''
          : json['election_name']?.toString() ?? '',
      registeredVoters: _intValue(json['registered_voters']),
      accreditedVoters: _intValue(json['accredited_voters']),
      validVotes: _intValue(json['valid_votes']),
      rejectedVotes: _intValue(json['rejected_votes']),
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
