import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/election_repository.dart';
import '../models/app_election.dart';

final electionRepositoryProvider = Provider(
  (ref) => ElectionRepository(ref.watch(dioClientProvider)),
);

final electionsProvider = FutureProvider<List<AppElection>>((ref) {
  return ref.watch(electionRepositoryProvider).elections();
});
