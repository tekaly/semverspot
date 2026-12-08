# semverspot

Tell an app whether a newer version is out, recommended or required, and
where to get it; read the latest version of any app. Pure Dart: the VM,
Flutter (see `semverspot_flutter` for the widgets) and the web.

Not on pub.dev: an app takes it from git (`tekaly/semverspot`). The service
is not open yet (its api url is a placeholder).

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

## Through your own backend

A track may be readable with the secret server key only (a beta for your
testers). Your backend asks with `SemverSpotServerClient(serverKey: ...)`
(answers kept 5 minutes) and returns the verdict as it is; the app asks your
backend through a `SemverSpotFunctionFetcher`.

## In a deploy tool

```sh
SEMVERSPOT_PUBLISH_KEY=ssp_publish_... dart run semverspot:semverspot \
  publish --track web --version 1.0.24 --build 63
semverspot publish --track android-play --version 1.0.24 --build 63 --pending
semverspot release --track android-play --version 1.0.24 --build 63
```

or `SemverSpotPublishClient(publishKey: ...)` from Dart.

## Without the service

`SemverSpotSimulatedFetcher` runs the rule engine on rules you give it (the
demo, the tests); `semverSpotScenarios` is the table of what users see in
each case.
