import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

// Static demonstration rates in hundredths of a currency unit per USD.
const rates = {
  'USD': 100,
  'LKR': 30000,
  'EUR': 92,
  'GBP': 78,
  'AUD': 152,
  'CAD': 137,
  'INR': 8400,
  'SGD': 135,
  'AED': 367,
  'CHF': 89,
};
int convertCents(int cents, String code) =>
    ((BigInt.from(cents) * BigInt.from(rates[code]!) + BigInt.from(50)) ~/
            BigInt.from(100))
        .toInt();
String money(int cents, String code) {
  final minor = convertCents(cents, code);
  return '$code ${NumberFormat('#,##0', 'en').format(minor ~/ 100)}.${(minor % 100).toString().padLeft(2, '0')}';
}

final currencyProvider = AsyncNotifierProvider<Currency, String>(Currency.new);

class Currency extends AsyncNotifier<String> {
  @override
  Future<String> build() async {
    final code = (await SharedPreferences.getInstance()).getString(
      'displayCurrency',
    );
    return rates.containsKey(code) ? code! : 'USD';
  }

  Future<void> choose(String code) async {
    if (!rates.containsKey(code)) return;
    if (!await (await SharedPreferences.getInstance()).setString(
      'displayCurrency',
      code,
    )) {
      throw StateError('Currency could not be saved');
    }
    if (ref.mounted) state = AsyncData(code);
  }
}

String currency(WidgetRef ref) => ref.watch(currencyProvider).value ?? 'USD';

class CurrencyMenu extends ConsumerWidget {
  const CurrencyMenu({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = currency(ref);
    return TextButton.icon(
      icon: const Icon(Icons.language, size: 19),
      label: Text('$code ▾'),
      onPressed: () async {
        final next = await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          builder: (context) => SafeArea(
            child: ListView(
              shrinkWrap: true,
              children: [
                ListTile(
                  title: Text(
                    'Display currency',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  subtitle: const Text('Demo exchange rates · 1 USD equals'),
                ),
                for (final entry in rates.entries)
                  ListTile(
                    selected: code == entry.key,
                    title: Text(entry.key),
                    trailing: Text(money(100, entry.key)),
                    leading: Icon(
                      code == entry.key
                          ? Icons.check_circle
                          : Icons.circle_outlined,
                    ),
                    onTap: () => Navigator.pop(context, entry.key),
                  ),
              ],
            ),
          ),
        );
        if (context.mounted && next != null) {
          try {
            await ref.read(currencyProvider.notifier).choose(next);
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Could not save currency.')),
              );
            }
          }
        }
      },
    );
  }
}

final savedToursProvider = AsyncNotifierProvider<SavedTours, Set<String>>(
  SavedTours.new,
);

class SavedTours extends AsyncNotifier<Set<String>> {
  @override
  Future<Set<String>> build() async =>
      (await SharedPreferences.getInstance())
          .getStringList('savedTours')
          ?.toSet() ??
      {};
  Future<void> toggle(String id) async {
    final ids = {...await future};
    if (!ids.add(id)) ids.remove(id);
    if (!await (await SharedPreferences.getInstance()).setStringList(
      'savedTours',
      ids.toList(),
    )) {
      throw StateError('Save failed');
    }
    if (ref.mounted) state = AsyncData(ids);
  }
}

class SaveTour extends ConsumerWidget {
  const SaveTour(this.id, {super.key});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(savedToursProvider).value?.contains(id) ?? false;
    return IconButton.filledTonal(
      tooltip: saved ? 'Remove saved tour' : 'Save tour',
      icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
      onPressed: () async {
        try {
          await ref.read(savedToursProvider.notifier).toggle(id);
        } catch (_) {
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not update saved tours.')),
            );
          }
        }
      },
    );
  }
}

DateTime get todayLocal => DateUtils.dateOnly(DateTime.now());
DateTime get planningLimit => DateTime(todayLocal.year + 10, 12, 31);
bool validTravelDates(DateTime start, DateTime end) =>
    !DateUtils.dateOnly(start).isBefore(todayLocal) &&
    !DateUtils.dateOnly(end).isBefore(DateUtils.dateOnly(start));
