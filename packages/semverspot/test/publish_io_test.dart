@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:semverspot/semverspot_io.dart';
import 'package:test/test.dart';

const _key = 'ssp_publish_0123456789abcdef';
const _api = 'https://api.example.com';

void main() {
  initSemverSpotBuilders();
  late Directory dir;
  late SemverSpotKeysFile keysFile;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('semverspot_keys');
    keysFile = SemverSpotKeysFile(p.join(dir.path, 'sub', 'keys.json'));
  });
  tearDown(() => dir.delete(recursive: true));

  group('keys file', () {
    test('set, get, list, remove: a key per project and api', () async {
      expect(await keysFile.get('chordelio', apiUrl: _api), isNull);
      await keysFile.set('chordelio', _key, apiUrl: '$_api/');
      expect(await keysFile.get('chordelio', apiUrl: _api), _key);
      if (!Platform.isWindows) {
        // The owner only: rw-------.
        expect(File(keysFile.path).statSync().mode & 0x1ff, 0x180);
      }
      // Another api, another key.
      expect(
        await keysFile.get('chordelio', apiUrl: 'https://other.example'),
        isNull,
      );
      var list = await keysFile.list();
      expect(list.single.project, 'chordelio');
      expect(list.single.apiUrl, _api);
      expect(list.single.toString(), isNot(contains(_key)));
      expect(await keysFile.remove('chordelio', apiUrl: _api), isTrue);
      expect(await keysFile.remove('chordelio', apiUrl: _api), isFalse);
      expect(await keysFile.list(), isEmpty);
    });

    test('only a publish key', () async {
      expect(
        () => keysFile.set('chordelio', 'ssp_app_x', apiUrl: _api),
        throwsArgumentError,
      );
    });

    test('the default path: SEMVERSPOT_KEYS_FILE, else the home', () {
      expect(
        semverSpotDefaultKeysPath(
          environment: {semverSpotKeysFileEnv: '/x/keys.json'},
        ),
        '/x/keys.json',
      );
      if (!Platform.isWindows) {
        expect(
          semverSpotDefaultKeysPath(environment: {'HOME': '/home/me'}),
          '/home/me/.config/semverspot/keys.json',
        );
      }
    });

    test('a masked key', () {
      expect(semverSpotMaskKey(_key), 'ssp_publish_…cdef');
      expect(semverSpotMaskKey('short'), '…');
    });
  });

  group('publish after a deploy', () {
    ({MockClient client, List<http.Request> requests}) fakeApi({
      int status = 200,
    }) {
      var requests = <http.Request>[];
      var client = MockClient((request) async {
        requests.add(request);
        var body = jsonDecode(request.body) as Map;
        return http.Response(
          jsonEncode(
            status == 200
                ? {
                    'track': body['track'],
                    'version': '${body['version']}+${body['build']}',
                    'live': true,
                  }
                : {'error': 'invalid_key', 'message': 'revoked'},
          ),
          status,
          headers: {'content-type': 'application/json'},
        );
      });
      return (client: client, requests: requests);
    }

    test('the key of the project in the keys file', () async {
      await keysFile.set('chordelio', _key, apiUrl: _api);
      var api = fakeApi();
      var result = await semverSpotPublishRelease(
        project: 'chordelio',
        track: 'web',
        version: '1.0.25+64',
        apiUrl: _api,
        keysFile: keysFile,
        client: api.client,
        environment: {},
      );
      expect(result?.live.v, isTrue);
      var request = api.requests.single;
      expect(request.url.toString(), '$_api$semverSpotPublishPath');
      expect(request.headers['authorization'], 'Bearer $_key');
      var body = jsonDecode(request.body) as Map;
      expect(body['track'], 'web');
      expect(body['version'], '1.0.25');
      expect(body['build'], 64);
    });

    test('SEMVERSPOT_PUBLISH_KEY first (a CI)', () async {
      var api = fakeApi();
      await semverSpotPublishRelease(
        project: 'chordelio',
        track: 'web',
        version: '1.0.25',
        apiUrl: _api,
        keysFile: keysFile,
        client: api.client,
        environment: {semverSpotPublishKeyEnv: 'ssp_publish_from_ci'},
      );
      expect(
        api.requests.single.headers['authorization'],
        'Bearer ssp_publish_from_ci',
      );
    });

    test('no key or a refusal: null, the deploy goes on', () async {
      var api = fakeApi(status: 401);
      expect(
        await semverSpotPublishRelease(
          project: 'chordelio',
          track: 'web',
          version: '1.0.25',
          apiUrl: _api,
          keysFile: keysFile,
          client: api.client,
          environment: {},
        ),
        isNull,
      );
      expect(api.requests, isEmpty);
      await keysFile.set('chordelio', _key, apiUrl: _api);
      expect(
        await semverSpotPublishRelease(
          project: 'chordelio',
          track: 'web',
          version: '1.0.25',
          apiUrl: _api,
          keysFile: keysFile,
          client: api.client,
          environment: {},
        ),
        isNull,
      );
      expect(api.requests, hasLength(1));
    });

    test('strict: it throws', () async {
      expect(
        () => semverSpotPublishRelease(
          project: 'chordelio',
          track: 'web',
          version: '1.0.25',
          apiUrl: _api,
          keysFile: keysFile,
          strict: true,
          environment: {},
        ),
        throwsA(isA<SemverSpotException>()),
      );
    });
  });
}
