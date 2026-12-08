/// The values of a client kept on the device with `shared_preferences`.
library;

import 'package:semverspot/semverspot.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A [SemverSpotStore] on `shared_preferences`: the last verdict, the
/// bucket and the snoozes survive a restart (local storage on the web).
class SemverSpotSharedPreferencesStore implements SemverSpotStore {
  final SharedPreferencesAsync _preferences;

  /// A store on [preferences] (a new `SharedPreferencesAsync` when null).
  SemverSpotSharedPreferencesStore({SharedPreferencesAsync? preferences})
    : _preferences = preferences ?? SharedPreferencesAsync();

  @override
  Future<String?> read(String key) => _preferences.getString(key);

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      await _preferences.remove(key);
    } else {
      await _preferences.setString(key, value);
    }
  }
}
