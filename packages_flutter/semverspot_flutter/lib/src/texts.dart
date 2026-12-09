/// The labels of the widgets, in English and French.
library;

import 'package:flutter/widgets.dart';

/// The labels of the SemverSpot widgets in one language.
///
/// [SemverSpotFlutterTexts.of] picks French when the app's locale is
/// French, English otherwise. An app replaces any label with [copyWith] and
/// passes it to the gate.
class SemverSpotFlutterTexts {
  /// The language code of these labels (`en`, `fr`).
  final String lang;

  /// The title of the dialog of an available update.
  final String availableTitle;

  /// The body of the dialog of an available update.
  final String availableBody;

  /// The title of the dialog of a recommended update.
  final String recommendedTitle;

  /// The body of the dialog of a recommended update.
  final String recommendedBody;

  /// The title of the page of a required update.
  final String requiredTitle;

  /// The body of the page of a required update (below the minimum).
  final String requiredBody;

  /// The body of the page of a blocked version (its reason follows).
  final String blockedBody;

  /// The body of the page when no update runs on this device.
  final String osDeadEndBody;

  /// The update button.
  final String update;

  /// The button that hides the dialog for a while.
  final String later;

  /// The button that never shows this release again.
  final String skip;

  /// The reload button (web).
  final String reload;

  /// The banner of a web update.
  final String webUpdateBanner;

  /// The update button of a Play install.
  final String openPlay;

  /// The update button of an App Store install.
  final String openAppStore;

  /// The update button of the Microsoft Store.
  final String openMsStore;

  /// The update button of a download.
  final String download;

  /// The button that closes the app (desktop).
  final String quit;

  /// The button that hides a banner.
  final String dismiss;

  /// The word before the version (`Version`).
  final String versionWord;

  /// An update is available (About row).
  final String updateAvailable;

  /// Up to date (About row).
  final String upToDate;

  /// The settings row of the check.
  final String checkForUpdates;

  /// The button that checks at once.
  final String checkNow;

  /// The word before the time of the last check.
  final String lastCheck;

  /// Never checked yet.
  final String neverChecked;

  /// Checking.
  final String checking;

  /// The new version line (`New version 1.1.0`).
  final String newVersion;

  /// An update is recommended (About row, report of a check).
  final String updateRecommended;

  /// An update is required (About row, report of a check).
  final String updateRequired;

  /// This version is newer than the latest release (a beta, a build not
  /// published yet).
  final String newerThanLatest;

  /// The service did not answer the check asked by the user.
  final String checkFailed;

  /// The check is off (opt in, not turned on).
  final String checkOff;

  /// Labels in [lang]: every label given.
  const SemverSpotFlutterTexts({
    required this.lang,
    required this.availableTitle,
    required this.availableBody,
    required this.recommendedTitle,
    required this.recommendedBody,
    required this.requiredTitle,
    required this.requiredBody,
    required this.blockedBody,
    required this.osDeadEndBody,
    required this.update,
    required this.later,
    required this.skip,
    required this.reload,
    required this.webUpdateBanner,
    required this.openPlay,
    required this.openAppStore,
    required this.openMsStore,
    required this.download,
    required this.quit,
    required this.dismiss,
    required this.versionWord,
    required this.updateAvailable,
    required this.upToDate,
    required this.checkForUpdates,
    required this.checkNow,
    required this.lastCheck,
    required this.neverChecked,
    required this.checking,
    required this.newVersion,
    this.updateRecommended = 'update recommended',
    this.updateRequired = 'update required',
    this.newerThanLatest = 'newer than the latest release',
    this.checkFailed = 'could not check: no answer from the update service',
    this.checkOff = 'update checks are off',
  });

  /// The English labels.
  static const en = SemverSpotFlutterTexts(
    lang: 'en',
    availableTitle: 'Update available',
    availableBody: 'A new version of the app is available.',
    recommendedTitle: 'Update recommended',
    recommendedBody:
        'This version is getting old: please update to keep the app '
        'working well.',
    requiredTitle: 'Update required',
    requiredBody: 'This version can no longer be used. Please update the app.',
    blockedBody: 'This version can no longer be used.',
    osDeadEndBody:
        'This version can no longer be used and no update runs on this '
        'device\'s system version.',
    update: 'Update',
    later: 'Later',
    skip: 'Skip this version',
    reload: 'Reload',
    webUpdateBanner: 'A new version is available.',
    openPlay: 'Open Google Play',
    openAppStore: 'Open the App Store',
    openMsStore: 'Open the Microsoft Store',
    download: 'Download',
    quit: 'Quit',
    dismiss: 'Dismiss',
    versionWord: 'Version',
    updateAvailable: 'update available',
    upToDate: 'up to date',
    checkForUpdates: 'Check for updates',
    checkNow: 'Check now',
    lastCheck: 'Last check',
    neverChecked: 'Never checked',
    checking: 'Checking…',
    newVersion: 'New version',
  );

