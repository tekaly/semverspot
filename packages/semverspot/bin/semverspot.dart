/// The `semverspot` command of the deploy tools and CI:
///
/// ```sh
/// semverspot publish --track web --version 1.0.24 --build 63
/// semverspot publish --track android-play --version 1.0.24 --build 63 --pending
/// semverspot release --track android-play --version 1.0.24 --build 63
/// semverspot latest
/// semverspot check --version 1.0.20 --platform android --source play
/// semverspot keys set chordelio      # the publish key read from stdin
/// semverspot keys list
/// semverspot publish --project chordelio --track web --version 1.0.24
/// ```
///
/// The api root comes from `--api` or `SEMVERSPOT_API_URL`; the publish key
/// from `SEMVERSPOT_PUBLISH_KEY` (a CI), else, with `--project`, from the
/// keys file of the machine (`semverspot keys`, outside the repositories);
/// never an argument (it would stay in the shell history and the CI logs).
/// The app key from `--key` or `SEMVERSPOT_APP_KEY`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:semverspot/semverspot_io.dart';

Future<void> main(List<String> arguments) async {
  initSemverSpotBuilders();
  var runner =
      CommandRunner<void>(
          'semverspot',
          'Publish releases and read versions on SemverSpot.',
        )
        ..argParser.addOption(
          'api',
          help:
              'The api root (default SEMVERSPOT_API_URL, else '
              '$semverSpotDefaultApiUrl).',
        )
        ..addCommand(_PublishCommand())
        ..addCommand(_ReleaseCommand())
        ..addCommand(_LatestCommand())
        ..addCommand(_CheckCommand())
        ..addCommand(_KeysCommand());
  try {
    await runner.run(arguments);
  } on UsageException catch (e) {
    stderr.writeln(e);
    exitCode = 64;
  } on SemverSpotException catch (e) {
    stderr.writeln(e);
    exitCode = 1;
  }
}

String _apiUrl(Command<void> command) =>
    (command.globalResults?.option('api')) ??
    Platform.environment['SEMVERSPOT_API_URL'] ??
    semverSpotDefaultApiUrl;

/// `SEMVERSPOT_PUBLISH_KEY`, else the key of `--project` in the keys file.
Future<String> _publishKey(Command<void> command) async {
  var key = Platform.environment[semverSpotPublishKeyEnv];
  if (key != null && key.isNotEmpty) {
    return key;
  }
  var project = command.argResults?.option('project');
  if (project == null || project.isEmpty) {
    throw UsageException(
      '$semverSpotPublishKeyEnv is not set (or give --project, its key in '
      'the keys file)',
      command.usage,
    );
  }
  var apiUrl = _apiUrl(command);
  key = await SemverSpotKeysFile().get(project, apiUrl: apiUrl);
  if (key == null) {
    throw UsageException(
      'no publish key for $project on $apiUrl in the keys file '
      '(semverspot keys set $project)',
      command.usage,
    );
  }
  return key;
}

void _printJson(Object? value) {
  stdout.writeln(const JsonEncoder.withIndent('  ').convert(value));
}

abstract class _TrackVersionCommand extends Command<void> {
  _TrackVersionCommand() {
    argParser
      ..addOption(
        'project',
        help:
            'The project whose publish key the keys file holds (without '
            '$semverSpotPublishKeyEnv).',
      )
      ..addOption('track', help: 'The track id (web, android-play...).')
      ..addOption('version', help: 'The version (1.0.24).')
      ..addOption('build', help: 'The build number (63).')
      ..addOption(
        'at',
        help: 'When users can get it (ISO 8601), now if unset.',
      );
  }

  String _required(String name) {
    var value = argResults?.option(name);
    if (value == null || value.isEmpty) {
      usageException('--$name is required');
    }
    return value;
  }

