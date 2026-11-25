import 'dart:io';

import 'package:hive/hive.dart';
import 'package:path_provider/path_provider.dart';

import '../models/location_option.dart';
import '../models/polling_unit.dart';
import '../../features/election_report/models/app_election.dart';
import '../../features/election_report/models/offline_submission.dart';
import '../../features/election_report/models/party.dart';
import '../../features/incident/models/incident_category.dart';

class HiveService {
  static const draftsBoxName = 'drafts';
  static const locationCacheBoxName = 'location_cache';
  static const electionDataCacheBoxName = 'election_data_cache';
  static const submissionsBoxName = 'offline_submissions';

  static void registerAdapters() {
    if (!Hive.isAdapterRegistered(1)) {
      Hive.registerAdapter(OfflineSubmissionAdapter());
    }
  }

  static Future<void> openBoxes() async {
    await Hive.openBox<Map>(draftsBoxName);
    await Hive.openBox<Map>(locationCacheBoxName);
    await Hive.openBox<Map>(electionDataCacheBoxName);
    await Hive.openBox<OfflineSubmission>(submissionsBoxName);
  }

  static Box<Map> get drafts => Hive.box<Map>(draftsBoxName);
  static Box<Map> get locationCache => Hive.box<Map>(locationCacheBoxName);
  static Box<Map> get electionDataCache =>
      Hive.box<Map>(electionDataCacheBoxName);
  static Box<OfflineSubmission> get submissions =>
      Hive.box<OfflineSubmission>(submissionsBoxName);

  static Future<void> clearAllLocalData() async {
    for (final box in <Box<dynamic>>[
      drafts,
      locationCache,
      electionDataCache,
      submissions,
    ]) {
      try {
        await box.clear();
      } catch (_) {
        // Continue clearing the remaining user data if one store is unavailable.
      }
    }

    try {
      final documents = await getApplicationDocumentsDirectory();
      final uploads = Directory('${documents.path}/media_uploads');
      if (await uploads.exists()) {
        await uploads.delete(recursive: true);
      }
      await for (final entity in documents.list()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (name.startsWith('incident_audio_') && name.endsWith('.m4a')) {
          await entity.delete();
        }
      }
    } catch (_) {
      // Session removal must continue even when an app-owned media file is busy.
    }
  }

  static String _registrationAreasKey(int lgaId) =>
      'registration_areas_lga_$lgaId';
  static String _pollingUnitsKey(int lgaId) => 'polling_units_lga_$lgaId';

  static Future<void> saveRegistrationAreas(
    int lgaId,
    List<LocationOption> areas,
  ) {
    return locationCache.put(_registrationAreasKey(lgaId), {
      'lga_id': lgaId,
      'last_updated_at': DateTime.now().toIso8601String(),
      'items': areas.map((area) => area.toJson()).toList(),
    });
  }

