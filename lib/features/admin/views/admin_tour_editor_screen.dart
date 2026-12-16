import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';
import '../../official_tours/models/tour_accommodation.dart';
import '../../official_tours/models/tour_day.dart';
import '../../official_tours/models/tour_departure.dart';
import '../../official_tours/models/tour_package.dart';
import '../../official_tours/models/tour_pricing.dart';
import '../../official_tours/models/tour_stop.dart';
import '../viewmodels/admin_providers.dart';

class AdminTourEditorScreen extends ConsumerStatefulWidget {
  const AdminTourEditorScreen({super.key, this.packageId});

  final String? packageId;

  @override
  ConsumerState<AdminTourEditorScreen> createState() =>
      _AdminTourEditorScreenState();
}

class _AdminTourEditorScreenState extends ConsumerState<AdminTourEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  _TourDraft? _draft;
  String? _loadError;
  String? _saveError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.packageId == null) {
      _draft = _TourDraft.create();
    } else {
      _loadPackage();
    }
  }

  Future<void> _loadPackage() async {
    try {
      final packages = await ref.read(adminRepositoryProvider).packages();
      final package = packages
          .where((item) => item.id == widget.packageId)
          .firstOrNull;
      if (package == null) throw StateError('Package could not be found.');
      if (!mounted) return;
      setState(() => _draft = _TourDraft.fromPackage(package));
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _loadError = error is StateError
            ? error.message.toString()
            : 'Package could not be loaded from the server.',
      );
    }
  }

  @override
  void dispose() {
    _draft?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.packageId == null
              ? 'Create tour package'
              : 'Edit tour package',
        ),
      ),
      body: _loadError != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.large),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_loadError!, textAlign: TextAlign.center),
                    TextButton.icon(
                      onPressed: _loadPackage,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          : draft == null
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.screenPadding),
                children: [
                  _sectionTitle(context, 'Package'),
                  _field(draft.title, 'Package title', required: true),
                  _field(draft.summary, 'Short summary', maxLines: 2),
                  _field(draft.description, 'Description', maxLines: 4),
                  _field(
                    draft.coverImageReference,
                    'Cover image reference',
                    hint: 'Optional asset path or storage reference',
                  ),
                  _field(draft.categories, 'Category IDs, comma-separated'),
                  _field(draft.transportation, 'Transportation'),
                  _field(draft.inclusions, 'Inclusions'),
                  _field(draft.exclusions, 'Exclusions'),
                  _field(
                    draft.nights,
                    'Overnight stays',
                    required: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  DropdownButtonFormField<TourPackageStatus>(
                    initialValue: draft.status,
                    decoration: const InputDecoration(
                      labelText: 'Publication status',
                    ),
                    items: TourPackageStatus.values
                        .map(
                          (status) => DropdownMenuItem(
                            value: status,
                            child: Text(status.name),
                          ),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() {
                            if (value != null) draft.status = value;
                          }),
                  ),
                  const SizedBox(height: AppSpacing.large),
                  _sectionTitle(context, 'Pricing'),
                  DropdownButtonFormField<TourContentProvenance>(
                    initialValue: draft.provenance,
                    decoration: const InputDecoration(
                      labelText: 'Package content provenance',
                    ),
                    items: TourContentProvenance.values
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Text(_provenanceLabel(item)),
                          ),
                        )
                        .toList(),
                    onChanged: _saving
                        ? null
                        : (value) => setState(() {
                            if (value != null) draft.provenance = value;
                          }),
                  ),
                  _field(
                    draft.priceDollars,
                    'Estimated USD per traveller',
                    hint: 'Optional; enter dollars and cents',
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      TextInputFormatter.withFunction((oldValue, newValue) {
                        return RegExp(r'^\d{0,7}(?:\.\d{0,2})?$')
                                .hasMatch(newValue.text)
                            ? newValue
                            : oldValue;
                      }),
                    ],
                  ),
                  _field(draft.priceNote, 'Pricing basis or note'),
                  if (draft.provenance == TourContentProvenance.companyApproved)
                    _field(
                      draft.approvalSource,
                      'Pricing approval source',
                      required: draft.priceDollars.text.trim().isNotEmpty,
                    ),
                  const SizedBox(height: AppSpacing.large),
                  _sectionTitle(context, 'Itinerary'),
                  Text(
                    'Package duration is calculated from the number of itinerary days.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  for (var index = 0; index < draft.days.length; index++)
                    _dayEditor(context, draft, index),
                  OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                            draft.days.add(
                              _DayDraft(dayNumber: draft.days.length + 1),
                            );
                          }),
                    icon: const Icon(Icons.add),
                    label: const Text('Add itinerary day'),
                  ),
                  const SizedBox(height: AppSpacing.large),
                  _sectionTitle(context, 'Scheduled departures'),
                  Text(
                    'These dates only indicate whether applications are accepted. They do not confirm seats, accommodation or availability.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  for (var index = 0; index < draft.departures.length; index++)
                    _departureEditor(context, draft, index),
                  OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                            draft.departures.add(_DepartureDraft());
                          }),
                    icon: const Icon(Icons.add),
                    label: const Text('Add departure dates'),
                  ),
                  if (_saveError != null) ...[
                    const SizedBox(height: AppSpacing.medium),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _saveError!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.large),
                  FilledButton.icon(
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.save_outlined),
                    label: Text(_saving ? 'Saving…' : 'Save package'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _dayEditor(BuildContext context, _TourDraft draft, int index) {
    final day = draft.days[index];
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.medium),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Day ${index + 1}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (draft.days.length > 1)
                  IconButton(
                    tooltip: 'Remove day',
                    onPressed: _saving
                        ? null
                        : () => setState(() {
                            draft.days.removeAt(index).dispose();
                          }),
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            _field(day.title, 'Day title'),
            _field(day.description, 'Day description', maxLines: 2),
            const SizedBox(height: AppSpacing.small),
            Text('Stops', style: Theme.of(context).textTheme.titleSmall),
            for (var stopIndex = 0; stopIndex < day.stops.length; stopIndex++)
              _stopEditor(context, day, stopIndex),
            OutlinedButton.icon(
              onPressed: _saving
                  ? null
                  : () => setState(() {
                      day.stops.add(_StopDraft());
                    }),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add stop'),
            ),
            const Divider(height: AppSpacing.large),
            Text(
              'Overnight accommodation (optional)',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            _field(day.accommodationName, 'Lodging name'),
            _field(day.accommodationAddress, 'Lodging address'),
            _field(day.accommodationImage, 'Lodging image reference'),
            _field(day.accommodationMap, 'Lodging map URL'),
            DropdownButtonFormField<TourAccommodationConfirmation>(
              initialValue: day.confirmation,
              decoration: const InputDecoration(
                labelText: 'Accommodation confirmation',
              ),
              items: TourAccommodationConfirmation.values
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value.name)),
                  )
                  .toList(),
              onChanged: _saving
                  ? null
                  : (value) => setState(() {
                      if (value != null) day.confirmation = value;
                    }),
            ),
            TextButton(
              onPressed: _saving
                  ? null
                  : () => setState(day.clearAccommodation),
              child: const Text('Remove accommodation details'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stopEditor(BuildContext context, _DayDraft day, int index) {
    final stop = day.stops[index];
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.only(top: AppSpacing.small),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.small),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text('Stop ${index + 1}')),
                IconButton(
                  tooltip: 'Remove stop',
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                          day.stops.removeAt(index).dispose();
                        }),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            DropdownButtonFormField<TourStopType>(
              initialValue: stop.type,
              decoration: const InputDecoration(labelText: 'Stop type'),
              items: TourStopType.values
                  .map(
                    (value) =>
                        DropdownMenuItem(value: value, child: Text(value.name)),
                  )
                  .toList(),
              onChanged: _saving
                  ? null
                  : (value) => setState(() {
                      if (value != null) stop.type = value;
                    }),
            ),
            _field(stop.title, 'Stop title', required: true),
            _field(stop.description, 'Stop description', maxLines: 2),
            _field(stop.destinationId, 'Destination catalog ID'),
            _field(stop.time, 'Time, 24-hour format (HH:MM)'),
            _field(stop.imageReference, 'Photo reference'),
            _field(stop.mapUrl, 'External map URL'),
          ],
        ),
      ),
    );
  }

  Widget _departureEditor(BuildContext context, _TourDraft draft, int index) {
    final departure = draft.departures[index];
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.small),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.medium),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text('Departure ${index + 1}')),
                IconButton(
                  tooltip: 'Remove departure',
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                          draft.departures.removeAt(index).dispose();
                        }),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            _field(
              departure.departureDate,
              'Arrival date (YYYY-MM-DD)',
              required: true,
            ),
            _field(
              departure.returnDate,
              'Return date (YYYY-MM-DD)',
              required: true,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Accept applications for these dates'),
              subtitle: const Text(
                'This does not represent confirmed availability.',
              ),
              value: departure.acceptingApplications,
              onChanged: _saving
                  ? null
                  : (value) =>
                        setState(() => departure.acceptingApplications = value),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.small),
    child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
  );

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    String? hint,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.small),
    child: TextFormField(
      controller: controller,
      enabled: !_saving,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(labelText: label, hintText: hint),
      validator: required
          ? (value) =>
                value == null || value.trim().isEmpty ? 'Enter $label.' : null
          : null,
    ),
  );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final draft = _draft!;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final repository = ref.read(adminRepositoryProvider);
      final package = draft.toPackage(
        id: widget.packageId ?? repository.newPackageId(),
        newId: repository.newPackageId,
      );
      final saved = await repository.savePackage(
        package,
        creating: widget.packageId == null,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Package "${saved.title}" saved and confirmed.'),
        ),
      );
      context.pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        if (error is FormatException || error is StateError) {
          _saveError = error.toString().replaceFirst('Bad state: ', '');
        } else {
          _saveError = 'Package could not be saved. Check your connection and permissions.';
        }
      });
    }
  }

  String _provenanceLabel(TourContentProvenance value) => switch (value) {
    TourContentProvenance.illustrativeDemo => 'Illustrative demonstration',
    TourContentProvenance.companyApproved => 'Company approved',
  };
}

