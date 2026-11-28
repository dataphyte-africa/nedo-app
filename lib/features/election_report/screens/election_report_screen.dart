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
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/location_permission_sheet.dart';
import '../../../core/widgets/submission_confirmation_dialog.dart';
import '../../../core/widgets/submission_error_dialog.dart';
import '../../auth/models/app_user.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/location_provider.dart';
import '../../home/providers/dashboard_provider.dart';
import '../models/app_election.dart';
import '../models/offline_submission.dart';
import '../models/party.dart';
import '../data/submission_repository.dart';
import '../providers/election_provider.dart';
import '../providers/party_provider.dart';
import '../providers/submission_provider.dart';
import '../../election_update/widgets/election_update_success_sheet.dart';
import '../../incident/widgets/incident_report_components.dart';
import '../../incident/widgets/incident_report_search_sheet.dart';
import '../../incident/widgets/incident_report_stage_header.dart';
import '../widgets/election_report_components.dart';

class ElectionReportScreen extends ConsumerStatefulWidget {
  const ElectionReportScreen({super.key, this.offlineSubmissionId});

  final String? offlineSubmissionId;

  @override
  ConsumerState<ElectionReportScreen> createState() =>
      _ElectionReportScreenState();
}

class _ElectionReportScreenState extends ConsumerState<ElectionReportScreen> {
  final formKey = GlobalKey<FormState>();
  final registered = TextEditingController();
  final accredited = TextEditingController();
  final valid = TextEditingController();
  final rejected = TextEditingController();
  final parties = <_PartyVote>[];
  final images = <String>[];
  int currentStep = 0;
  String? electionCycle;
  String? election;
  String source = 'Polling Unit';
  String? unitOrArea;
  bool loading = false;
  bool partySyncScheduled = false;

  bool get _isEditingOffline => widget.offlineSubmissionId != null;

  bool get _canSubmit =>
      electionCycle != null &&
      election != null &&
      unitOrArea != null &&
      registered.text.trim().isNotEmpty &&
      accredited.text.trim().isNotEmpty &&
      valid.text.trim().isNotEmpty &&
      rejected.text.trim().isNotEmpty &&
      _voteTotalsInputError() == null &&
      parties.isNotEmpty &&
      parties.every(
        (party) =>
            party.party.text.trim().isNotEmpty &&
            party.votes.text.trim().isNotEmpty,
      ) &&
      _partyVotesInputError() == null &&
      images.isNotEmpty;

  bool get _canContinue {
    switch (currentStep) {
      case 0:
        return electionCycle != null && election != null && unitOrArea != null;
      case 1:
        return registered.text.trim().isNotEmpty &&
            accredited.text.trim().isNotEmpty &&
            valid.text.trim().isNotEmpty &&
            rejected.text.trim().isNotEmpty;
      case 2:
        return parties.isNotEmpty &&
            parties.every(
              (party) =>
                  party.party.text.trim().isNotEmpty &&
                  party.votes.text.trim().isNotEmpty,
            );
      case 3:
        return _canSubmit;
      default:
        return false;
    }
  }

  @override
  void initState() {
    super.initState();
    _restore();
    _addFieldListeners();
  }

  @override
  void dispose() {
    for (final controller in [registered, accredited, valid, rejected]) {
      controller
        ..removeListener(_onFieldChanged)
        ..dispose();
    }
    for (final party in parties) {
      party.dispose(_onFieldChanged);
    }
    super.dispose();
  }

  void _addFieldListeners() {
    for (final controller in [registered, accredited, valid, rejected]) {
      controller.addListener(_onFieldChanged);
    }
    for (final party in parties) {
      party.addListener(_onFieldChanged);
    }
  }

  void _onFieldChanged() => setState(() {
    _saveDraft();
  });

