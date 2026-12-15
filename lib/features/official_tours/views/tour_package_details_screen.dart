import '../../official_tours/widgets/catalogue_notice.dart';
import '../../../core/holiday.dart';

import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../models/tour_estimator.dart';
import '../../destinations/data/destination_repository.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../../../core/models/geo_coordinates.dart';
import '../models/tour_accommodation.dart';
import '../models/tour_day.dart';
import '../models/tour_package.dart';
import '../models/tour_pricing.dart';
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
      bottomNavigationBar: const CatalogueNotice(),
      appBar: AppBar(
        actions: [SaveTour(packageId), const CurrencyMenu()],
        title: const Text('Tour details'),
      ),
      body: package.when(
        loading: () =>
            const AppLoadingState(message: 'Loading tour details...'),
        error: (error, stackTrace) => AppErrorState(
          title: 'Tour details could not be loaded',
          message: 'Please try again.',
          onRetry: () => ref.invalidate(catalogueProvider),
        ),
        data: (item) {
          if (item == null ||
              item.status != TourPackageStatus.published ||
              item.archiveStatus == TourArchiveStatus.archived) {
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
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadii.large),
                          child: TourPackageArtwork(
                            package: item,
                            destinations: destinations,
                            height: constraints.maxWidth < 520 ? 210 : 320,
                          ),
                        ),
                        if (item.contentLabel case final label?)
                          Positioned(
                            left: AppSpacing.medium,
                            top: AppSpacing.medium,
                            child: TourContentLabel(label: label),
                          ),
                      ],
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
                    if (item.pricing != null) ...[
                      const SizedBox(height: AppSpacing.large),
                      _PricingCard(package: item),
                    ],
                    if (item.overview.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.large),
                      _SectionHeading(title: 'About this tour'),
                      const SizedBox(height: AppSpacing.small),
                      Text(
                        item.overview,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.large),
                    _TourPlanningCard(package: item),
                    const SizedBox(height: AppSpacing.xLarge),
                    _SectionHeading(title: 'Day-by-day itinerary'),
                    const SizedBox(height: AppSpacing.medium),
                    for (final day in item.days) ...[
                      _TourDayCard(
                        day: day,
                        destinations: destinations,
                        illustrative:
                            item.contentProvenance ==
                            TourContentProvenance.illustrativeDemo,
                      ),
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

class _TourPlanningCard extends ConsumerStatefulWidget {
  const _TourPlanningCard({required this.package});

  final TourPackage package;

  @override
  ConsumerState<_TourPlanningCard> createState() => _TourPlanningCardState();
}

class _TourPlanningCardState extends ConsumerState<_TourPlanningCard> {
  int _travellerCount = 1;
  DateTime? _preferredStartDate;

  Future<void> _selectPreferredDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      initialDate: isValidPreferredStartDate(_preferredStartDate)
          ? _preferredStartDate
          : today,
      firstDate: today,
      lastDate: planningLimit,
      helpText: 'Choose a preferred start date',
    );
    if (picked == null || !mounted) return;
    if (!isValidPreferredStartDate(picked)) return;
    setState(() => _preferredStartDate = DateUtils.dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final pricing = widget.package.pricing;
    final totalCents = pricing == null
        ? null
        : estimateTourTotalCents(
            pricePerTravellerCents: pricing.samplePricePerTravellerCents,
            travellerCount: _travellerCount,
          );
    final endDate = _preferredStartDate == null
        ? null
        : expectedTourEndDate(
            _preferredStartDate!,
            widget.package.durationDays,
          );
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Plan your trip',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.medium),
            Text('Travellers', style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(height: AppSpacing.xSmall),
            DropdownButton<int>(
              key: const Key('tour-traveller-count'),
              value: _travellerCount,
              isExpanded: true,
              items: [
                for (var count = 1; count <= 20; count++)
                  DropdownMenuItem(
                    value: count,
                    child: Text(
                      '$count ${count == 1 ? 'traveller' : 'travellers'}',
                    ),
                  ),
              ],
              onChanged: (value) {
                if (value == null || value < 1) return;
                setState(() => _travellerCount = value);
              },
            ),
            const SizedBox(height: AppSpacing.small),
            if (totalCents == null) ...[
              Text(
                'Price on request',
                key: const Key('tour-price-on-request'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                'The company can provide a price for your selected group size.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ] else ...[
              Text(
                'Estimated total for $_travellerCount ${_travellerCount == 1 ? 'traveller' : 'travellers'}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                money(totalCents, currency(ref)),
                key: const Key('tour-estimated-total'),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.xSmall),
              Text(
                'Demo exchange rates. This is not a confirmed quotation or booking price.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.large),
            OutlinedButton.icon(
              key: const Key('tour-preferred-date'),
              onPressed: _selectPreferredDate,
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(
                _preferredStartDate == null
                    ? 'Choose arrival date'
                    : 'Start ${MaterialLocalizations.of(context).formatFullDate(_preferredStartDate!)}',
              ),
            ),
            if (_preferredStartDate != null) ...[
              const SizedBox(height: AppSpacing.small),
              Text(
                'Departure · ${MaterialLocalizations.of(context).formatFullDate(endDate!)}',
                key: const Key('tour-expected-end-date'),
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ],
            const SizedBox(height: AppSpacing.xSmall),
            Text(
              'Dates and availability are not confirmed.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.edit_note),
              label: const Text('Apply for tour · Draft'),
              onPressed: () {
                if (!isValidPreferredStartDate(_preferredStartDate)) {
                  _selectPreferredDate();
                  return;
                }
                final code = ref.read(currencyProvider).value ?? 'USD';
                showDialog<void>(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('Local application draft'),
                    content: SelectableText(
                      '${widget.package.title}\n${MaterialLocalizations.of(context).formatFullDate(_preferredStartDate!)} – ${MaterialLocalizations.of(context).formatFullDate(endDate!)}\n$_travellerCount travellers · ${totalCents == null ? "Price on request" : money(totalCents, code)}\n\nEstimate only. Copy this draft before closing. Nothing has been submitted.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Close'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _TourDayCard extends StatelessWidget {
  const _TourDayCard({
    required this.day,
    required this.destinations,
    required this.illustrative,
  });

  final TourDay day;
  final DestinationRepository destinations;
  final bool illustrative;

  @override
  Widget build(BuildContext context) => Card(
    child: ExpansionTile(
      initiallyExpanded: day.dayNumber == 1,
      childrenPadding: const EdgeInsets.all(12),
      expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
      title: Text(
        day.title.isEmpty
            ? 'Day ${day.dayNumber}'
            : 'Day ${day.dayNumber} · ${day.title}',
        style: Theme.of(context).textTheme.titleLarge,
      ),
      children: [
        if (day.stops.isNotEmpty)
          if (destinations.findById(day.stops.first.destinationId ?? '')
              case final d?) ...[
            Image.asset(d.imageAsset, height: 138, fit: BoxFit.cover),
            Text('Around ${d.name}'),
          ],
        if (day.description.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xSmall),
          Text(day.description, style: Theme.of(context).textTheme.bodyMedium),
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
          _AccommodationCard(
            accommodation: day.overnightAccommodation!,
            illustrative: illustrative,
          ),
        ],
      ],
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
    final coordinates = stop.coordinates;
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
                  stop.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (stop.description.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(stop.description),
                ],
                if (stop.externalMapUrl case final url?)
                  TextButton.icon(
                    icon: const Icon(Icons.map_outlined, size: 16),
                    label: const Text('Open map'),
                    onPressed: () async {
                      try {
                        final uri = Uri.tryParse(url);
                        if (uri != null &&
                            uri.scheme == 'https' &&
                            await launchUrl(uri)) {
                          return;
                        }
                      } catch (_) {}
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Could not open map.')),
                        );
                      }
                    },
                  )
                else if (destination != null)
                  Text(destination.name),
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
  const _AccommodationCard({
    required this.accommodation,
    required this.illustrative,
  });

  final TourAccommodation accommodation;
  final bool illustrative;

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
            illustrative
                ? 'Illustrative accommodation · Not a confirmed reservation'
                : 'Accommodation information only · Not a confirmed reservation',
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

class _PricingCard extends ConsumerWidget {
  const _PricingCard({required this.package});

  final TourPackage package;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    color: Theme.of(context).colorScheme.primaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            package.pricing!.provenance ==
                    TourPriceProvenance.illustrativeSample
                ? 'Illustrative price per traveller'
                : 'Company USD base · display estimate',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.xSmall),
          Text(
            money(package.pricing!.samplePricePerTravellerCents, currency(ref)),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (package.pricing!.lkrPricing case final lkr?) ...[
            const SizedBox(height: AppSpacing.xSmall),
            Text(
              'LKR ${formatLkrMinorUnits(lkr.amountMinorUnits)} per traveller',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(switch (lkr.basis) {
              TourLkrPriceBasis.illustrativeSample =>
                'Illustrative LKR sample only.',
              TourLkrPriceBasis.companyApproved =>
                'Company-approved basis: ${lkr.approvalSource}',
              TourLkrPriceBasis.convertedFromUsd =>
                'Converted using the recorded rate dated ${MaterialLocalizations.of(context).formatFullDate(lkr.rateDate!)}.',
            }, style: Theme.of(context).textTheme.bodySmall),
          ],
          const SizedBox(height: AppSpacing.xSmall),
          Text(
            'Per person · Demo rates. Final quote subject to review.',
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
