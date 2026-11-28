import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/models/location_option.dart';
import '../../../core/models/polling_unit.dart';
import '../../../core/network/error_message.dart';
import '../../../core/network/queue_decision.dart';
import '../../../core/services/submission_location_service.dart';
import '../../../core/storage/hive_service.dart';
import '../../../core/utils/app_date_time.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/location_permission_sheet.dart';
import '../../../core/widgets/submission_confirmation_dialog.dart';
import '../../../core/widgets/submission_error_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/location_provider.dart';
import '../../election_report/data/submission_repository.dart';
import '../../election_report/models/app_election.dart';
import '../../election_report/models/offline_submission.dart';
import '../../election_report/providers/election_provider.dart';
import '../../election_report/providers/submission_provider.dart';
import '../../home/providers/dashboard_provider.dart';
import '../../incident/providers/incident_submission_provider.dart';
import '../../incident/widgets/incident_report_components.dart';
import '../../incident/widgets/incident_report_search_sheet.dart';
import '../../incident/widgets/incident_report_stage_header.dart';
import '../data/questionnaire_repository.dart';
import '../models/election_update_question.dart';
import '../models/questionnaire.dart';
import '../providers/questionnaire_provider.dart';
import '../widgets/election_update_answer_option.dart';
import '../widgets/election_update_evidence_picker.dart';
import '../widgets/election_update_location_sheet.dart';
import '../widgets/election_update_question_card.dart';
import '../widgets/election_update_question_picker.dart';
import '../widgets/election_update_success_sheet.dart';

class ElectionUpdateFlowScreen extends ConsumerStatefulWidget {
  const ElectionUpdateFlowScreen({super.key, required this.flowType});

  final String flowType;

  @override
  ConsumerState<ElectionUpdateFlowScreen> createState() =>
      _ElectionUpdateFlowScreenState();
}