  Future<void> _nextStep() async {
    if (!_canContinue) return;
    if (currentStep == 1) {
      final error = _voteTotalsInputError();
      if (error != null) {
        AppToast.error(context, error);
        return;
      }
    }
    if (currentStep == 2) {
      final error = _partyVotesInputError();
      if (error != null) {
        AppToast.error(context, error);
        return;
      }
    }
    if (currentStep < 3) {
      setState(() {
        currentStep += 1;
        _saveDraft();
      });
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
    setState(() {
      currentStep -= 1;
      _saveDraft();
    });
  }

  int? _voteValue(TextEditingController controller) {
    return int.tryParse(controller.text.trim());
  }

  String? _numberError(String label, TextEditingController controller) {
    final value = controller.text.trim();
    if (value.isEmpty) return 'Required';
    final number = int.tryParse(value);
    if (number == null) return '$label must be a whole number';
    if (number < 0) return '$label cannot be negative';
    return null;
  }

  String? _voteTotalsInputError() {
    final registeredError = _numberError('Registered voters', registered);
    if (registeredError != null) return registeredError;
    final accreditedError = _numberError('Accredited voters', accredited);
    if (accreditedError != null) return accreditedError;
    final validError = _numberError('Valid votes', valid);
    if (validError != null) return validError;
    final rejectedError = _numberError('Rejected votes', rejected);
    if (rejectedError != null) return rejectedError;
    return null;
  }

  String? _voteTotalsDiscrepancy() {
    if (_voteTotalsInputError() != null) return null;

    final registeredVotes = _voteValue(registered)!;
    final accreditedVotes = _voteValue(accredited)!;
    final validVotes = _voteValue(valid)!;
    final rejectedVotes = _voteValue(rejected)!;
    final reasons = <String>[];

    if (accreditedVotes > registeredVotes) {
      reasons.add('Accredited voters are more than registered voters.');
    }
    if (validVotes > registeredVotes) {
      reasons.add('Valid votes are more than registered voters.');
    }
    if (rejectedVotes > registeredVotes) {
      reasons.add('Rejected votes are more than registered voters.');
    }
    if (validVotes > accreditedVotes) {
      reasons.add('Valid votes are more than accredited voters.');
    }
    if (rejectedVotes > accreditedVotes) {
      reasons.add('Rejected votes are more than accredited voters.');
    }
    if (validVotes + rejectedVotes > accreditedVotes) {
      reasons.add('Valid and rejected votes are more than accredited voters.');
    }
    return reasons.isEmpty ? null : reasons.join('\n');
  }

  String? _registeredValidator(String? _) {
    return _numberError('Registered voters', registered);
  }

  String? _accreditedValidator(String? _) {
    return _numberError('Accredited voters', accredited);
  }

  String? _validValidator(String? _) {
    return _numberError('Valid votes', valid);
  }

  String? _rejectedValidator(String? _) {
    return _numberError('Rejected votes', rejected);
  }

  String _partyKey(String value) {
    return value.trim().toLowerCase();
  }

  String? _partyVoteValidator(_PartyVote party) {
    return _numberError('Party votes', party.votes);
  }

  String? _partyVotesInputError() {
    final validVotes = _voteValue(valid);
    if (validVotes == null) return 'Enter valid votes before party votes';
    if (parties.isEmpty) return 'Party list is still loading';

    final seenParties = <String>{};
    for (final party in parties) {
      final name = party.party.text.trim();
      if (name.isEmpty) return 'Select a party';
      final key = _partyKey(name);
      if (seenParties.contains(key)) {
        return '$name has already been added';
      }
      seenParties.add(key);

      final voteError = _numberError('Party votes', party.votes);
      if (voteError != null) return voteError;
    }
    return null;
  }

  String? _partyVotesDiscrepancy() {
    if (_partyVotesInputError() != null) return null;
    final validVotes = _voteValue(valid)!;
    final reasons = <String>[];
    var totalPartyVotes = 0;
    for (final party in parties) {
      final name = party.party.text.trim();
      final partyVotes = _voteValue(party.votes)!;
      if (partyVotes > validVotes) {
        reasons.add('$name votes are more than valid votes.');
      }
      totalPartyVotes += partyVotes;
    }

    if (totalPartyVotes > validVotes) {
      reasons.add('Total party votes are more than valid votes.');
    }
    if (totalPartyVotes != validVotes) {
      reasons.add('Total party votes do not equal valid votes.');
    }
    return reasons.isEmpty ? null : reasons.join('\n');
  }

  String? _allDiscrepancies() {
    final reasons = [
      _voteTotalsDiscrepancy(),
      _partyVotesDiscrepancy(),
    ].whereType<String>().toList();
    return reasons.isEmpty ? null : reasons.join('\n');
  }

  String get _draftKey {
    if (_isEditingOffline) {
      return 'election_report_edit_${widget.offlineSubmissionId}';
    }
    final userId = ref.read(authControllerProvider).user?.id;
    return 'election_report_${userId ?? 'anonymous'}';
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
    if (submission == null ||
        submission.type != SubmissionType.electionReport) {
      return;
    }
    final payload = submission.payload;
    _restoreValues({
      'election': payload['_election_name'],
      'electionCycle': payload['_election_cycle_name'],
      'source': payload['result_source']?.toString() == 'registration_area'
          ? 'Registration Area'
          : 'Polling Unit',
      'unitOrArea': payload['_location_name'],
      'registered': payload['registered_voters'],
      'accredited': payload['accredited_voters'],
      'valid': payload['valid_votes'],
      'rejected': payload['rejected_votes'],
      'images': submission.mediaPaths,
      'parties': payload['party_votes'],
    });
  }

  void _restoreValues(Map<dynamic, dynamic> draft) {
    electionCycle = draft['electionCycle']?.toString();
    election = electionCycle == null ? null : draft['election']?.toString();
    source = draft['source'] as String? ?? source;
    unitOrArea = draft['unitOrArea'] as String?;
    registered.text = draft['registered']?.toString() ?? '';
    accredited.text = draft['accredited']?.toString() ?? '';
    valid.text = draft['valid']?.toString() ?? '';
    rejected.text = draft['rejected']?.toString() ?? '';
    images.addAll(List<String>.from(draft['images'] as List? ?? const []));
    final savedParties = List<Map>.from(draft['parties'] as List? ?? const []);
    if (savedParties.isNotEmpty) {
      parties
        ..clear()
        ..addAll(
          savedParties.map(
            (p) => _PartyVote(
              party: p['party']?.toString() ?? '',
              votes: p['votes']?.toString() ?? '',
            ),
          ),
        );
    }
    final savedStep = int.tryParse(draft['currentStep']?.toString() ?? '');
    if (savedStep != null && savedStep >= 0 && savedStep <= 3) {
      currentStep = savedStep;
    }
  }

  void _syncPartiesFromOptions(List<Party> options) {
    if (options.isEmpty || partySyncScheduled) return;
    final partyNames = options.map((party) => party.displayName).toList();
    final currentNames = parties.map((party) => party.party.text).toList();
    final alreadySynced =
        currentNames.length == partyNames.length &&
        currentNames.indexed.every((entry) => entry.$2 == partyNames[entry.$1]);
    if (alreadySynced) return;

    partySyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        final existingByName = {
          for (final party in parties) _partyKey(party.party.text): party,
        };
        final nextParties = <_PartyVote>[];
        for (final name in partyNames) {
          final existing = existingByName.remove(_partyKey(name));
          if (existing != null) {
            existing.party.text = name;
            nextParties.add(existing);
          } else {
            nextParties.add(
              _PartyVote(party: name)..addListener(_onFieldChanged),
            );
          }
        }
        for (final party in existingByName.values) {
          party.dispose(_onFieldChanged);
        }
        parties
          ..clear()
          ..addAll(nextParties);
        partySyncScheduled = false;
        _saveDraft();
      });
    });
  }

  void _saveDraft() {
    HiveService.drafts.put(_draftKey, {
      'electionCycle': electionCycle,
      'election': election,
      'source': source,
      'unitOrArea': unitOrArea,
      'registered': registered.text,
      'accredited': accredited.text,
      'valid': valid.text,
      'rejected': rejected.text,
      'images': images,
      'currentStep': currentStep,
      'parties': parties
          .map((p) => {'party': p.party.text, 'votes': p.votes.text})
          .toList(),
    });
  }

  void _resetForm() {
    HiveService.drafts.delete(_draftKey);
    setState(() {
      currentStep = 0;
      electionCycle = null;
      election = null;
      source = 'Polling Unit';
      unitOrArea = null;
      registered.clear();
      accredited.clear();
      valid.clear();
      rejected.clear();
      images.clear();
      for (final party in parties) {
        party.dispose(_onFieldChanged);
      }
      parties.clear();
      partySyncScheduled = false;
    });
  }

  Map<String, dynamic> _payload({
    required List<AppElection> cycles,
    required List<AppElection> assignedElections,
    required List<PollingUnit> pollingUnits,
    required List<LocationOption> registrationAreas,
  }) {
    final selectedCycle = cycles
        .where((item) => item.name == electionCycle)
        .firstOrNull;
    final selectedElection = assignedElections
        .where((item) => item.name == election)
        .firstOrNull;
    final electionId = selectedElection?.electionId ?? selectedElection?.id;
    final pollingUnit = pollingUnits
        .where((item) => item.displayName == unitOrArea)
        .firstOrNull;
    final registrationArea = registrationAreas
        .where((item) => item.name == unitOrArea)
        .firstOrNull;
    final registrationAreaId = source == 'Polling Unit'
        ? pollingUnit?.registrationAreaId
        : registrationArea?.id;

    return {
      if (electionId != null) 'election_id': electionId,
      if (selectedCycle != null) 'election_cycle_id': selectedCycle.id,
      'result_source': source == 'Polling Unit'
          ? 'polling_unit'
          : 'registration_area',
      if (pollingUnit != null) 'polling_unit_id': pollingUnit.id,
      if (registrationAreaId != null)
        'registration_area_id': registrationAreaId,
      'registered_voters': _voteValue(registered)!,
      'accredited_voters': _voteValue(accredited)!,
      'valid_votes': _voteValue(valid)!,
      'rejected_votes': _voteValue(rejected)!,
      'party_votes': parties
          .map(
            (p) => {
              'party': _partyAcronym(p.party.text),
              'votes': _voteValue(p.votes)!,
            },
          )
          .toList(),
      '_idempotency_key': generateIdempotencyKey(),
      if (_allDiscrepancies() != null) 'discrepancy_confirmed': true,
      if (election != null) '_election_name': election,
      if (electionCycle != null) '_election_cycle_name': electionCycle,
      if (unitOrArea != null) '_location_name': unitOrArea,
    };
  }

  Future<void> _submit() async {
    if (images.isEmpty) {
      setState(() => currentStep = 2);
      await showSubmissionErrorDialog(
        context,
        'Add at least one result sheet image before submitting.',
      );
      return;
    }
    if (!_canSubmit) {
      await showSubmissionErrorDialog(
        context,
        'Review all required election result fields before submitting.',
      );
      return;
    }
    if (!formKey.currentState!.validate()) {
      await showSubmissionErrorDialog(
        context,
        'Review the highlighted election result fields.',
      );
      return;
    }
    if (!mounted) return;
    if (!_isEditingOffline &&
        !await confirmSubmission(context, submissionName: 'result')) {
      return;
    }
    if (!mounted) return;
    final lgaId = int.tryParse(
      ref.read(authControllerProvider).user?.lgaId ?? '',
    );
    setState(() => loading = true);
    late final List<AppElection> cycles;
    late final List<AppElection> assignedElections;
    late final List<PollingUnit> pollingUnits;
    late final List<LocationOption> registrationAreas;
    try {
      cycles = await ref.read(electionsProvider.future);
      final selectedCycleId = cycles
          .where((item) => item.name == electionCycle)
          .map((item) => item.id)
          .firstOrNull;
      assignedElections = selectedCycleId == null
          ? const []
          : await ref.read(assignedElectionsProvider(selectedCycleId).future);
      if (source == 'Polling Unit') {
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
      cycles: cycles,
      assignedElections: assignedElections,
      pollingUnits: pollingUnits,
      registrationAreas: registrationAreas,
    );
    final hasLocationId =
        payload.containsKey('polling_unit_id') ||
        payload.containsKey('registration_area_id');
    if (!payload.containsKey('election_id') ||
        !payload.containsKey('election_cycle_id') ||
        !hasLocationId) {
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
              mediaPaths: List.of(images),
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
      id: 'election-${DateTime.now().microsecondsSinceEpoch}',
      type: SubmissionType.electionReport,
      payload: payload,
      mediaPaths: List.of(images),
      status: SubmissionStatus.offline,
      createdAt: DateTime.now(),
      userId: user?.id,
    );
    try {
      await ref
          .read(submissionRepositoryProvider)
          .submitElectionResult(submission.payload, submission.mediaPaths)
          .timeout(submissionSendTimeout);
      await HiveService.drafts.delete(_draftKey);
      ref.invalidate(resultSubmissionsProvider);
      ref.invalidate(dashboardProvider);
      if (mounted) {
        await showReportSuccessSheet(
          context,
          reportTitle: 'election',
          successTitle: 'Result Submitted Successfully',
          successMessage:
              'You have successfully submitted your election. Thank you for documenting what matters.',
        );
        if (!mounted) return;
        context.go('/election-report');
      }
    } catch (error) {
      if (shouldQueueSubmission(error)) {
        await ref.read(submissionsProvider.notifier).saveOffline(submission);
        await HiveService.drafts.delete(_draftKey);
        if (mounted) {
          AppToast.info(
            context,
            'Result queued. You can create another one, and it will upload when you are online.',
          );
          _resetForm();
          context.go('/election-report');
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

  Future<void> _selectElectionCycle(List<String> names) async {
    if (names.isEmpty) return;
    final selected = await showIncidentReportSearchSheet(
      context,
      title: 'Select election cycle',
      searchHint: 'Search election cycle',
      items: names,
      selectedValue: electionCycle,
    );
    if (selected == null || !mounted) return;
    if (selected != electionCycle) {
      for (final party in parties) {
        party.dispose(_onFieldChanged);
      }
      parties.clear();
      partySyncScheduled = false;
    }
    setState(() {
      electionCycle = selected;
      election = null;
      _saveDraft();
    });
  }

  Future<void> _selectElection(List<String> names) async {
    if (names.isEmpty) return;
    final selected = await showIncidentReportSearchSheet(
      context,
      title: 'Select election',
      searchHint: 'Search election',
      items: names,
      selectedValue: election,
    );
    if (selected == null || !mounted) return;
    setState(() {
      election = selected;
      _saveDraft();
    });
  }

  Future<void> _selectLocation(List<String> locations) async {
    if (locations.isEmpty) return;
    final isPollingUnit = source == 'Polling Unit';
    final selected = await showIncidentReportSearchSheet(
      context,
      title: isPollingUnit ? 'Select polling unit' : 'Select registration area',
      searchHint: isPollingUnit
          ? 'Search polling unit'
          : 'Search registration area',
      items: locations,
      selectedValue: unitOrArea,
    );
    if (selected == null || !mounted) return;
    setState(() {
      unitOrArea = selected;
      _saveDraft();
    });
  }

  void _selectSource(String value) {
    setState(() {
      source = value;
      unitOrArea = null;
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
    required List<String> cycleNames,
    required AsyncValue<List<AppElection>> assignedElectionsAsync,
    required List<String> electionNames,
    required List<String> locations,
    required AsyncValue<List<PollingUnit>> pollingUnitsAsync,
    required AsyncValue<List<LocationOption>> registrationAreasAsync,
    required int? lgaId,
  }) {
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 28.h),
      children: [
        _stageIntro(
          'Result Information',
          'Tell us where these results were recorded and select the election cycle.',
        ),
        SizedBox(height: 28.h),
        IncidentReportSelectField(
          label: 'Election cycle',
          value: electionCycle,
          placeholder: electionsAsync.isLoading
              ? 'Loading election cycles'
              : 'Select election cycle',
          highlighted: true,
          onTap: cycleNames.isEmpty
              ? null
              : () => _selectElectionCycle(cycleNames),
        ),
        SizedBox(height: 18.h),
        IncidentReportSelectField(
          label: 'Election',
          value: election,
          placeholder: assignedElectionsAsync.isLoading
              ? 'Loading elections'
              : 'Select election',
          onTap: electionNames.isEmpty
              ? null
              : () => _selectElection(electionNames),
        ),
        SizedBox(height: 28.h),
        Text(
          'Where are these results from?',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 12.h),
        IncidentLocationToggle(value: source, onChanged: _selectSource),
        SizedBox(height: 24.h),
        Text(
          source == 'Polling Unit' ? 'Polling unit' : 'Registration area',
          style: TextStyle(
            color: AppColors.text,
            fontSize: 20.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: 8.h),
        IncidentReportSelectField(
          label: source == 'Polling Unit'
              ? 'Polling unit'
              : 'Registration area',
          value: unitOrArea,
          placeholder: source == 'Polling Unit'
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
          Padding(
            padding: EdgeInsets.only(top: 6.h),
            child: TextButton.icon(
              onPressed: () {
                ref.invalidate(pollingUnitsProvider(lgaId));
                ref.invalidate(registrationAreasProvider(lgaId));
              },
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry loading locations'),
            ),
          ),
      ],
    );
  }

  Widget _buildVoterStatisticsStage() {
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 28.h),
      children: [
        _stageIntro(
          'Voter Statistics',
          'Enter the voter figures exactly as recorded on the official result sheet.',
        ),
        SizedBox(height: 28.h),
        AppTextField(
          label: 'Registered Voters',
          controller: registered,
          required: true,
          labelAbove: true,
          hintText: '0',
          keyboardType: TextInputType.number,
          validator: _registeredValidator,
        ),
        SizedBox(height: 22.h),
        AppTextField(
          label: 'Accredited Voters',
          controller: accredited,
          required: true,
          labelAbove: true,
          hintText: '0',
          keyboardType: TextInputType.number,
          validator: _accreditedValidator,
        ),
        SizedBox(height: 22.h),
        AppTextField(
          label: 'Valid Votes',
          controller: valid,
          required: true,
          labelAbove: true,
          hintText: '0',
          keyboardType: TextInputType.number,
          validator: _validValidator,
        ),
        SizedBox(height: 22.h),
        AppTextField(
          label: 'Rejected Votes',
          controller: rejected,
          required: true,
          labelAbove: true,
          hintText: '0',
          keyboardType: TextInputType.number,
          validator: _rejectedValidator,
        ),
      ],
    );
  }

  String _partyAcronym(String value) {
    final separator = value.indexOf(' - ');
    return separator == -1 ? value : value.substring(0, separator);
  }

  String _partyName(String value) {
    final separator = value.indexOf(' - ');
    return separator == -1 ? value : value.substring(separator + 3);
  }

  Widget _buildPartyVotesStage({
    required AsyncValue<List<Party>> partyAsync,
    required int? selectedElectionId,
  }) {
    final validVotes = _voteValue(valid) ?? 0;
    final partyVotes = parties.fold<int>(
      0,
      (total, party) => total + (_voteValue(party.votes) ?? 0),
    );
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 28.h),
      children: [
        _stageIntro(
          'Party Votes',
          'Record each party’s votes and attach the official result sheet.',
        ),
        SizedBox(height: 26.h),
        if (partyAsync.isLoading && parties.isEmpty)
          const AppCard(
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 12),
                Expanded(child: Text('Loading parties...')),
              ],
            ),
          ),
        if (partyAsync.hasError && parties.isEmpty)
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Unable to load parties.'),
                TextButton.icon(
                  onPressed: () {
                    if (selectedElectionId != null) {
                      ref.invalidate(partiesProvider(selectedElectionId));
                    }
                  },
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        for (final party in parties) ...[
          ElectionPartyVoteRow(
            acronym: _partyAcronym(party.party.text),
            name: _partyName(party.party.text),
            controller: party.votes,
            validator: (_) => _partyVoteValidator(party),
          ),
          SizedBox(height: 22.h),
        ],
        ElectionResultSheetCard(
          paths: images,
          onChanged: (value) => setState(() {
            images
              ..clear()
              ..addAll(value);
            _saveDraft();
          }),
        ),
        SizedBox(height: 18.h),
        ElectionResultTotalsCard(
          partyVotes: partyVotes,
          validVotes: validVotes,
          error: _partyVotesDiscrepancy(),
        ),
      ],
    );
  }

  String _numberLabel(TextEditingController controller) {
    final value = _voteValue(controller);
    if (value == null) return '0';
    return value.toString();
  }

  Widget _buildReviewStage({required AppUser? user}) {
    final validVotes = _voteValue(valid) ?? 0;
    final rejectedVotes = _voteValue(rejected) ?? 0;
    final partyTotal = parties.fold<int>(
      0,
      (total, party) => total + (_voteValue(party.votes) ?? 0),
    );
    return ListView(
      padding: EdgeInsets.fromLTRB(24.w, 26.h, 24.w, 28.h),
      children: [
        _stageIntro(
          'Review Election Results',
          'Check your figures and result sheet for accuracy before submitting.',
        ),
        SizedBox(height: 24.h),
        IncidentReportSelectField(
          label: 'Election cycle',
          value: electionCycle,
          placeholder: 'Select election cycle',
          highlighted: true,
          onTap: () => setState(() => currentStep = 0),
        ),
        SizedBox(height: 16.h),
        ElectionResultReviewCard(
          title: 'Election Information',
          onEdit: () => setState(() => currentStep = 0),
          child: Column(
            children: [
              ElectionResultReviewRow(
                label: 'Election',
                value: election ?? 'Not selected',
              ),
              ElectionResultReviewRow(label: 'Result source', value: source),
              ElectionResultReviewRow(
                label: 'Location',
                value: unitOrArea ?? 'Not selected',
              ),
              ElectionResultReviewRow(
                label: 'State',
                value: user?.state ?? 'Not available',
              ),
              ElectionResultReviewRow(
                label: 'LGA',
                value: user?.lga ?? 'Not available',
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        ElectionResultReviewCard(
          title: 'Voter Statistics',
          onEdit: () => setState(() => currentStep = 1),
          child: Column(
            children: [
              ElectionResultReviewRow(
                label: 'Registered Voters',
                value: _numberLabel(registered),
              ),
              ElectionResultReviewRow(
                label: 'Accredited Voters',
                value: _numberLabel(accredited),
              ),
              ElectionResultReviewRow(
                label: 'Valid Votes',
                value: _numberLabel(valid),
              ),
              ElectionResultReviewRow(
                label: 'Rejected Votes',
                value: _numberLabel(rejected),
              ),
              ElectionResultReviewRow(
                label: 'Total Votes',
                value: (validVotes + rejectedVotes).toString(),
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        ElectionResultReviewCard(
          title: 'Part vote distribution',
          onEdit: () => setState(() => currentStep = 2),
          child: Column(
            children: [
              for (final party in parties)
                ElectionResultReviewRow(
                  label: _partyAcronym(party.party.text),
                  value: _numberLabel(party.votes),
                ),
              ElectionResultReviewRow(
                label: 'Total Party Votes',
                value: partyTotal.toString(),
              ),
            ],
          ),
        ),
        SizedBox(height: 16.h),
        ElectionResultReviewCard(
          title: 'Result sheet',
          onEdit: () => setState(() => currentStep = 2),
          child: ElectionResultSheetCard(
            paths: images,
            required: true,
            onChanged: (value) => setState(() {
              images
                ..clear()
                ..addAll(value);
              _saveDraft();
            }),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final lgaId = int.tryParse(user?.lgaId ?? '');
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
    final electionsAsync = ref.watch(electionsProvider);
    final cycleOptions = electionsAsync.valueOrNull ?? const <AppElection>[];
    final cycleNames = cycleOptions.map((item) => item.name).toList();
    final firstOpenCycle = cycleOptions
        .where((item) => item.isOpen)
        .firstOrNull;
    if (electionCycle == null && firstOpenCycle != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || electionCycle != null) return;
        setState(() {
          electionCycle = firstOpenCycle.name;
          _saveDraft();
        });
      });
    }
    final selectedCycleId = cycleOptions
        .where((item) => item.name == electionCycle)
        .map((item) => item.id)
        .firstOrNull;
    final assignedElectionsAsync = selectedCycleId == null
        ? const AsyncValue<List<AppElection>>.data([])
        : ref.watch(assignedElectionsProvider(selectedCycleId));
    final electionOptions =
        assignedElectionsAsync.valueOrNull ?? const <AppElection>[];
    final electionNames = electionOptions.map((item) => item.name).toList();
    if (election == null && electionNames.length == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || election != null) return;
        setState(() {
          election = electionNames.single;
          _saveDraft();
        });
      });
    }
    final locations = source == 'Polling Unit'
        ? pollingUnitNames
        : registrationAreaNames;
    final selectedElectionId = electionOptions
        .where((item) => item.name == election)
        .map((item) => item.electionId ?? item.id)
        .firstOrNull;
    final partyOptionsAsync = selectedElectionId == null
        ? const AsyncValue<List<Party>>.data([])
        : ref.watch(partiesProvider(selectedElectionId));
    final partyOptions = partyOptionsAsync.valueOrNull ?? const <Party>[];
    _syncPartiesFromOptions(partyOptions);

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
                  title: 'Submit Election Results',
                  step: currentStep + 1,
                  totalSteps: 4,
                  onBack: _previousStep,
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: currentStep,
                  children: [
                    _buildInformationStage(
                      electionsAsync: electionsAsync,
                      cycleNames: cycleNames,
                      assignedElectionsAsync: assignedElectionsAsync,
                      electionNames: electionNames,
                      locations: locations,
                      pollingUnitsAsync: pollingUnitsAsync,
                      registrationAreasAsync: registrationAreasAsync,
                      lgaId: lgaId,
                    ),
                    _buildVoterStatisticsStage(),
                    _buildPartyVotesStage(
                      partyAsync: partyOptionsAsync,
                      selectedElectionId: selectedElectionId,
                    ),
                    _buildReviewStage(user: user),
                  ],
                ),
              ),
              IncidentReportActionBar(
                onPrevious: _previousStep,
                onPrimary: currentStep == 3 ? _submit : _nextStep,
                primaryLabel: currentStep == 3
                    ? (_isEditingOffline ? 'Save changes' : 'Submit Result')
                    : 'Save & continue',
                primaryLoading: loading,
                primaryEnabled: loading
                    ? false
                    : currentStep == 3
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

class _PartyVote {
  _PartyVote({String party = '', String votes = ''})
    : party = TextEditingController(text: party),
      votes = TextEditingController(text: votes);
  final TextEditingController party;
  final TextEditingController votes;

  void addListener(VoidCallback listener) {
    party.addListener(listener);
    votes.addListener(listener);
  }

  void dispose(VoidCallback listener) {
    party
      ..removeListener(listener)
      ..dispose();
    votes
      ..removeListener(listener)
      ..dispose();
  }
}
