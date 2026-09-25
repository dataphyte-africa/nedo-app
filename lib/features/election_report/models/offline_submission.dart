import 'package:hive/hive.dart';

enum SubmissionType { electionReport, incident }

enum SubmissionStatus { submitted, offline, syncing, failed }

class OfflineSubmission extends HiveObject {
  OfflineSubmission({
    required this.id,
    required this.type,
    required this.payload,
    required this.mediaPaths,
    required this.status,
    required this.createdAt,
    this.userId,
    this.errorMessage,
    List<String>? failureHistory,
  }) : failureHistory = failureHistory ?? <String>[];

  final String id;
  final SubmissionType type;
  final Map<String, dynamic> payload;
  final List<String> mediaPaths;
  SubmissionStatus status;
  final DateTime createdAt;
  final String? userId;
  String? errorMessage;
  final List<String> failureHistory;

  OfflineSubmission copyWithLocalEdits({
    required Map<String, dynamic> payload,
    required List<String> mediaPaths,
  }) {
    return OfflineSubmission(
      id: id,
      type: type,
      payload: payload,
      mediaPaths: mediaPaths,
      status: SubmissionStatus.offline,
      createdAt: createdAt,
      userId: userId,
      errorMessage: errorMessage,
      failureHistory: List<String>.from(failureHistory),
    );
  }
}

class OfflineSubmissionAdapter extends TypeAdapter<OfflineSubmission> {
  @override
  final int typeId = 1;

  @override
  OfflineSubmission read(BinaryReader reader) {
    return OfflineSubmission(
      id: reader.readString(),
      type: SubmissionType.values[reader.readInt()],
      payload: Map<String, dynamic>.from(reader.readMap()),
      mediaPaths: List<String>.from(reader.readList()),
      status: SubmissionStatus.values[reader.readInt()],
      createdAt: DateTime.fromMillisecondsSinceEpoch(reader.readInt()),
      errorMessage: reader.read() as String?,
      userId: reader.availableBytes > 0 ? reader.read() as String? : null,
      failureHistory: reader.availableBytes > 0
          ? List<String>.from(reader.readList())
          : <String>[],
    );
  }

  @override
  void write(BinaryWriter writer, OfflineSubmission obj) {
    writer
      ..writeString(obj.id)
      ..writeInt(obj.type.index)
      ..writeMap(obj.payload)
      ..writeList(obj.mediaPaths)
      ..writeInt(obj.status.index)
      ..writeInt(obj.createdAt.millisecondsSinceEpoch)
      ..write(obj.errorMessage)
      ..write(obj.userId)
      ..writeList(obj.failureHistory);
  }
}
