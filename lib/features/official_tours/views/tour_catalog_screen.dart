import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../models/tour_package.dart';
import '../viewmodels/tour_package_providers.dart';
import '../widgets/tour_package_card.dart';

class TourCatalogScreen extends ConsumerWidget {
  const TourCatalogScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packages = ref.watch(publishedTourPackagesProvider);
    final destinations = ref.watch(destinationRepositoryProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Official tour packages')),
      body: packages.when(
        loading: () => const AppLoadingState(
          message: 'Loading published tour packages...',
        ),
        error: (error, stackTrace) => AppErrorState(
          title: 'Tour packages could not be loaded',
          message: 'Please try again. Your saved journeys are unaffected.',
          onRetry: () => ref.invalidate(publishedTourPackagesProvider),
        ),
        data: (items) {
          final published = items
              .where((package) => package.status == TourPackageStatus.published)
              .toList(growable: false);
          if (published.isEmpty) {
            return AppEmptyState(
              title: 'Official tours are being prepared',
              message: 'Company-published itineraries will appear here when they are available.',
              icon: Icons.explore_outlined,
              actionLabel: 'Explore destinations',
              onAction: () => context.go('/explore'),
            );
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 980
                  ? 3
                  : constraints.maxWidth >= 620
                  ? 2
                  : 1;
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1100),
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenPadding,
                            AppSpacing.medium,
                            AppSpacing.screenPadding,
                            AppSpacing.small,
                          ),
                          child: Text(
                            'Browse company-published itineraries. Sample prices, when shown, are per traveller and subject to review.',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenPadding,
                          AppSpacing.small,
                          AppSpacing.screenPadding,
                          AppSpacing.xLarge,
                        ),
                        sliver: SliverGrid.builder(
                          itemCount: published.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: columns,
                                crossAxisSpacing: AppSpacing.medium,
                                mainAxisSpacing: AppSpacing.medium,
                                mainAxisExtent: 370,
                              ),
                          itemBuilder: (context, index) => TourPackageCard(
                            package: published[index],
                            destinations: destinations,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
