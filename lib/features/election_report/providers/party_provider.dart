import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/party_repository.dart';
import '../models/party.dart';

final partyRepositoryProvider = Provider(
  (ref) => PartyRepository(ref.watch(dioClientProvider)),
);

final partiesProvider = FutureProvider.family<List<Party>, int>((
  ref,
  electionId,
) {
  return ref.watch(partyRepositoryProvider).cachedOrFetch(electionId);
});
