/// The SemverSpot demo on its own: the simulated server only (the rule
/// engine runs in the page), no api, no Firebase, no database (the demo
/// device keeps its values in memory; a reload is a fresh install). The
/// live mode is not offered and an `api=` in the link is ignored.
///
/// ```sh
/// flutter run -d chrome -t lib/main_demo.dart
/// ```
library;

import 'src/demo_run.dart';

Future<void> main() => runDemo(liveAllowed: false);
