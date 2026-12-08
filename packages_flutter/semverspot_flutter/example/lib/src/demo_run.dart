import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:idb_shim/sdb/sdb.dart';
import 'package:material_ui/material_ui.dart';
import 'package:semverspot_flutter/semverspot_flutter.dart';

import 'demo_controller.dart';
import 'demo_page.dart';

/// Sets the page's location to [uri] (the state of the demo), on the web.
void _setLocation(Uri uri) {
  if (kIsWeb) {
    unawaited(SystemNavigator.routeInformationUpdated(uri: uri, replace: true));
  }
}

/// Runs the demo of the page's url: the device keeps its values in a
/// database of [sdbFactory] (in memory when null); without [liveAllowed]
/// it never asks a real api.
Future<void> runDemo({SdbFactory? sdbFactory, bool liveAllowed = true}) async {
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  initSemverSpotBuilders();
  var demo = DemoController.fromUri(
    Uri.base,
    onUri: _setLocation,
    browserLang: PlatformDispatcher.instance.locale.languageCode,
    sdbFactory: sdbFactory,
    liveAllowed: liveAllowed,
  );
  runApp(DemoApp(demo: demo));
  await demo.init();
}
