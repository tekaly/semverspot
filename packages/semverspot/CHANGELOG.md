## 0.1.0

- First version (not published): models, rule engine, client, fetchers,
  backend and publish clients, the `semverspot` command, the scenario table;
  the keys file of a deploy machine (`semverspot keys`) and the publish line
  of a deploy tool (`semverSpotPublishRelease`, `semverspot_io.dart`). A
  check the user asked for, `check(fresh: true)`, skips every cache: its
  question carries `fresh`. The default api is the prod one,
  https://semver-spot-api.web.app (no domain of its own).
