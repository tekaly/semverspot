# SemverSpot

SemverSpot tells an app, on any platform (Android, iOS, the web, macOS,
Windows, Linux), whether a newer version is out, recommended or required,
and where to get it; and tells anyone the latest version of an app.

The packages an app or a deploy tool uses:

| Package | What |
| --- | --- |
| [`semverspot`](packages/semverspot) | Pure Dart (VM, Flutter, web): the models, the rule engine, the client (cache, fails open, rollout bucket, snooze and skip, opt in), the backend client (server key), the publish client and the `semverspot` command (`publish`, `release`, `latest`, `check`). |
| [`semverspot_flutter`](packages_flutter/semverspot_flutter) | The Flutter side: the gate (update dialog, web reload banner, blocking page), the About and settings rows, the store (a `KvStore` of tekartik_prefs, in an sdb database of the app), English and French. |
| [`example`](packages_flutter/semverspot_flutter/example) | The demo (a simulated server, a demo app, the exchange between them) and, with an api and an app key in its link, a playground on a real api. Its [walkthrough](packages_flutter/semverspot_flutter/example/README.md); [try it](https://tkhostelio-dev.web.app/semverspot_demo/). |

Not on pub.dev: an app takes the packages from git (this repository). The
service is not open to other apps yet; its api is
https://semver-spot-api.web.app.
`semverspot` depends on pub.dev packages only; `semverspot_flutter` also on
`tekartik_prefs` and `tekartik_prefs_sdb` (git, for its store in an sdb
database).

## Run it

```sh
flutter pub get

# The demo, no server: the rule engine runs in the page.
cd packages_flutter/semverspot_flutter/example && flutter run -d chrome

# The tests.
cd packages/semverspot && dart test
cd packages_flutter/semverspot_flutter && flutter test
```

## License

BSD 2-Clause, see [LICENSE](LICENSE).
