import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:election_contributor/app/theme.dart';
import 'package:election_contributor/core/models/location_option.dart';
import 'package:election_contributor/core/models/polling_unit.dart';
import 'package:election_contributor/core/storage/hive_service.dart';
import 'package:election_contributor/core/storage/shared_prefs_service.dart';
import 'package:election_contributor/features/auth/models/app_user.dart';
import 'package:election_contributor/features/auth/providers/location_provider.dart';
import 'package:election_contributor/features/election_report/models/app_election.dart';
import 'package:election_contributor/features/election_report/models/party.dart';
import 'package:election_contributor/features/election_report/providers/election_provider.dart';
import 'package:election_contributor/features/election_report/providers/party_provider.dart';
import 'package:election_contributor/features/election_report/screens/election_report_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SharedPrefsService.init();
  await Hive.initFlutter();
  HiveService.registerAdapters();
  await HiveService.openBoxes();
  await HiveService.drafts.clear();
  await SharedPrefsService.saveSession(
    'preview-token',
    const AppUser(
      id: 'result-preview-user',
      fullName: 'Muhammed Jamiu',
      email: 'preview@example.com',
      phone: '08000000000',
      gender: 'Male',
      state: 'Kwara',
      stateId: '1',
      lgaId: '2',
      lga: 'Asa',
      registrationAreaId: '3',
      registrationArea: 'Balogun',
      pollingUnit: 'Balogun Alanamu Central',
    ),
  );

  runApp(
    ProviderScope(
      overrides: [
        electionsProvider.overrideWith(
          (ref) async => const [
            AppElection(
              id: 1,
              name: '2027 presidential election',
              type: 'presidential',
              electionDate: null,
              status: 'open',
            ),
          ],
        ),
        partiesProvider.overrideWith(
          (ref, electionId) async => const [
            Party(id: 1, name: 'All Progressives Congress', acronym: 'APC'),
            Party(id: 2, name: 'Peoples Democratic Party', acronym: 'PDP'),
            Party(id: 3, name: 'Labour Party', acronym: 'LP'),
            Party(id: 4, name: 'New Nigeria Peoples Party', acronym: 'NNPP'),
          ],
        ),
        pollingUnitsProvider.overrideWith(
          (ref, lgaId) async => const [
            PollingUnit(
              id: 10,
              name: 'Balogun Alanamu Central',
              puCode: '',
              registrationAreaId: 3,
              wardId: 4,
            ),
            PollingUnit(
              id: 11,
              name: 'Balogun Alanamu East',
              puCode: '',
              registrationAreaId: 3,
              wardId: 4,
            ),
            PollingUnit(
              id: 12,
              name: 'Balogun Alanamu West',
              puCode: '',
              registrationAreaId: 3,
              wardId: 4,
            ),
          ],
        ),
        registrationAreasProvider.overrideWith(
          (ref, lgaId) async => const [
            LocationOption(id: 3, name: 'Balogun'),
            LocationOption(id: 4, name: 'Adewole'),
            LocationOption(id: 5, name: 'Ajikobi'),
          ],
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(428, 926),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildAppTheme(),
          home: const ElectionReportScreen(),
        ),
      ),
    ),
  );
}
