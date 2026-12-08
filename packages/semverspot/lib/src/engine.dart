/// The rule engine: the verdict of a question, the lookup, the validation of
/// a track and the verdict preview. Pure functions of the rules, the
/// question and the time: the service, the console's preview, the clients
/// and the demo run this same code.
library;

import 'package:pub_semver/pub_semver.dart';

import 'enums.dart';
import 'models.dart';
import 'version.dart';

/// A verdict and the steps that decided it (for the demo and the console).
class SemverSpotEvaluation {
  /// The verdict.
  final SemverSpotVerdict verdict;

  /// The steps of the evaluation, in order, in English (`1. track
  /// android-play`, `7. 1.0.0 < 1.1.0: available`).
  final List<String> trace;

  /// A [verdict] and its [trace].
  const SemverSpotEvaluation({required this.verdict, required this.trace});
}

class _Candidate {
  final SemverSpotRelease release;
  final Version version;

  _Candidate(this.release, this.version);
}

/// The tracks of [project] a key reads: every track with [serverAccess] (a
/// server key), the public ones otherwise.
List<SemverSpotTrack> semverSpotReadableTracks(
  SemverSpotProject project, {
  bool serverAccess = false,
}) {
  return [
    for (var track in project.tracks.v ?? <SemverSpotTrack>[])
      if (serverAccess || track.accessOrDefault == SemverSpotAccess.public)
        track,
  ];
}

/// The track of [project] that answers [question] among those the key reads
/// ([serverAccess]): same platform, source and channel; without source, the
/// default track of the platform (else its only track of that channel).
SemverSpotTrack? semverSpotFindTrack(
  SemverSpotProject project,
  SemverSpotQuestion question, {
  bool serverAccess = false,
}) {
  var platform = question.platform.v;
  if (platform == null) {
    return null;
  }
  var channel = question.channel.v ?? 'stable';
  var candidates = [
    for (var track in semverSpotReadableTracks(
      project,
      serverAccess: serverAccess,
    ))
      if (track.platform.v == platform && track.channelOrDefault == channel)
        track,
  ];
  var source = question.source.v;
  if (source != null) {
    for (var track in candidates) {
      if (track.source.v == source) {
        return track;
      }
    }
    return null;
  }
  for (var track in candidates) {
    if (track.isDefault.v ?? false) {
      return track;
    }
  }
  return candidates.length == 1 ? candidates.first : null;
}

DateTime? _parseDate(String? text) =>
    text == null ? null : DateTime.tryParse(text);

/// True when [release] is released at [now] (its date passed, not paused).
bool semverSpotIsReleased(SemverSpotRelease release, DateTime now) {
  if (release.paused.v ?? false) {
    return false;
  }
  var releasedAt = _parseDate(release.releasedAt.v);
  return releasedAt != null && !releasedAt.isAfter(now);
}

List<_Candidate> _sortedReleased(SemverSpotTrack track, DateTime now) {
  var compare = track.compareOrDefault;
  var list = <_Candidate>[];
  for (var release in track.releases.v ?? <SemverSpotRelease>[]) {
    if (!semverSpotIsReleased(release, now)) {
      continue;
    }
    var version = semverSpotTryParseVersion(
      release.version.v,
      build: release.build.v,
    );
    if (version != null) {
      list.add(_Candidate(release, version));
    }
  }
  list.sort(
    (a, b) => semverSpotCompareVersions(a.version, b.version, compare: compare),
  );
  return list;
}

bool _osAllows(SemverSpotRelease release, String? os) {
  var minOs = release.minOs.v;
  if (os == null || minOs == null) {
    return true;
  }
  return semverSpotCompareOs(os, minOs) >= 0;
}

SemverSpotLatest _latestOf(
  SemverSpotTrack track,
  _Candidate candidate, {
  String? lang,
  String? defaultLang,
  String? arch,
  bool allUrls = false,
}) {
  var release = candidate.release;
  var latest = SemverSpotLatest()
    ..version.v = candidate.version.toString()
    ..releasedAt.v = release.releasedAt.v
    ..action.v = track.actionOrDefault;
  var notes = semverSpotLocalized(
    release.notes.v,
    lang: lang,
    defaultLang: defaultLang,
  );
  if (notes != null) {
    latest.notes.v = notes;
  }
  var url = track.urlFor(arch);
  if (url != null) {
    latest.url.v = url;
  }
  var urls = track.urls.v;
  if (allUrls && urls != null && urls.isNotEmpty) {
    latest.urls.v = urls;
  }
  var rollout = release.rollout.v;
  if (rollout != null && rollout < 100) {
    latest.rollout.v = rollout;
  }
  if (release.minOs.v != null) {
    latest.minOs.v = release.minOs.v;
  }
  return latest;
}

