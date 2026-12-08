/// The values of a client kept on the device: a `KvStore` (tekartik_prefs),
/// by default in an sdb database (idb_shim).
library;

import 'package:idb_shim/sdb/sdb.dart';
import 'package:semverspot/semverspot.dart';
import 'package:tekartik_prefs_sdb/prefs_async.dart';

/// The name of the database of a [SemverSpotSdbStore] when none is given.
const semverSpotSdbStoreDefaultName = 'semverspot.db';

/// A [SemverSpotStore] on a [KvStore]: each value is a string under its key,
/// a null value removes the key.
class SemverSpotKvStore implements SemverSpotStore {
  /// Where the values are kept.
  final KvStore kvStore;

  /// A store keeping its values in [kvStore].
  SemverSpotKvStore(this.kvStore);

  @override
  Future<String?> read(String key) => kvStore.getString(key);

  @override
  Future<void> write(String key, String? value) =>
      kvStore.setString(key, value);
}

/// A [SemverSpotStore] in an sdb database: the last verdict, the bucket and
/// the snoozes survive a restart (indexed_db on the web, a file elsewhere,
/// as the factory does).
///
/// The app gives its own factory, already scoped to it (`getSdbFactory` of
/// tekartik_app_flutter_idb, or a factory's `sandbox(path:)`), so that the
/// database sits with the app's other data. The database opens at the first
/// read or write.
class SemverSpotSdbStore extends SemverSpotKvStore {
  final _SemverSpotSdbPrefs _prefs;

  SemverSpotSdbStore._(this._prefs) : super(_prefs.kvStore);

  /// A store in the database [name] of [sdbFactory]
  /// ([semverSpotSdbStoreDefaultName] when null).
  factory SemverSpotSdbStore({required SdbFactory sdbFactory, String? name}) =>
      SemverSpotSdbStore._(
        _SemverSpotSdbPrefs(
          getPrefsAsyncFactorySdb(sdbFactory),
          name ?? semverSpotSdbStoreDefaultName,
        ),
      );

  /// The name of the database.
  String get name => _prefs.name;

  /// Forgets every value (as a fresh install): the bucket, the cached
  /// verdicts, the snoozes and the skipped version.
  Future<void> clear() => _prefs.clear();

  /// Closes the database; the next read or write opens it again.
  Future<void> close() => _prefs.close();
}

/// The prefs of a [SemverSpotSdbStore], opened at the first use.
class _SemverSpotSdbPrefs {
  final PrefsAsyncFactory factory;
  final String name;

  /// Kept once opened (no completed future kept, see [_open]).
  PrefsAsync? _prefs;

  /// Only while the prefs are opening.
  Future<PrefsAsync>? _opening;

  _SemverSpotSdbPrefs(this.factory, this.name);

  Future<PrefsAsync> _open() async {
    var prefs = _prefs;
    if (prefs != null) {
      return prefs;
    }
    var opening = _opening ??= factory.openPreferences(name);
    try {
      return _prefs = await opening;
    } finally {
      if (identical(_opening, opening)) {
        _opening = null;
      }
    }
  }

  late final kvStore = KvStore(
    getString: (key) async => (await _open()).getString(key),
    setString: (key, value) async =>
        (await _open()).kvStore.setString(key, value),
  );

  Future<void> clear() async => (await _open()).clear();

  Future<void> close() async {
    var opening = _opening;
    if (opening != null) {
      await opening;
    }
    var prefs = _prefs;
    _prefs = null;
    await prefs?.close();
  }
}
