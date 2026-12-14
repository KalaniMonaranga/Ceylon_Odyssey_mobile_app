import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/models/geo_coordinates.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../../destinations/data/destination_repository.dart';
import '../../destinations/models/destination.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../models/personal_journey.dart';
import '../viewmodels/my_trips_view_model.dart';

class JourneyDetailsScreen extends ConsumerWidget {
  const JourneyDetailsScreen({required this.journeyId, super.key});

  final String journeyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final journeys = ref.watch(myTripsViewModelProvider);
    final catalog = ref.watch(destinationRepositoryProvider);
    return journeys.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Journey')),
        body: const AppLoadingState(message: 'Loading your itinerary...'),
      ),
      error: (error, stackTrace) => Scaffold(
        appBar: AppBar(title: const Text('Journey')),
        body: AppErrorState(
          title: 'Journey could not be loaded',
          message: error.toString(),
          onRetry: () => ref.invalidate(myTripsViewModelProvider),
        ),
      ),
      data: (items) {
        final journey = items.where((item) => item.id == journeyId).firstOrNull;
        if (journey == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Journey')),
            body: const AppErrorState(
              title: 'Journey not found',
              message: 'It may have been removed from this device.',
            ),
          );
        }
        return Scaffold(
          appBar: AppBar(
            title: const Text('Journey details'),
            actions: [
              IconButton(
                tooltip: 'Edit journey',
                onPressed: () => context.push('/trips/$journeyId/edit'),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Delete journey',
                onPressed: () => _confirmDelete(context, ref, journey),
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          body: LayoutBuilder(
            builder: (context, constraints) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 820),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPadding,
                    AppSpacing.small,
                    AppSpacing.screenPadding,
                    AppSpacing.xLarge,
                  ),
                  children: [
                    Text(
                      journey.title,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${JourneyDates.format(journey.startDate)}  –  ${JourneyDates.format(journey.endDate)}  ·  ${journey.durationDays} ${journey.durationDays == 1 ? 'day' : 'days'}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'PERSONAL ITINERARY · STORED OFFLINE ON THIS DEVICE',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        letterSpacing: 0.5,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.large),
                    for (final day in journey.days) ...[
                      _JourneyDayCard(
                        journey: journey,
                        day: day,
                        catalog: catalog,
                      ),
                      const SizedBox(height: AppSpacing.medium),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    PersonalJourney journey,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Delete this journey?'),
        content: Text(
          '“${journey.title}” and its itinerary will be removed from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete journey'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(myTripsViewModelProvider.notifier)
          .deleteJourney(journey.id);
      if (context.mounted) context.go('/trips');
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Journey could not be deleted: $error')),
      );
    }
  }
}

class _JourneyDayCard extends ConsumerWidget {
  const _JourneyDayCard({
    required this.journey,
    required this.day,
    required this.catalog,
  });

  final PersonalJourney journey;
  final JourneyDay day;
  final DestinationRepository catalog;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
                foregroundColor: Theme.of(context)
                    .colorScheme
                    .onSecondaryContainer,
                child: Text('${day.dayNumber}'),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Day ${day.dayNumber}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      JourneyDates.format(journey.dateForDay(day.dayNumber)),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: 'Add itinerary entry to day ${day.dayNumber}',
                onPressed: () => _editEntry(context, ref),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          if (day.accommodation != null) ...[
            const SizedBox(height: 12),
            _AccommodationSummary(
              accommodation: day.accommodation!,
              onEdit: () => _editAccommodation(context, ref),
              onDelete: () => _removeAccommodation(context, ref),
            ),
          ] else ...[
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => _editAccommodation(context, ref),
                icon: const Icon(Icons.hotel_outlined),
                label: const Text('Add overnight accommodation'),
              ),
            ),
          ],
          if (day.entries.isEmpty) ...[
            const SizedBox(height: 5),
            Text(
              'No visits or activities planned yet.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ] else ...[
            const SizedBox(height: 8),
            ReorderableListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              buildDefaultDragHandles: false,
              itemCount: day.entries.length,
              onReorderItem: (oldIndex, newIndex) async {
                try {
                  await ref
                      .read(myTripsViewModelProvider.notifier)
                      .reorderEntries(
                        journey.id,
                        day.dayNumber,
                        oldIndex,
                        newIndex,
                      );
                } catch (error) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Entry order could not be saved: $error'),
                    ),
                  );
                }
              },
              itemBuilder: (context, index) {
                final entry = day.entries[index];
                return _JourneyEntryTile(
                  key: ValueKey(entry.id),
                  entry: entry,
                  destination: entry.destinationId == null
                      ? null
                      : catalog.findById(entry.destinationId!),
                  index: index,
                  onEdit: () => _editEntry(context, ref, entry),
                  onDelete: () => _deleteEntry(context, ref, entry),
                );
              },
            ),
          ],
        ],
      ),
    ),
  );

  Future<void> _editEntry(
    BuildContext context,
    WidgetRef ref, [
    JourneyEntry? existing,
  ]) async {
    final entry = await showModalBottomSheet<JourneyEntry>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _JourneyEntryEditor(
        destinations: catalog.destinations,
        initial: existing,
      ),
    );
    if (entry == null || !context.mounted) return;
    try {
      final viewModel = ref.read(myTripsViewModelProvider.notifier);
      if (existing == null) {
        await viewModel.addEntry(journey.id, day.dayNumber, entry);
      } else {
        await viewModel.updateEntry(journey.id, day.dayNumber, entry);
      }
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Itinerary entry could not be saved: $error')),
      );
    }
  }

  Future<void> _deleteEntry(
    BuildContext context,
    WidgetRef ref,
    JourneyEntry entry,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove this itinerary entry?'),
        content: const Text('This item will be removed from this day.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(myTripsViewModelProvider.notifier)
          .deleteEntry(journey.id, day.dayNumber, entry.id);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Itinerary entry could not be removed: $error')),
      );
    }
  }

  Future<void> _editAccommodation(BuildContext context, WidgetRef ref) async {
    final accommodation = await showDialog<JourneyAccommodation>(
      context: context,
      builder: (context) => _AccommodationEditor(initial: day.accommodation),
    );
    if (accommodation == null || !context.mounted) return;
    try {
      await ref
          .read(myTripsViewModelProvider.notifier)
          .setAccommodation(journey.id, day.dayNumber, accommodation);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Accommodation note could not be saved: $error'),
        ),
      );
    }
  }

  Future<void> _removeAccommodation(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove accommodation note?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref
          .read(myTripsViewModelProvider.notifier)
          .setAccommodation(journey.id, day.dayNumber, null);
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Accommodation note could not be removed: $error'),
        ),
      );
    }
  }
}