SemverSpotVerdictMessage? _messageFor(
  SemverSpotTrack track,
  Version current,
  DateTime now, {
  String? lang,
  String? defaultLang,
}) {
  for (var message in track.messages.v ?? <SemverSpotMessage>[]) {
    var from = _parseDate(message.from.v);
    var until = _parseDate(message.until.v);
    if (from != null && now.isBefore(from)) {
      continue;
    }
    if (until != null && !now.isBefore(until)) {
      continue;
    }
    var versions = message.versions.v;
    if (versions != null) {
      try {
        if (!semverSpotRangeAllows(versions, current)) {
          continue;
        }
      } on FormatException {
        continue;
      }
    }
    var verdictMessage = SemverSpotVerdictMessage()
      ..level.v = message.level.v ?? SemverSpotMessageLevel.info;
    var title = semverSpotLocalized(
      message.title.v,
      lang: lang,
      defaultLang: defaultLang,
    );
    var body = semverSpotLocalized(
      message.body.v,
      lang: lang,
      defaultLang: defaultLang,
    );
    if (title != null) {
      verdictMessage.title.v = title;
    }
    if (body != null) {
      verdictMessage.body.v = body;
    }
    if (message.until.v != null) {
      verdictMessage.until.v = message.until.v;
    }
    return verdictMessage;
  }
  return null;
}

