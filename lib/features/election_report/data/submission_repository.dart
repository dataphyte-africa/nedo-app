import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/storage/shared_prefs_service.dart';
import '../models/offline_submission.dart';

const updateIncidentSubmissionEndpoint = 'submissions/election-report';

Map<String, dynamic> normalizeElectionResultNumbers(
  Map<String, dynamic> payload,
) {
  final normalized = Map<String, dynamic>.from(payload);
  const voteFields = [
    'registered_voters',
    'accredited_voters',
    'valid_votes',
    'rejected_votes',
  ];
  for (final field in voteFields) {
    final value = int.tryParse(normalized[field]?.toString().trim() ?? '');
    if (value != null) normalized[field] = value;
  }

  final partyVotes = normalized['party_votes'];
  if (partyVotes is List) {
    normalized['party_votes'] = partyVotes.map((item) {
      if (item is! Map) return item;
      final vote = Map<String, dynamic>.from(item);
      final value = int.tryParse(vote['votes']?.toString().trim() ?? '');
      if (value != null) vote['votes'] = value;
      return vote;
    }).toList();
  }
  return normalized;
}

class SubmissionRepository {
  SubmissionRepository(this._client);
  final DioClient _client;

  Future<void> submitElectionResult(
    Map<String, dynamic> payload,
    List<String> mediaPaths,
  ) async {
    final fields = normalizeElectionResultNumbers(payload)
      ..removeWhere((key, _) => key.startsWith('_'));
    _logSubmit(
      label: 'Election Submission Payload',
      endpoint: '/submissions/election-result',
      payload: fields,
      mediaPaths: mediaPaths,
    );
    final formData = FormData();
    for (final entry in fields.entries) {
      if (entry.key == 'party_votes') continue;
      formData.fields.add(MapEntry(entry.key, _formFieldValue(entry.value)));
    }
    final partyVotes = fields['party_votes'];
    if (partyVotes is List) {
      for (var index = 0; index < partyVotes.length; index++) {
        final partyVote = partyVotes[index];
        if (partyVote is! Map) continue;
        formData.fields.add(
          MapEntry(
            'party_votes[$index][party]',
            partyVote['party']?.toString() ?? '',
          ),
        );
        formData.fields.add(
          MapEntry(
            'party_votes[$index][votes]',
            partyVote['votes']?.toString() ?? '',
          ),
        );
      }
    }
    for (final path in mediaPaths) {
      formData.files.add(
        MapEntry('result_sheets[]', await MultipartFile.fromFile(path)),
      );
    }
    final response = await _client.dio.post(
      '/submissions/election-result',
      data: formData,
    );
    _logSubmitResponse('/submissions/election-result', response);
  }

  Future<void> submitIncident(
    Map<String, dynamic> payload,
    List<String> mediaPaths,
  ) async {
    final recordedAudioPath = payload['_recorded_audio_path']?.toString();
    final fields = Map<String, dynamic>.from(payload)
      ..removeWhere((key, _) => key.startsWith('_'));
    _logSubmit(
      endpoint: updateIncidentSubmissionEndpoint,
      payload: fields,
      mediaPaths: mediaPaths,
      recordedAudioPath: recordedAudioPath,
    );
    final formData = FormData();
    for (final entry in fields.entries) {
      formData.fields.add(MapEntry(entry.key, _formFieldValue(entry.value)));
    }
    for (final path in mediaPaths) {
      formData.files.add(
        MapEntry('incidence_media[]', await MultipartFile.fromFile(path)),
      );
    }
    if (recordedAudioPath != null && recordedAudioPath.isNotEmpty) {
      formData.files.add(
        MapEntry(
          'recorded_audio',
          await MultipartFile.fromFile(recordedAudioPath),
        ),
      );
    }
    final response = await _client.dio.post(
      updateIncidentSubmissionEndpoint,
      data: formData,
    );
    _logSubmitResponse(updateIncidentSubmissionEndpoint, response);
  }

  Future<void> submitOffline(OfflineSubmission submission) {
    return submission.type == SubmissionType.electionReport
        ? submitElectionResult(submission.payload, submission.mediaPaths)
        : submitIncident(submission.payload, submission.mediaPaths);
  }

  String _formFieldValue(dynamic value) {
    if (value is bool) return value ? '1' : '0';
    return value.toString();
  }

  void _logSubmit({
    String label = 'Submit Payload',
    required String endpoint,
    required Map<String, dynamic> payload,
    required List<String> mediaPaths,
    String? recordedAudioPath,
  }) {
    if (!kDebugMode) return;
    final token = SharedPrefsService.token;
    debugPrint(
      '[Submission Token] ${token == null ? 'Not available' : 'Bearer $token'}',
    );
    final body = {
      'endpoint': endpoint,
      'payload': payload,
      if (mediaPaths.isNotEmpty) 'media_paths': mediaPaths,
      if (recordedAudioPath != null && recordedAudioPath.isNotEmpty)
        'recorded_audio_path': recordedAudioPath,
    };
    debugPrint('[$label]\n${const JsonEncoder.withIndent('  ').convert(body)}');
  }

  void _logSubmitResponse(String endpoint, Response<dynamic> response) {
    if (!kDebugMode) return;
    final body = {
      'endpoint': endpoint,
      'status_code': response.statusCode,
      'response': response.data,
    };
    debugPrint(
      '[Submit Response]\n${const JsonEncoder.withIndent('  ').convert(body)}',
    );
  }
}
