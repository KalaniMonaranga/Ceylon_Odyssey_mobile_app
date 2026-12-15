import '../../../core/holiday.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';

/// A local enquiry-draft tool. It does not send or submit customer data.
class TailorMadeRequestScreen extends ConsumerStatefulWidget {
  const TailorMadeRequestScreen({super.key});

  @override
  ConsumerState<TailorMadeRequestScreen> createState() =>
      _TailorMadeRequestScreenState();
}

class _TailorMadeRequestScreenState
    extends ConsumerState<TailorMadeRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _placesController = TextEditingController();
  final _interestsController = TextEditingController();
  int _travellerCount = 2;
  DateTime? _preferredStartDate;
  String? _draft;
  DateTime? departure;
  int children = 0;
  String? budgetCurrency;
  final fields = {
    'Accommodation preference': '',
    'Estimated budget': '',
    'Special requirements': '',
    'Contact name': '',
    'Email': '',
    'International phone': '',
  };

  @override
  void dispose() {
    _placesController.dispose();
    _interestsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Tailor-made holiday enquiry')),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenPadding,
                AppSpacing.small,
                AppSpacing.screenPadding,
                AppSpacing.small,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _draft == null ? _createDraft : _copyDraft,
                  icon: Icon(
                    _draft == null
                        ? Icons.description_outlined
                        : Icons.copy_outlined,
                  ),
                  label: Text(
                    _draft == null ? 'Create enquiry draft' : 'Copy draft',
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Sri Lanka holiday',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    'Tell us where you want to go and how you like to travel.',
                    style: Theme.of(context).textTheme.bodyLarge
                        ?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: AppSpacing.medium),
                  Card(
                    color: colors.secondaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.medium),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: colors.onSecondaryContainer,
                          ),
                          const SizedBox(width: AppSpacing.small),
                          Expanded(
                            child: Text(
                              'Local draft only. Copy it to share with Ceylon Odyssey. Nothing is sent or booked.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: colors.onSecondaryContainer,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.large),
                  Form(
                    key: _formKey,
                    onChanged: () => setState(() => _draft = null),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextFormField(
                          controller: _placesController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Places you would like to visit',
                            hintText:
                                'For example, Kandy or the southern coast',
                            prefixIcon: Icon(Icons.place_outlined),
                          ),
                          maxLength: 240,
                        ),
                        const SizedBox(height: AppSpacing.small),
                        TextFormField(
                          controller: _interestsController,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Interests or travel style',
                            hintText:
                                'Culture, wildlife, beaches, relaxed pace…',
                            prefixIcon: Icon(Icons.interests_outlined),
                          ),
                          maxLines: 3,
                          maxLength: 500,
                          validator: (_) =>
                              _placesController.text.trim().isEmpty &&
                                  _interestsController.text.trim().isEmpty
                              ? 'Add a destination or an interest to create a useful draft.'
                              : null,
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        DropdownButtonFormField<int>(
                          initialValue: _travellerCount,
                          decoration: const InputDecoration(
                            labelText: 'Adults',
                            prefixIcon: Icon(Icons.group_outlined),
                          ),
                          items: [
                            for (var count = 1; count <= 20; count++)
                              DropdownMenuItem(
                                value: count,
                                child: Text(
                                  '$count ${count == 1 ? 'traveller' : 'travellers'}',
                                ),
                              ),
                          ],
                          onChanged: (count) {
                            if (count != null) {
                              setState(() => _travellerCount = count);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _chooseDate,
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(
                            _preferredStartDate == null
                                ? 'Arrival date'
                                : MaterialLocalizations.of(context)
                                      .formatFullDate(_preferredStartDate!),
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          onPressed: _preferredStartDate == null
                              ? null
                              : () async {
                                  final date = await showDatePicker(
                                    context: context,
                                    firstDate: _preferredStartDate!,
                                    lastDate: DateTime(planningLimit.year + 1),
                                    initialDate:
                                        departure ?? _preferredStartDate,
                                  );
                                  if (mounted && date != null) {
                                    setState(() {
                                      departure = date;
                                      _draft = null;
                                    });
                                  }
                                },
                          icon: const Icon(Icons.event),
                          label: Text(
                            departure == null
                                ? 'Departure date'
                                : MaterialLocalizations.of(context)
                                      .formatFullDate(departure!),
                          ),
                        ),
                        const SizedBox(height: 18),
                        DropdownButtonFormField<int>(
                          initialValue: children,
                          decoration: const InputDecoration(
                            labelText: 'Children',
                          ),
                          items: [
                            for (int i = 0; i <= 20; i++)
                              DropdownMenuItem(value: i, child: Text('$i')),
                          ],
                          onChanged: (n) => setState(() => children = n!),
                        ),
                        for (final key in fields.keys) ...[
                          const SizedBox(height: 16),
                          if (key == 'Estimated budget')
                            DropdownButtonFormField<String>(
                              initialValue: budgetCurrency ??= currency(ref),
                              decoration: const InputDecoration(
                                labelText: 'Budget currency',
                              ),
                              items: [
                                for (final code in rates.keys)
                                  DropdownMenuItem(
                                    value: code,
                                    child: Text(code),
                                  ),
                              ],
                              onChanged: (value) =>
                                  setState(() => budgetCurrency = value),
                            ),
                          if (key == 'Estimated budget')
                            const SizedBox(height: 16),
                          TextFormField(
                            decoration: InputDecoration(labelText: key),
                            keyboardType: key == 'Estimated budget'
                                ? const TextInputType.numberWithOptions(
                                    decimal: true,
                                  )
                                : key == 'Email'
                                ? TextInputType.emailAddress
                                : key == 'International phone'
                                ? TextInputType.phone
                                : TextInputType.text,
                            onChanged: (v) => fields[key] = v.trim(),
                            validator: (v) =>
                                key == 'Estimated budget' &&
                                    v!.isNotEmpty &&
                                    !RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(v)
                                ? 'Enter an amount with up to two decimals'
                                : null,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.large),
                      ],
                    ),
                  ),
                  if (_draft != null) ...[
                    const SizedBox(height: AppSpacing.large),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.medium),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Your enquiry draft',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            const SizedBox(height: AppSpacing.small),
                            SelectableText(_draft!),
                            const SizedBox(height: AppSpacing.medium),
                            Text(
                              'Draft only — nothing has been sent.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: _preferredStartDate?.isBefore(today) ?? true
          ? today
          : _preferredStartDate,
      firstDate: today,
      lastDate: planningLimit,
      helpText: 'Choose a preferred start date',
    );
    if (date != null && mounted) {
      setState(() {
        _draft = null;
        _preferredStartDate = date;
        if (departure?.isBefore(date) ?? false) departure = null;
      });
    }
  }

  void _createDraft() {
    if (!_formKey.currentState!.validate()) return;
    if (_preferredStartDate != null &&
        !validTravelDates(
          _preferredStartDate!,
          departure ?? _preferredStartDate!,
        )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Check arrival and departure dates.")),
      );
      return;
    }
    final startDate = _preferredStartDate == null
        ? 'Not selected'
        : MaterialLocalizations.of(context)
              .formatFullDate(_preferredStartDate!);
    setState(() {
      _draft = [
        'Tailor-made Sri Lanka holiday enquiry',
        'Places: ${_placesController.text.trim().isEmpty ? 'Open to suggestions' : _placesController.text.trim()}',
        'Interests: ${_interestsController.text.trim().isEmpty ? 'Open to suggestions' : _interestsController.text.trim()}',
        'Adults: $_travellerCount · Children: $children',
        'Departure: ${departure == null ? "Flexible" : MaterialLocalizations.of(context).formatFullDate(departure!)}',
        for (final field in fields.entries)
          if (field.value.isNotEmpty)
            '${field.key}: ${field.value} ${field.key == "Estimated budget" ? budgetCurrency : ""}',
        'Preferred start date: $startDate',
        'Please advise on a suitable itinerary, pricing and availability.',
      ].join('\n');
    });
  }

  Future<void> _copyDraft() async {
    final draft = _draft;
    if (draft == null) return;
    try {
      await Clipboard.setData(ClipboardData(text: draft));
    } on PlatformException {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Clipboard unavailable. Select the draft to copy it.'),
        ),
      );
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Draft copied. It has not been sent.')),
    );
  }
}
