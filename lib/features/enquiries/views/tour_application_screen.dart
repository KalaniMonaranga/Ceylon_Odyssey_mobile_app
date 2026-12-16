import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';

import '../../../core/holiday.dart';
import '../../../core/theme/app_spacing.dart';
import '../../authentication/models/auth_account.dart';
import '../../authentication/viewmodels/auth_providers.dart';
import '../../destinations/viewmodels/destination_catalog_provider.dart';
import '../../official_tours/models/tour_package.dart';
import '../../official_tours/models/tour_pricing.dart';
import '../../official_tours/viewmodels/tour_package_providers.dart';
import '../../official_tours/widgets/tour_package_artwork.dart';
import '../../official_tours/widgets/catalogue_notice.dart';
import '../../profile/viewmodels/traveller_profile_view_model.dart';
import '../../profile/views/profile_screen.dart' show selectCountry, validPhone;
import '../models/application_progress.dart';
import '../models/enquiry.dart';
import '../viewmodels/enquiry_providers.dart';

const _test = kDebugMode && bool.fromEnvironment('ODYSSEY_EMULATOR');

class TourApplicationScreen extends ConsumerWidget {
  const TourApplicationScreen({
    super.key,
    required this.packageId,
    required this.location,
  });
  final String packageId;
  final Uri location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authSessionProvider);
    final package = ref.watch(publishedTourPackageProvider(packageId));
    final account = auth.asData?.value;
    final tour = package.asData?.value;
    Widget body;
    if (auth.isLoading || package.isLoading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (tour == null || auth.hasError) {
      body = Center(
        child: TextButton(
          onPressed: () {
            ref.invalidate(authSessionProvider);
            ref.invalidate(catalogueProvider);
          },
          child: const Text('Unable to load application · Retry'),
        ),
      );
    } else if (account == null || !account.emailVerified) {
      body = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 40),
              const SizedBox(height: 16),
              Text(
                tour.title,
                style: Theme.of(context).textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                account == null
                    ? 'Sign in to save your draft privately and send an enquiry. Your tour selections will carry over.'
                    : 'Verify your email to continue with this application.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.push(
                  account == null ? '/login' : '/verify-email',
                  extra: location,
                ),
                child: Text(
                  account == null ? 'Sign in to apply' : 'Verify email',
                ),
              ),
              if (account == null)
                TextButton(
                  onPressed: () => context.push('/register', extra: location),
                  child: const Text('Create account'),
                ),
            ],
          ),
        ),
      );
    } else {
      return _ApplicationForm(
        key: ValueKey((account.uid, packageId)),
        account: account,
        tour: tour,
        location: location,
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Tour application')),
      body: body,
    );
  }
}

class _ApplicationForm extends ConsumerStatefulWidget {
  const _ApplicationForm({
    super.key,
    required this.account,
    required this.tour,
    required this.location,
  });
  final AuthAccount account;
  final TourPackage tour;
  final Uri location;
  @override
  ConsumerState<_ApplicationForm> createState() => _FormState();
}

class _FormState extends ConsumerState<_ApplicationForm> {
  final form = GlobalKey<FormState>();
  final scroll = ScrollController();
  late ApplicationProgress p;
  late EnquiryActions<TourApplication> actions;
  int step = 0, revision = 0, contactVersion = 0;
  bool loading = true,
      loadFailed = false,
      busy = false,
      agreed = false,
      failed = false;
  String? issue;
  String saved = 'Local draft';
  Submission<TourApplication>? confirmed;
  Future<void> writes = Future.value();
  @override
  void initState() {
    super.initState();
    unawaited(restore());
  }

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  Future<void> restore() async {
    try {
      actions = ref.read(packageActionsProvider(widget.tour.id));
      final data = await actions.drafts.readForm();
      if (!mounted) return;
      p = data == null
          ? ApplicationProgress.start(
              widget.tour,
              widget.account.uid,
              actions.repository.newId(),
              widget.location,
            )
          : ApplicationProgress.restore(widget.tour, data);
      setState(() {
        loading = false;
        loadFailed = false;
        saved = data == null ? 'Local draft' : 'Draft restored on this device';
      });
      if (data == null) save();
    } catch (_) {
      if (mounted) {
        setState(() {
          loading = false;
          loadFailed = true;
        });
      }
    }
  }

  Future<void> save() {
    final current = ++revision;
    final snapshot = p.toJson();
    final store = actions.drafts;
    setState(() {
      saved = 'Saving draft…';
      agreed = false;
      issue = null;
    });
    writes = writes.then((_) async {
      if (current != revision) return;
      try {
        await store.saveForm(snapshot);
        if (mounted && current == revision) {
          setState(() => saved = 'Draft saved on this device');
        }
      } catch (_) {
        if (mounted && current == revision) {
          setState(() => saved = 'Draft not saved · Tap to retry');
        }
      }
    });
    return writes;
  }

