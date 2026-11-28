import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../core/models/location_option.dart';
import '../../../core/network/error_message.dart';
import '../../../core/services/local_data_sync_service.dart';
import '../../../core/services/submission_location_service.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_select_field.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/app_toast.dart';
import '../../../core/widgets/location_permission_sheet.dart';
import '../../../core/widgets/logout_confirmation_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../auth/providers/location_provider.dart';
import '../../auth/widgets/auth_page_layout.dart';
import '../../home/providers/dashboard_provider.dart';
import '../widgets/profile_page_header.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({
    super.key,
    this.resolveLocationOnOpen = false,
    this.isOnboarding = false,
  });

  final bool resolveLocationOnOpen;
  final bool isOnboarding;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  String? _gender;
  String? _state;
  int? _stateId;
  int? _lgaId;
  int? _registrationAreaId;
  SubmissionCoordinates? _coordinates;
  late final bool _locationWasMissing;
  bool _saving = false;
  bool _resolvingLocation = false;
  String? _locationError;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authControllerProvider).user;
    _name = TextEditingController(text: user?.fullName ?? '');
    _gender = _normalizedGender(user?.gender);
    _state = _valueOrNull(user?.state);
    _stateId = int.tryParse(user?.stateId ?? '');
    _lgaId = int.tryParse(user?.lgaId ?? '');
    _registrationAreaId = int.tryParse(user?.registrationAreaId ?? '');
    _locationWasMissing =
        widget.isOnboarding || user?.hasCompleteProfile != true;
    if (widget.resolveLocationOnOpen) Future.microtask(_resolveLocation);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _resolveLocation() async {
    if (mounted) {
      setState(() {
        _resolvingLocation = true;
        _locationError = null;
        _coordinates = null;
      });
    }
    try {
      final coordinates = await const SubmissionLocationService()
          .currentCoordinates();
      final state = await ref
          .read(locationServiceProvider)
          .resolveState(
            latitude: coordinates.latitude,
            longitude: coordinates.longitude,
          );
      if (mounted) {
        setState(() {
          _coordinates = coordinates;
          _state = state.name;
          _stateId = state.id;
          _lgaId = null;
          _registrationAreaId = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() => _locationError = errorMessage(error));
        if (isLocationPermissionError(error)) {
          await showLocationPermissionSheet(context);
        }
      }
    } finally {
      if (mounted) setState(() => _resolvingLocation = false);
    }
  }

  String? _valueOrNull(String? value) {
    final normalized = value?.trim() ?? '';
    return normalized.isEmpty ? null : normalized;
  }

  LocationOption? _optionById(List<LocationOption> options, int? id) {
    for (final option in options) {
      if (option.id == id) return option;
    }
    return null;
  }

  List<LocationOption> _withCurrentOption(
    List<LocationOption> options,
    int? id,
    String? name,
  ) {
    if (id == null || name == null || _optionById(options, id) != null) {
      return options;
    }
    return [LocationOption(id: id, name: name), ...options];
  }

  void _selectState(List<LocationOption> options, int? id) {
    final option = _optionById(options, id);
    final stateChanged = option?.id != _stateId;
    setState(() {
      _state = option?.name;
      _stateId = option?.id;
      _lgaId = null;
      _registrationAreaId = null;
      // Coordinates are validated against the final state during onboarding.
      // Normal profile edits can change the saved location IDs without a new
      // GPS check, so never reuse coordinates from the previous location.
      if (stateChanged) {
        _coordinates = null;
        _locationError = _locationWasMissing
            ? 'Detect your current location again to verify this state.'
            : null;
      }
    });
  }

  void _selectLga(List<LocationOption> options, int? id) {
    final option = _optionById(options, id);
    setState(() {
      _lgaId = option?.id;
      _registrationAreaId = null;
    });
  }

  void _selectRegistrationArea(List<LocationOption> options, int? id) {
    final option = _optionById(options, id);
    setState(() {
      _registrationAreaId = option?.id;
    });
  }

  Future<void> _save() async {
    if (_locationWasMissing && _coordinates == null) {
      AppToast.error(
        context,
        _locationError ??
            'Your current location is required before saving your profile.',
      );
      return;
    }
    if (!_formKey.currentState!.validate() ||
        _stateId == null ||
        _lgaId == null ||
        _registrationAreaId == null ||
        _gender == null) {
      return;
    }
    late final SubmissionCoordinates coordinates;
    try {
      coordinates = await const SubmissionLocationService()
          .currentCoordinates();
    } catch (error) {
      if (mounted) {
        if (isLocationPermissionError(error)) {
          await showLocationPermissionSheet(context);
        } else {
          AppToast.error(context, errorMessage(error));
        }
      }
      return;
    }
    if (!mounted) return;
    final user = ref.read(authControllerProvider).user;
    final payload = <String, dynamic>{
      'name': _name.text.trim(),
      'gender': _gender,
      'state_id': _stateId,
      'lga_id': _lgaId,
      'registration_area_id': _registrationAreaId,
      'latitude': coordinates.latitude,
      'longitude': coordinates.longitude,
    };
    final phone = user?.phone.trim() ?? '';
    if (phone.isNotEmpty) {
      payload['phone_number'] = phone;
    }
    setState(() => _saving = true);
    try {
      await ref.read(authControllerProvider.notifier).updateProfile(payload);
      // Profile saving is complete at this point. Refresh the cached datasets
      // in the background so a single optional endpoint cannot block the user
      // from reaching the dashboard.
      unawaited(
        ref.read(localDataSyncServiceProvider).resyncNow().catchError((_) {}),
      );
      ref.invalidate(dashboardProvider);
      if (mounted) {
        AppToast.success(
          context,
          'Profile updated successfully. Local data will sync in the background.',
        );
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

  String? _normalizedGender(String? value) {
    final gender = value?.trim().toLowerCase();
    return gender == 'male' || gender == 'female' ? gender : null;
  }

  @override
  Widget build(BuildContext context) {
    final saving = ref.watch(authControllerProvider).loading || _saving;
    final loading = saving || _resolvingLocation;
    final statesAsync = ref.watch(statesProvider);
    final lgasAsync = ref.watch(lgasProvider(_stateId));
    final areasAsync = ref.watch(registrationAreasProvider(_lgaId));
    final states = _withCurrentOption(
      statesAsync.valueOrNull ?? const <LocationOption>[],
      _stateId,
      _state,
    );
    final lgas = lgasAsync.valueOrNull ?? const <LocationOption>[];
    final areas = areasAsync.valueOrNull ?? const <LocationOption>[];

    return Scaffold(
      backgroundColor: Colors.white,
      body: AuthPageLayout(
        useListView: true,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ProfilePageHeader(
                onBack: () {
                  if (context.canPop()) context.pop();
                },
              ),
              SizedBox(height: 43.h),
              Text(
                'Complete Your Profile',
                style: TextStyle(
                  color: Color(0xFF273142),
                  fontSize: 30.sp,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  letterSpacing: -0.4,
                ),
              ),
              SizedBox(height: 10.h),
              Text(
                'Tell us a little about yourself to set up your\n'
                'observer account.',
                style: TextStyle(
                  color: Color(0xFF667085),
                  fontSize: 16.sp,
                  height: 1.45,
                ),
              ),
              SizedBox(height: 36.h),
              AppTextField(
                label: 'Full name',
                hintText: 'Enter your full name',
                controller: _name,
                required: true,
                showRequiredIndicator: false,
                labelAbove: true,
                validator: (value) {
                  final name = value?.trim() ?? '';
                  if (name.isEmpty) return 'Required';
                  if (name.length < 2) return 'Enter a valid name';
                  return null;
                },
              ),
              SizedBox(height: 25.h),
              AppSelectField<String>(
                label: 'Gender',
                hintText: 'Select gender',
                options: const [
                  AppSelectOption(value: 'male', label: 'Male'),
                  AppSelectOption(value: 'female', label: 'Female'),
                ],
                value: _gender,
                required: true,
                showRequiredIndicator: false,
                // Location detection runs automatically when onboarding
                // opens, but it should not block basic profile fields.
                enabled: !saving,
                onChanged: saving
                    ? null
                    : (value) => setState(() => _gender = value),
              ),
              SizedBox(height: 25.h),
              AppSelectField<int>(
                label: 'State',
                hintText: statesAsync.isLoading
                    ? 'Loading states'
                    : 'Select state',
                options: [
                  for (final option in states)
                    AppSelectOption(value: option.id, label: option.name),
                ],
                value: _stateId,
                required: true,
                showRequiredIndicator: false,
                enabled: !loading && statesAsync.hasValue,
                onChanged: !loading && statesAsync.hasValue
                    ? (value) => _selectState(states, value)
                    : null,
              ),
              if (_locationError != null)
                _RetryButton(
                  label: 'Retry detecting location',
                  onPressed: _resolveLocation,
                ),
              SizedBox(height: 25.h),
              AppSelectField<int>(
                label: 'Local Government Area (LGA)',
                hintText: lgasAsync.isLoading ? 'Loading LGA' : 'Select LGA',
                options: [
                  for (final option in lgas)
                    AppSelectOption(value: option.id, label: option.name),
                ],
                value: _lgaId,
                required: true,
                showRequiredIndicator: false,
                enabled: !loading && _stateId != null && lgasAsync.hasValue,
                onChanged: !loading && _stateId != null && lgasAsync.hasValue
                    ? (value) => _selectLga(lgas, value)
                    : null,
              ),
              if (_stateId != null && lgasAsync.hasError)
                _RetryButton(
                  label: 'Retry loading LGAs',
                  onPressed: () => ref.invalidate(lgasProvider(_stateId)),
                ),
              const SizedBox(height: 25),
              AppSelectField<int>(
                label: 'Registration Area (RA)',
                hintText: areasAsync.isLoading ? 'Loading RA' : 'Select RA',
                options: [
                  for (final option in areas)
                    AppSelectOption(value: option.id, label: option.name),
                ],
                value: _registrationAreaId,
                required: true,
                showRequiredIndicator: false,
                enabled: !loading && _lgaId != null && areasAsync.hasValue,
                onChanged: !loading && _lgaId != null && areasAsync.hasValue
                    ? (value) => _selectRegistrationArea(areas, value)
                    : null,
              ),
              if (_lgaId != null && areasAsync.hasError)
                _RetryButton(
                  label: 'Retry loading registration areas',
                  onPressed: () =>
                      ref.invalidate(registrationAreasProvider(_lgaId)),
                ),
              SizedBox(height: 32.h),
              SizedBox(
                width: double.infinity,
                child: AppButton(
                  label: 'Save and proceed',
                  loading: saving,
                  onPressed: saving ? null : _save,
                  height: 52,
                  borderRadius: 12,
                  elevation: 3,
                  shadowColor: Colors.black26,
                  disabledBackgroundColor: AppColors.primary,
                  disabledForegroundColor: Colors.white,
                  textStyle: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (_locationWasMissing) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: loading
                      ? null
                      : () async {
                          if (!await confirmLogout(context) ||
                              !context.mounted) {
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
