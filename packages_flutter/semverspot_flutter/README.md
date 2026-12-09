# semverspot_flutter

SemverSpot for Flutter apps: a gate that checks the version of the app at
start and on resume, then shows the update dialog, the reload banner on the
web or the blocking page when the update is required; an About row and a
settings row. English and French. Built on `semverspot` (re-exported).

Not on pub.dev: an app takes it from git (`tekaly/semverspot`). The service
is not open to other apps yet; its api is https://semver-spot-api.web.app.

## In an app

```dart
import 'package:flutter/material.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';
// The app's sdb factory, on every platform (or sdbFactoryWeb of
// package:idb_shim/sdb/sdb.dart for a web only app).
import 'package:tekartik_app_flutter_idb/sdb.dart';

final semverSpot = SemverSpotClient(
  appKey: 'ssp_app_...', // public, like a Firebase api key
  // The last verdict and the snoozes survive a restart: a database
  // (`semverspot.db` by default) of the app's own sdb factory.
  store: SemverSpotSdbStore(
    sdbFactory: getSdbFactory(packageName: 'com.example.app'),
  ),
  info: const SemverSpotInfo(
    version: '1.0.20+55', // the running version (package_info_plus)
    platform: 'android',
    source: 'play',
  ),
);

void main() {
  runApp(
    MaterialApp(
      builder: (context, child) =>
          SemverSpotGate(client: semverSpot, child: child!),
      home: const HomeScreen(),
    ),
  );
}
```

Below the gate, `SemverSpotAboutTile` shows the version and what the last
check found; a tap checks again and answers. `SemverSpotSettingsTile` shows
the opt in and *Check for updates*, its *Check now* answers the same way;
`SemverSpotGate.of(context)` gives the controller (`checkNow()`). These two
taps ask past every cache (`checkNow(fresh: true)`): a release published a
minute ago is seen, where the automatic checks (start, back to the app) may
get an answer up to 5 minutes old from the CDN.

The answer is the gate's dialog, banner or required page when the verdict
calls for one, else a line at the bottom of the screen with the update
button when there is an update (snoozed or skipped). The words are the same
in every app, English and French (`semverSpotCheckWords`): *up to date*,
*newer than the latest release*, *update available (1.1.0)*, *update
recommended*, *update required*, *could not check*, *update checks are
off*. Another button of an app gives the same answer with
`semverSpotCheckAndReport(context)`.

## The example

`example/` is the SemverSpot demo: the rules of a simulated server, a demo
app in a phone, desktop or browser frame showing the real dialogs of this
package, and the exchange between them. With `?api=<api url>&key=<app key>`
in its link it asks a real api instead (a playground): change the version,
the platform or the source of the app and see what its users would see.
Its demo device keeps its values in a `SemverSpotSdbStore` (the browser's
IndexedDB on the web), emptied at each fresh install.

A walkthrough of the demo: [`example/README.md`](example/README.md). Try it
on its own (no api, no database): https://tkhostelio-dev.web.app/semverspot_demo/.
