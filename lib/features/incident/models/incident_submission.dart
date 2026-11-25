import '../../../core/utils/app_date_time.dart';
import '../../election_update/models/questionnaire.dart';

class IncidentSubmission {
  const IncidentSubmission({
    required this.id,
    required this.formType,
    required this.resultSource,
    required this.electionCycle,
    required this.category,
    required this.incidentTypeLabel,
    required this.phase,
    required this.phaseLabel,
    required this.electionCycleId,
    required this.description,
    required this.incidenceTime,
    required this.locationName,
    required this.locationLevel,
    required this.createdAt,
    required this.mediaUrls,
    this.questionnaireTitle = '',
    this.questionnaireQuestions = const [],
    this.questionnaireAnswers = const {},
    this.answeredCount = 0,
    this.totalQuestions = 0,
    this.submittedAt,
    this.receivedAt,
  });

  final int id;
  final String formType;
  final String resultSource;
  final String electionCycle;

  @Deprecated('Use electionCycle')
  String get electionName => electionCycle;
  final String category;
  final String incidentTypeLabel;
  final String phase;
  final String phaseLabel;
  final int? electionCycleId;
  final String description;
  final String incidenceTime;
  final String locationName;
  final String locationLevel;
  final DateTime? createdAt;
  final List<String> mediaUrls;
  final String questionnaireTitle;
  final List<QuestionnaireQuestion> questionnaireQuestions;
  final Map<int, QuestionnaireAnswerDraft> questionnaireAnswers;
  final int answeredCount;
  final int totalQuestions;
  final DateTime? submittedAt;
  final DateTime? receivedAt;

  factory IncidentSubmission.fromJson(Map<String, dynamic> json) {
    final cycle = json['cycle'];
    final questionnaire = json['questionnaire'];
    final questionnaireMap = questionnaire is Map
        ? Map<String, dynamic>.from(questionnaire)
        : null;
    final location = json['location'];
    final resultSource = json['result_source']?.toString() ?? '';
    final updateType = json['type']?.toString() ?? '';
    return IncidentSubmission(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      formType:
          json['form_type']?.toString() ??
          (updateType.isEmpty ? '' : 'election_update'),
      resultSource: resultSource,
      electionCycle: cycle is Map
          ? cycle['name']?.toString() ?? ''
          : json['election_cycle_name']?.toString() ??
                json['cycle_name']?.toString() ??
                json['election_name']?.toString() ??
                '',
      category: json['category']?.toString() ?? updateType,
      incidentTypeLabel:
          json['incident_type_label']?.toString() ??
          (questionnaire is Map
              ? questionnaire['title']?.toString() ?? ''
              : ''),
      phase: json['phase']?.toString() ?? updateType,
      phaseLabel: json['phase_label']?.toString() ?? updateType,
      electionCycleId: int.tryParse(
        json['election_cycle_id']?.toString() ??
            (cycle is Map ? cycle['id']?.toString() : null) ??
            '',
      ),
      description: json['description']?.toString() ?? '',
      incidenceTime:
          json['incidence_time']?.toString() ??
          json['submitted_at']?.toString() ??
          '',
      locationName: _locationName(json, location, resultSource),
      locationLevel: _locationLevel(json, location, resultSource),
      createdAt: parseApiDateTime(
        json['created_at'] ?? json['received_at'] ?? json['submitted_at'],
      ),
      mediaUrls: _mediaUrls(
        json['incidence_media'] ?? json['incident_media'] ?? json['media'],
      ),
      questionnaireTitle: questionnaireMap?['title']?.toString() ?? '',
      questionnaireQuestions: _questionnaireQuestions(
        questionnaireMap?['questions'],
      ),
      questionnaireAnswers: _questionnaireAnswers(
        json['answers'] ?? (json['payload'] as Map?)?['answers'],
      ),
      answeredCount:
          int.tryParse(json['answered_count']?.toString() ?? '') ?? 0,
      totalQuestions:
          int.tryParse(json['total_questions']?.toString() ?? '') ?? 0,
      submittedAt: parseApiDateTime(json['submitted_at']),
      receivedAt: parseApiDateTime(json['received_at']),
    );
  }
}

List<QuestionnaireQuestion> _questionnaireQuestions(Object? value) {
  if (value is! List) return const [];
  return value
      .whereType<Map>()
      .toList()
      .asMap()
      .entries
      .map(
        (entry) => QuestionnaireQuestion.fromJson(
          entry.key,
          Map<String, dynamic>.from(entry.value),
        ),
      )
      .toList(growable: false);
}

Map<int, QuestionnaireAnswerDraft> _questionnaireAnswers(Object? value) {
  final answers = <int, QuestionnaireAnswerDraft>{};
  if (value is Map) {
    for (final entry in value.entries) {
      final index = int.tryParse(entry.key.toString());
      if (index == null || entry.value is! Map) continue;
      answers[index] = QuestionnaireAnswerDraft.fromJson(
        Map<dynamic, dynamic>.from(entry.value as Map),
      );
    }
  } else if (value is List) {
    for (final entry in value.whereType<Map>()) {
      final index = int.tryParse(
        (entry['question_index'] ?? entry['index'])?.toString() ?? '',
      );
      if (index == null) continue;
      answers[index] = QuestionnaireAnswerDraft.fromJson(
        Map<dynamic, dynamic>.from(entry),
      );
    }
  }
  return answers;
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
      return value.toString().trim();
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
