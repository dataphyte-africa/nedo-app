import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../app/theme.dart';
import '../utils/app_date_time.dart';
import '../storage/hive_service.dart';
import 'app_card.dart';
import 'section_header.dart';

class LocalDataStatusCard extends StatelessWidget {
  const LocalDataStatusCard({super.key, required this.lgaId});

  final int? lgaId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        HiveService.electionDataCache.listenable(),
        HiveService.locationCache.listenable(),
      ]),
      builder: (context, _) {
        final records = _records();
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Available offline'),
              const SizedBox(height: 4),
              const Text(
                'Reference data saved on this device.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 14),
              for (final record in records) ...[
                _LocalDataRow(record: record),
                if (record != records.last)
                  const Divider(height: 20, color: AppColors.border),
              ],
            ],
          ),
        );
      },
    );
  }

  List<_LocalDataRecord> _records() {
    final partyCaches = HiveService.electionDataCache.keys
        .whereType<String>()
        .where((key) => key.startsWith('parties_election_'))
        .map(HiveService.electionDataCache.get)
        .whereType<Map>()
        .toList();
    final partyCount = partyCaches.fold<int>(
      0,
      (total, cache) => total + _itemCount(cache),
    );
    final partyLastUpdated = _latest(
      partyCaches.map(_lastUpdatedAt).whereType<DateTime>(),
    );

    return [
      _LocalDataRecord(
        label: 'Elections',
        icon: Icons.how_to_vote_rounded,
        count: HiveService.elections().length,
        lastUpdatedAt: HiveService.electionsLastUpdatedAt(),
      ),
      _LocalDataRecord(
        label: 'Parties',
        icon: Icons.groups_rounded,
        count: partyCount,
        detail: partyCaches.isEmpty
            ? null
            : 'Across ${partyCaches.length} election${partyCaches.length == 1 ? '' : 's'}',
        lastUpdatedAt: partyLastUpdated,
      ),
      _LocalDataRecord(
        label: 'Report categories',
        icon: Icons.category_rounded,
        count: HiveService.incidentCategories().length,
        lastUpdatedAt: HiveService.incidentCategoriesLastUpdatedAt(),
      ),
      _LocalDataRecord(
        label: 'Registration areas',
        icon: Icons.map_rounded,
        count: lgaId == null ? 0 : HiveService.registrationAreas(lgaId!).length,
        lastUpdatedAt: lgaId == null
            ? null
            : HiveService.registrationAreasLastUpdatedAt(lgaId!),
      ),
      _LocalDataRecord(
        label: 'Polling units',
        icon: Icons.location_on_rounded,
        count: lgaId == null ? 0 : HiveService.pollingUnits(lgaId!).length,
        lastUpdatedAt: lgaId == null
            ? null
            : HiveService.pollingUnitsLastUpdatedAt(lgaId!),
      ),
    ];
  }

  int _itemCount(Map cache) {
    final items = cache['items'];
    return items is List ? items.length : 0;
  }

  DateTime? _lastUpdatedAt(Map cache) {
    return DateTime.tryParse(cache['last_updated_at']?.toString() ?? '');
  }

  DateTime? _latest(Iterable<DateTime> values) {
    DateTime? latest;
    for (final value in values) {
      if (latest == null || value.isAfter(latest)) latest = value;
    }
    return latest;
  }
}

class _LocalDataRow extends StatelessWidget {
  const _LocalDataRow({required this.record});

  final _LocalDataRecord record;

  @override
  Widget build(BuildContext context) {
    final available = record.count > 0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: (available ? AppColors.primary : AppColors.muted).withValues(
              alpha: .09,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            record.icon,
            size: 20,
            color: available ? AppColors.primary : AppColors.muted,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                record.label,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 3),
              Text(
                record.lastUpdatedAt == null
                    ? 'Not synced yet'
                    : 'Last synced ${_formatDateTime(record.lastUpdatedAt!)}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12),
              ),
              if (record.detail != null) ...[
                const SizedBox(height: 2),
                Text(
                  record.detail!,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
          decoration: BoxDecoration(
            color: (available ? AppColors.primary : AppColors.muted).withValues(
              alpha: .09,
            ),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '${record.count}',
            style: TextStyle(
              color: available ? AppColors.primary : AppColors.muted,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  static String _formatDateTime(DateTime value) {
    return formatGmtPlusOne(value, twelveHour: false);
  }
}

class _LocalDataRecord {
  const _LocalDataRecord({
    required this.label,
    required this.icon,
    required this.count,
    required this.lastUpdatedAt,
    this.detail,
  });

  final String label;
  final IconData icon;
  final int count;
  final DateTime? lastUpdatedAt;
  final String? detail;
}
