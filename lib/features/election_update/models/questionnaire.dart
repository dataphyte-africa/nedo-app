class Questionnaire {
  const Questionnaire({
    required this.id,
    required this.version,
    required this.type,
    required this.title,
    required this.questions,
    required this.totalQuestions,
    required this.progressAnswers,
    this.serverTime,
    this.deadline,
    this.timezone,
  });

  final int id;
  final int version;
  final String type;
  final String title;
  final List<QuestionnaireQuestion> questions;
  final int totalQuestions;
  final Map<int, QuestionnaireAnswerDraft> progressAnswers;
  final DateTime? serverTime;
  final DateTime? deadline;
  final String? timezone;

  factory Questionnaire.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? meta,
  }) {
    final rawQuestions = json['questions'];
    final questions = rawQuestions is List
        ? rawQuestions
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
              .toList(growable: false)
        : const <QuestionnaireQuestion>[];
    final progress = json['progress'];
    final rawAnswers = progress is Map ? progress['answers'] : null;
    final progressAnswers = <int, QuestionnaireAnswerDraft>{};
    if (rawAnswers is Map) {
      for (final entry in rawAnswers.entries) {
        final index = int.tryParse(entry.key.toString());
        if (index == null || entry.value is! Map) continue;
        progressAnswers[index] = QuestionnaireAnswerDraft.fromJson(
          Map<dynamic, dynamic>.from(entry.value as Map),
        );
      }
    }

    return Questionnaire(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      version: int.tryParse(json['version']?.toString() ?? '') ?? 0,
      type: json['type']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      questions: questions,
      totalQuestions:
          int.tryParse(
            json['total_questions']?.toString() ?? questions.length.toString(),
          ) ??
          questions.length,
      progressAnswers: progressAnswers,
      serverTime: _parseDate(meta?['server_time']),
      deadline: _parseDate(meta?['deadline']),
      timezone: meta?['timezone']?.toString(),
    );
  }
}

class QuestionnaireQuestion {
  const QuestionnaireQuestion({
    required this.index,
    required this.wording,
    required this.type,
    required this.options,
  });

  final int index;
  final String wording;
  final String type;
  final List<String> options;

  factory QuestionnaireQuestion.fromJson(int index, Map<String, dynamic> json) {
    final rawOptions = json['options'];
    final options = rawOptions is List
        ? rawOptions
              .map((option) {
                if (option is Map) {
                  return (option['label'] ??
                          option['name'] ??
                          option['value'] ??
                          option['wording'])
                      ?.toString();
                }
                return option?.toString();
              })
              .whereType<String>()
              .where((option) => option.trim().isNotEmpty)
              .toList(growable: false)
        : const <String>[];
    return QuestionnaireQuestion(
      index: index,
      wording:
          json['wording']?.toString() ?? json['question']?.toString() ?? '',
      type: json['type']?.toString().trim().toLowerCase() ?? 'text',
      options: options,
    );
  }
}

class QuestionnaireAnswerDraft {
  QuestionnaireAnswerDraft({
    this.value,
    this.description = '',
    List<String>? evidencePaths,
  }) : evidencePaths = evidencePaths ?? <String>[];

  dynamic value;
  String description;
  final List<String> evidencePaths;

  bool get hasAnswer {
    if (value == null) return false;
    if (value is String) return (value as String).trim().isNotEmpty;
    if (value is List) return (value as List).isNotEmpty;
    return true;
  }

  bool get hasDraftContent =>
      hasAnswer || description.trim().isNotEmpty || evidencePaths.isNotEmpty;

  Map<String, dynamic> toJson() => {
    if (value != null) 'value': value,
    if (description.trim().isNotEmpty) 'description': description.trim(),
    if (evidencePaths.isNotEmpty) 'evidence_paths': evidencePaths,
  };

  factory QuestionnaireAnswerDraft.fromJson(Map<dynamic, dynamic> json) {
    final rawEvidence =
        json['evidence_paths'] ?? json['evidence_path'] ?? json['evidence'];
    return QuestionnaireAnswerDraft(
      value: _normalizeValue(json['value'] ?? json['answer']),
      description: json['description']?.toString() ?? '',
      evidencePaths: rawEvidence is List
          ? rawEvidence
                .map(_evidencePath)
                .where((path) => path.isNotEmpty)
                .toList()
          : rawEvidence == null
          ? null
          : [_evidencePath(rawEvidence)],
    );
  }
}

String _evidencePath(Object? value) {
  if (value is Map) {
    return (value['url'] ?? value['path'] ?? value['file_url'])
            ?.toString()
            .trim() ??
        '';
  }
  return value?.toString().trim() ?? '';
}

dynamic _normalizeValue(dynamic value) {
  if (value is List) {
    return value.map((item) => int.tryParse(item.toString()) ?? item).toList();
  }
  return value;
}

DateTime? _parseDate(Object? value) {
  final text = value?.toString();
  if (text == null || text.isEmpty) return null;
  return DateTime.tryParse(text);
}

String questionnaireTypeForUpdate(String flowType) {
  switch (flowType) {
    case 'election_process':
      return 'during';
    case 'post_election':
      return 'post';
    case 'pre_election':
    default:
      return 'pre';
  }
}
