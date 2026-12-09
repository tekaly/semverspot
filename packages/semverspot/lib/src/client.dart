/// The client of an app: asks at start and when its interval has passed,
/// keeps the last verdict per version (a cached `required` still blocks
/// offline), applies the rollout bucket, remembers what the user dismissed,
/// and fails open on any error.
library;

import 'dart:async';
import 'dart:math';

import 'package:cv/cv_json.dart';
import 'package:pub_semver/pub_semver.dart';

import 'constants.dart';
import 'enums.dart';
import 'fetcher.dart';
import 'models.dart';
import 'platform.dart';
import 'version.dart';

/// Where a client keeps its few values (the last verdict, the bucket, the
/// snoozes): an sdb database in a Flutter app (`SemverSpotSdbStore` of
/// semverspot_flutter), memory by default.
abstract interface class SemverSpotStore {
  /// The value of [key], or null.
  Future<String?> read(String key);

  /// Writes [value] for [key] (null removes it).
  Future<void> write(String key, String? value);
}

/// A [SemverSpotStore] in memory: forgotten at each start.
class SemverSpotMemoryStore implements SemverSpotStore {
  /// The values.
  final values = <String, String>{};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      values.remove(key);
    } else {
      values[key] = value;
    }
  }
}

/// Who the app is: its version and where it comes from.
class SemverSpotInfo {
  /// The version, with or without its build (`1.0.20+55`, the generated
  /// `packageVersionText`).
  final String version;

  /// The platform; found by the package when null.
  final String? platform;

  /// Where the install comes from (`play`, `apk`...); the platform's
  /// default track when null.
  final String? source;

  /// The channel (`beta`); stable when null.
  final String? channel;

  /// The OS version (`14`).
  final String? os;

  /// The CPU (`x64`, `arm64`).
  final String? arch;

  /// The language of the notes and messages (`fr`).
  final String? lang;

  /// An app at [version], from [platform] (found when null) and [source],
  /// on [channel], on a device with [os], [arch] and [lang].
  const SemverSpotInfo({
    required this.version,
    this.platform,
    this.source,
    this.channel,
    this.os,
    this.arch,
    this.lang,
  });

  /// A copy with the values given replaced.
  SemverSpotInfo copyWith({
    String? version,
    String? platform,
    String? source,
    String? channel,
    String? os,
    String? arch,
    String? lang,
  }) => SemverSpotInfo(
    version: version ?? this.version,
    platform: platform ?? this.platform,
    source: source ?? this.source,
    channel: channel ?? this.channel,
    os: os ?? this.os,
    arch: arch ?? this.arch,
    lang: lang ?? this.lang,
  );

  /// The question of this app, with its [appKey] when given.
  SemverSpotQuestion toQuestion({String? appKey}) {
    var parsed = semverSpotTryParseVersion(version);
    var question = SemverSpotQuestion();
    if (appKey != null) {
      question.key.v = appKey;
    }
    if (parsed == null) {
      question.version.v = version;
    } else {
      question.version.v = _withoutBuild(parsed);
      var build = semverSpotVersionBuild(parsed);
      if (build != null) {
        question.build.v = build;
      }
    }
    var platform = this.platform ?? semverSpotCurrentPlatform;
    if (platform != null) {
      question.platform.v = platform;
    }
    for (var (field, value) in [
      (question.source, source),
      (question.channel, channel),
      (question.os, os),
      (question.arch, arch),
      (question.lang, lang),
    ]) {
      if (value != null) {
        field.v = value;
      }
    }
    question.sdk.v = 'dart-$semverSpotClientVersion';
    return question;
  }
}

String _withoutBuild(Version version) {
  var text = version.toString();
  var plus = text.indexOf('+');
  return plus < 0 ? text : text.substring(0, plus);
}

/// The version of this client, sent as `sdk`.
const semverSpotClientVersion = '0.1.0';

