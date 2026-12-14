import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../models/personal_journey.dart';
import '../viewmodels/my_trips_view_model.dart';

class MyTripsScreen extends ConsumerWidget {
  const MyTripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final journeys = ref.watch(myTripsViewModelProvider);
    final destinations = ref.watch(destinationRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Trips')),
      floatingActionButton: journeys.hasValue
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/trips/new'),
              icon: const Icon(Icons.add),
              label: const Text('Plan a journey'),
            )
          : null,
      body: journeys.when(
        loading: () =>
            const AppLoadingState(message: 'Loading your personal journeys...'),
        error: (error, stackTrace) => _JourneyLoadError(
          error: error,
          onRetry: () => ref.invalidate(myTripsViewModelProvider),
          onRestore: error is JourneyRecoveryAvailableException
              ? () => _restoreBackup(context, ref)
              : null,
        ),
        data: (items) => items.isEmpty
            ? AppEmptyState(
                title: 'Start planning your own journey',
                message: 'Save your dates, places and activities in a personal itinerary stored on this device.',
                icon: Icons.route_outlined,
                actionLabel: 'Create a journey',
                onAction: () => context.push('/trips/new'),
              )
            : LayoutBuilder(
                builder: (context, constraints) => Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 820),
                    child: ListView.separated(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenPadding,
                        AppSpacing.medium,
                        AppSpacing.screenPadding,
                        104,
                      ),
                      itemCount: items.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: AppSpacing.medium),
                      itemBuilder: (context, index) => _JourneyCard(
                        journey: items[index],
                        onTap: () => context.push('/trips/${items[index].id}'),
                        destinationName: (id) =>
                            destinations.findById(id)?.name ?? 'Unknown place',
                      ),
                    ),
                  ),
                ),
              ),
      ),
    );
  }

  Future<void> _restoreBackup(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.restore),
        title: const Text('Restore the previous saved journeys?'),
        content: const Text(
          'The current saved data cannot be read. This restores the last known good local copy.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Restore copy'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(myTripsViewModelProvider.notifier).restoreBackup();
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('The previous journeys could not be restored.'),
        ),
      );
    }
  }
}

class _JourneyCard extends StatelessWidget {
  const _JourneyCard({
    required this.journey,
    required this.onTap,
    required this.destinationName,
  });

  final PersonalJourney journey;
  final VoidCallback onTap;
  final String Function(String id) destinationName;

  @override
  Widget build(BuildContext context) {
    final places = <String>[];
    for (final day in journey.days) {
      for (final entry in day.entries) {
        if (entry.type == JourneyEntryType.destinationVisit &&
            entry.destinationId != null) {
          final name = destinationName(entry.destinationId!);
          if (!places.contains(name)) places.add(name);
        }
      }
    }
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      journey.title,
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      '${JourneyDates.format(journey.startDate)}  –  ${JourneyDates.format(journey.endDate)}',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  Text(
                    '${journey.durationDays} ${journey.durationDays == 1 ? 'day' : 'days'}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (places.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  places.join('  ·  '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'PERSONAL JOURNEY · SAVED ON THIS DEVICE',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  letterSpacing: 0.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _JourneyLoadError extends StatelessWidget {
  const _JourneyLoadError({
    required this.error,
    required this.onRetry,
    this.onRestore,
  });

  final Object error;
  final VoidCallback onRetry;
  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.large),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.error_outline, size: 48),
          const SizedBox(height: 16),
          Text(
            'Your journeys could not be loaded',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            error.toString(),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            children: [
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
              if (onRestore != null)
                FilledButton.icon(
                  onPressed: onRestore,
                  icon: const Icon(Icons.restore),
                  label: const Text('Restore previous copy'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
