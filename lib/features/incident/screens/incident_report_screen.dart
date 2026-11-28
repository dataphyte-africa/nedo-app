import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../app/theme.dart';
import '../../../core/models/location_option.dart';
import '../../../core/models/polling_unit.dart';
import '../../../core/network/error_message.dart';
import '../../../core/network/queue_decision.dart';
import '../../../core/services/submission_location_service.dart';
import '../../../core/storage/hive_service.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/location_permission_sheet.dart';
import '../../../core/widgets/submission_confirmation_dialog.dart';
import '../../../core/widgets/submission_error_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/location_provider.dart';
import '../../election_report/models/app_election.dart';
import '../../election_report/data/submission_repository.dart';
import '../../election_report/models/offline_submission.dart';
import '../../election_report/providers/election_provider.dart';
import '../../election_report/providers/submission_provider.dart';
import '../../home/providers/dashboard_provider.dart';
import '../models/incident_category.dart';
import '../providers/incident_category_provider.dart';
import '../providers/incident_submission_provider.dart';
import '../widgets/incident_report_components.dart';
import '../widgets/incident_report_search_sheet.dart';
import '../widgets/incident_report_stage_header.dart';
import '../../election_update/widgets/election_update_success_sheet.dart';

class IncidentReportScreen extends ConsumerStatefulWidget {
  const IncidentReportScreen({
    super.key,
    this.offlineSubmissionId,
    this.reportType = electionUpdateFormType,
  });

  final String? offlineSubmissionId;
  final String reportType;

  @override
  ConsumerState<IncidentReportScreen> createState() =>
      _IncidentReportScreenState();
}

