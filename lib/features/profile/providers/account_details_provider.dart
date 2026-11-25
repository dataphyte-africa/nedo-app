import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/account_details_repository.dart';
import '../models/bank_option.dart';

final accountDetailsRepositoryProvider = Provider<AccountDetailsRepository>(
  (ref) => AccountDetailsRepository(ref.watch(dioClientProvider)),
);

final banksProvider = FutureProvider<List<BankOption>>((ref) {
  return ref.watch(accountDetailsRepositoryProvider).banks();
});
