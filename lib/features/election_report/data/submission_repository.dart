import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/dio_client.dart';
import '../models/offline_submission.dart';

class SubmissionRepository {
  SubmissionRepository(this._client);
  final DioClient _client;

  Future<void> submitElectionResult(
    Map<String, dynamic> payload,
    List<String> mediaPaths,
  ) async {
    final fields = Map<String, dynamic>.from(payload)
      ..removeWhere((key, _) => key.startsWith('_'));
    _logSubmit(
      endpoint: '/submissions/election-data',
      payload: fields,
      mediaPaths: mediaPaths,
    );
    final formData = FormData();
    for (final entry in fields.entries) {
      if (entry.key == 'party_votes') continue;
      formData.fields.add(MapEntry(entry.key, entry.value.toString()));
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
      '/submissions/election-data',
      data: formData,
    );
    _logSubmitResponse('/submissions/election-data', response);
  }

  Future<void> submitIncident(
    Map<String, dynamic> payload,
    List<String> mediaPaths,
  ) async {
    final recordedAudioPath = payload['_recorded_audio_path']?.toString();
    final fields = Map<String, dynamic>.from(payload)
      ..removeWhere((key, _) => key.startsWith('_'));
    _logSubmit(
      endpoint: '/submissions/incident-report',
      payload: fields,
      mediaPaths: mediaPaths,
      recordedAudioPath: recordedAudioPath,
    );
    final formData = FormData.fromMap({
      ...fields,
      'incidence_media[]': [
        for (final path in mediaPaths) await MultipartFile.fromFile(path),
      ],
      if (recordedAudioPath != null && recordedAudioPath.isNotEmpty)
        'recorded_audio': await MultipartFile.fromFile(recordedAudioPath),
    });
    final response = await _client.dio.post(
      '/submissions/incident-report',
      data: formData,
    );
    _logSubmitResponse('/submissions/incident-report', response);
  }

  Future<void> submitOffline(OfflineSubmission submission) {
    return submission.type == SubmissionType.electionReport
        ? submitElectionResult(submission.payload, submission.mediaPaths)
        : submitIncident(submission.payload, submission.mediaPaths);
  }

  void _logSubmit({
    required String endpoint,
    required Map<String, dynamic> payload,
    required List<String> mediaPaths,
    String? recordedAudioPath,
  }) {
    if (!kDebugMode) return;
    final body = {
      'endpoint': endpoint,
      'payload': payload,
      if (mediaPaths.isNotEmpty) 'media_paths': mediaPaths,
      if (recordedAudioPath != null && recordedAudioPath.isNotEmpty)
        'recorded_audio_path': recordedAudioPath,
    };
    debugPrint(
      '[Submit Payload]\n${const JsonEncoder.withIndent('  ').convert(body)}',
    );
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
