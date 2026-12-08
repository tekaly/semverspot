/// The SemverSpot demo: no server, the rule engine runs in the page.
///
/// The url is the installed app:
/// `/?v=1.0.0&p=android&s=play&os=13&l=fr&scenario=available`.
///
/// The live mode, a playground on a real api: the same device and dialogs,
/// the questions sent to `api` with the app key `key` (public) of a project
/// whose rules its console edits:
/// `/?api=https://<api host>&key=ssp_app_...&v=1.0.0&p=android&s=play`, or
/// from the build:
///
/// ```sh
/// flutter run -d chrome --dart-define=SEMVERSPOT_API_URL=https://<api host> \
///   --dart-define=SEMVERSPOT_APP_KEY=ssp_app_...
/// ```
///
/// A server key (for *Through the backend*) is typed in the page only.
///
/// `main_demo.dart` is the same demo without any api nor database.
library;

import 'package:flutter/foundation.dart';
import 'package:idb_shim/sdb/sdb.dart';

import 'src/demo_run.dart';

Future<void> main() => runDemo(
  // The values of the demo device: in the browser's IndexedDB on the web
  // (the site's own); elsewhere in a memory database, as the demo starts
  // each device as a fresh install anyway. A real app gives its own
  // factory, scoped to it (getSdbFactory of tekartik_app_flutter_idb).
  sdbFactory: kIsWeb ? sdbFactoryWeb : newSdbFactoryMemory(),
);
