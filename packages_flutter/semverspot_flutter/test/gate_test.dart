import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';

/// A client of [scenario] on the simulated service, keeping its values in
/// [store].
({SemverSpotClient client, SemverSpotSimulatedFetcher fetcher}) scenarioClient(
  SemverSpotScenario scenario, {
  SemverSpotStore? store,
  String? lang,
  bool optIn = false,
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
      lang: lang,
    ),
    fetcher: fetcher,
    store: store,
    optIn: optIn,
    clock: () => semverSpotScenarioNow,
  );
  return (client: client, fetcher: fetcher);
}

/// An app with [client] in its gate, the About row on its home page.
Widget gateApp(
  SemverSpotClient client, {
  Locale? locale,
  bool? isWeb,
  SemverSpotActionHandler? onAction,
  VoidCallback? onQuit,
  VoidCallback? onHomeTap,
  bool settings = false,
}) => MaterialApp(
  locale: locale,
  supportedLocales: const [Locale('en'), Locale('fr')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  builder: (context, child) => SemverSpotGate(
    client: client,
    isWeb: isWeb,
    onAction: onAction ?? (_) async {},
    onQuit: onQuit,
    child: child!,
  ),
  home: Scaffold(
    body: ListView(
      children: [
        ListTile(
          key: const ValueKey('home_tile'),
          title: const Text('Home'),
          onTap: onHomeTap,
        ),
        const SemverSpotAboutTile(),
        if (settings) const SemverSpotSettingsTile(),
      ],
    ),
  ),
);

/// Lets the checks run (the store and the simulated service answer on
/// microtasks and zero timers).
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _dialog = find.byKey(const ValueKey('semverspot_dialog'));
final _page = find.byKey(const ValueKey('semverspot_required_page'));
final _banner = find.byKey(const ValueKey('semverspot_banner'));

void main() {
  initSemverSpotBuilders();

  testWidgets('available: the dialog, Later hides it until restart', (
    tester,
  ) async {
    var store = SemverSpotMemoryStore();
    var (:client, fetcher: _) = scenarioClient(
      semverSpotScenario('available')!,
      store: store,
    );
    await tester.pumpWidget(gateApp(client));
    await settle(tester);
    expect(_dialog, findsOneWidget);
    expect(find.text('Update available'), findsWidgets);
    expect(find.text('New version 1.1.0'), findsOneWidget);
    expect(
      find.text('Version 1.1.0: faster and more reliable'),
      findsOneWidget,
    );
    expect(find.text('Skip this version'), findsOneWidget);
    // The app below cannot be tapped.
    var homeTaps = 0;
    await tester.pumpWidget(gateApp(client, onHomeTap: () => homeTaps++));
    await tester.tap(
      find.byKey(const ValueKey('home_tile')),
      warnIfMissed: false,
    );
    expect(homeTaps, 0);

    await tester.tap(find.byKey(const ValueKey('semverspot_later')));
    await settle(tester);
    expect(_dialog, findsNothing);
    expect(store.values['semverspot.snoozed_version'], '1.1.0');

    // A new start within 3 days: no dialog.
    await tester.pumpWidget(const SizedBox());
    var (client: client2, fetcher: _) = scenarioClient(
      semverSpotScenario('available')!,
      store: store,
    );
    await tester.pumpWidget(gateApp(client2));
    await settle(tester);
    expect(_dialog, findsNothing);
    // The About row still tells.
    expect(find.text('Version 1.0.0'), findsOneWidget);
    expect(find.text('update available (1.1.0)'), findsOneWidget);
  });

  testWidgets('available: Update runs the action and hides the dialog', (
    tester,
  ) async {
    var (:client, fetcher: _) = scenarioClient(
      semverSpotScenario('available')!,
    );
    var actions = <SemverSpotVerdict>[];
    await tester.pumpWidget(
      gateApp(client, onAction: (verdict) async => actions.add(verdict)),
    );
    await settle(tester);
    await tester.tap(find.byKey(const ValueKey('semverspot_update')));
    await settle(tester);
    expect(actions.single.latest.v!.url.v, semverSpotDemoStoreUrl);
    expect(_dialog, findsNothing);
  });

  testWidgets('recommended: the dialog without Skip', (tester) async {
    var (:client, fetcher: _) = scenarioClient(
      semverSpotScenario('recommended')!,
    );
    await tester.pumpWidget(gateApp(client));
    await settle(tester);
    expect(_dialog, findsOneWidget);
    expect(find.text('Update recommended'), findsOneWidget);
    expect(find.text('Skip this version'), findsNothing);
  });

  testWidgets('required: the page stays after Update', (tester) async {
    var (:client, fetcher: _) = scenarioClient(semverSpotScenario('required')!);
    var actions = 0;
    var quits = 0;
    await tester.pumpWidget(
      gateApp(client, onAction: (_) async => actions++, onQuit: () => quits++),
    );
    await settle(tester);
    expect(_page, findsOneWidget);
    expect(find.text('Update required'), findsOneWidget);
    expect(find.text('New version 2.0.0'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('semverspot_update')));
    await settle(tester);
    expect(actions, 1);
    expect(_page, findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('semverspot_quit')));
    expect(quits, 1);
  });

  testWidgets('blocked: the page with its reason', (tester) async {
    var (:client, fetcher: _) = scenarioClient(semverSpotScenario('blocked')!);
    await tester.pumpWidget(gateApp(client));
    await settle(tester);
    expect(_page, findsOneWidget);
    expect(
      find.text('This version can lose your notes on save.'),
      findsOneWidget,
    );
  });

  testWidgets('os dead end: the page without an update button', (tester) async {
    var (:client, fetcher: _) = scenarioClient(
      semverSpotScenario('os-dead-end')!,
    );
    await tester.pumpWidget(gateApp(client));
    await settle(tester);
    expect(_page, findsOneWidget);
    expect(find.byKey(const ValueKey('semverspot_update')), findsNothing);
  });

  testWidgets('web: the reload banner', (tester) async {
    var (:client, fetcher: _) = scenarioClient(
      semverSpotScenario('web-reload')!,
    );
    var actions = <SemverSpotVerdict>[];
    await tester.pumpWidget(
      gateApp(client, onAction: (verdict) async => actions.add(verdict)),
    );
    await settle(tester);
    expect(_banner, findsOneWidget);
    expect(_dialog, findsNothing);
    expect(find.text('A new version is available.'), findsOneWidget);
    expect(find.text('Reload'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('semverspot_update')));
    await settle(tester);
    expect(actions.single.latest.v!.action.v, SemverSpotAction.reload);
    expect(_banner, findsNothing);
  });

  testWidgets('message: the banner, dismissible', (tester) async {
    var (:client, fetcher: _) = scenarioClient(semverSpotScenario('message')!);
    await tester.pumpWidget(gateApp(client));
    await settle(tester);
    expect(_banner, findsOneWidget);
    expect(find.text('Maintenance'), findsOneWidget);
    expect(
      find.text('Sync is paused Saturday from 2 to 4 am.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('semverspot_dismiss')));
    await tester.pump();
    expect(_banner, findsNothing);
  });

  testWidgets('service down: nothing shown, the app runs', (tester) async {
    var (:client, :fetcher) = scenarioClient(
      semverSpotScenario('service-down')!,
    );
    fetcher.down = true;
    await tester.pumpWidget(gateApp(client));
    await settle(tester);
    expect(_dialog, findsNothing);
    expect(_page, findsNothing);
    expect(_banner, findsNothing);
    expect(find.text('Home'), findsOneWidget);
  });

  testWidgets('cached required: still blocks offline at the next start', (
    tester,
  ) async {
    var store = SemverSpotMemoryStore();
    var scenario = semverSpotScenario('required')!;
    var (:client, fetcher: _) = scenarioClient(scenario, store: store);
    await tester.pumpWidget(gateApp(client));
    await settle(tester);
    expect(_page, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    var (client: client2, fetcher: fetcher2) = scenarioClient(
      scenario,
      store: store,
    );
    fetcher2.down = true;
    await tester.pumpWidget(gateApp(client2));
    await tester.pump();
    await tester.pump();
    expect(_page, findsOneWidget);
    await settle(tester);
    expect(_page, findsOneWidget);
  });

  testWidgets('French: the labels and the notes', (tester) async {
    var (:client, fetcher: _) = scenarioClient(
      semverSpotScenario('available')!,
      lang: 'fr',
    );
    await tester.pumpWidget(gateApp(client, locale: const Locale('fr')));
    await settle(tester);
    expect(find.text('Mise à jour disponible'), findsOneWidget);
    expect(find.text('Nouvelle version 1.1.0'), findsOneWidget);
    expect(
      find.text('Version 1.1.0 : plus rapide et plus fiable'),
      findsOneWidget,
    );
    expect(find.text('Plus tard'), findsOneWidget);
    expect(find.text('Ignorer cette version'), findsOneWidget);
  });

  group('About row: a tap checks and reports', () {
    final aboutTile = find.byKey(const ValueKey('semverspot_about_tile'));
    final report = find.byKey(const ValueKey('semverspot_report'));

    testWidgets('up to date', (tester) async {
      var (:client, :fetcher) = scenarioClient(
        semverSpotScenario('up-to-date')!,
      );
      await tester.pumpWidget(gateApp(client));
      await settle(tester);
      expect(find.text('Version 1.0.0'), findsOneWidget);
      expect(find.text('up to date'), findsOneWidget);
      expect(report, findsNothing);
      var asked = fetcher.questions.length;
      await tester.tap(aboutTile);
      await settle(tester);
      expect(fetcher.questions.length, asked + 1);
      // The start check may share a cached answer, the tap asks past
      // every cache.
      var questions = fetcher.questions.cast<SemverSpotQuestion>();
      expect(questions.first.fresh.v, isNull);
      expect(questions.last.fresh.v, isNotNull);
      expect(find.text('Version 1.0.0: up to date'), findsOneWidget);
      // Nothing to do: no button.
      expect(find.byType(SnackBarAction), findsNothing);
    });

    testWidgets('a snoozed update: a line with the update button', (
      tester,
    ) async {
      var (:client, fetcher: _) = scenarioClient(
        semverSpotScenario('available')!,
      );
      var actions = <SemverSpotVerdict>[];
      await tester.pumpWidget(
        gateApp(client, onAction: (verdict) async => actions.add(verdict)),
      );
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('semverspot_later')));
      await settle(tester);
      expect(_dialog, findsNothing);
      // Later: hidden for 3 days, but the user asks.
      await tester.tap(aboutTile);
      await settle(tester);
      expect(_dialog, findsNothing);
      expect(
        find.text('Version 1.0.0: update available (1.1.0)'),
        findsOneWidget,
      );
      await tester.tap(find.text('Update'));
      await settle(tester);
      expect(actions.single.latest.v?.version.v, '1.1.0');
    });

    testWidgets('a recommended update, Later: the line says it', (
      tester,
    ) async {
      var (:client, fetcher: _) = scenarioClient(
        semverSpotScenario('recommended')!,
      );
      await tester.pumpWidget(gateApp(client));
      await settle(tester);
      expect(_dialog, findsOneWidget);
      // The row behind the dialog says it too.
      expect(find.text('update recommended (1.2.0)'), findsOneWidget);
      // Later: hidden until the next start.
      await tester.tap(find.byKey(const ValueKey('semverspot_later')));
      await settle(tester);
      await tester.tap(aboutTile);
      await settle(tester);
      expect(_dialog, findsNothing);
      expect(
        find.text('Version 1.0.0: update recommended (1.2.0)'),
        findsOneWidget,
      );
    });

    testWidgets('an update the gate shows again: its banner, no line', (
      tester,
    ) async {
      var (:client, fetcher: _) = scenarioClient(
        semverSpotScenario('web-reload')!,
      );
      await tester.pumpWidget(gateApp(client));
      await settle(tester);
      expect(_banner, findsOneWidget);
      // Dismissed until the next check: the tap checks, the banner is back
      // and is the answer.
      await tester.tap(find.byKey(const ValueKey('semverspot_dismiss')));
      await settle(tester);
      expect(_banner, findsNothing);
      await tester.tap(aboutTile);
      await settle(tester);
      expect(_banner, findsOneWidget);
      expect(report, findsNothing);
    });

    testWidgets('the service does not answer', (tester) async {
      var (:client, :fetcher) = scenarioClient(
        semverSpotScenario('service-down')!,
      );
      fetcher.down = true;
      await tester.pumpWidget(gateApp(client));
      await settle(tester);
      await tester.tap(aboutTile);
      await settle(tester);
      expect(
        find.text(
          'Version 1.0.0: could not check: no answer from the update '
          'service',
        ),
        findsOneWidget,
      );
    });

    testWidgets('a beta newer than the latest release', (tester) async {
      var (:client, fetcher: _) = scenarioClient(semverSpotScenario('ahead')!);
      await tester.pumpWidget(gateApp(client));
      await settle(tester);
      expect(find.text('newer than the latest release'), findsOneWidget);
      await tester.tap(aboutTile);
      await settle(tester);
      expect(
        find.text('Version 1.2.0-beta: newer than the latest release'),
        findsOneWidget,
      );
    });

    testWidgets('opt in, not turned on: the check is off', (tester) async {
      var (:client, :fetcher) = scenarioClient(
        semverSpotScenario('available')!,
        optIn: true,
      );
      await tester.pumpWidget(gateApp(client));
      await settle(tester);
      await tester.tap(aboutTile);
      await settle(tester);
      expect(fetcher.questions, isEmpty);
      expect(find.text('Version 1.0.0: update checks are off'), findsOneWidget);
    });

    testWidgets('French', (tester) async {
      var (:client, fetcher: _) = scenarioClient(
        semverSpotScenario('up-to-date')!,
        lang: 'fr',
      );
      await tester.pumpWidget(gateApp(client, locale: const Locale('fr')));
      await settle(tester);
      await tester.tap(aboutTile);
      await settle(tester);
      expect(find.text('Version 1.0.0 : à jour'), findsOneWidget);
    });
  });

  testWidgets('opt in: nothing until turned on in the settings row', (
    tester,
  ) async {
    var (:client, :fetcher) = scenarioClient(
      semverSpotScenario('available')!,
      optIn: true,
    );
    await tester.pumpWidget(gateApp(client, settings: true));
    await settle(tester);
    expect(fetcher.questions, isEmpty);
    expect(_dialog, findsNothing);
    expect(find.text('Never checked'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('semverspot_settings_switch')));
    await settle(tester);
    expect(fetcher.questions, hasLength(1));
    expect(_dialog, findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('semverspot_later')));
    await settle(tester);
    expect(find.textContaining('Last check 2026-12-08'), findsOneWidget);

    // Check now: the update snoozed, a line tells it.
    await tester.tap(find.byKey(const ValueKey('semverspot_check_now')));
    await settle(tester);
    expect(fetcher.questions, hasLength(2));
    expect(
      find.text('Version 1.0.0: update available (1.1.0)'),
      findsOneWidget,
    );
  });

  testWidgets('a gate in a MaterialApp builder needs no Navigator', (
    tester,
  ) async {
    var (:client, fetcher: _) = scenarioClient(
      semverSpotScenario('available')!,
    );
    // No home, no routes: only the builder.
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => SemverSpotGate(
          client: client,
          onAction: (_) async {},
          child: const ColoredBox(color: Colors.white),
        ),
      ),
    );
    await settle(tester);
    expect(_dialog, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('action labels', () {
    var verdict = SemverSpotVerdict()
      ..status.v = SemverSpotStatus.available
      ..latest.v = (SemverSpotLatest()
        ..action.v = SemverSpotAction.store
        ..url.v = 'https://play.google.com/store/apps/details?id=x');
    const en = SemverSpotFlutterTexts.en;
    expect(semverSpotActionLabel(en, verdict), 'Open Google Play');
    verdict.latest.v!.url.v = 'https://apps.apple.com/app/id1';
    expect(semverSpotActionLabel(en, verdict), 'Open the App Store');
    verdict.latest.v!
      ..action.v = SemverSpotAction.download
      ..url.v = 'https://example.com/x.exe';
    expect(
      semverSpotActionLabel(en, verdict, platform: 'windows', arch: 'arm64'),
      'Download for Windows (ARM64)',
    );
    expect(
      semverSpotActionLabel(
        SemverSpotFlutterTexts.fr,
        verdict,
        platform: 'windows',
        arch: 'x64',
      ),
      'Télécharger pour Windows (X64)',
    );
    verdict.latest.v!.action.v = SemverSpotAction.none;
    expect(semverSpotActionLabel(en, verdict), isNull);
  });
}
