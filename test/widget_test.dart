import 'package:election_contributor/features/auth/models/app_user.dart';
import 'package:election_contributor/features/auth/data/auth_repository.dart';
import 'package:election_contributor/features/home/models/dashboard_data.dart';
import 'package:election_contributor/features/incident/models/incident_submission.dart';
import 'package:election_contributor/features/incident/models/incident_category.dart';
import 'package:election_contributor/features/incident/data/incident_category_repository.dart';
import 'package:election_contributor/features/incident/providers/incident_submission_provider.dart';
import 'package:election_contributor/features/election_report/models/offline_submission.dart';
import 'package:election_contributor/features/election_report/models/result_submission.dart';
import 'package:election_contributor/features/election_report/data/submission_repository.dart';
import 'dart:io';

import 'package:election_contributor/core/network/dio_client.dart';
import 'package:election_contributor/core/services/submission_location_service.dart';
import 'package:election_contributor/core/utils/app_date_time.dart';
import 'package:election_contributor/core/utils/file_comparison.dart';
import 'package:election_contributor/core/widgets/environment_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('DioClient uses the production API v1 base URL', () {
    expect(
      DioClient.configuredBaseUrl,
      'https://election.dataphyte.com/api/v1',
    );
    expect(
      DioClient().dio.options.baseUrl,
      'https://election.dataphyte.com/api/v1/',
    );
    expect(DioClient.isStagingEnvironment, isFalse);
  });

  test('Account deletion uses the agreed API endpoint', () {
    expect(accountDeletionEndpoint, '/account-deletion');
  });

  testWidgets('Staging environment banner is hidden in production', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: EnvironmentBanner(child: SizedBox())),
    );

    expect(find.text('STAGING'), findsNothing);
  });

  test('Update and incident reports use the election report endpoint', () {
    expect(updateIncidentSubmissionEndpoint, 'submissions/election-report');
  });

  test('Report categories use the election report categories endpoint', () {
    expect(electionReportCategoriesEndpoint, '/election-reports/categories');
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

  test('AppUser requires state, LGA, and RA IDs for location setup', () {
    final user = AppUser.fromJson({
      'state_id': 25,
      'lga_id': 657,
      'registration_area_id': null,
    });

    expect(user.hasCompleteLocation, isFalse);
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
      'incidence_media': [
        'https://example.com/evidence.webp',
        'https://example.com/evidence.mp4',
      ],
    });

    expect(submission.mediaUrls, [
      'https://example.com/evidence.webp',
      'https://example.com/evidence.mp4',
    ]);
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
