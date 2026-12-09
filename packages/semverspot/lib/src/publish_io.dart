import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:process_run/process_run.dart' show runExecutableArguments;

import 'constants.dart';
import 'fetcher.dart';
import 'models.dart';
import 'server_client.dart';

/// The environment variable naming the keys file, instead of
/// [semverSpotDefaultKeysPath].
const semverSpotKeysFileEnv = 'SEMVERSPOT_KEYS_FILE';

/// The environment variable of a publish key (a CI), read before the keys
/// file.
const semverSpotPublishKeyEnv = 'SEMVERSPOT_PUBLISH_KEY';

/// The keys file of this machine: `SEMVERSPOT_KEYS_FILE` when set, else
/// `%APPDATA%\semverspot\keys.json` on Windows and
/// `~/.config/semverspot/keys.json` elsewhere, read in [environment] (the
/// process environment when null).
String semverSpotDefaultKeysPath({Map<String, String>? environment}) {
  environment ??= Platform.environment;
  var path = environment[semverSpotKeysFileEnv];
  if (path != null && path.isNotEmpty) {
    return path;
  }
  if (Platform.isWindows) {
    var appData = environment['APPDATA'] ?? environment['USERPROFILE'] ?? '.';
    return p.join(appData, 'semverspot', 'keys.json');
  }
  var home = environment['HOME'] ?? '.';
  return p.join(home, '.config', 'semverspot', 'keys.json');
}

/// [apiUrl] without a trailing `/`, the way the keys file names an api.
String _apiId(String apiUrl) {
  var id = apiUrl.trim();
  while (id.endsWith('/')) {
    id = id.substring(0, id.length - 1);
  }
  return id;
}

/// [key] with only its prefix and its last 4 characters shown
/// (`ssp_publish_…a1b2`), for a list or a log.
String semverSpotMaskKey(String key) {
  var prefix = [
    semverSpotPublishKeyPrefix,
    semverSpotServerKeyPrefix,
    semverSpotAppKeyPrefix,
  ].where(key.startsWith).firstOrNull;
  if (prefix == null || key.length < prefix.length + 8) {
    return '…';
  }
  return '$prefix…${key.substring(key.length - 4)}';
}

/// One publish key of a keys file.
class SemverSpotKeyEntry {
  /// The api it publishes to (`https://semver-spot-api.web.app`).
  final String apiUrl;

  /// The project name it was saved under (`chordelio`).
  final String project;

  /// The key.
  final String publishKey;

  /// The key of [project] on [apiUrl].
  const SemverSpotKeyEntry({
    required this.apiUrl,
    required this.project,
    required this.publishKey,
  });

  @override
  String toString() => '$project $apiUrl ${semverSpotMaskKey(publishKey)}'; // never the key
}

/// The publish keys of the projects of a machine, in one file outside the
/// repositories ([path], [semverSpotDefaultKeysPath] by default): a key per
/// project and per api, so a deploy tool names its project only.
///
/// ```json
/// {"keys": {"https://semver-spot-api.web.app": {"chordelio": "ssp_publish_..."}}}
/// ```
class SemverSpotKeysFile {
  /// The file.
  final String path;

  /// The keys file at [path] ([semverSpotDefaultKeysPath] when null).
  SemverSpotKeysFile([String? path])
    : path = path ?? semverSpotDefaultKeysPath();

  Future<Map<String, Map<String, String>>> _read() async {
    var file = File(path);
    if (!file.existsSync()) {
      return {};
    }
    var map = jsonDecode(await file.readAsString());
    var keys = <String, Map<String, String>>{};
    if (map is Map && map['keys'] is Map) {
      for (var MapEntry(key: api, value: projects)
          in (map['keys'] as Map).entries) {
        if (api is String && projects is Map) {
          keys[api] = {
            for (var MapEntry(key: project, value: key) in projects.entries)
              if (project is String && key is String) project: key,
          };
        }
      }
    }
    return keys;
  }

  Future<void> _write(Map<String, Map<String, String>> keys) async {
    var file = File(path);
    await file.parent.create(recursive: true);
    // Written aside then renamed: never a half written file. Readable by
    // its owner only before the keys are in it.
    var temp = File('$path.tmp');
    await temp.writeAsString('');
    await _ownerOnly(temp.path);
    await temp.writeAsString(
      const JsonEncoder.withIndent('  ').convert({'keys': keys}),
    );
    await temp.rename(path);
  }

  /// `chmod 600` ([Platform.isWindows]: the user's own `%APPDATA%`).
  static Future<void> _ownerOnly(String path) async {
    if (Platform.isWindows) {
      return;
    }
    var result = await runExecutableArguments('chmod', ['600', path]);
    if (result.exitCode != 0) {
      throw FileSystemException('chmod 600 failed: ${result.stderr}', path);
    }
  }

