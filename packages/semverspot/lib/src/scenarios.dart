/// The scenarios of the spec (§7.3) as data: the rules, the app, the device
/// and what the user must see. The demo plays them, the tests of this
/// package and of the service check them: one table.
library;

import 'enums.dart';
import 'models.dart';

/// The time every scenario happens at.
final semverSpotScenarioNow = DateTime.utc(2026, 12, 8, 12);

/// A link to the demo store of the scenarios.
const semverSpotDemoStoreUrl = 'https://example.com/store/demo-app';

/// One scenario: rules, an app, a device, and the expected outcome.
class SemverSpotScenario {
  /// Its id (`available`), the demo's `scenario=` url parameter.
  final String id;

  /// Its title in English.
  final String titleEn;

  /// Its title in French.
  final String titleFr;

  /// The rules of the demo app.
  final SemverSpotProject project;

  /// The app's version (`1.0.0`).
  final String version;

  /// The app's platform.
  final String platform;

  /// The app's source.
  final String? source;

  /// The app's channel.
  final String? channel;

  /// The device's OS version.
  final String? os;

  /// The device's CPU.
  final String? arch;

  /// The device's bucket (0 to 99), or null for any.
  final int? bucket;

  /// True when the service does not answer.
  final bool networkDown;

  /// True when the device asked once with the network up before (it holds
  /// a cached verdict), then asks with [networkDown].
  final bool cachedFirst;

  /// The status the user gets (after the rollout).
  final SemverSpotStatus expectedStatus;

  /// The reason expected, or null.
  final SemverSpotReason? expectedReason;

  /// The latest version expected in the verdict, or null for none.
  final String? expectedLatest;

  /// What the app shows.
  final SemverSpotPrompt expectedPrompt;

  /// A scenario of [id], titled [titleEn] and [titleFr]: the [project]
  /// rules, the app at [version] on [platform] from [source] and [channel],
  /// a device with [os], [arch] and [bucket], the service down or not
  /// ([networkDown], after one good answer when [cachedFirst]), and the
  /// [expectedStatus], [expectedReason], [expectedLatest] and
  /// [expectedPrompt].
  const SemverSpotScenario({
    required this.id,
    required this.titleEn,
    required this.titleFr,
    required this.project,
    this.version = '1.0.0',
    this.platform = 'android',
    this.source = 'play',
    this.channel,
    this.os,
    this.arch,
    this.bucket,
    this.networkDown = false,
    this.cachedFirst = false,
    required this.expectedStatus,
    this.expectedReason,
    this.expectedLatest,
    required this.expectedPrompt,
  });

  /// True on the web (banners instead of dialogs).
  bool get isWeb => platform == 'web';

  /// The question of the app.
  SemverSpotQuestion get question {
    var question = SemverSpotQuestion()
      ..version.v = version
      ..platform.v = platform;
    for (var (field, value) in [
      (question.source, source),
      (question.channel, channel),
      (question.os, os),
      (question.arch, arch),
    ]) {
      if (value != null) {
        field.v = value;
      }
    }
    return question;
  }
}

String _daysAgo(int days) =>
    semverSpotScenarioNow.subtract(Duration(days: days)).toIso8601String();

SemverSpotRelease _release(
  String version, {
  int daysAgo = 10,
  String? minOs,
  int? rollout,
  String? releasedAt,
  String? notesEn,
  String? notesFr,
}) {
  var release = SemverSpotRelease()
    ..version.v = version
    ..releasedAt.v = releasedAt ?? _daysAgo(daysAgo)
    ..notes.v = {
      'en': notesEn ?? 'Version $version: faster and more reliable',
      'fr': notesFr ?? 'Version $version : plus rapide et plus fiable',
    };
  if (minOs != null) {
    release.minOs.v = minOs;
  }
  if (rollout != null) {
    release.rollout.v = rollout;
  }
  return release;
}

