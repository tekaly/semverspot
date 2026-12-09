# semverspot

Tell an app whether a newer version is out, recommended or required, and
where to get it; read the latest version of any app. Pure Dart: the VM,
Flutter (see `semverspot_flutter` for the widgets) and the web.

Not on pub.dev: an app takes it from git (`tekaly/semverspot`). The service
is not open to other apps yet; its api is https://semver-spot-api.web.app.

## In an app

```dart
import 'package:semverspot/semverspot.dart';

final client = SemverSpotClient(
  appKey: 'ssp_app_...', // public, like a Firebase api key
  info: const SemverSpotInfo(
    version: '1.0.20+55',
    platform: 'android',
    source: 'play',
  ),
);

final check = await client.check(); // never throws: fails open
switch (check.status) {
  case SemverSpotStatus.ok:
    break;
  case SemverSpotStatus.available:
  case SemverSpotStatus.recommended:
    // check.verdict.latest: version, notes, action (store, download,
    // reload), url
    break;
  case SemverSpotStatus.required:
    // the app must not be used as it is
    break;
}
```

`client.promptFor(verdict)` says what to show (nothing, a banner, a dialog,
a full page) after the user's snoozes and skips; `client.latest()` lists the
latest release of each public track.

An answer may be 5 minutes old: the CDN keeps it, as the browser does for a
minute, so a release reaches the installs within 5 minutes plus their own
interval. A check the user asked for (a button) is
`client.check(fresh: true)`: its url carries `fresh` (the time), so no cache
answers it, and a release published a minute ago is seen. The automatic
checks leave it out.

## Through your own backend

A track may be readable with the secret server key only (a beta for your
testers). Your backend asks with `SemverSpotServerClient(serverKey: ...)`
(answers kept 5 minutes, except a question with `fresh`) and returns the
verdict as it is; the app asks your backend through a
`SemverSpotFunctionFetcher`.

## In a deploy tool

```sh
SEMVERSPOT_PUBLISH_KEY=ssp_publish_... dart run semverspot:semverspot \
  publish --track web --version 1.0.24 --build 63
semverspot publish --track android-play --version 1.0.24 --build 63 --pending
semverspot release --track android-play --version 1.0.24 --build 63
```

or `SemverSpotPublishClient(publishKey: ...)` from Dart.

The publish key is a secret: never an argument (it would stay in the shell
history and the CI logs) nor a file of a repository. A CI gives it in
`SEMVERSPOT_PUBLISH_KEY`; a deploy machine keeps it in its keys file,
outside the repositories (`~/.config/semverspot/keys.json`, readable by its
owner only; `%APPDATA%\semverspot\keys.json` on Windows;
`SEMVERSPOT_KEYS_FILE` to choose), one key per project and per api:

```sh
semverspot keys set chordelio      # asks for the key, never echoed
semverspot keys list               # masked: ssp_publish_…a1b2
semverspot publish --project chordelio --track web --version 1.0.24 --build 63
```

A Dart deploy tool publishes once its deploy succeeded, with
`package:semverspot/semverspot_io.dart`:

```dart
await semverSpotPublishRelease(
  project: 'chordelio', // its key in the keys file
  track: 'web',
  version: '1.0.24+63',
  apiUrl: 'https://semver-spot-api.web.app',
);
```

Without a key, or when the service refuses or does not answer, it writes
why to stderr and returns null: a deploy never fails because of SemverSpot
(`strict: true` to throw instead).

## Without the service

`SemverSpotSimulatedFetcher` runs the rule engine on rules you give it (the
demo, the tests); `semverSpotScenarios` is the table of what users see in
each case.
