import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../authentication/viewmodels/auth_providers.dart';
import '../models/enquiry.dart';
import '../viewmodels/enquiry_providers.dart';

class MyEnquiriesScreen extends ConsumerWidget {
  const MyEnquiriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final account = session.asData?.value;
    if (session.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (session.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('My enquiries')),
        body: const Center(
          child: Text('Your account could not be checked. Please retry.'),
        ),
      );
    }
    if (account == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('My enquiries')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Sign in to view your private enquiries.'),
                const SizedBox(height: AppSpacing.medium),
                FilledButton(
                  onPressed: () => context.push(
                    '/login',
                    extra: Uri.parse('/profile/applications'),
                  ),
                  child: const Text('Sign in'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return const _EnquiryHistory();
  }
}

class _EnquiryHistory extends ConsumerWidget {
  const _EnquiryHistory();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final applications = ref.watch(myApplicationsProvider);
    final customRequests = ref.watch(myCustomRequestsProvider);
    final hasError = applications.hasError || customRequests.hasError;
    final entries = <_EnquiryEntry>[
      for (final record
          in applications.asData?.value ?? <Submission<TourApplication>>[])
        _EnquiryEntry(
          request: record.request,
          status: record.status,
          createdAt: record.createdAt,
          title: record.request.packageTitle,
          isCustom: false,
        ),
      for (final record
          in customRequests.asData?.value ?? <Submission<CustomTourRequest>>[])
        _EnquiryEntry(
          request: record.request,
          status: record.status,
          createdAt: record.createdAt,
          title: record.request.destinations.isEmpty
              ? 'Tailor-made holiday'
              : record.request.destinations,
          isCustom: true,
        ),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return Scaffold(
      appBar: AppBar(
        title: const Text('My enquiries'),
        actions: [
          IconButton(
            tooltip: 'Refresh enquiry statuses',
            onPressed: () {
              ref.invalidate(myApplicationsProvider);
              ref.invalidate(myCustomRequestsProvider);
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: hasError
              ? _HistoryError(
                  onRetry: () {
                    ref.invalidate(myApplicationsProvider);
                    ref.invalidate(myCustomRequestsProvider);
                  },
                )
              : applications.isLoading || customRequests.isLoading
              ? const Center(child: CircularProgressIndicator())
              : entries.isEmpty
              ? const _HistoryEmpty()
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  itemCount: entries.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: AppSpacing.small),
                  itemBuilder: (context, index) => _EnquiryCard(
                    entry: entries[index],
                    onOpen: () => _openDetails(context, ref, entries[index]),
                  ),
                ),
        ),
      ),
    );
  }

  Future<void> _openDetails(
    BuildContext context,
    WidgetRef ref,
    _EnquiryEntry entry,
  ) async {
    final withdrawn = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => _EnquiryDetails(entry: entry),
    );
    if (withdrawn == true && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enquiry withdrawn.')));
    }
  }
}

class _EnquiryEntry {
  const _EnquiryEntry({
    required this.request,
    required this.status,
    required this.createdAt,
    required this.title,
    required this.isCustom,
  });

  final EnquiryDraft request;
  final EnquiryStatus status;
  final DateTime createdAt;
  final String title;
  final bool isCustom;
}

class _EnquiryCard extends StatelessWidget {
  const _EnquiryCard({required this.entry, required this.onOpen});

  final _EnquiryEntry entry;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final details = entry.request.details;
    final date = MaterialLocalizations.of(context).formatMediumDate;
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        title: Text(entry.title),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            '${entry.isCustom ? 'Tailor-made request' : 'Tour application'} · ${entry.status.label}\n'
            'Reference ${details.id} · ${date(entry.createdAt)}\n'
            '${details.arrivalDate == null ? 'Flexible' : date(details.arrivalDate!)} – '
            '${details.departureDate == null ? 'Flexible' : date(details.departureDate!)} · ${details.travellers} travellers',
          ),
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right),
        onTap: onOpen,
      ),
    );
  }
}

