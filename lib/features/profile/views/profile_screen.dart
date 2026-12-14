import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/theme_preference_view_model.dart';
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
    final profileState = ref.watch(travellerProfileViewModelProvider);
    final profile = profileState.asData?.value;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          const _ThemePreferenceCard(),
          const SizedBox(height: 20),
          if (profileState.isLoading)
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
                      'This profile is stored on this device. Ceylon Odyssey does not use account sign-in or cloud profile sync yet.',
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
                      profile.homeCountry.isEmpty
                          ? 'Traveller profile'
                          : profile.homeCountry,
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
              decoration: const InputDecoration(
                labelText: 'Phone number (optional)',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
              validator: (value) {
                final phone = value?.trim() ?? '';
                if (phone.isEmpty) return null;
                if (!RegExp(r'^[+0-9 ()-]{7,20}$').hasMatch(phone)) {
                  return 'Enter a valid phone number.';
                }
                final digits = phone.replaceAll(RegExp(r'\D'), '').length;
                return digits >= 7
                    ? null
                    : 'Enter at least 7 digits in the phone number.';
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _countryController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Home country (optional)',
                prefixIcon: Icon(Icons.public_outlined),
              ),
              maxLength: 80,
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
