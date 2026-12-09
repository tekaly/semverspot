/// The models of the api: the question of an install, the rules of a
/// project (its tracks and releases), the verdict, the lookup and the
/// publish request. All `cv` models: the same class is the JSON on the wire,
/// the document the service stores and the input of the rule engine.
library;

import 'package:cv/cv.dart';

import 'constants.dart';
import 'enums.dart';

/// Texts by language (`{'en': 'Faster search', 'fr': 'Recherche plus
/// rapide'}`), stored as a map.
typedef SemverSpotTexts = Map<String, Object?>;

/// The text of [texts] in [lang], else in [defaultLang], else the first one,
/// else null.
String? semverSpotLocalized(
  SemverSpotTexts? texts, {
  String? lang,
  String? defaultLang,
}) {
  if (texts == null || texts.isEmpty) {
    return null;
  }
  for (var candidate in [lang, defaultLang, 'en']) {
    if (candidate != null) {
      var text = texts[candidate];
      if (text is String && text.isNotEmpty) {
        return text;
      }
    }
  }
  for (var text in texts.values) {
    if (text is String && text.isNotEmpty) {
      return text;
    }
  }
  return null;
}

/// What one install asks: who it is (version, build), where it comes from
/// (platform, source, channel) and its device (OS, CPU, language).
class SemverSpotQuestion extends CvModelBase {
  /// The app key (left out when a server key is sent).
  final key = CvField<String>('key');

  /// The version, semver without build (`1.0.20`).
  final version = CvField<String>('version');

  /// The build number (`55`), a parameter of its own: a `+` in a query
  /// string decodes to a space.
  final build = CvField<int>('build');

  /// `android`, `ios`, `web`, `macos`, `windows` or `linux`.
  final platform = CvField<String>('platform');

  /// Where the install comes from (`play`, `apk`, `direct`...); the
  /// platform's default track when unset.
  final source = CvField<String>('source');

  /// The channel (`beta`); `stable` when unset.
  final channel = CvField<String>('channel');

  /// The OS version (`14`, `17.2`, `10.0.22631`); every release counts as
  /// installable when unset.
  final os = CvField<String>('os');

  /// The CPU (`x64`, `arm64`): picks the download url of a desktop track.
  final arch = CvField<String>('arch');

  /// The language of the notes and messages (`fr`).
  final lang = CvField<String>('lang');

  /// The client and its version (`dart-0.1.0`), for support.
  final sdk = CvField<String>('sdk');

  /// Set only on a check the user asked for (the version row, *Check
  /// now*): the time of the question in milliseconds since the epoch. It
  /// makes the url new, so neither the CDN, the browser cache nor a
  /// backend's cache (`SemverSpotServerClient`) answers it: the user sees
  /// a release published a minute ago. The service ignores its value. The
  /// automatic checks leave it out and share the cached answer.
  final fresh = CvField<int>('fresh');

  @override
  CvFields get fields => [
    key,
    version,
    build,
    platform,
    source,
    channel,
    os,
    arch,
    lang,
    sdk,
    fresh,
  ];
}

/// What the lookup asks: an app, optionally narrowed to a platform, a
/// source or a channel.
class SemverSpotLookupQuestion extends CvModelBase {
  /// The app key (left out when a server key is sent).
  final key = CvField<String>('key');

  /// Only the tracks of this platform.
  final platform = CvField<String>('platform');

  /// Only the tracks of this source.
  final source = CvField<String>('source');

  /// Only the tracks of this channel.
  final channel = CvField<String>('channel');

  /// The language of the notes.
  final lang = CvField<String>('lang');

  @override
  CvFields get fields => [key, platform, source, channel, lang];
}

/// Helpers to put a question in a url and back.
extension SemverSpotQueryModelExt on CvModel {
  /// The set fields of this model as query parameters (strings).
  Map<String, String> toQueryParameters() {
    var parameters = <String, String>{};
    for (var field in fields) {
      var value = field.v;
      if (value != null) {
        parameters[field.name] = '$value';
      }
    }
    return parameters;
  }
}

/// Builds a [SemverSpotQuestion] from the query [parameters] of a url
/// (unknown parameters ignored, empty ones unset).
SemverSpotQuestion semverSpotQuestionFromQuery(Map<String, String> parameters) {
  return SemverSpotQuestion()..fromMap(_nonEmpty(parameters));
}

/// Builds a [SemverSpotLookupQuestion] from the query [parameters] of a url.
SemverSpotLookupQuestion semverSpotLookupQuestionFromQuery(
  Map<String, String> parameters,
) {
  return SemverSpotLookupQuestion()..fromMap(_nonEmpty(parameters));
}