  /// The French labels.
  static const fr = SemverSpotFlutterTexts(
    lang: 'fr',
    availableTitle: 'Mise à jour disponible',
    availableBody: 'Une nouvelle version de l’application est disponible.',
    recommendedTitle: 'Mise à jour recommandée',
    recommendedBody:
        'Cette version vieillit : mettez l’application à jour pour '
        'qu’elle continue à bien fonctionner.',
    requiredTitle: 'Mise à jour obligatoire',
    requiredBody:
        'Cette version ne peut plus être utilisée. Mettez l’application à '
        'jour.',
    blockedBody: 'Cette version ne peut plus être utilisée.',
    osDeadEndBody:
        'Cette version ne peut plus être utilisée et aucune mise à jour ne '
        'fonctionne sur la version du système de cet appareil.',
    update: 'Mettre à jour',
    later: 'Plus tard',
    skip: 'Ignorer cette version',
    reload: 'Recharger',
    webUpdateBanner: 'Une nouvelle version est disponible.',
    openPlay: 'Ouvrir Google Play',
    openAppStore: 'Ouvrir l’App Store',
    openMsStore: 'Ouvrir le Microsoft Store',
    download: 'Télécharger',
    quit: 'Quitter',
    dismiss: 'Fermer',
    versionWord: 'Version',
    updateAvailable: 'mise à jour disponible',
    upToDate: 'à jour',
    checkForUpdates: 'Rechercher les mises à jour',
    checkNow: 'Vérifier maintenant',
    lastCheck: 'Dernière vérification',
    neverChecked: 'Jamais vérifié',
    checking: 'Vérification…',
    newVersion: 'Nouvelle version',
    updateRecommended: 'mise à jour recommandée',
    updateRequired: 'mise à jour obligatoire',
    newerThanLatest: 'plus récente que la dernière publiée',
    checkFailed: 'vérification impossible : le service ne répond pas',
    checkOff: 'la recherche des mises à jour est désactivée',
  );

  /// The labels of [lang]: French for `fr`, English otherwise.
  static SemverSpotFlutterTexts forLang(String? lang) => lang == 'fr' ? fr : en;

  /// The labels of the locale of [context] (French for `fr`, English
  /// otherwise; English without a locale).
  static SemverSpotFlutterTexts of(BuildContext context) =>
      forLang(Localizations.maybeLocaleOf(context)?.languageCode);

  /// The label of a download for [platform] and [arch]
  /// (`Download for Windows (ARM64)`).
  String downloadFor(String? platform, String? arch) {
    var platformName = switch (platform) {
      'windows' => 'Windows',
      'macos' => 'macOS',
      'linux' => 'Linux',
      'android' => 'Android',
      _ => null,
    };
    if (platformName == null) {
      return download;
    }
    var archName = arch == null ? '' : ' (${arch.toUpperCase()})';
    return lang == 'fr'
        ? '$download pour $platformName$archName'
        : '$download for $platformName$archName';
  }

  /// The version line of an About row (`Version 1.0.20`).
  String versionLine(String version) => '$versionWord $version';

  /// The version line followed by [words] (`Version 1.0.20: up to date`,
  /// `Version 1.0.20 : à jour` in French).
  String statusLine(String version, String words) =>
      '${versionLine(version)}${lang == 'fr' ? ' : ' : ': '}$words';

  /// A copy with the labels given replaced.
  SemverSpotFlutterTexts copyWith({
    String? availableTitle,
    String? availableBody,
    String? recommendedTitle,
    String? recommendedBody,
    String? requiredTitle,
    String? requiredBody,
    String? blockedBody,
    String? osDeadEndBody,
    String? update,
    String? later,
    String? skip,
    String? reload,
    String? webUpdateBanner,
  }) => SemverSpotFlutterTexts(
    lang: lang,
    availableTitle: availableTitle ?? this.availableTitle,
    availableBody: availableBody ?? this.availableBody,
    recommendedTitle: recommendedTitle ?? this.recommendedTitle,
    recommendedBody: recommendedBody ?? this.recommendedBody,
    requiredTitle: requiredTitle ?? this.requiredTitle,
    requiredBody: requiredBody ?? this.requiredBody,
    blockedBody: blockedBody ?? this.blockedBody,
    osDeadEndBody: osDeadEndBody ?? this.osDeadEndBody,
    update: update ?? this.update,
    later: later ?? this.later,
    skip: skip ?? this.skip,
    reload: reload ?? this.reload,
    webUpdateBanner: webUpdateBanner ?? this.webUpdateBanner,
    openPlay: openPlay,
    openAppStore: openAppStore,
    openMsStore: openMsStore,
    download: download,
    quit: quit,
    dismiss: dismiss,
    versionWord: versionWord,
    updateAvailable: updateAvailable,
    upToDate: upToDate,
    checkForUpdates: checkForUpdates,
    checkNow: checkNow,
    lastCheck: lastCheck,
    neverChecked: neverChecked,
    checking: checking,
    newVersion: newVersion,
    updateRecommended: updateRecommended,
    updateRequired: updateRequired,
    newerThanLatest: newerThanLatest,
    checkFailed: checkFailed,
    checkOff: checkOff,
  );
}
