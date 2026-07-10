import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import '../../../app/theme.dart';
import '../../../core/constants/mock_data.dart' as mock;
import '../../../core/models/location_option.dart';
import '../../../core/models/polling_unit.dart';
import '../../../core/network/error_message.dart';
import '../../../core/network/queue_decision.dart';
import '../../../core/storage/hive_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/media_picker.dart';
import '../../../core/widgets/section_header.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/location_provider.dart';
import '../../election_report/models/app_election.dart';
import '../../election_report/models/offline_submission.dart';
import '../../election_report/providers/election_provider.dart';
import '../../election_report/providers/submission_provider.dart';
import '../providers/incident_submission_provider.dart';

class IncidentReportScreen extends ConsumerStatefulWidget {
  const IncidentReportScreen({super.key});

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

  bool get _canSubmit =>
      election != null &&
      location != null &&
      category != null &&
      incidentTime.text.trim().isNotEmpty &&
      description.text.trim().isNotEmpty &&
      !recordingAudio;

  bool get _canContinue {
    switch (currentStep) {
      case 0:
        return election != null && category != null;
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

  @override
  void initState() {
    super.initState();
    final draft = HiveService.drafts.get('incident_report');
    if (draft != null) {
      election = draft['election'] as String?;
      locationType = draft['locationType'] as String? ?? locationType;
      location = draft['location'] as String?;
      category = draft['category'] as String?;
      incidentTime.text = draft['incidentTime']?.toString() ?? '';
      description.text = draft['description']?.toString() ?? '';
      media.addAll(List<String>.from(draft['media'] as List? ?? const []));
    }
    incidentTime.addListener(_onFieldChanged);
    description.addListener(_onFieldChanged);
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

  void _onFieldChanged() => setState(() => _saveDraft());

  void _saveDraft() {
    HiveService.drafts.put('incident_report', {
      'election': election,
      'locationType': locationType,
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

  void _resetForm() {
    HiveService.drafts.delete('incident_report');
    setState(() {
      currentStep = 0;
      election = null;
      locationType = 'Polling Unit';
      location = null;
      category = null;
      incidentTime.clear();
      description.clear();
      audioPath = null;
      recordingDuration = Duration.zero;
      recordingAudio = false;
      recordingTimer?.cancel();
      media.clear();
    });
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
      setState(() => audioPath = null);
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
    if (!_canSubmit) {
      return;
    }
    if (!formKey.currentState!.validate()) {
      return;
    }
    final elections = ref.read(electionsProvider).valueOrNull ?? const [];
    final pollingUnits =
        ref
            .read(
              pollingUnitsProvider(
                int.tryParse(
                  ref.read(authControllerProvider).user?.lgaId ?? '',
                ),
              ),
            )
            .valueOrNull ??
        const <PollingUnit>[];
    final registrationAreas =
        ref
            .read(
              registrationAreasProvider(
                int.tryParse(
                  ref.read(authControllerProvider).user?.lgaId ?? '',
                ),
              ),
            )
            .valueOrNull ??
        const <LocationOption>[];
    final payload = _payload(
      elections: elections,
      pollingUnits: pollingUnits,
      registrationAreas: registrationAreas,
    );
    final hasLocationId =
        payload.containsKey('polling_unit_id') ||
        payload.containsKey('registration_area_id');
    if (!payload.containsKey('election_id') || !hasLocationId) {
      AppToast.error(
        context,
        'Election and location data are still loading. Please try again.',
      );
      return;
    }
    setState(() => loading = true);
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
      ref.invalidate(incidentSubmissionsProvider);
      if (mounted) {
        AppToast.success(context, 'Incident report submitted.');
        _resetForm();
        context.go('/incident');
      }
    } catch (error) {
      if (shouldQueueSubmission(error)) {
        await ref.read(submissionsProvider.notifier).saveOffline(submission);
        await HiveService.drafts.delete('incident_report');
        if (mounted) {
          AppToast.info(
            context,
            'Incident queued. You can create another one, and it will upload when you are online.',
          );
          _resetForm();
        }
      } else if (mounted) {
        AppToast.error(context, errorMessage(error));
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
        ? (pollingUnitNames.isNotEmpty ? pollingUnitNames : mock.pollingUnits)
        : (registrationAreaNames.isNotEmpty
              ? registrationAreaNames
              : (mock.registrationAreasByLga['Ikeja'] ?? const <String>[]));
    return Scaffold(
      appBar: AppBar(title: const Text('Incident Report')),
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
                      const SectionHeader('Incident details'),
                      const SizedBox(height: 12),
                      AppDropdown(
                        label: electionsAsync.isLoading
                            ? 'Loading elections'
                            : 'Select election',
                        items: electionNames.isNotEmpty
                            ? electionNames
                            : mock.elections,
                        value: election,
                        required: true,
                        onChanged: (value) => setState(() {
                          election = value;
                          _saveDraft();
                        }),
                      ),
                      const SizedBox(height: 14),
                      AppDropdown(
                        label: 'Incident category',
                        items: mock.incidentCategories,
                        value: category,
                        required: true,
                        onChanged: (value) => setState(() {
                          category = value;
                          _saveDraft();
                        }),
                      ),
                    ],
                  ),
                  _StepScrollView(
                    children: [
                      const SectionHeader('Incident location'),
                      const SizedBox(height: 12),
                      AppDropdown(
                        label: 'Incident location',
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
                        onChanged: (value) => setState(() {
                          location = value;
                          _saveDraft();
                        }),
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
                                'Choose where the incident happened so the report can be routed correctly.',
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
                          labelText: 'Incident time *',
                          suffixIcon: Icon(Icons.schedule_rounded),
                        ),
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Description',
                        controller: description,
                        required: true,
                        maxLines: 6,
                        validator: (value) {
                          final text = value?.trim() ?? '';
                          if (text.isEmpty) return 'Required';
                          if (text.length < 10) {
                            return 'Description must be at least 10 characters';
                          }
                          return null;
                        },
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
                          label: 'Back',
                          icon: Icons.arrow_back_rounded,
                          secondary: true,
                          onPressed: loading ? null : _previousStep,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      flex: currentStep == 0 ? 1 : 2,
                      child: AppButton(
                        label: currentStep == 3
                            ? 'Submit incident report'
                            : 'Continue',
                        icon: currentStep == 3
                            ? Icons.cloud_upload_rounded
                            : Icons.arrow_forward_rounded,
                        loading: loading,
                        onPressed: !_canContinue || loading
                            ? null
                            : currentStep == 3
                            ? _submit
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
                      Icons.cloud_upload_rounded,
                      color: AppColors.primary,
                      size: 42,
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Upload photos or videos',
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