class _IncidentReportScreenState extends ConsumerState<IncidentReportScreen>
    with WidgetsBindingObserver {
  // Device speech recognition is session-based, so restart only the native
  // listening session while keeping the transcript accumulated on this page.
  final formKey = GlobalKey<FormState>();
  final description = TextEditingController();
  final incidentTime = TextEditingController();
  final speechToText = SpeechToText();
  final media = <String>[];
  int currentStep = 0;
  String? election;
  String locationType = 'Polling Unit';
  String? location;
  String? category;
  bool loading = false;
  bool transcribingDescription = false;
  bool _speechInitialized = false;
  bool _speechAvailable = false;
  String _speechBaseText = '';
  String _speechCommittedText = '';
  String _speechPartialText = '';
  bool _speechStopRequested = false;
  bool _speechRestartScheduled = false;
  bool _appInBackground = false;
  bool _suppressDraftWrites = false;
  late String reportType;

  bool get _isEditingOffline => widget.offlineSubmissionId != null;

  bool get _isElectionUpdate => reportType == electionUpdateFormType;

  String get _reportTitle =>
      _isElectionUpdate ? 'Election update' : 'Report an Incident';

  bool get _hasValidCategory {
    final selected = category;
    if (selected == null) return false;
    final options =
        ref.read(incidentCategoriesProvider(reportType)).valueOrNull ??
        const <IncidentCategory>[];
    return options.any(
      (option) =>
          option.type == reportType &&
          (option.value == selected ||
              option.label == selected ||
              option.value == _apiKey(selected)),
    );
  }

  bool get _canSubmit =>
      election != null &&
      location != null &&
      _hasValidCategory &&
      incidentTime.text.trim().isNotEmpty &&
      _hasValidDescription &&
      (_isElectionUpdate || media.isNotEmpty);

  bool get _hasValidDescription =>
      (_isElectionUpdate || description.text.trim().isNotEmpty) &&
      description.text.trim().length <= 5000;

  bool get _canContinue {
    switch (currentStep) {
      case 0:
        return election != null && _hasValidCategory && location != null;
      case 1:
        return incidentTime.text.trim().isNotEmpty && _hasValidDescription;
      case 2:
        return _canSubmit;
      default:
        return false;
    }
  }

  String get _draftKey {
    if (_isEditingOffline) {
      return 'incident_report_edit_${widget.offlineSubmissionId}';
    }
    final userId = ref.read(authControllerProvider).user?.id;
    return 'incident_report_${userId ?? 'anonymous'}';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    reportType = normalizeElectionReportFormType(widget.reportType);
    _restore();
    incidentTime.addListener(_onFieldChanged);
    description.addListener(_onFieldChanged);
  }

  void _restore() {
    final draft = HiveService.drafts.get(_draftKey);
    if (draft != null) {
      _restoreValues(draft);
      return;
    }

    final submissionId = widget.offlineSubmissionId;
    if (submissionId == null) return;
    final submission = HiveService.submissions.get(submissionId);
    if (submission == null || submission.type != SubmissionType.incident) {
      return;
    }
    final payload = submission.payload;
    _restoreValues({
      'election': payload['_election_name'],
      'locationType':
          payload['result_source']?.toString() == 'registration_area'
          ? 'Registration Area'
          : 'Polling Unit',
      'reportType': reportType,
      'location': payload['_location_name'],
      'category': payload['category'],
      'incidentTime': payload['incidence_time'],
      'description': payload['description'],
      'media': submission.mediaPaths,
    });
  }

  void _restoreValues(Map<dynamic, dynamic> draft) {
    election = draft['election'] as String?;
    locationType = draft['locationType'] as String? ?? locationType;
    location = draft['location'] as String?;
    category = draft['category'] as String?;
    incidentTime.text = draft['incidentTime']?.toString() ?? '';
    description.text = draft['description']?.toString() ?? '';
    media.addAll(List<String>.from(draft['media'] as List? ?? const []));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    incidentTime
      ..removeListener(_onFieldChanged)
      ..dispose();
    description
      ..removeListener(_onFieldChanged)
      ..dispose();
    speechToText.stop();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isBackground =
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached;
    _appInBackground = isBackground;
    if (isBackground && transcribingDescription) {
      unawaited(_stopSpeechForBackground());
    }
  }

  void _onFieldChanged() {
    if (_suppressDraftWrites) return;
    setState(_saveDraft);
  }

  void _saveDraft() {
    if (_suppressDraftWrites) return;
    HiveService.drafts.put(_draftKey, {
      'election': election,
      'locationType': locationType,
      'reportType': reportType,
      'location': location,
      'category': category,
      'incidentTime': incidentTime.text,
      'description': description.text,
      'media': media,
    });
  }

  Map<String, dynamic> _payload({
    required List<AppElection> elections,
    required List<PollingUnit> pollingUnits,
    required List<LocationOption> registrationAreas,
  }) {
    final eligibleCycles = _isElectionUpdate
        ? elections
        : elections.where((item) => item.isOpen).toList();
    final selectedCycle = eligibleCycles
        .where((item) => item.name == election)
        .firstOrNull;
    final firstOpenCycle = eligibleCycles
        .where((item) => item.isOpen)
        .firstOrNull;
    final electionCycleId = (selectedCycle ?? firstOpenCycle)?.id;
    final pollingUnit = pollingUnits
        .where((item) => item.displayName == location)
        .firstOrNull;
    final registrationArea = registrationAreas
        .where((item) => item.name == location)
        .firstOrNull;
    final registrationAreaId = locationType == 'Polling Unit'
        ? pollingUnit?.registrationAreaId
        : registrationArea?.id;

    return {
      if (electionCycleId != null) 'election_cycle_id': electionCycleId,
      'result_source': locationType == 'Polling Unit'
          ? 'polling_unit'
          : 'registration_area',
      if (pollingUnit != null) 'polling_unit_id': pollingUnit.id,
      if (registrationAreaId != null)
        'registration_area_id': registrationAreaId,
      'category': category ?? '',
      'form_type': normalizeElectionReportFormType(reportType),
      '_idempotency_key': generateIdempotencyKey(),
      'description': description.text,
      'incidence_time': incidentTime.text,
      if (election != null) '_election_cycle_name': election,
      if (election != null) '_election_name': election,
      if (location != null) '_location_name': location,
    };
  }

  String _apiKey(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }

  String? _descriptionError(String? value) {
    final text = value?.trim() ?? '';
    if (!_isElectionUpdate && text.isEmpty) {
      return 'Description is required';
    }
    if (text.length > 5000) {
      return 'Description must not exceed 5000 characters';
    }
    return null;
  }

  Future<void> _resetForm() async {
    _suppressDraftWrites = true;
    setState(() {
      currentStep = 0;
      election = null;
      reportType = normalizeElectionReportFormType(widget.reportType);
      locationType = 'Polling Unit';
      location = null;
      category = null;
      media.clear();
      incidentTime.clear();
      description.clear();
    });
    try {
      await HiveService.drafts.delete(_draftKey);
    } finally {
      _suppressDraftWrites = false;
    }
  }

  Future<bool> _ensureSpeechRecognition() async {
    if (_speechInitialized) return _speechAvailable;
    _speechInitialized = true;
    _speechAvailable = await speechToText.initialize(
      onStatus: (status) {
        if (!mounted || status != 'notListening') return;
        if (transcribingDescription) {
          _commitSpeechPartial();
          if (!_speechStopRequested && !_appInBackground) {
            unawaited(_restartSpeechRecognition());
          } else {
            setState(() {
              transcribingDescription = false;
              _saveDraft();
            });
          }
        }
      },
      onError: (error) {
        if (!mounted) return;
        _commitSpeechPartial();
        _speechStopRequested = true;
        setState(() => transcribingDescription = false);
        AppToast.error(context, 'Speech recognition stopped. Try again.');
      },
    );
    return _speechAvailable;
  }

  Future<void> _startDescriptionTranscription() async {
    if (transcribingDescription || loading) return;
    final available = await _ensureSpeechRecognition();
    if (!available) {
      if (!mounted) return;
      AppToast.error(context, 'Speech recognition is not available.');
      return;
    }
    if (!mounted) return;
    _speechBaseText = description.text.trim();
    _speechCommittedText = '';
    _speechPartialText = '';
    _speechStopRequested = false;
    _speechRestartScheduled = false;
    _appInBackground = false;
    setState(() => transcribingDescription = true);
    await _listenForSpeech();
    if (!mounted || speechToText.isListening) return;
    if (!_speechStopRequested && !_appInBackground) {
      await _restartSpeechRecognition();
    }
  }

  Future<void> _stopDescriptionTranscription() async {
    _speechStopRequested = true;
    _commitSpeechPartial();
    await speechToText.stop();
    if (!mounted) return;
    setState(() {
      transcribingDescription = false;
      _saveDraft();
    });
  }

  Future<void> _stopSpeechForBackground() async {
    _speechStopRequested = true;
    _commitSpeechPartial();
    await speechToText.stop();
    if (!mounted) return;
    setState(() {
      transcribingDescription = false;
      _saveDraft();
    });
  }

  Future<void> _listenForSpeech() async {
    if (!mounted ||
        !transcribingDescription ||
        _speechStopRequested ||
        _appInBackground) {
      return;
    }
    try {
      await speechToText.listen(
        onResult: _onSpeechResult,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          listenFor: Duration(minutes: 5),
          pauseFor: Duration(seconds: 10),
          autoPunctuation: true,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      _speechStopRequested = true;
      setState(() => transcribingDescription = false);
      AppToast.error(context, 'Speech recognition stopped. Try again.');
    }
  }

  Future<void> _restartSpeechRecognition() async {
    if (_speechRestartScheduled ||
        !mounted ||
        !transcribingDescription ||
        _speechStopRequested ||
        _appInBackground) {
      return;
    }
    _speechRestartScheduled = true;
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted ||
        !transcribingDescription ||
        _speechStopRequested ||
        _appInBackground) {
      _speechRestartScheduled = false;
      return;
    }
    _speechPartialText = '';
    try {
      await _listenForSpeech();
    } finally {
      _speechRestartScheduled = false;
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();
    if (words.isEmpty) return;
    if (result.finalResult) {
      _speechCommittedText = _appendSpeechText(_speechCommittedText, words);
      _speechPartialText = '';
    } else {
      _speechPartialText = _partialSpeechText(words);
    }
    _updateSpeechDescription();
  }

  void _commitSpeechPartial() {
    if (_speechPartialText.isEmpty) return;
    _speechCommittedText = _appendSpeechText(
      _speechCommittedText,
      _speechPartialText,
    );
    _speechPartialText = '';
    _updateSpeechDescription();
  }

  void _updateSpeechDescription() {
    final transcript = _joinSpeechText(
      _speechBaseText,
      _joinSpeechText(_speechCommittedText, _speechPartialText),
    );
    description.value = TextEditingValue(
      text: transcript,
      selection: TextSelection.collapsed(offset: transcript.length),
    );
  }

  String _partialSpeechText(String words) {
    final committed = _speechCommittedText.trim();
    if (committed.isEmpty) return words;
    if (words.toLowerCase() == committed.toLowerCase()) return '';
    final committedPrefix = RegExp(
      '^${RegExp.escape(committed)}(?:\\s+|\u0024)',
      caseSensitive: false,
    );
    return words.replaceFirst(committedPrefix, '').trim();
  }

  String _appendSpeechText(String first, String second) {
    final left = first.trim();
    final right = second.trim();
    if (left.isEmpty) return right;
    if (right.isEmpty) return left;

    final leftWords = left.split(RegExp(r'\s+'));
    final rightWords = right.split(RegExp(r'\s+'));
    final maxOverlap = leftWords.length < rightWords.length
        ? leftWords.length
        : rightWords.length;
    for (var overlap = maxOverlap; overlap > 0; overlap--) {
      final leftSuffix = leftWords.sublist(leftWords.length - overlap);
      final rightPrefix = rightWords.sublist(0, overlap);
      if (List.generate(
            overlap,
            (index) => leftSuffix[index].toLowerCase(),
          ).join(' ') ==
          List.generate(
            overlap,
            (index) => rightPrefix[index].toLowerCase(),
          ).join(' ')) {
        return _joinSpeechText(left, rightWords.skip(overlap).join(' '));
      }
    }
    return _joinSpeechText(left, right);
  }

  String _joinSpeechText(String first, String second) {
    final left = first.trim();
    final right = second.trim();
    if (left.isEmpty) return right;
    if (right.isEmpty) return left;
    return '$left $right';
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );
    if (picked == null || !mounted) {
      return;
    }
    final hour = picked.hourOfPeriod == 0 ? 12 : picked.hourOfPeriod;
    final period = picked.period == DayPeriod.am ? 'AM' : 'PM';
    incidentTime.text =
        '${hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')} $period';
    _saveDraft();
  }

  Future<void> _submit() async {
    if (election == null || !_hasValidCategory) {
      setState(() => currentStep = 0);
      await showSubmissionErrorDialog(
        context,
        'Select an election and report category.',
      );
      return;
    }
    if (location == null) {
      setState(() => currentStep = 0);
      await showSubmissionErrorDialog(context, 'Select the report location.');
      return;
    }
    if (incidentTime.text.trim().isEmpty || !_hasValidDescription) {
      setState(() => currentStep = 1);
      await showSubmissionErrorDialog(
        context,
        _isElectionUpdate
            ? 'Enter the report time and a valid description.'
            : 'Enter the report time and a description.',
      );
      return;
    }
    if (!_isElectionUpdate && media.isEmpty) {
      setState(() => currentStep = 2);
      await showSubmissionErrorDialog(
        context,
        'Add at least one media attachment before submitting.',
      );
      return;
    }
    if (!formKey.currentState!.validate()) {
      setState(() => currentStep = 0);
      await showSubmissionErrorDialog(
        context,
        'Review the required report details.',
      );
      return;
    }
    if (!_isEditingOffline &&
        !await confirmSubmission(context, submissionName: 'report')) {
      return;
    }
    if (!mounted) return;
    setState(() => loading = true);
    final lgaId = int.tryParse(
      ref.read(authControllerProvider).user?.lgaId ?? '',
    );
    late final List<AppElection> elections;
    late final List<PollingUnit> pollingUnits;
    late final List<LocationOption> registrationAreas;
    try {
      elections = await ref.read(electionsProvider.future);
      if (locationType == 'Polling Unit') {
        pollingUnits = await ref.read(pollingUnitsProvider(lgaId).future);
        registrationAreas = const [];
      } else {
        pollingUnits = const [];
        registrationAreas = await ref.read(
          registrationAreasProvider(lgaId).future,
        );
      }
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
    final payload = _payload(
      elections: elections,
      pollingUnits: pollingUnits,
      registrationAreas: registrationAreas,
    );
    final hasLocationId =
        payload.containsKey('polling_unit_id') ||
        payload.containsKey('registration_area_id');
    if (!payload.containsKey('election_cycle_id') || !hasLocationId) {
      setState(() => loading = false);
      await showSubmissionErrorDialog(
        context,
        'The selected election or location is no longer available. Please select it again.',
      );
      return;
    }
    try {
      final coordinates = await const SubmissionLocationService()
          .currentCoordinates();
      payload.addAll(coordinates.toPayload());
    } catch (error) {
      if (mounted) {
        setState(() => loading = false);
        await showSubmissionErrorDialog(context, errorMessage(error));
      }
      return;
    }
    if (_isEditingOffline) {
      try {
        await ref
            .read(submissionsProvider.notifier)
            .updateOffline(
              id: widget.offlineSubmissionId!,
              payload: payload,
              mediaPaths: List.of(media),
            );
        await HiveService.drafts.delete(_draftKey);
        if (mounted) {
          AppToast.success(context, 'Saved changes locally.');
          context.pop();
        }
      } catch (error) {
        if (mounted) {
          await showSubmissionErrorDialog(context, errorMessage(error));
        }
      } finally {
        if (mounted) setState(() => loading = false);
      }
      return;
    }
    final user = ref.read(authControllerProvider).user;
    final submission = OfflineSubmission(
      id: 'incident-${DateTime.now().microsecondsSinceEpoch}',
      type: SubmissionType.incident,
      payload: payload,
      mediaPaths: List.of(media),
      status: SubmissionStatus.offline,
      createdAt: DateTime.now(),
      userId: user?.id,
    );
    try {
      final repository = ref.read(submissionRepositoryProvider);
      if (_isElectionUpdate) {
        await repository
            .submitElectionUpdate(submission.payload, submission.mediaPaths)
            .timeout(submissionSendTimeout);
      } else {
        await repository
            .submitIncident(submission.payload, submission.mediaPaths)
            .timeout(submissionSendTimeout);
      }
      ref.invalidate(
        incidentSubmissionsProvider(
          IncidentSubmissionQuery(formType: reportType),
        ),
      );
      ref.invalidate(dashboardProvider);
      if (mounted) {
        await _resetForm();
        if (!mounted) return;
        await showReportSuccessSheet(
          context,
          reportTitle: _reportTitle,
          reportLabel: _isElectionUpdate ? null : 'incident',
        );
        if (mounted) context.go('/incident');
      }
    } catch (error) {
      if (shouldQueueSubmission(error)) {
        await ref.read(submissionsProvider.notifier).saveOffline(submission);
        if (mounted) {
          AppToast.info(
            context,
            '$_reportTitle queued. You can create another one, and it will upload when you are online.',
          );
          await _resetForm();
          if (mounted) {
            context.go(_isElectionUpdate ? '/updates' : '/incident');
          }
        }
      } else if (mounted) {
        setState(() => loading = false);
        await showSubmissionErrorDialog(context, errorMessage(error));
      }
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  void _nextStep() {
    if (!_canContinue) {
      return;
    }
    if (currentStep == 1) {
      final error = _descriptionError(description.text);
      if (error != null) {
        formKey.currentState?.validate();
        AppToast.error(context, error);
        return;
      }
    }
    if (currentStep < 2) {
      setState(() => currentStep += 1);
    }
  }

  void _previousStep() {
    if (currentStep == 0) {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
      return;
    }
    setState(() => currentStep -= 1);
  }

  Future<void> _selectElection(List<String> names) async {
    if (names.isEmpty) return;
    final selected = await showIncidentReportSearchSheet(
      context,
      title: 'Select election cycle',
      searchHint: 'Search election cycle',
      items: names,
      selectedValue: election,
    );
    if (selected == null || !mounted) return;
    setState(() {
      election = selected;
      _saveDraft();
    });
  }

  Future<void> _selectCategory(List<IncidentCategory> options) async {
    if (options.isEmpty) return;
    final labels = options.map((option) => option.label).toList();
    final selectedLabel = options
        .where(
          (option) =>
              option.value == category ||
              option.label == category ||
              option.value == _apiKey(category ?? ''),
        )
        .map((option) => option.label)
        .firstOrNull;
    final selected = await showIncidentReportSearchSheet(
      context,
      title: 'Select incident type',
      searchHint: 'Search incident',
      items: labels,
      selectedValue: selectedLabel,
    );
    if (selected == null || !mounted) return;
    setState(() {
      category = options
          .where((option) => option.label == selected)
          .map((option) => option.value)
          .firstOrNull;
      _saveDraft();
    });
  }

  Future<void> _selectLocation(List<String> locations) async {
    if (locations.isEmpty) return;
    final isPollingUnit = locationType == 'Polling Unit';
    final selected = await showIncidentReportSearchSheet(
      context,
      title: isPollingUnit ? 'Select polling unit' : 'Select registration area',
      searchHint: isPollingUnit
          ? 'Search polling unit'
          : 'Search registration area',
      items: locations,
      selectedValue: location,
    );
    if (selected == null || !mounted) return;
    setState(() {
      location = selected;
      _saveDraft();
    });
  }

  Widget _stageIntro(String title, String descriptionText) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: AppColors.text,
            fontSize: 29.sp,
            fontWeight: FontWeight.w700,
            height: 1.12,
          ),
        ),
        SizedBox(height: 10.h),
        Text(
          descriptionText,
          style: TextStyle(
            color: AppColors.muted,
            fontSize: 16.sp,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _buildInformationStage({
    required AsyncValue<List<AppElection>> electionsAsync,
    required List<String> electionNames,
    required AsyncValue<List<IncidentCategory>> categoriesAsync,
    required List<IncidentCategory> categoryOptions,
    required String? selectedCategoryLabel,
    required List<String> locations,
    required AsyncValue<List<PollingUnit>> pollingUnitsAsync,
    required AsyncValue<List<LocationOption>> registrationAreasAsync,
    required int? lgaId,
  }) {
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 28.h),
      children: [
        _stageIntro(
          'Incident Information',
          'Tell us about the incident, what happened, where, and when.',
        ),
        SizedBox(height: 28.h),
        IncidentReportSelectField(
          label: 'Election cycle',
          value: election,
          placeholder: electionsAsync.isLoading
              ? 'Loading election cycles'
              : 'Select election cycle',
          highlighted: true,
          onTap: electionNames.isEmpty
              ? null
              : () => _selectElection(electionNames),
        ),
        if (electionsAsync.hasError)
          _DataRetryButton(
            label: 'Retry loading election cycles',
            onPressed: () => ref.invalidate(electionsProvider),
          ),
        SizedBox(height: 24.h),
        Text(
          'Incident type',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 16.sp,
            fontWeight: FontWeight.w600,
          ),
        ),
        SizedBox(height: 8.h),
        IncidentReportSelectField(
          label: 'Incident type',
          value: selectedCategoryLabel,
          placeholder: categoriesAsync.isLoading
              ? 'Loading incident types'
              : 'Select incident',
          insideLabel: false,
          onTap: categoryOptions.isEmpty
              ? null
              : () => _selectCategory(categoryOptions),
        ),
        if (categoriesAsync.hasError)
          _DataRetryButton(
            label: 'Retry loading incident types',
            onPressed: () =>
                ref.invalidate(incidentCategoriesProvider(reportType)),
          ),
        SizedBox(height: 26.h),
        Text(
          'Where did the incident occur?',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 12.h),
        IncidentLocationToggle(
          value: locationType,
          onChanged: (value) => setState(() {
            locationType = value;
            location = null;
            _saveDraft();
          }),
        ),
        SizedBox(height: 24.h),
        Text(
          locationType == 'Polling Unit' ? 'Polling unit' : 'Registration area',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 8.h),
        IncidentReportSelectField(
          label: locationType == 'Polling Unit'
              ? 'Polling unit'
              : 'Registration area',
          value: location,
          placeholder: locationType == 'Polling Unit'
              ? (pollingUnitsAsync.isLoading
                    ? 'Loading polling units'
                    : 'Select unit')
              : (registrationAreasAsync.isLoading
                    ? 'Loading registration areas'
                    : 'Select area'),
          insideLabel: false,
          onTap: locations.isEmpty ? null : () => _selectLocation(locations),
        ),
        if (pollingUnitsAsync.hasError || registrationAreasAsync.hasError)
          _DataRetryButton(
            label: 'Retry loading locations',
            onPressed: () {
              ref.invalidate(pollingUnitsProvider(lgaId));
              ref.invalidate(registrationAreasProvider(lgaId));
            },
          ),
      ],
    );
  }

  Widget _buildDetailsStage() {
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 28.h),
      children: [
        _stageIntro(
          'Incident Details',
          'Add the time and a clear description of what happened.',
        ),
        SizedBox(height: 28.h),
        TextFormField(
          controller: incidentTime,
          readOnly: true,
          onTap: _pickTime,
          validator: (value) =>
              value == null || value.isEmpty ? 'Required' : null,
          decoration: InputDecoration(
            labelText: 'Time of incident',
            suffixIcon: Icon(Icons.schedule_rounded, size: 21.sp),
          ),
        ),
        SizedBox(height: 22.h),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: RichText(
                text: TextSpan(
                  text: 'Description',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 14.sp,
                    fontWeight: FontWeight.w500,
                  ),
                  children: [
                    if (!_isElectionUpdate)
                      const TextSpan(
                        text: ' *',
                        style: TextStyle(color: Colors.red),
                      ),
                  ],
                ),
              ),
            ),
            OutlinedButton.icon(
              onPressed: transcribingDescription
                  ? _stopDescriptionTranscription
                  : _startDescriptionTranscription,
              icon: Icon(
                transcribingDescription
                    ? Icons.stop_rounded
                    : Icons.mic_none_rounded,
                size: 15.sp,
              ),
              label: Text(
                transcribingDescription ? 'Stop voice' : 'Use voice',
                style: TextStyle(fontSize: 12.sp, fontWeight: FontWeight.w600),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: transcribingDescription
                    ? AppColors.danger
                    : AppColors.primary,
                backgroundColor: transcribingDescription
                    ? AppColors.danger.withValues(alpha: .06)
                    : AppColors.primary.withValues(alpha: .06),
                padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: BorderSide(
                  color: transcribingDescription
                      ? AppColors.danger.withValues(alpha: .35)
                      : AppColors.primary.withValues(alpha: .3),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999.r),
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: 6.h),
        TextFormField(
          controller: description,
          maxLines: 7,
          validator: _descriptionError,
          style: TextStyle(color: AppColors.text, fontSize: 14.sp),
          decoration: InputDecoration(
            hintText: 'Add context about the event here',
            hintStyle: TextStyle(
              color: const Color(0xFF98A2B3),
              fontSize: 14.sp,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 12.w,
              vertical: 12.h,
            ),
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
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: AppColors.danger),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12.r),
              borderSide: const BorderSide(color: AppColors.danger, width: 1.4),
            ),
          ),
        ),
        if (transcribingDescription)
          Padding(
            padding: EdgeInsets.only(top: 8.h),
            child: Text(
              'Listening… speak clearly. Your words will be added to the description.',
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 12.sp,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildReviewStage({required String? selectedCategoryLabel}) {
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 28.h),
      children: [
        _stageIntro(
          'Review Your Report',
          'Review your incident details and evidence for accuracy before submitting.',
        ),
        SizedBox(height: 24.h),
        IncidentReportSelectField(
          label: 'Election cycle',
          value: election,
          placeholder: 'Select election cycle',
          highlighted: true,
          onTap: () => setState(() => currentStep = 0),
        ),
        SizedBox(height: 16.h),
        IncidentReviewCard(
          title: 'Incident Information',
          onEdit: () => setState(() => currentStep = 0),
          child: Column(
            children: [
              IncidentReviewRow(
                label: 'Incident type',
                value: selectedCategoryLabel ?? 'Not selected',
              ),
              IncidentReviewRow(
                label: locationType == 'Polling Unit'
                    ? 'Polling unit'
                    : 'Registration area',
                value: location ?? 'Not selected',
              ),
              IncidentReviewRow(label: 'Time', value: incidentTime.text),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        IncidentReviewCard(
          title: 'Incident Description',
          onEdit: () => setState(() => currentStep = 1),
          child: Text(
            description.text.trim().isEmpty
                ? 'No description provided.'
                : description.text.trim(),
            style: TextStyle(
              color: AppColors.muted,
              fontSize: 14.sp,
              height: 1.45,
            ),
          ),
        ),
        SizedBox(height: 16.h),
        IncidentSupportingDocuments(
          media: media,
          requiredMedia: !_isElectionUpdate,
          onChanged: (value) => setState(() {
            media
              ..clear()
              ..addAll(value);
            _saveDraft();
          }),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final lgaId = int.tryParse(user?.lgaId ?? '');
    final electionsAsync = ref.watch(electionsProvider);
    final allElectionOptions =
        electionsAsync.valueOrNull ?? const <AppElection>[];
    final electionOptions = _isElectionUpdate
        ? allElectionOptions
        : allElectionOptions.where((cycle) => cycle.isOpen).toList();
    final electionNames = electionOptions
        .map((election) => election.name)
        .toList();
    final firstOpenCycle = electionOptions
        .where((cycle) => cycle.isOpen)
        .firstOrNull;
    if (election == null && firstOpenCycle != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || election != null) return;
        setState(() {
          election = firstOpenCycle.name;
          _saveDraft();
        });
      });
    }
    final categoriesAsync = ref.watch(incidentCategoriesProvider(reportType));
    final categoryOptions =
        (categoriesAsync.valueOrNull ?? const <IncidentCategory>[])
            .where((item) => item.type == reportType)
            .toList();
    final selectedCategoryLabel = categoryOptions
        .where(
          (option) =>
              option.value == category ||
              option.label == category ||
              option.value == _apiKey(category ?? ''),
        )
        .map((option) => option.label)
        .firstOrNull;
    final pollingUnitsAsync = ref.watch(pollingUnitsProvider(lgaId));
    final pollingUnitNames =
        (pollingUnitsAsync.valueOrNull ?? const <PollingUnit>[])
            .map((unit) => unit.displayName)
            .toList();
    final registrationAreasAsync = ref.watch(registrationAreasProvider(lgaId));
    final registrationAreaNames =
        (registrationAreasAsync.valueOrNull ?? const <LocationOption>[])
            .map((area) => area.name)
            .toList();
    final locations = locationType == 'Polling Unit'
        ? pollingUnitNames
        : registrationAreaNames;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
        child: Form(
          key: formKey,
          onChanged: _saveDraft,
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(24.w, 14.h, 24.w, 0),
                child: IncidentReportStageHeader(
                  title: _reportTitle,
                  step: currentStep + 1,
                  totalSteps: 3,
                  onBack: _previousStep,
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: currentStep,
                  children: [
                    _buildInformationStage(
                      electionsAsync: electionsAsync,
                      electionNames: electionNames,
                      categoriesAsync: categoriesAsync,
                      categoryOptions: categoryOptions,
                      selectedCategoryLabel: selectedCategoryLabel,
                      locations: locations,
                      pollingUnitsAsync: pollingUnitsAsync,
                      registrationAreasAsync: registrationAreasAsync,
                      lgaId: lgaId,
                    ),
                    _buildDetailsStage(),
                    _buildReviewStage(
                      selectedCategoryLabel: selectedCategoryLabel,
                    ),
                  ],
                ),
              ),
              IncidentReportActionBar(
                onPrevious: _previousStep,
                onPrimary: currentStep == 2 ? _submit : _nextStep,
                primaryLabel: currentStep == 2
                    ? (_isEditingOffline ? 'Save changes' : 'Submit Report')
                    : 'Save & continue',
                primaryLoading: loading,
                primaryEnabled: loading
                    ? false
                    : currentStep == 2
                    ? _canSubmit
                    : _canContinue,
              ),
            ],
          ),
        ),
      ),
    );
  }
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
