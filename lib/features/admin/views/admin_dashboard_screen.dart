import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../enquiries/data/enquiry_repository.dart' as enquiry_data;
import '../../enquiries/models/enquiry.dart';
import '../../official_tours/models/tour_package.dart';
import '../viewmodels/admin_providers.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        bottom: TabBar(
          isScrollable: true,
          onTap: (index) => setState(() => _tab = index),
          tabs: const [
            Tab(text: 'Packages'),
            Tab(text: 'Tour applications'),
            Tab(text: 'Tailor-made'),
          ],
        ),
      ),
      body: Column(
        children: [
          const _Summary(),
          Expanded(
            child: switch (_tab) {
              0 => const _PackagesTab(),
              1 => const _ApplicationsTab(),
              _ => const _CustomRequestsTab(),
            },
          ),
        ],
      ),
    ),
  );
}

class _Summary extends ConsumerWidget {
  const _Summary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summary = ref.watch(adminDashboardSummaryProvider);
    return summary.when(
      loading: () => const LinearProgressIndicator(),
      error: (_, _) => const Padding(
        padding: EdgeInsets.all(12),
        child: Text('Dashboard counts are unavailable.'),
      ),
      data: (value) => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenPadding,
          vertical: AppSpacing.small,
        ),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _CountChip(label: 'Packages', value: value.packages),
            _CountChip(label: 'Applications', value: value.applications),
            _CountChip(
              label: 'Tailor-made requests',
              value: value.customRequests,
            ),
          ],
        ),
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: CircleAvatar(child: Text('$value')),
    label: Text(label),
  );
}

class _PackagesTab extends ConsumerWidget {
  const _PackagesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final packages = ref.watch(adminPackagesProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              onPressed: () async {
                final saved = await context.push<bool>('/admin/packages/new');
                if (saved == true) {
                  ref.invalidate(adminPackagesProvider);
                  ref.invalidate(adminDashboardSummaryProvider);
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('Create package'),
            ),
          ),
        ),
        Expanded(
          child: packages.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => _RetryPanel(
              message: 'Packages could not be loaded.',
              onRetry: () => ref.invalidate(adminPackagesProvider),
            ),
            data: (items) => items.isEmpty
                ? const Center(child: Text('No tour packages are configured.'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 8),
                    itemBuilder: (context, index) => _PackageCard(
                      package: items[index],
                      onChanged: () {
                        ref.invalidate(adminPackagesProvider);
                        ref.invalidate(adminDashboardSummaryProvider);
                      },
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _PackageCard extends ConsumerWidget {
  const _PackageCard({required this.package, required this.onChanged});

  final TourPackage package;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: ListTile(
      title: Text(package.title),
      subtitle: Text(
        '${package.status.name} · ${package.archiveStatus.name} · '
        '${package.durationDays} days · ${package.days.fold<int>(0, (count, day) => count + day.stops.length)} itinerary stops',
      ),
      isThreeLine: true,
      trailing: PopupMenuButton<String>(
        tooltip: 'Package actions',
        onSelected: (action) async {
          if (action == 'edit') {
            final changed = await context.push<bool>(
              '/admin/packages/${package.id}/edit',
            );
            if (changed == true) onChanged();
          } else if (action == 'archive') {
            await _archive(context, ref);
          }
        },
        itemBuilder: (context) => [
          const PopupMenuItem(value: 'edit', child: Text('Edit package')),
          if (package.archiveStatus != TourArchiveStatus.archived)
            const PopupMenuItem(
              value: 'archive',
              child: Text('Archive package'),
            ),
        ],
      ),
      onTap: package.archiveStatus == TourArchiveStatus.archived
          ? null
          : () async {
              final changed = await context.push<bool>(
                '/admin/packages/${package.id}/edit',
              );
              if (changed == true) onChanged();
            },
    ),
  );

  Future<void> _archive(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.archive_outlined),
        title: const Text('Archive this package?'),
        content: Text(
          '"${package.title}" will be unpublished and hidden from customers. Existing enquiry records will be preserved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(adminRepositoryProvider).archivePackage(package.id);
      onChanged();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Package archived.')));
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is StateError
                ? error.message.toString()
                : 'Package could not be archived.',
          ),
        ),
      );
    }
  }
}

class _ApplicationsTab extends ConsumerWidget {
  const _ApplicationsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(adminApplicationsProvider);
    return records.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => _RetryPanel(
        message: 'Applications could not be loaded.',
        onRetry: () => ref.invalidate(adminApplicationsProvider),
      ),
      data: (items) => items.isEmpty
          ? const Center(
              child: Text('No tour applications have been submitted.'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              itemCount: items.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacing.small),
              itemBuilder: (context, index) =>
                  _AdminEnquiryCard<TourApplication>(
                    record: items[index],
                    type: enquiry_data.applications,
                    title: items[index].request.packageTitle,
                    onChanged: () {
                      ref.invalidate(adminApplicationsProvider);
                      ref.invalidate(adminDashboardSummaryProvider);
                    },
                  ),
            ),
    );
  }
}

