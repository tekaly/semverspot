import 'package:semverspot_flutter/semverspot_flutter.dart';

/// The labels of the demo page (the app's own labels are in
/// `SemverSpotFlutterTexts`).
class DemoTexts {
  /// The language (`en`, `fr`).
  final String lang;

  const DemoTexts._(this.lang);

  /// English.
  static const en = DemoTexts._('en');

  /// French.
  static const fr = DemoTexts._('fr');

  /// The labels of [lang].
  static DemoTexts of(String lang) => lang == 'fr' ? fr : en;

  bool get _fr => lang == 'fr';

  String _t(String en, String fr) => _fr ? fr : en;

  String get title => _t('SemverSpot demo', 'Démo SemverSpot');
  String get live => _t('Live: a real api', 'En direct : une vraie api');
  String get liveHint => _t(
    'Ask a real SemverSpot api with the app key of a project: its rules '
        'are edited in its console. Change the device on the right, the app '
        'asks again.',
    'Interrogez une vraie api SemverSpot avec la clé d’app d’un projet : '
        'ses règles se modifient dans sa console. Changez l’appareil à '
        'droite, l’app redemande.',
  );
  String get liveOnHint => _t(
    'The app asks the api below. Change the rules in the console of the '
        'project, then Restart app.',
    'L’app interroge l’api ci-dessous. Changez les règles dans la console '
        'du projet, puis Redémarrer l’app.',
  );
  String get apiUrl => _t('Api url', 'Url de l’api');
  String get appKey => _t('App key (public)', 'Clé d’app (publique)');
  String get serverKey =>
      _t('Server key (secret, optional)', 'Clé serveur (secrète, facultative)');
  String get serverKeyHint => _t(
    'For Through the backend only: kept in this page, never in its link.',
    'Pour Par le backend seulement : gardée dans cette page, jamais dans '
        'son lien.',
  );
  String get goLive => _t('Ask this api', 'Interroger cette api');
  String get backToSimulation =>
      _t('Back to the simulated server', 'Retour au serveur simulé');
  String get source => _t('Source', 'Source');
  String get server => _t('The server', 'Le serveur');
  String get serverHint => _t(
    'The rules of Demo app, as its console edits them. Pick a scenario or '
        'change a rule: the app starts again and checks.',
    'Les règles de Demo app, telles que sa console les modifie. Choisissez '
        'un scénario ou changez une règle : l’application redémarre et '
        'vérifie.',
  );
  String get app => _t('The app', 'L’application');
  String get appHint => _t(
    'Demo app installed on a device: the link of this page is the install.',
    'Demo app installée sur un appareil : le lien de cette page est '
        'l’installation.',
  );
  String get exchange => _t('The exchange', 'L’échange');
  String get exchangeHint => _t(
    'What the app asks and what the service answers.',
    'Ce que l’application demande et ce que le service répond.',
  );
  String get scenarios => _t('Scenarios', 'Scénarios');
  String get expected => _t('Expected', 'Attendu');
  String get customRules =>
      _t('Custom rules (kept in the link)', 'Règles modifiées (dans le lien)');
  String get backToScenario =>
      _t('Back to the scenario', 'Revenir au scénario');
  String get track => _t('Track', 'Piste');
  String get defaultTrack => _t('default', 'par défaut');
  String get accessPublic => _t('public: app key', 'publique : clé d’app');
  String get accessServer =>
      _t('server: server key only', 'serveur : clé serveur seulement');
  String get minimum => _t('Minimum', 'Minimum');
  String get recommendedBelow =>
      _t('Recommended below', 'Recommandée en dessous de');
  String get blocked => _t('Blocked', 'Bloquées');
  String get releases => _t('Releases', 'Versions');
  String get addRelease => _t('Add a release', 'Ajouter une version');
  String get remove => _t('Remove', 'Supprimer');
  String get rollout => _t('Rollout', 'Déploiement');
  String get paused => _t('Paused', 'En pause');
  String get minOs => _t('Min OS', 'OS min');
  String get link => _t('Link', 'Lien');
  String get none => _t('none', 'aucun');
  String get ruleErrors => _t('Rule errors', 'Erreurs de règles');
  String get preview =>
      _t('What each version sees', 'Ce que voit chaque version');
  String get older => _t('older', 'plus ancienne');
  String get device => _t('Device', 'Appareil');
  String get version => _t('Version', 'Version');
  String get platform => _t('Platform', 'Plateforme');
  String get os => _t('OS', 'OS');
  String get arch => _t('CPU', 'CPU');
  String get restart => _t('Restart app', 'Redémarrer l’app');
  String get reset => _t('Reset device', 'Réinitialiser l’appareil');
  String get bucket => _t('Bucket', 'Groupe');
  String get bucketHint => _t(
    'drawn once per install, compared to the rollout',
    'tiré une fois par installation, comparé au déploiement',
  );
  String get network => _t('Network', 'Réseau');
  String get networkNormal => _t('Normal', 'Normal');
  String get networkSlow => _t('Slow 2 s', 'Lent 2 s');
  String get networkDown => _t('Down', 'Coupé');
  String get optIn => _t(
    'Opt in: checks only once turned on in the settings',
    'Sur demande : vérifie seulement une fois activé dans les réglages',
  );
  String get store => _t('Demo Store', 'Demo Store');
  String get storeUpdate => _t('Update', 'Mettre à jour');
  String get downloadPage => _t('Download', 'Téléchargement');
  String get install => _t('Download and install', 'Télécharger et installer');
  String get closed => _t('The app is closed', 'L’application est fermée');
  String get open => _t('Open the app', 'Ouvrir l’application');
  String get demoCompany => _t('Demo company', 'Société démo');
  String get yourNotes => _t('Your notes', 'Vos notes');
  List<String> get notes => _fr
      ? ['Liste de courses', 'Idées de vacances', 'Réunion de lundi']
      : ['Shopping list', 'Holiday ideas', 'Monday meeting'];
  String get direct => _t('Direct (app key)', 'Direct (clé d’app)');
  String get backend => _t(
    'Through your backend (server key)',
    'Par votre backend (clé serveur)',
  );
  String get directHop => _t(
    'The app asks SemverSpot with its app key: public, it ships in the app.',
    'L’application demande à SemverSpot avec sa clé d’app : publique, elle '
        'est dans l’application.',
  );
  String get appToBackend => _t(
    'The app asks your backend, with your own sign in: no SemverSpot key in '
        'the app.',
    'L’application demande à votre backend, avec votre propre connexion : '
        'aucune clé SemverSpot dans l’application.',
  );
  String get backendToService => _t(
    'Your backend asks SemverSpot with its server key, kept on the server.',
    'Votre backend demande à SemverSpot avec sa clé serveur, gardée sur le '
        'serveur.',
  );
  String get serverTrackNote => _t(
    'A server track (a beta) answers the server key only: the app key gets '
        'the public track.',
    'Une piste serveur (une bêta) ne répond qu’à la clé serveur : la clé '
        'd’app obtient la piste publique.',
  );
  String get request => _t('Request', 'Requête');
  String get answer => _t('Answer', 'Réponse');
  String get noAnswer => _t(
    'No answer: the service is down. The app fails open: its cached verdict, '
        'else ok.',
    'Pas de réponse : le service est coupé. L’application continue : son '
        'verdict en cache, sinon ok.',
  );
  String get waiting =>
      _t('Waiting for the answer…', 'En attente de la réponse…');
  String get noCheck => _t('No check yet', 'Pas encore de vérification');
  String get onDevice => _t('On the device', 'Sur l’appareil');
  String get shown => _t('Shown', 'Affiché');
  String get fromCache => _t('from the cache', 'depuis le cache');
  String get trace => _t('Evaluation', 'Évaluation');
  String get curlNote => _t(
    'No server in this demo: the rules run in this page. The same request '
        'to the service:',
    'Pas de serveur dans cette démo : les règles tournent dans cette page. '
        'La même requête au service :',
  );
  String get curlNoteLive => _t(
    'Sent to the real api. The same request from a terminal:',
    'Envoyée à la vraie api. La même requête depuis un terminal :',
  );
  String get latestVersions => _t('Latest versions', 'Dernières versions');
  String get refresh => _t('Refresh', 'Actualiser');
  String get copyLink => _t('Copy the link', 'Copier le lien');
  String get copied => _t('Copied', 'Copié');
  String get copy => _t('Copy', 'Copier');
  String get history => _t('Checks', 'Vérifications');
  String get darkMode => _t('Dark mode', 'Mode sombre');