  int? get _build {
    var text = argResults?.option('build');
    if (text == null) {
      return null;
    }
    var build = int.tryParse(text);
    if (build == null) {
      usageException('--build must be a number');
    }
    return build;
  }
}

class _PublishCommand extends _TrackVersionCommand {
  @override
  String get name => 'publish';

  @override
  String get description =>
      'Publishes a release on a track (live, or pending with --pending).';

  _PublishCommand() {
    argParser
      ..addFlag('pending', help: 'Not live yet (a store review).')
      ..addOption('notes-en', help: 'The notes in English.')
      ..addOption('notes-fr', help: 'The notes in French.')
      ..addOption('min-os', help: 'The lowest OS version it runs on.')
      ..addOption('rollout', help: 'The share of installs told, 1 to 100.')
      ..addOption('minimum', help: 'A new minimum for the track.');
  }

  @override
  Future<void> run() async {
    var results = argResults!;
    var request = SemverSpotPublishRequest()
      ..track.v = _required('track')
      ..version.v = _required('version');
    var build = _build;
    if (build != null) {
      request.build.v = build;
    }
    if (results.flag('pending')) {
      request.pending.v = true;
    }
    var notes = <String, Object?>{
      'en': ?results.option('notes-en'),
      'fr': ?results.option('notes-fr'),
    };
    if (notes.isNotEmpty) {
      request.notes.v = notes;
    }
    for (var (field, option) in [
      (request.releasedAt, 'at'),
      (request.minOs, 'min-os'),
      (request.minimum, 'minimum'),
    ]) {
      var value = results.option(option);
      if (value != null) {
        field.v = value;
      }
    }
    var rollout = results.option('rollout');
    if (rollout != null) {
      request.rollout.v = int.tryParse(rollout);
    }
    var result = await SemverSpotPublishClient(
      publishKey: await _publishKey(this),
      apiUrl: _apiUrl(this),
    ).publish(request);
    _printJson(result.toMap());
  }
}

class _ReleaseCommand extends _TrackVersionCommand {
  @override
  String get name => 'release';

  @override
  String get description => 'Makes a pending release live.';

  @override
  Future<void> run() async {
    var request = SemverSpotReleaseRequest()
      ..track.v = _required('track')
      ..version.v = _required('version');
    var build = _build;
    if (build != null) {
      request.build.v = build;
    }
    var at = argResults?.option('at');
    if (at != null) {
      request.releasedAt.v = at;
    }
    var result = await SemverSpotPublishClient(
      publishKey: await _publishKey(this),
      apiUrl: _apiUrl(this),
    ).release(request);
    _printJson(result.toMap());
  }
}

abstract class _AppKeyCommand extends Command<void> {
  _AppKeyCommand() {
    argParser.addOption(
      'key',
      help: 'The app key (default SEMVERSPOT_APP_KEY).',
    );
  }

  String get _appKey {
    var key =
        argResults?.option('key') ?? Platform.environment['SEMVERSPOT_APP_KEY'];
    if (key == null || key.isEmpty) {
      usageException('--key or SEMVERSPOT_APP_KEY is required');
    }
    return key;
  }
}

class _LatestCommand extends _AppKeyCommand {
  @override
  String get name => 'latest';

  @override
  String get description => 'Prints the latest release of each public track.';

  _LatestCommand() {
    argParser
      ..addOption('platform', help: 'Only this platform.')
      ..addOption('lang', help: 'The language of the notes.');
  }

  @override
  Future<void> run() async {
    var question = SemverSpotLookupQuestion()..key.v = _appKey;
    var platform = argResults?.option('platform');
    if (platform != null) {
      question.platform.v = platform;
    }
    var lang = argResults?.option('lang');
    if (lang != null) {
      question.lang.v = lang;
    }
    var lookup = await SemverSpotHttpFetcher(
      apiUrl: _apiUrl(this),
    ).latest(question);
    _printJson(lookup.toMap());
  }
}

class _CheckCommand extends _AppKeyCommand {
  @override
  String get name => 'check';

