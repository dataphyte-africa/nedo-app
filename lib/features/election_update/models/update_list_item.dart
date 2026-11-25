enum UpdateListStatus { inProgress, submitted }

class UpdateListItem {
  const UpdateListItem({
    required this.locationName,
    required this.locationLevel,
    String? electionCycle,
    @Deprecated('Use electionCycle') String? electionName,
    required this.occurredAt,
    required this.phase,
    required this.status,
    this.id,
  }) : electionCycle =
           electionCycle ?? electionName ?? 'Election cycle unavailable';

  final String? id;
  final String locationName;
  final String locationLevel;
  final String electionCycle;
  final DateTime? occurredAt;
  final String phase;
  final UpdateListStatus status;
}