/// The outcome of a check.
class SemverSpotCheck {
  /// What this install should do: the server's verdict with the rollout
  /// applied (an `available` outside the bucket is `ok`), the cached one
  /// when the service did not answer, `ok` when there is none.
  final SemverSpotVerdict verdict;

  /// The server's verdict as received (or cached), or null.
  final SemverSpotVerdict? server;

  /// True when [verdict] comes from the device's cache.
  final bool fromCache;

  /// The error of the question, when the service did not answer.
  final Object? error;

  /// True when the check is off (opt in mode, not turned on): nothing was
  /// asked.
  final bool disabled;

  /// When the verdict was received.
  final DateTime? at;

  /// A check that gave [verdict] (the [server] one as received), from the
  /// cache or not, with the [error] of the question, [disabled] or not,
  /// received [at].
  const SemverSpotCheck({
    required this.verdict,
    this.server,
    this.fromCache = false,
    this.error,
    this.disabled = false,
    this.at,
  });

  /// The status of [verdict], `ok` when unknown.
  SemverSpotStatus get status => verdict.status.v ?? SemverSpotStatus.ok;
}

const _keyPrefix = 'semverspot.';
const _keyBucket = '${_keyPrefix}bucket';
const _keyEnabled = '${_keyPrefix}enabled';
const _keyLastCheck = '${_keyPrefix}last_check';
const _keySkipped = '${_keyPrefix}skipped';
const _keySnoozedUntil = '${_keyPrefix}snoozed_until';
const _keySnoozedVersion = '${_keyPrefix}snoozed_version';

String _keyVerdict(String version) => '${_keyPrefix}verdict.$version';

/// How long *Later* hides an `available` update.
const semverSpotSnoozeDuration = Duration(days: 3);

/// The client of one app: ask, cache, decide what to show.
class SemverSpotClient {
  /// Who the app is.
  final SemverSpotInfo info;

  /// The app key (public), or null when the fetcher holds the way to ask.
  final String? appKey;

  /// How the questions are asked.
  final SemverSpotFetcher fetcher;

  /// Where the client keeps its values.
  final SemverSpotStore store;

  /// How long a question may take before the app runs on.
  final Duration timeout;

  /// True when the check is off until the user turns it on (an app that
  /// promises to send nothing unless asked).
  final bool optIn;

  final DateTime Function() _now;
  final Random _random;
  var _recommendedSnoozed = false;
  SemverSpotCheck? _last;

  /// The client of the app described by [info]: asks through [fetcher]
  /// (the direct GET to [apiUrl] with [appKey] when null), keeps its values
  /// in [store] (memory when null), waits [timeout] at most, off until
  /// turned on when [optIn]; [clock] and [random] for the tests.
  SemverSpotClient({
    required this.info,
    this.appKey,
    SemverSpotFetcher? fetcher,
    String apiUrl = semverSpotDefaultApiUrl,
    SemverSpotStore? store,
    this.timeout = semverSpotDefaultTimeout,
    this.optIn = false,
    DateTime Function()? clock,
    Random? random,
  }) : fetcher = fetcher ?? SemverSpotHttpFetcher(apiUrl: apiUrl),
       store = store ?? SemverSpotMemoryStore(),
       _now = clock ?? DateTime.now,
       _random = random ?? Random() {
    initSemverSpotBuilders();
  }

  /// The question this client asks.
  SemverSpotQuestion get question => info.toQuestion(appKey: appKey);

  /// The text of the version asked about (`1.0.20+55`).
  String get versionText {
    var parsed = semverSpotTryParseVersion(info.version);
    return parsed?.toString() ?? info.version;
  }

  /// The outcome of the last check of this client, or null.
  SemverSpotCheck? get last => _last;

  /// True when the check runs: always, or once turned on in opt in mode.
  Future<bool> isEnabled() async {
    if (!optIn) {
      return true;
    }
    return (await store.read(_keyEnabled)) == 'true';
  }

