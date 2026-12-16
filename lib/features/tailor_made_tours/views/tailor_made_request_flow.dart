import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import '../../../core/holiday.dart';
import '../../../core/theme/app_spacing.dart';
import '../../authentication/models/auth_account.dart';
import '../../authentication/viewmodels/auth_providers.dart';
import '../../enquiries/models/enquiry.dart';
import '../../enquiries/viewmodels/enquiry_providers.dart';
import '../../profile/viewmodels/traveller_profile_view_model.dart';
import '../../profile/views/profile_screen.dart' show selectCountry, validPhone;

class TailorMadeRequestScreen extends ConsumerWidget {
  const TailorMadeRequestScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final account = session.asData?.value;
    if (session.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (session.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('Tailor-made holiday')),
        body: const Center(
          child: Text('Account status could not be checked. Please retry.'),
        ),
      );
    }
    if (account == null || !account.emailVerified) {
      return _AuthenticationRequired(account: account);
    }
    return _TailorMadeForm(key: ValueKey(account.uid), account: account);
  }
}

class _AuthenticationRequired extends StatelessWidget {
  const _AuthenticationRequired({required this.account});

  final AuthAccount? account;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Tailor-made holiday')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 44),
              const SizedBox(height: AppSpacing.medium),
              Text(
                account == null
                    ? 'Sign in to save a private draft and send your holiday enquiry.'
                    : 'Verify your email address to continue.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: AppSpacing.large),
              FilledButton(
                onPressed: () => context.push(
                  account == null ? '/login' : '/verify-email',
                  extra: Uri.parse('/tailor-made-request'),
                ),
                child: Text(account == null ? 'Sign in' : 'Verify email'),
              ),
              if (account == null)
                TextButton(
                  onPressed: () => context.push(
                    '/register',
                    extra: Uri.parse('/tailor-made-request'),
                  ),
                  child: const Text('Create account'),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _TailorMadeForm extends ConsumerStatefulWidget {
  const _TailorMadeForm({required this.account, super.key});

  final AuthAccount account;

  @override
  ConsumerState<_TailorMadeForm> createState() => _TailorMadeFormState();
}

class _TailorMadeFormState extends ConsumerState<_TailorMadeForm> {
  final _contactForm = GlobalKey<FormState>();
  final _scroll = ScrollController();
  late EnquiryActions<CustomTourRequest> _actions;
  late String _id;
  int _step = 0;
  int _revision = 0;
  int _adults = 2;
  int _children = 0;
  int _duration = 7;
  bool _flexibleDates = true;
  bool _loading = true;
  bool _loadFailed = false;
  bool _busy = false;
  bool _agreed = false;
  bool _failed = false;
  String _saved = 'Local draft';
  String? _issue;
  String _name = '';
  String _email = '';
  String _country = '';
  String _callingCode = '';
  String _phone = '';
  String _destinations = '';
  String _interests = '';
  String _activities = '';
  String _accommodation = '';
  String _transportation = '';
  String _budget = '';
  String _budgetCurrency = 'USD';
  String _requirements = '';
  DateTime? _arrival;
  DateTime? _preferredDeparture;
  Submission<CustomTourRequest>? _confirmed;
  Future<void> _writes = Future<void>.value();

  @override
  void initState() {
    super.initState();
    unawaited(_restore());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _restore() async {
    try {
      _actions = ref.read(customRequestActionsProvider);
      final saved = await _actions.drafts.readForm();
      if (!mounted) return;
      if (saved == null) {
        _id = _actions.repository.newId();
      } else {
        _id = _readString(saved, 'id');
        _restoreFields(saved);
      }
      setState(() {
        _loading = false;
        _loadFailed = false;
        _saved = saved == null
            ? 'Local draft'
            : 'Draft restored on this device';
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _loadFailed = true;
          _issue = 'Secure draft storage is unavailable. Existing drafts have been kept.';
        });
      }
    }
  }

  String _readString(Json data, String key) =>
      data[key] is String ? data[key]! as String : '';

  void _restoreFields(Json data) {
    final contact = data['contact'] is Map
        ? Map<String, Object?>.from(data['contact']! as Map)
        : <String, Object?>{};
    _name = _readString(contact, 'fullName');
    _email = _readString(contact, 'email');
    _country = _readString(contact, 'countryOfResidence');
    _callingCode = _readString(contact, 'callingCode');
    _phone = _readString(contact, 'national');
    _destinations = _readString(data, 'destinations');
    _interests = _readString(data, 'interests');
    _activities = _readString(data, 'activities');
    _accommodation = _readString(data, 'accommodationPreference');
    _transportation = _readString(data, 'transportationPreference');
    _budget = _readString(data, 'budget');
    _budgetCurrency = rates.containsKey(data['budgetCurrency'])
        ? data['budgetCurrency']! as String
        : 'USD';
    _requirements = _readString(data, 'specialRequirements');
    _duration = _boundedInt(data['durationDays'], 7, 1, 366);
    _adults = _boundedInt(data['adults'], 2, 1, 20);
    _children = _boundedInt(data['children'], 0, 0, 20);
    _flexibleDates = data['flexibleDates'] is bool
        ? data['flexibleDates']! as bool
        : true;
    _arrival = _readDate(data['arrivalDate']);
    _preferredDeparture = _readDate(data['departureDate']);
  }

  int _boundedInt(Object? value, int fallback, int min, int max) {
    if (value is! int) return fallback;
    return value.clamp(min, max);
  }

  DateTime? _readDate(Object? value) {
    if (value is! String) return null;
    final date = DateTime.tryParse(value);
    return date == null ? null : calendarDay(date);
  }

  Json _formData() => {
    'incomplete': true,
    'id': _id,
    'ownerUid': widget.account.uid,
    'flexibleDates': _flexibleDates,
    'arrivalDate': _arrival?.toIso8601String(),
    'departureDate': _preferredDeparture?.toIso8601String(),
    'durationDays': _duration,
    'adults': _adults,
    'children': _children,
    'destinations': _destinations,
    'interests': _interests,
    'activities': _activities,
    'accommodationPreference': _accommodation,
    'transportationPreference': _transportation,
    'budget': _budget,
    'budgetCurrency': _budget.isEmpty ? null : _budgetCurrency,
    'specialRequirements': _requirements,
    'contact': {
      'fullName': _name,
      'email': _email,
      'countryOfResidence': _country,
      'callingCode': _callingCode,
      'national': _phone,
    },
  };

  Future<void> _save() {
    final revision = ++_revision;
    final snapshot = _formData();
    final drafts = _actions.drafts;
    setState(() {
      _saved = 'Saving secure draft…';
      _agreed = false;
      _issue = null;
    });
    _writes = _writes.then((_) async {
      if (revision != _revision) return;
      try {
        await drafts.saveForm(snapshot);
        if (mounted && revision == _revision) {
          setState(() => _saved = 'Draft saved securely on this device');
        }
      } catch (_) {
        if (mounted && revision == _revision) {
          setState(() => _saved = 'Draft not saved · Tap to retry');
        }
      }
    });
    return _writes;
  }

  void _change(VoidCallback update) {
    update();
    unawaited(_save());
  }

  void _go(int step) {
    FocusScope.of(context).unfocus();
    setState(() {
      _step = step;
      _agreed = false;
      _issue = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  DateTime get _departure {
    if (_flexibleDates) {
      return _preferredDeparture ?? _arrival ?? DateTime.now();
    }
    if (_arrival == null) return DateTime.now();
    return calendarDay(_arrival!.add(Duration(days: _duration - 1)));
  }

  int? _parseBudgetMinor() {
    final text = _budget.trim();
    if (text.isEmpty) return null;
    if (!RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(text)) {
      throw const FormatException('Enter a budget with up to two decimals.');
    }
    final parts = text.split('.');
    final whole = BigInt.parse(parts.first);
    final fraction = BigInt.parse(
      (parts.length == 1 ? '' : parts[1]).padRight(2, '0'),
    );
    final amount = whole * BigInt.from(100) + fraction;
    if (amount <= BigInt.zero || amount > BigInt.from(1000000000000)) {
      throw const FormatException('Enter a positive budget within the limit.');
    }
    return amount.toInt();
  }

  CustomTourRequest _request() {
    final contact = Contact(
      _name.trim(),
      _email.trim(),
      _internationalPhone,
      _callingCode,
      _country.trim(),
    );
    final request = CustomTourRequest(
      TravelDetails(
        id: _id,
        ownerUid: widget.account.uid,
        contact: contact,
        durationDays: _duration,
        adults: _adults,
        children: _children,
        arrivalDate: _arrival,
        departureDate: _flexibleDates ? _preferredDeparture : _departure,
        specialRequirements: _requirements.trim(),
      ),
      flexibleDates: _flexibleDates,
      destinations: _destinations.trim(),
      interests: _interests.trim(),
      activities: _activities.trim(),
      accommodationPreference: _accommodation.trim(),
      transportationPreference: _transportation.trim(),
      budgetMinor: _parseBudgetMinor(),
      budgetCurrency: _budget.trim().isEmpty ? null : _budgetCurrency,
    );
    request.validate(submittingAt: DateTime.now().toUtc());
    return request;
  }

  String get _internationalPhone =>
      '$_callingCode${_phone.replaceAll(RegExp(r'[ ()-]'), '')}';

  bool _travelValid() {
    if (!_flexibleDates && _arrival == null) return false;
    for (final date in [_arrival, _preferredDeparture].whereType<DateTime>()) {
      if (!validTravelDates(date, date)) return false;
    }
    if (_flexibleDates &&
        _arrival != null &&
        _preferredDeparture != null &&
        _preferredDeparture!.isBefore(_arrival!)) {
      return false;
    }
    return true;
  }

  void _advance() {
    if (_step == 0) {
      if (!_travelValid()) {
        setState(
          () => _issue = 'Choose future dates or mark your dates as flexible.',
        );
        return;
      }
      try {
        _parseBudgetMinor();
      } on FormatException catch (error) {
        setState(() => _issue = error.message);
        return;
      }
    }
    if (_step == 1) {
      final formValid = _contactForm.currentState?.validate() ?? false;
      if (!formValid) return;
      try {
        _request();
      } on FormatException {
        setState(
          () => _issue = 'Check your contact details, traveller counts and preferred dates.',
        );
        return;
      }
    }
    _go(_step + 1);
  }

  Future<void> _prefill() async {
    try {
      final profile = await ref
          .read(travellerProfileRepositoryProvider)
          .loadProfile();
      if (!mounted) return;
      _change(() {
        if (_name.isEmpty) {
          _name = profile?.fullName ?? widget.account.displayName;
        }
        if (_email.isEmpty) _email = profile?.email ?? widget.account.email;
        if (_country.isEmpty) _country = profile?.homeCountry ?? '';
        final phone = profile?.phoneNumber ?? '';
        if (_phone.isEmpty && validPhone(phone)) {
          final parsed = PhoneNumber.parse(phone);
          _callingCode = '+${parsed.countryCode}';
          _phone = parsed.nsn;
        }
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _issue = 'Could not read the saved traveller profile. Enter your details instead.',
        );
      }
    }
  }

  Future<void> _chooseArrival() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: planningLimit,
      initialDate: _arrival ?? today.add(const Duration(days: 1)),
      helpText: 'Choose preferred arrival',
    );
    if (mounted && date != null) {
      _change(() {
        _arrival = calendarDay(date);
        if (_preferredDeparture?.isBefore(_arrival!) ?? false) {
          _preferredDeparture = null;
        }
      });
    }
  }

  Future<void> _choosePreferredDeparture() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final first = _arrival == null
        ? today
        : DateTime(_arrival!.year, _arrival!.month, _arrival!.day);
    final date = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: planningLimit,
      initialDate: _preferredDeparture ?? first,
      helpText: 'Choose preferred departure',
    );
    if (mounted && date != null) {
      _change(() => _preferredDeparture = calendarDay(date));
    }
  }

  Widget _dateButton(
    String title,
    DateTime? date,
    VoidCallback action,
  ) => OutlinedButton.icon(
    onPressed: action,
    icon: const Icon(Icons.calendar_month_outlined),
    label: Text(
      date == null
          ? title
          : '$title · ${MaterialLocalizations.of(context).formatMediumDate(date)}',
    ),
  );

  Widget _counter(
    String label,
    int value,
    int minimum,
    int maximum,
    ValueChanged<int> update,
  ) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          tooltip: 'Remove $label',
          onPressed: value > minimum
              ? () => _change(() => update(value - 1))
              : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        Text('$value', style: Theme.of(context).textTheme.titleMedium),
        IconButton(
          tooltip: 'Add $label',
          onPressed: value < maximum
              ? () => _change(() => update(value + 1))
              : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }

  Widget _textField({
    required String label,
    required String initial,
    required ValueChanged<String> onChanged,
    String? hint,
    int maxLines = 1,
    int maxLength = 1000,
    TextInputType? keyboardType,
  }) => TextFormField(
    initialValue: initial,
    decoration: InputDecoration(labelText: label, hintText: hint),
    keyboardType: keyboardType,
    minLines: maxLines == 1 ? null : 2,
    maxLines: maxLines,
    maxLength: maxLength,
    onChanged: (value) => _change(() => onChanged(value)),
  );

  List<Widget> _travelFields() => [
    Text('Shape your holiday', style: Theme.of(context).textTheme.titleLarge),
    const SizedBox(height: 8),
    Text(
      'Your preferences help the team prepare a proposal. Dates, pricing, transport and accommodation remain subject to manual review.',
      style: Theme.of(context).textTheme.bodyMedium,
    ),
    SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: const Text('My dates are flexible'),
      subtitle: const Text('You can still share preferred dates.'),
      value: _flexibleDates,
      onChanged: (value) => _change(() {
        _flexibleDates = value;
        if (!value) _preferredDeparture = null;
      }),
    ),
    _dateButton('Preferred arrival', _arrival, _chooseArrival),
    if (_flexibleDates)
      _dateButton(
        'Preferred departure (optional)',
        _preferredDeparture,
        _choosePreferredDeparture,
      )
    else ...[
      if (_arrival != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Departure · ${MaterialLocalizations.of(context).formatMediumDate(_departure)} (calculated from duration)',
          ),
        ),
      const SizedBox(height: 12),
    ],
    DropdownButtonFormField<int>(
      initialValue: _duration,
      decoration: const InputDecoration(labelText: 'Holiday duration'),
      items: [
        for (var days = 1; days <= 30; days++)
          DropdownMenuItem(
            value: days,
            child: Text('$days ${days == 1 ? 'day' : 'days'}'),
          ),
      ],
      onChanged: (value) {
        if (value != null) _change(() => _duration = value);
      },
    ),
    Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            _counter('Adults', _adults, 1, 20, (value) => _adults = value),
            _counter(
              'Children',
              _children,
              0,
              20,
              (value) => _children = value,
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Total travellers · ${_adults + _children}'),
            ),
          ],
        ),
      ),
    ),
    _textField(
      label: 'Preferred destinations',
      initial: _destinations,
      hint: 'For example, Kandy, Ella or the southern coast',
      onChanged: (value) => _destinations = value,
      maxLength: 1000,
    ),
    _textField(
      label: 'Interests and travel style',
      initial: _interests,
      hint: 'Culture, wildlife, beaches, relaxed pace…',
      onChanged: (value) => _interests = value,
      maxLength: 1000,
    ),
    _textField(
      label: 'Activities (optional)',
      initial: _activities,
      onChanged: (value) => _activities = value,
      maxLength: 1000,
    ),
    _textField(
      label: 'Accommodation preferences (optional)',
      initial: _accommodation,
      onChanged: (value) => _accommodation = value,
      maxLength: 1000,
    ),
    _textField(
      label: 'Transportation preferences (optional)',
      initial: _transportation,
      onChanged: (value) => _transportation = value,
      maxLength: 1000,
    ),
    Row(
      children: [
        Expanded(
          child: TextFormField(
            initialValue: _budget,
            decoration: const InputDecoration(
              labelText: 'Optional budget',
              hintText: '0.00',
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (value) => _change(() => _budget = value.trim()),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          width: 116,
          child: DropdownButtonFormField<String>(
            initialValue: _budgetCurrency,
            decoration: const InputDecoration(labelText: 'Currency'),
            items: [
              for (final code in rates.keys)
                DropdownMenuItem(value: code, child: Text(code)),
            ],
            onChanged: (value) {
              if (value != null) _change(() => _budgetCurrency = value);
            },
          ),
        ),
      ],
    ),
    _textField(
      label: 'Special requirements (optional)',
      initial: _requirements,
      onChanged: (value) => _requirements = value,
      maxLines: 4,
      maxLength: 2000,
    ),
    const Text(
      'Any budget is a preference only. No price, hotel, transport, availability or reservation is confirmed.',
    ),
  ];

  Widget _countryField() => TextFormField(
    key: ValueKey('country-$_country'),
    readOnly: true,
    initialValue: _country,
    decoration: const InputDecoration(
      labelText: 'Country of residence',
      suffixIcon: Icon(Icons.expand_more),
    ),
    validator: (value) => value == null || value.isEmpty
        ? 'Select your country of residence.'
        : null,
    onTap: () => selectCountry(
      context: context,
      onSelect: (country) => _change(() => _country = country.name),
    ),
  );

  Widget _callingCodeField() => TextFormField(
    key: ValueKey('calling-code-$_callingCode'),
    readOnly: true,
    initialValue: _callingCode,
    decoration: const InputDecoration(
      labelText: 'International calling code',
      suffixIcon: Icon(Icons.expand_more),
    ),
    validator: (value) => value == null || value.isEmpty
        ? 'Select an international calling code.'
        : null,
    onTap: () => selectCountry(
      context: context,
      showPhoneCode: true,
      onSelect: (country) {
        final digits = country.phoneCode.replaceAll(RegExp(r'\D'), '');
        _change(
          () => _callingCode = digits.startsWith('1') ? '+1' : '+$digits',
        );
      },
    ),
  );

  List<Widget> _contactFields() => [
    Text('Your contact details', style: Theme.of(context).textTheme.titleLarge),
    OutlinedButton.icon(
      onPressed: _prefill,
      icon: const Icon(Icons.person_outline),
      label: const Text('Offer details from my account and traveller profile'),
    ),
    const Text(
      'Nothing is uploaded from your local traveller profile unless you review and explicitly submit these details.',
    ),
    Form(
      key: _contactForm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            initialValue: _name,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Full name'),
            validator: (value) =>
                value == null ||
                    value.trim().length < 2 ||
                    value.trim().length > 120
                ? 'Enter your full name (2–120 characters).'
                : null,
            onChanged: (value) => _change(() => _name = value),
          ),
          const SizedBox(height: 12),
          TextFormField(
            initialValue: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email address'),
            validator: (value) =>
                value == null ||
                    value.trim().length > 254 ||
                    !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                        .hasMatch(value.trim())
                ? 'Enter a valid email address.'
                : null,
            onChanged: (value) => _change(() => _email = value),
          ),
          const SizedBox(height: 12),
          _countryField(),
          const SizedBox(height: 12),
          _callingCodeField(),
          const SizedBox(height: 12),
          TextFormField(
            key: const ValueKey('custom-phone'),
            initialValue: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Phone number',
              prefixText: _callingCode.isEmpty ? null : '$_callingCode ',
              helperText: 'Enter the number without the calling code.',
            ),
            validator: (_) =>
                _phone.trim().isEmpty || !validPhone(_internationalPhone)
                ? 'Check your phone number and calling code.'
                : null,
            onChanged: (value) => _change(() => _phone = value),
          ),
        ],
      ),
    ),
  ];

  String _displayDate(DateTime? date) => date == null
      ? 'Flexible / not selected'
      : MaterialLocalizations.of(context).formatMediumDate(date);

  List<Widget> _reviewFields() => [
    Text('Review your request', style: Theme.of(context).textTheme.titleLarge),
    Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Travel details',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text('Arrival · ${_displayDate(_arrival)}'),
            Text(
              'Departure · ${_displayDate(_flexibleDates ? _preferredDeparture : _departure)}',
            ),
            Text('Duration · $_duration days'),
            Text('Travellers · $_adults adults, $_children children'),
            Text('Dates flexible · ${_flexibleDates ? 'Yes' : 'No'}'),
            Text(
              'Destinations · ${_destinations.isEmpty ? 'Open to suggestions' : _destinations}',
            ),
            Text(
              'Interests · ${_interests.isEmpty ? 'Open to suggestions' : _interests}',
            ),
            Text(
              'Activities · ${_activities.isEmpty ? 'Not specified' : _activities}',
            ),
            Text(
              'Accommodation · ${_accommodation.isEmpty ? 'Not specified' : _accommodation}',
            ),
            Text(
              'Transportation · ${_transportation.isEmpty ? 'Not specified' : _transportation}',
            ),
            Text(
              'Budget · ${_budget.isEmpty ? 'Not specified' : '$_budget $_budgetCurrency (preference only)'}',
            ),
            Text(
              'Requirements · ${_requirements.isEmpty ? 'None' : _requirements}',
            ),
            TextButton(
              onPressed: _busy ? null : () => _go(0),
              child: const Text('Edit travel preferences'),
            ),
          ],
        ),
      ),
    ),
    Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Contact details',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(_name.trim()),
            Text(_email.trim()),
            Text(_internationalPhone),
            Text(_country),
            TextButton(
              onPressed: _busy ? null : () => _go(1),
              child: const Text('Edit contact details'),
            ),
          ],
        ),
      ),
    ),
    const Text(
      'This is an enquiry for manual review by Ceylon Odyssey. Your preferred dates, budget, accommodation and transport are not a confirmed quotation or reservation.',
    ),
  ];

  Future<void> _submit() async {
    if (_busy || !_agreed || _confirmed != null) return;
    setState(() {
      _busy = true;
      _issue = null;
    });
    try {
      final request = _request();
      await _writes;
      if (!mounted) return;
      final result = await _actions.submit(request);
      if (!mounted) return;
      setState(() => _confirmed = result);
      try {
        await _actions.drafts.clear();
      } catch (_) {
        if (mounted) {
          setState(
            () => _issue = 'Your request is confirmed, but its local draft could not be removed.',
          );
        }
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _agreed = false;
        _issue = switch (error) {
          FirebaseException(code: 'permission-denied') =>
            'Submission was not confirmed. Check your account and try again.',
          FirebaseException() => 'Submission was not confirmed. Check your connection before retrying.',
          FormatException(:final message) => message,
          _ => 'Submission was not confirmed. Your secure draft is retained.',
        };
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _confirmation(Submission<CustomTourRequest> record) {
    final details = record.request.details;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenPadding),
      children: [
        const Icon(Icons.check_circle_outline, size: 56),
        const SizedBox(height: 12),
        Text(
          'Holiday enquiry submitted',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        Text('Reference · ${details.id}'),
        Text('Status · ${record.status.name}'),
        Text('Duration · ${details.durationDays} days'),
        Text('Travellers · ${details.travellers}'),
        Text('Arrival · ${_displayDate(details.arrivalDate)}'),
        Text('Departure · ${_displayDate(details.departureDate)}'),
        const SizedBox(height: 12),
        const Text(
          'The Ceylon Odyssey team will review your enquiry. This is not a confirmed itinerary, quotation or booking.',
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => context.go('/profile/applications'),
          child: const Text('View my enquiries'),
        ),
        TextButton(onPressed: () => context.go('/'), child: const Text('Home')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final confirmed = _confirmed;
    final stepTitle = switch (_step) {
      0 => 'Travel and preferences',
      1 => 'Contact',
      _ => 'Review',
    };
    final fields = switch (_step) {
      0 => _travelFields(),
      1 => _contactFields(),
      _ => _reviewFields(),
    };
    return PopScope(
      canPop: !_busy && (_step == 0 || confirmed != null),
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !_busy && confirmed == null && _step > 0) {
          _go(_step - 1);
        }
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Tailor-made holiday enquiry')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _loadFailed
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.screenPadding),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _issue ?? 'Secure draft storage is unavailable.',
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          FilledButton(
                            onPressed: () {
                              setState(() => _loading = true);
                              unawaited(_restore());
                            },
                            child: const Text('Retry loading draft'),
                          ),
                        ],
                      ),
                    ),
                  )
                : confirmed != null
                ? _confirmation(confirmed)
                : ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      Text(
                        'Step ${_step + 1} of 3 · $stepTitle',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 8),
                      LinearProgressIndicator(value: (_step + 1) / 3),
                      TextButton.icon(
                        onPressed: _busy ? null : () => unawaited(_save()),
                        icon: const Icon(Icons.lock_outline, size: 16),
                        label: Text(_saved),
                      ),
                      const SizedBox(height: AppSpacing.medium),
                      AbsorbPointer(
                        absorbing: _busy,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final field in fields) ...[
                              field,
                              const SizedBox(height: AppSpacing.medium),
                            ],
                          ],
                        ),
                      ),
                      if (_issue != null)
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _issue!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      if (_step == 2)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          controlAffinity: ListTileControlAffinity.leading,
                          value: _agreed,
                          title: const Text(
                            'I agree to send these contact details and holiday preferences for review.',
                          ),
                          onChanged: _busy
                              ? null
                              : (value) =>
                                    setState(() => _agreed = value ?? false),
                        ),
                      const SizedBox(height: AppSpacing.small),
                      FilledButton(
                        onPressed: _busy
                            ? null
                            : _step < 2
                            ? _advance
                            : _agreed
                            ? _submit
                            : null,
                        child: _busy
                            ? const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Text('Submitting…'),
                                ],
                              )
                            : Text(
                                _step == 0
                                    ? 'Continue to contact'
                                    : _step == 1
                                    ? 'Review request'
                                    : _failed
                                    ? 'Retry submission'
                                    : 'Submit enquiry',
                              ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
