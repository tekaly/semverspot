import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cv/cv_json.dart';
import 'package:http/http.dart' as http;
import 'package:idb_shim/sdb/sdb.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';

/// The app key shown in the requests (a placeholder: the demo has no
/// server).
const demoAppKey = '${semverSpotAppKeyPrefix}demo0000';

/// The api of the live mode when the link names none
/// (`--dart-define=SEMVERSPOT_API_URL=https://...`).
const demoLiveApiUrlDefine = String.fromEnvironment('SEMVERSPOT_API_URL');

/// The app key of the live mode when the link names none
/// (`--dart-define=SEMVERSPOT_APP_KEY=ssp_app_...`).
const demoLiveAppKeyDefine = String.fromEnvironment('SEMVERSPOT_APP_KEY');

/// The source an app of [platform] is usually installed from, for the live
/// mode (the rules of a real project are not in the page).
String? demoDefaultSource(String platform) => switch (platform) {
  'android' => 'play',
  'ios' => 'appstore',
  'macos' || 'windows' || 'linux' => 'direct',
  'web' => 'web',
  _ => null,
};

/// The host of the backend of the demo app (the backend mode).
const demoBackendUrl = 'https://your-backend.example';

/// The network of the simulated device.
enum DemoNetwork {
  /// Answers at once.
  normal,

  /// Answers in 2 s.
  slow,

  /// No answer.
  down,
}

/// What the frame shows.
enum DemoScreen {
  /// The demo app.
  app,

  /// The store page of the update.
  store,

  /// The download page of the update (desktop).
  download,

  /// The app was closed (*Quit*).
  closed,
}

/// One question to the service and its answer.
class DemoExchange {
  /// Its number, from 1.
  final int number;

  /// True for the lookup (`/v1/latest`), false for the check.
  final bool lookup;

  /// The query parameters.
  final Map<String, String> query;

  /// The answer (a JSON map), null without one.
  final Map<String, Object?>? answer;

  /// The trace of the engine (the check).
  final List<String> trace;

  /// The error (the service down), null with an answer.
  final Object? error;

  /// True while waiting for the answer.
  final bool pending;

  /// An exchange.
  const DemoExchange({
    required this.number,
    required this.lookup,
    required this.query,
    this.answer,
    this.trace = const [],
    this.error,
    this.pending = false,
  });
}

/// The fetcher of the demo app: the engine in the page, or the real api in
/// the live mode, recording each exchange for the exchange column.
class _DemoFetcher implements SemverSpotFetcher {
  final DemoController demo;

  _DemoFetcher(this.demo);

  Future<T> _run<T extends CvModel>(
    CvModel question,
    bool lookup,
    Future<T> Function(SemverSpotFetcher fetcher) ask,
  ) async {
    var simulated = demo._simulated;
    var live = demo.live;
    var traces = simulated.traces.length;
    var number = ++demo._exchangeCount;
    var query = question.toQueryParameters();
    demo._record(
      DemoExchange(number: number, lookup: lookup, query: query, pending: true),
    );
    try {
      T answer;
      if (live) {
        await demo._liveNetwork();
        answer = await ask(demo._liveFetcher());
      } else {
        answer = await ask(simulated);
      }
      demo._record(
        DemoExchange(
          number: number,
          lookup: lookup,
          query: query,
          answer: answer.toMap(),
          // The real api keeps its evaluation to itself.
          trace: !live && simulated.traces.length > traces
              ? simulated.traces.last
              : const [],
        ),
      );
      return answer;
    } catch (error) {
      demo._record(
        DemoExchange(
          number: number,
          lookup: lookup,
          query: query,
          error: error,
        ),
      );
      rethrow;
    }
  }

  @override
  Future<SemverSpotVerdict> check(SemverSpotQuestion question) =>
      _run(question, false, (fetcher) => fetcher.check(question));

  @override
  Future<SemverSpotLookup> latest(SemverSpotLookupQuestion question) =>
      _run(question, true, (fetcher) => fetcher.latest(question));
}

String _encodeRules(SemverSpotProject project) =>
    base64Url.encode(utf8.encode(project.toJson())).replaceAll('=', '');