  @override
  String get description => 'Prints the verdict of an install.';

  _CheckCommand() {
    argParser
      ..addOption('version', help: 'The version (1.0.20 or 1.0.20+55).')
      ..addOption('platform', help: 'android, ios, web, macos, windows, linux.')
      ..addOption('source', help: 'play, apk, direct...')
      ..addOption('channel', help: 'beta...')
      ..addOption('os', help: 'The OS version.')
      ..addOption('arch', help: 'x64, arm64.')
      ..addOption('lang', help: 'The language.');
  }

  @override
  Future<void> run() async {
    var results = argResults!;
    var version = results.option('version');
    var platform = results.option('platform');
    if (version == null || platform == null) {
      usageException('--version and --platform are required');
    }
    var info = SemverSpotInfo(
      version: version,
      platform: platform,
      source: results.option('source'),
      channel: results.option('channel'),
      os: results.option('os'),
      arch: results.option('arch'),
      lang: results.option('lang'),
    );
    var verdict = await SemverSpotHttpFetcher(
      apiUrl: _apiUrl(this),
    ).check(info.toQuestion(appKey: _appKey));
    _printJson(verdict.toMap());
  }
}

/// `semverspot keys`: the publish keys of this machine.
class _KeysCommand extends Command<void> {
  @override
  String get name => 'keys';

  @override
  String get description =>
      'The publish keys of this machine, in one file outside the '
      'repositories (${semverSpotDefaultKeysPath()}).';

  _KeysCommand() {
    addSubcommand(_KeysSetCommand());
    addSubcommand(_KeysListCommand());
    addSubcommand(_KeysRemoveCommand());
  }
}

abstract class _KeysProjectCommand extends Command<void> {
  String get _project {
    var rest = argResults!.rest;
    if (rest.length != 1) {
      usageException('the project name is required');
    }
    return rest.single;
  }
}

class _KeysSetCommand extends _KeysProjectCommand {
  @override
  String get name => 'set';

  @override
  String get description =>
      'Saves the publish key of a project for the api (--api), read from '
      'stdin.';

  @override
  String get invocation => 'semverspot keys set <project>';

  @override
  Future<void> run() async {
    var project = _project;
    if (stdin.hasTerminal) {
      stdout.write('Publish key of $project: ');
      stdin.echoMode = false;
    }
    String? key;
    try {
      key = stdin.readLineSync()?.trim();
    } finally {
      if (stdin.hasTerminal) {
        stdin.echoMode = true;
        stdout.writeln();
      }
    }
    if (key == null || key.isEmpty) {
      usageException('no key given');
    }
    var apiUrl = _apiUrl(this);
    try {
      await SemverSpotKeysFile().set(project, key, apiUrl: apiUrl);
    } on ArgumentError catch (e) {
      usageException('${e.message}');
    }
    stdout.writeln(
      '$project on $apiUrl: ${semverSpotMaskKey(key)} saved in '
      '${semverSpotDefaultKeysPath()}',
    );
  }
}

class _KeysListCommand extends Command<void> {
  @override
  String get name => 'list';

  @override
  String get description => 'Lists the keys (masked).';

  @override
  Future<void> run() async {
    for (var entry in await SemverSpotKeysFile().list()) {
      stdout.writeln(entry);
    }
  }
}

class _KeysRemoveCommand extends _KeysProjectCommand {
  @override
  String get name => 'remove';

  @override
  String get description => 'Removes the key of a project for the api.';

  @override
  String get invocation => 'semverspot keys remove <project>';

  @override
  Future<void> run() async {
    var project = _project;
    var apiUrl = _apiUrl(this);
    var removed = await SemverSpotKeysFile().remove(project, apiUrl: apiUrl);
    stdout.writeln(
      removed ? '$project on $apiUrl removed' : 'no key of $project on $apiUrl',
    );
  }
}