class _TourDraft {
  _TourDraft.create()
    : original = null,
      title = TextEditingController(),
      summary = TextEditingController(),
      description = TextEditingController(),
      coverImageReference = TextEditingController(),
      categories = TextEditingController(text: 'classic'),
      transportation = TextEditingController(),
      inclusions = TextEditingController(),
      exclusions = TextEditingController(),
      nights = TextEditingController(text: '0'),
      priceDollars = TextEditingController(),
      priceNote = TextEditingController(),
      approvalSource = TextEditingController(),
      days = [_DayDraft(dayNumber: 1)],
      departures = [];

  _TourDraft.fromPackage(TourPackage package)
    : original = package,
      title = TextEditingController(text: package.title),
      summary = TextEditingController(text: package.summary),
      description = TextEditingController(text: package.description),
      coverImageReference = TextEditingController(
        text: package.coverImageReference ?? '',
      ),
      categories = TextEditingController(text: package.categoryIds.join(', ')),
      transportation = TextEditingController(text: package.transportation),
      inclusions = TextEditingController(text: package.inclusions),
      exclusions = TextEditingController(text: package.exclusions),
      nights = TextEditingController(text: '${package.nights}'),
      priceDollars = TextEditingController(
        text: package.pricing == null
            ? ''
            : _formatCents(package.pricing!.samplePricePerTravellerCents),
      ),
      priceNote = TextEditingController(text: package.pricing?.note ?? ''),
      approvalSource = TextEditingController(
        text: package.pricing?.approvalSource ?? '',
      ),
      provenance = package.contentProvenance,
      status = package.status,
      days = package.days.map(_DayDraft.fromDay).toList(),
      departures = package.departures
          .map(_DepartureDraft.fromDeparture)
          .toList();

