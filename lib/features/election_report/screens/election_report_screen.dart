import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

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
import '../models/app_election.dart';
import '../models/offline_submission.dart';
import '../models/party.dart';
import '../providers/election_provider.dart';
import '../providers/party_provider.dart';
import '../providers/submission_provider.dart';

class ElectionReportScreen extends ConsumerStatefulWidget {
  const ElectionReportScreen({super.key});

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
  final parties = <_PartyVote>[_PartyVote()];
  final images = <String>[];
  int currentStep = 0;
  String? election;
  String source = 'Polling Unit';
  String? unitOrArea;
  bool loading = false;

  bool get _canSubmit =>
      election != null &&
      unitOrArea != null &&
      registered.text.trim().isNotEmpty &&
      accredited.text.trim().isNotEmpty &&
      valid.text.trim().isNotEmpty &&
      rejected.text.trim().isNotEmpty &&
      _voteTotalsError() == null &&
      parties.every(
        (party) =>
            party.party.text.trim().isNotEmpty &&
            party.votes.text.trim().isNotEmpty,
      ) &&
      _partyVotesError() == null;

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
        return parties.every(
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

  void _onFieldChanged() => setState(() => _saveDraft());

  void _nextStep() {
    if (!_canContinue) return;
    if (currentStep == 1) {
      final error = _voteTotalsError();
      if (error != null) {
        AppToast.error(context, error);
        return;
      }
    }
    if (currentStep == 2) {
      final error = _partyVotesError();
      if (error != null) {
        AppToast.error(context, error);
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

  String? _voteTotalsError() {
    final registeredError = _numberError('Registered voters', registered);
    if (registeredError != null) return registeredError;
    final accreditedError = _numberError('Accredited voters', accredited);
    if (accreditedError != null) return accreditedError;
    final validError = _numberError('Valid votes', valid);
    if (validError != null) return validError;
    final rejectedError = _numberError('Rejected votes', rejected);
    if (rejectedError != null) return rejectedError;

    final registeredVotes = _voteValue(registered)!;
    final accreditedVotes = _voteValue(accredited)!;
    final validVotes = _voteValue(valid)!;
    final rejectedVotes = _voteValue(rejected)!;

    if (accreditedVotes > registeredVotes) {
      return 'Accredited voters cannot be more than registered voters';
    }
    if (validVotes > registeredVotes) {
      return 'Valid votes cannot be more than registered voters';
    }
    if (rejectedVotes > registeredVotes) {
      return 'Rejected votes cannot be more than registered voters';
    }
    if (validVotes > accreditedVotes) {
      return 'Valid votes cannot be more than accredited voters';
    }
    if (rejectedVotes > accreditedVotes) {
      return 'Rejected votes cannot be more than accredited voters';
    }
    if (validVotes + rejectedVotes > accreditedVotes) {
      return 'Valid and rejected votes cannot be more than accredited voters';
    }
    return null;
  }

  String? _registeredValidator(String? _) {
    return _numberError('Registered voters', registered);
  }

  String? _accreditedValidator(String? _) {
    final error = _numberError('Accredited voters', accredited);
    if (error != null) return error;
    final registeredVotes = _voteValue(registered);
    final accreditedVotes = _voteValue(accredited);
    if (registeredVotes != null &&
        accreditedVotes != null &&
        accreditedVotes > registeredVotes) {
      return 'Cannot be more than registered voters';
    }
    return null;
  }

  String? _validValidator(String? _) {
    final error = _numberError('Valid votes', valid);
    if (error != null) return error;
    final registeredVotes = _voteValue(registered);
    final accreditedVotes = _voteValue(accredited);
    final validVotes = _voteValue(valid);
    if (registeredVotes != null &&
        validVotes != null &&
        validVotes > registeredVotes) {
      return 'Cannot be more than registered voters';
    }
    if (accreditedVotes != null &&
        validVotes != null &&
        validVotes > accreditedVotes) {
      return 'Cannot be more than accredited voters';
    }
    return null;
  }

  String? _rejectedValidator(String? _) {
    final error = _numberError('Rejected votes', rejected);
    if (error != null) return error;
    final registeredVotes = _voteValue(registered);
    final accreditedVotes = _voteValue(accredited);
    final validVotes = _voteValue(valid);
    final rejectedVotes = _voteValue(rejected);
    if (registeredVotes != null &&
        rejectedVotes != null &&
        rejectedVotes > registeredVotes) {
      return 'Cannot be more than registered voters';
    }
    if (accreditedVotes != null &&
        rejectedVotes != null &&
        rejectedVotes > accreditedVotes) {
      return 'Cannot be more than accredited voters';
    }
    if (accreditedVotes != null &&
        validVotes != null &&
        rejectedVotes != null &&
        validVotes + rejectedVotes > accreditedVotes) {
      return 'Valid + rejected cannot exceed accredited voters';
    }
    return null;
  }

  String _partyKey(String value) {
    return value.trim().toLowerCase();
  }

  String? _partyNameValidator(_PartyVote party) {
    final name = party.party.text.trim();
    if (name.isEmpty) return 'Required';
    final key = _partyKey(name);
    final matches = parties
        .where((item) => _partyKey(item.party.text) == key)
        .length;
    if (matches > 1) return 'Party already added';
    return null;
  }

  String? _partyVoteValidator(_PartyVote party) {
    final error = _numberError('Party votes', party.votes);
    if (error != null) return error;
    final validVotes = _voteValue(valid);
    final partyVotes = _voteValue(party.votes);
    if (validVotes != null && partyVotes != null && partyVotes > validVotes) {
      return 'Cannot be more than valid votes';
    }
    return null;
  }

  String? _partyVotesError() {
    final validVotes = _voteValue(valid);
    if (validVotes == null) return 'Enter valid votes before party votes';

    final seenParties = <String>{};
    var totalPartyVotes = 0;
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
      final partyVotes = _voteValue(party.votes)!;
      if (partyVotes > validVotes) {
        return '$name votes cannot be more than valid votes';
      }
      totalPartyVotes += partyVotes;
    }

    if (totalPartyVotes > validVotes) {
      return 'Total party votes cannot be more than valid votes';
    }
    return null;
  }

  void _restore() {
    final draft = HiveService.drafts.get('election_report');
    if (draft == null) {
      return;
    }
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

  void _saveDraft() {
    HiveService.drafts.put('election_report', {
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
      'registered_voters': registered.text,
      'accredited_voters': accredited.text,
      'valid_votes': valid.text,
      'rejected_votes': rejected.text,
      'party_votes': parties
          .map((p) => {'party': p.party.text, 'votes': p.votes.text})
          .toList(),
      if (election != null) '_election_name': election,
      if (unitOrArea != null) '_location_name': unitOrArea,
    };
  }

  Future<void> _submit() async {
    if (!_canSubmit) {
      return;
    }
    if (!formKey.currentState!.validate()) {
      return;
    }
    final elections = ref.read(electionsProvider).valueOrNull ?? const [];
    final lgaId = int.tryParse(
      ref.read(authControllerProvider).user?.lgaId ?? '',
    );
    final pollingUnits =
        ref.read(pollingUnitsProvider(lgaId)).valueOrNull ??
        const <PollingUnit>[];
    final registrationAreas =
        ref.read(registrationAreasProvider(lgaId)).valueOrNull ??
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
      await HiveService.drafts.delete('election_report');
      ref.invalidate(resultSubmissionsProvider);
      if (mounted) {
        AppToast.success(context, 'Election report submitted.');
        context.go('/election-report');
      }
    } catch (error) {
      if (shouldQueueSubmission(error)) {
        await ref.read(submissionsProvider.notifier).saveOffline(submission);
        if (mounted) {
          AppToast.info(
            context,
            'Saved offline. It will sync when internet returns.',
          );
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
        ? (pollingUnitNames.isNotEmpty ? pollingUnitNames : mock.pollingUnits)
        : (registrationAreaNames.isNotEmpty
              ? registrationAreaNames
              : (mock.registrationAreasByLga['Ikeja'] ?? const <String>[]));
    final partyOptionsAsync = ref.watch(partiesProvider);
    final partyOptions = partyOptionsAsync.valueOrNull ?? const <Party>[];
    final partyNames = partyOptions.map((party) => party.displayName).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Result')),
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
                        onChanged: (value) => setState(() {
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
                      SectionHeader(
                        'Party votes',
                        action: TextButton.icon(
                          onPressed: () => setState(() {
                            final party = _PartyVote()
                              ..addListener(_onFieldChanged);
                            parties.add(party);
                          }),
                          icon: const Icon(Icons.add),
                          label: const Text('Add Party'),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...parties.indexed.map(
                        (entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: AppCard(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              children: [
                                partyNames.isEmpty
                                    ? AppTextField(
                                        label: partyOptionsAsync.isLoading
                                            ? 'Loading parties'
                                            : 'Party',
                                        controller: entry.$2.party,
                                        required: true,
                                        validator: (_) =>
                                            _partyNameValidator(entry.$2),
                                      )
                                    : AppDropdown(
                                        label: 'Party',
                                        items: partyNames,
                                        value: entry.$2.party.text,
                                        required: true,
                                        onChanged: (value) => setState(() {
                                          entry.$2.party.text = value ?? '';
                                          _saveDraft();
                                        }),
                                      ),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: AppTextField(
                                        label: 'Votes',
                                        controller: entry.$2.votes,
                                        required: true,
                                        keyboardType: TextInputType.number,
                                        validator: (_) =>
                                            _partyVoteValidator(entry.$2),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: parties.length == 1
                                          ? null
                                          : () => setState(() {
                                              parties
                                                  .removeAt(entry.$1)
                                                  .dispose(_onFieldChanged);
                                            }),
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  ],
                                ),
                              ],
                            ),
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
                            const SectionHeader('Result sheet images'),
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
                                'No result sheet image attached yet',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontWeight: FontWeight.w600,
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
                        label: currentStep == 3 ? 'Submit result' : 'Continue',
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