/// The verdict of [question] on the rules of [project] at [now] (spec §3.4):
/// the track, the project state, the installable releases, a blocked
/// version, the minimum, the "recommended below", a newer release.
///
/// [serverAccess] is true for a question asked with a server key (every
/// track readable). The rollout is not applied here: the answer is the same
/// for every install (cacheable), each client compares it with its bucket.
SemverSpotEvaluation semverSpotEvaluate({
  required SemverSpotProject project,
  required SemverSpotQuestion question,
  required DateTime now,
  bool serverAccess = false,
}) {
  var trace = <String>[];
  var verdict = SemverSpotVerdict();
  var lang = question.lang.v;
  var defaultLang = project.defaultLang.v;

  SemverSpotEvaluation done(SemverSpotStatus status, String step) {
    verdict.status.v = status;
    trace.add(step);
    return SemverSpotEvaluation(verdict: verdict, trace: trace);
  }

  var current = semverSpotTryParseVersion(
    question.version.v,
    build: question.build.v,
  );
  if (current == null) {
    return done(
      SemverSpotStatus.ok,
      '0. version "${question.version.v}" not semver: ok',
    );
  }
  verdict.current.v = current.toString();

  // 1. The track.
  var track = semverSpotFindTrack(
    project,
    question,
    serverAccess: serverAccess,
  );
  if (track == null) {
    return done(
      SemverSpotStatus.ok,
      '1. no track for ${question.platform.v}'
      '${question.source.v == null ? '' : ' ${question.source.v}'}'
      '${question.channel.v == null ? '' : ' ${question.channel.v}'}: ok',
    );
  }
  var compare = track.compareOrDefault;
  verdict.track.v = track.id.v;
  verdict.ttl.v = track.ttlOrDefault;
  if (track.minimum.v != null) {
    verdict.minimum.v = track.minimum.v;
  }
  trace.add('1. track ${track.id.v}');

  var message = _messageFor(
    track,
    current,
    now,
    lang: lang,
    defaultLang: defaultLang,
  );
  if (message != null) {
    verdict.message.v = message;
  }

  // 2. The project state.
  if (project.suspended.v ?? false) {
    verdict.suspended.v = true;
    return done(SemverSpotStatus.ok, '2. project suspended: ok');
  }
  if (project.inactive.v ?? false) {
    verdict.inactive.v = true;
    return done(SemverSpotStatus.ok, '2. project inactive: ok');
  }

  // 3. The installable releases.
  var released = _sortedReleased(track, now);
  var os = question.os.v;
  var installable = [
    for (var candidate in released)
      if (_osAllows(candidate.release, os)) candidate,
  ];
  var latest = installable.isEmpty ? null : installable.last;
  if (latest != null) {
    verdict.latest.v = _latestOf(
      track,
      latest,
      lang: lang,
      defaultLang: defaultLang,
      arch: question.arch.v,
    );
  }
  trace.add(
    '3. ${released.length} released, ${installable.length} installable'
    '${os == null ? '' : ' on OS $os'}'
    '${latest == null ? '' : ', latest ${latest.version}'}',
  );

  // An install that does not know its build (no `+55`, no `build`) is the
  // same as any build of its version.
  var ignoreBuild =
      current.build.isEmpty && compare == SemverSpotCompare.semver;
  int cmp(Version a, Version b) => ignoreBuild
      ? semverSpotWithoutBuild(a).compareTo(semverSpotWithoutBuild(b))
      : semverSpotCompareVersions(a, b, compare: compare);
  var hasInstallableAbove = latest != null && cmp(current, latest.version) < 0;
  var hasReleasedAbove =
      released.isNotEmpty && cmp(current, released.last.version) < 0;

  SemverSpotEvaluation required(SemverSpotReason reason, String step) {
    if (hasInstallableAbove) {
      verdict.reason.v = reason;
      return done(SemverSpotStatus.required, step);
    }
    verdict.reason.v = hasReleasedAbove ? SemverSpotReason.os : reason;
    var latestValue = verdict.latest.v;
    if (latestValue != null) {
      latestValue.action.v = SemverSpotAction.none;
    } else {
      verdict.latest.v = SemverSpotLatest()..action.v = SemverSpotAction.none;
    }
    return done(
      SemverSpotStatus.required,
      '$step, no installable release above: ${verdict.reason.v!.name}',
    );
  }

  // 4. A blocked version.
  for (var blocked in track.blocked.v ?? <SemverSpotBlocked>[]) {
    var range = blocked.range.v;
    if (range == null) {
      continue;
    }
    bool allows;
    try {
      allows = semverSpotRangeAllows(range, current);
    } on FormatException {
      continue;
    }
    if (allows) {
      var text = semverSpotLocalized(
        blocked.text.v,
        lang: lang,
        defaultLang: defaultLang,
      );
      if (text != null) {
        verdict.blockedText.v = text;
      }
      return required(SemverSpotReason.blocked, '4. $current blocked ($range)');
    }
  }

  // 5. Below the minimum.
  var minimum = semverSpotTryParseVersion(track.minimum.v);
  if (minimum != null && cmp(current, minimum) < 0) {
    return required(SemverSpotReason.minimum, '5. $current < minimum $minimum');
  }

  // 6. Below "recommended below".
  var recommendedBelow = semverSpotTryParseVersion(track.recommendedBelow.v);
  if (recommendedBelow != null && cmp(current, recommendedBelow) < 0) {
    verdict.reason.v = SemverSpotReason.recommended;
    return done(
      SemverSpotStatus.recommended,
      '6. $current < recommended below $recommendedBelow: recommended',
    );
  }

  // 7. Below the latest installable.
  if (hasInstallableAbove) {
    return done(
      SemverSpotStatus.available,
      '7. $current < ${latest.version}: available',
    );
  }

  // 8. Up to date or ahead.
  if (released.isNotEmpty && cmp(current, released.last.version) > 0) {
    verdict.ahead.v = true;
    return done(
      SemverSpotStatus.ok,
      '8. $current > newest ${released.last.version}: ok, ahead',
    );
  }
  return done(SemverSpotStatus.ok, '8. up to date: ok');
}

