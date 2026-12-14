import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/destination.dart';
import '../models/destination_actions.dart';
import 'destination_catalog_provider.dart';

final destinationDetailsProvider = Provider.family<Destination?, String>(
  (ref, id) => ref.watch(destinationRepositoryProvider).findById(id),
);

final destinationTripActionsProvider = Provider<DestinationTripActions>(
  (ref) => const UnavailableDestinationTripActions(),
);
