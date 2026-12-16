import '../../../core/holiday.dart';

import 'package:country_picker/country_picker.dart';
import 'package:phone_numbers_parser/phone_numbers_parser.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/theme_preference_view_model.dart';
import '../../authentication/models/auth_account.dart';
import '../../authentication/viewmodels/auth_providers.dart';
import '../../../shared/widgets/app_state_views.dart';
import '../models/traveller_profile.dart';
import '../viewmodels/traveller_profile_view_model.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _editing = false;

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    final profileState = ref.watch(travellerProfileViewModelProvider);
    final profile = profileState.asData?.value;

    return Scaffold(
      appBar: AppBar(
        actions: const [CurrencyMenu()],
        title: const Text('Profile & settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const _ThemePreferenceCard(),
          const SizedBox(height: 20),
          const _AccountCard(),
          if (session.asData?.value case final account?) ...[
            const SizedBox(height: 12),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined),
                    title: const Text('My enquiries'),
                    subtitle: const Text(
                      'View tour applications and tailor-made requests',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.push('/profile/applications'),
                  ),
                  if (account.canAccessAdmin)
                    ListTile(
                      leading: const Icon(Icons.admin_panel_settings_outlined),
                      title: const Text('Administration'),
                      subtitle: const Text('Manage packages and enquiries'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/admin'),
                    ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (session.hasError)
            const Text(
              "Account unavailable. Reopen your profile after signing in.",
            )
          else if (session.isLoading || profileState.isLoading)
            const SizedBox(
              height: 200,
              child: AppLoadingState(message: 'Loading your local profile...'),
            )
          else if (profileState.hasError)
            SizedBox(
              height: 360,
              child: Column(
                children: [
                  Expanded(
                    child: AppErrorState(
                      title: 'Profile could not be loaded',
                      message: 'Check your device storage, try again, or clear the unreadable saved profile to create a new one.',
                      onRetry: () =>
                          ref.invalidate(travellerProfileViewModelProvider),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _confirmCorruptProfileRecovery,
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Clear saved profile and start over'),
                  ),
                ],
              ),
            )
          else if (profile == null ||
              _editing ||
              !profile.hasValidRequiredFields)
            _TravellerProfileForm(
              key: ValueKey(session.asData?.value?.uid),
              initialProfile: profile,
              onCancel: profile == null || !profile.hasValidRequiredFields
                  ? null
                  : () => setState(() => _editing = false),
              onSave: _saveProfile,
            )
          else
            _ProfileSummaryCard(
              profile: profile,
              onEdit: () => setState(() => _editing = true),
              onReset: _confirmReset,
            ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_outline,
                    color: Theme.of(context).colorScheme.secondary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'This traveller profile is stored on this device and remains separate from your Ceylon Odyssey account.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _saveProfile(TravellerProfile profile) async {
    try {
      await ref.read(travellerProfileViewModelProvider.notifier).save(profile);
      if (!mounted) return;
      setState(() => _editing = false);
      _showMessage('Profile saved on this device.');
    } catch (_) {
      if (mounted) {
        _showMessage('Profile could not be saved. Please try again.');
      }
      rethrow;
    }
  }

  Future<void> _confirmReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.delete_outline),
        title: const Text('Reset this profile?'),
        content: const Text(
          'This removes the traveller profile saved on this device. It does not delete your favourites.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Reset profile'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(travellerProfileViewModelProvider.notifier).reset();
      if (!mounted) return;
      setState(() => _editing = false);
      _showMessage('Local traveller profile reset.');
    } catch (_) {
      if (mounted) {
        _showMessage('Profile could not be reset. Please try again.');
      }
    }
  }

  Future<void> _confirmCorruptProfileRecovery() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_outlined),
        title: const Text('Clear the unreadable profile?'),
        content: const Text(
          'This removes the saved traveller profile so you can create a new one. Your favourites and appearance settings will remain.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear profile'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref
          .read(travellerProfileViewModelProvider.notifier)
          .clearUnreadableProfile();
      if (!mounted) return;
      _showMessage('Unreadable profile cleared. You can start again.');
    } catch (_) {
      if (mounted) {
        _showMessage(
          'Saved profile could not be cleared. Check device storage.',
        );
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ThemePreferenceCard extends ConsumerWidget {
  const _ThemePreferenceCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preference = ref.watch(themePreferenceViewModelProvider);
    final selected = preference.asData?.value ?? ThemeMode.system;
    final enabled = preference.hasValue;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              'Choose how Ceylon Odyssey looks on this device.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: ThemeMode.system,
                    icon: Icon(Icons.settings_suggest_outlined),
                    label: Text('System'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.light,
                    icon: Icon(Icons.light_mode_outlined),
                    label: Text('Light'),
                  ),
                  ButtonSegment(
                    value: ThemeMode.dark,
                    icon: Icon(Icons.dark_mode_outlined),
                    label: Text('Dark'),
                  ),
                ],
                selected: {selected},
                onSelectionChanged: enabled
                    ? (selection) => _setTheme(context, ref, selection.single)
                    : null,
              ),
            ),
            if (preference.hasError) ...[
              const SizedBox(height: 8),
              Text(
                'Theme preference could not be loaded. System appearance is active.',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
              TextButton.icon(
                onPressed: () =>
                    ref.invalidate(themePreferenceViewModelProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Try loading the saved preference again'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _setTheme(
    BuildContext context,
    WidgetRef ref,
    ThemeMode mode,
  ) async {
    try {
      await ref.read(themePreferenceViewModelProvider.notifier).setMode(mode);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Theme preference could not be saved.')),
      );
    }
  }
}

class _AccountCard extends ConsumerWidget {
  const _AccountCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final account = session.asData?.value;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ceylon Odyssey account',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            if (session.isLoading)
              const LinearProgressIndicator()
            else if (session.hasError)
              const Text(
                'Account status is unavailable. Local travel features are still available.',
              )
            else if (account == null) ...[
              const Text(
                'You are browsing as a guest. Tours, favourites and trip planning remain available.',
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  FilledButton(
                    onPressed: () => context.push('/login'),
                    child: const Text('Login'),
                  ),
                  OutlinedButton(
                    onPressed: () => context.push('/register'),
                    child: const Text('Create account'),
                  ),
                ],
              ),
            ] else ...[
              Text(
                account.displayName.isEmpty
                    ? 'Customer account'
                    : account.displayName,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(account.email),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(
                    account.emailVerified
                        ? Icons.verified_outlined
                        : Icons.mark_email_unread_outlined,
                    size: 18,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    account.emailVerified
                        ? 'Email verified'
                        : 'Email not verified',
                  ),
                ],
              ),
              if (!account.emailVerified)
                TextButton(
                  onPressed: () async {
                    try {
                      await ref
                          .read(authRepositoryProvider)
                          .resendVerification();
                      if (context.mounted) {
                        _notify(context, 'Verification email sent.');
                      }
                    } catch (_) {
                      if (context.mounted) {
                        _notify(
                          context,
                          'Could not send verification email. Check your connection and try again.',
                        );
                      }
                    }
                  },
                  child: const Text('Resend verification email'),
                ),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _editName(context, ref, account),
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Update name'),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      try {
                        await ref.read(authRepositoryProvider).signOut();
                      } catch (_) {
                        if (context.mounted) {
                          _notify(
                            context,
                            'Could not sign out. Please try again.',
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text('Logout'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _editName(
    BuildContext context,
    WidgetRef ref,
    AuthAccount account,
  ) async {
    final controller = TextEditingController(text: account.displayName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Update account name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.length < 2) return;
    try {
      await ref.read(authRepositoryProvider).updateDisplayName(name);
      await ref.read(authRepositoryProvider).reloadCurrentUser();
    } catch (_) {
      if (context.mounted) {
        _notify(
          context,
          'Account name could not be updated. Please try again.',
        );
      }
    }
  }
}

void _notify(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({
    required this.profile,
    required this.onEdit,
    required this.onReset,
  });

  final TravellerProfile profile;
  final VoidCallback onEdit;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 31,
                backgroundColor: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
                foregroundColor: Theme.of(context)
                    .colorScheme
                    .onSecondaryContainer,
                child: Text(
                  profile.initials,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [
                            profile.homeCountry,
                            profile.nationality,
                            profile.language,
                          ].every((s) => s.isEmpty)
                          ? 'Traveller profile'
                          : [
                              profile.homeCountry,
                              profile.nationality,
                              profile.language,
                            ].where((s) => s.isNotEmpty).join(' · '),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit profile',
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          const SizedBox(height: 20),
          _ProfileInfoRow(icon: Icons.mail_outline, value: profile.email),
          if (profile.phoneNumber.isNotEmpty) ...[
            const SizedBox(height: 12),
            _ProfileInfoRow(
              icon: Icons.phone_outlined,
              value: profile.phoneNumber,
            ),
          ],
          if (profile.introduction.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              'A little about me',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              profile.introduction,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
          const SizedBox(height: 18),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset profile'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _ProfileInfoRow extends StatelessWidget {
  const _ProfileInfoRow({required this.icon, required this.value});

  final IconData icon;
  final String value;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 20, color: Theme.of(context).colorScheme.secondary),
      const SizedBox(width: 10),
      Expanded(
        child: Text(value, style: Theme.of(context).textTheme.bodyMedium),
      ),
    ],
  );
}

class _TravellerProfileForm extends StatefulWidget {
  const _TravellerProfileForm({
    super.key,
    required this.onSave,
    this.initialProfile,
    this.onCancel,
  });

  final TravellerProfile? initialProfile;
  final Future<void> Function(TravellerProfile profile) onSave;
  final VoidCallback? onCancel;

  @override
  State<_TravellerProfileForm> createState() => _TravellerProfileFormState();
}

class _TravellerProfileFormState extends State<_TravellerProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final nationality = TextEditingController(
    text: widget.initialProfile?.nationality,
  );
  late final language = TextEditingController(
    text: widget.initialProfile?.language ?? 'English',
  );
  Country? calling;
  Widget countryField(TextEditingController ctrl, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextFormField(
      controller: ctrl,
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.public),
        suffixIcon: const Icon(Icons.expand_more),
      ),
      onTap: () => selectCountry(
        context: context,
        onSelect: (country) => ctrl.text = country.name,
      ),
    ),
  );

  late final TextEditingController _countryController;
  late final TextEditingController _introductionController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.initialProfile;
    _nameController = TextEditingController(text: profile?.fullName ?? '');
    _emailController = TextEditingController(text: profile?.email ?? '');
    _phoneController = TextEditingController(text: profile?.phoneNumber ?? '');
    if (validPhone(_phoneController.text)) {
      calling = CountryService().findByCode(
        PhoneNumber.parse(_phoneController.text).isoCode.name,
      );
    }
    _countryController = TextEditingController(
      text: profile?.homeCountry ?? '',
    );
    _introductionController = TextEditingController(
      text: profile?.introduction ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    nationality.dispose();
    language.dispose();
    _phoneController.dispose();
    _countryController.dispose();
    _introductionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.initialProfile == null
                  ? 'Create your traveller profile'
                  : !widget.initialProfile!.hasValidRequiredFields
                  ? 'Complete your traveller profile'
                  : 'Edit your profile',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 5),
            Text(
              'Add a few details to personalise your travel planning on this device.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 18),
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Full name',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (value) => (value == null || value.trim().length < 2)
                  ? 'Enter your full name.'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email address',
                prefixIcon: Icon(Icons.mail_outline),
              ),
              validator: (value) {
                final email = value?.trim() ?? '';
                return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)
                    ? null
                    : 'Enter a valid email address.';
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: 'International phone',
                hintText: '+44 7700 900123',
                prefixIcon: TextButton(
                  onPressed: () => selectCountry(
                    context: context,
                    showPhoneCode: true,
                    onSelect: (country) => setState(() {
                      calling = country;
                      _phoneController.text = '+${country.phoneCode} ';
                    }),
                  ),
                  child: Text(
                    calling == null ? '🌐 ▾' : '${calling!.flagEmoji} ▾',
                  ),
                ),
              ),
              validator: (v) => v == null || v.trim().isEmpty || validPhone(v)
                  ? null
                  : 'Enter a valid international number with + code.',
            ),
            const SizedBox(height: 14),
            countryField(_countryController, 'Country of residence'),
            countryField(nationality, 'Nationality'),
            TextFormField(
              controller: language,
              decoration: const InputDecoration(
                labelText: 'Preferred language',
                prefixIcon: Icon(Icons.translate),
              ),
            ),
            const ListTile(
              title: Text('Preferred currency'),
              trailing: CurrencyMenu(),
            ),
            TextFormField(
              controller: _introductionController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'A short travel introduction (optional)',
                alignLabelWithHint: true,
              ),
              maxLines: 3,
              maxLength: 280,
            ),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                if (widget.onCancel != null)
                  OutlinedButton(
                    onPressed: _saving ? null : widget.onCancel,
                    child: const Text('Cancel'),
                  ),
                FilledButton.icon(
                  onPressed: _saving ? null : _submit,
                  icon: _saving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_saving ? 'Saving...' : 'Save profile'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final profile = TravellerProfile(
      fullName: _nameController.text.trim(),
      email: _emailController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      nationality: nationality.text,
      language: language.text.trim(),
      homeCountry: _countryController.text.trim(),
      introduction: _introductionController.text.trim(),
    );
    setState(() => _saving = true);
    try {
      await widget.onSave(profile);
    } catch (_) {
      // The owning screen presents a storage error message.
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}

bool validPhone(String input) {
  if (!RegExp(r'^\+[1-9][0-9 ()-]+$').hasMatch(input.trim()) ||
      input.replaceAll(RegExp(r'\D'), '').length > 15) {
    return false;
  }
  try {
    return PhoneNumber.parse(input).isValid();
  } catch (_) {
    return false;
  }
}

Future<void> selectCountry({
  required BuildContext context,
  required ValueChanged<Country> onSelect,
  bool showPhoneCode = false,
}) async {
  final countries =
      CountryService()
          .getAll()
          .where((c) => c.countryCode != 'WW' && c.phoneCode.isNotEmpty)
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
  var query = '';
  final selected = await showModalBottomSheet<Country>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final matches = countries
            .where(
              (c) => '${c.name} ${c.countryCode} +${c.phoneCode}'
                  .toLowerCase()
                  .contains(query),
            )
            .toList();
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Search country or calling code',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (value) =>
                      update(() => query = value.trim().toLowerCase()),
                ),
              ),
              if (matches.isEmpty) const Text('No countries found'),
              Expanded(
                child: ListView.builder(
                  itemCount: matches.length,
                  itemBuilder: (context, index) {
                    final item = matches[index];
                    return ListTile(
                      leading: Text(item.flagEmoji),
                      title: Text(item.name),
                      trailing: showPhoneCode
                          ? Text('+${item.phoneCode}')
                          : null,
                      onTap: () => Navigator.pop(context, item),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
  if (selected != null && context.mounted) onSelect(selected);
}