Map<String, Object?> _nonEmpty(Map<String, String> parameters) => {
  for (var entry in parameters.entries)
    if (entry.value.trim().isNotEmpty) entry.key: entry.value.trim(),
};

/// A version published on a track.
class SemverSpotRelease extends CvModelBase {
  /// The version, semver (`1.0.24`).
  final version = CvField<String>('version');

  /// The build number (`63`).
  final build = CvField<int>('build');

  /// When users can get it, ISO 8601; may be in the future (scheduled).
  /// Unset: not released yet (pending, a store review).
  final releasedAt = CvField<String>('releasedAt');

  /// The lowest OS version it runs on (`12`), or unset.
  final minOs = CvField<String>('minOs');

  /// Its notes by language.
  final notes = CvField<SemverSpotTexts>('notes');

  /// 1 to 100: the share of installs told about it; 100 when unset.
  final rollout = CvField<int>('rollout');

  /// True when held back (nobody is told about it).
  final paused = CvField<bool>('paused');

  @override
  CvFields get fields => [
    version,
    build,
    releasedAt,
    minOs,
    notes,
    rollout,
    paused,
  ];
}

/// A blocked version or range of versions, with the reason shown.
class SemverSpotBlocked extends CvModelBase {
  /// A version (`1.0.19`) or a range (`>=1.0.18 <1.0.20`).
  final range = CvField<String>('range');

  /// Why, by language ("This version can lose your setlists on save").
  final text = CvField<SemverSpotTexts>('text');

  @override
  CvFields get fields => [range, text];
}

/// A message shown to the installs of a track (a maintenance notice).
class SemverSpotMessage extends CvModelBase {
  /// `info` or `warning`.
  final level = CvField.encodedEnum('level', SemverSpotMessageLevel.values);

  /// Its title by language.
  final title = CvField<SemverSpotTexts>('title');

  /// Its body by language.
  final body = CvField<SemverSpotTexts>('body');

  /// Shown from (ISO 8601), or at once.
  final from = CvField<String>('from');

  /// Shown until (ISO 8601), or forever.
  final until = CvField<String>('until');

  /// Only for the versions in this range, or all.
  final versions = CvField<String>('versions');

  @override
  CvFields get fields => [level, title, body, from, until, versions];
}

/// Where an install comes from, its releases and its rules.
class SemverSpotTrack extends CvModelBase {
  /// Its id (`android-play`, `web`, `windows-direct`, `android-play-beta`).
  final id = CvField<String>('id');

  /// Its platform (`android`).
  final platform = CvField<String>('platform');

  /// Its source (`play`).
  final source = CvField<String>('source');

  /// Its channel; `stable` when unset.
  final channel = CvField<String>('channel');

  /// True for the track of its platform a question without source gets.
  final isDefault = CvField<bool>('default');

  /// `public` (the app key reads it, the default) or `server`.
  final access = CvField.encodedEnum('access', SemverSpotAccess.values);

  /// Below it: required.
  final minimum = CvField<String>('minimum');

  /// Below it: recommended.
  final recommendedBelow = CvField<String>('recommendedBelow');

  /// The blocked versions.
  final blocked = CvModelListField<SemverSpotBlocked>('blocked');

  /// The update link.
  final url = CvField<String>('url');

  /// The update link per CPU (`{'x64': ..., 'arm64': ...}`), desktop.
  final urls = CvField<Map<String, Object?>>('urls');

  /// What the update button does; by the source when unset (`web`
  /// reloads, `apk` and desktop sources download, stores open the store).
  final action = CvField.encodedEnum('action', SemverSpotAction.values);

  /// How versions compare; semver when unset.
  final compare = CvField.encodedEnum('compare', SemverSpotCompare.values);

  /// Seconds before a client asks again; 6 hours when unset.
  final ttl = CvField<int>('ttl');

  /// Its releases.
  final releases = CvModelListField<SemverSpotRelease>('releases');

  /// Its messages.
  final messages = CvModelListField<SemverSpotMessage>('messages');

  @override
  CvFields get fields => [
    id,
    platform,
    source,
    channel,
    isDefault,
    access,
    minimum,
    recommendedBelow,
    blocked,
    url,
    urls,
    action,
    compare,
    ttl,
    releases,
    messages,
  ];
}

/// The rules of an app: everything the check and the lookup need (the
/// document the service compiles after each change).
class SemverSpotProject extends CvModelBase {
  /// Its name (`Chordelio`).
  final name = CvField<String>('name');

  /// The language of its texts when the question's is missing.
  final defaultLang = CvField<String>('defaultLang');

  /// True when its paid period is over: every verdict is `ok`.
  final inactive = CvField<bool>('inactive');

