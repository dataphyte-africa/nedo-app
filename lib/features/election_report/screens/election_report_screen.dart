import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../../home/providers/dashboard_provider.dart';
import '../models/app_election.dart';
import '../models/offline_submission.dart';
import '../models/party.dart';
import '../providers/election_provider.dart';
import '../providers/party_provider.dart';
import '../providers/submission_provider.dart';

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
  String? election;
  String source = 'Polling Unit';
  String? unitOrArea;
  bool loading = false;
  bool partySyncScheduled = false;
  final confirmedDiscrepancies = <String>{};

  bool get _isEditingOffline => widget.offlineSubmissionId != null;

  bool get _canSubmit =>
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
        return election != null && unitOrArea != null;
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
    confirmedDiscrepancies.clear();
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
      final discrepancy = _voteTotalsDiscrepancy();
      if (discrepancy != null &&
          !await _confirmDiscrepancyIfNeeded(discrepancy)) {
        return;
      }
      if (!mounted) return;
    }
    if (currentStep == 2) {
      final error = _partyVotesInputError();
      if (error != null) {
        AppToast.error(context, error);
        return;
      }
      final discrepancy = _partyVotesDiscrepancy();
      if (discrepancy != null &&
          !await _confirmDiscrepancyIfNeeded(discrepancy)) {
        return;
      }
    }
    if (currentStep < 3) {
      setState(() => currentStep += 1);
    }
  }

  void _previousStep() {
    if (currentStep == 0) return;
    setState(() => currentStep -= 1);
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

  Future<bool> _confirmDiscrepancyIfNeeded(String reason) async {
    if (confirmedDiscrepancies.contains(reason)) return true;
    var checked = false;
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 24,
              ),
              titlePadding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
              contentPadding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
              actionsPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              title: const Text("Results don't add up"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Please review this irregularity before continuing:',
                  ),
                  const SizedBox(height: 12),
                  Text(
                    reason,
                    style: const TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w700,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: checked,
                    onChanged: (value) =>
                        setDialogState(() => checked = value ?? false),
                    title: const Text('Yes, the data is correct'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: const Text('Review'),
                ),
                FilledButton(
                  onPressed: checked
                      ? () => Navigator.of(context).pop(true)
                      : null,
                  child: const Text('Continue'),
                ),
              ],
            );
          },
        );
      },
    );
    if (confirmed == true) {
      confirmedDiscrepancies.add(reason);
      return true;
    }
    return false;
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
    election = draft['election'] as String?;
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
      'election': election,
      'source': source,
      'unitOrArea': unitOrArea,
      'registered': registered.text,
      'accredited': accredited.text,
      'valid': valid.text,
      'rejected': rejected.text,
      'images': images,
      'parties': parties
          .map((p) => {'party': p.party.text, 'votes': p.votes.text})
          .toList(),
    });
  }

  void _resetForm() {
    HiveService.drafts.delete(_draftKey);
    setState(() {
      currentStep = 0;
      election = null;
      source = 'Polling Unit';
      unitOrArea = null;
      registered.clear();
      accredited.clear();
      valid.clear();
      rejected.clear();
      confirmedDiscrepancies.clear();
      images.clear();
      for (final party in parties) {
        party.dispose(_onFieldChanged);
      }
      parties.clear();
      partySyncScheduled = false;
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
          .map((p) => {'party': p.party.text, 'votes': _voteValue(p.votes)!})
          .toList(),
      if (_allDiscrepancies() != null) 'discrepancy_confirmed': true,
      if (election != null) '_election_name': election,
      if (unitOrArea != null) '_location_name': unitOrArea,
    };
  }

  Future<void> _submit() async {
    if (images.isEmpty) {
      await showSubmissionErrorDialog(
        context,
        'Attach at least one result-sheet image.',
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
    final discrepancy = _allDiscrepancies();
    if (discrepancy != null &&
        !await _confirmDiscrepancyIfNeeded(discrepancy)) {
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
    late final List<AppElection> elections;
    late final List<PollingUnit> pollingUnits;
    late final List<LocationOption> registrationAreas;
    try {
      elections = await ref.read(electionsProvider.future);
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
          .submitElectionResult(submission.payload, submission.mediaPaths);
      await HiveService.drafts.delete(_draftKey);
      ref.invalidate(resultSubmissionsProvider);
      ref.invalidate(dashboardProvider);
      if (mounted) {
        AppToast.success(context, 'Election report submitted.');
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

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authControllerProvider).user;
    final lgaId = int.tryParse(user?.lgaId ?? '');
    final pollingUnitsAsync = ref.watch(pollingUnitsProvider(lgaId));
    final savedPollingUnits = pollingUnitsAsync.valueOrNull ?? const [];
    final pollingUnitNames = savedPollingUnits
        .map((unit) => unit.displayName)
        .toList();
    final registrationAreasAsync = ref.watch(registrationAreasProvider(lgaId));
    final registrationAreaNames =
        (registrationAreasAsync.valueOrNull ?? const <LocationOption>[])
            .map((area) => area.name)
            .toList();
    final electionsAsync = ref.watch(electionsProvider);
    final electionOptions = electionsAsync.valueOrNull ?? const <AppElection>[];
    final electionNames = electionOptions
        .map((election) => election.name)
        .toList();
    final locations = source == 'Polling Unit'
        ? pollingUnitNames
        : registrationAreaNames;
    final selectedElectionId = electionOptions
        .where((item) => item.name == election)
        .map((item) => item.id)
        .firstOrNull;
    final partyOptionsAsync = selectedElectionId == null
        ? const AsyncValue<List<Party>>.data([])
        : ref.watch(partiesProvider(selectedElectionId));
    final partyOptions = partyOptionsAsync.valueOrNull ?? const <Party>[];
    _syncPartiesFromOptions(partyOptions);
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditingOffline ? 'Edit saved result' : 'Result'),
      ),
      body: Form(
        key: formKey,
        onChanged: _saveDraft,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: _ResultStepTracker(currentStep: currentStep),
            ),
            Expanded(
              child: IndexedStack(
                index: currentStep,
                children: [
                  _StepScrollView(
                    children: [
                      const _DraftNotice(),
                      const SizedBox(height: 22),
                      const SectionHeader('Result details'),
                      const SizedBox(height: 12),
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
                                if (value != election) {
                                  for (final party in parties) {
                                    party.dispose(_onFieldChanged);
                                  }
                                  parties.clear();
                                  partySyncScheduled = false;
                                  confirmedDiscrepancies.clear();
                                }
                                election = value;
                                _saveDraft();
                              }),
                      ),
                      const SizedBox(height: 14),
                      AppDropdown(
                        label: 'Result source',
                        items: const ['Polling Unit', 'Registration Area'],
                        value: source,
                        required: true,
                        onChanged: (value) => setState(() {
                          source = value ?? source;
                          unitOrArea = null;
                          _saveDraft();
                        }),
                      ),
                      const SizedBox(height: 14),
                      AppDropdown(
                        label: source,
                        items: locations,
                        value: unitOrArea,
                        required: true,
                        onChanged: locations.isEmpty
                            ? null
                            : (value) => setState(() {
                                unitOrArea = value;
                                _saveDraft();
                              }),
                      ),
                    ],
                  ),
                  _StepScrollView(
                    children: [
                      const SectionHeader('Vote totals'),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: 'Registered voters',
                        controller: registered,
                        required: true,
                        keyboardType: TextInputType.number,
                        validator: _registeredValidator,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Accredited voters',
                        controller: accredited,
                        required: true,
                        keyboardType: TextInputType.number,
                        validator: _accreditedValidator,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Valid votes',
                        controller: valid,
                        required: true,
                        keyboardType: TextInputType.number,
                        validator: _validValidator,
                      ),
                      const SizedBox(height: 14),
                      AppTextField(
                        label: 'Rejected votes',
                        controller: rejected,
                        required: true,
                        keyboardType: TextInputType.number,
                        validator: _rejectedValidator,
                      ),
                    ],
                  ),
                  _StepScrollView(
                    children: [
                      const SectionHeader('Party votes'),
                      const SizedBox(height: 10),
                      if (partyOptionsAsync.isLoading && parties.isEmpty)
                        const AppCard(
                          child: Row(
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Loading parties...',
                                  style: TextStyle(
                                    color: AppColors.muted,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (partyOptionsAsync.hasError && parties.isEmpty)
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Unable to load parties.',
                                style: TextStyle(
                                  color: AppColors.danger,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextButton.icon(
                                onPressed: () => ref.invalidate(
                                  partiesProvider(selectedElectionId!),
                                ),
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ...parties.indexed.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.$2.party.text,
                                  style: const TextStyle(
                                    color: AppColors.text,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                AppTextField(
                                  label: 'Votes',
                                  controller: entry.$2.votes,
                                  required: true,
                                  keyboardType: TextInputType.number,
                                  validator: (_) =>
                                      _partyVoteValidator(entry.$2),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      if (!partyOptionsAsync.isLoading &&
                          !partyOptionsAsync.hasError &&
                          parties.isEmpty)
                        const AppCard(
                          child: Text(
                            'No parties available yet.',
                            style: TextStyle(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                  _StepScrollView(
                    children: [
                      AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SectionHeader('Result sheet images *'),
                            const SizedBox(height: 10),
                            MediaPicker(
                              paths: images,
                              maxMb: 4,
                              onChanged: (value) => setState(() {
                                images
                                  ..clear()
                                  ..addAll(value);
                                _saveDraft();
                              }),
                            ),
                            if (images.isEmpty) ...[
                              const SizedBox(height: 18),
                              const Text(
                                'At least one result-sheet image is required.',
                                style: TextStyle(
                                  color: AppColors.danger,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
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
                                  : 'Submit result'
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
        color: AppColors.primary.withValues(alpha: .07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.primary.withValues(alpha: .12)),
      ),
      child: const Text(
        'Autosaved as you type. If network submission fails, the result is queued for sync.',
        style: TextStyle(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
      ),
    );
  }
}

class _ResultStepTracker extends StatelessWidget {
  const _ResultStepTracker({required this.currentStep});

  final int currentStep;

  static const _steps = [
    ('Details', Icons.assignment_rounded),
    ('Voters', Icons.groups_rounded),
    ('Parties', Icons.how_to_vote_rounded),
    ('Images', Icons.image_rounded),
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
