import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../viewmodels/favourites_view_model.dart';

Future<void> toggleFavouriteWithFeedback(
  BuildContext context,
  WidgetRef ref,
  String destinationId,
) async {
  try {
    await ref.read(favouritesViewModelProvider.notifier).toggle(destinationId);
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Could not update favourites. Please try again.'),
        ),
      );
  }
}