class _ElectionUpdateFlowScreenState
    extends ConsumerState<ElectionUpdateFlowScreen> {
  static const _locationPollingUnit = 'Polling Unit';
  static const _locationRegistrationArea = 'Registration Area';

  final answers = <int, QuestionnaireAnswerDraft>{};
  final questionSearchController = TextEditingController();

  late String selectedFlowType;
  int currentStep = 0;
  int? selectedElectionId;
  String? selectedElectionName;
  String locationType = _locationPollingUnit;
  int? selectedLocationId;
  String? selectedLocationName;
  int selectedQuestionIndex = 0;
  String questionSearch = '';
  bool loading = false;
  AppElection? _firstOpenCycle;
  Questionnaire? questionnaire;
  String? _questionnaireKey;

  String get title => 'Report an Update';

  String get _draftKey {
    final userId = ref.read(authControllerProvider).user?.id;
    return 'election_update_${userId ?? 'anonymous'}_${widget.flowType}';
  }

  List<QuestionnaireQuestion> get questions =>
      questionnaire?.questions ?? const <QuestionnaireQuestion>[];

  bool get _hasLocation =>
      selectedElectionId != null &&
      selectedLocationId != null &&
      selectedLocationName?.isNotEmpty == true;

  bool get _allQuestionsAnswered =>
      questions.isNotEmpty &&
      questions.every((question) => answers[question.index]?.hasAnswer == true);

  QuestionnaireQuestion? get _selectedQuestion {
    if (questions.isEmpty) return null;
    final index = selectedQuestionIndex.clamp(0, questions.length - 1).toInt();
    return questions[index];
  }

  bool get _isReadyToSubmit => currentStep == 2 && _allQuestionsAnswered;

  bool get _canContinue =>
      selectedElectionId != null &&
      selectedElectionName?.isNotEmpty == true &&
      _hasLocation;

  String? get _selectedFlowLabel => _updateTypeOptions
      .where((option) => option.value == selectedFlowType)
      .map((option) => option.label)
      .firstOrNull;

  QuestionnaireQuery? get _questionnaireQuery {
    if (selectedElectionId == null || selectedLocationId == null) return null;
    return QuestionnaireQuery(
      electionCycleId: selectedElectionId!,
      type: questionnaireTypeForUpdate(selectedFlowType),
      resultSource: locationType == _locationPollingUnit
          ? 'polling_unit'
          : 'registration_area',
      locationId: selectedLocationId!,
    );
  }

  @override
  void initState() {
    super.initState();
    selectedFlowType = _validFlowType(widget.flowType);
    _restoreDraft();
  }

  @override
  void dispose() {
    questionSearchController.dispose();
    super.dispose();
  }

  String _validFlowType(String value) {
    return _updateTypeOptions.any((option) => option.value == value)
        ? value
        : preElectionUpdateType;
  }

  void _restoreDraft() {
    final draft = HiveService.drafts.get(_draftKey);
    if (draft == null || draft['flow_type']?.toString() != widget.flowType) {
      return;
    }

    selectedFlowType = _validFlowType(
      draft['update_type']?.toString() ?? selectedFlowType,
    );
    selectedElectionId = int.tryParse(
      draft['election_cycle_id']?.toString() ??
          draft['election_id']?.toString() ??
          '',
    );
    selectedElectionName = draft['election_name']?.toString();
    selectedLocationId = int.tryParse(draft['location_id']?.toString() ?? '');
    selectedLocationName = draft['location_name']?.toString();
    locationType =
        draft['location_type']?.toString() ==
            ElectionUpdateLocationType.registrationArea.name
        ? _locationRegistrationArea
        : _locationPollingUnit;
    final rawAnswers = draft['answers'];
    if (rawAnswers is Map) {
      for (final entry in rawAnswers.entries) {
        final index = int.tryParse(entry.key.toString());
        if (index != null && entry.value is Map) {
          answers[index] = QuestionnaireAnswerDraft.fromJson(
            Map<dynamic, dynamic>.from(entry.value as Map),
          );
        }
      }
    }
    final legacyDescription = draft['description']?.toString().trim() ?? '';
    final legacyEvidencePath = draft['evidence_path']?.toString();
    if (answers.isNotEmpty) {
      final firstAnswer = answers.values.first;
      if (firstAnswer.description.isEmpty && legacyDescription.isNotEmpty) {
        firstAnswer.description = legacyDescription;
      }
      if (firstAnswer.evidencePaths.isEmpty &&
          legacyEvidencePath != null &&
          legacyEvidencePath.isNotEmpty) {
        firstAnswer.evidencePaths.add(legacyEvidencePath);
      }
    }

    final savedStep = int.tryParse(draft['current_step']?.toString() ?? '');
    if (savedStep != null && savedStep >= 0 && savedStep <= 3) {
      currentStep = savedStep.clamp(0, 2);
    }
  }

  void _saveDraft() {
    HiveService.drafts.put(_draftKey, {
      'flow_type': widget.flowType,
      'update_type': selectedFlowType,
      'election_cycle_id': selectedElectionId,
      'election_name': selectedElectionName,
      'location_type': locationType == _locationRegistrationArea
          ? ElectionUpdateLocationType.registrationArea.name
          : ElectionUpdateLocationType.pollingUnit.name,
      'location_id': selectedLocationId,
      'location_name': selectedLocationName,
      'current_step': currentStep,
      'answers': answers.map(
        (key, value) => MapEntry(key.toString(), value.toJson()),
      ),
    });
  }

  void _applyFirstOpenCycle(List<AppElection> cycles) {
    final firstOpenCycle = cycles.where((cycle) => cycle.isOpen).firstOrNull;
    if (firstOpenCycle == null) return;
    final selectedCycle = cycles
        .where((cycle) => cycle.isOpen && cycle.id == selectedElectionId)
        .firstOrNull;
    final defaultCycle = selectedCycle ?? firstOpenCycle;
    if (selectedElectionName == defaultCycle.name &&
        selectedElectionId == defaultCycle.id) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        final cycleChanged = selectedElectionId != defaultCycle.id;
        selectedElectionId = defaultCycle.id;
        selectedElectionName = defaultCycle.name;
        if (cycleChanged) {
          selectedLocationId = null;
          selectedLocationName = null;
          answers.clear();
          questionnaire = null;
          _questionnaireKey = null;
          selectedQuestionIndex = 0;
        }
        _saveDraft();
      });
    });
  }

  Future<void> _selectElection(List<AppElection> cycles) async {
    final selected = await showIncidentReportSearchSheet(
      context,
      title: 'Select election cycle',
      searchHint: 'Search election cycle',
      items: cycles.map((cycle) => cycle.name).toList(),
      selectedValue: selectedElectionName,
    );
    if (selected == null || !mounted) return;
    final cycle = cycles.where((item) => item.name == selected).firstOrNull;
    if (cycle == null) return;
    setState(() {
      selectedElectionId = cycle.id;
      selectedElectionName = cycle.name;
      selectedLocationId = null;
      selectedLocationName = null;
      answers.clear();
      questionnaire = null;
      _questionnaireKey = null;
      selectedQuestionIndex = 0;
      _saveDraft();
    });
  }

  Future<void> _selectUpdateType() async {
    final selected = await showIncidentReportSearchSheet(
      context,
      title: 'Select update type',
      searchHint: 'Search update',
      items: _updateTypeOptions.map((option) => option.label).toList(),
      selectedValue: _selectedFlowLabel,
    );
    if (selected == null || !mounted) return;
    final option = _updateTypeOptions
        .where((item) => item.label == selected)
        .firstOrNull;
    if (option == null || option.value == selectedFlowType) return;
    setState(() {
      selectedFlowType = option.value;
      answers.clear();
      questionnaire = null;
      _questionnaireKey = null;
      selectedQuestionIndex = 0;
      _saveDraft();
    });
  }

  Future<void> _selectLocation(List<_ElectionUpdateLocation> locations) async {
    await _openLocationSheet();
  }

  Future<void> _openLocationSheet() async {
    final selection =
        await showModalBottomSheet<ElectionUpdateLocationSelection>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          backgroundColor: Colors.transparent,
          builder: (context) => ElectionUpdateLocationSheet(
            initialElectionId: selectedElectionId,
            initialElectionName: selectedElectionName,
            initialLocationType: locationType == _locationPollingUnit
                ? ElectionUpdateLocationType.pollingUnit
                : ElectionUpdateLocationType.registrationArea,
            initialLocationId: selectedLocationId,
            initialLocationName: selectedLocationName,
          ),
        );
    if (selection == null || !mounted) return;
    final previousStep = currentStep;
    final cycleChanged = selectedElectionId != selection.election.id;
    final nextLocationType =
        selection.locationType == ElectionUpdateLocationType.pollingUnit
        ? _locationPollingUnit
        : _locationRegistrationArea;
    final locationChanged =
        selectedLocationId != selection.locationId ||
        locationType != nextLocationType;
    setState(() {
      selectedElectionId = selection.election.id;
      selectedElectionName = selection.election.name;
      locationType = nextLocationType;
      selectedLocationId = selection.locationId;
      selectedLocationName = selection.locationName;
      if (cycleChanged || locationChanged) answers.clear();
      questionnaire = null;
      _questionnaireKey = null;
      selectedQuestionIndex = 0;
      currentStep = previousStep == 1 || previousStep == 2 ? 1 : 0;
      _saveDraft();
    });
  }

  void _setLocationType(String value) {
    if (value == locationType) return;
    setState(() {
      locationType = value;
      selectedLocationId = null;
      selectedLocationName = null;
      answers.clear();
      questionnaire = null;
      _questionnaireKey = null;
      selectedQuestionIndex = 0;
      _saveDraft();
    });
  }

  void _setAnswer(int questionIndex, dynamic value) {
    final answer = answers.putIfAbsent(
      questionIndex,
      QuestionnaireAnswerDraft.new,
    );
    setState(() {
      answer.value = value;
      _saveDraft();
    });
  }

  void _setAnswerDescription(int questionIndex, String value) {
    final answer = answers.putIfAbsent(
      questionIndex,
      QuestionnaireAnswerDraft.new,
    );
    answer.description = value;
    _saveDraft();
  }

  void _setAnswerEvidence(int questionIndex, List<String> paths) {
    final answer = answers.putIfAbsent(
      questionIndex,
      QuestionnaireAnswerDraft.new,
    );
    answer.evidencePaths
      ..clear()
      ..addAll(paths.take(5));
    _saveDraft();
    setState(() {});
  }

  void _previousStep() {
    if (currentStep == 0) {
      context.pop();
      return;
    }
    setState(() {
      currentStep -= 1;
      _saveDraft();
    });
  }

  void _previousQuestion() {
    if (currentStep != 2 || selectedQuestionIndex <= 0) return;
    setState(() {
      selectedQuestionIndex -= 1;
      _saveDraft();
    });
  }

  Future<void> _nextStep() async {
    if (currentStep == 0 && !_canContinue) {
      AppToast.error(
        context,
        'Select an election cycle, update type, and location before continuing.',
      );
      return;
    }
    if (currentStep == 0) {
      final query = _questionnaireQuery;
      if (query == null ||
          ref.read(questionnaireProvider(query)).valueOrNull == null) {
        AppToast.info(context, 'Loading the assigned questionnaire.');
        return;
      }
    }
    if (currentStep == 2) {
      final answerError = _answerValidationError();
      if (answerError != null) {
        AppToast.error(context, answerError);
        return;
      }
      if (_isReadyToSubmit) {
        await _submit();
        return;
      }

      final currentQuestion = _selectedQuestion;
      final unanswered = questions
          .where((question) => answers[question.index]?.hasAnswer != true)
          .toList();
      final nextQuestion =
          unanswered
              .where(
                (question) =>
                    currentQuestion == null ||
                    question.index > currentQuestion.index,
              )
              .firstOrNull ??
          unanswered.firstOrNull;
      final nextIndex = nextQuestion == null
          ? (selectedQuestionIndex + 1).clamp(0, questions.length - 1).toInt()
          : questions.indexOf(nextQuestion);
      setState(() {
        selectedQuestionIndex = nextIndex;
        _saveDraft();
      });
      return;
    }
    if (currentStep == 0) {
      setState(() {
        currentStep = 1;
        _saveDraft();
      });
    }
  }

  void _openQuestion(int index) {
    if (index < 0 || index >= questions.length) return;
    setState(() {
      selectedQuestionIndex = index;
      currentStep = 2;
      _saveDraft();
    });
  }

  Future<void> _showQuestionPicker() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ElectionUpdateQuestionPicker(
        questions: questions,
        answers: answers,
        selectedIndex: selectedQuestionIndex,
      ),
    );
    if (selected == null || !mounted) return;
    _openQuestion(selected);
  }

  Future<void> _submit() async {
    if (!_canContinue ||
        !_allQuestionsAnswered ||
        questionnaire == null ||
        _answerValidationError() != null) {
      AppToast.error(
        context,
        _answerValidationError() ?? 'Complete the update before submitting.',
      );
      return;
    }
    if (!await confirmSubmission(context, submissionName: 'election update')) {
      return;
    }

    setState(() => loading = true);
    final payload = _payload();
    try {
      final coordinates = await const SubmissionLocationService()
          .currentCoordinates();
      payload.addAll(coordinates.toPayload());
    } catch (error) {
      if (mounted) {
        setState(() => loading = false);
        if (isLocationPermissionError(error)) {
          await showLocationPermissionSheet(context);
        } else {
          await showSubmissionErrorDialog(context, errorMessage(error));
        }
      }
      return;
    }
    if (!mounted) return;

    final user = ref.read(authControllerProvider).user;
    final mediaPaths = answers.values
        .expand((answer) => answer.evidencePaths)
        .toList(growable: false);
    final submission = OfflineSubmission(
      id: 'election-update-${DateTime.now().microsecondsSinceEpoch}',
      type: SubmissionType.incident,
      payload: payload,
      mediaPaths: mediaPaths,
      status: SubmissionStatus.offline,
      createdAt: DateTime.now(),
      userId: user?.id,
    );

    try {
      await ref
          .read(submissionRepositoryProvider)
          .submitElectionUpdate(submission.payload, submission.mediaPaths)
          .timeout(submissionSendTimeout);
      await HiveService.drafts.delete(_draftKey);
      ref.invalidate(dashboardProvider);
      ref.invalidate(
        incidentSubmissionsProvider(
          IncidentSubmissionQuery(
            formType: electionUpdateFormType,
            type: questionnaireTypeForUpdate(selectedFlowType),
          ),
        ),
      );
      if (!mounted) return;
      setState(() => loading = false);
      await showElectionUpdateSuccessSheet(
        context,
        reportTitle: _selectedFlowLabel ?? title,
      );
      if (mounted) context.go('/home');
    } catch (error) {
      if (shouldQueueSubmission(error)) {
        await ref.read(submissionsProvider.notifier).saveOffline(submission);
        if (mounted) {
          setState(() => loading = false);
          AppToast.info(
            context,
            'Your update is saved on this device and will submit when you are online.',
          );
        }
      } else if (mounted) {
        setState(() => loading = false);
        await showSubmissionErrorDialog(context, errorMessage(error));
      }
    }
  }

  Map<String, dynamic> _payload() {
    final questionAnswers = <Map<String, dynamic>>[];
    final answerValues = <String, dynamic>{};
    for (final question in questions) {
      final answer = answers[question.index];
      if (answer == null || !answer.hasAnswer) continue;
      answerValues[question.index.toString()] = answer.value;
      questionAnswers.add({
        'question_index': question.index,
        'question': question.wording,
        'answer': answer.value,
      });
    }
    final answerDescriptions = <String, dynamic>{};
    final answerEvidence = <String, dynamic>{};
    for (final entry in answers.entries) {
      if (!entry.value.hasAnswer) continue;
      final index = entry.key.toString();
      if (entry.value.description.trim().isNotEmpty) {
        answerDescriptions[index] = entry.value.description.trim();
      }
      if (entry.value.evidencePaths.isNotEmpty) {
        answerEvidence[index] = List<String>.from(entry.value.evidencePaths);
      }
    }
    final summary = questionAnswers
        .map((answer) => '${answer['question_index']}: ${answer['answer']}')
        .join('\n');

    return {
      'election_cycle_id': selectedElectionId,
      'update_questionnaire_id': questionnaire!.id,
      'result_source': locationType == _locationPollingUnit
          ? 'polling_unit'
          : 'registration_area',
      if (locationType == _locationPollingUnit)
        'polling_unit_id': selectedLocationId,
      if (locationType == _locationRegistrationArea)
        'registration_area_id': selectedLocationId,
      'type': questionnaire!.type,
      'submitted_at': DateTime.now().toUtc().toIso8601String(),
      'category': selectedFlowType,
      'form_type': electionUpdateFormType,
      'description': summary,
      'question_answers': questionAnswers,
      '_answer_values': answerValues,
      '_answer_descriptions': answerDescriptions,
      '_answer_evidence_paths': answerEvidence,
      '_election_cycle_name': selectedElectionName,
      '_election_name': selectedElectionName,
      '_location_name': selectedLocationName,
      '_draft_key': _draftKey,
      '_media_count': answerEvidence.values.whereType<List>().fold<int>(
        0,
        (sum, paths) => sum + paths.length,
      ),
      '_idempotency_key': generateIdempotencyKey(),
    };
  }

  void _hydrateQuestionnaire(
    QuestionnaireQuery query,
    Questionnaire nextQuestionnaire,
  ) {
    final key =
        '${query.hashCode}:${nextQuestionnaire.id}:${nextQuestionnaire.version}';
    if (_questionnaireKey == key) return;
    _questionnaireKey = key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        questionnaire = nextQuestionnaire;
        if (answers.isEmpty) {
          answers.addAll(
            nextQuestionnaire.progressAnswers.map(
              (index, answer) => MapEntry(
                index,
                QuestionnaireAnswerDraft(
                  value: answer.value,
                  description: answer.description,
                ),
              ),
            ),
          );
        }
        _saveDraft();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final lgaId = int.tryParse(user?.lgaId ?? '');
    final electionsAsync = ref.watch(electionsProvider);
    final cycles = electionsAsync.valueOrNull ?? const <AppElection>[];
    final openCycles = cycles.where((cycle) => cycle.isOpen).toList();
    _firstOpenCycle = openCycles.firstOrNull;
    _applyFirstOpenCycle(openCycles);
    final questionnaireQuery = _questionnaireQuery;
    final questionnaireAsync = questionnaireQuery == null
        ? null
        : ref.watch(questionnaireProvider(questionnaireQuery));
    final fetchedQuestionnaire = questionnaireAsync?.valueOrNull;
    if (questionnaireQuery != null && fetchedQuestionnaire != null) {
      _hydrateQuestionnaire(questionnaireQuery, fetchedQuestionnaire);
    }

    final pollingUnitsAsync = ref.watch(pollingUnitsProvider(lgaId));
    final registrationAreasAsync = ref.watch(registrationAreasProvider(lgaId));
    final locations = locationType == _locationPollingUnit
        ? (pollingUnitsAsync.valueOrNull ?? const <PollingUnit>[])
              .map(
                (unit) => _ElectionUpdateLocation(
                  id: unit.id,
                  name: unit.displayName,
                ),
              )
              .toList()
        : (registrationAreasAsync.valueOrNull ?? const <LocationOption>[])
              .map(
                (area) => _ElectionUpdateLocation(id: area.id, name: area.name),
              )
              .toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(24.w, 14.h, 24.w, 0),
              child: _buildFlowHeader(),
            ),
            Expanded(
              child: IndexedStack(
                index: currentStep,
                children: [
                  _buildInformationStage(
                    electionsAsync: electionsAsync,
                    cycles: openCycles,
                    locations: locations,
                    locationLoading: locationType == _locationPollingUnit
                        ? pollingUnitsAsync.isLoading
                        : registrationAreasAsync.isLoading,
                  ),
                  _buildQuestionListStage(questionnaireAsync),
                  _buildQuestionDetailStage(questionnaireAsync),
                ],
              ),
            ),
            if (currentStep != 1)
              IncidentReportActionBar(
                onPrevious: currentStep == 2
                    ? _previousQuestion
                    : _previousStep,
                onPrimary: _isReadyToSubmit ? _submit : _nextStep,
                primaryLabel: _isReadyToSubmit
                    ? 'Submit Update'
                    : 'Save & continue',
                primaryLoading: loading,
                primaryEnabled: currentStep == 0 ? _canContinue : true,
                previousEnabled: currentStep != 2 || selectedQuestionIndex > 0,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildFlowHeader() {
    if (currentStep == 1) {
      return _QuestionListHeader(
        locationName: selectedLocationName ?? 'Select location',
        onBack: _previousStep,
        onLocationTap: _openLocationSheet,
      );
    }
    if (currentStep == 2) {
      final answeredCount = questions
          .where((question) => answers[question.index]?.hasAnswer == true)
          .length;
      final progress = questions.isEmpty
          ? 0.0
          : answeredCount / questions.length;
      return _QuestionDetailHeader(
        title: electionUpdateTitle(selectedFlowType),
        answeredCount: answeredCount,
        totalQuestions: questions.length,
        progress: progress,
        onBack: _previousStep,
      );
    }
    return IncidentReportStageHeader(
      title: title,
      step: currentStep + 1,
      totalSteps: 3,
      onBack: _previousStep,
    );
  }

  Widget _buildInformationStage({
    required AsyncValue<List<AppElection>> electionsAsync,
    required List<AppElection> cycles,
    required List<_ElectionUpdateLocation> locations,
    required bool locationLoading,
  }) {
    final locationLabel = locationType == _locationPollingUnit
        ? 'Polling unit'
        : 'Registration area';
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 28.h),
      children: [
        _stageIntro(
          'Election Update Information',
          'Tell us what happened during the election, where, and when.',
        ),
        SizedBox(height: 28.h),
        IncidentReportSelectField(
          label: 'Election cycle',
          value: selectedElectionName ?? _firstOpenCycle?.name,
          placeholder: electionsAsync.isLoading
              ? 'Loading election cycles'
              : 'Select election cycle',
          highlighted: true,
          onTap: cycles.isEmpty ? null : () => _selectElection(cycles),
        ),
        if (electionsAsync.hasError)
          _DataRetryButton(
            label: 'Retry loading election cycles',
            onPressed: () => ref.invalidate(electionsProvider),
          ),
        SizedBox(height: 24.h),
        Text(
          'Update type',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 8.h),
        IncidentReportSelectField(
          label: 'Update type',
          value: _selectedFlowLabel,
          placeholder: 'Select update',
          insideLabel: false,
          onTap: _selectUpdateType,
        ),
        SizedBox(height: 26.h),
        Text(
          'Where did the update occur?',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 12.h),
        IncidentLocationToggle(
          value: locationType,
          onChanged: _setLocationType,
        ),
        SizedBox(height: 18.h),
        IncidentReportSelectField(
          label: locationLabel,
          value: selectedLocationName,
          placeholder: locationLoading
              ? 'Loading locations'
              : 'Select ${locationLabel.toLowerCase()}',
          onTap: () => _selectLocation(locations),
        ),
      ],
    );
  }

  Widget _buildQuestionListStage(
    AsyncValue<Questionnaire>? questionnaireAsync,
  ) {
    if (_questionnaireQuery == null) {
      return const Center(
        child: Text('Select a reporting location to load the questionnaire.'),
      );
    }
    if (questionnaireAsync?.isLoading == true && questionnaire == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (questionnaireAsync?.hasError == true && questionnaire == null) {
      return Center(
        child: _DataRetryButton(
          label: 'Retry questionnaire',
          onPressed: () {
            final query = _questionnaireQuery;
            if (query != null) ref.invalidate(questionnaireProvider(query));
          },
        ),
      );
    }
    final loadedQuestionnaire =
        questionnaire ?? questionnaireAsync?.valueOrNull;
    if (loadedQuestionnaire == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final query = questionSearch.trim().toLowerCase();
    final visibleQuestions = loadedQuestionnaire.questions
        .where(
          (question) =>
              query.isEmpty || question.wording.toLowerCase().contains(query),
        )
        .toList();
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 28.h),
      children: [
        Text(
          electionUpdateTitle(selectedFlowType),
          style: TextStyle(
            color: AppColors.text,
            fontSize: 29.sp,
            fontWeight: FontWeight.w700,
            height: 1.12,
          ),
        ),
        SizedBox(height: 8.h),
        Text(
          _updateDescription(selectedFlowType),
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 16.sp,
            height: 1.45,
          ),
        ),
        SizedBox(height: 22.h),
        TextField(
          controller: questionSearchController,
          onChanged: (value) => setState(() => questionSearch = value),
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Search question',
            prefixIcon: Icon(Icons.search_rounded, size: 21.sp),
            suffixIcon: questionSearch.isEmpty
                ? null
                : IconButton(
                    onPressed: () {
                      questionSearchController.clear();
                      setState(() => questionSearch = '');
                    },
                    icon: const Icon(Icons.close_rounded),
                  ),
          ),
        ),
        SizedBox(height: 16.h),
        if (visibleQuestions.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 32.h),
            child: Text(
              'No questions match your search.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
            ),
          ),
        for (final question in visibleQuestions) ...[
          ElectionUpdateQuestionCard(
            number: question.index + 1,
            question: question,
            answer: answers[question.index],
            onTap: () => _openQuestion(question.index),
          ),
          SizedBox(height: 12.h),
        ],
      ],
    );
  }

  Widget _buildQuestionDetailStage(
    AsyncValue<Questionnaire>? questionnaireAsync,
  ) {
    if (_questionnaireQuery == null) {
      return const Center(
        child: Text('Select a reporting location to load the questionnaire.'),
      );
    }
    if (questionnaireAsync?.isLoading == true && questionnaire == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (questionnaireAsync?.hasError == true && questionnaire == null) {
      return Center(
        child: _DataRetryButton(
          label: 'Retry questionnaire',
          onPressed: () {
            final query = _questionnaireQuery;
            if (query != null) ref.invalidate(questionnaireProvider(query));
          },
        ),
      );
    }
    final loadedQuestionnaire =
        questionnaire ?? questionnaireAsync?.valueOrNull;
    if (loadedQuestionnaire == null || loadedQuestionnaire.questions.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    final safeIndex = selectedQuestionIndex
        .clamp(0, loadedQuestionnaire.questions.length - 1)
        .toInt();
    final question = loadedQuestionnaire.questions[safeIndex];
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 22.h, 24.w, 28.h),
      children: [
        InkWell(
          onTap: _showQuestionPicker,
          borderRadius: BorderRadius.circular(16.r),
          child: Container(
            padding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 11.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Current question',
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: 12.sp,
                        ),
                      ),
                      SizedBox(height: 5.h),
                      Text(
                        question.wording,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: AppColors.muted,
                  size: 22.sp,
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 28.h),
        Text(
          'QUESTION ${question.index + 1}',
          style: TextStyle(
            color: AppColors.primary,
            fontSize: 13.sp,
            fontWeight: FontWeight.w500,
          ),
        ),
        SizedBox(height: 8.h),
        _QuestionAnswerCard(
          key: ValueKey('question-${question.index}'),
          question: question,
          answer: answers[question.index],
          onAnswer: (value) => _setAnswer(question.index, value),
          onDescription: (value) =>
              _setAnswerDescription(question.index, value),
          onEvidenceChanged: (paths) =>
              _setAnswerEvidence(question.index, paths),
        ),
      ],
    );
  }

  String _updateDescription(String type) {
    switch (type) {
      case electionProcessUpdateType:
        return 'Report what you observe as voting takes place.';
      case postElectionUpdateType:
        return 'Report what you observe after voting ends.';
      case preElectionUpdateType:
      default:
        return 'Report preparations and readiness before voting begins.';
    }
  }

  Widget _stageIntro(String heading, String description) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          heading,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 29.sp,
            fontWeight: FontWeight.w700,
            height: 1.12,
          ),
        ),
        SizedBox(height: 10.h),
        Text(
          description,
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 16.sp,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  String? _answerValidationError() {
    final totalEvidence = answers.values.fold<int>(
      0,
      (sum, answer) => sum + answer.evidencePaths.length,
    );
    if (totalEvidence > 20) {
      return 'An update can include at most 20 evidence files.';
    }
    for (final question in questions) {
      if ((answers[question.index]?.evidencePaths.length ?? 0) > 5) {
        return 'Each answer can include at most 5 evidence files.';
      }
      final value = answers[question.index]?.value;
      if (value == null) continue;
      if (question.type == 'number') {
        final number = double.tryParse(value.toString());
        if (number == null || !number.isFinite || number.abs() > 1e12) {
          return 'Enter a valid number within the allowed range.';
        }
      } else if (question.type == 'time') {
        final match = RegExp(
          r'^(?:[01]\d|2[0-3]):[0-5]\d$',
        ).hasMatch(value.toString().trim());
        if (!match) return 'Time answers must use HH:mm format.';
      } else if (question.type == 'text' && value.toString().length > 5000) {
        return 'Text answers must not exceed 5000 characters.';
      } else if (question.type == 'single_choice') {
        final index = int.tryParse(value.toString());
        if (index == null || index < 0 || index >= question.options.length) {
          return 'Refresh the questionnaire before selecting an option.';
        }
      } else if (question.type == 'multiple_choice' && value is List) {
        final indexes = value
            .map((item) => int.tryParse(item.toString()))
            .whereType<int>()
            .toList();
        if (indexes.toSet().length != indexes.length ||
            indexes.any(
              (index) => index < 0 || index >= question.options.length,
            )) {
          return 'Refresh the questionnaire before selecting options.';
        }
      }
    }
    return null;
  }
}

