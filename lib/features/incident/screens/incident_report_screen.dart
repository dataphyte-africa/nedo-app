import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../app/theme.dart';
import '../../../core/models/location_option.dart';
import '../../../core/models/polling_unit.dart';
import '../../../core/network/error_message.dart';
import '../../../core/network/queue_decision.dart';
import '../../../core/services/submission_location_service.dart';
import '../../../core/storage/hive_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/media_picker.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/submission_confirmation_dialog.dart';
import '../../../core/widgets/submission_error_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/location_provider.dart';
import '../../election_report/models/app_election.dart';
import '../../election_report/models/offline_submission.dart';
import '../../election_report/providers/election_provider.dart';
import '../../election_report/providers/submission_provider.dart';
import '../../home/providers/dashboard_provider.dart';
import '../models/incident_category.dart';
import '../providers/incident_category_provider.dart';
import '../providers/incident_submission_provider.dart';

class IncidentReportScreen extends ConsumerStatefulWidget {
  const IncidentReportScreen({super.key, this.offlineSubmissionId});

  final String? offlineSubmissionId;

  @override
  ConsumerState<IncidentReportScreen> createState() =>
      _IncidentReportScreenState();
}

class _IncidentReportScreenState extends ConsumerState<IncidentReportScreen> {
  final formKey = GlobalKey<FormState>();
  final description = TextEditingController();
  final incidentTime = TextEditingController();
  final audioRecorder = AudioRecorder();
  final media = <String>[];
  int currentStep = 0;
  String? election;
  String locationType = 'Polling Unit';
  String? location;
  String? category;
  String? audioPath;
  Timer? recordingTimer;
  Duration recordingDuration = Duration.zero;
  bool loading = false;
  bool recordingAudio = false;
  bool _suppressDraftWrites = false;
  String reportType = electionUpdateFormType;

  bool get _isEditingOffline => widget.offlineSubmissionId != null;

  bool get _hasValidCategory {
    final selected = category;
    if (selected == null) return false;
    final options =
        ref.read(incidentCategoriesProvider).valueOrNull ??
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
      description.text.trim().isNotEmpty &&
      !recordingAudio;

  bool get _canContinue {
    switch (currentStep) {
      case 0:
        return election != null && _hasValidCategory;
      case 1:
        return location != null;
      case 2:
        return incidentTime.text.trim().isNotEmpty &&
            description.text.trim().isNotEmpty &&
            !recordingAudio;
      case 3:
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
      'reportType': payload['form_type'],
      'location': payload['_location_name'],
      'category': payload['category'],
      'incidentTime': payload['incidence_time'],
      'description': payload['description'],
      'media': submission.mediaPaths,
      'audioPath': payload['_recorded_audio_path'],
    });
  }

  void _restoreValues(Map<dynamic, dynamic> draft) {
    election = draft['election'] as String?;
    locationType = draft['locationType'] as String? ?? locationType;
    reportType = normalizeElectionReportFormType(draft['reportType']);
    location = draft['location'] as String?;
    category = draft['category'] as String?;
    incidentTime.text = draft['incidentTime']?.toString() ?? '';
    description.text = draft['description']?.toString() ?? '';
    media.addAll(List<String>.from(draft['media'] as List? ?? const []));
    final savedAudioPath = draft['audioPath']?.toString();
    audioPath =
        savedAudioPath != null &&
            savedAudioPath.isNotEmpty &&
            File(savedAudioPath).existsSync()
        ? savedAudioPath
        : null;
    if (savedAudioPath != null &&
        savedAudioPath.isNotEmpty &&
        audioPath == null) {
      draft['audioPath'] = null;
      HiveService.drafts.put(_draftKey, draft);
    }
  }

