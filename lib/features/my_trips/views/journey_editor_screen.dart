import '../../../core/holiday.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../destinations/models/destination.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../../destinations/widgets/destination_image.dart';
import '../models/personal_journey.dart';
import '../viewmodels/my_trips_view_model.dart';

class JourneyEditorScreen extends ConsumerStatefulWidget {
  const JourneyEditorScreen({
    this.journeyId,
    this.preselectedDestinationId,
    super.key,
  });

  final String? journeyId;
  final String? preselectedDestinationId;

  @override
  ConsumerState<JourneyEditorScreen> createState() =>
      _JourneyEditorScreenState();
}

class _JourneyEditorScreenState extends ConsumerState<JourneyEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  DateTime? _startDate;
  DateTime? _endDate;
  int _destinationDay = 1;
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final journeys = ref.watch(myTripsViewModelProvider);
    final destination = widget.preselectedDestinationId == null
        ? null
        : ref
              .watch(destinationRepositoryProvider)
              .findById(widget.preselectedDestinationId!);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.journeyId == null ? 'Plan a journey' : 'Edit journey',
        ),
      ),
      body: journeys.when(
        loading: () =>
            const AppLoadingState(message: 'Loading journey data...'),
        error: (error, stackTrace) => AppErrorState(
          title: 'Journey data could not be loaded',
          message: error.toString(),
          onRetry: () => ref.invalidate(myTripsViewModelProvider),
        ),
        data: (savedJourneys) {
          final existing = widget.journeyId == null
              ? null
              : savedJourneys
                    .where((item) => item.id == widget.journeyId)
                    .firstOrNull;
          if (widget.journeyId != null && existing == null) {
            return const AppErrorState(
              title: 'Journey not found',
              message: 'This personal journey is no longer available.',
            );
          }
          if (!_initialized) _initialize(existing);
          if (widget.preselectedDestinationId != null && destination == null) {
            return const AppErrorState(
              title: 'Destination unavailable',
              message:
                  'The selected place is not in the local destination catalog.',
            );
          }
          return _buildForm(existing, destination);
        },
      ),
    );
  }

  void _initialize(PersonalJourney? existing) {
    _initialized = true;
    _titleController.text = existing?.title ?? '';
    _startDate = existing?.startDate ?? JourneyDates.dateOnly(DateTime.now());
    _endDate = existing?.endDate ?? _startDate;
    _destinationDay = 1;
  }

  Widget _buildForm(PersonalJourney? existing, Destination? destination) {
    final start = _startDate!;
    final end = _endDate!;
    final duration = JourneyDates.inclusiveDays(start, end);
    final maxEnd = JourneyDates.addDays(
      start,
      PersonalJourney.maxDurationDays - 1,
    );

    return SafeArea(
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.medium,
            AppSpacing.screenPadding,
            AppSpacing.xLarge,
          ),
          children: [
            Text(
              existing == null
                  ? 'Your journey, your way'
                  : 'Update your journey',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(
              'This is a personal itinerary saved on this device. It is separate from sample routes and company tour packages.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.large),
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 100,
              decoration: const InputDecoration(
                labelText: 'Journey name',
                hintText: 'For example, Island discovery',
                prefixIcon: Icon(Icons.route_outlined),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter a name for this journey.'
                  : null,
            ),
            const SizedBox(height: AppSpacing.small),
            _DatePickerRow(
              label: 'Start date',
              date: start,
              onTap: () => _chooseStartDate(start, end),
            ),
            const SizedBox(height: AppSpacing.small),
            _DatePickerRow(
              label: 'End date',
              date: end,
              onTap: () => _chooseEndDate(start, end, maxEnd),
            ),
            const SizedBox(height: AppSpacing.small),
            Text(
              '$duration ${duration == 1 ? 'calendar day' : 'calendar days'} (inclusive; maximum ${PersonalJourney.maxDurationDays})',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            if (destination != null) ...[
              const SizedBox(height: AppSpacing.large),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.medium),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: 56,
                          height: 56,
                          child: DestinationImage(
                            assetPath: destination.imageAsset,
                            label: destination.name,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Add ${destination.name} to this journey',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'It will be added to the selected day when you save.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.small),
              DropdownButtonFormField<int>(
                initialValue: _destinationDay.clamp(1, duration),
                decoration: const InputDecoration(
                  labelText: 'Add destination to day',
                ),
                items: [
                  for (var day = 1; day <= duration; day++)
                    DropdownMenuItem(
                      value: day,
                      child: Text(
                        'Day $day · ${JourneyDates.format(JourneyDates.addDays(start, day - 1))}',
                      ),
                    ),
                ],
                onChanged: (value) =>
                    setState(() => _destinationDay = value ?? 1),
              ),
            ],
            const SizedBox(height: AppSpacing.large),
            FilledButton.icon(
              onPressed: _saving
                  ? null
                  : () => _save(existing, destination, duration),
              icon: _saving
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(_saving ? 'Saving...' : 'Save journey'),
            ),
            const SizedBox(height: AppSpacing.small),
            OutlinedButton(
              onPressed: _saving ? null : context.pop,
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _chooseStartDate(DateTime start, DateTime end) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _asLocalDate(start).isBefore(todayLocal)
          ? todayLocal
          : _asLocalDate(start),
      firstDate: todayLocal,
      lastDate: planningLimit,
    );
    if (selected == null || !mounted) return;
    setState(() {
      _startDate = JourneyDates.dateOnly(selected);
      _endDate = JourneyDates.addDays(
        _startDate!,
        JourneyDates.inclusiveDays(start, end) - 1,
      );
      _destinationDay = _destinationDay.clamp(
        1,
        JourneyDates.inclusiveDays(_startDate!, _endDate!),
      );
    });
  }

  Future<void> _chooseEndDate(
    DateTime start,
    DateTime end,
    DateTime maxEnd,
  ) async {
    if (_asLocalDate(start).isBefore(todayLocal)) {
      await _chooseStartDate(start, end);
      return;
    }
    final selected = await showDatePicker(
      context: context,
      initialDate: _asLocalDate(end),
      firstDate: _asLocalDate(start),
      lastDate: _asLocalDate(maxEnd),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _endDate = JourneyDates.dateOnly(selected);
      _destinationDay = _destinationDay.clamp(
        1,
        JourneyDates.inclusiveDays(_startDate!, _endDate!),
      );
    });
  }

  Future<void> _save(
    PersonalJourney? existing,
    Destination? destination,
    int duration,
  ) async {
    if (!_formKey.currentState!.validate()) return;
    if (duration < 1 || duration > PersonalJourney.maxDurationDays) {
      _showMessage(
        'Choose a date range of 1 to ${PersonalJourney.maxDurationDays} days.',
      );
      return;
    }
    final previousDays = existing?.days ?? const <JourneyDay>[];
    final removedDays = journeyDaysRemovedByRangeChange(previousDays, duration);
    final daysWithPlans = removedDays
        .where((day) => day.entries.isNotEmpty || day.accommodation != null)
        .length;
    if (daysWithPlans > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Icons.warning_amber_outlined),
          title: const Text('Remove itinerary days?'),
          content: Text(
            'Shortening these dates removes $daysWithPlans trailing day${daysWithPlans == 1 ? '' : 's'} with planned entries or accommodation. Continue?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Keep editing'),
            ),
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Remove those days'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    final now = DateTime.now().toUtc();
    final preservedDays = reconcileJourneyDays(previousDays, duration);
    final journey = existing == null
        ? PersonalJourney.create(
            title: _titleController.text,
            startDate: _startDate!,
            endDate: _endDate!,
            days: _addPreselectedDestination(preservedDays, destination),
            now: now,
          )
        : existing.copyWith(
            title: _titleController.text.trim(),
            startDate: _startDate,
            endDate: _endDate,
            days: preservedDays,
            updatedAt: now,
          );

    setState(() => _saving = true);
    try {
      await ref.read(myTripsViewModelProvider.notifier).saveJourney(journey);
      if (!mounted) return;
      if (existing == null) {
        context.go('/trips/${journey.id}');
      } else {
        context.pop();
      }
    } catch (error) {
      if (mounted) _showMessage('Journey could not be saved: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  List<JourneyDay> _addPreselectedDestination(
    List<JourneyDay> days,
    dynamic destination,
  ) {
    if (destination == null || widget.preselectedDestinationId == null) {
      return days;
    }
    final index = _destinationDay.clamp(1, days.length) - 1;
    final day = days[index];
    final visit = JourneyEntry(
      id: createJourneyId(),
      type: JourneyEntryType.destinationVisit,
      destinationId: widget.preselectedDestinationId,
    );
    return [
      for (final current in days)
        if (current.dayNumber == day.dayNumber)
          current.copyWith(entries: [...current.entries, visit])
        else
          current,
    ];
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _DatePickerRow extends StatelessWidget {
  const _DatePickerRow({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: onTap,
    icon: const Icon(Icons.calendar_month_outlined),
    label: Row(
      children: [
        Expanded(child: Text(label, textAlign: TextAlign.left)),
        Text(JourneyDates.format(date)),
      ],
    ),
  );
}

DateTime _asLocalDate(DateTime date) =>
    DateTime(date.year, date.month, date.day);
