class AppUser {
  const AppUser({
    required this.id,
    required this.fullName,
    required this.email,
    required this.phone,
    required this.gender,
    required this.state,
    required this.lgaId,
    required this.lga,
    required this.registrationAreaId,
    required this.registrationArea,
  });

  final String id;
  final String fullName;
  final String email;
  final String phone;
  final String gender;
  final String state;
  final String lgaId;
  final String lga;
  final String registrationAreaId;
  final String registrationArea;

  Map<String, dynamic> toJson() => {
    'id': id,
    'fullName': fullName,
    'email': email,
    'phone': phone,
    'gender': gender,
    'state': state,
    'lgaId': lgaId,
    'lga_id': lgaId,
    'lga': lga,
    'registrationAreaId': registrationAreaId,
    'registration_area_id': registrationAreaId,
    'registrationArea': registrationArea,
  };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
    id: json['id']?.toString() ?? 'local-user',
    fullName: json['fullName']?.toString() ?? json['name']?.toString() ?? '',
    email: json['email']?.toString() ?? '',
    phone: json['phone']?.toString() ?? json['phone_number']?.toString() ?? '',
    gender: json['gender']?.toString() ?? '',
    state: json['state']?.toString() ?? '',
    lgaId: json['lgaId']?.toString() ?? json['lga_id']?.toString() ?? '',
    lga: json['lga']?.toString() ?? '',
    registrationAreaId:
        json['registrationAreaId']?.toString() ??
        json['registration_area_id']?.toString() ??
        '',
    registrationArea:
        json['registrationArea']?.toString() ??
        json['registration_area']?.toString() ??
        '',
  );
}
