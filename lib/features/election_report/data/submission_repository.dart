import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/network/queue_decision.dart';
import '../../../core/storage/shared_prefs_service.dart';
import '../models/offline_submission.dart';

const electionUpdateSubmissionEndpoint = '/updates';
const incidentSubmissionEndpoint = '/incidents';
const electionResultSubmissionEndpoint = '/results';

String generateIdempotencyKey() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
      '${hex.substring(20)}';
}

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
    final idempotencyKey =
        payload['_idempotency_key']?.toString() ?? generateIdempotencyKey();
    final fields = normalizeElectionResultNumbers(payload)
      ..removeWhere((key, _) => key.startsWith('_'));
    _logSubmit(
      label: 'Election Submission Payload',
      endpoint: electionResultSubmissionEndpoint,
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
      electionResultSubmissionEndpoint,
      data: formData,
      options: Options(
        contentType: Headers.multipartFormDataContentType,
        headers: {
          'Idempotency-Key': idempotencyKey,
          'Accept': 'application/json',
        },
      ),
    );
    _logSubmitResponse(electionResultSubmissionEndpoint, response);
  }

  Future<void> submitIncident(
    Map<String, dynamic> payload,
    List<String> mediaPaths,
  ) async {
    final idempotencyKey =
        payload['_idempotency_key']?.toString() ?? generateIdempotencyKey();
    final recordedAudioPath = payload['_recorded_audio_path']?.toString();
    final fields = Map<String, dynamic>.from(payload)
      ..removeWhere((key, _) => key.startsWith('_') || key == 'form_type');
    _logSubmit(
      endpoint: incidentSubmissionEndpoint,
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
      incidentSubmissionEndpoint,
      data: formData,
      options: Options(
        contentType: Headers.multipartFormDataContentType,
        headers: {
          'Idempotency-Key': idempotencyKey,
          'Accept': 'application/json',
        },
      ),
    );
    _logSubmitResponse(incidentSubmissionEndpoint, response);
  }

  Future<void> submitElectionUpdate(
    Map<String, dynamic> payload,
    List<String> mediaPaths,
  ) async {
    final idempotencyKey =
        payload['_idempotency_key']?.toString() ?? generateIdempotencyKey();
    const allowedFields = {
      'election_cycle_id',
      'update_questionnaire_id',
      'result_source',
      'polling_unit_id',
      'registration_area_id',
      'type',
      'submitted_at',
      'latitude',
      'longitude',
    };
    final fields = <String, dynamic>{
      for (final entry in payload.entries)
        if (allowedFields.contains(entry.key)) entry.key: entry.value,
    };
    final answerValues = _mapValue(payload['_answer_values']);
    final answerDescriptions = _mapValue(payload['_answer_descriptions']);
    final answerEvidence = _mapValue(payload['_answer_evidence_paths']);
    if (answerEvidence.isEmpty &&
        mediaPaths.isNotEmpty &&
        answerValues.isNotEmpty) {
      answerEvidence[answerValues.keys.first] = mediaPaths;
    }
    _logSubmit(
      endpoint: electionUpdateSubmissionEndpoint,
      payload: fields,
      mediaPaths: mediaPaths,
    );
    final formData = FormData();
    for (final entry in fields.entries) {
      formData.fields.add(MapEntry(entry.key, _formFieldValue(entry.value)));
    }
    for (final entry in answerValues.entries) {
      final index = entry.key.toString();
      final value = entry.value;
      if (value is List) {
        for (final item in value) {
          formData.fields.add(
            MapEntry('answers[$index][value][]', _formFieldValue(item)),
          );
        }
      } else {
        formData.fields.add(
          MapEntry('answers[$index][value]', _formFieldValue(value)),
        );
      }
    }
    for (final entry in answerDescriptions.entries) {
      final description = entry.value?.toString().trim() ?? '';
      if (description.isEmpty) continue;
      formData.fields.add(
        MapEntry('answers[${entry.key}][description]', description),
      );
    }
    for (final entry in answerEvidence.entries) {
      final paths = entry.value is List
          ? (entry.value as List).map((path) => path.toString()).toList()
          : const <String>[];
      for (final path in paths) {
        formData.files.add(
          MapEntry(
            'answers[${entry.key}][evidence][]',
            await MultipartFile.fromFile(path),
          ),
        );
      }
    }
    final response = await _client.dio.post(
      electionUpdateSubmissionEndpoint,
      data: formData,
      options: Options(
        contentType: Headers.multipartFormDataContentType,
        headers: {
          'Idempotency-Key': idempotencyKey,
          'Accept': 'application/json',
        },
      ),
    );
    _logSubmitResponse(electionUpdateSubmissionEndpoint, response);
  }

  Map<String, dynamic> _mapValue(dynamic value) {
    if (value is Map) {
      return Map<String, dynamic>.from(
        value.map((key, item) => MapEntry(key.toString(), item)),
      );
    }
    return <String, dynamic>{};
  }

  Future<void> submitOffline(OfflineSubmission submission) {
    final request = submission.type == SubmissionType.electionReport
        ? submitElectionResult(submission.payload, submission.mediaPaths)
        : submission.payload['form_type']?.toString() == 'election_update'
        ? submitElectionUpdate(submission.payload, submission.mediaPaths)
        : submitIncident(submission.payload, submission.mediaPaths);
    return request.timeout(submissionSendTimeout);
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