  final TourPackage? original;
  final TextEditingController title;
  final TextEditingController summary;
  final TextEditingController description;
  final TextEditingController coverImageReference;
  final TextEditingController categories;
  final TextEditingController transportation;
  final TextEditingController inclusions;
  final TextEditingController exclusions;
  final TextEditingController nights;
  final TextEditingController priceDollars;
  final TextEditingController priceNote;
  final TextEditingController approvalSource;
  final List<_DayDraft> days;
  final List<_DepartureDraft> departures;
  TourContentProvenance provenance = TourContentProvenance.illustrativeDemo;
  TourPackageStatus status = TourPackageStatus.draft;

  TourPackage toPackage({
    required String id,
    required String Function() newId,
  }) {
    final now = DateTime.now().toUtc();
    final itinerary = days
        .asMap()
        .entries
        .map((entry) => entry.value.toDay(entry.key + 1, newId))
        .toList();
    final price = _parseCents(priceDollars.text);
    TourPricing? pricing;
    if (price != null) {
      final source = provenance == TourContentProvenance.companyApproved
          ? approvalSource.text.trim()
          : null;
      final previousPricing = original?.pricing;
      pricing = TourPricing(
        samplePricePerTravellerCents: price,
        note: priceNote.text.trim(),
        provenance: provenance == TourContentProvenance.companyApproved
            ? TourPriceProvenance.companyApproved
            : TourPriceProvenance.illustrativeSample,
        approvalSource: source?.isEmpty == true ? null : source,
        lkrPricing: previousPricing?.samplePricePerTravellerCents == price
            ? previousPricing?.lkrPricing
            : null,
      );
    }
    final result = TourPackage(
      id: id,
      title: title.text.trim(),
      coverImageReference: _nullable(coverImageReference.text),
      transportation: transportation.text.trim(),
      inclusions: inclusions.text.trim(),
      exclusions: exclusions.text.trim(),
      summary: summary.text.trim(),
      description: description.text.trim(),
      days: itinerary,
      nights: int.tryParse(nights.text.trim()) ?? -1,
      categoryIds: categories.text
          .split(',')
          .map((item) => item.trim())
          .where((item) => item.isNotEmpty)
          .toSet()
          .toList(),
      pricing: pricing,
      departures: departures.map((item) => item.toDeparture(newId)).toList(),
      version: (original?.version ?? 0) + 1,
      status: status,
      createdAt: original?.createdAt ?? now,
      updatedAt: now,
      publishedAt: status == TourPackageStatus.published
          ? original?.publishedAt ?? now
          : original?.publishedAt,
      contentProvenance: provenance,
      archiveStatus: original?.archiveStatus ?? TourArchiveStatus.active,
      whatsAppEnquiryContext: original?.whatsAppEnquiryContext,
    );
    result.validate();
    return result;
  }

