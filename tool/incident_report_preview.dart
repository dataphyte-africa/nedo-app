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
import 'package:election_contributor/features/election_report/providers/election_provider.dart';
import 'package:election_contributor/features/incident/models/incident_category.dart';
import 'package:election_contributor/features/incident/providers/incident_category_provider.dart';
import 'package:election_contributor/features/incident/providers/incident_submission_provider.dart';
import 'package:election_contributor/features/incident/screens/incident_report_screen.dart';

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
      id: 'incident-preview-user',
      fullName: 'Muhammed Jamiu',
      email: 'preview@example.com',
      phone: '08000000000',
      gender: 'Male',
      state: 'Kwara',
      stateId: '1',
      lgaId: '2',
      lga: 'Ilorin West',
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
        incidentCategoriesProvider.overrideWith(
          (ref, type) async => const [
            IncidentCategory(
              value: 'denial_of_access',
              label: 'Denial of access to observers or journalists',
              type: electionIncidentFormType,
            ),
            IncidentCategory(
              value: 'delay_in_opening_of_polls',
              label: 'Delay in opening of polls',
              type: electionIncidentFormType,
            ),
            IncidentCategory(
              value: 'violence_during_voting',
              label: 'Violence during voting',
              type: electionIncidentFormType,
            ),
            IncidentCategory(
              value: 'delay_due_to_bvas',
              label: 'Delay in voting due to BVAS failure',
              type: electionIncidentFormType,
            ),
            IncidentCategory(
              value: 'incomplete_materials',
              label: 'Incomplete election materials at PU',
              type: electionIncidentFormType,
            ),
            IncidentCategory(
              value: 'voter_intimidation',
              label: 'Voter intimidation',
              type: electionIncidentFormType,
            ),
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
          home: const IncidentReportScreen(
            reportType: electionIncidentFormType,
          ),
        ),
      ),
    ),
  );
}