class _JourneyEntryTile extends StatelessWidget {
  const _JourneyEntryTile({
    required this.entry,
    required this.destination,
    required this.index,
    required this.onEdit,
    required this.onDelete,
    super.key,
  });

  final JourneyEntry entry;
  final Destination? destination;
  final int index;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
    key: key,
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    child: Row(
      children: [
        ReorderableDelayedDragStartListener(
          index: index,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9),
            child: Icon(
              Icons.drag_indicator,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Icon(
          entry.type == JourneyEntryType.destinationVisit
              ? Icons.location_on_outlined
              : Icons.local_activity_outlined,
          color: Theme.of(context).colorScheme.secondary,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entry.time != null)
                  Text(
                    entry.time!,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                Text(
                  entry.type == JourneyEntryType.destinationVisit
                      ? destination?.name ?? 'Destination unavailable'
                      : entry.title,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                if (entry.notes.isNotEmpty)
                  Text(
                    entry.notes,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
        ),
        PopupMenuButton<String>(
          tooltip: 'Entry actions',
          onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
          itemBuilder: (context) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit')),
            PopupMenuItem(value: 'delete', child: Text('Remove')),
          ],
        ),
      ],
    ),
  );
}

class _AccommodationSummary extends StatelessWidget {
  const _AccommodationSummary({
    required this.accommodation,
    required this.onEdit,
    required this.onDelete,
  });