SemverSpotProject? _decodeRules(String text) {
  try {
    var padded = text.padRight((text.length + 3) ~/ 4 * 4, '=');
    return utf8.decode(base64Url.decode(padded)).cv<SemverSpotProject>();
  } catch (_) {
    return null;
  }
}

/// The state of the demo: the rules of the server, the simulated device and
/// app, the exchanges. Kept in the url of the page.
class DemoController extends ChangeNotifier {
  /// The id of the scenario.
  var scenarioId = 'available';

  /// The rules of the server (a copy of the scenario's, or custom ones).
  late SemverSpotProject project;

  /// True when the rules were edited (kept in the link).
  var customRules = false;

  /// The version of the installed app.
  var version = '1.0.0';

  /// The platform of the device.
  var platform = 'android';

  /// The source of the install.
  String? source = 'play';

  /// The channel of the install.
  String? channel;

  /// The system version of the device.
  String? os;

  /// The CPU of the device.
  String? arch;

  /// The language (`en`, `fr`).
  var lang = 'en';

  /// Light or dark.
  var themeMode = ThemeMode.light;

  /// The network of the device.
  var network = DemoNetwork.normal;

  /// True when the app checks only once turned on.
  var optIn = false;

  /// True when the app asks through its backend (the server key).
  var throughBackend = false;

  /// The values the app keeps on the device: in an sdb database
  /// ([_sdbStore], emptied at each fresh install), or in memory without one.
  late SemverSpotStore store = _sdbStore ?? SemverSpotMemoryStore();

  /// The sdb store of the device, when the demo has a factory.
  final SemverSpotSdbStore? _sdbStore;

  /// The client of the running app.
  late SemverSpotClient client;

  /// Incremented at each start of the app.
  var starts = 0;

  /// What the frame shows.
  var screen = DemoScreen.app;

  /// The verdict whose update the store or download page shows.
  SemverSpotVerdict? update;

  /// The bucket of the device (read after each start).
  int? bucket;

  /// The exchanges, newest last.
  final exchanges = <DemoExchange>[];

  /// The last lookup.
  DemoExchange? lookup;

  /// False until the device is set up.
  var ready = false;

  /// The api root of the live mode (a real SemverSpot api: `api=` in the
  /// link), null for the simulated server.
  String? liveApiUrl;

  /// The app key of the live mode (public: `key=` in the link).
  String? liveAppKey;

  /// The server key of the live mode, for *Through the backend*: secret,
  /// kept in the page only, never in the link.
  String? liveServerKey;

  /// False in the demo build (`main_demo.dart`): the simulated server only,
  /// never a real api, whatever the link says.
  final bool liveAllowed;

  /// True when the questions go to the real api at [liveApiUrl].
  bool get live => liveApiUrl != null;

  /// The api root the requests show.
  String get serviceUrl => liveApiUrl ?? semverSpotDefaultApiUrl;

  /// Called with the url of the state at each change (the web page's
  /// location).
  final void Function(Uri uri)? onUri;

  final Random _random;
  final http.Client? _liveClient;
  late SemverSpotSimulatedFetcher _simulated;
  var _exchangeCount = 0;
  SemverSpotGateController? _gate;
  var _disposed = false;

