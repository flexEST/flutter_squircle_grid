import 'package:shared_preferences/shared_preferences.dart';

import 'squircle_grid_layout.dart';

/// Reads and writes the JSON layout through SharedPreferences.
class SquircleGridPreferences {
  /// Creates a store for one dashboard. Use a distinct [key] per dashboard.
  SquircleGridPreferences({
    required this.key,
    SharedPreferencesAsync? preferences,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  /// The SharedPreferences key that holds the layout JSON.
  final String key;
  final SharedPreferencesAsync _preferences;

  /// Returns the stored layout, or null when the key is absent.
  ///
  /// Throws [FormatException] when the stored JSON is invalid.
  Future<SquircleGridLayout?> load() async {
    final source = await _preferences.getString(key);
    return source == null ? null : SquircleGridLayout.fromJson(source);
  }

  /// Stores [layout] under [key].
  Future<void> save(SquircleGridLayout layout) =>
      _preferences.setString(key, layout.toJson());

  /// Removes the saved layout.
  Future<void> clear() => _preferences.remove(key);
}