  /// True when its owner (or the service) turned every verdict to `ok`
  /// (the kill switch).
  final suspended = CvField<bool>('suspended');

  /// Its tracks.
  final tracks = CvModelListField<SemverSpotTrack>('tracks');

  @override
  CvFields get fields => [name, defaultLang, inactive, suspended, tracks];
}

/// The newest release an install can run, as the verdict and the lookup
/// give it.
class SemverSpotLatest extends CvModelBase {
  /// Its version with build (`1.0.24+63`).
  final version = CvField<String>('version');

  /// When it was released, ISO 8601.
  final releasedAt = CvField<String>('releasedAt');

  /// Its notes, in the language asked.
  final notes = CvField<String>('notes');

  /// What the update button does.
  final action = CvField.encodedEnum('action', SemverSpotAction.values);

  /// The update link (for the CPU asked, on a desktop track).
  final url = CvField<String>('url');

  /// The update link per CPU (lookup of a desktop track).
  final urls = CvField<Map<String, Object?>>('urls');

  /// 1 to 100: the share of installs told about it.
  final rollout = CvField<int>('rollout');

  /// The lowest OS version it runs on.
  final minOs = CvField<String>('minOs');

  @override
  CvFields get fields => [
    version,
    releasedAt,
    notes,
    action,
    url,
    urls,
    rollout,
    minOs,
  ];
}

/// A message as the verdict gives it, in the language asked.
class SemverSpotVerdictMessage extends CvModelBase {
  /// `info` or `warning`.
  final level = CvField.encodedEnum('level', SemverSpotMessageLevel.values);

  /// Its title.
  final title = CvField<String>('title');

  /// Its body.
  final body = CvField<String>('body');

  /// Shown until (ISO 8601), or unset.
  final until = CvField<String>('until');

  @override
  CvFields get fields => [level, title, body, until];
}

/// The answer to a question: what this install should do.
class SemverSpotVerdict extends CvModelBase {
  /// `ok`, `available`, `recommended` or `required`; a status a client does
  /// not know reads as unset and counts as `ok`.
  final status = CvField.encodedEnum('status', SemverSpotStatus.values);

  /// Why, for `required` and `recommended`.
  final reason = CvField.encodedEnum('reason', SemverSpotReason.values);

  /// The reason of a blocked version, in the language asked.
  final blockedText = CvField<String>('blockedText');

  /// The version asked about, with build (`1.0.20+55`).
  final current = CvField<String>('current');

  /// The track that answered (`android-play`).
  final track = CvField<String>('track');

  /// The newest release this install can run, or unset.
  final latest = CvModelField<SemverSpotLatest>('latest');

  /// The track's minimum (for an About screen).
  final minimum = CvField<String>('minimum');

  /// A message to show, or unset.
  final message = CvModelField<SemverSpotVerdictMessage>('message');

  /// Seconds before asking again.
  final ttl = CvField<int>('ttl');

  /// True when the install is newer than any release (a beta, a dev build).
  final ahead = CvField<bool>('ahead');

  /// True when the project's paid period is over (the status is `ok`).
  final inactive = CvField<bool>('inactive');

  /// True when every verdict of the project is turned to `ok` (kill switch).
  final suspended = CvField<bool>('suspended');

  @override
  CvFields get fields => [
    status,
    reason,
    blockedText,
    current,
    track,
    latest,
    minimum,
    message,
    ttl,
    ahead,
    inactive,
    suspended,
  ];
}

/// The latest release of one track, in the lookup.
class SemverSpotLookupTrack extends CvModelBase {
  /// The track id (`android-play`).
  final track = CvField<String>('track');

  /// Its platform.
  final platform = CvField<String>('platform');

  /// Its source.
  final source = CvField<String>('source');

  /// Its channel.
  final channel = CvField<String>('channel');

  /// Its newest released release, or unset.
  final latest = CvModelField<SemverSpotLatest>('latest');

  /// Its minimum, or unset.
  final minimum = CvField<String>('minimum');

  @override
  CvFields get fields => [track, platform, source, channel, latest, minimum];
}

/// The answer of the lookup: the latest release of each track an app shows.
class SemverSpotLookup extends CvModelBase {
  /// The app's name.
  final name = CvField<String>('name');

  /// Its tracks.
  final tracks = CvModelListField<SemverSpotLookupTrack>('tracks');

  /// Seconds before asking again.
  final ttl = CvField<int>('ttl');

  @override
  CvFields get fields => [name, tracks, ttl];
}

/// What a deploy tool publishes.
class SemverSpotPublishRequest extends CvModelBase {
  /// The track id (`web`).
  final track = CvField<String>('track');

  /// The version (`1.0.24`).
  final version = CvField<String>('version');

  /// The build number (`63`).
  final build = CvField<int>('build');

