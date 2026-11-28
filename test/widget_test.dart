import 'package:election_contributor/features/auth/models/app_user.dart';
import 'package:election_contributor/features/auth/data/auth_repository.dart';
import 'package:election_contributor/features/home/models/dashboard_data.dart';
import 'package:election_contributor/features/home/data/dashboard_repository.dart';
import 'package:election_contributor/features/incident/models/incident_submission.dart';
import 'package:election_contributor/features/incident/models/incident_category.dart';
import 'package:election_contributor/features/incident/data/incident_category_repository.dart';
import 'package:election_contributor/features/incident/data/incident_submission_repository.dart';
import 'package:election_contributor/features/incident/providers/incident_submission_provider.dart';
import 'package:election_contributor/features/election_report/models/offline_submission.dart';
import 'package:election_contributor/features/election_report/models/app_election.dart';
import 'package:election_contributor/features/election_report/models/result_submission.dart';
import 'package:election_contributor/features/election_report/data/election_repository.dart';
import 'package:election_contributor/features/election_report/data/result_submission_repository.dart';
import 'package:election_contributor/features/election_report/data/submission_repository.dart';
import 'package:election_contributor/features/election_update/data/questionnaire_repository.dart';
import 'package:election_contributor/features/election_update/models/questionnaire.dart';
import 'package:election_contributor/features/profile/data/coordinator_observer_repository.dart';
import 'package:election_contributor/features/profile/models/coordinator_observer.dart';
import 'dart:io';

