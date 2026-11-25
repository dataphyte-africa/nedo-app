import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../data/questionnaire_repository.dart';
import '../models/questionnaire.dart';

final questionnaireRepositoryProvider = Provider(
  (ref) => QuestionnaireRepository(ref.watch(dioClientProvider)),
);

final questionnaireProvider = FutureProvider.autoDispose
    .family<Questionnaire, QuestionnaireQuery>((ref, query) {
      return ref.watch(questionnaireRepositoryProvider).fetch(query);
    });
