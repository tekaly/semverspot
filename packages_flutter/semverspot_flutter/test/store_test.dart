import 'package:flutter_test/flutter_test.dart';
import 'package:idb_shim/sdb/sdb.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';
import 'package:tekartik_prefs/kv_store.dart';

void main() {
  initSemverSpotBuilders();

  late SdbFactory sdbFactory;
  setUp(() {
    sdbFactory = newSdbFactoryMemory();
  });

  test('read, write and remove', () async {
    var store = SemverSpotSdbStore(sdbFactory: sdbFactory);
    expect(await store.read('semverspot.bucket'), isNull);
    await store.write('semverspot.bucket', '42');
    expect(await store.read('semverspot.bucket'), '42');
    // Another store on the same database (a restart).
    expect(
      await SemverSpotSdbStore(
        sdbFactory: sdbFactory,
      ).read('semverspot.bucket'),
      '42',
    );
    await store.write('semverspot.bucket', null);
    expect(await store.read('semverspot.bucket'), isNull);
    // Removing a missing key is not an error.
    await store.write('semverspot.bucket', null);
  });

  test('the database name', () async {
    await SemverSpotSdbStore(
      sdbFactory: sdbFactory,
      name: 'other.db',
    ).write('semverspot.bucket', '7');
    // Not in the default database.
    expect(
      await SemverSpotSdbStore(
        sdbFactory: sdbFactory,
      ).read('semverspot.bucket'),
      isNull,
    );
    expect(
      await SemverSpotSdbStore(
        sdbFactory: sdbFactory,
        name: 'other.db',
      ).read('semverspot.bucket'),
      '7',
    );
  });

  test('clear and close', () async {
    var store = SemverSpotSdbStore(sdbFactory: sdbFactory);
    expect(store.name, semverSpotSdbStoreDefaultName);
    // Closing a store never opened is fine.
    await store.close();
    await store.write('semverspot.bucket', '42');
    await store.write('semverspot.skipped', '1.1.0');
    // Closed then opened again at the next read.
    await store.close();
    expect(await store.read('semverspot.bucket'), '42');
    await store.clear();
    expect(await store.read('semverspot.bucket'), isNull);
    expect(await store.read('semverspot.skipped'), isNull);
    // Usable after a clear.
    await store.write('semverspot.bucket', '7');
    expect(
      await SemverSpotSdbStore(
        sdbFactory: sdbFactory,
      ).read('semverspot.bucket'),
      '7',
    );
    await store.close();
  });

  test('on any KvStore', () async {
    var values = <String, String>{};
    var store = SemverSpotKvStore(
      KvStore(
        getString: (key) async => values[key],
        setString: (key, value) async {
          if (value == null) {
            values.remove(key);
          } else {
            values[key] = value;
          }
        },
      ),
    );
    await store.write('semverspot.bucket', '3');
    expect(values, {'semverspot.bucket': '3'});
    expect(await store.read('semverspot.bucket'), '3');
    await store.write('semverspot.bucket', null);
    expect(values, isEmpty);
  });

  test('a client keeps its verdict and bucket across starts', () async {
    var scenario = semverSpotScenario('required')!;
    SemverSpotClient newClient({bool down = false}) => SemverSpotClient(
      info: const SemverSpotInfo(version: '1.0.0', platform: 'android'),
      fetcher: SemverSpotSimulatedFetcher(
        project: () => scenario.project,
        now: () => semverSpotScenarioNow,
        down: down,
      ),
      store: SemverSpotSdbStore(sdbFactory: sdbFactory),
      clock: () => semverSpotScenarioNow,
    );
    var first = newClient();
    var bucket = await first.bucket();
    expect((await first.check()).status, SemverSpotStatus.required);

    var second = newClient(down: true);
    expect(await second.bucket(), bucket);
    var check = await second.check();
    expect(check.fromCache, isTrue);
    expect(check.status, SemverSpotStatus.required);
  });
}