/// The track `android-play` of the demo app with [releases] (oldest first)
/// and its rules.
SemverSpotTrack semverSpotDemoAndroidTrack({
  required List<SemverSpotRelease> releases,
  String? minimum,
  String? recommendedBelow,
  List<SemverSpotBlocked>? blocked,
  List<SemverSpotMessage>? messages,
}) {
  var track = SemverSpotTrack()
    ..id.v = 'android-play'
    ..platform.v = 'android'
    ..source.v = 'play'
    ..isDefault.v = true
    ..url.v = semverSpotDemoStoreUrl
    ..releases.v = releases;
  if (minimum != null) {
    track.minimum.v = minimum;
  }
  if (recommendedBelow != null) {
    track.recommendedBelow.v = recommendedBelow;
  }
  if (blocked != null) {
    track.blocked.v = blocked;
  }
  if (messages != null) {
    track.messages.v = messages;
  }
  return track;
}

/// The demo app's rules with [tracks].
SemverSpotProject semverSpotDemoProject(
  List<SemverSpotTrack> tracks, {
  bool inactive = false,
}) {
  var project = SemverSpotProject()
    ..name.v = 'Demo app'
    ..defaultLang.v = 'en'
    ..tracks.v = tracks;
  if (inactive) {
    project.inactive.v = true;
  }
  return project;
}

SemverSpotProject _android({
  required List<SemverSpotRelease> releases,
  String? minimum,
  String? recommendedBelow,
  List<SemverSpotBlocked>? blocked,
  List<SemverSpotMessage>? messages,
  bool inactive = false,
}) => semverSpotDemoProject([
  semverSpotDemoAndroidTrack(
    releases: releases,
    minimum: minimum,
    recommendedBelow: recommendedBelow,
    blocked: blocked,
    messages: messages,
  ),
], inactive: inactive);

