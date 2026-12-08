import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:idb_shim/sdb/sdb.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';
import 'package:semverspot_flutter_example/src/demo_controller.dart';
import 'package:semverspot_flutter_example/src/demo_page.dart';

final _dialog = find.byKey(const ValueKey('semverspot_dialog'));
final _page = find.byKey(const ValueKey('semverspot_required_page'));
final _banner = find.byKey(const ValueKey('semverspot_banner'));
final _store = find.byKey(const ValueKey('demo_store'));

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// The demo of [query] (`?scenario=required`) in a window of [size].
Future<({DemoController demo, List<Uri> uris})> pumpDemo(
  WidgetTester tester,
  String query, {
  Size size = const Size(1600, 1200),
  http.Client? liveClient,
  bool liveAllowed = true,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  var uris = <Uri>[];
  var demo = DemoController.fromUri(
    Uri.parse('https://demo.example/$query'),
    onUri: uris.add,
    random: Random(1),
    liveClient: liveClient,
    liveAllowed: liveAllowed,
  );
  addTearDown(demo.dispose);
  await tester.pumpWidget(DemoApp(demo: demo));
  await demo.init();
  await settle(tester);
  return (demo: demo, uris: uris);
}

void main() {
  initSemverSpotBuilders();

  group('url', () {
    test('defaults: available, Android, Google Play', () {
      var demo = DemoController.fromUri(Uri.parse('https://x.example/'));
      expect(demo.scenarioId, 'available');
      expect(demo.version, '1.0.0');
      expect(demo.platform, 'android');
      expect(demo.source, 'play');
      expect(demo.lang, 'en');
    });

    test('the params override the scenario', () {
      var demo = DemoController.fromUri(
        Uri.parse(
          'https://x.example/?scenario=os-too-old&v=1.0.5&os=13&l=fr'
          '&theme=dark&net=slow',
        ),
      );
      expect(demo.scenarioId, 'os-too-old');
      expect(demo.version, '1.0.5');
      expect(demo.os, '13');
      expect(demo.lang, 'fr');
      expect(demo.themeMode, ThemeMode.dark);
      expect(demo.network, DemoNetwork.slow);
      var uri = demo.toUri();
      expect(uri.queryParameters['v'], '1.0.5');
      expect(uri.queryParameters['os'], '13');
      expect(uri.queryParameters['net'], 'slow');
      expect(uri.queryParameters.containsKey('rules'), isFalse);
    });

    test('custom rules go in the link and come back', () async {
      var demo = DemoController.fromUri(Uri.parse('https://x.example/'));
      await demo.init();
      await demo.editTrack(0, (track) => track.minimum.v = '1.1.0');
      var uri = demo.toUri();
      expect(uri.queryParameters['rules'], isNotNull);
      var again = DemoController.fromUri(uri);
      expect(again.customRules, isTrue);
      expect(again.project.tracks.v!.first.minimum.v, '1.1.0');
      demo.dispose();
    });
  });

  test(
    'the device in an sdb database, emptied at each fresh install',
    () async {
      var sdbFactory = newSdbFactoryMemory();
      var demo = DemoController.fromUri(
        Uri.parse('https://x.example/?scenario=required'),
        random: Random(1),
        sdbFactory: sdbFactory,
      );
      expect(demo.store, isA<SemverSpotSdbStore>());
      await demo.init();
      // The same database, as the app would open it again.
      var database = SemverSpotSdbStore(sdbFactory: sdbFactory);
      expect(await database.read('semverspot.bucket'), '${demo.bucket}');
      await database.write('semverspot.skipped', '1.1.0');
      await demo.resetDevice();
      expect(await database.read('semverspot.skipped'), isNull);
      // The new install drew its bucket again.
      expect(await database.read('semverspot.bucket'), '${demo.bucket}');
      await database.close();
      demo.dispose();
    },
  );

  testWidgets('available: the dialog, the store, then 1.1.0 is up to date', (
    tester,
  ) async {
    var (:demo, :uris) = await pumpDemo(tester, '?scenario=available');
    expect(_dialog, findsOneWidget);
    expect(find.text('Update available'), findsWidgets);
    expect(find.byKey(const ValueKey('demo_shown')), findsOneWidget);
    expect(find.text('Shown: a dialog'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('semverspot_update')));
    await settle(tester);
    expect(_store, findsOneWidget);
    expect(find.text('Demo Store'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('demo_store_install')));
    await settle(tester);
    expect(demo.version, '1.1.0');
    expect(uris.last.queryParameters['v'], '1.1.0');
    expect(_store, findsNothing);
    expect(_dialog, findsNothing);
    expect(find.text('Version 1.1.0'), findsOneWidget);
    expect(find.text('up to date'), findsWidgets);
  });

  testWidgets('Later, restart: no dialog; reset device: the dialog again', (
    tester,
  ) async {
    await pumpDemo(tester, '?scenario=available');
    await tester.tap(find.byKey(const ValueKey('semverspot_later')));
    await settle(tester);
    expect(_dialog, findsNothing);
    await tester.tap(find.byKey(const ValueKey('demo_restart')));
    await settle(tester);
    expect(_dialog, findsNothing);
    await tester.tap(find.byKey(const ValueKey('demo_reset')));
    await settle(tester);
    expect(_dialog, findsOneWidget);
  });

  testWidgets('a scenario chip: required, the blocking page', (tester) async {
    await pumpDemo(tester, '?scenario=up-to-date');
    expect(_dialog, findsNothing);
    await tester.tap(find.byKey(const ValueKey('demo_scenario_required')));
    await settle(tester);
    expect(_page, findsOneWidget);
    expect(find.text('Update required'), findsWidgets);
  });

  testWidgets('web: the reload banner goes to the new version', (tester) async {
    var (:demo, uris: _) = await pumpDemo(tester, '?scenario=web-reload');
    expect(_banner, findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('semverspot_update')));
    await settle(tester);
    expect(demo.version, '1.0.1');
    expect(_banner, findsNothing);
  });

  testWidgets('Windows: Download for Windows (ARM64), the download page', (
    tester,
  ) async {
    await pumpDemo(tester, '?scenario=desktop-download');
    expect(find.text('Download for Windows (ARM64)'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('semverspot_update')));
    await settle(tester);
    expect(_store, findsOneWidget);
    expect(find.text('demo-app-arm64-setup.exe'), findsOneWidget);
  });

  testWidgets('service down: the app runs, no answer in the exchange', (
    tester,
  ) async {
    await pumpDemo(tester, '?scenario=service-down');
    expect(_page, findsNothing);
    expect(_dialog, findsNothing);
    expect(find.byKey(const ValueKey('demo_no_answer')), findsOneWidget);
  });

  testWidgets('through the backend: the server track answers', (tester) async {
    var (:demo, uris: _) = await pumpDemo(tester, '?scenario=server-track');
    expect(_dialog, findsNothing);
    await tester.tap(find.text('Through your backend (server key)'));
    await settle(tester);
    expect(demo.throughBackend, isTrue);
    expect(_dialog, findsOneWidget);
    expect(find.text('New version 1.1.0-rc1'), findsOneWidget);
  });

  group('live', () {
    /// A fake api answering as the rules of the scenario [scenarioId]
    /// would, recording each request.
    ({MockClient client, List<http.Request> requests}) fakeApi(
      String scenarioId,
    ) {
      var scenario = semverSpotScenario(scenarioId)!;
      var engine = SemverSpotSimulatedFetcher(
        project: () => scenario.project,
        now: () => semverSpotScenarioNow,
        serverAccess: true,
      );
      var requests = <http.Request>[];
      var client = MockClient((request) async {
        requests.add(request);
        var query = request.url.queryParameters;
        var info = SemverSpotInfo(
          version:
              query['version']! +
              (query['build'] == null ? '' : '+${query['build']}'),
          platform: query['platform'],
          source: query['source'],
        );
        var answer = request.url.path.endsWith(semverSpotLatestPath)
            ? (await engine.latest(
                SemverSpotLookupQuestion()..platform.v = query['platform'],
              )).toMap()
            : (await engine.check(info.toQuestion())).toMap();
        return http.Response(
          jsonEncode(answer),
          200,
          headers: {'content-type': 'application/json'},
        );
      });
      return (client: client, requests: requests);
    }

    test('the api and the app key in the link, never the server key', () {
      var demo = DemoController.fromUri(
        Uri.parse(
          'https://x.example/?api=https://api.example.com&key=ssp_app_live'
          '&v=2.0.0&p=ios',
        ),
      );
      expect(demo.live, isTrue);
      expect(demo.liveAppKey, 'ssp_app_live');
      expect(demo.source, 'appstore');
      demo.liveServerKey = 'ssp_server_secret';
      var uri = demo.toUri();
      expect(uri.queryParameters['api'], 'https://api.example.com');
      expect(uri.queryParameters['key'], 'ssp_app_live');
      expect(uri.queryParameters.containsKey('scenario'), isFalse);
      expect(uri.toString(), isNot(contains('ssp_server_secret')));
    });

    test('the demo build: the api of the link ignored, never live', () async {
      var demo = DemoController.fromUri(
        Uri.parse(
          'https://x.example/?api=https://api.example.com&key=ssp_app_live',
        ),
        liveAllowed: false,
      );
      expect(demo.live, isFalse);
      expect(demo.toUri().queryParameters.containsKey('api'), isFalse);
      await demo.init();
      await demo.goLive(apiUrl: 'https://api.example.com', appKey: 'k');
      expect(demo.live, isFalse);
      demo.dispose();
    });

    testWidgets('the demo build: no live card, no request to the api', (
      tester,
    ) async {
      var api = fakeApi('required');
      var (:demo, uris: _) = await pumpDemo(
        tester,
        '?api=https://api.example.com&key=ssp_app_live&scenario=required',
        liveClient: api.client,
        liveAllowed: false,
      );
      expect(find.byKey(const ValueKey('demo_live')), findsNothing);
      expect(demo.live, isFalse);
      // The simulated server answered: the blocking page of the scenario.
      expect(_page, findsOneWidget);
      expect(api.requests, isEmpty);
    });

    testWidgets('a real api: its answer, the version changed, back', (
      tester,
    ) async {
      var api = fakeApi('required');
      var scenario = semverSpotScenario('required')!;
      var (:demo, :uris) = await pumpDemo(
        tester,
        '?scenario=up-to-date',
        liveClient: api.client,
      );
      expect(demo.live, isFalse);
      expect(api.requests, isEmpty);

      // The live card: the api and the app key, then Ask this api.
      await tester.enterText(
        find.byKey(const ValueKey('demo_live_api')),
        'https://api.example.com/',
      );
      await tester.enterText(
        find.byKey(const ValueKey('demo_live_app_key')),
        'ssp_app_live',
      );
      await tester.tap(find.byKey(const ValueKey('demo_live_go')));
      await settle(tester);
      expect(demo.live, isTrue);
      expect(uris.last.queryParameters['key'], 'ssp_app_live');
      var check = api.requests.firstWhere(
        (request) => request.url.path == semverSpotCheckPath,
      );
      expect(check.url.host, 'api.example.com');
      expect(check.url.queryParameters[semverSpotKeyParam], 'ssp_app_live');
      expect(
        api.requests.where((r) => r.url.path == semverSpotLatestPath),
        isNotEmpty,
      );
      // The exchange shows the real url, ready to copy.
      expect(
        find.textContaining('https://api.example.com$semverSpotCheckPath?'),
        findsWidgets,
      );

      // The device of the scenario: its version must update.
      await demo.editDevice(version: scenario.version);
      await demo.editDevice(source: scenario.source ?? '');
      await settle(tester);
      expect(api.requests.last.url.queryParameters['version'], isNotEmpty);
      expect(_page, findsOneWidget);

      // Back to the simulated server: no more requests.
      var count = api.requests.length;
      await tester.tap(find.byKey(const ValueKey('demo_live_off')));
      await settle(tester);
      expect(demo.live, isFalse);
      expect(api.requests, hasLength(count));
    });

    testWidgets('through the backend: the server key in a header', (
      tester,
    ) async {
      var api = fakeApi('server-track');
      var (:demo, uris: _) = await pumpDemo(
        tester,
        '?api=https://api.example.com&key=ssp_app_live&backend=1',
        liveClient: api.client,
      );
      await tester.enterText(
        find.byKey(const ValueKey('demo_live_server_key')),
        'ssp_server_secret',
      );
      await tester.tap(find.byKey(const ValueKey('demo_live_go')));
      await settle(tester);
      expect(demo.liveServerKey, 'ssp_server_secret');
      var check = api.requests.lastWhere(
        (request) => request.url.path == semverSpotCheckPath,
      );
      expect(check.headers['authorization'], 'Bearer ssp_server_secret');
      expect(
        check.url.queryParameters.containsKey(semverSpotKeyParam),
        isFalse,
      );
    });
  });

  testWidgets('French, dark, narrow: the tabs, the app first', (tester) async {
    await pumpDemo(
      tester,
      '?scenario=available&l=fr&theme=dark',
      size: const Size(420, 900),
    );
    expect(find.text('Démo SemverSpot'), findsOneWidget);
    expect(find.text('Mise à jour disponible'), findsWidgets);
    expect(find.byType(TabBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // The 18 scenarios on the page: what the gate shows is the expected one.
  for (var scenario in semverSpotScenarios) {
    testWidgets('scenario ${scenario.id}', (tester) async {
      var (:demo, uris: _) = await pumpDemo(tester, '?scenario=${scenario.id}');
      expect(demo.gate?.prompt, scenario.expectedPrompt);
      expect(demo.gate?.lastCheck?.status, scenario.expectedStatus);
      expect(tester.takeException(), isNull);
    });
  }
}
