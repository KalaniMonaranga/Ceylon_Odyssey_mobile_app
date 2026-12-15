import 'package:ceylon_odyssey/core/holiday.dart';
import 'package:ceylon_odyssey/features/profile/views/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('travel dates allow today, future years and reject reversed ranges', () {
    final later = DateTime(todayLocal.year + 6);
    expect(validTravelDates(todayLocal, later), isTrue);
    expect(validTravelDates(later, todayLocal), isFalse);
    expect(
      validTravelDates(todayLocal.subtract(const Duration(days: 2)), later),
      isFalse,
    );
  });
  test('calling codes and national number lengths', () {
    expect(validPhone('+44 20 7946 0018'), isTrue);
    expect(validPhone('+1 415 555 2671'), isTrue);
    expect(validPhone('+44 1'), isFalse);
    expect(validPhone('123456789'), isFalse);
  });
  test('currency and saved tours survive a new container', () async {
    SharedPreferences.setMockInitialValues({});
    final first = ProviderContainer();
    await first.read(currencyProvider.future);
    await first.read(currencyProvider.notifier).choose('EUR');
    await first.read(savedToursProvider.notifier).toggle('demo');
    first.dispose();
    final second = ProviderContainer();
    addTearDown(second.dispose);
    expect(await second.read(currencyProvider.future), 'EUR');
    expect(await second.read(savedToursProvider.future), contains('demo'));
    expect(money(129000, 'EUR'), 'EUR 1,186.80');
    expect(convertCents(101, 'LKR'), 30300);
  });
}