/// The scenarios, in the order the demo shows them.
final semverSpotScenarios = <SemverSpotScenario>[
  SemverSpotScenario(
    id: 'up-to-date',
    titleEn: 'Up to date',
    titleFr: 'À jour',
    project: _android(releases: [_release('1.0.0')]),
    expectedStatus: SemverSpotStatus.ok,
    expectedLatest: '1.0.0',
    expectedPrompt: SemverSpotPrompt.none,
  ),
  SemverSpotScenario(
    id: 'available',
    titleEn: 'Update available',
    titleFr: 'Mise à jour disponible',
    project: _android(
      releases: [_release('1.0.0', daysAgo: 30), _release('1.1.0')],
    ),
    expectedStatus: SemverSpotStatus.available,
    expectedLatest: '1.1.0',
    expectedPrompt: SemverSpotPrompt.dialog,
  ),
  SemverSpotScenario(
    id: 'recommended',
    titleEn: 'Update recommended',
    titleFr: 'Mise à jour recommandée',
    project: _android(
      releases: [
        _release('1.0.0', daysAgo: 60),
        _release('1.1.0', daysAgo: 30),
        _release('1.2.0'),
      ],
      recommendedBelow: '1.1.0',
    ),
    expectedStatus: SemverSpotStatus.recommended,
    expectedReason: SemverSpotReason.recommended,
    expectedLatest: '1.2.0',
    expectedPrompt: SemverSpotPrompt.dialog,
  ),
  SemverSpotScenario(
    id: 'required',
    titleEn: 'Update required',
    titleFr: 'Mise à jour obligatoire',
    project: _android(
      releases: [_release('1.0.0', daysAgo: 60), _release('2.0.0')],
      minimum: '2.0.0',
    ),
    expectedStatus: SemverSpotStatus.required,
    expectedReason: SemverSpotReason.minimum,
    expectedLatest: '2.0.0',
    expectedPrompt: SemverSpotPrompt.page,
  ),
  SemverSpotScenario(
    id: 'blocked',
    titleEn: 'Blocked version',
    titleFr: 'Version bloquée',
    project: _android(
      releases: [_release('1.0.0', daysAgo: 30), _release('1.0.1')],
      blocked: [
        SemverSpotBlocked()
          ..range.v = '1.0.0'
          ..text.v = {
            'en': 'This version can lose your notes on save.',
            'fr': 'Cette version peut perdre vos notes à l’enregistrement.',
          },
      ],
    ),
    expectedStatus: SemverSpotStatus.required,
    expectedReason: SemverSpotReason.blocked,
    expectedLatest: '1.0.1',
    expectedPrompt: SemverSpotPrompt.page,
  ),
  SemverSpotScenario(
    id: 'os-too-old',
    titleEn: 'OS too old for the latest',
    titleFr: 'Système trop ancien pour la dernière',
    project: _android(
      releases: [
        _release('1.0.0', daysAgo: 60),
        _release('1.1.0', daysAgo: 30, minOs: '8'),
        _release('1.2.0', minOs: '12'),
      ],
    ),
    os: '10',
    expectedStatus: SemverSpotStatus.available,
    expectedLatest: '1.1.0',
    expectedPrompt: SemverSpotPrompt.dialog,
  ),
  SemverSpotScenario(
    id: 'os-dead-end',
    titleEn: 'Required, but the OS is too old',
    titleFr: 'Obligatoire, mais système trop ancien',
    project: _android(
      releases: [
        _release('1.0.0', daysAgo: 60),
        _release('1.2.0', minOs: '12'),
      ],
      minimum: '1.2.0',
    ),
    os: '10',
    expectedStatus: SemverSpotStatus.required,
    expectedReason: SemverSpotReason.os,
    expectedPrompt: SemverSpotPrompt.page,
  ),
  SemverSpotScenario(
    id: 'rollout',
    titleEn: 'Rollout at 30 %, in it',
    titleFr: 'Déploiement à 30 %, inclus',
    project: _android(
      releases: [
        _release('1.0.0', daysAgo: 30),
        _release('1.1.0', rollout: 30),
      ],
    ),
    bucket: 10,
    expectedStatus: SemverSpotStatus.available,
    expectedLatest: '1.1.0',
    expectedPrompt: SemverSpotPrompt.dialog,
  ),
  SemverSpotScenario(
    id: 'rollout-out',
    titleEn: 'Rollout at 30 %, not in it',
    titleFr: 'Déploiement à 30 %, exclu',
    project: _android(
      releases: [
        _release('1.0.0', daysAgo: 30),
        _release('1.1.0', rollout: 30),
      ],
    ),
    bucket: 70,
    expectedStatus: SemverSpotStatus.ok,
    expectedLatest: '1.1.0',
    expectedPrompt: SemverSpotPrompt.none,
  ),
  SemverSpotScenario(
    id: 'scheduled',
    titleEn: 'Release scheduled tomorrow',
    titleFr: 'Version prévue demain',
    project: _android(
      releases: [
        _release('1.0.0'),
        _release(
          '1.1.0',
          releasedAt: semverSpotScenarioNow
              .add(const Duration(days: 1))
              .toIso8601String(),
        ),
      ],
    ),
    expectedStatus: SemverSpotStatus.ok,
    expectedLatest: '1.0.0',
    expectedPrompt: SemverSpotPrompt.none,
  ),
  SemverSpotScenario(
    id: 'message',
    titleEn: 'Maintenance notice',
    titleFr: 'Avis de maintenance',
    project: _android(
      releases: [_release('1.0.0')],
      messages: [
        SemverSpotMessage()
          ..level.v = SemverSpotMessageLevel.warning
          ..title.v = {'en': 'Maintenance', 'fr': 'Maintenance'}
          ..body.v = {
            'en': 'Sync is paused Saturday from 2 to 4 am.',
            'fr': 'La synchronisation est suspendue samedi de 2 h à 4 h.',
          }
          ..until.v = semverSpotScenarioNow
              .add(const Duration(days: 4))
              .toIso8601String(),
      ],
    ),
    expectedStatus: SemverSpotStatus.ok,
    expectedLatest: '1.0.0',
    expectedPrompt: SemverSpotPrompt.banner,
  ),
  SemverSpotScenario(
    id: 'ahead',
    titleEn: 'Beta ahead of the store',
    titleFr: 'Bêta en avance sur le store',
    project: _android(
      releases: [_release('1.0.0', daysAgo: 30), _release('1.1.0')],
    ),
    version: '1.2.0-beta',
    expectedStatus: SemverSpotStatus.ok,
    expectedLatest: '1.1.0',
    expectedPrompt: SemverSpotPrompt.none,
  ),
  SemverSpotScenario(
    id: 'web-reload',
    titleEn: 'Web app: reload',
    titleFr: 'Application web : recharger',
    project: semverSpotDemoProject([
      SemverSpotTrack()
        ..id.v = 'web'
        ..platform.v = 'web'
        ..source.v = 'web'
        ..isDefault.v = true
        ..releases.v = [_release('1.0.0', daysAgo: 30), _release('1.0.1')],
    ]),
    platform: 'web',
    source: null,
    expectedStatus: SemverSpotStatus.available,
    expectedLatest: '1.0.1',
    expectedPrompt: SemverSpotPrompt.banner,
  ),
  SemverSpotScenario(
    id: 'desktop-download',
    titleEn: 'Windows: download for ARM64',
    titleFr: 'Windows : télécharger pour ARM64',
    project: semverSpotDemoProject([
      SemverSpotTrack()
        ..id.v = 'windows-direct'
        ..platform.v = 'windows'
        ..source.v = 'direct'
        ..isDefault.v = true
        ..urls.v = {
          'x64': 'https://example.com/download/demo-app-x64-setup.exe',
          'arm64': 'https://example.com/download/demo-app-arm64-setup.exe',
        }
        ..releases.v = [_release('1.0.0', daysAgo: 30), _release('1.1.0')],
    ]),
    platform: 'windows',
    source: null,
    arch: 'arm64',
    expectedStatus: SemverSpotStatus.available,
    expectedLatest: '1.1.0',
    expectedPrompt: SemverSpotPrompt.dialog,
  ),
  SemverSpotScenario(
    id: 'service-down',
    titleEn: 'Service down: the app runs',
    titleFr: 'Service en panne : l’application tourne',
    project: _android(
      releases: [_release('1.0.0', daysAgo: 60), _release('2.0.0')],
      minimum: '2.0.0',
    ),
    networkDown: true,
    expectedStatus: SemverSpotStatus.ok,
    expectedPrompt: SemverSpotPrompt.none,
  ),
  SemverSpotScenario(
    id: 'cached-required',
    titleEn: 'Required, then offline: still blocked',
    titleFr: 'Obligatoire, puis hors ligne : toujours bloquée',
    project: _android(
      releases: [_release('1.0.0', daysAgo: 60), _release('2.0.0')],
      minimum: '2.0.0',
    ),
    networkDown: true,
    cachedFirst: true,
    expectedStatus: SemverSpotStatus.required,
    expectedReason: SemverSpotReason.minimum,
    expectedLatest: '2.0.0',
    expectedPrompt: SemverSpotPrompt.page,
  ),
  SemverSpotScenario(
    id: 'inactive',
    titleEn: 'Project period over: nothing shown',
    titleFr: 'Période du projet terminée : rien',
    project: _android(
      releases: [_release('1.0.0', daysAgo: 30), _release('1.1.0')],
      minimum: '1.1.0',
      inactive: true,
    ),
    expectedStatus: SemverSpotStatus.ok,
    expectedPrompt: SemverSpotPrompt.none,
  ),
  SemverSpotScenario(
    id: 'server-track',
    titleEn: 'Server track: the app key sees nothing',
    titleFr: 'Piste serveur : la clé d’app ne voit rien',
    project: semverSpotDemoProject([
      semverSpotDemoAndroidTrack(releases: [_release('1.0.0')]),
      SemverSpotTrack()
        ..id.v = 'android-play-beta'
        ..platform.v = 'android'
        ..source.v = 'play'
        ..channel.v = 'beta'
        ..access.v = SemverSpotAccess.server
        ..url.v = 'https://example.com/beta/demo-app.apk'
        ..releases.v = [_release('1.0.0', daysAgo: 30), _release('1.1.0-rc1')],
    ]),
    channel: 'beta',
    expectedStatus: SemverSpotStatus.ok,
    expectedPrompt: SemverSpotPrompt.none,
  ),
];

/// The scenario of [id], or null.
SemverSpotScenario? semverSpotScenario(String id) {
  for (var scenario in semverSpotScenarios) {
    if (scenario.id == id) {
      return scenario;
    }
  }
  return null;
}
