import '../../official_tours/widgets/catalogue_notice.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/holiday.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../../official_tours/viewmodels/tour_package_providers.dart';
import '../../official_tours/widgets/tour_package_card.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final destinations = ref.watch(destinationRepositoryProvider);
    final tours = ref.watch(publishedTourPackagesProvider);
    return Scaffold(
      bottomNavigationBar: const CatalogueNotice(),
      appBar: AppBar(
        leading: Icon(Icons.spa, color: theme.colorScheme.primary),
        titleSpacing: 0,
        title: const Text(
          'Ceylon Odyssey',
          style: TextStyle(
            fontFamily: 'serif',
            fontSize: 19,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: const [CurrencyMenu()],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  image: const DecorationImage(
                    colorFilter: ColorFilter.mode(
                      Color(0x22001319),
                      BlendMode.darken,
                    ),
                    image: AssetImage('assets/images/ella.jpg'),
                    fit: BoxFit.cover,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 42),
                    const Text(
                      'Sri Lanka,\nat your pace.',
                      style: TextStyle(
                        fontFamily: 'serif',
                        fontWeight: FontWeight.bold,
                        fontSize: 35,
                        height: 1.08,
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 15, color: Colors.black)],
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: const Color(0xff104a43),
                      ),
                      onPressed: () => context.go('/tours'),
                      label: const Text('Browse tours'),
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      iconAlignment: IconAlignment.end,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                tileColor: theme.colorScheme.secondaryContainer,
                leading: const Icon(Icons.auto_awesome),
                title: const Text('Tailor-made holidays'),
                subtitle: const Text('Design your own Sri Lanka tour'),
                trailing: const Icon(Icons.arrow_forward),
                onTap: () => context.push('/tailor-made-request'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Featured tours',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/tours'),
                    child: const Text('See all packages'),
                  ),
                ],
              ),
              tours.when(
                data: (items) => Column(
                  children: [
                    if (items.isEmpty) const Text('No tours to display.'),
                    for (final p in items.take(2))
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: TourPackageCard(
                          package: p,
                          destinations: destinations,
                        ),
                      ),
                  ],
                ),
                loading: () => const Text('Loading tours…'),
                error: (_, _) => TextButton(
                  onPressed: () => ref.invalidate(catalogueProvider),
                  child: const Text('Reload tours'),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.route),
                title: const Text('Plan a personal journey'),
                onTap: () => context.go('/trips'),
              ),
              ListTile(
                leading: const Icon(Icons.explore),
                title: const Text('Explore destinations'),
                trailing: const Icon(Icons.arrow_forward),
                onTap: () => context.push('/explore'),
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final d in destinations.destinations)
                    ActionChip(
                      label: Text(d.name),
                      onPressed: () =>
                          context.push('/explore/destinations/${d.id}'),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