  final JourneyAccommodation accommodation;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Card(
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: ListTile(
      leading: Icon(
        Icons.hotel_outlined,
        color: Theme.of(context).colorScheme.secondary,
      ),
      title: Text(
        accommodation.name.isEmpty ? 'Accommodation note' : accommodation.name,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (accommodation.address.isNotEmpty) Text(accommodation.address),
          const SizedBox(height: 4),
          const Text('Planning note only · Not a confirmed booking'),
        ],
      ),
      isThreeLine: accommodation.address.isNotEmpty,
      trailing: PopupMenuButton<String>(
        tooltip: 'Accommodation actions',
        onSelected: (value) => value == 'edit' ? onEdit() : onDelete(),
        itemBuilder: (context) => const [
          PopupMenuItem(value: 'edit', child: Text('Edit')),
          PopupMenuItem(value: 'delete', child: Text('Remove')),
        ],
      ),
    ),
  );
}

class _JourneyEntryEditor extends StatefulWidget {
  const _JourneyEntryEditor({required this.destinations, this.initial});

  final List<Destination> destinations;
  final JourneyEntry? initial;

  @override
  State<_JourneyEntryEditor> createState() => _JourneyEntryEditorState();
}

class _JourneyEntryEditorState extends State<_JourneyEntryEditor> {
  final _formKey = GlobalKey<FormState>();
  late JourneyEntryType _type;
  String? _destinationId;
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  late final TextEditingController _timeController;

  @override
  void initState() {
    super.initState();
    _type = widget.initial?.type ?? JourneyEntryType.destinationVisit;
    _destinationId = widget.initial?.destinationId;
    _titleController = TextEditingController(text: widget.initial?.title ?? '');
    _notesController = TextEditingController(text: widget.initial?.notes ?? '');
    _timeController = TextEditingController(text: widget.initial?.time ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    _timeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      AppSpacing.screenPadding,
      AppSpacing.medium,
      AppSpacing.screenPadding,
      MediaQuery.viewInsetsOf(context).bottom + AppSpacing.large,
    ),
    child: Form(
      key: _formKey,
      child: ListView(
        shrinkWrap: true,
        children: [
          Text(
            widget.initial == null
                ? 'Add itinerary entry'
                : 'Edit itinerary entry',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.medium),
          SegmentedButton<JourneyEntryType>(
            segments: const [
              ButtonSegment(
                value: JourneyEntryType.destinationVisit,
                label: Text('Visit'),
                icon: Icon(Icons.place_outlined),
              ),
              ButtonSegment(
                value: JourneyEntryType.activity,
                label: Text('Activity'),
                icon: Icon(Icons.local_activity_outlined),
              ),
            ],
            selected: {_type},
            onSelectionChanged: (selection) => setState(() {
              _type = selection.single;
              if (_type == JourneyEntryType.destinationVisit) {
                _titleController.clear();
              }
              if (_type == JourneyEntryType.activity) {
                _destinationId = null;
              }
            }),
          ),
          const SizedBox(height: AppSpacing.medium),
          if (_type == JourneyEntryType.destinationVisit)
            DropdownButtonFormField<String>(
              initialValue:
                  widget.destinations.any((item) => item.id == _destinationId)
                  ? _destinationId
                  : null,
              decoration: const InputDecoration(labelText: 'Destination'),
              items: [
                for (final destination in widget.destinations)
                  DropdownMenuItem(
                    value: destination.id,
                    child: Text(destination.name),
                  ),
              ],
              onChanged: (value) => setState(() => _destinationId = value),
              validator: (value) =>
                  value == null ? 'Choose a destination.' : null,
            )
          else
            TextFormField(
              controller: _titleController,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 100,
              decoration: const InputDecoration(labelText: 'Activity title'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter an activity title.'
                  : null,
            ),
          const SizedBox(height: AppSpacing.small),
          TextFormField(
            controller: _timeController,
            keyboardType: TextInputType.datetime,
            decoration: const InputDecoration(
              labelText: 'Time (optional)',
              hintText: '09:30, 24-hour format',
              prefixIcon: Icon(Icons.schedule_outlined),
            ),
            validator: (value) {
              final time = value?.trim() ?? '';
              if (time.isEmpty || _validTime(time)) return null;
              return 'Enter a valid time such as 09:30.';
            },
          ),
          const SizedBox(height: AppSpacing.small),
          TextFormField(
            controller: _notesController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Notes (optional)',
              alignLabelWithHint: true,
            ),
            maxLines: 3,
            maxLength: 400,
          ),
          const SizedBox(height: AppSpacing.medium),
          FilledButton(
            onPressed: _save,
            child: const Text('Save itinerary entry'),
          ),
        ],
      ),
    ),
  );

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop(
      JourneyEntry(
        id: widget.initial?.id ?? createJourneyId(),
        type: _type,
        destinationId: _type == JourneyEntryType.destinationVisit
            ? _destinationId
            : null,
        title: _type == JourneyEntryType.activity
            ? _titleController.text.trim()
            : '',
        notes: _notesController.text.trim(),
        time: _timeController.text.trim().isEmpty
            ? null
            : _timeController.text.trim(),
      ),
    );
  }
}