class _EnquiryDetails extends ConsumerWidget {
  const _EnquiryDetails({required this.entry});

  final _EnquiryEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final request = entry.request;
    final details = request.details;
    final dates = MaterialLocalizations.of(context).formatMediumDate;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(entry.title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.small),
            Text('Reference · ${details.id}'),
            Text('Status · ${entry.status.label}'),
            Text('Submitted · ${dates(entry.createdAt)}'),
            const Divider(height: 28),
            Text(
              'Travel details',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text('Duration · ${details.durationDays} days'),
            Text('Arrival · ${_formatDate(dates, details.arrivalDate)}'),
            Text('Departure · ${_formatDate(dates, details.departureDate)}'),
            Text(
              'Travellers · ${details.adults} adults · ${details.children} children',
            ),
            if (request is TourApplication) ...[
              const SizedBox(height: 12),
              Text('Display currency · ${request.displayCurrency}'),
              Text('Estimate · ${_estimate(request)}'),
              const Text(
                'Illustrative estimates are not a final quotation or availability confirmation.',
              ),
            ],
            if (request is CustomTourRequest) ...[
              const SizedBox(height: 12),
              Text('Destinations · ${request.destinations}'),
              Text('Interests · ${request.interests}'),
              Text('Activities · ${request.activities}'),
              Text('Accommodation · ${request.accommodationPreference}'),
              Text('Transportation · ${request.transportationPreference}'),
            ],
            if (details.specialRequirements.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Special requirements · ${details.specialRequirements}'),
            ],
            const Divider(height: 28),
            Text(
              'Contact details',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(details.contact.fullName),
            Text(details.contact.email),
            Text(details.contact.phone),
            Text(details.contact.countryOfResidence),
            if (entry.status.canWithdraw) ...[
              const SizedBox(height: AppSpacing.medium),
              OutlinedButton.icon(
                onPressed: () => _confirmWithdraw(context, ref),
                icon: const Icon(Icons.cancel_outlined),
                label: const Text('Withdraw enquiry'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatDate(String Function(DateTime) format, DateTime? value) =>
      value == null ? 'Flexible' : format(value);

  String _estimate(TourApplication request) {
    final snapshot = request.pricingSnapshot;
    if (snapshot == null) return 'Price on request';
    final minor = snapshot.totalMinor;
    return '${snapshot.currency} ${(minor ~/ 100).toString()}.${(minor % 100).toString().padLeft(2, '0')} total';
  }

  Future<void> _confirmWithdraw(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Withdraw this enquiry?'),
        content: const Text(
          'The company will no longer review this request. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep enquiry'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      if (entry.isCustom) {
        await ref
            .read(customRequestActionsProvider)
            .withdraw(entry.request.details.id);
      } else {
        await ref
            .read(applicationActionsProvider)
            .withdraw(entry.request.details.id);
      }
      if (context.mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!context.mounted) return;
      final message = error is StateError
          ? error.message.toString()
          : 'The enquiry could not be withdrawn. Check your connection and try again.';
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }
}

class _HistoryEmpty extends StatelessWidget {
  const _HistoryEmpty();

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined, size: 44),
          const SizedBox(height: AppSpacing.medium),
          Text(
            'No enquiries yet',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const Text(
            'Your submitted tour applications and tailor-made requests will appear here.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class _HistoryError extends StatelessWidget {
  const _HistoryError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Enquiries could not be refreshed.'),
        TextButton.icon(
          onPressed: onRetry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ],
    ),
  );
}

extension on EnquiryStatus {
  String get label => switch (this) {
    EnquiryStatus.submitted => 'Submitted',
    EnquiryStatus.underReview => 'Under Review',
    EnquiryStatus.approved => 'Approved',
    EnquiryStatus.rejected => 'Rejected',
    EnquiryStatus.withdrawn => 'Withdrawn',
  };
}
