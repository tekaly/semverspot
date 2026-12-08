/// The values of a client kept on the device: a `KvStore` (tekartik_prefs),
/// by default in an sdb database (idb_shim).
library;

import 'package:idb_shim/sdb/sdb.dart';
import 'package:semverspot/semverspot.dart';
import 'package:tekartik_prefs_sdb/prefs_light.dart';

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
/// as [sdbFactory] does).
///
/// The app gives its own factory, already scoped to it (`getSdbFactory` of
/// tekartik_app_flutter_idb, or a factory's `sandbox(path:)`), so that the
/// database sits with the app's other data. The database opens at the first
/// read or write.
class SemverSpotSdbStore extends SemverSpotKvStore {
  /// A store in the database [name] of [sdbFactory]
  /// ([semverSpotSdbStoreDefaultName] when null).
  SemverSpotSdbStore({required SdbFactory sdbFactory, String? name})
    : super(
        getPrefsLightSdb(
          sdbFactory,
          name: name ?? semverSpotSdbStoreDefaultName,
        ).kvStore,
      );
}