  /// The demo of the url [uri] (the page's location), in [browserLang] when
  /// it does not say, telling each change to [onUri]. The live mode asks
  /// the real api through `liveClient` (a new client per question when
  /// null). The device keeps its values in a database of `sdbFactory`, in
  /// memory when null (the widget tests: the memory sdb commits on a timer
  /// that their fake clock runs only when they pump). Without [liveAllowed]
  /// the link's api is ignored and the live mode is not offered.
  DemoController.fromUri(
    Uri uri, {
    this.onUri,
    String? browserLang,
    Random? random,
    this._liveClient,
    SdbFactory? sdbFactory,
    this.liveAllowed = true,
  }) : _random = random ?? Random(),
       _sdbStore = sdbFactory == null
           ? null
           : SemverSpotSdbStore(sdbFactory: sdbFactory) {
    var params = uri.queryParameters;
    var scenario =
        semverSpotScenario(params['scenario'] ?? '') ??
        semverSpotScenario('available')!;
    _applyScenarioValues(scenario);
    var rules = params['rules'];
    var custom = rules == null ? null : _decodeRules(rules);
    if (custom != null) {
      project = custom;
      customRules = true;
    }
    version = params['v'] ?? version;
    var build = int.tryParse(params['b'] ?? '');
    if (build != null) {
      version = semverSpotParseVersion(version, build: build).toString();
    }
    platform = params['p'] ?? platform;
    source = params.containsKey('s') ? _empty(params['s']) : source;
    channel = params.containsKey('c') ? _empty(params['c']) : channel;
    os = params.containsKey('os') ? _empty(params['os']) : os;
    arch = params.containsKey('arch') ? _empty(params['arch']) : arch;
    var lang = params['l'] ?? browserLang;
    this.lang = lang == 'fr' ? 'fr' : 'en';
    themeMode = params['theme'] == 'dark' ? ThemeMode.dark : ThemeMode.light;
    network = switch (params['net']) {
      'slow' => DemoNetwork.slow,
      'down' => DemoNetwork.down,
      _ => scenario.networkDown ? DemoNetwork.down : DemoNetwork.normal,
    };
    optIn = params['optin'] == '1';
    throughBackend = params['backend'] == '1';
    _initialBucket = int.tryParse(params['bucket'] ?? '') ?? scenario.bucket;
    _initialScenario = scenario;
    // The live mode: a real api, from the link or the build.
    liveApiUrl = liveAllowed
        ? _empty(params['api']) ?? _empty(demoLiveApiUrlDefine)
        : null;
    if (live) {
      liveAppKey = _empty(params['key']) ?? _empty(demoLiveAppKeyDefine);
      if (!params.containsKey('s')) {
        source = demoDefaultSource(platform);
      }
    }
  }

  int? _initialBucket;
  SemverSpotScenario? _initialScenario;

  static String? _empty(String? value) =>
      (value == null || value.isEmpty) ? null : value;

  /// The current scenario.
  SemverSpotScenario get scenario =>
      semverSpotScenario(scenarioId) ?? semverSpotScenarios.first;

  /// True on the web track (banners, *Reload*).
  bool get isWeb => platform == 'web';

  /// True on a desktop platform (a window frame, *Quit*).
  bool get isDesktop =>
      platform == 'windows' || platform == 'macos' || platform == 'linux';

  /// The gate of the running app, once built.
  SemverSpotGateController? get gate => _gate;

