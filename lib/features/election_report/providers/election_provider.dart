import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/election_repository.dart';
import '../models/app_election.dart';
import 'party_provider.dart';

final electionRepositoryProvider = Provider(
  (ref) => ElectionRepository(ref.watch(dioClientProvider)),
);

final electionsProvider = FutureProvider<List<AppElection>>((ref) async {
  return ref.watch(electionRepositoryProvider).cycles();
});

final assignedElectionsProvider = FutureProvider.family<List<AppElection>, int>(
  (ref, electionCycleId) async {
    final elections = await ref
        .watch(electionRepositoryProvider)
        .assignedElections(electionCycleId: electionCycleId);
    unawaited(
      ref
          .watch(partyRepositoryProvider)
          .predownloadForActiveElections(elections),
    );
    return elections;
  },
);