  /// Turns the check on or off (opt in mode).
  Future<void> setEnabled(bool enabled) =>
      store.write(_keyEnabled, enabled ? 'true' : null);

  /// The bucket of this install, 0 to 99, drawn once and kept: compared to
  /// the rollout of a release. It never leaves the device.
  Future<int> bucket() async {
    var text = await store.read(_keyBucket);
    var value = text == null ? null : int.tryParse(text);
    if (value == null || value < 0 || value > 99) {
      value = _random.nextInt(100);
      await store.write(_keyBucket, '$value');
    }
    return value;
  }

  /// Sets the bucket (the demo's slider).
  Future<void> setBucket(int value) =>
      store.write(_keyBucket, '${value.clamp(0, 99)}');

  /// The verdict kept for this version, or null.
  Future<SemverSpotVerdict?> cachedVerdict() async {
    var text = await store.read(_keyVerdict(versionText));
    if (text == null) {
      return null;
    }
    try {
      return text.cv<SemverSpotVerdict>();
    } catch (_) {
      return null;
    }
  }

  /// When the last answer was received, or null.
  Future<DateTime?> lastCheckAt() async {
    var text = await store.read(_keyLastCheck);
    return text == null ? null : DateTime.tryParse(text);
  }

  /// True when the interval of the last verdict ([SemverSpotVerdict.ttl])
  /// has passed, or there is none.
  Future<bool> isDue() async {
    var at = await lastCheckAt();
    var cached = await cachedVerdict();
    if (at == null || cached == null) {
      return true;
    }
    var ttl = cached.ttl.v ?? semverSpotDefaultTtl;
    return !_now().isBefore(at.add(Duration(seconds: ttl)));
  }

  /// The cached verdict of this version with the rollout applied, without
  /// asking: what an app shows at once at start.
  Future<SemverSpotCheck?> checkCached() async {
    if (!await isEnabled()) {
      return null;
    }
    var cached = await cachedVerdict();
    if (cached == null) {
      return null;
    }
    return SemverSpotCheck(
      verdict: await _effective(cached),
      server: cached,
      fromCache: true,
      at: await lastCheckAt(),
    );
  }

  /// Asks the service (at most [timeout]) and keeps the answer. Without an
  /// answer, the cached verdict of this version (a cached `required` still
  /// blocks), else `ok`: the app always runs.
  ///
  /// [fresh] for a check the user asked for: the question carries
  /// [SemverSpotQuestion.fresh], so no cache on the way answers it (an
  /// automatic check leaves it false: its answer may be up to 5 minutes
  /// old, spec §3.5).
  Future<SemverSpotCheck> check({bool fresh = false}) async {
    if (!await isEnabled()) {
      return _last = SemverSpotCheck(
        verdict: SemverSpotVerdict()..status.v = SemverSpotStatus.ok,
        disabled: true,
      );
    }
    try {
      var question = this.question;
      if (fresh) {
        question.fresh.v = _now().millisecondsSinceEpoch;
      }
      var verdict = await fetcher.check(question).timeout(timeout);
      var now = _now();
      await store.write(_keyVerdict(versionText), verdict.toJson());
      await store.write(_keyLastCheck, now.toIso8601String());
      return _last = SemverSpotCheck(
        verdict: await _effective(verdict),
        server: verdict,
        at: now,
      );
    } catch (error) {
      var cached = await cachedVerdict();
      if (cached != null) {
        return _last = SemverSpotCheck(
          verdict: await _effective(cached),
          server: cached,
          fromCache: true,
          error: error,
          at: await lastCheckAt(),
        );
      }
      return _last = SemverSpotCheck(
        verdict: SemverSpotVerdict()..status.v = SemverSpotStatus.ok,
        error: error,
      );
    }
  }