  /// The last check, or null.
  DemoExchange? get lastCheck {
    for (var exchange in exchanges.reversed) {
      if (!exchange.lookup) {
        return exchange;
      }
    }
    return null;
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  void _record(DemoExchange exchange) {
    if (exchange.lookup) {
      lookup = exchange;
    } else {
      var index = exchanges.indexWhere((e) => e.number == exchange.number);
      if (index >= 0) {
        exchanges[index] = exchange;
      } else {
        exchanges.add(exchange);
        if (exchanges.length > 20) {
          exchanges.removeAt(0);
        }
      }
    }
    _notify();
  }

  void _applyScenarioValues(SemverSpotScenario scenario) {
    scenarioId = scenario.id;
    project = scenario.project.toJson().cv<SemverSpotProject>();
    customRules = false;
    version = scenario.version;
    platform = scenario.platform;
    source = scenario.source;
    channel = scenario.channel;
    os = scenario.os;
    arch = scenario.arch;
  }

  void _newSimulated() {
    _simulated = SemverSpotSimulatedFetcher(
      project: () => project,
      now: () => semverSpotScenarioNow,
      serverAccess: throughBackend,
    );
    _applyNetwork();
  }

  void _applyNetwork() {
    _simulated
      ..latency = network == DemoNetwork.slow
          ? const Duration(seconds: 2)
          : Duration.zero
      ..down = network == DemoNetwork.down;
  }

  SemverSpotClient _newClient() => SemverSpotClient(
    info: SemverSpotInfo(
      version: version,
      platform: platform,
      source: source,
      channel: channel,
      os: os,
      arch: arch,
      lang: lang,
    ),
    appKey: throughBackend ? null : (live ? liveAppKey : demoAppKey),
    fetcher: _DemoFetcher(this),
    store: store,
    optIn: optIn,
    random: _random,
    // The real api answers at the real time.
    clock: live ? null : () => semverSpotScenarioNow,
  );

  /// The fetcher of the live mode: the real api, with the server key
  /// through the backend.
  SemverSpotFetcher _liveFetcher() => SemverSpotHttpFetcher(
    apiUrl: liveApiUrl!,
    serverKey: throughBackend ? liveServerKey : null,
    client: _liveClient,
  );

  /// The network of the device in the live mode: 2 s more when slow, no
  /// question sent when down.
  Future<void> _liveNetwork() async {
    if (network == DemoNetwork.slow) {
      await Future<void>.delayed(const Duration(seconds: 2));
    }
    if (network == DemoNetwork.down) {
      throw SemverSpotException(0, 'service down (simulated)');
    }
  }

  /// Empties the store of the device (a fresh install).
  Future<void> _emptyStore() async {
    var sdbStore = _sdbStore;
    if (sdbStore == null) {
      store = SemverSpotMemoryStore();
    } else {
      await sdbStore.clear();
    }
  }

  /// A fresh install of [scenario]: an empty store, its bucket ([bucket]
  /// when given), its cached verdict when it starts from one (not in the live
  /// mode).
  Future<void> _setupDevice(SemverSpotScenario scenario, {int? bucket}) async {
    await _emptyStore();
    _newSimulated();
    var client = _newClient();
    if (bucket != null) {
      await client.setBucket(bucket);
    }
    if (scenario.cachedFirst && !live) {
      var down = _simulated.down;
      _simulated.down = false;
      await client.check();
      _simulated.down = down;
    }
  }

  /// Sets up the device of the url and starts the app.
  Future<void> init() async {
    var scenario = _initialScenario ?? this.scenario;
    await _setupDevice(scenario, bucket: _initialBucket);
    ready = true;
    await restart();
  }

  /// The url of the state.
  Uri toUri() {
    var params = <String, String>{
      // The live mode: the api and the app key (public); never the server
      // key.
      if (live) ...{'api': liveApiUrl!, 'key': ?liveAppKey},
      if (!live) 'scenario': scenarioId,
      'v': version,
      'p': platform,
      's': ?source,
      'c': ?channel,
      'os': ?os,
      'arch': ?arch,
      'l': lang,
      if (themeMode == ThemeMode.dark) 'theme': 'dark',
      if (network == DemoNetwork.slow) 'net': 'slow',
      if (network == DemoNetwork.down) 'net': 'down',
      if (optIn) 'optin': '1',
      if (throughBackend) 'backend': '1',
      if (bucket != null && scenario.bucket != null) 'bucket': '$bucket',
      if (customRules && !live) 'rules': _encodeRules(project),
    };
    return Uri(path: '/', queryParameters: params);
  }

  void _pushUri() => onUri?.call(toUri());

  /// Starts the app again (a new client on the same device), which checks.
  Future<void> restart() async {
    client = _newClient();
    starts++;
    screen = DemoScreen.app;
    update = null;
    bucket = await client.bucket();
    _pushUri();
    _notify();
    unawaited(refreshLatest());
  }

  /// Asks the lookup (the latest version of each track).
  Future<void> refreshLatest() async {
    try {
      await client.latest();
    } catch (_) {
      // Recorded in [lookup].
    }
  }

  /// Plays [id]: its rules, its device, a fresh install.
  Future<void> applyScenario(String id) async {
    var scenario = semverSpotScenario(id);
    if (scenario == null) {
      return;
    }
    _applyScenarioValues(scenario);
    network = scenario.networkDown ? DemoNetwork.down : DemoNetwork.normal;
    exchanges.clear();
    lookup = null;
    await _setupDevice(scenario, bucket: scenario.bucket);
    await restart();
  }

  /// Asks the real api at [apiUrl] with [appKey] (public), and [serverKey]
  /// through the backend (kept in the page only): a fresh install of the
  /// device, which checks. Nothing without [liveAllowed].
  Future<void> goLive({
    required String apiUrl,
    String? appKey,
    String? serverKey,
  }) async {
    if (!liveAllowed) {
      return;
    }
    var wasLive = live;
    liveApiUrl = apiUrl.trim();
    liveAppKey = _empty(appKey?.trim());
    liveServerKey = _empty(serverKey?.trim());
    if (!wasLive) {
      source = demoDefaultSource(platform);
    }
    exchanges.clear();
    lookup = null;
    await _setupDevice(scenario);
    await restart();
  }

  /// Back to the simulated server: the rules of the scenario.
  Future<void> backToSimulation() async {
    liveApiUrl = null;
    liveAppKey = null;
    liveServerKey = null;
    await applyScenario(scenarioId);
  }

  /// Back to the rules of the scenario.
  Future<void> resetRules() async {
    project = scenario.project.toJson().cv<SemverSpotProject>();
    customRules = false;
    await restart();
  }

  /// Changes the rules of track [index] with [edit]; the app starts again.
  Future<void> editTrack(int index, void Function(SemverSpotTrack track) edit) {
    edit(project.tracks.v![index]);
    customRules = true;
    return restart();
  }

  /// Changes the device ([source]: where the app was installed from, empty
  /// for none); the app starts again.
  Future<void> editDevice({
    String? version,
    String? platform,
    String? source,
    String? os,
    String? arch,
    bool clearOs = false,
    bool clearArch = false,
  }) {
    if (version != null && semverSpotTryParseVersion(version) != null) {
      this.version = version;
    }
    if (platform != null && platform != this.platform) {
      this.platform = platform;
      if (live) {
        // The rules of a real project are not in the page.
        this.source = demoDefaultSource(platform);
      } else {
        var track = project.tracks.v
            ?.where((track) => track.platform.v == platform)
            .firstOrNull;
        this.source = track?.source.v;
        if (platform == 'web') {
          this.source = null;
        }
      }
    }
    if (source != null) {
      this.source = _empty(source.trim());
    }
    if (os != null || clearOs) {
      this.os = clearOs ? null : _empty(os);
    }
    if (arch != null || clearArch) {
      this.arch = clearArch ? null : arch;
    }
    return restart();
  }

  /// Forgets the snoozes, the skipped version, the cached verdict and the
  /// bucket (a new one is drawn); the app starts again.
  Future<void> resetDevice() async {
    await _emptyStore();
    exchanges.clear();
    await restart();
  }

  /// Sets the bucket of the device; the app starts again.
  Future<void> setBucket(int value) async {
    await client.setBucket(value);
    await restart();
  }

  /// Sets the network (used from the next question).
  void setNetwork(DemoNetwork network) {
    this.network = network;
    _applyNetwork();
    _pushUri();
    _notify();
  }

  /// Turns the opt in mode on or off; the app starts again.
  Future<void> setOptIn(bool optIn) {
    this.optIn = optIn;
    return restart();
  }

  /// Asks directly or through the backend; the app starts again.
  Future<void> setThroughBackend(bool value) {
    throughBackend = value;
    _newSimulated();
    return restart();
  }

  /// Sets the language; the app starts again (the notes are in it).
  Future<void> setLang(String lang) {
    this.lang = lang;
    return restart();
  }

  /// Sets light or dark.
  void setThemeMode(ThemeMode mode) {
    themeMode = mode;
    _pushUri();
    _notify();
  }

  /// The update action of the app: the fake store or download page, or the
  /// new version at once for a reload.
  Future<void> onAction(SemverSpotVerdict verdict) async {
    var latest = verdict.latest.v;
    switch (latest?.action.v) {
      case SemverSpotAction.none:
        return;
      case SemverSpotAction.reload:
        await install(latest?.version.v);
        return;
      case SemverSpotAction.download:
        update = verdict;
        screen = DemoScreen.download;
      default:
        update = verdict;
        screen = DemoScreen.store;
    }
    _notify();
  }

  /// Installs [version] (the latest): the app starts again as it.
  Future<void> install(String? version) async {
    if (version != null) {
      this.version = version;
    }
    await restart();
  }

  /// Back from the store to the app, still running.
  void backToApp() {
    screen = DemoScreen.app;
    _notify();
  }

  /// *Quit* on the required page.
  void quit() {
    screen = DemoScreen.closed;
    _notify();
  }

  /// Called by the app with its gate.
  void attachGate(SemverSpotGateController gate) {
    if (identical(gate, _gate)) {
      return;
    }
    _gate?.removeListener(_notify);
    _gate = gate;
    gate.addListener(_notify);
    scheduleMicrotask(_notify);
  }

  @override
  void dispose() {
    _disposed = true;
    _gate?.removeListener(_notify);
    var sdbStore = _sdbStore;
    if (sdbStore != null) {
      unawaited(sdbStore.close());
    }
    super.dispose();
  }
}
