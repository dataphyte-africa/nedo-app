import '../../../core/utils/app_date_time.dart';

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
    required this.mediaUrls,
  });

  final int id;
  final String formType;
  final String resultSource;
  final String electionName;
  final String category;
  final String description;
  final String incidenceTime;
  final DateTime? createdAt;
  final List<String> mediaUrls;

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
      createdAt: parseApiDateTime(json['created_at']),
      mediaUrls: _mediaUrls(
        json['incidence_media'] ?? json['incident_media'] ?? json['media'],
      ),
    );
  }
}

List<String> _mediaUrls(Object? value) {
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