  void edit(VoidCallback change) {
    change();
    unawaited(save());
  }

  void go(int next) {
    FocusScope.of(context).unfocus();
    setState(() {
      step = next;
      agreed = false;
      issue = null;
    });
    if (scroll.hasClients) scroll.jumpTo(0);
  }

  void advance() {
    if (step == 0 && !p.validDates) {
      setState(
        () => issue = 'Choose a future arrival within the planning period.',
      );
      return;
    }
    if (step == 1) {
      if (!form.currentState!.validate()) return;
      try {
        p.application();
      } catch (_) {
        setState(
          () =>
              issue = 'Check your travel dates, name and international number.',
        );
        return;
      }
    }
    go(step + 1);
  }

  Future<void> submit() async {
    if (busy || !agreed || confirmed != null) return;
    setState(() {
      busy = true;
      issue = null;
    });
    try {
      final draft = p.application();
      await writes;
      if (!mounted) return;
      final result = await actions.submit(draft);
      if (!mounted) return;
      setState(() => confirmed = result);
      try {
        await actions.drafts.clear();
      } catch (_) {
        if (mounted) {
          setState(
            () => issue = 'Your application is confirmed, but the local draft could not be removed.',
          );
        }
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        failed = true;
        agreed = false;
        issue = switch (error) {
          FirebaseException(code: 'permission-denied') => 'Submission not confirmed. Check your account and the latest package details. The service may not be enabled yet.',
          FirebaseException() =>
            'Submission not confirmed. Check your connection before retrying.',
          FormatException() =>
            'Check your details and select a future arrival date.',
          _ => 'Submission not confirmed. Check draft storage and your session before retrying.',
        };
      });
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String date(DateTime day) =>
      MaterialLocalizations.of(context).formatMediumDate(day);
  Future<void> pickDate() async {
    final first = ApplicationProgress.earliest;
    final picked = await showDatePicker(
      context: context,
      firstDate: DateUtils.dateOnly(first),
      lastDate: planningLimit,
      initialDate: DateUtils.dateOnly(p.validDates ? p.arrival! : first),
      helpText: 'Choose your arrival',
    );
    if (mounted && picked != null) edit(() => p.arrival = calendarDay(picked));
  }

  Future<void> prefill() async {
    final version = revision;
    try {
      final profile = await ref
          .read(travellerProfileRepositoryProvider)
          .loadProfile();
      if (!mounted || version != revision) return;
      edit(() {
        if (p.name.isEmpty) {
          p.name = profile?.fullName ?? widget.account.displayName;
        }
        if (p.email.isEmpty) p.email = profile?.email ?? widget.account.email;
        if (p.country.isEmpty) p.country = profile?.homeCountry ?? '';
        final phone = profile?.phoneNumber ?? '';
        if (p.phone.isEmpty && validPhone(phone)) {
          final number = PhoneNumber.parse(phone);
          p.code = '+${number.countryCode}';
          p.phone = number.nsn;
        }
        contactVersion++;
      });
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              issue = 'Could not read your profile. Enter your details below.',
        );
      }
    }
  }

  Widget heading(String text) =>
      Text(text, style: Theme.of(context).textTheme.titleLarge);
  Widget line(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium
              ?.copyWith(color: Theme.of(context).colorScheme.primary),
        ),
        Text(value, style: Theme.of(context).textTheme.bodyLarge),
      ],
    ),
  );
  Widget panel(List<Widget> children) => Card(
    margin: EdgeInsets.zero,
    color: Theme.of(context).colorScheme.surfaceContainerLow,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );

  Widget counts(
    String label,
    int value,
    int minimum,
    ValueChanged<int> update,
  ) => Row(
    children: [
      Expanded(child: Text(label)),
      IconButton(
        tooltip: 'Remove $label',
        onPressed: value > minimum ? () => edit(() => update(value - 1)) : null,
        icon: const Icon(Icons.remove_circle_outline),
      ),
      Text('$value', style: Theme.of(context).textTheme.titleMedium),
      IconButton(
        tooltip: 'Add $label',
        onPressed: value < 20 ? () => edit(() => update(value + 1)) : null,
        icon: const Icon(Icons.add_circle_outline),
      ),
    ],
  );
  Widget estimate() {
    final price = p.tour.pricing;
    if (price == null) {
      return panel([
        heading('Price on request'),
        Text('Selected currency · ${p.currency}'),
      ]);
    }
    final unit = price.samplePricePerTravellerCents;
    return panel([
      Text('${money(unit, p.currency)} per person × ${p.total}'),
      const SizedBox(height: 6),
      heading(
        '${money(price.estimatedTotalCents(p.total), p.currency)} estimated total',
      ),
      const SizedBox(height: 8),
      Text(
        price.provenance == TourPriceProvenance.illustrativeSample
            ? 'Illustrative prices · Demo exchange rates'
            : 'Company-approved USD base · Demo exchange rates',
      ),
      const Text(
        'Adults and children use the same rate. This estimate is not a final quote or a guarantee of availability.',
      ),
    ]);
  }

  List<Widget> travel() => [
    heading('Plan your visit'),
    OutlinedButton.icon(
      onPressed: pickDate,
      icon: const Icon(Icons.date_range_outlined),
      label: Text(
        p.arrival == null
            ? 'Choose arrival date'
            : 'Arrival · ${date(p.arrival!)}',
      ),
    ),
    if (p.departure != null) Text('Departure · ${date(p.departure!)}'),
    panel([
      counts('Adults', p.adults, 1, (v) => p.adults = v),
      counts('Children', p.children, 0, (v) => p.children = v),
      const Divider(),
      Text(
        'Total travellers · ${p.total}',
        style: Theme.of(context).textTheme.titleMedium,
      ),
    ]),
    DropdownButtonFormField<String>(
      initialValue: p.currency,
      decoration: const InputDecoration(labelText: 'Display currency'),
      items: [
        for (final code in rates.keys)
          DropdownMenuItem(value: code, child: Text(code)),
      ],
      onChanged: (v) {
        if (v != null) edit(() => p.currency = v);
      },
    ),
    estimate(),
    TextFormField(
      initialValue: p.notes,
      keyboardType: TextInputType.multiline,
      minLines: 2,
      maxLines: 5,
      maxLength: 2000,
      decoration: const InputDecoration(
        labelText: 'Special requirements (optional)',
        alignLabelWithHint: true,
      ),
      onChanged: (v) => edit(() => p.notes = v),
    ),
  ];

  Widget selector(String label, String value, bool calling) => TextFormField(
    key: ValueKey('$label$value'),
    readOnly: true,
    initialValue: value,
    decoration: InputDecoration(
      labelText: label,
      suffixIcon: const Icon(Icons.expand_more),
    ),
    validator: (v) => v == null || v.isEmpty ? 'Select $label' : null,
    onTap: () => selectCountry(
      context: context,
      showPhoneCode: calling,
      onSelect: (country) {
        edit(() {
          if (calling) {
            final digits = country.phoneCode.replaceAll(RegExp(r'\D'), '');
            p.code = digits.startsWith('1') ? '+1' : '+$digits';
          } else {
            p.country = country.name;
          }
        });
      },
    ),
  );
  List<Widget> contact() => [
    heading('How can we reach you?'),
    OutlinedButton.icon(
      onPressed: prefill,
      icon: const Icon(Icons.person_outline),
      label: const Text('Fill from account and profile'),
    ),
    const Text('Only the details you review and agree to send will be shared.'),
    Form(
      key: form,
      child: Column(
        key: ValueKey(contactVersion),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextFormField(
            initialValue: p.name,
            decoration: const InputDecoration(labelText: 'Full name'),
            textCapitalization: TextCapitalization.words,
            validator: (v) =>
                v == null || v.trim().length < 2 || v.trim().length > 120
                ? 'Enter your full name (2–120 characters).'
                : null,
            onChanged: (v) => edit(() => p.name = v),
          ),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: p.email,
            decoration: const InputDecoration(labelText: 'Email address'),
            keyboardType: TextInputType.emailAddress,
            validator: (v) =>
                v == null ||
                    v.trim().length > 254 ||
                    !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v.trim())
                ? 'Enter a valid email address.'
                : null,
            onChanged: (v) => edit(() => p.email = v),
          ),
          const SizedBox(height: 16),
          selector('Country of residence', p.country, false),
          const SizedBox(height: 16),
          selector('Calling code', p.code, true),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: p.phone,
            decoration: InputDecoration(
              labelText: 'Phone number',
              prefixText: '${p.code} ',
              helperText: 'Enter the number without the country code.',
            ),
            keyboardType: TextInputType.phone,
            onChanged: (v) => edit(() => p.phone = v),
            validator: (_) =>
                p.phone.trim().isEmpty || !validPhone(p.international)
                ? 'Check your number and calling code.'
                : null,
          ),
        ],
      ),
    ),
  ];
  List<Widget> review() => [
    heading('Review your enquiry'),
    panel([
      line('Preferred dates', '${date(p.arrival!)} – ${date(p.departure!)}'),
      line(
        'Travellers',
        '${p.adults} adults · ${p.children} children · ${p.total} total',
      ),
      line(
        'Special requirements',
        p.notes.trim().isEmpty ? 'None' : p.notes.trim(),
      ),
      TextButton(
        onPressed: () => go(0),
        child: const Text('Edit travel details'),
      ),
    ]),
    panel([
      line('Contact', p.name.trim()),
      Text(p.email.trim()),
      Text(p.international),
      Text(p.country),
      TextButton(
        onPressed: () => go(1),
        child: const Text('Edit contact details'),
      ),
    ]),
    estimate(),
    const Text(
      'Ceylon Odyssey will review this enquiry manually. No booking, payment or accommodation is confirmed.',
    ),
    CheckboxListTile(
      contentPadding: EdgeInsets.zero,
      controlAffinity: ListTileControlAffinity.leading,
      value: agreed,
      title: const Text(
        'I agree to send these details to Ceylon Odyssey for review.',
      ),
      onChanged: (v) => setState(() => agreed = v ?? false),
    ),
  ];
  Widget receipt(Submission<TourApplication> record) {
    final d = record.request.details;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        Icon(
          Icons.check_circle_outline,
          size: 60,
          color: Theme.of(context).colorScheme.primary,
        ),
        const SizedBox(height: 12),
        heading(
          record.status == EnquiryStatus.submitted
              ? 'Application submitted'
              : 'Application already received',
        ),
        if (_test) const Text('Test submission · Firebase emulators'),
        const SizedBox(height: 20),
        panel([
          line('Reference number', d.id),
          line('Tour', record.request.packageTitle),
          line(
            'Preferred dates',
            '${date(d.arrivalDate!)} – ${date(d.departureDate!)}',
          ),
          line('Travellers', '${d.travellers}'),
          line('Status', switch (record.status) {
            EnquiryStatus.submitted => 'Submitted',
            EnquiryStatus.underReview => 'Under review',
            EnquiryStatus.approved => 'Approved',
            EnquiryStatus.rejected => 'Rejected',
            EnquiryStatus.withdrawn => 'Withdrawn',
          }),
        ]),
        const SizedBox(height: 16),
        if (record.status == EnquiryStatus.submitted)
          const Text(
            'The Ceylon Odyssey team will review your application. Keep your reference number. This is not a confirmed reservation.',
          ),
        if (issue != null) Text(issue!),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => context.go('/tours'),
          child: const Text('Back to Tours'),
        ),
        TextButton(onPressed: () => context.go('/'), child: const Text('Home')),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(packageActionsProvider(widget.tour.id));
    final theme = Theme.of(context);
    final done = confirmed;
    final titles = ['Travel', 'Contact', 'Review'];
    Widget body;
    if (loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (loadFailed) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Secure draft storage is unavailable. Check your device and try again. Existing drafts have been kept.',
              ),
              TextButton(
                onPressed: () {
                  setState(() => loading = true);
                  unawaited(restore());
                },
                child: const Text('Retry loading'),
              ),
            ],
          ),
        ),
      );
    } else if (done != null) {
      body = receipt(done);
    } else {
      final fields = switch (step) {
        0 => travel(),
        1 => contact(),
        _ => review(),
      };
      body = SingleChildScrollView(
        controller: scroll,
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: AbsorbPointer(
          absorbing: busy,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Step ${step + 1} of 3  ·  ${titles[step]}',
                style: theme.textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: (step + 1) / 3,
                borderRadius: BorderRadius.circular(6),
              ),
              const SizedBox(height: 16),
              if (step == 0)
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadii.large),
                  child: TourPackageArtwork(
                    package: p.tour,
                    destinations: ref.watch(destinationRepositoryProvider),
                    height: 132,
                  ),
                ),
              const SizedBox(height: 10),
              Text(p.tour.title, style: theme.textTheme.titleMedium),
              Text('${p.tour.durationDays} days · ${p.tour.nights} nights'),
              for (final field in fields) ...[
                const SizedBox(height: 16),
                field,
              ],
              if (_test)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text('Test environment · Firebase emulators'),
                ),
              if (issue != null)
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      issue!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy
                    ? null
                    : step < 2
                    ? advance
                    : agreed
                    ? submit
                    : null,
                child: busy
                    ? const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                          SizedBox(width: 10),
                          Text('Submitting…'),
                        ],
                      )
                    : Text(
                        step == 0
                            ? 'Continue to contact'
                            : step == 1
                            ? 'Review application'
                            : failed
                            ? 'Retry submission'
                            : 'Submit application',
                      ),
              ),
              TextButton.icon(
                onPressed: busy ? null : save,
                icon: const Icon(Icons.lock_outline, size: 16),
                label: Text(saved),
              ),
            ],
          ),
        ),
      );
    }
    return PopScope(
      canPop: !busy && (step == 0 || done != null),
      onPopInvokedWithResult: (popped, _) {
        if (!popped && !busy && step > 0) go(step - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(done == null ? 'Tour application' : 'Confirmation'),
          leading: step > 0 && done == null
              ? BackButton(onPressed: busy ? null : () => go(step - 1))
              : null,
        ),
        bottomNavigationBar: done == null ? const CatalogueNotice() : null,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}
