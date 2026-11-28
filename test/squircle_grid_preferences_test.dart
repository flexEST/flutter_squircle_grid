import 'package:flutter_squircle_grid/flutter_squircle_grid.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('saves, restores, and clears a layout by dashboard key', () async {
    final dashboard = SquircleGridPreferences(key: 'dashboard');
    final second = SquircleGridPreferences(key: 'second');

    expect(await dashboard.load(), isNull);
    await dashboard.save(SquircleGridLayout(['b', 'a']));
    await second.save(SquircleGridLayout(['d', 'c']));

    final reopened = SquircleGridPreferences(key: 'dashboard');
    expect((await reopened.load())?.itemIds, ['b', 'a']);
    await reopened.clear();
    expect(await dashboard.load(), isNull);
    expect((await second.load())?.itemIds, ['d', 'c']);
  });

  test('surfaces malformed saved layouts as a format error', () async {
    final preferences = SharedPreferencesAsync();
    await preferences.setString('dashboard', 'broken data');
    final dashboard = SquircleGridPreferences(
      key: 'dashboard',
      preferences: preferences,
    );
    await expectLater(dashboard.load(), throwsFormatException);
  });
}
