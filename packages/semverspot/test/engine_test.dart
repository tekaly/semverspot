import 'package:cv/cv.dart';
import 'package:pub_semver/pub_semver.dart';
import 'package:semverspot/semverspot.dart';
import 'package:test/test.dart';

void main() {
  initSemverSpotBuilders();
  var now = semverSpotScenarioNow;

  group('version', () {
    test('parse with build', () {
      expect(
        semverSpotParseVersion('1.0.20', build: 55).toString(),
        '1.0.20+55',
      );
      expect(
        semverSpotParseVersion('1.0.20+3', build: 55).toString(),
        '1.0.20+3',
      );
      expect(semverSpotTryParseVersion('abc'), isNull);
      expect(semverSpotVersionBuild(Version.parse('1.0.0+7')), 7);
    });
    test('compare', () {
      int cmp(
        String a,
        String b, [
        SemverSpotCompare c = SemverSpotCompare.semver,
      ]) => semverSpotCompareVersions(
        Version.parse(a),
        Version.parse(b),
        compare: c,
      );
      expect(cmp('1.4.2+57', '1.4.2+58'), lessThan(0));
      expect(cmp('1.4.2', '1.4.2+1'), lessThan(0));
      expect(cmp('1.2.0-beta', '1.2.0'), lessThan(0));
      expect(cmp('2.0.0+3', '1.0.0+4', SemverSpotCompare.build), lessThan(0));
    });
    test('range', () {
      expect(
        semverSpotRangeAllows('1.0.19', Version.parse('1.0.19+55')),
        isTrue,
      );
      expect(semverSpotRangeAllows('1.0.19', Version.parse('1.0.20')), isFalse);
      expect(
        semverSpotRangeAllows('>=1.0.18 <1.0.20', Version.parse('1.0.19+2')),
        isTrue,
      );
      expect(
        semverSpotRangeAllows('>=1.0.18 <1.0.20', Version.parse('1.0.20+2')),
        isFalse,
      );
      expect(semverSpotIsValidRange('>=1.0.0'), isTrue);
      expect(semverSpotIsValidRange('nope'), isFalse);
    });
    test('os', () {
      expect(semverSpotCompareOs('10', '12'), lessThan(0));
      expect(semverSpotCompareOs('10.0.22631', '10'), greaterThan(0));
      expect(semverSpotCompareOs('17.2', '17.2.0'), 0);
    });
  });

  group('scenarios (server verdict)', () {
    for (var scenario in semverSpotScenarios) {
      if (scenario.networkDown) {
        continue;
      }
      test(scenario.id, () {
        var evaluation = semverSpotEvaluate(
          project: scenario.project,
          question: scenario.question,
          now: now,
        );
        var verdict = evaluation.verdict;
        // The rollout is the client's: the server says available.
        var expected = scenario.id == 'rollout-out'
            ? SemverSpotStatus.available
            : scenario.expectedStatus;
        expect(verdict.status.v, expected, reason: evaluation.trace.join('\n'));
        expect(verdict.reason.v, scenario.expectedReason);
        if (scenario.expectedLatest != null) {
          expect(
            verdict.latest.v?.version.v,
            scenario.expectedLatest,
            reason: evaluation.trace.join('\n'),
          );
        }
      });
    }
  });

  test('json round trip of a verdict', () {
    var scenario = semverSpotScenario('desktop-download')!;
    var verdict = semverSpotEvaluate(
      project: scenario.project,
      question: scenario.question,
      now: now,
    ).verdict;
    expect(verdict.latest.v!.url.v, endsWith('arm64-setup.exe'));
    expect(verdict.latest.v!.action.v, SemverSpotAction.download);
    var map = verdict.toMap();
    expect(map['status'], 'available');
    expect(map.cv<SemverSpotVerdict>(), verdict);
  });

  test('an unknown status reads as unset', () {
    var verdict = {'status': 'later_invented'}.cv<SemverSpotVerdict>();
    expect(verdict.status.v, isNull);
  });

  test('blocked text and os dead end details', () {
    var blocked = semverSpotScenario('blocked')!;
    var verdict = semverSpotEvaluate(
      project: blocked.project,
      question: blocked.question..lang.v = 'fr',
      now: now,
    ).verdict;
    expect(verdict.blockedText.v, contains('perdre'));
    var deadEnd = semverSpotScenario('os-dead-end')!;
    verdict = semverSpotEvaluate(
      project: deadEnd.project,
      question: deadEnd.question,
      now: now,
    ).verdict;
    expect(verdict.latest.v!.action.v, SemverSpotAction.none);
  });

  test('an install without its build is any build of its version', () {
    var project = semverSpotDemoProject([
      semverSpotDemoAndroidTrack(
        releases: [
          SemverSpotRelease()
            ..version.v = '1.0.0'
            ..build.v = 10
            ..releasedAt.v = '2026-01-01T00:00:00Z',
          SemverSpotRelease()
            ..version.v = '1.1.0'
            ..build.v = 14
            ..releasedAt.v = '2026-02-01T00:00:00Z',
        ],
      ),
    ]);
    SemverSpotStatus? status(String version) => semverSpotEvaluate(
      project: project,
      question: SemverSpotQuestion()
        ..version.v = version
        ..platform.v = 'android',
      now: now,
    ).verdict.status.v;
    expect(status('1.1.0'), SemverSpotStatus.ok);
    expect(status('1.1.0+13'), SemverSpotStatus.available);
    expect(status('1.0.0'), SemverSpotStatus.available);
    expect(
      semverSpotWithoutBuild(Version.parse('1.2.0-beta.1+3')).toString(),
      '1.2.0-beta.1',
    );
  });

  test('server access reads the server track', () {
    var scenario = semverSpotScenario('server-track')!;
    var verdict = semverSpotEvaluate(
      project: scenario.project,
      question: scenario.question,
      now: now,
      serverAccess: true,
    ).verdict;
    expect(verdict.status.v, SemverSpotStatus.available);
    expect(verdict.latest.v!.version.v, '1.1.0-rc1');
  });

  group('lookup', () {
    test('public tracks only with the app key', () {
      var project = semverSpotScenario('server-track')!.project;
      var lookup = semverSpotLookup(project: project, now: now);
      expect(lookup.tracks.v!.map((t) => t.track.v), ['android-play']);
      lookup = semverSpotLookup(project: project, now: now, serverAccess: true);
      expect(lookup.tracks.v!.map((t) => t.track.v), [
        'android-play',
        'android-play-beta',
      ]);
    });
    test('desktop urls and filters', () {
      var project = semverSpotScenario('desktop-download')!.project;
      var lookup = semverSpotLookup(
        project: project,
        now: now,
        question: SemverSpotLookupQuestion()..platform.v = 'windows',
      );
      var latest = lookup.tracks.v!.single.latest.v!;
      expect(latest.version.v, '1.1.0');
      expect(latest.urls.v!.keys, ['x64', 'arm64']);
      lookup = semverSpotLookup(
        project: project,
        now: now,
        question: SemverSpotLookupQuestion()..platform.v = 'android',
      );
      expect(lookup.tracks.v, isEmpty);
    });
    test('inactive project still answers, scheduled not shown', () {
      var lookup = semverSpotLookup(
        project: semverSpotScenario('inactive')!.project,
        now: now,
      );
      expect(lookup.tracks.v!.single.latest.v!.version.v, '1.1.0');
      lookup = semverSpotLookup(
        project: semverSpotScenario('scheduled')!.project,
        now: now,
      );
      expect(lookup.tracks.v!.single.latest.v!.version.v, '1.0.0');
    });
  });

  group('track errors', () {
    SemverSpotTrack track() => semverSpotDemoAndroidTrack(
      releases: [
        SemverSpotRelease()
          ..version.v = '1.0.0'
          ..releasedAt.v = '2026-01-01T00:00:00Z',
        SemverSpotRelease()
          ..version.v = '1.1.0'
          ..build.v = 12
          ..releasedAt.v = '2026-02-01T00:00:00Z',
      ],
    );
    test('valid', () {
      expect(semverSpotTrackErrors(track(), now: now), isEmpty);
      expect(
        semverSpotTrackErrors(track()..minimum.v = '1.1.0', now: now),
        isEmpty,
      );
    });
    test('minimum above the newest', () {
      expect(semverSpotTrackErrors(track()..minimum.v = '1.2.0', now: now), [
        SemverSpotRuleError.minimumAboveNewest,
      ]);
    });
    test('blocked newest, bad url, no url', () {
      expect(
        semverSpotTrackErrors(
          track()..blocked.v = [SemverSpotBlocked()..range.v = '>=1.1.0'],
          now: now,
        ),
        [SemverSpotRuleError.blockedNewest],
      );
      expect(
        semverSpotTrackErrors(track()..url.v = 'http://example.com', now: now),
        [SemverSpotRuleError.urlNotHttps],
      );
      expect(
        semverSpotTrackErrors(
          track()
            ..url.v = null
            ..minimum.v = '1.0.0',
          now: now,
        ),
        [SemverSpotRuleError.requiredWithoutUrl],
      );
    });
    test('ids and versions', () {
      expect(
        semverSpotTrackErrors(
          track()
            ..id.v = 'Bad Id'
            ..releases.v = [SemverSpotRelease()..version.v = 'x'],
          now: now,
        ),
        [
          SemverSpotRuleError.invalidTrackId,
          SemverSpotRuleError.invalidVersion,
        ],
      );
    });
  });

  test('preview', () {
    var scenario = semverSpotScenario('recommended')!;
    var rows = semverSpotPreview(scenario.project.tracks.v!.single, now: now);
    expect(rows.map((row) => row.version), ['1.2.0', '1.1.0', '1.0.0', null]);
    expect(rows.map((row) => row.verdict.status.v), [
      SemverSpotStatus.ok,
      SemverSpotStatus.available,
      SemverSpotStatus.recommended,
      SemverSpotStatus.recommended,
    ]);
  });

  test('question query round trip', () {
    var question = SemverSpotScenario(
      id: 'x',
      titleEn: '',
      titleFr: '',
      project: SemverSpotProject(),
      os: '14',
      expectedStatus: SemverSpotStatus.ok,
      expectedPrompt: SemverSpotPrompt.none,
    ).question..build.v = 55;
    var query = question.toQueryParameters();
    expect(query['build'], '55');
    expect(semverSpotQuestionFromQuery(query), question);
    expect(
      semverSpotQuestionFromQuery({'version': ' ', 'os': '14'}).version.v,
      isNull,
    );
  });

  test('track id', () {
    expect(semverSpotTrackId(platform: 'web', source: 'web'), 'web');
    expect(
      semverSpotTrackId(platform: 'android', source: 'play'),
      'android-play',
    );
    expect(
      semverSpotTrackId(platform: 'android', source: 'play', channel: 'beta'),
      'android-play-beta',
    );
  });
}
