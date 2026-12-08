/// The closed sets of values of the api, stored and sent by their name.
library;

/// The verdict for one install.
enum SemverSpotStatus {
  /// Up to date, ahead, unknown track, inactive project: nothing to show.
  ok,

  /// A newer release this install can run (within its rollout).
  available,

  /// Below the track's "recommended below": shown at each start.
  recommended,

  /// Below the minimum, or a blocked version: the app cannot be used.
  required,
}

/// Why a verdict is [SemverSpotStatus.required] or
/// [SemverSpotStatus.recommended].
enum SemverSpotReason {
  /// Below the track's minimum.
  minimum,

  /// The version is blocked (its text says why).
  blocked,

  /// Required, but no release this device can run (its OS is too old).
  os,

  /// Below the track's "recommended below".
  recommended,
}

/// What the update button does.
enum SemverSpotAction {
  /// Open the store listing.
  store,

  /// Open the download url in the browser.
  download,

  /// Reload the page (web).
  reload,

  /// Nothing to do (no release this device can run).
  none,
}

/// Who may read a track.
enum SemverSpotAccess {
  /// The app key reads it (direct from the app or a page).
  public,

  /// A server key only (through the app's own backend).
  server,
}

/// How the versions of a track compare.
enum SemverSpotCompare {
  /// Semver with its build (`1.4.2+57 < 1.4.2+58`).
  semver,

  /// The build number only (Android `versionCode`).
  build,
}

/// The level of a message.
enum SemverSpotMessageLevel {
  /// An announcement.
  info,

  /// A maintenance notice, a known problem.
  warning,
}

/// What a client shows for a verdict (decided by the client, see
/// `SemverSpotClient.promptFor`).
enum SemverSpotPrompt {
  /// Nothing.
  none,

  /// A banner (web updates, messages).
  banner,

  /// A dialog (update available or recommended).
  dialog,

  /// A full page that blocks the app (update required).
  page,
}
