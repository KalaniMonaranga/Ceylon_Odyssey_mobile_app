import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_spacing.dart';

/// A local enquiry-draft tool. It does not send or submit customer data.
class TailorMadeRequestScreen extends StatefulWidget {
  const TailorMadeRequestScreen({super.key});

  @override
  State<TailorMadeRequestScreen> createState() =>
      _TailorMadeRequestScreenState();
}

class _TailorMadeRequestScreenState extends State<TailorMadeRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _placesController = TextEditingController();
  final _interestsController = TextEditingController();
  int _travellerCount = 2;
  DateTime? _preferredStartDate;
  String? _draft;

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
                    'Let’s shape a journey around you',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.small),
                  Text(
                    'Share a few ideas for a tailor-made Sri Lanka holiday. This is separate from ready-made tour packages.',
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
                              'This creates a draft on this screen only. It is not sent or submitted, and no booking or availability is confirmed. Copy the draft and share it using a contact method provided to you by Ceylon Odyssey.',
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
                            labelText: 'Travellers',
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
                        OutlinedButton.icon(
                          onPressed: _chooseDate,
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(
                            _preferredStartDate == null
                                ? 'Add a preferred start date (optional)'
                                : MaterialLocalizations.of(context)
                                      .formatMediumDate(_preferredStartDate!),
                          ),
                        ),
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
      initialDate: _preferredStartDate ?? today,
      firstDate: today,
      lastDate: DateTime(today.year + 5, today.month, today.day),
      helpText: 'Choose a preferred start date',
    );
    if (date != null && mounted) {
      setState(() => _preferredStartDate = DateUtils.dateOnly(date));
    }
  }

  void _createDraft() {
    if (!_formKey.currentState!.validate()) return;
    final startDate = _preferredStartDate == null
        ? 'Not selected'
        : MaterialLocalizations.of(context)
              .formatMediumDate(_preferredStartDate!);
    setState(() {
      _draft = [
        'Tailor-made Sri Lanka holiday enquiry',
        'Places: ${_placesController.text.trim().isEmpty ? 'Open to suggestions' : _placesController.text.trim()}',
        'Interests: ${_interestsController.text.trim().isEmpty ? 'Open to suggestions' : _interestsController.text.trim()}',
        'Travellers: $_travellerCount',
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
