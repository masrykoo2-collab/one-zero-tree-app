import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/repositories/local_order_draft_repository.dart';

final orderDraftRepositoryProvider = Provider<LocalOrderDraftRepository>(
  (ref) => const LocalOrderDraftRepository(),
);