  /// The lookup of this app (the latest release of each track), narrowed
  /// to [platform], [source] or [channel].
  ///
  /// Throws when the service does not answer.
  Future<SemverSpotLookup> latest({
    String? platform,
    String? source,
    String? channel,
  }) {
    var question = SemverSpotLookupQuestion();
    var appKey = this.appKey;
    if (appKey != null) {
      question.key.v = appKey;
    }
    for (var (field, value) in [
      (question.platform, platform),
      (question.source, source),
      (question.channel, channel),
      (question.lang, info.lang),
    ]) {
      if (value != null) {
        field.v = value;
      }
    }
    return fetcher.latest(question).timeout(timeout);
  }

  Future<SemverSpotVerdict> _effective(SemverSpotVerdict verdict) async {
    if (verdict.status.v != SemverSpotStatus.available) {
      return verdict;
    }
    var rollout = verdict.latest.v?.rollout.v;
    if (rollout == null || rollout >= 100) {
      return verdict;
    }
    if (await bucket() < rollout) {
      return verdict;
    }
    return verdict.clone()..status.v = SemverSpotStatus.ok;
  }

  /// What to show for [verdict] (spec §3.3): a page for `required`; for
  /// `available` and `recommended`, a banner on the web ([isWeb]), a
  /// dialog elsewhere unless dismissed (*Later*, *Skip this version*); a
  /// banner for a message; nothing otherwise.
  Future<SemverSpotPrompt> promptFor(
    SemverSpotVerdict verdict, {
    bool isWeb = false,
  }) async {
    var status = verdict.status.v ?? SemverSpotStatus.ok;
    switch (status) {
      case SemverSpotStatus.required:
        return SemverSpotPrompt.page;
      case SemverSpotStatus.recommended:
        if (_recommendedSnoozed) {
          return _messagePrompt(verdict);
        }
        return isWeb ? SemverSpotPrompt.banner : SemverSpotPrompt.dialog;
      case SemverSpotStatus.available:
        var latest = verdict.latest.v?.version.v;
        if (latest != null && await _isDismissed(latest)) {
          return _messagePrompt(verdict);
        }
        return isWeb ? SemverSpotPrompt.banner : SemverSpotPrompt.dialog;
      case SemverSpotStatus.ok:
        return _messagePrompt(verdict);
    }
  }

  SemverSpotPrompt _messagePrompt(SemverSpotVerdict verdict) =>
      verdict.message.v == null
      ? SemverSpotPrompt.none
      : SemverSpotPrompt.banner;

  Future<bool> _isDismissed(String latest) async {
    if (await store.read(_keySkipped) == latest) {
      return true;
    }
    if (await store.read(_keySnoozedVersion) == latest) {
      var until = DateTime.tryParse(await store.read(_keySnoozedUntil) ?? '');
      if (until != null && _now().isBefore(until)) {
        return true;
      }
    }
    return false;
  }

  /// *Later*: hides an `available` update for 3 days, a `recommended` one
  /// until the next start.
  Future<void> snooze(SemverSpotVerdict verdict) async {
    if (verdict.status.v == SemverSpotStatus.recommended) {
      _recommendedSnoozed = true;
      return;
    }
    var latest = verdict.latest.v?.version.v;
    if (latest == null) {
      return;
    }
    await store.write(_keySnoozedVersion, latest);
    await store.write(
      _keySnoozedUntil,
      _now().add(semverSpotSnoozeDuration).toIso8601String(),
    );
  }

  /// *Skip this version*: never shows this `available` release again.
  Future<void> skip(SemverSpotVerdict verdict) async {
    var latest = verdict.latest.v?.version.v;
    if (latest != null) {
      await store.write(_keySkipped, latest);
    }
  }

  /// Forgets everything kept (the demo's *Reset device*): the verdicts of
  /// this version, the snoozes, the skipped version, the bucket.
  Future<void> reset() async {
    _recommendedSnoozed = false;
    _last = null;
    for (var key in [
      _keyVerdict(versionText),
      _keyLastCheck,
      _keySkipped,
      _keySnoozedUntil,
      _keySnoozedVersion,
      _keyBucket,
    ]) {
      await store.write(key, null);
    }
  }
}
