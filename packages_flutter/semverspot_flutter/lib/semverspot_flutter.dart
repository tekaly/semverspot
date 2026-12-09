/// SemverSpot for Flutter apps: [SemverSpotGate] checks the version at start
/// and on resume and shows the update dialog, the web banner or the
/// required page; [SemverSpotAboutTile] and [SemverSpotSettingsTile] for the
/// About and settings screens; [SemverSpotSdbStore] keeps the client's
/// values on the device (an sdb database). English and French.
///
/// Re-exports the core package (`package:semverspot/semverspot.dart`).
library;

export 'package:semverspot/semverspot.dart';

export 'src/actions.dart' show SemverSpotActionHandler, semverSpotDefaultAction;
export 'src/gate.dart'
    show SemverSpotGate, SemverSpotGateBuilder, SemverSpotGateController;
export 'src/store.dart'
    show SemverSpotKvStore, SemverSpotSdbStore, semverSpotSdbStoreDefaultName;
export 'src/texts.dart' show SemverSpotFlutterTexts;
export 'src/tiles.dart'
    show
        SemverSpotAboutTile,
        SemverSpotSettingsTile,
        semverSpotCheckAndReport,
        semverSpotCheckWords,
        semverSpotFormatTime;
export 'src/widgets.dart'
    show
        SemverSpotBanner,
        SemverSpotDialog,
        SemverSpotRequiredPage,
        semverSpotActionLabel;