class _QuestionListHeader extends StatelessWidget {
  const _QuestionListHeader({
    required this.locationName,
    required this.onBack,
    required this.onLocationTap,
  });

  final String locationName;
  final VoidCallback onBack;
  final VoidCallback onLocationTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _UpdateBackButton(onPressed: onBack),
        SizedBox(width: 18.w),
        Expanded(
          child: InkWell(
            onTap: onLocationTap,
            borderRadius: BorderRadius.circular(8.r),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 8.h),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      locationName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SizedBox(width: 4.w),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.muted,
                    size: 20.sp,
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: 42.r),
      ],
    );
  }
}

class _QuestionDetailHeader extends StatelessWidget {
  const _QuestionDetailHeader({
    required this.title,
    required this.answeredCount,
    required this.totalQuestions,
    required this.progress,
    required this.onBack,
  });

  final String title;
  final int answeredCount;
  final int totalQuestions;
  final double progress;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _UpdateBackButton(onPressed: onBack),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(top: 2.h),
                child: Column(
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      '$answeredCount of $totalQuestions answered',
                      style: TextStyle(color: AppColors.muted, fontSize: 14.sp),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(width: 42.r),
          ],
        ),
        SizedBox(height: 16.h),
        ClipRRect(
          borderRadius: BorderRadius.circular(999.r),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 8.h,
            backgroundColor: const Color(0xFFE1E5EA),
            color: AppColors.primary,
          ),
        ),
      ],
    );
  }
}