/// The lookup of [project] at [now] (spec §3.8): the newest released
/// release of each track the key reads ([serverAccess]), narrowed by
/// [question]. An inactive or suspended project still answers.
SemverSpotLookup semverSpotLookup({
  required SemverSpotProject project,
  required DateTime now,
  SemverSpotLookupQuestion? question,
  bool serverAccess = false,
}) {
  var lookup = SemverSpotLookup()
    ..name.v = project.name.v
    ..tracks.v = [];
  var ttl = 0;
  for (var track in semverSpotReadableTracks(
    project,
    serverAccess: serverAccess,
  )) {
    if (question?.platform.v != null &&
        question!.platform.v != track.platform.v) {
      continue;
    }
    if (question?.source.v != null && question!.source.v != track.source.v) {
      continue;
    }
    if (question?.channel.v != null &&
        question!.channel.v != track.channelOrDefault) {
      continue;
    }
    var released = _sortedReleased(track, now);
    var lookupTrack = SemverSpotLookupTrack()
      ..track.v = track.id.v
      ..platform.v = track.platform.v
      ..source.v = track.source.v
      ..channel.v = track.channelOrDefault;
    if (released.isNotEmpty) {
      lookupTrack.latest.v = _latestOf(
        track,
        released.last,
        lang: question?.lang.v,
        defaultLang: project.defaultLang.v,
        allUrls: true,
      );
    }
    if (track.minimum.v != null) {
      lookupTrack.minimum.v = track.minimum.v;
    }
    lookup.tracks.v!.add(lookupTrack);
    if (ttl == 0 || track.ttlOrDefault < ttl) {
      ttl = track.ttlOrDefault;
    }
  }
  lookup.ttl.v = ttl == 0 ? 21600 : ttl;
  return lookup;
}

/// A mistake in the rules of a track, found before saving (spec §4): a
/// mistake there locks users out.
enum SemverSpotRuleError {
  /// The track id is not `[a-z0-9-]`, 1 to 40 characters.
  invalidTrackId,

  /// The platform is not one the api knows.
  invalidPlatform,

  /// A version is not semver.
  invalidVersion,

  /// A blocked range or a message range cannot be parsed.
  invalidRange,

  /// Two releases with the same version.
  duplicateRelease,

  /// The minimum is above the newest released version (nobody could get
  /// it: the store review lag).
  minimumAboveNewest,

  /// The "recommended below" is above the newest released version.
  recommendedAboveNewest,

  /// A blocked range contains the newest release.
  blockedNewest,

  /// A minimum or a blocked range, but no url and no action `none`.
  requiredWithoutUrl,

  /// A url that is neither https nor a store scheme.
  urlNotHttps,

  /// A rollout outside 1 to 100.
  invalidRollout,
}

final _trackIdRegExp = RegExp(r'^[a-z0-9][a-z0-9-]{0,39}$');

bool _isAllowedUrl(String url) {
  var uri = Uri.tryParse(url);
  if (uri == null) {
    return false;
  }
  return const [
    'https',
    'market',
    'itms-apps',
    'ms-windows-store',
  ].contains(uri.scheme);
}

