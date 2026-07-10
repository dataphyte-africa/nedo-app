import 'package:hive/hive.dart';

import '../models/location_option.dart';
import '../models/polling_unit.dart';
import '../../features/election_report/models/app_election.dart';
import '../../features/election_report/models/offline_submission.dart';
import '../../features/election_report/models/party.dart';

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

  static DateTime? electionsLastUpdatedAt() {
    final cached = electionDataCache.get('elections');
    final value = cached?['last_updated_at']?.toString();
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  static Future<void> saveParties(List<Party> parties) {
    return electionDataCache.put('parties', {
      'last_updated_at': DateTime.now().toIso8601String(),
      'items': parties.map((party) => party.toJson()).toList(),
    });
  }

  static List<Party> parties() {
    final cached = electionDataCache.get('parties');
    final items = cached?['items'];
    if (items is! List) return const [];
    return items
        .whereType<Map>()
        .map((item) => Party.fromJson(Map<String, dynamic>.from(item)))
        .where((party) => party.id != 0 && party.name.isNotEmpty)
        .toList();
  }

  static DateTime? partiesLastUpdatedAt() {
    final cached = electionDataCache.get('parties');
    final value = cached?['last_updated_at']?.toString();
    if (value == null) return null;
    return DateTime.tryParse(value);
  }
}