  /// The publish key of [project] on [apiUrl], or null.
  Future<String?> get(
    String project, {
    String apiUrl = semverSpotDefaultApiUrl,
  }) async => (await _read())[_apiId(apiUrl)]?[project];

  /// Saves [publishKey] (`ssp_publish_...`) for [project] on [apiUrl],
  /// replacing any other.
  Future<void> set(
    String project,
    String publishKey, {
    String apiUrl = semverSpotDefaultApiUrl,
  }) async {
    publishKey = publishKey.trim();
    if (!publishKey.startsWith(semverSpotPublishKeyPrefix)) {
      throw ArgumentError(
        'not a publish key (it starts with $semverSpotPublishKeyPrefix)',
      );
    }
    var keys = await _read();
    (keys[_apiId(apiUrl)] ??= {})[project] = publishKey;
    await _write(keys);
  }

  /// Removes the key of [project] on [apiUrl]; false when there was none.
  Future<bool> remove(
    String project, {
    String apiUrl = semverSpotDefaultApiUrl,
  }) async {
    var keys = await _read();
    var api = _apiId(apiUrl);
    var removed = keys[api]?.remove(project) != null;
    if (removed) {
      if (keys[api]!.isEmpty) {
        keys.remove(api);
      }
      await _write(keys);
    }
    return removed;
  }

  /// Every key of the file.
  Future<List<SemverSpotKeyEntry>> list() async => [
    for (var MapEntry(key: api, value: projects) in (await _read()).entries)
      for (var MapEntry(key: project, value: key) in projects.entries)
        SemverSpotKeyEntry(apiUrl: api, project: project, publishKey: key),
  ];
}

/// Publishes [version] (`1.0.25`, or `1.0.25+64` with its build number) of
/// [project] on its track [track], once a deploy succeeded: live, or
/// waiting for a release when [pending] (a store review).
///
/// The publish key is [publishKey], else `SEMVERSPOT_PUBLISH_KEY` (a CI),
/// else the key of [project] on [apiUrl] in [keysFile] (the keys file of
/// the machine when null).
///
/// A deploy never fails because of SemverSpot: without a key, or when the
/// service refuses or does not answer, it writes why to stderr and returns
/// null; unless [strict], where it throws a [SemverSpotException]. Returns
/// the published release otherwise.
Future<SemverSpotPublishResult?> semverSpotPublishRelease({
  required String project,
  required String track,
  required String version,
  int? build,
  bool pending = false,
  String apiUrl = semverSpotDefaultApiUrl,
  String? publishKey,
  SemverSpotKeysFile? keysFile,
  bool strict = false,
  http.Client? client,
  Map<String, String>? environment,
}) async {
  environment ??= Platform.environment;
  var plus = version.indexOf('+');
  if (plus >= 0) {
    build ??= int.tryParse(version.substring(plus + 1));
    version = version.substring(0, plus);
  }
  var label = '$project $track $version${build == null ? '' : '+$build'}';
  void fail(String why) {
    if (strict) {
      throw SemverSpotException(0, 'not published, $label: $why');
    }
    stderr.writeln('semverspot: not published, $label: $why');
  }

  var key = publishKey;
  if (key == null || key.isEmpty) {
    key = environment[semverSpotPublishKeyEnv];
  }
  if (key == null || key.isEmpty) {
    keysFile ??= SemverSpotKeysFile(
      semverSpotDefaultKeysPath(environment: environment),
    );
    key = await keysFile.get(project, apiUrl: apiUrl);
  }
  if (key == null || key.isEmpty) {
    fail(
      'no publish key for $project on ${_apiId(apiUrl)} '
      '(semverspot keys set $project --api ${_apiId(apiUrl)})',
    );
    return null;
  }
  var request = SemverSpotPublishRequest()
    ..track.v = track
    ..version.v = version;
  if (build != null) {
    request.build.v = build;
  }
  if (pending) {
    request.pending.v = true;
  }
  try {
    var result = await SemverSpotPublishClient(
      publishKey: key,
      apiUrl: apiUrl,
      client: client,
    ).publish(request);
    stdout.writeln(
      'semverspot: published $label on ${_apiId(apiUrl)} '
      '(${result.live.v == true ? 'live' : 'pending'})',
    );
    return result;
  } on SemverSpotException catch (e) {
    if (strict) {
      rethrow;
    }
    fail('$e');
  } catch (e) {
    fail('$e');
  }
  return null;
}