class _CustomRequestsTab extends ConsumerWidget {
  const _CustomRequestsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final records = ref.watch(adminCustomRequestsProvider);
    return records.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, _) => _RetryPanel(
        message: 'Tailor-made requests could not be loaded.',
        onRetry: () => ref.invalidate(adminCustomRequestsProvider),
      ),
      data: (items) => items.isEmpty
          ? const Center(
              child: Text('No tailor-made requests have been submitted.'),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              itemCount: items.length,
              separatorBuilder: (context, index) =>
                  const SizedBox(height: AppSpacing.small),
              itemBuilder: (context, index) {
                final request = items[index].request;
                return _AdminEnquiryCard<CustomTourRequest>(
                  record: items[index],
                  type: enquiry_data.customRequests,
                  title: request.destinations.isEmpty
                      ? 'Tailor-made holiday'
                      : request.destinations,
                  onChanged: () {
                    ref.invalidate(adminCustomRequestsProvider);
                    ref.invalidate(adminDashboardSummaryProvider);
                  },
                );
              },
            ),
    );
  }
}

class _AdminEnquiryCard<T extends EnquiryDraft> extends ConsumerWidget {
  const _AdminEnquiryCard({
    required this.record,
    required this.type,
    required this.title,
    required this.onChanged,
  });

  final Submission<T> record;
  final enquiry_data.EnquiryType<T> type;
  final String title;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = record.request.details;
    return Card(
      child: ListTile(
        title: Text(title),
        subtitle: Text(
          '${record.status.name} · ${details.contact.fullName}\n'
          '${details.id} · ${details.travellers} travellers',
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: () => _details(context, ref),
      ),
    );
  }

  Future<void> _details(BuildContext context, WidgetRef ref) async {
    final request = record.request;
    final details = request.details;
    final nextStatuses = switch (record.status) {
      EnquiryStatus.submitted => const [EnquiryStatus.underReview],
      EnquiryStatus.underReview => const [
        EnquiryStatus.approved,
        EnquiryStatus.rejected,
      ],
      _ => const <EnquiryStatus>[],
    };
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: Theme.of(sheetContext).textTheme.headlineSmall,
              ),
              Text('Reference · ${details.id}'),
              Text('Status · ${record.status.name}'),
              Text('Duration · ${details.durationDays} days'),
              Text(
                'Travellers · ${details.adults} adults · ${details.children} children',
              ),
              Text(
                'Arrival · ${_formatDate(sheetContext, details.arrivalDate)}',
              ),
              Text(
                'Departure · ${_formatDate(sheetContext, details.departureDate)}',
              ),
              if (request is TourApplication) ...[
                const SizedBox(height: 12),
                Text('Currency · ${request.displayCurrency}'),
                Text('Itinerary package version · ${request.packageVersion}'),
                const Text(
                  'The estimate is not a confirmed quotation or availability.',
                ),
              ],
              if (request is CustomTourRequest) ...[
                const SizedBox(height: 12),
                Text('Destinations · ${request.destinations}'),
                Text('Interests · ${request.interests}'),
                Text('Activities · ${request.activities}'),
                Text('Accommodation · ${request.accommodationPreference}'),
                Text('Transportation · ${request.transportationPreference}'),
                if (request.budgetMinor != null)
                  Text(
                    'Budget preference · ${request.budgetCurrency} ${_money(request.budgetMinor!)}',
                  ),
              ],
              if (details.specialRequirements.isNotEmpty)
                Text('Special requirements · ${details.specialRequirements}'),
              const Divider(height: 28),
              Text(
                'Contact',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              Text(details.contact.fullName),
              Text(details.contact.email),
              Text(details.contact.phone),
              Text(details.contact.countryOfResidence),
              if (nextStatuses.isNotEmpty) ...[
                const SizedBox(height: 20),
                for (final next in nextStatuses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: FilledButton(
                      onPressed: () async {
                        try {
                          await ref
                              .read(adminRepositoryProvider)
                              .review(type, details.id, next);
                          onChanged();
                          if (sheetContext.mounted) {
                            Navigator.pop(sheetContext, true);
                          }
                        } catch (error) {
                          if (!sheetContext.mounted) return;
                          ScaffoldMessenger.of(sheetContext).showSnackBar(
                            SnackBar(
                              content: Text(
                                error is StateError
                                    ? error.message.toString()
                                    : 'Status could not be updated.',
                              ),
                            ),
                          );
                        }
                      },
                      child: Text(_actionLabel(next)),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
    if (result == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enquiry status updated.')));
    }
  }

  String _formatDate(BuildContext context, DateTime? value) => value == null
      ? 'Flexible'
      : MaterialLocalizations.of(context).formatMediumDate(value);

  String _money(int minor) =>
      '${minor ~/ 100}.${(minor % 100).toString().padLeft(2, '0')}';

  String _actionLabel(EnquiryStatus status) => switch (status) {
    EnquiryStatus.underReview => 'Mark under review',
    EnquiryStatus.approved => 'Approve enquiry',
    EnquiryStatus.rejected => 'Reject enquiry',
    _ => status.name,
  };
}

class _RetryPanel extends StatelessWidget {
  const _RetryPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(message),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ],
    ),
  );
}
