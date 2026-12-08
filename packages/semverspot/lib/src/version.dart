/// Versions: parsing, comparing (semver with its build, or the build only),
/// ranges of blocked versions and OS versions.
library;

import 'package:pub_semver/pub_semver.dart';

import 'enums.dart';

/// Parses [version] (`1.0.20`, `1.0.20+55`, `1.2.0-beta`) and an optional
/// [build] (`55`, used when [version] has none) into a [Version].
///
/// Throws a [FormatException] when [version] is not a semver version.
Version semverSpotParseVersion(String version, {int? build}) {
  var parsed = Version.parse(version.trim());
  if (build != null && parsed.build.isEmpty) {
    parsed = Version(
      parsed.major,
      parsed.minor,
      parsed.patch,
      pre: parsed.preRelease.isEmpty ? null : parsed.preRelease.join('.'),
      build: '$build',
    );
  }
  return parsed;
}

/// Parses [version] like [semverSpotParseVersion], or returns null when it
/// is not a semver version.
Version? semverSpotTryParseVersion(String? version, {int? build}) {
  if (version == null) {
    return null;
  }
  try {
    return semverSpotParseVersion(version, build: build);
  } on FormatException {
    return null;
  }
}

/// The build number of [version] (`55` for `1.0.20+55`), or null.
int? semverSpotVersionBuild(Version version) {
  if (version.build.isEmpty) {
    return null;
  }
  var first = version.build.first;
  return first is int ? first : int.tryParse('$first');
}

/// Compares [a] and [b]: as pub_semver orders them, build included
/// (`1.4.2 < 1.4.2+1 < 1.4.2+2`), or by their build number only when
/// [compare] is [SemverSpotCompare.build] (a missing build counts as 0).
///
/// Returns a negative number when [a] is older, 0 when equal, a positive
/// number when newer.
int semverSpotCompareVersions(
  Version a,
  Version b, {
  SemverSpotCompare compare = SemverSpotCompare.semver,
}) {
  switch (compare) {
    case SemverSpotCompare.semver:
      return a.compareTo(b);
    case SemverSpotCompare.build:
      return (semverSpotVersionBuild(a) ?? 0).compareTo(
        semverSpotVersionBuild(b) ?? 0,
      );
  }
}

/// [version] without its build (`1.0.20+55` gives `1.0.20`), its pre release
/// kept.
Version semverSpotWithoutBuild(Version version) => Version(
  version.major,
  version.minor,
  version.patch,
  pre: version.preRelease.isEmpty ? null : version.preRelease.join('.'),
);

/// True when [range] (`1.0.19`, `>=1.0.18 <1.0.20`, `<1.0.10`) contains
/// [version]. A single version without build matches every build of it
/// (`1.0.19` matches `1.0.19+55`).
///
/// Throws a [FormatException] when [range] cannot be parsed.
bool semverSpotRangeAllows(String range, Version version) {
  var constraint = VersionConstraint.parse(range.trim());
  if (constraint is Version && constraint.build.isEmpty) {
    return constraint.major == version.major &&
        constraint.minor == version.minor &&
        constraint.patch == version.patch &&
        _listEquals(constraint.preRelease, version.preRelease);
  }
  return constraint.allows(version);
}

/// True when [range] can be parsed as a version or a range.
bool semverSpotIsValidRange(String range) {
  try {
    VersionConstraint.parse(range.trim());
    return true;
  } on FormatException {
    return false;
  }
}

bool _listEquals(List<Object> a, List<Object> b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if ('${a[i]}' != '${b[i]}') {
      return false;
    }
  }
  return true;
}

/// Compares two OS versions (`10`, `17.2`, `10.0.22631`) part by part, a
/// missing part counting as 0 and a part that is not a number as 0.
///
/// Returns a negative number when [a] is older, 0 when equal, a positive
/// number when newer.
int semverSpotCompareOs(String a, String b) {
  var aParts = _osParts(a);
  var bParts = _osParts(b);
  var length = aParts.length > bParts.length ? aParts.length : bParts.length;
  for (var i = 0; i < length; i++) {
    var aPart = i < aParts.length ? aParts[i] : 0;
    var bPart = i < bParts.length ? bParts[i] : 0;
    if (aPart != bPart) {
      return aPart.compareTo(bPart);
    }
  }
  return 0;
}

List<int> _osParts(String os) =>
    os.trim().split('.').map((part) => int.tryParse(part.trim()) ?? 0).toList();
