import 'package:flutter_test/flutter_test.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  initSemverSpotBuilders();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('read, write and remove', () async {
    var store = SemverSpotSharedPreferencesStore();
    expect(await store.read('semverspot.bucket'), isNull);
    await store.write('semverspot.bucket', '42');
    expect(await store.read('semverspot.bucket'), '42');
    // Another store on the same preferences (a restart).
    expect(
      await SemverSpotSharedPreferencesStore().read('semverspot.bucket'),
      '42',
    );
    await store.write('semverspot.bucket', null);
    expect(await store.read('semverspot.bucket'), isNull);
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
      store: SemverSpotSharedPreferencesStore(),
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
