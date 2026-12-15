import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../destinations/data/destination_repository.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../../../core/models/geo_coordinates.dart';
import '../models/tour_accommodation.dart';
import '../models/tour_day.dart';
import '../models/tour_package.dart';
import '../models/tour_stop.dart';
import '../viewmodels/tour_package_providers.dart';
import '../widgets/tour_package_artwork.dart';
import '../widgets/tour_package_card.dart';

class TourPackageDetailsScreen extends ConsumerWidget {
  const TourPackageDetailsScreen({required this.packageId, super.key});

  final String packageId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final package = ref.watch(publishedTourPackageProvider(packageId));
    final destinations = ref.watch(destinationRepositoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Tour details')),
      body: package.when(
        loading: () =>
            const AppLoadingState(message: 'Loading tour details...'),
        error: (error, stackTrace) => AppErrorState(
          title: 'Tour details could not be loaded',
          message: 'Please try again.',
          onRetry: () =>
              ref.invalidate(publishedTourPackageProvider(packageId)),
        ),
        data: (item) {
          if (item == null || item.status != TourPackageStatus.published) {
            return AppEmptyState(
              title: 'Tour package unavailable',
              message: 'This package is not currently published in the customer catalogue.',
              actionLabel: 'Browse tour packages',
              onAction: () => context.go('/tours'),
            );
          }
          return LayoutBuilder(
            builder: (context, constraints) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.medium,
                    AppSpacing.screenPadding,
                    AppSpacing.xLarge,
                  ),
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.large),
                      child: TourPackageArtwork(
                        package: item,
                        destinations: destinations,
                        height: constraints.maxWidth < 520 ? 210 : 320,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.large),
                    Text(
                      item.title,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    if (item.summary.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.small),
                      Text(
                        item.summary,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.medium),
                    Wrap(
                      spacing: AppSpacing.small,
                      runSpacing: AppSpacing.small,
                      children: [
                        _InfoChip(
                          icon: Icons.calendar_month_outlined,
                          label:
                              '${item.durationDays} ${item.durationDays == 1 ? 'day' : 'days'}',
                        ),
                        _InfoChip(
                          icon: Icons.nights_stay_outlined,
                          label:
                              '${item.nights} ${item.nights == 1 ? 'night' : 'nights'}',
                        ),
                        for (final category in item.categoryIds)
                          _InfoChip(icon: Icons.sell_outlined, label: category),
                      ],
                    ),
                    if (item.description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.large),
                      _SectionHeading(title: 'About this tour'),
                      const SizedBox(height: AppSpacing.small),
                      Text(
                        item.description,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                    if (item.pricing != null) ...[
                      const SizedBox(height: AppSpacing.large),
                      _PricingCard(package: item),
                    ],
                    const SizedBox(height: AppSpacing.xLarge),
                    _SectionHeading(title: 'Day-by-day itinerary'),
                    const SizedBox(height: AppSpacing.medium),
                    for (final day in item.days) ...[
                      _TourDayCard(day: day, destinations: destinations),
                      const SizedBox(height: AppSpacing.medium),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TourDayCard extends StatelessWidget {
  const _TourDayCard({required this.day, required this.destinations});

  final TourDay day;
  final DestinationRepository destinations;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            day.title.isEmpty
                ? 'Day ${day.dayNumber}'
                : 'Day ${day.dayNumber} · ${day.title}',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (day.description.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xSmall),
            Text(
              day.description,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          if (day.stops.isEmpty) ...[
            const SizedBox(height: AppSpacing.small),
            Text(
              'No listed visits or activities for this day.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ] else ...[
            const SizedBox(height: AppSpacing.small),
            for (final stop in day.stops)
              _TourStopTile(stop: stop, destinations: destinations),
          ],
          if (day.overnightAccommodation != null) ...[
            const SizedBox(height: AppSpacing.small),
            _AccommodationCard(accommodation: day.overnightAccommodation!),
          ],
        ],
      ),
    ),
  );
}

class _TourStopTile extends StatelessWidget {
  const _TourStopTile({required this.stop, required this.destinations});

  final TourStop stop;
  final DestinationRepository destinations;

  @override
  Widget build(BuildContext context) {
    final destination = stop.destinationId == null
        ? null
        : destinations.findById(stop.destinationId!);
    final isVisit = stop.type == TourStopType.destinationVisit;
    final coordinates = stop.coordinates ?? destination?.coordinates;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.small),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isVisit
                ? Icons.location_on_outlined
                : Icons.local_activity_outlined,
            color: Theme.of(context).colorScheme.secondary,
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isVisit ? 'Destination visit' : 'Activity',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                ),
                Text(
                  destination?.name ?? stop.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (stop.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(stop.description),
                ],
                if (destination != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    destination.location,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (stop.time != null) ...[
                  const SizedBox(height: 4),
                  Text('Planned time · ${stop.time}'),
                ],
                if (coordinates != null) ...[
                  const SizedBox(height: 4),
                  _CoordinatesText(coordinates: coordinates),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccommodationCard extends StatelessWidget {
  const _AccommodationCard({required this.accommodation});

  final TourAccommodation accommodation;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.hotel_outlined,
                color: Theme.of(context).colorScheme.secondary,
              ),
              const SizedBox(width: AppSpacing.small),
              Expanded(
                child: Text(
                  accommodation.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xSmall),
          Text(
            'Planned overnight accommodation · Not a confirmed reservation',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (accommodation.address.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xSmall),
            Text(accommodation.address),
          ],
          if (accommodation.coordinates != null) ...[
            const SizedBox(height: AppSpacing.xSmall),
            _CoordinatesText(coordinates: accommodation.coordinates!),
          ],
        ],
      ),
    ),
  );
}

class _PricingCard extends StatelessWidget {
  const _PricingCard({required this.package});

  final TourPackage package;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Sample price per traveller',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xSmall),
          Text(
            formatUsdCents(package.pricing!.samplePricePerTravellerCents),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.xSmall),
          Text(
            'This is an estimate for guidance. Final pricing and availability require company review.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          if (package.pricing!.note.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xSmall),
            Text(package.pricing!.note),
          ],
        ],
      ),
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) =>
      Text(title, style: Theme.of(context).textTheme.headlineSmall);
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) =>
      Chip(avatar: Icon(icon, size: 18), label: Text(label));
}

class _CoordinatesText extends StatelessWidget {
  const _CoordinatesText({required this.coordinates});

  final GeoCoordinates coordinates;

  @override
  Widget build(BuildContext context) => Text(
    'Coordinates · ${coordinates.latitude}, ${coordinates.longitude}',
    style: Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
  );
}
