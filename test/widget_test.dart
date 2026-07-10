import 'package:election_contributor/features/auth/models/app_user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AppUser round-trips through json', () {
    const user = AppUser(
      id: '1',
      fullName: 'Ada Contributor',
      email: 'ada@example.com',
      phone: '08000000000',
      gender: 'Female',
      state: 'Lagos',
      lgaId: '657',
      lga: 'Ikeja',
      registrationAreaId: '6833',
      registrationArea: 'Alausa',
    );

    expect(AppUser.fromJson(user.toJson()).registrationArea, 'Alausa');
    expect(AppUser.fromJson(user.toJson()).lgaId, '657');
    expect(AppUser.fromJson(user.toJson()).registrationAreaId, '6833');
  });
}
