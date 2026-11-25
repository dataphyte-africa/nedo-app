import '../../profile/models/bank_account_details.dart';

class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.gender,
    required this.state,
    required this.stateId,
    required this.lgaId,
    required this.lga,
    required this.registrationAreaId,
    required this.registrationArea,
    this.pollingUnit = '',
    this.onboardingRequired = false,
    this.profileImageUrl,
    this.bankAccount,
    this.isStateCoordinator = false,
    this.coordinationState = '',
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String gender;
  final String state;
  final String stateId;
  final String lgaId;
  final String lga;
  final String registrationAreaId;
  final String registrationArea;
  final String pollingUnit;
  final bool onboardingRequired;
  final String? profileImageUrl;
  final BankAccountDetails? bankAccount;
  final bool isStateCoordinator;
  final String coordinationState;

  bool get hasCompleteLocation =>
      _validId(stateId) && _validId(lgaId) && _validId(registrationAreaId);

  bool get hasCompleteProfile => !onboardingRequired && hasCompleteLocation;

  AppUser copyWith({BankAccountDetails? bankAccount}) => AppUser(
    id: id,
    fullName: fullName,
    email: email,
    phone: phone,
    gender: gender,
    state: state,
    stateId: stateId,
    lgaId: lgaId,
    lga: lga,
    registrationAreaId: registrationAreaId,
    registrationArea: registrationArea,
    pollingUnit: pollingUnit,
    onboardingRequired: onboardingRequired,
    profileImageUrl: profileImageUrl,
    bankAccount: bankAccount ?? this.bankAccount,
    isStateCoordinator: isStateCoordinator,
    coordinationState: coordinationState,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'gender': gender,
    'state': state,
    'stateId': stateId,
    'state_id': stateId,
    'lgaId': lgaId,
    'lga_id': lgaId,
    'lga': lga,
    'registrationAreaId': registrationAreaId,
    'registration_area_id': registrationAreaId,
    'registrationArea': registrationArea,
    'pollingUnit': pollingUnit,
    'polling_unit': pollingUnit,
    'onboarding_required': onboardingRequired,
    'profile_image_url': profileImageUrl,
    'bank_account': bankAccount?.toJson(),
    'is_state_coordinator': isStateCoordinator,
    'coordination_state': coordinationState,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id']?.toString() ?? 'local-user',
    fullName: json['fullName']?.toString() ?? json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    phone: json['phone']?.toString() ?? json['phone_number']?.toString() ?? '',
    gender: json['gender']?.toString() ?? '',
    state: _locationName(json['state']),
    stateId:
        json['stateId']?.toString() ??
        json['state_id']?.toString() ??
        _locationId(json['state']),
    lgaId:
        json['lgaId']?.toString() ??
        json['lga_id']?.toString() ??
        _locationId(json['lga']),
    lga: _locationName(json['lga']),
    registrationAreaId:
        json['registrationAreaId']?.toString() ??
        json['registration_area_id']?.toString() ??
        _locationId(json['registrationArea'] ?? json['registration_area']),
    registrationArea: _locationName(
      json['registrationArea'] ?? json['registration_area'],
    ),
    pollingUnit: _locationName(
      json['pollingUnit'] ?? json['polling_unit'] ?? json['polling_unit_name'],
    ),
    onboardingRequired: _boolValue(
      json['onboardingRequired'] ?? json['onboarding_required'],
    ),
    profileImageUrl: _nullableString(
      json['profileImageUrl'] ?? json['profile_image_url'],
    ),
    bankAccount: _bankAccount(json['bank_account'] ?? json['bankAccount']),
    isStateCoordinator: _boolValue(
      json['isStateCoordinator'] ?? json['is_state_coordinator'],
    ),
    coordinationState: _locationName(
      json['coordinationState'] ?? json['coordination_state'],
    ),
  );
}

BankAccountDetails? _bankAccount(Object? value) {
  if (value is! Map) return null;
  return BankAccountDetails.fromJson(Map<String, dynamic>.from(value));
}

bool _validId(String value) => (int.tryParse(value.trim()) ?? 0) > 0;

String _locationId(Object? value) {
  if (value is Map) return value['id']?.toString() ?? '';
  return '';
}

String _locationName(Object? value) {
  if (value is Map) {
    final name = value['name']?.toString() ?? '';
    final code = value['pu_code']?.toString() ?? '';
    if (code.isNotEmpty && name.isNotEmpty) return '$code - $name';
    return name.isNotEmpty ? name : code;
  }
  return value?.toString() ?? '';
}

bool _boolValue(Object? value) {
  if (value is bool) return value;
  if (value is num) return value != 0;
  final normalized = value?.toString().trim().toLowerCase();
  return normalized == 'true' || normalized == '1' || normalized == 'yes';
}

String? _nullableString(Object? value) {
  final normalized = value?.toString().trim() ?? '';
  return normalized.isEmpty ? null : normalized;
}