class _UpdateBackButton extends StatelessWidget {
  const _UpdateBackButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12.r),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12.r),
        child: Container(
          height: 42.r,
          width: 42.r,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12.r),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .04),
                blurRadius: 10.r,
                offset: Offset(0, 4.h),
              ),
            ],
          ),
          child: Icon(Icons.chevron_left_rounded, size: 25.sp),
        ),
      ),
    );
  }
}

class _ElectionUpdateTypeOption {
  const _ElectionUpdateTypeOption(this.value, this.label);

  final String value;
  final String label;
}

const _updateTypeOptions = [
  _ElectionUpdateTypeOption(preElectionUpdateType, 'Pre-Election Update'),
  _ElectionUpdateTypeOption(
    electionProcessUpdateType,
    'Election Process Updates',
  ),
  _ElectionUpdateTypeOption(postElectionUpdateType, 'Post-Election Update'),
];

class _ElectionUpdateLocation {
  const _ElectionUpdateLocation({required this.id, required this.name});

  final int id;
  final String name;
}

class _QuestionAnswerCard extends StatelessWidget {
  const _QuestionAnswerCard({
    super.key,
    required this.question,
    required this.answer,
    required this.onAnswer,
    required this.onDescription,
    required this.onEvidenceChanged,
  });

  final QuestionnaireQuestion question;
  final QuestionnaireAnswerDraft? answer;
  final ValueChanged<dynamic> onAnswer;
  final ValueChanged<String> onDescription;
  final ValueChanged<List<String>> onEvidenceChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(14.w, 15.h, 14.w, 14.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            question.wording,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 16.sp,
              fontWeight: FontWeight.w600,
              height: 1.3,
            ),
          ),
          SizedBox(height: 12.h),
          if (question.type == 'single_choice')
            for (final entry in question.options.asMap().entries) ...[
              ElectionUpdateAnswerOption(
                label: entry.value,
                selected: _singleChoiceValue == entry.key,
                onTap: () => onAnswer(entry.key),
              ),
              SizedBox(height: 8.h),
            ]
          else if (question.type == 'multiple_choice')
            for (final entry in question.options.asMap().entries) ...[
              CheckboxListTile(
                value: _multipleChoiceValues.contains(entry.key),
                onChanged: (_) {
                  final selected = {..._multipleChoiceValues};
                  if (selected.contains(entry.key)) {
                    selected.remove(entry.key);
                  } else {
                    selected.add(entry.key);
                  }
                  onAnswer(selected.toList()..sort());
                },
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(entry.value),
              ),
            ]
          else if (question.type == 'time')
            _TimeAnswerField(
              value: answer?.value?.toString() ?? '',
              onTap: () => _pickTime(context),
            )
          else
            TextFormField(
              initialValue: answer?.value?.toString() ?? '',
              keyboardType: question.type == 'number'
                  ? const TextInputType.numberWithOptions(decimal: true)
                  : question.type == 'time'
                  ? TextInputType.datetime
                  : TextInputType.multiline,
              maxLines: question.type == 'text' ? 3 : 1,
              maxLength: question.type == 'text' ? 5000 : null,
              onChanged: onAnswer,
              decoration: InputDecoration(
                hintText: question.type == 'time'
                    ? 'HH:mm'
                    : question.type == 'number'
                    ? 'Enter a number'
                    : 'Enter an answer',
              ),
            ),
          SizedBox(height: 12.h),
          _QuestionFieldLabel(label: 'Description', optional: true),
          SizedBox(height: 6.h),
          TextFormField(
            initialValue: answer?.description ?? '',
            minLines: 3,
            maxLines: 3,
            maxLength: 5000,
            onChanged: onDescription,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            decoration: InputDecoration(
              hintText: 'Add context to your response if any',
              hintStyle: TextStyle(
                color: const Color(0xFF98A2B3),
                fontSize: 14.sp,
              ),
              filled: true,
              fillColor: Colors.white,
              contentPadding: EdgeInsets.fromLTRB(12.w, 10.h, 12.w, 10.h),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          for (final entry
              in answer?.evidencePaths.asMap().entries ??
                  const <MapEntry<int, String>>[]) ...[
            ElectionUpdateEvidencePicker(
              path: entry.value,
              onChanged: (path) {
                final paths = List<String>.from(
                  answer?.evidencePaths ?? const [],
                );
                if (path == null) {
                  paths.removeAt(entry.key);
                } else {
                  paths[entry.key] = path;
                }
                onEvidenceChanged(paths);
              },
            ),
            SizedBox(height: 8.h),
          ],
          if ((answer?.evidencePaths.length ?? 0) < 5)
            ElectionUpdateEvidencePicker(
              path: null,
              onChanged: (path) {
                if (path == null) return;
                final paths = List<String>.from(
                  answer?.evidencePaths ?? const [],
                )..add(path);
                onEvidenceChanged(paths);
              },
            ),
        ],
      ),
    );
  }

  Future<void> _pickTime(BuildContext context) async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _timeOfDay(answer?.value?.toString()) ?? TimeOfDay.now(),
      helpText: 'Select time',
    );
    if (selected == null) return;
    onAnswer(
      '${selected.hour.toString().padLeft(2, '0')}:${selected.minute.toString().padLeft(2, '0')}',
    );
  }

  int? get _singleChoiceValue {
    final value = answer?.value;
    return value is int ? value : int.tryParse(value?.toString() ?? '');
  }

  Set<int> get _multipleChoiceValues {
    final value = answer?.value;
    if (value is! List) return <int>{};
    return value
        .map((item) => int.tryParse(item.toString()))
        .whereType<int>()
        .toSet();
  }
}

