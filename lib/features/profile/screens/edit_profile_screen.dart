import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/models/location_option.dart';
import '../../../core/network/error_message.dart';
import '../../../core/services/local_data_sync_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_dropdown.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/logout_confirmation_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/location_provider.dart';
import '../../home/providers/dashboard_provider.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  String? _state;
  int? _stateId;
  String? _lga;
  int? _lgaId;
  String? _registrationArea;
  int? _registrationAreaId;
  late final bool _locationWasMissing;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    _name = TextEditingController(text: user?.fullName ?? '');
    _state = _valueOrNull(user?.state);
    _stateId = int.tryParse(user?.stateId ?? '');
    _lga = _valueOrNull(user?.lga);
    _lgaId = int.tryParse(user?.lgaId ?? '');
    _registrationArea = _valueOrNull(user?.registrationArea);
    _registrationAreaId = int.tryParse(user?.registrationAreaId ?? '');
    _locationWasMissing = user?.hasCompleteLocation != true;
    if (_stateId == null && _state != null) {
      Future.microtask(_resolveStateId);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _resolveStateId() async {
    try {
      final states = await ref.read(statesProvider.future);
      final match = _findOption(states, _state);
      if (mounted && match != null) setState(() => _stateId = match.id);
    } catch (_) {
      // The page exposes the provider's retry state if loading fails.
    }
  }

  String? _valueOrNull(String? value) {
    final normalized = value?.trim() ?? '';
    return normalized.isEmpty ? null : normalized;
  }

  LocationOption? _findOption(List<LocationOption> options, String? name) {
    final normalized = name?.trim().toLowerCase();
    for (final option in options) {
      if (option.name.trim().toLowerCase() == normalized) return option;
    }
    return null;
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() ||
        _stateId == null ||
        _lgaId == null ||
        _registrationAreaId == null) {
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(authControllerProvider.notifier).updateProfile({
        'name': _name.text.trim(),
        'state_id': _stateId,
        'lga_id': _lgaId,
        'registration_area_id': _registrationAreaId,
      });
      var syncFailed = false;
      try {
        await ref.read(localDataSyncServiceProvider).resyncNow();
      } catch (_) {
        syncFailed = true;
      }
      ref.invalidate(dashboardProvider);
      if (mounted) {
        if (syncFailed) {
          AppToast.error(
            context,
            'Profile updated, but some local data could not be refreshed.',
          );
        } else {
          AppToast.success(context, 'Profile and local data updated.');
        }
        if (_locationWasMissing) {
          context.go('/home');
        } else {
          context.pop();
        }
      }
    } catch (error) {
      if (mounted) AppToast.error(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final loading = ref.watch(authControllerProvider).loading || _saving;
    final statesAsync = ref.watch(statesProvider);
    final lgasAsync = ref.watch(lgasProvider(_stateId));
    final areasAsync = ref.watch(registrationAreasProvider(_lgaId));
    final states = statesAsync.valueOrNull ?? const <LocationOption>[];
    final lgas = lgasAsync.valueOrNull ?? const <LocationOption>[];
    final areas = areasAsync.valueOrNull ?? const <LocationOption>[];

    return Scaffold(
      appBar: AppBar(title: const Text('Update profile')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          children: [
            Text(
              'Profile information',
              style: Theme.of(
                context,
              ).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 6),
            const Text(
              'Update your name and the location you will report from during elections.',
            ),
            const SizedBox(height: 24),
            AppTextField(
              label: 'Full name',
              controller: _name,
              required: true,
              validator: (value) {
                final name = value?.trim() ?? '';
                if (name.isEmpty) return 'Required';
                if (name.length < 2) return 'Enter a valid name';
                return null;
              },
            ),
            const SizedBox(height: 14),
            AppDropdown(
              label: statesAsync.isLoading ? 'Loading states' : 'State',
              items: states.map((item) => item.name).toList(),
              value: _state,
              required: true,
              onChanged: statesAsync.hasValue
                  ? (value) => setState(() {
                      _state = value;
                      _stateId = _findOption(states, value)?.id;
                      _lga = null;
                      _lgaId = null;
                      _registrationArea = null;
                      _registrationAreaId = null;
                    })
                  : null,
            ),
            if (statesAsync.hasError)
              _RetryButton(
                label: 'Retry loading states',
                onPressed: () => ref.invalidate(statesProvider),
              ),
            const SizedBox(height: 14),
            AppDropdown(
              label: lgasAsync.isLoading ? 'Loading LGAs' : 'LGA',
              items: lgas.map((item) => item.name).toList(),
              value: _lga,
              required: true,
              onChanged: _stateId != null && lgasAsync.hasValue
                  ? (value) => setState(() {
                      _lga = value;
                      _lgaId = _findOption(lgas, value)?.id;
                      _registrationArea = null;
                      _registrationAreaId = null;
                    })
                  : null,
            ),
            if (_stateId != null && lgasAsync.hasError)
              _RetryButton(
                label: 'Retry loading LGAs',
                onPressed: () => ref.invalidate(lgasProvider(_stateId)),
              ),
            const SizedBox(height: 14),
            AppDropdown(
              label: areasAsync.isLoading
                  ? 'Loading registration areas'
                  : 'Registration area (RA)',
              items: areas.map((item) => item.name).toList(),
              value: _registrationArea,
              required: true,
              onChanged: _lgaId != null && areasAsync.hasValue
                  ? (value) => setState(() {
                      _registrationArea = value;
                      _registrationAreaId = _findOption(areas, value)?.id;
                    })
                  : null,
            ),
            if (_lgaId != null && areasAsync.hasError)
              _RetryButton(
                label: 'Retry loading registration areas',
                onPressed: () =>
                    ref.invalidate(registrationAreasProvider(_lgaId)),
              ),
            const SizedBox(height: 24),
            AppButton(
              label: 'Save changes',
              icon: Icons.save_rounded,
              loading: loading,
              onPressed: loading ? null : _save,
            ),
            if (_locationWasMissing) ...[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: loading
                    ? null
                    : () async {
                        if (!await confirmLogout(context) || !context.mounted) {
                          return;
                        }
                        await ref
                            .read(authControllerProvider.notifier)
                            .logout();
                        if (context.mounted) context.go('/login');
                      },
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Logout'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RetryButton extends StatelessWidget {
  const _RetryButton({required this.label, required this.onPressed});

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
