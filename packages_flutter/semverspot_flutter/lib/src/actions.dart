/// What the update button does: open the store or the download link, reload
/// the page.
library;

import 'package:flutter/foundation.dart';
import 'package:semverspot/semverspot.dart';
import 'package:url_launcher/url_launcher.dart';

/// Runs the update action of [verdict] (open its link, reload the page).
/// An app or the demo gives its own to intercept it.
typedef SemverSpotActionHandler =
    Future<void> Function(SemverSpotVerdict verdict);

/// The default update action: reloads the page for `reload` on the web,
/// opens the link of the latest release in its app (the store) or the
/// browser otherwise, does nothing without a link.
Future<void> semverSpotDefaultAction(SemverSpotVerdict verdict) async {
  var latest = verdict.latest.v;
  var action = latest?.action.v;
  if (action == SemverSpotAction.none) {
    return;
  }
  if (action == SemverSpotAction.reload && kIsWeb) {
    await launchUrl(Uri.base, webOnlyWindowName: '_self');
    return;
  }
  var url = latest?.url.v;
  if (url == null) {
    if (kIsWeb) {
      await launchUrl(Uri.base, webOnlyWindowName: '_self');
    }
    return;
  }
  await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
}
