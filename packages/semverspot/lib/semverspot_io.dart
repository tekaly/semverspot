/// SemverSpot for the deploy tools (the Dart VM, `dart:io`): the publish
/// keys of the machine, in one file outside the repositories, and the
/// publish line a deploy tool runs once its deploy succeeded.
///
/// ```dart
/// await semverSpotPublishRelease(
///   project: 'chordelio',
///   track: 'web',
///   version: '1.0.25+64',
///   apiUrl: 'https://semver-spot-api.web.app',
/// );
/// ```
library;

export 'semverspot.dart';
export 'src/publish_io.dart'
    show
        SemverSpotKeyEntry,
        SemverSpotKeysFile,
        semverSpotDefaultKeysPath,
        semverSpotKeysFileEnv,
        semverSpotMaskKey,
        semverSpotPublishKeyEnv,
        semverSpotPublishRelease;