  void dispose() {
    for (final controller in [
      title,
      summary,
      description,
      coverImageReference,
      categories,
      transportation,
      inclusions,
      exclusions,
      nights,
      priceDollars,
      priceNote,
      approvalSource,
    ]) {
      controller.dispose();
    }
    for (final day in days) {
      day.dispose();
    }
    for (final departure in departures) {
      departure.dispose();
    }
  }
}

class _DayDraft {
  _DayDraft({required this.dayNumber})
    : original = null,
      title = TextEditingController(),
      description = TextEditingController(),
      accommodationName = TextEditingController(),
      accommodationAddress = TextEditingController(),
      accommodationImage = TextEditingController(),
      accommodationMap = TextEditingController(),
      stops = [];

  _DayDraft.fromDay(TourDay day)
    : original = day,
      dayNumber = day.dayNumber,
      title = TextEditingController(text: day.title),
      description = TextEditingController(text: day.description),
      accommodationName = TextEditingController(
        text: day.overnightAccommodation?.name ?? '',
      ),
      accommodationAddress = TextEditingController(
        text: day.overnightAccommodation?.address ?? '',
      ),
      accommodationImage = TextEditingController(
        text: day.overnightAccommodation?.imageReference ?? '',
      ),
      accommodationMap = TextEditingController(
        text: day.overnightAccommodation?.externalMapUrl ?? '',
      ),
      confirmation =
          day.overnightAccommodation?.confirmation ??
          TourAccommodationConfirmation.unconfirmed,
      stops = day.stops.map(_StopDraft.fromStop).toList();

  final TourDay? original;
  final int dayNumber;
  final TextEditingController title;
  final TextEditingController description;
  final TextEditingController accommodationName;
  final TextEditingController accommodationAddress;
  final TextEditingController accommodationImage;
  final TextEditingController accommodationMap;
  final List<_StopDraft> stops;
  TourAccommodationConfirmation confirmation =
      TourAccommodationConfirmation.unconfirmed;

  TourDay toDay(int number, String Function() newId) {
    final hasAccommodation = accommodationName.text.trim().isNotEmpty;
    final oldAccommodation = original?.overnightAccommodation;
    return TourDay(
      dayNumber: number,
      title: title.text.trim(),
      description: description.text.trim(),
      stops: stops
          .asMap()
          .entries
          .map((entry) => entry.value.toStop(entry.key + 1, newId))
          .toList(),
      overnightAccommodation: hasAccommodation
          ? TourAccommodation(
              name: accommodationName.text.trim(),
              address: accommodationAddress.text.trim(),
              coordinates: oldAccommodation?.coordinates,
              imageReference: _nullable(accommodationImage.text),
              confirmation: confirmation,
              externalMapUrl: _nullable(accommodationMap.text),
            )
          : null,
    );
  }

