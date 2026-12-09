import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:semverspot/semverspot.dart';
import 'package:test/test.dart';

/// The client of [scenario] on the simulated service.
({SemverSpotClient client, SemverSpotSimulatedFetcher fetcher}) scenarioClient(
  SemverSpotScenario scenario, {
  SemverSpotStore? store,
}) {
  var fetcher = SemverSpotSimulatedFetcher(
    project: () => scenario.project,
    now: () => semverSpotScenarioNow,
  );
  var client = SemverSpotClient(
    info: SemverSpotInfo(
      version: scenario.version,
      platform: scenario.platform,
      source: scenario.source,
      channel: scenario.channel,
      os: scenario.os,
      arch: scenario.arch,
    ),
    fetcher: fetcher,
    store: store,
    clock: () => semverSpotScenarioNow,
  );
  return (client: client, fetcher: fetcher);
}

void main() {
  initSemverSpotBuilders();

  group('scenarios (what the user sees)', () {
    for (var scenario in semverSpotScenarios) {
      test(scenario.id, () async {
        var (:client, :fetcher) = scenarioClient(scenario);
        if (scenario.bucket != null) {
          await client.setBucket(scenario.bucket!);
        }
        if (scenario.cachedFirst) {
          await client.check();
        }
        fetcher.down = scenario.networkDown;
        var check = await client.check();
        expect(check.status, scenario.expectedStatus);
        expect(check.verdict.reason.v, scenario.expectedReason);
        expect(
          await client.promptFor(check.verdict, isWeb: scenario.isWeb),
          scenario.expectedPrompt,
        );
        expect(check.fromCache, scenario.networkDown && scenario.cachedFirst);
      });
    }
  });

  test('snooze and skip an available update', () async {
    var now = semverSpotScenarioNow;
    var clock = now;
    var scenario = semverSpotScenario('available')!;
    var fetcher = SemverSpotSimulatedFetcher(project: () => scenario.project);
    var client = SemverSpotClient(
      info: const SemverSpotInfo(version: '1.0.0', platform: 'android'),
      fetcher: fetcher,
      clock: () => clock,
    );
    var verdict = (await client.check()).verdict;
    expect(await client.promptFor(verdict), SemverSpotPrompt.dialog);
    await client.snooze(verdict);
    expect(await client.promptFor(verdict), SemverSpotPrompt.none);
    clock = now.add(const Duration(days: 4));
    expect(await client.promptFor(verdict), SemverSpotPrompt.dialog);
    await client.skip(verdict);
    expect(await client.promptFor(verdict), SemverSpotPrompt.none);
    await client.reset();
    expect(await client.promptFor(verdict), SemverSpotPrompt.dialog);
  });

  test('recommended is snoozed until the next start only', () async {
    var scenario = semverSpotScenario('recommended')!;
    var store = SemverSpotMemoryStore();
    var (:client, fetcher: _) = scenarioClient(scenario, store: store);
    var verdict = (await client.check()).verdict;
    await client.snooze(verdict);
    expect(await client.promptFor(verdict), SemverSpotPrompt.none);
    var (client: restarted, fetcher: _) = scenarioClient(
      scenario,
      store: store,
    );
    expect(await restarted.promptFor(verdict), SemverSpotPrompt.dialog);
  });

  test('opt in: nothing asked until turned on', () async {
    var scenario = semverSpotScenario('available')!;
    var fetcher = SemverSpotSimulatedFetcher(project: () => scenario.project);
    var client = SemverSpotClient(
      info: const SemverSpotInfo(version: '1.0.0', platform: 'android'),
      fetcher: fetcher,
      optIn: true,
    );
    var check = await client.check();
    expect(check.disabled, isTrue);
    expect(check.status, SemverSpotStatus.ok);
    expect(fetcher.questions, isEmpty);
    await client.setEnabled(true);
    check = await client.check();
    expect(check.status, SemverSpotStatus.available);
    expect(fetcher.questions, hasLength(1));
  });

  test('cache and due', () async {
    var clock = semverSpotScenarioNow;
    var scenario = semverSpotScenario('available')!;
    var client = SemverSpotClient(
      info: const SemverSpotInfo(version: '1.0.0+3', platform: 'android'),
      fetcher: SemverSpotSimulatedFetcher(project: () => scenario.project),
      clock: () => clock,
    );
    expect(await client.isDue(), isTrue);
    expect(await client.checkCached(), isNull);
    await client.check();
    expect(await client.isDue(), isFalse);
    expect((await client.checkCached())!.status, SemverSpotStatus.available);
    clock = clock.add(const Duration(hours: 7));
    expect(await client.isDue(), isTrue);
    expect(client.question.build.v, 3);
    expect(client.question.version.v, '1.0.0');
  });

  test('a timeout fails open', () async {
    var scenario = semverSpotScenario('required')!;
    var client = SemverSpotClient(
      info: const SemverSpotInfo(version: '1.0.0', platform: 'android'),
      fetcher: SemverSpotSimulatedFetcher(
        project: () => scenario.project,
        latency: const Duration(milliseconds: 200),
      ),
      timeout: const Duration(milliseconds: 20),
    );
    var check = await client.check();
    expect(check.status, SemverSpotStatus.ok);
    expect(check.error, isNotNull);
  });

  group('http', () {
    test('direct get with the app key', () async {
      late http.Request seen;
      var mock = MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({'status': 'available', 'ttl': 60}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      var client = SemverSpotClient(
        appKey: '${semverSpotAppKeyPrefix}abc',
        info: const SemverSpotInfo(
          version: '1.0.20+55',
          platform: 'android',
          source: 'play',
          lang: 'fr',
        ),
        fetcher: SemverSpotHttpFetcher(
          apiUrl: 'https://api.example.com/base/',
          client: mock,
        ),
      );
      var check = await client.check();
      expect(check.status, SemverSpotStatus.available);
      expect(seen.url.path, '/base/v1/check');
      expect(seen.url.queryParameters, {
        'key': 'ssp_app_abc',
        'version': '1.0.20',
        'build': '55',
        'platform': 'android',
        'source': 'play',
        'lang': 'fr',
        'sdk': 'dart-$semverSpotClientVersion',
      });
      expect(seen.headers.containsKey('authorization'), isFalse);
    });

    test('a check the user asked for has a new url (fresh)', () async {
      var urls = <Uri>[];
      var mock = MockClient((request) async {
        urls.add(request.url);
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      });
      var clock = semverSpotScenarioNow;
      var client = SemverSpotClient(
        appKey: '${semverSpotAppKeyPrefix}abc',
        info: const SemverSpotInfo(version: '1.0.0', platform: 'web'),
        fetcher: SemverSpotHttpFetcher(client: mock),
        clock: () => clock,
      );
      await client.check();
      expect(urls.last.queryParameters.containsKey('fresh'), isFalse);
      await client.check(fresh: true);
      expect(
        urls.last.queryParameters['fresh'],
        '${clock.millisecondsSinceEpoch}',
      );
      clock = clock.add(const Duration(seconds: 1));
      await client.check(fresh: true);
      expect(urls.toSet(), hasLength(3));
      await client.check();
      expect(urls.last, urls.first);
    });

    test('an error answer is an exception, the app runs', () async {
      var mock = MockClient(
        (request) async => http.Response(
          jsonEncode({'error': 'unknown_key', 'message': 'Unknown key'}),
          404,
        ),
      );
      var fetcher = SemverSpotHttpFetcher(client: mock);
      await expectLater(
        fetcher.check(SemverSpotQuestion()..version.v = '1.0.0'),
        throwsA(
          isA<SemverSpotException>()
              .having((e) => e.statusCode, 'status', 404)
              .having((e) => e.error, 'error', 'unknown_key'),
        ),
      );
      var client = SemverSpotClient(
        info: const SemverSpotInfo(version: '1.0.0', platform: 'web'),
        fetcher: fetcher,
      );
      expect((await client.check()).status, SemverSpotStatus.ok);
    });

    test('server client: header, no key in the query, 5 minutes', () async {
      var calls = <http.Request>[];
      var mock = MockClient((request) async {
        calls.add(request);
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      });
      var clock = semverSpotScenarioNow;
      var server = SemverSpotServerClient(
        serverKey: '${semverSpotServerKeyPrefix}secret',
        client: mock,
        clock: () => clock,
      );
      var question = SemverSpotQuestion()
        ..key.v = 'ignored'
        ..version.v = '1.0.0'
        ..platform.v = 'android';
      await server.check(question);
      await server.check(question);
      expect(calls, hasLength(1));
      expect(calls.single.headers['authorization'], 'Bearer ssp_server_secret');
      expect(calls.single.url.queryParameters.containsKey('key'), isFalse);
      await server.check(
        SemverSpotQuestion()
          ..version.v = '1.0.0'
          ..platform.v = 'android'
          ..fresh.v = 1,
      );
      expect(calls, hasLength(2), reason: 'fresh: past the 5 minutes');
      clock = clock.add(const Duration(minutes: 6));
      await server.check(question);
      expect(calls, hasLength(3));
    });

    test('publish client', () async {
      late http.Request seen;
      var mock = MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({'track': 'web', 'version': '1.0.24+63', 'live': true}),
          200,
        );
      });
      var publisher = SemverSpotPublishClient(
        publishKey: '${semverSpotPublishKeyPrefix}secret',
        apiUrl: 'https://api.example.com',
        client: mock,
      );
      var result = await publisher.publish(
        SemverSpotPublishRequest()
          ..track.v = 'web'
          ..version.v = '1.0.24'
          ..build.v = 63,
      );
      expect(result.live.v, isTrue);
      expect(seen.method, 'POST');
      expect(seen.url.path, semverSpotPublishPath);
      expect(seen.headers['authorization'], 'Bearer ssp_publish_secret');
      expect(jsonDecode(seen.body), {
        'track': 'web',
        'version': '1.0.24',
        'build': 63,
      });
    });
  });
}
