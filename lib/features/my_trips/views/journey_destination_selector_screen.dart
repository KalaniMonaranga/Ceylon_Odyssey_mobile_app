import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../../destinations/widgets/destination_image.dart';
import '../models/personal_journey.dart';
import '../viewmodels/my_trips_view_model.dart';

class JourneyDestinationSelectorScreen extends ConsumerWidget {
  const JourneyDestinationSelectorScreen({
    required this.destinationId,
    super.key,
  });

  final String destinationId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destination = ref
        .watch(destinationRepositoryProvider)
        .findById(destinationId);
    final journeys = ref.watch(myTripsViewModelProvider);
    if (destination == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Add to a journey')),
        body: const AppErrorState(
          title: 'Destination unavailable',
          message: 'This place is not in the local destination catalog.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Add to a journey')),
      body: journeys.when(
        loading: () =>
            const AppLoadingState(message: 'Loading your journeys...'),
        error: (error, stackTrace) => AppErrorState(
          title: 'Your journeys could not be loaded',
          message: error.toString(),
          onRetry: () => ref.invalidate(myTripsViewModelProvider),
        ),
        data: (items) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.medium,
            AppSpacing.screenPadding,
            AppSpacing.xLarge,
          ),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.medium),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(
                        width: 72,
                        height: 72,
                        child: DestinationImage(
                          assetPath: destination.imageAsset,
                          label: destination.name,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            destination.name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            destination.location,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            Text(
              'Choose a journey and day',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              'The destination will be added only after you select a specific day.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.medium),
            if (items.isEmpty)
              AppEmptyState(
                title: 'No personal journeys yet',
                message:
                    'Create a journey and include ${destination.name} on a day you choose.',
                icon: Icons.route_outlined,
                actionLabel: 'Create a journey',
                onAction: () => context.push(
                  '/trips/new?destinationId=${Uri.encodeComponent(destination.id)}',
                ),
              )
            else ...[
              for (final journey in items)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                    key: PageStorageKey('journey-${journey.id}'),
                    leading: Icon(
                      Icons.route_outlined,
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                    title: Text(journey.title),
                    subtitle: Text(
                      '${JourneyDates.format(journey.startDate)}  –  ${JourneyDates.format(journey.endDate)}',
                    ),
                    children: [
                      for (final day in journey.days)
                        ListTile(
                          leading: const Icon(Icons.calendar_today_outlined),
                          title: Text(
                            'Day ${day.dayNumber} · ${JourneyDates.format(journey.dateForDay(day.dayNumber))}',
                          ),
                          subtitle: Text(
                            '${day.entries.length} planned ${day.entries.length == 1 ? 'entry' : 'entries'}',
                          ),
                          trailing: IconButton.filledTonal(
                            tooltip:
                                'Add ${destination.name} to day ${day.dayNumber}',
                            onPressed: () => _addToDay(
                              context,
                              ref,
                              journey,
                              day.dayNumber,
                              destination.name,
                            ),
                            icon: const Icon(Icons.add),
                          ),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: AppSpacing.small),
              OutlinedButton.icon(
                onPressed: () => context.push(
                  '/trips/new?destinationId=${Uri.encodeComponent(destination.id)}',
                ),
                icon: const Icon(Icons.add),
                label: const Text('Create a new journey with this place'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _addToDay(
    BuildContext context,
    WidgetRef ref,
    PersonalJourney journey,
    int dayNumber,
    String destinationName,
  ) async {
    try {
      await ref
          .read(myTripsViewModelProvider.notifier)
          .addEntry(
            journey.id,
            dayNumber,
            JourneyEntry(
              id: createJourneyId(),
              type: JourneyEntryType.destinationVisit,
              destinationId: destinationId,
            ),
          );
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$destinationName added to ${journey.title}, Day $dayNumber.',
          ),
        ),
      );
      context.pop();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Destination could not be added: $error')),
      );
    }
  }
}
