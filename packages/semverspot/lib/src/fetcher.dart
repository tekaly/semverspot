/// How a client reaches the service: a direct GET, the app's own api, the
/// rule engine in process (demo, tests) or a server key (a backend).
library;

import 'dart:async';
import 'dart:convert';

import 'package:cv/cv_json.dart';
import 'package:http/http.dart' as http;

import 'constants.dart';
import 'engine.dart';
import 'models.dart';

/// An answer of the api that is not a verdict: a refusal or an outage. Every
/// client treats it as "no verdict" and lets the app run.
class SemverSpotException implements Exception {
  /// The http status (`400`, `404`, `429`, `500`), or 0 without an answer.
  final int statusCode;

  /// The error code of the answer (`unknown_key`), or null.
  final String? error;

  /// A sentence for a developer.
  final String message;

  /// An error of [statusCode], with the [error] code and a [message].
  SemverSpotException(this.statusCode, this.message, {this.error});

  @override
  String toString() =>
      'SemverSpotException($statusCode${error == null ? '' : ' $error'}: '
      '$message)';
}

/// How a client asks its question: the direct GET, a call to the app's own
/// api, the engine in process...
abstract interface class SemverSpotFetcher {
  /// The verdict of [question].
  ///
  /// Throws a [SemverSpotException] (or any error) when there is none.
  Future<SemverSpotVerdict> check(SemverSpotQuestion question);

  /// The latest release of each track asked by [question].
  ///
  /// Throws a [SemverSpotException] (or any error) when there is none.
  Future<SemverSpotLookup> latest(SemverSpotLookupQuestion question);
}

/// Asks through two functions: the app's own api (spec §3.7), its backend
/// adding the server key.
class SemverSpotFunctionFetcher implements SemverSpotFetcher {
  final Future<SemverSpotVerdict> Function(SemverSpotQuestion question) _check;
  final Future<SemverSpotLookup> Function(SemverSpotLookupQuestion question)?
  _latest;

  /// Asks the verdicts through `check` and the lookups through `latest`
  /// (none: a lookup throws).
  SemverSpotFunctionFetcher({required this._check, this._latest});

  @override
  Future<SemverSpotVerdict> check(SemverSpotQuestion question) =>
      _check(question);

  @override
  Future<SemverSpotLookup> latest(SemverSpotLookupQuestion question) {
    var latest = _latest;
    if (latest == null) {
      throw SemverSpotException(0, 'no lookup through this fetcher');
    }
    return latest(question);
  }
}

/// Asks the service with a GET (the app key in the query) or, given a
/// [serverKey], with the key in the `Authorization` header (a backend only).
class SemverSpotHttpFetcher implements SemverSpotFetcher {
  /// The api root (`https://api.semverspot.example`).
  final Uri apiUrl;

  /// A server key (secret): sent in the `Authorization` header. Never in an
  /// app or a page.
  final String? serverKey;

  final http.Client? _client;

  /// Asks the service at [apiUrl] (the placeholder default host until the
  /// domain exists), through [_client] (a new one per call when null), with
  /// a [serverKey] for a backend.
  SemverSpotHttpFetcher({
    String apiUrl = semverSpotDefaultApiUrl,
    this.serverKey,
    this._client,
  }) : apiUrl = Uri.parse(apiUrl);

  Uri _url(String path, Map<String, String> query) {
    var base = apiUrl.path.endsWith('/')
        ? apiUrl.path.substring(0, apiUrl.path.length - 1)
        : apiUrl.path;
    return apiUrl.replace(
      path: '$base$path',
      queryParameters: query.isEmpty ? null : query,
    );
  }

  Future<Map<String, Object?>> _get(String path, CvModel question) async {
    var query = question.toQueryParameters();
    var headers = <String, String>{};
    var serverKey = this.serverKey;
    if (serverKey != null) {
      query.remove(semverSpotKeyParam);
      headers['authorization'] = 'Bearer $serverKey';
    }
    var url = _url(path, query);
    var client = _client ?? http.Client();
    try {
      var response = await client.get(url, headers: headers);
      return semverSpotDecodeResponse(response.statusCode, response.body);
    } finally {
      if (_client == null) {
        client.close();
      }
    }
  }

  @override
  Future<SemverSpotVerdict> check(SemverSpotQuestion question) async {
    initSemverSpotBuilders();
    var map = await _get(semverSpotCheckPath, question);
    return map.cv<SemverSpotVerdict>();
  }

  @override
  Future<SemverSpotLookup> latest(SemverSpotLookupQuestion question) async {
    initSemverSpotBuilders();
    var map = await _get(semverSpotLatestPath, question);
    return map.cv<SemverSpotLookup>();
  }
}

/// Decodes an answer of the api: its JSON map for a 2xx status, else a
/// [SemverSpotException] carrying its error.
Map<String, Object?> semverSpotDecodeResponse(int statusCode, String body) {
  Object? decoded;
  try {
    decoded = jsonDecode(body);
  } on FormatException {
    decoded = null;
  }
  if (statusCode >= 200 && statusCode < 300 && decoded is Map) {
    return decoded.cast<String, Object?>();
  }
  if (decoded is Map) {
    initSemverSpotBuilders();
    var error = decoded.cast<String, Object?>().cv<SemverSpotErrorBody>();
    throw SemverSpotException(
      statusCode,
      error.message.v ?? 'error $statusCode',
      error: error.error.v,
    );
  }
  throw SemverSpotException(statusCode, 'unexpected answer');
}

/// Runs the rule engine in process on [project] (the demo, the tests): the
/// verdict the service would give, through a JSON round trip as on the
/// wire.
class SemverSpotSimulatedFetcher implements SemverSpotFetcher {
  /// The rules (read at each question, so the demo can change them).
  final SemverSpotProject Function() project;

  /// The time of the service.
  final DateTime Function() now;

  /// True to answer as to a server key (every track).
  bool serverAccess;

  /// The time each answer takes.
  Duration latency;

  /// True when the service is down: every question throws.
  bool down;

  /// The questions asked, in order (for the demo's exchange column).
  final questions = <CvModel>[];

  /// The traces of the verdicts given, in order.
  final traces = <List<String>>[];

  /// Answers from [project] at [now] (the clock when null), after
  /// [latency], or throws when [down].
  SemverSpotSimulatedFetcher({
    required this.project,
    DateTime Function()? now,
    this.serverAccess = false,
    this.latency = Duration.zero,
    this.down = false,
  }) : now = now ?? DateTime.now;

  Future<void> _wait() async {
    if (latency > Duration.zero) {
      await Future<void>.delayed(latency);
    }
    if (down) {
      throw SemverSpotException(0, 'service down (simulated)');
    }
  }

  @override
  Future<SemverSpotVerdict> check(SemverSpotQuestion question) async {
    initSemverSpotBuilders();
    questions.add(question.clone());
    await _wait();
    var evaluation = semverSpotEvaluate(
      project: project(),
      question: question,
      now: now(),
      serverAccess: serverAccess,
    );
    traces.add(evaluation.trace);
    return evaluation.verdict.toJson().cv<SemverSpotVerdict>();
  }

  @override
  Future<SemverSpotLookup> latest(SemverSpotLookupQuestion question) async {
    initSemverSpotBuilders();
    questions.add(question.clone());
    await _wait();
    var lookup = semverSpotLookup(
      project: project(),
      question: question,
      now: now(),
      serverAccess: serverAccess,
    );
    return lookup.toJson().cv<SemverSpotLookup>();
  }
}
