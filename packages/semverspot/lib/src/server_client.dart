/// The clients of the secret keys: a backend asking with its server key
/// (answers kept 5 minutes), a deploy tool publishing with its publish key.
library;

import 'dart:convert';

import 'package:cv/cv_json.dart';
import 'package:http/http.dart' as http;

import 'constants.dart';
import 'fetcher.dart';
import 'models.dart';

/// How long a backend keeps an answer by default.
const semverSpotServerCacheDuration = Duration(minutes: 5);

class _Cached<T> {
  final T value;
  final DateTime at;

  _Cached(this.value, this.at);
}

/// The client of an app's own backend (spec §3.7): asks with its server key
/// (every track readable) and keeps each answer [cacheDuration] per
/// question, which bounds the calls as the CDN does for the app key.
///
/// The backend forwards the question of its app (the known fields only) and
/// returns the verdict as it is: the app's client takes it through a
/// [SemverSpotFunctionFetcher].
class SemverSpotServerClient implements SemverSpotFetcher {
  final SemverSpotHttpFetcher _fetcher;

  /// How long an answer is kept.
  final Duration cacheDuration;

  final DateTime Function() _now;
  final _verdicts = <String, _Cached<SemverSpotVerdict>>{};
  final _lookups = <String, _Cached<SemverSpotLookup>>{};

  /// Asks the service at [apiUrl] with [serverKey], through [client], and
  /// keeps the answers [cacheDuration]; [clock] for the tests.
  SemverSpotServerClient({
    required String serverKey,
    String apiUrl = semverSpotDefaultApiUrl,
    http.Client? client,
    this.cacheDuration = semverSpotServerCacheDuration,
    DateTime Function()? clock,
  }) : _fetcher = SemverSpotHttpFetcher(
         apiUrl: apiUrl,
         serverKey: serverKey,
         client: client,
       ),
       _now = clock ?? DateTime.now;

  String _cacheKey(CvModel question) {
    var parameters = question.toQueryParameters()..remove(semverSpotKeyParam);
    var keys = parameters.keys.toList()..sort();
    return keys.map((key) => '$key=${parameters[key]}').join('&');
  }

  T? _fresh<T>(Map<String, _Cached<T>> cache, String key) {
    var cached = cache[key];
    if (cached != null && _now().difference(cached.at) < cacheDuration) {
      return cached.value;
    }
    cache.remove(key);
    return null;
  }

  @override
  Future<SemverSpotVerdict> check(SemverSpotQuestion question) async {
    var key = _cacheKey(question);
    var cached = _fresh(_verdicts, key);
    if (cached != null) {
      return cached.clone();
    }
    var verdict = await _fetcher.check(question);
    _verdicts[key] = _Cached(verdict, _now());
    return verdict.clone();
  }

  @override
  Future<SemverSpotLookup> latest(SemverSpotLookupQuestion question) async {
    var key = _cacheKey(question);
    var cached = _fresh(_lookups, key);
    if (cached != null) {
      return cached.clone();
    }
    var lookup = await _fetcher.latest(question);
    _lookups[key] = _Cached(lookup, _now());
    return lookup.clone();
  }
}

/// The client of a deploy tool: publishes a release, makes a pending one
/// live, with the project's publish key.
class SemverSpotPublishClient {
  /// The api root.
  final Uri apiUrl;

  final String _publishKey;
  final http.Client? _client;

  /// Publishes to the service at [apiUrl] with [_publishKey], through
  /// [_client] (a new one per call when null).
  SemverSpotPublishClient({
    required this._publishKey,
    String apiUrl = semverSpotDefaultApiUrl,
    this._client,
  }) : apiUrl = Uri.parse(apiUrl);

  Future<SemverSpotPublishResult> _post(String path, CvModel body) async {
    initSemverSpotBuilders();
    var base = apiUrl.path.endsWith('/')
        ? apiUrl.path.substring(0, apiUrl.path.length - 1)
        : apiUrl.path;
    var url = apiUrl.replace(path: '$base$path');
    var client = _client ?? http.Client();
    try {
      var response = await client.post(
        url,
        headers: {
          'authorization': 'Bearer $_publishKey',
          'content-type': 'application/json',
        },
        body: jsonEncode(body.toMap()),
      );
      return semverSpotDecodeResponse(
        response.statusCode,
        response.body,
      ).cv<SemverSpotPublishResult>();
    } finally {
      if (_client == null) {
        client.close();
      }
    }
  }

  /// Publishes [request]: a release on its track, live unless pending.
  ///
  /// Throws a [SemverSpotException] when refused (a bad version, rules that
  /// would lock users out, a revoked key).
  Future<SemverSpotPublishResult> publish(SemverSpotPublishRequest request) =>
      _post(semverSpotPublishPath, request);

  /// Makes the pending release of [request] live.
  ///
  /// Throws a [SemverSpotException] when refused.
  Future<SemverSpotPublishResult> release(SemverSpotReleaseRequest request) =>
      _post(semverSpotReleasePath, request);
}
