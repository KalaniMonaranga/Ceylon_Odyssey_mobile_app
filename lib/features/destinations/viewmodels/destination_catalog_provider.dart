import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/destination_repository.dart';

final destinationRepositoryProvider = Provider<DestinationRepository>(
  (ref) => const DestinationRepository(),
);