/// The mistakes in the rules of [track] at [now] (an empty list when it can
/// be saved).
List<SemverSpotRuleError> semverSpotTrackErrors(
  SemverSpotTrack track, {
  required DateTime now,
}) {
  var errors = <SemverSpotRuleError>{};
  var id = track.id.v;
  if (id == null || !_trackIdRegExp.hasMatch(id)) {
    errors.add(SemverSpotRuleError.invalidTrackId);
  }
  const platforms = ['android', 'ios', 'web', 'macos', 'windows', 'linux'];
  if (!platforms.contains(track.platform.v)) {
    errors.add(SemverSpotRuleError.invalidPlatform);
  }
  var seen = <String>{};
  for (var release in track.releases.v ?? <SemverSpotRelease>[]) {
    var version = semverSpotTryParseVersion(
      release.version.v,
      build: release.build.v,
    );
    if (version == null) {
      errors.add(SemverSpotRuleError.invalidVersion);
      continue;
    }
    if (!seen.add(version.toString())) {
      errors.add(SemverSpotRuleError.duplicateRelease);
    }
    var rollout = release.rollout.v;
    if (rollout != null && (rollout < 1 || rollout > 100)) {
      errors.add(SemverSpotRuleError.invalidRollout);
    }
  }
  var compare = track.compareOrDefault;
  var released = _sortedReleased(track, now);
  var newest = released.isEmpty ? null : released.last.version;
  for (var (value, error) in [
    (track.minimum.v, SemverSpotRuleError.minimumAboveNewest),
    (track.recommendedBelow.v, SemverSpotRuleError.recommendedAboveNewest),
  ]) {
    if (value == null) {
      continue;
    }
    var version = semverSpotTryParseVersion(value);
    if (version == null) {
      errors.add(SemverSpotRuleError.invalidVersion);
    } else if (newest == null ||
        semverSpotCompareVersions(version, newest, compare: compare) > 0) {
      // Compared without the newest's build: a minimum of 1.0.24 is fine
      // when 1.0.24+63 is out.
      if (newest == null ||
          semverSpotCompareVersions(
                version,
                Version(newest.major, newest.minor, newest.patch),
                compare: compare,
              ) >
              0) {
        errors.add(error);
      }
    }
  }
  var blockedList = track.blocked.v ?? <SemverSpotBlocked>[];
  for (var blocked in blockedList) {
    var range = blocked.range.v;
    if (range == null || !semverSpotIsValidRange(range)) {
      errors.add(SemverSpotRuleError.invalidRange);
    } else if (newest != null && semverSpotRangeAllows(range, newest)) {
      errors.add(SemverSpotRuleError.blockedNewest);
    }
  }
  for (var message in track.messages.v ?? <SemverSpotMessage>[]) {
    var versions = message.versions.v;
    if (versions != null && !semverSpotIsValidRange(versions)) {
      errors.add(SemverSpotRuleError.invalidRange);
    }
  }
  var urls = <String>[
    ?track.url.v,
    for (var url in (track.urls.v ?? const <String, Object?>{}).values)
      if (url is String) url,
  ];
  for (var url in urls) {
    if (!_isAllowedUrl(url)) {
      errors.add(SemverSpotRuleError.urlNotHttps);
    }
  }
  var canRequire = track.minimum.v != null || blockedList.isNotEmpty;
  if (canRequire &&
      urls.isEmpty &&
      track.actionOrDefault != SemverSpotAction.none &&
      track.actionOrDefault != SemverSpotAction.reload) {
    errors.add(SemverSpotRuleError.requiredWithoutUrl);
  }
  return errors.toList()..sort((a, b) => a.index.compareTo(b.index));
}

/// One row of the verdict preview: a version and the verdict it gets.
class SemverSpotPreviewRow {
  /// The version (`1.0.24+63`), or null for the row of the older versions.
  final String? version;

  /// The verdict that version gets.
  final SemverSpotVerdict verdict;

  /// A [version] and its [verdict].
  const SemverSpotPreviewRow({required this.version, required this.verdict});
}

/// The verdict preview of [track] at [now] (spec §4): each released version
/// (newest first) and an older one, with the status it will get; shown in
/// the console before saving.
List<SemverSpotPreviewRow> semverSpotPreview(
  SemverSpotTrack track, {
  required DateTime now,
  String? lang,
}) {
  var project = SemverSpotProject()..tracks.v = [track];
  var released = _sortedReleased(track, now).reversed.toList();
  SemverSpotVerdict verdictOf(Version version) {
    var question = SemverSpotQuestion()
      ..version.v = Version(
        version.major,
        version.minor,
        version.patch,
        pre: version.preRelease.isEmpty ? null : version.preRelease.join('.'),
      ).toString()
      ..platform.v = track.platform.v
      ..source.v = track.source.v
      ..channel.v = track.channel.v
      ..lang.v = lang;
    var build = semverSpotVersionBuild(version);
    if (build != null) {
      question.build.v = build;
    }
    return semverSpotEvaluate(
      project: project,
      question: question,
      now: now,
      serverAccess: true,
    ).verdict;
  }

  var rows = [
    for (var candidate in released)
      SemverSpotPreviewRow(
        version: candidate.version.toString(),
        verdict: verdictOf(candidate.version),
      ),
  ];
  var oldest = released.isEmpty ? null : released.last.version;
  var older = oldest == null
      ? Version(0, 0, 1)
      : (oldest.patch > 0
            ? Version(oldest.major, oldest.minor, oldest.patch - 1)
            : (oldest.minor > 0
                  ? Version(oldest.major, oldest.minor - 1, 0)
                  : (oldest.major > 0
                        ? Version(oldest.major - 1, 0, 0)
                        : Version(0, 0, 0))));
  rows.add(SemverSpotPreviewRow(version: null, verdict: verdictOf(older)));
  return rows;
}