  /// True when not live yet (a store build waiting for its review): a
  /// later release request makes it live.
  final pending = CvField<bool>('pending');

  /// When users can get it (ISO 8601), now when unset.
  final releasedAt = CvField<String>('releasedAt');

  /// The lowest OS version it runs on.
  final minOs = CvField<String>('minOs');

  /// Its notes by language.
  final notes = CvField<SemverSpotTexts>('notes');

  /// 1 to 100: the share of installs told about it.
  final rollout = CvField<int>('rollout');

  /// A new minimum for the track, set in the same request.
  final minimum = CvField<String>('minimum');

  @override
  CvFields get fields => [
    track,
    version,
    build,
    pending,
    releasedAt,
    minOs,
    notes,
    rollout,
    minimum,
  ];
}

/// What a deploy tool posts to make a pending release live.
class SemverSpotReleaseRequest extends CvModelBase {
  /// The track id.
  final track = CvField<String>('track');

  /// The version (`1.0.24`).
  final version = CvField<String>('version');

  /// The build number.
  final build = CvField<int>('build');

  /// When users can get it (ISO 8601), now when unset.
  final releasedAt = CvField<String>('releasedAt');

  @override
  CvFields get fields => [track, version, build, releasedAt];
}

/// The answer to a publish or release request.
class SemverSpotPublishResult extends CvModelBase {
  /// The track id.
  final track = CvField<String>('track');

  /// The version with build.
  final version = CvField<String>('version');

  /// True when the release is live.
  final live = CvField<bool>('live');

  @override
  CvFields get fields => [track, version, live];
}

/// The body of an error answer.
class SemverSpotErrorBody extends CvModelBase {
  /// What went wrong (`unknown_key`, `bad_request`...).
  final error = CvField<String>('error');

  /// A sentence for a developer.
  final message = CvField<String>('message');

  @override
  CvFields get fields => [error, message];
}

var _buildersInitialized = false;

/// Registers the builders of every model of this package (idempotent).
void initSemverSpotBuilders() {
  if (_buildersInitialized) {
    return;
  }
  _buildersInitialized = true;
  cvAddConstructors([
    SemverSpotQuestion.new,
    SemverSpotLookupQuestion.new,
    SemverSpotRelease.new,
    SemverSpotBlocked.new,
    SemverSpotMessage.new,
    SemverSpotTrack.new,
    SemverSpotProject.new,
    SemverSpotLatest.new,
    SemverSpotVerdictMessage.new,
    SemverSpotVerdict.new,
    SemverSpotLookupTrack.new,
    SemverSpotLookup.new,
    SemverSpotPublishRequest.new,
    SemverSpotReleaseRequest.new,
    SemverSpotPublishResult.new,
    SemverSpotErrorBody.new,
  ]);
}

/// Helpers on a track.
extension SemverSpotTrackExt on SemverSpotTrack {
  /// Its channel, `stable` when unset.
  String get channelOrDefault => channel.v ?? semverSpotDefaultChannel;

  /// Its access, public when unset.
  SemverSpotAccess get accessOrDefault => access.v ?? SemverSpotAccess.public;

  /// How its versions compare, semver when unset.
  SemverSpotCompare get compareOrDefault =>
      compare.v ?? SemverSpotCompare.semver;

  /// Its check interval, 6 hours when unset.
  int get ttlOrDefault => ttl.v ?? semverSpotDefaultTtl;

  /// What its update button does, from [action] or else its source.
  SemverSpotAction get actionOrDefault {
    var action = this.action.v;
    if (action != null) {
      return action;
    }
    switch (source.v) {
      case 'web':
        return SemverSpotAction.reload;
      case 'play' || 'appstore' || 'testflight' || 'msstore':
        return SemverSpotAction.store;
      default:
        return platform.v == 'web'
            ? SemverSpotAction.reload
            : SemverSpotAction.download;
    }
  }

  /// The update link for [arch] (its `urls` entry), else [url].
  String? urlFor(String? arch) {
    var urls = this.urls.v;
    if (arch != null && urls != null) {
      var archUrl = urls[arch];
      if (archUrl is String && archUrl.isNotEmpty) {
        return archUrl;
      }
    }
    return url.v;
  }
}

/// The id of the track of [platform], [source] and [channel]:
/// `<platform>-<source>`, `-<channel>` added when not stable; `web` for
/// the web.
String semverSpotTrackId({
  required String platform,
  String? source,
  String? channel,
}) {
  var parts = <String>[platform];
  if (source != null && source != platform) {
    parts.add(source);
  }
  if (channel != null && channel != semverSpotDefaultChannel) {
    parts.add(channel);
  }
  return parts.join('-');
}