  static List<LocationOption> registrationAreas(int lgaId) {
    final cached = locationCache.get(_registrationAreasKey(lgaId));
    final items = cached?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => LocationOption.fromJson(Map<String, dynamic>.from(item)))
        .where((item) => item.id != 0 && item.name.isNotEmpty)
        .toList();
  }

  static DateTime? registrationAreasLastUpdatedAt(int lgaId) {
    final cached = locationCache.get(_registrationAreasKey(lgaId));
    final value = cached?['last_updated_at']?.toString();
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  static Future<void> savePollingUnits(int lgaId, List<PollingUnit> units) {
    return locationCache.put(_pollingUnitsKey(lgaId), {
      'lga_id': lgaId,
      'last_updated_at': DateTime.now().toIso8601String(),
      'items': units.map((unit) => unit.toJson()).toList(),
    });
  }

  static List<PollingUnit> pollingUnits(int lgaId) {
    final cached = locationCache.get(_pollingUnitsKey(lgaId));
    final items = cached?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => PollingUnit.fromJson(Map<String, dynamic>.from(item)))
        .where((unit) => unit.id != 0 && unit.name.isNotEmpty)
        .toList();
  }

  static DateTime? pollingUnitsLastUpdatedAt(int lgaId) {
    final cached = locationCache.get(_pollingUnitsKey(lgaId));
    final value = cached?['last_updated_at']?.toString();
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  static Future<void> saveElections(List<AppElection> elections) {
    return electionDataCache.put('elections', {
      'last_updated_at': DateTime.now().toIso8601String(),
      'items': elections.map((election) => election.toJson()).toList(),
    });
  }

  static List<AppElection> elections() {
    final cached = electionDataCache.get('elections');
    final items = cached?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => AppElection.fromJson(Map<String, dynamic>.from(item)))
        .where((election) => election.id != 0 && election.name.isNotEmpty)
        .toList();
  }

  static String _assignedElectionsKey(int electionCycleId) =>
      'assigned_elections_cycle_$electionCycleId';

  static Future<void> saveAssignedElections(
    int electionCycleId,
    List<AppElection> elections,
  ) {
    return electionDataCache.put(_assignedElectionsKey(electionCycleId), {
      'election_cycle_id': electionCycleId,
      'last_updated_at': DateTime.now().toIso8601String(),
      'items': elections.map((election) => election.toJson()).toList(),
    });
  }

  static List<AppElection> assignedElections(int electionCycleId) {
    final cached = electionDataCache.get(
      _assignedElectionsKey(electionCycleId),
    );
    final items = cached?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => AppElection.fromJson(Map<String, dynamic>.from(item)))
        .where((election) => election.id != 0 && election.name.isNotEmpty)
        .toList();
  }

  static DateTime? electionsLastUpdatedAt() {
    final cached = electionDataCache.get('elections');
    final value = cached?['last_updated_at']?.toString();
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  static String _partiesKey(int electionId) => 'parties_election_$electionId';

  static Future<void> saveParties(int electionId, List<Party> parties) {
    return electionDataCache.put(_partiesKey(electionId), {
      'election_id': electionId,
      'last_updated_at': DateTime.now().toIso8601String(),
      'items': parties.map((party) => party.toJson()).toList(),
    });
  }

  static List<Party> parties(int electionId) {
    final cached = electionDataCache.get(_partiesKey(electionId));
    final items = cached?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => Party.fromJson(Map<String, dynamic>.from(item)))
        .where((party) => party.id != 0 && party.name.isNotEmpty)
        .toList();
  }

  static DateTime? partiesLastUpdatedAt(int electionId) {
    final cached = electionDataCache.get(_partiesKey(electionId));
    final value = cached?['last_updated_at']?.toString();
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  static Future<void> saveIncidentCategories(
    String type,
    List<IncidentCategory> categories,
  ) {
    final existing = incidentCategories();
    final merged = [
      ...existing.where((category) => category.type != type),
      ...categories,
    ];
    return electionDataCache.put('report_categories', {
      'last_updated_at': DateTime.now().toIso8601String(),
      'items': merged.map((category) => category.toJson()).toList(),
    });
  }

  static List<IncidentCategory> incidentCategories({String? type}) {
    final cached = electionDataCache.get('report_categories');
    final items = cached?['items'];
    if (items is! List) return const [];
    final categories = deduplicateIncidentCategories(
      items.whereType<Map>().map(
        (item) => IncidentCategory.fromJson(Map<String, dynamic>.from(item)),
      ),
    );
    if (type == null) return categories;
    return categories.where((category) => category.type == type).toList();
  }

  static DateTime? incidentCategoriesLastUpdatedAt() {
    final cached = electionDataCache.get('report_categories');
    final value = cached?['last_updated_at']?.toString();
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  static String _userDataKey(String type, String userId) =>
      '${type}_user_$userId';

  static Future<void> saveUserList(
    String type,
    String userId,
    List<Map<String, dynamic>> items,
  ) {
    return electionDataCache.put(_userDataKey(type, userId), {
      'last_updated_at': DateTime.now().toIso8601String(),
      'items': items,
    });
  }

  static List<Map<String, dynamic>>? userList(String type, String userId) {
    final cached = electionDataCache.get(_userDataKey(type, userId));
    if (cached == null) return null;
    final items = cached['items'];
    if (items is! List) return null;
    return items
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static Future<void> saveUserData(
    String type,
    String userId,
    Map<String, dynamic> data,
  ) {
    return electionDataCache.put(_userDataKey(type, userId), {
      'last_updated_at': DateTime.now().toIso8601String(),
      'data': data,
    });
  }

  static Map<String, dynamic>? userData(String type, String userId) {
    final cached = electionDataCache.get(_userDataKey(type, userId));
    final data = cached?['data'];
    return data is Map ? Map<String, dynamic>.from(data) : null;
  }
}