class _AccommodationEditor extends StatefulWidget {
  const _AccommodationEditor({this.initial});

  final JourneyAccommodation? initial;

  @override
  State<_AccommodationEditor> createState() => _AccommodationEditorState();
}

class _AccommodationEditorState extends State<_AccommodationEditor> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _addressController;
  late final TextEditingController _latitudeController;
  late final TextEditingController _longitudeController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initial?.name ?? '');
    _addressController = TextEditingController(
      text: widget.initial?.address ?? '',
    );
    _latitudeController = TextEditingController(
      text: widget.initial?.coordinates?.latitude.toString() ?? '',
    );
    _longitudeController = TextEditingController(
      text: widget.initial?.coordinates?.longitude.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _latitudeController.dispose();
    _longitudeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Overnight accommodation'),
    content: Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Optional planning note only. This does not reserve or confirm a hotel.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Hotel or accommodation name',
              ),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _addressController,
              decoration: const InputDecoration(labelText: 'Address'),
              maxLines: 2,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _latitudeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Latitude (optional)',
                    ),
                    validator: _coordinateValidator,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _longitudeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Longitude (optional)',
                    ),
                    validator: _coordinateValidator,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _save, child: const Text('Save note')),
    ],
  );

  String? _coordinateValidator(String? value) {
    final lat = _latitudeController.text.trim();
    final lon = _longitudeController.text.trim();
    if (lat.isEmpty && lon.isEmpty) return null;
    if (lat.isEmpty || lon.isEmpty) return 'Enter both coordinates.';
    final latitude = double.tryParse(lat);
    final longitude = double.tryParse(lon);
    if (latitude == null || longitude == null) return 'Enter valid numbers.';
    if (latitude < -90 ||
        latitude > 90 ||
        longitude < -180 ||
        longitude > 180) {
      return 'Coordinates are outside valid bounds.';
    }
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    final address = _addressController.text.trim();
    if (name.isEmpty && address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter an accommodation name or address.'),
        ),
      );
      return;
    }
    final latitude = double.tryParse(_latitudeController.text.trim());
    final longitude = double.tryParse(_longitudeController.text.trim());
    Navigator.of(context).pop(
      JourneyAccommodation(
        name: name,
        address: address,
        coordinates: latitude == null || longitude == null
            ? null
            : GeoCoordinates(latitude: latitude, longitude: longitude),
      ),
    );
  }
}

bool _validTime(String value) {
  final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value);
  if (match == null) return false;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  return hour < 24 && minute < 60;
}