class _QuestionFieldLabel extends StatelessWidget {
  const _QuestionFieldLabel({required this.label, this.optional = false});

  final String label;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return RichText(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: AppColors.text,
          fontSize: 14.sp,
          fontWeight: FontWeight.w500,
        ),
        children: [
          if (optional)
            TextSpan(
              text: ' (optional)',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: 14.sp,
                fontWeight: FontWeight.w400,
              ),
            ),
        ],
      ),
    );
  }
}

class _TimeAnswerField extends StatelessWidget {
  const _TimeAnswerField({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hasValue = value.trim().isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12.r),
      child: InputDecorator(
        isEmpty: !hasValue,
        decoration: InputDecoration(
          hintText: 'Select time',
          hintStyle: TextStyle(color: const Color(0xFF98A2B3), fontSize: 14.sp),
          suffixIcon: Icon(
            Icons.access_time_outlined,
            color: AppColors.muted,
            size: 21.sp,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.symmetric(
            horizontal: 12.w,
            vertical: 10.h,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12.r),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
        ),
        child: Text(
          hasValue ? formatTimeString(value) : 'Select time',
          style: TextStyle(
            color: hasValue ? AppColors.text : const Color(0xFF98A2B3),
            fontSize: 14.sp,
          ),
        ),
      ),
    );
  }
}

TimeOfDay? _timeOfDay(String? value) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value?.trim() ?? '');
  if (match == null) return null;
  final hour = int.tryParse(match.group(1)!) ?? -1;
  final minute = int.tryParse(match.group(2)!) ?? -1;
  if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
  return TimeOfDay(hour: hour, minute: minute);
}

class _DataRetryButton extends StatelessWidget {
  const _DataRetryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.refresh_rounded),
        label: Text(label),
      ),
    );
  }
}
