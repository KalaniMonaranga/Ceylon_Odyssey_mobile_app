import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/destination.dart';
import 'destination_catalog_provider.dart';

final destinationDetailsProvider = Provider.family<Destination?, String>(
  (ref, id) => ref.watch(destinationRepositoryProvider).findById(id),
);