  /// [days] before or after the scenario's now.
  String relativeDays(int days) {
    if (days == 0) {
      return _t('today', 'aujourd’hui');
    }
    if (days > 0) {
      return _fr ? 'dans $days j' : 'in $days d';
    }
    return _fr ? 'il y a ${-days} j' : '${-days} d ago';
  }

  /// The label of [status].
  String status(SemverSpotStatus? status) => switch (status) {
    SemverSpotStatus.available => _t('available', 'disponible'),
    SemverSpotStatus.recommended => _t('recommended', 'recommandée'),
    SemverSpotStatus.required => _t('required', 'obligatoire'),
    _ => _t('up to date', 'à jour'),
  };

  /// The label of [prompt].
  String prompt(SemverSpotPrompt prompt) => switch (prompt) {
    SemverSpotPrompt.none => _t('nothing', 'rien'),
    SemverSpotPrompt.banner => _t('a banner', 'un bandeau'),
    SemverSpotPrompt.dialog => _t('a dialog', 'une boîte de dialogue'),
    SemverSpotPrompt.page => _t('the blocking page', 'la page bloquante'),
  };

  /// The label of a rule error.
  String ruleError(SemverSpotRuleError error) => switch (error) {
    SemverSpotRuleError.invalidVersion => _t(
      'a version is not semver',
      'une version n’est pas semver',
    ),
    SemverSpotRuleError.invalidRange => _t(
      'a range is not valid',
      'une plage n’est pas valide',
    ),
    SemverSpotRuleError.duplicateRelease => _t(
      'a version is listed twice',
      'une version est listée deux fois',
    ),
    SemverSpotRuleError.minimumAboveNewest => _t(
      'the minimum is above the newest release: nobody can update',
      'le minimum dépasse la dernière version : personne ne peut mettre à jour',
    ),
    SemverSpotRuleError.recommendedAboveNewest => _t(
      'recommended below a version not released',
      'recommandée en dessous d’une version non publiée',
    ),
    SemverSpotRuleError.blockedNewest => _t(
      'the newest release is blocked',
      'la dernière version est bloquée',
    ),
    SemverSpotRuleError.requiredWithoutUrl => _t(
      'an update can be required but there is no link',
      'une mise à jour peut être obligatoire mais il n’y a pas de lien',
    ),
    SemverSpotRuleError.urlNotHttps => _t(
      'a link is not https',
      'un lien n’est pas en https',
    ),
    SemverSpotRuleError.invalidRollout => _t(
      'a rollout is not between 0 and 100',
      'un déploiement n’est pas entre 0 et 100',
    ),
    SemverSpotRuleError.invalidTrackId => _t(
      'the track id is not valid',
      'l’identifiant de piste n’est pas valide',
    ),
    SemverSpotRuleError.invalidPlatform => _t(
      'the platform is not known',
      'la plateforme n’est pas connue',
    ),
  };

  /// The name of [platform].
  static String platformName(String? platform) => switch (platform) {
    'android' => 'Android',
    'ios' => 'iOS',
    'web' => 'Web',
    'windows' => 'Windows',
    'macos' => 'macOS',
    'linux' => 'Linux',
    _ => platform ?? '',
  };

  /// The name of [source].
  String sourceName(String? source) => switch (source) {
    'play' => 'Google Play',
    'appstore' => 'App Store',
    'testflight' => 'TestFlight',
    'msstore' => 'Microsoft Store',
    'direct' => _t('direct download', 'téléchargement direct'),
    'web' => _t('web', 'web'),
    null => '',
    _ => source,
  };
}