import 'package:election_contributor/core/network/dio_client.dart';
import 'package:election_contributor/core/services/submission_location_service.dart';
import 'package:election_contributor/core/services/location_service.dart';
import 'package:election_contributor/core/utils/app_date_time.dart';
import 'package:election_contributor/core/utils/file_comparison.dart';
import 'package:election_contributor/core/widgets/environment_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DioClient uses the staging API v1 base URL', () {
    expect(
      DioClient.configuredBaseUrl,
      'https://election_staging.on-forge.com/api/v1',
    );
    expect(
      DioClient().dio.options.baseUrl,
      'https://election_staging.on-forge.com/api/v1/',
    );
    expect(DioClient.isStagingEnvironment, isTrue);
  });

  test('Account deletion uses the agreed API endpoint', () {
    expect(accountDeletionEndpoint, '/contributor/account');
    expect(accountDeletionPasswordField, 'password');
  });

  test('Profile location starts by resolving the state from coordinates', () {
    expect(resolveStateEndpoint, '/locations/resolve-state');
    expect(
      const SubmissionCoordinates(
        latitude: 7.7827,
        longitude: 4.5418,
      ).toPayload(),
      {'latitude': 7.7827, 'longitude': 4.5418},
    );
  });

  testWidgets('Staging environment banner is visible in staging', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: EnvironmentBanner(child: SizedBox())),
    );

    expect(find.text('STAGING'), findsOneWidget);
  });

  test('Update and incident reports use separate submission endpoints', () {
    expect(electionUpdateSubmissionEndpoint, '/updates');
    expect(incidentSubmissionEndpoint, '/incidents');
  });

  test('Questionnaire queries use cycle, phase, and one location selector', () {
    final query = QuestionnaireQuery(
      electionCycleId: 8,
      type: 'pre',
      resultSource: 'registration_area',
      locationId: 101,
    );

    expect(query.toQueryParameters(), {
      'election_cycle_id': 8,
      'type': 'pre',
      'result_source': 'registration_area',
      'registration_area_id': 101,
    });
    expect(query.toQueryParameters().containsKey('election_id'), isFalse);
    expect(query.toQueryParameters().containsKey('polling_unit_id'), isFalse);
  });

  test('Questionnaire preserves pinned question indexes and zero answers', () {
    final questionnaire = Questionnaire.fromJson(
      {
        'id': 12,
        'version': 2,
        'type': 'pre',
        'title': 'Readiness',
        'total_questions': 1,
        'questions': [
          {
            'wording': 'How many officials are present?',
            'type': 'number',
            'options': [],
          },
        ],
        'progress': {
          'answered_count': 1,
          'answers': {
            '0': {'value': 0},
          },
        },
      },
      meta: {
        'server_time': '2026-11-19T10:00:00+01:00',
        'deadline': '2026-11-19T08:00:00+01:00',
        'timezone': 'Africa/Lagos',
      },
    );

    expect(questionnaire.questions.single.index, 0);
    expect(questionnaire.progressAnswers[0]?.value, 0);
    expect(questionnaire.deadline, isNotNull);
  });

  test('Election cycles use the cycles endpoint and open status', () {
    expect(electionCyclesEndpoint, '/cycles');
    final cycle = AppElection.fromJson({
      'id': 1,
      'election_id': 16,
      'name': '2027 Federal General Election',
      'cycle_type': 'federal_general',
      'status': 'open',
      'polling_date': '2027-01-16',
    });

    expect(cycle.electionId, 16);
    expect(cycle.type, 'federal_general');
    expect(cycle.electionDate, DateTime(2027, 1, 16));
    expect(cycle.isActive, isTrue);

    final nestedElectionCycle = AppElection.fromJson({
      'id': 2,
      'name': '2027 State Election',
      'election': {'id': 21},
      'status': 'open',
    });
    expect(nestedElectionCycle.electionId, 21);
  });

  test('Assigned elections use the elections endpoint and cycle links', () {
    expect(electionsEndpoint, '/elections');
    final contest = AppElection.fromJson({
      'id': 1,
      'name': 'Presidential Election',
      'type': 'presidential',
      'status': 'active',
      'election_date': '2027-01-01',
      'election_cycle_ids': [4],
    });

    expect(contest.id, 1);
    expect(contest.electionCycleIds, [4]);
    expect(contest.isActive, isTrue);
  });

  test('Election results use the documented results endpoint and UUID keys', () {
    expect(electionResultSubmissionEndpoint, '/results');
    expect(resultHistoryEndpoint, '/results');
    expect(resultHistoryQueryParameters(electionCycleId: 8), {
      'page': 1,
      'per_page': 20,
      'election_cycle_id': 8,
    });
    expect(
      resultHistoryQueryParameters(
        electionCycleId: 8,
      ).containsKey('election_id'),
      isFalse,
    );
    expect(
      resultHistoryQueryParameters(electionCycleId: 8).containsKey('form_type'),
      isFalse,
    );
    expect(
      RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      ).hasMatch(generateIdempotencyKey()),
      isTrue,
    );
  });

  test('Incident types use the public incident types endpoint', () {
    expect(incidentTypesEndpoint, '/incident-types');
  });

  test(
    'Incident history filters by cycle without form or election selectors',
    () {
      final query = incidentHistoryQueryParameters(
        electionCycleId: 8,
        search: 'Alekuwodo',
      );

      expect(query, {
        'election_cycle_id': 8,
        'search': 'Alekuwodo',
        'page': 1,
        'per_page': 20,
      });
      expect(query.containsKey('election_id'), isFalse);
      expect(query.containsKey('form_type'), isFalse);
    },
  );

  test('Update history uses the questionnaire history filters', () {
    expect(updateHistoryEndpoint, '/updates');
    final query = updateHistoryQueryParameters(
      electionCycleId: 8,
      type: 'pre',
      search: 'Alekuwodo',
    );

    expect(query, {
      'election_cycle_id': 8,
      'type': 'pre',
      'search': 'Alekuwodo',
      'per_page': 20,
      'page': 1,
    });
    expect(query.containsKey('election_id'), isFalse);
    expect(query.containsKey('form_type'), isFalse);
  });

  test('Coordinator summary uses the appointed state and parses its stats', () {
    expect(coordinatorSummaryEndpoint, '/coordinator/summary');
    expect(coordinatorSummaryQueryParameters(stateId: 24), {'state_id': 24});

    final summary = CoordinatorSummary.fromJson({
      'data': {
        'state': {'id': 24, 'name': 'Kwara'},
        'observers': 21,
        'submissions': 128,
        'registration_areas_covered': 32,
      },
    });

    expect(summary.stateId, 24);
    expect(summary.stateName, 'Kwara');
    expect(summary.observers, 21);
    expect(summary.submissions, 128);
    expect(summary.registrationAreasCovered, 32);
  });

  test('Election report form type only allows update or incident', () {
    expect(
      normalizeElectionReportFormType(electionUpdateFormType),
      'election_update',
    );
    expect(
      normalizeElectionReportFormType(electionIncidentFormType),
      'election_incident',
    );
    expect(
      normalizeElectionReportFormType('incident_report'),
      'election_update',
    );
  });

  test('Editing an offline submission preserves its error log', () {
    final original = OfflineSubmission(
      id: 'offline-1',
      type: SubmissionType.incident,
      payload: {'description': 'Original'},
      mediaPaths: const ['/original.jpg'],
      status: SubmissionStatus.failed,
      createdAt: DateTime.utc(2026, 8, 20),
      userId: '7',
      errorMessage: 'Upload timed out',
      failureHistory: const ['2026-08-20T10:00:00.000Z|Upload timed out'],
    );

    final edited = original.copyWithLocalEdits(
      payload: {'description': 'Updated'},
      mediaPaths: const ['/updated.jpg'],
    );

    expect(edited.id, original.id);
    expect(edited.createdAt, original.createdAt);
    expect(edited.payload['description'], 'Updated');
    expect(edited.mediaPaths, ['/updated.jpg']);
    expect(edited.status, SubmissionStatus.offline);
    expect(edited.errorMessage, 'Upload timed out');
    expect(edited.failureHistory, original.failureHistory);
    expect(identical(edited.failureHistory, original.failureHistory), isFalse);
  });

  test('Incident categories remove duplicate labels and values', () {
    final categories = deduplicateIncidentCategories(const [
      IncidentCategory(value: 'violence', label: 'Violence', type: 'report'),
      IncidentCategory(value: 'others', label: 'Others', type: 'report'),
      IncidentCategory(value: 'other', label: ' others ', type: 'report'),
      IncidentCategory(
        value: 'violence',
        label: 'Election Violence',
        type: 'report',
      ),
    ]);

    expect(categories.map((category) => category.label), [
      'Violence',
      'Others',
    ]);
  });

  test('The same category is retained for different report types', () {
    final categories = deduplicateIncidentCategories(const [
      IncidentCategory(
        value: 'others',
        label: 'Others',
        type: electionUpdateFormType,
      ),
      IncidentCategory(
        value: 'others',
        label: 'Others',
        type: electionIncidentFormType,
      ),
    ]);

    expect(categories, hasLength(2));
  });

  test('AppUser round-trips through json', () {
    const user = AppUser(
      id: '1',
      fullName: 'Ada Contributor',
      email: 'ada@example.com',
      phone: '08000000000',
      gender: 'Female',
      state: 'Lagos',
      stateId: '25',
      lgaId: '657',
      lga: 'Ikeja',
      registrationAreaId: '6833',
      registrationArea: 'Alausa',
      pollingUnit: '24-10-05-001 - Alausa Primary School',
    );

    expect(AppUser.fromJson(user.toJson()).registrationArea, 'Alausa');
    expect(AppUser.fromJson(user.toJson()).stateId, '25');
    expect(AppUser.fromJson(user.toJson()).lgaId, '657');
    expect(AppUser.fromJson(user.toJson()).registrationAreaId, '6833');
    expect(AppUser.fromJson(user.toJson()).hasCompleteLocation, isTrue);
    expect(
      AppUser.fromJson(user.toJson()).pollingUnit,
      '24-10-05-001 - Alausa Primary School',
    );
  });

  test('AppUser reads completed bank account details', () {
    final user = AppUser.fromJson({
      'bank_account': {
        'status': 'complete',
        'bank_code': '100033',
        'bank_name': 'PALMPAY',
        'account_number': '8132112841',
        'account_name': 'YUSUF ADESOLA IBRAHIM',
        'verified_at': '2026-11-23T22:31:14+01:00',
      },
    });

    expect(user.bankAccount?.bankName, 'PALMPAY');
    expect(user.bankAccount?.accountName, 'YUSUF ADESOLA IBRAHIM');
    expect(user.bankAccount?.maskedAccountNumber, '******2841');
    expect(user.bankAccount?.status, 'complete');
  });

  test('AppUser requires state, LGA, and RA IDs for location setup', () {
    final user = AppUser.fromJson({
      'state_id': 25,
      'lga_id': 657,
      'registration_area_id': null,
    });

    expect(user.hasCompleteLocation, isFalse);
  });

  test('AppUser requires onboarding completion even with location IDs', () {
    final user = AppUser.fromJson({
      'state_id': 25,
      'lga_id': 657,
      'registration_area_id': 6833,
      'onboarding_required': true,
    });

    expect(user.hasCompleteLocation, isTrue);
    expect(user.hasCompleteProfile, isFalse);
  });

  test('AppUser reads invited-user location objects', () {
    final user = AppUser.fromJson({
      'state': {'id': 25, 'name': 'Lagos'},
      'lga': {'id': 657, 'name': 'Ikeja'},
      'registration_area': {'id': 6833, 'name': 'Alausa'},
    });

    expect(user.state, 'Lagos');
    expect(user.lga, 'Ikeja');
    expect(user.registrationArea, 'Alausa');
    expect(user.hasCompleteLocation, isTrue);
  });

  test('DashboardStats parses current backend count keys', () {
    final stats = DashboardStats.fromJson({
      'total_submissions': 17,
      'election_result_count': 2,
      'election_incident_count': 1,
      'election_update_count': 14,
    });

    expect(stats.totalSubmissions, 17);
    expect(stats.electionDataCount, 2);
    expect(stats.incidentReportCount, 15);
  });

  test(
    'Dashboard uses the authenticated dashboard endpoint and area payload',
    () {
      expect(dashboardEndpoint, '/dashboard');
      final dashboard = DashboardData.fromJson({
        'contributor': {'name': 'Amina Bello'},
        'observation_area': {
          'level': 'registration_area',
          'id': 4801,
          'name': 'Balogun Alanamu Central',
          'state': 'Kwara',
          'state_id': 23,
          'lga': 'Ilorin West',
          'lga_id': 447,
          'registration_area': 'Balogun Alanamu Central',
          'registration_area_id': 4801,
        },
        'stats': {},
        'recent_submissions': [],
      });

      expect(dashboard.observationArea?.level, 'registration_area');
      expect(dashboard.observationArea?.name, 'Balogun Alanamu Central');
    },
  );

  test('DashboardStats supports the legacy combined incident count', () {
    final stats = DashboardStats.fromJson({
      'total_submissions': 8,
      'election_result_count': 3,
      'incident_count': 5,
    });

    expect(stats.incidentReportCount, 5);
  });

  test('DashboardSubmission recognizes election result type variants', () {
    expect(
      DashboardSubmission.fromJson({
        'form_type': 'election_result',
      }).isElectionResult,
      isTrue,
    );
    expect(
      DashboardSubmission.fromJson({
        'type': 'Election Result',
      }).isElectionResult,
      isTrue,
    );
    expect(
      DashboardSubmission.fromJson({
        'form_type': 'incident_report',
      }).isElectionResult,
      isFalse,
    );
    expect(
      DashboardSubmission.fromJson({'form_type': 'incident'}).isIncidentReport,
      isTrue,
    );
  });

  test(
    'DashboardSubmission displays backend form types as readable titles',
    () {
      expect(
        DashboardSubmission.fromJson({
          'form_type': 'election_update',
        }).displayTitle,
        'Election Update',
      );
      expect(
        DashboardSubmission.fromJson({
          'form_type': 'election_result',
        }).displayTitle,
        'Election Result',
      );
      expect(
        DashboardSubmission.fromJson({
          'form_type': 'election_incident',
        }).displayTitle,
        'Election Incident',
      );
    },
  );

  test('SubmissionCoordinates creates API payload fields', () {
    const coordinates = SubmissionCoordinates(
      latitude: 6.5244,
      longitude: 3.3792,
    );

    expect(coordinates.toPayload(), {'latitude': 6.5244, 'longitude': 3.3792});
  });

  test('Election result numbers remove leading zeroes before submission', () {
    final payload = normalizeElectionResultNumbers({
      'registered_voters': '0100',
      'accredited_voters': '080',
      'valid_votes': '060',
      'rejected_votes': '08',
      'party_votes': [
        {'party': 'ABC', 'votes': '007'},
      ],
    });

    expect(payload['registered_voters'], 100);
    expect(payload['accredited_voters'], 80);
    expect(payload['valid_votes'], 60);
    expect(payload['rejected_votes'], 8);
    expect((payload['party_votes'] as List).first['votes'], 7);
  });

  test('API dates are displayed in GMT plus one', () {
    final utcWithoutSuffix = parseApiDateTime('2026-08-04 12:30:00');
    final utcWithSuffix = parseApiDateTime('2026-08-04T12:30:00Z');

    expect(formatGmtPlusOne(utcWithoutSuffix!), '4/8/2026 1:30 PM');
    expect(formatGmtPlusOne(utcWithSuffix!), '4/8/2026 1:30 PM');
  });

  test('IncidentSubmission parses remote incidence media', () {
    final submission = IncidentSubmission.fromJson({
      'id': 1,
      'election_cycle_id': 8,
      'cycle': {'id': 8, 'name': 'Osun 2026'},
      'phase': 'during',
      'phase_label': 'During-Election',
      'category': 'violence',
      'incident_type_label': 'Violence',
      'incidence_media': [
        'https://example.com/evidence.webp',
        'https://example.com/evidence.mp4',
      ],
    });

    expect(submission.electionCycleId, 8);
    expect(submission.electionName, 'Osun 2026');
    expect(submission.phase, 'during');
    expect(submission.incidentTypeLabel, 'Violence');
    expect(submission.mediaUrls, [
      'https://example.com/evidence.webp',
      'https://example.com/evidence.mp4',
    ]);
  });

  test('IncidentSubmission parses questionnaire history records', () {
    final submission = IncidentSubmission.fromJson({
      'id': 42,
      'type': 'pre',
      'cycle': {'id': 8, 'name': 'Osun 2026'},
      'result_source': 'registration_area',
      'location': {'registration_area': 'Alekuwodo'},
      'questionnaire': {'title': 'Readiness'},
      'submitted_at': '2026-11-19T06:59:59Z',
      'received_at': '2026-11-19T09:00:00Z',
    });

    expect(submission.formType, electionUpdateFormType);
    expect(submission.category, 'pre');
    expect(submission.phase, 'pre');
    expect(submission.electionName, 'Osun 2026');
    expect(submission.locationName, 'Alekuwodo');
    expect(submission.incidentTypeLabel, 'Readiness');
  });

  test('ResultSubmission parses remote result sheets', () {
    final submission = ResultSubmission.fromJson({
      'id': 1,
      'result_sheets': ['https://example.com/result-sheet.webp'],
    });

    expect(submission.resultSheetUrls, [
      'https://example.com/result-sheet.webp',
    ]);
  });

  test('Duplicate media is detected by file content', () async {
    final directory = await Directory.systemTemp.createTemp('media_test_');
    try {
      final first = File('${directory.path}/first.webp');
      final duplicate = File('${directory.path}/renamed.webp');
      final different = File('${directory.path}/different.webp');
      await first.writeAsBytes([1, 2, 3, 4]);
      await duplicate.writeAsBytes([1, 2, 3, 4]);
      await different.writeAsBytes([1, 2, 3, 5]);

      expect(await filesHaveSameContent(first.path, duplicate.path), isTrue);
      expect(await filesHaveSameContent(first.path, different.path), isFalse);
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