  void clearAccommodation() {
    accommodationName.clear();
    accommodationAddress.clear();
    accommodationImage.clear();
    accommodationMap.clear();
    confirmation = TourAccommodationConfirmation.unconfirmed;
  }

  void dispose() {
    for (final controller in [
      title,
      description,
      accommodationName,
      accommodationAddress,
      accommodationImage,
      accommodationMap,
    ]) {
      controller.dispose();
    }
    for (final stop in stops) {
      stop.dispose();
    }
  }
}

class _StopDraft {
  _StopDraft()
    : original = null,
      title = TextEditingController(),
      description = TextEditingController(),
      destinationId = TextEditingController(),
      time = TextEditingController(),
      imageReference = TextEditingController(),
      mapUrl = TextEditingController();

  _StopDraft.fromStop(TourStop stop)
    : original = stop,
      type = stop.type,
      title = TextEditingController(text: stop.title),
      description = TextEditingController(text: stop.description),
      destinationId = TextEditingController(text: stop.destinationId ?? ''),
      time = TextEditingController(text: stop.time ?? ''),
      imageReference = TextEditingController(text: stop.imageReference ?? ''),
      mapUrl = TextEditingController(text: stop.externalMapUrl ?? '');

  final TourStop? original;
  TourStopType type = TourStopType.destinationVisit;
  final TextEditingController title;
  final TextEditingController description;
  final TextEditingController destinationId;
  final TextEditingController time;
  final TextEditingController imageReference;
  final TextEditingController mapUrl;

  TourStop toStop(int sequence, String Function() newId) {
    final old = original;
    return TourStop(
      id: old?.id ?? newId(),
      sequence: sequence,
      type: type,
      title: title.text.trim(),
      description: description.text.trim(),
      destinationId: _nullable(destinationId.text),
      coordinates: old?.coordinates,
      time: _nullable(time.text),
      imageReference: _nullable(imageReference.text),
      externalMapUrl: _nullable(mapUrl.text),
    );
  }

  void dispose() {
    for (final controller in [
      title,
      description,
      destinationId,
      time,
      imageReference,
      mapUrl,
    ]) {
      controller.dispose();
    }
  }
}

class _DepartureDraft {
  _DepartureDraft()
    : original = null,
      departureDate = TextEditingController(),
      returnDate = TextEditingController();

  _DepartureDraft.fromDeparture(TourDeparture departure)
    : original = departure,
      departureDate = TextEditingController(
        text: _formatDate(departure.departureDate),
      ),
      returnDate = TextEditingController(
        text: _formatDate(departure.returnDate),
      ),
      acceptingApplications = departure.acceptingApplications;

  final TourDeparture? original;
  final TextEditingController departureDate;
  final TextEditingController returnDate;
  bool acceptingApplications = false;

  TourDeparture toDeparture(String Function() newId) => TourDeparture(
    id: original?.id ?? newId(),
    departureDate: _parseDate(departureDate.text),
    returnDate: _parseDate(returnDate.text),
    acceptingApplications: acceptingApplications,
  );

  void dispose() {
    departureDate.dispose();
    returnDate.dispose();
  }
}

String? _nullable(String value) => value.trim().isEmpty ? null : value.trim();

String _formatCents(int cents) =>
    '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';

int? _parseCents(String input) {
  final value = input.trim();
  if (value.isEmpty) return null;
  final match = RegExp(r'^(\d{1,7})(?:\.(\d{1,2}))?$').firstMatch(value);
  if (match == null) {
    throw const FormatException('Enter a USD amount with up to two decimals.');
  }
  final dollars = int.parse(match.group(1)!);
  final cents = int.parse((match.group(2) ?? '').padRight(2, '0'));
  final amount = dollars * 100 + cents;
  if (amount <= 0 || amount > 100000000) {
    throw const FormatException(
      'Price must be greater than zero and at most USD 1,000,000.',
    );
  }
  return amount;
}

DateTime _parseDate(String input) {
  final value = input.trim();
  final date = DateTime.tryParse(value);
  if (date == null ||
      value !=
          '${date.year.toString().padLeft(4, '0')}-'
              '${date.month.toString().padLeft(2, '0')}-'
              '${date.day.toString().padLeft(2, '0')}') {
    throw const FormatException('Enter dates in YYYY-MM-DD format.');
  }
  return DateTime.utc(date.year, date.month, date.day);
}

String _formatDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
