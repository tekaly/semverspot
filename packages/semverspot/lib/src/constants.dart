/// The api of the service: paths, headers, key prefixes and the defaults
/// every client shares.
library;

/// The api host compiled into the apps. A placeholder until the domain is
/// chosen (spec §9.2): an app passes its own `apiUrl` meanwhile.
const semverSpotDefaultApiUrl = 'https://api.semverspot.example';

/// The path of the check: one install asks for its verdict.
const semverSpotCheckPath = '/v1/check';

/// The path of the lookup: the latest release of each track of an app.
const semverSpotLatestPath = '/v1/latest';

/// The path a deploy tool posts a release to (publish key).
const semverSpotPublishPath = '/v1/publish';

/// The path a deploy tool posts to make a pending release live.
const semverSpotReleasePath = '/v1/release';

/// The prefix of an app key: public, compiled into an app or a page.
const semverSpotAppKeyPrefix = 'ssp_app_';

/// The prefix of a server key: secret, held by the app's own backend.
const semverSpotServerKeyPrefix = 'ssp_server_';

/// The prefix of a publish key: secret, held by the deploy tools.
const semverSpotPublishKeyPrefix = 'ssp_publish_';

/// The default number of seconds before a client asks again (6 hours).
const semverSpotDefaultTtl = 21600;

/// The default time a client waits for an answer before it lets the app run.
const semverSpotDefaultTimeout = Duration(seconds: 3);

/// The default channel of a track.
const semverSpotDefaultChannel = 'stable';

/// The platforms a question may name.
const semverSpotPlatforms = [
  'android',
  'ios',
  'web',
  'macos',
  'windows',
  'linux',
];

/// The sources a question may name (where an install comes from).
const semverSpotSources = [
  'play',
  'appstore',
  'apk',
  'testflight',
  'msstore',
  'direct',
  'setup',
  'zip',
  'deb',
  'targz',
  'snap',
  'flathub',
  'web',
];

/// The query parameter of the app key.
const semverSpotKeyParam = 'key';
