import '../../election_report/models/app_election.dart';

const preElectionUpdateType = 'pre_election';
const electionProcessUpdateType = 'election_process';
const postElectionUpdateType = 'post_election';

enum ElectionUpdateLocationType { pollingUnit, registrationArea }

class ElectionUpdateQuestion {
  const ElectionUpdateQuestion({
    required this.id,
    required this.title,
    required this.prompt,
    required this.options,
    this.required = true,
  });

  final String id;
  final String title;
  final String prompt;
  final List<String> options;
  final bool required;
}

class ElectionUpdateAnswer {
  ElectionUpdateAnswer({this.option, this.description = '', this.evidencePath});

  String? option;
  String description;
  String? evidencePath;

  bool get hasAnswer => option != null && option!.trim().isNotEmpty;

  Map<String, dynamic> toJson() => {
    if (option != null) 'answer': option,
    if (description.trim().isNotEmpty) 'description': description.trim(),
    if (evidencePath != null && evidencePath!.isNotEmpty)
      'evidence_path': evidencePath,
  };

  factory ElectionUpdateAnswer.fromJson(Map<dynamic, dynamic> json) {
    return ElectionUpdateAnswer(
      option: json['answer']?.toString(),
      description: json['description']?.toString() ?? '',
      evidencePath: json['evidence_path']?.toString(),
    );
  }
}

class ElectionUpdateLocationSelection {
  const ElectionUpdateLocationSelection({
    required this.election,
    required this.locationType,
    required this.locationId,
    required this.locationName,
  });

  final AppElection election;
  final ElectionUpdateLocationType locationType;
  final int locationId;
  final String locationName;
}

String electionUpdateTitle(String type) {
  switch (type) {
    case electionProcessUpdateType:
      return 'Election Process Updates';
    case postElectionUpdateType:
      return 'Post-Election Update';
    case preElectionUpdateType:
    default:
      return 'Pre-Election Updates';
  }
}

List<ElectionUpdateQuestion> electionUpdateQuestions(String type) {
  switch (type) {
    case electionProcessUpdateType:
      return const [
        ElectionUpdateQuestion(
          id: 'officials_accreditation',
          title: 'Accreditation of voters',
          prompt: 'Was voter accreditation carried out as required?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'voting_started',
          title: 'Voting commenced on time',
          prompt: 'Did voting commence at the scheduled time?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'ballot_materials',
          title: 'Ballot materials available',
          prompt:
              'Were the required ballot materials available at the polling unit?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'queue_management',
          title: 'Queue management',
          prompt: 'Were voters guided through the process in an orderly way?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'accessibility',
          title: 'Accessibility for voters',
          prompt:
              'Could vulnerable voters access the polling unit and process?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'security_at_polling_unit',
          title: 'Security at polling unit',
          prompt: 'Was the polling unit safe for voters and officials?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'counting_process',
          title: 'Counting process',
          prompt: 'Was counting conducted openly and according to procedure?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'results_posted',
          title: 'Results posted',
          prompt: 'Were the polling-unit results posted after counting?',
          options: ['Yes', 'No', 'Partly'],
        ),
      ];
    case postElectionUpdateType:
      return const [
        ElectionUpdateQuestion(
          id: 'materials_returned',
          title: 'Election materials returned',
          prompt:
              'Were election materials returned through the expected process?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'result_sheets_transmitted',
          title: 'Result sheets transmitted',
          prompt:
              'Were the result sheets transmitted or delivered as required?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'sensitive_materials_secured',
          title: 'Sensitive materials secured',
          prompt: 'Were sensitive election materials secured after voting?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'incidents_documented',
          title: 'Incidents documented',
          prompt:
              'Were incidents and unresolved issues documented before close-out?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'polling_unit_closed',
          title: 'Polling unit closed',
          prompt: 'Was the polling unit closed in line with the procedure?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'community_feedback',
          title: 'Community feedback',
          prompt:
              'Did the community report any unresolved post-election concern?',
          options: ['Yes', 'No', 'Partly'],
        ),
      ];
    case preElectionUpdateType:
    default:
      return const [
        ElectionUpdateQuestion(
          id: 'officials_arrival',
          title: 'Election officials’ arrival',
          prompt:
              'Have election officials departed from the LGA to the RAC as scheduled?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'rac_activation',
          title: 'RAC activation',
          prompt:
              'By 6:00 PM on the eve of the election, is the assigned RAC activated and ready for operations?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'officials_at_rac',
          title: 'Election officials at RAC',
          prompt: 'Are the assigned election officials present at the RAC?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'materials_delivery',
          title: 'Delivery of materials to RAC',
          prompt: 'Have election materials been delivered to the RAC?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'materials_security',
          title: 'Security of election materials',
          prompt: 'Are election materials securely stored at the RAC?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'rac_security',
          title: 'Security situation at RAC',
          prompt:
              'Is the security situation at the RAC safe for officials and materials?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'official_accommodation',
          title: 'Accommodation for officials',
          prompt: 'Is suitable accommodation available for election officials?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'officials_briefed',
          title: 'Officials briefed on procedures',
          prompt:
              'Have officials been briefed on the procedures they must follow?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'observer_access',
          title: 'Observer/journalist access to RAC',
          prompt:
              'Can accredited observers and journalists access the RAC as expected?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'rac_space',
          title: 'Space availability at RAC',
          prompt:
              'Is there enough space at the RAC for the planned operations?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'transportation',
          title: 'Transportation to RAC',
          prompt:
              'Is transportation available for officials and materials to reach the polling units?',
          options: ['Yes', 'No', 'Partly'],
        ),
        ElectionUpdateQuestion(
          id: 'other_pre_election_issue',
          title: 'Others',
          prompt: 'Was there any other important pre-election issue to report?',
          options: ['Yes', 'No', 'Partly'],
        ),
      ];
  }
}