  @override
  void dispose() {
    incidentTime
      ..removeListener(_onFieldChanged)
      ..dispose();
    description
      ..removeListener(_onFieldChanged)
      ..dispose();
    recordingTimer?.cancel();
    audioRecorder.dispose();
    super.dispose();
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
      'audioPath': audioPath,
    });
  }

  Map<String, dynamic> _payload({
    required List<AppElection> elections,
    required List<PollingUnit> pollingUnits,
    required List<LocationOption> registrationAreas,
  }) {
    final electionId = elections
        .where((item) => item.name == election)
        .map((item) => item.id)
        .firstOrNull;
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
      if (electionId != null) 'election_id': electionId,
      'result_source': locationType == 'Polling Unit'
          ? 'polling_unit'
          : 'registration_area',
      if (pollingUnit != null) 'polling_unit_id': pollingUnit.id,
      if (registrationAreaId != null)
        'registration_area_id': registrationAreaId,
      'category': _apiKey(category ?? ''),
      'form_type': normalizeElectionReportFormType(reportType),
      'description': description.text,
      'incidence_time': incidentTime.text,
      if (election != null) '_election_name': election,
      if (location != null) '_location_name': location,
      if (audioPath != null && audioPath!.isNotEmpty)
        '_recorded_audio_path': audioPath,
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
    if (text.isEmpty) return 'Required';
    if (text.length < 10) {
      return 'Description must be at least 10 characters';
    }
    return null;
  }

  Future<void> _resetForm({required bool deleteAudioFile}) async {
    final previousAudioPath = audioPath;
    _suppressDraftWrites = true;
    recordingTimer?.cancel();
    setState(() {
      currentStep = 0;
      election = null;
      reportType = electionUpdateFormType;
      locationType = 'Polling Unit';
      location = null;
      category = null;
      audioPath = null;
      recordingDuration = Duration.zero;
      recordingAudio = false;
      media.clear();
      incidentTime.clear();
      description.clear();
    });
    try {
      await HiveService.drafts.delete(_draftKey);
      if (deleteAudioFile) await _deleteAudioFile(previousAudioPath);
    } finally {
      _suppressDraftWrites = false;
    }
  }

  Future<void> _startAudioRecording() async {
    if (recordingAudio || loading) return;
    final hasPermission = await audioRecorder.hasPermission();
    if (!hasPermission) {
      if (mounted) {
        AppToast.error(context, 'Microphone permission is required.');
      }
      return;
    }

    await _deleteAudioFile(audioPath);
    if (mounted) {
      setState(() {
        audioPath = null;
        _saveDraft();
      });
    }

    final directory = await getApplicationDocumentsDirectory();
    final path =
        '${directory.path}/incident_audio_${DateTime.now().microsecondsSinceEpoch}.m4a';
    await audioRecorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc, numChannels: 1),
      path: path,
    );

    recordingTimer?.cancel();
    if (!mounted) return;
    setState(() {
      recordingAudio = true;
      recordingDuration = Duration.zero;
    });
    recordingTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        recordingDuration += const Duration(seconds: 1);
      });
    });
  }

  Future<void> _stopAudioRecording() async {
    if (!recordingAudio) return;
    final path = await audioRecorder.stop();
    recordingTimer?.cancel();
    if (!mounted) return;
    setState(() {
      recordingAudio = false;
      audioPath = path;
      recordingDuration = Duration.zero;
      _saveDraft();
    });
  }

  Future<void> _removeAudioRecording() async {
    await _deleteAudioFile(audioPath);
    if (!mounted) return;
    setState(() {
      audioPath = null;
      _saveDraft();
    });
  }

  Future<void> _deleteAudioFile(String? path) async {
    if (path == null || path.isEmpty) return;
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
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
      setState(() => currentStep = 1);
      await showSubmissionErrorDialog(context, 'Select the report location.');
      return;
    }
    if (recordingAudio) {
      setState(() => currentStep = 2);
      await showSubmissionErrorDialog(
        context,
        'Stop the audio recording before submitting.',
      );
      return;
    }
    if (incidentTime.text.trim().isEmpty ||
        description.text.trim().length < 10) {
      setState(() => currentStep = 2);
      await showSubmissionErrorDialog(
        context,
        'Enter the report time and a valid description.',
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
        await showSubmissionErrorDialog(context, errorMessage(error));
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
    if (!payload.containsKey('election_id') || !hasLocationId) {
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
      await ref
          .read(submissionRepositoryProvider)
          .submitIncident(submission.payload, submission.mediaPaths);
      ref.invalidate(incidentSubmissionsProvider(reportType));
      ref.invalidate(dashboardProvider);
      if (mounted) {
        AppToast.success(context, 'Report submitted.');
        await _resetForm(deleteAudioFile: true);
        if (!mounted) return;
        context.go('/incident');
      }
    } catch (error) {
      if (shouldQueueSubmission(error)) {
        await ref.read(submissionsProvider.notifier).saveOffline(submission);
        if (mounted) {
          AppToast.info(
            context,
            'Report queued. You can create another one, and it will upload when you are online.',
          );
          await _resetForm(deleteAudioFile: false);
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
    if (currentStep == 2) {
      final error = _descriptionError(description.text);
      if (error != null) {
        formKey.currentState?.validate();
        AppToast.error(context, error);
        return;
      }
    }
    if (currentStep < 3) {
      setState(() => currentStep += 1);
    }
  }

  void _previousStep() {
    if (currentStep == 0) {
      return;
    }
    setState(() => currentStep -= 1);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final lgaId = int.tryParse(user?.lgaId ?? '');
    final electionsAsync = ref.watch(electionsProvider);
    final electionOptions = electionsAsync.valueOrNull ?? const <AppElection>[];
    final electionNames = electionOptions
        .map((election) => election.name)
        .toList();
    final categoriesAsync = ref.watch(incidentCategoriesProvider);
    final categoryOptions =
        (categoriesAsync.valueOrNull ?? const <IncidentCategory>[])
            .where((category) => category.type == reportType)
            .toList();
    final categoryLabels = categoryOptions
        .map((category) => category.label)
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
    final pollingUnitNames = (pollingUnitsAsync.valueOrNull ?? const [])
        .map((unit) => unit.displayName)
        .toList();
    final registrationAreasAsync = ref.watch(registrationAreasProvider(lgaId));
    final registrationAreaNames =
        (registrationAreasAsync.valueOrNull ?? const [])
            .map((area) => area.name)
            .toList();
    final locations = locationType == 'Polling Unit'
        ? pollingUnitNames
        : registrationAreaNames;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditingOffline ? 'Edit saved report' : 'Updates/Incidents',
        ),
      ),
      body: Form(
        key: formKey,
        onChanged: _saveDraft,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: _IncidentStepTracker(currentStep: currentStep),
            ),
            Expanded(
              child: IndexedStack(
                index: currentStep,
                children: [
                  _StepScrollView(
                    children: [
                      const _DraftNotice(),
                      const SizedBox(height: 22),
                      const SectionHeader('Report details'),
                      const SizedBox(height: 12),
                      _ReportTypeSelector(
                        value: reportType,
                        onChanged: (value) => setState(() {
                          reportType = value;
                          category = null;
                          _saveDraft();
                        }),
                      ),
                      const SizedBox(height: 14),
                      AppDropdown(
                        label: electionsAsync.isLoading
                            ? 'Loading elections'
                            : 'Select election',
                        items: electionNames,
                        value: election,
                        required: true,
                        onChanged: electionNames.isEmpty
                            ? null
                            : (value) => setState(() {
                                election = value;
                                _saveDraft();
                              }),
                      ),
                      if (electionsAsync.hasError)
                        _DataRetryButton(
                          label: 'Retry loading elections',
                          onPressed: () => ref.invalidate(electionsProvider),
                        ),
                      const SizedBox(height: 14),
                      AppDropdown(
                        label: categoriesAsync.isLoading
                            ? 'Loading report categories'
                            : 'Report category',
                        items: categoryLabels,
                        value: selectedCategoryLabel,
                        required: true,
                        onChanged: categoryLabels.isEmpty
                            ? null
                            : (label) => setState(() {
                                category = categoryOptions
                                    .where((option) => option.label == label)
                                    .map((option) => option.value)
                                    .firstOrNull;
                                _saveDraft();
                              }),
                      ),
                      if (categoriesAsync.hasError) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () =>
                                ref.invalidate(incidentCategoriesProvider),
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text('Retry loading categories'),
                          ),
                        ),
                      ],
                    ],
                  ),
                  _StepScrollView(
                    children: [
                      const SectionHeader('Report location'),
                      const SizedBox(height: 12),
                      AppDropdown(
                        label: 'Report location',
                        items: const ['Polling Unit', 'Registration Area'],
                        value: locationType,
                        required: true,
                        onChanged: (value) => setState(() {
                          locationType = value ?? locationType;
                          location = null;
                          _saveDraft();
                        }),
                      ),
                      const SizedBox(height: 14),
                      AppDropdown(
                        label:
                            (locationType == 'Polling Unit' &&
                                pollingUnitsAsync.isLoading)
                            ? 'Loading polling units'
                            : (locationType == 'Registration Area' &&
                                  registrationAreasAsync.isLoading)
                            ? 'Loading registration areas'
                            : locationType,
                        items: locations,
                        value: location,
                        required: true,
                        onChanged: locations.isEmpty
                            ? null
                            : (value) => setState(() {
                                location = value;
                                _saveDraft();
                              }),
                      ),
                      if (pollingUnitsAsync.hasError ||
                          registrationAreasAsync.hasError)
                        _DataRetryButton(
                          label: 'Retry loading locations',
                          onPressed: () {
                            ref.invalidate(pollingUnitsProvider(lgaId));
                            ref.invalidate(registrationAreasProvider(lgaId));
                          },
                        ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: .06),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: .12),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.place_rounded, color: AppColors.primary),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Choose where the event happened so the report can be routed correctly.',
                                style: TextStyle(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  _StepScrollView(
                    children: [
                      const SectionHeader('Time and notes'),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: incidentTime,
                        readOnly: true,
                        onTap: _pickTime,
                        validator: (value) =>
                            value == null || value.isEmpty ? 'Required' : null,
                        decoration: const InputDecoration(
                          labelText: 'Report time *',
                          suffixIcon: Icon(Icons.schedule_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Description',
                        controller: description,
                        required: true,
                        maxLines: 6,
                        validator: _descriptionError,
                      ),
                      const SizedBox(height: 18),
                      _AudioRecorderCard(
                        audioPath: audioPath,
                        recording: recordingAudio,
                        durationLabel: _formatDuration(recordingDuration),
                        onStart: _startAudioRecording,
                        onStop: _stopAudioRecording,
                        onRemove: _removeAudioRecording,
                      ),
                    ],
                  ),
                  _MediaEvidenceStep(
                    media: media,
                    onChanged: (value) => setState(() {
                      media
                        ..clear()
                        ..addAll(value);
                      _saveDraft();
                    }),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    if (currentStep > 0) ...[
                      Expanded(
                        child: AppButton(
                          label: 'Previous',
                          icon: Icons.arrow_back_rounded,
                          secondary: true,
                          onPressed: loading ? null : _previousStep,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: AppButton(
                        label: currentStep == 3
                            ? _isEditingOffline
                                  ? 'Save changes locally'
                                  : 'Submit report'
                            : 'Next',
                        icon: currentStep == 3
                            ? _isEditingOffline
                                  ? Icons.save_rounded
                                  : Icons.cloud_upload_rounded
                            : Icons.arrow_forward_rounded,
                        loading: loading,
                        onPressed: loading
                            ? null
                            : currentStep == 3
                            ? _submit
                            : !_canContinue
                            ? null
                            : _nextStep,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepScrollView extends StatelessWidget {
  const _StepScrollView({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: children,
    );
  }
}

class _DraftNotice extends StatelessWidget {
  const _DraftNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.warning.withValues(alpha: .18)),
      ),
      child: const Text(
        'Capture the location, category, and evidence. Drafts stay on this device until submitted.',
        style: TextStyle(
          color: Color(0xFF92400E),
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
      ),
    );
  }
}

class _ReportTypeSelector extends StatelessWidget {
  const _ReportTypeSelector({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  static const _options = [
    (label: 'Update', value: electionUpdateFormType),
    (label: 'Incident', value: electionIncidentFormType),
  ];

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Report type',
            style: TextStyle(
              color: AppColors.text,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          for (final option in _options)
            InkWell(
              onTap: () => onChanged(option.value),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      option.value == value
                          ? Icons.radio_button_checked_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: option.value == value
                          ? AppColors.primary
                          : AppColors.muted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        option.label,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _IncidentStepTracker extends StatelessWidget {
  const _IncidentStepTracker({required this.currentStep});

  final int currentStep;

  static const _steps = [
    ('Details', Icons.assignment_rounded),
    ('Location', Icons.place_rounded),
    ('Notes', Icons.notes_rounded),
    ('Media', Icons.perm_media_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          for (var index = 0; index < _steps.length; index++) ...[
            Expanded(
              child: _TrackerItem(
                label: _steps[index].$1,
                icon: _steps[index].$2,
                active: index == currentStep,
                complete: index < currentStep,
              ),
            ),
            if (index != _steps.length - 1)
              Container(
                width: 18,
                height: 2,
                color: index < currentStep
                    ? AppColors.primary
                    : AppColors.border,
              ),
          ],
        ],
      ),
    );
  }
}

class _TrackerItem extends StatelessWidget {
  const _TrackerItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.complete,
  });

  final String label;
  final IconData icon;
  final bool active;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    final color = active || complete ? AppColors.primary : AppColors.muted;
    final background = active || complete
        ? AppColors.primary.withValues(alpha: .1)
        : AppColors.background;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          height: 34,
          width: 34,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(complete ? Icons.check_rounded : icon, color: color),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: active ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _AudioRecorderCard extends StatelessWidget {
  const _AudioRecorderCard({
    required this.audioPath,
    required this.recording,
    required this.durationLabel,
    required this.onStart,
    required this.onStop,
    required this.onRemove,
  });

  final String? audioPath;
  final bool recording;
  final String durationLabel;
  final VoidCallback onStart;
  final VoidCallback onStop;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final hasAudio = audioPath != null && audioPath!.isNotEmpty;
    final fileName = hasAudio ? audioPath!.split('/').last : null;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: recording
                      ? AppColors.danger.withValues(alpha: .1)
                      : AppColors.primary.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  recording ? Icons.mic_rounded : Icons.mic_none_rounded,
                  color: recording ? AppColors.danger : AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  recording ? 'Recording $durationLabel' : 'Audio note',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: recording ? 'Stop recording' : 'Record audio',
                onPressed: recording
                    ? onStop
                    : hasAudio
                    ? null
                    : onStart,
                icon: Icon(recording ? Icons.stop_rounded : Icons.mic_rounded),
              ),
            ],
          ),
          if (hasAudio) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Chip(
                    avatar: const Icon(Icons.audiotrack_rounded, size: 18),
                    label: Text(fileName!, overflow: TextOverflow.ellipsis),
                  ),
                ),
                IconButton(
                  tooltip: 'Remove audio',
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MediaEvidenceStep extends StatelessWidget {
  const _MediaEvidenceStep({required this.media, required this.onChanged});

  final List<String> media;
  final ValueChanged<List<String>> onChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        Row(
          children: [
            Container(
              height: 44,
              width: 44,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: .1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.perm_media_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(child: SectionHeader('Media evidence')),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 360),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 22,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: .06),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: .14),
                  ),
                ),
                child: const Column(
                  children: [
                    Icon(
                      Icons.add_a_photo_rounded,
                      color: AppColors.primary,
                      size: 42,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Take or add photos and videos',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Add clear evidence before submitting. Each file can be up to 20MB.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppColors.muted, height: 1.35),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              MediaPicker(
                paths: media,
                maxMb: 20,
                allowVideo: true,
                onChanged: onChanged,
              ),
              if (media.isEmpty) ...[
                const SizedBox(height: 24),
                const Center(
                  child: Text(
                    'No media attached yet',
                    style: TextStyle(
                      color: AppColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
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
