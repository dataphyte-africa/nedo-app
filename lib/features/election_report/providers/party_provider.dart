import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/party_repository.dart';
import '../models/party.dart';

final partyRepositoryProvider = Provider(
  (ref) => PartyRepository(ref.watch(dioClientProvider)),
);

final partiesProvider = FutureProvider<List<Party>>((ref) {
  return ref.watch(partyRepositoryProvider).parties();
});
