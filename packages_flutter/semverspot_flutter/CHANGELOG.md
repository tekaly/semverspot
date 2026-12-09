## 0.1.0

- First version (not published): the gate (dialog, web reload banner,
  required page), the About and settings rows, the store (a `KvStore` of
  tekartik_prefs, in an sdb database of the app: `SemverSpotSdbStore`),
  English and French texts; the example, a demo and a playground. Takes
  `semverspot` from git, as the apps take this package. A tap on the About
  row (or *Check now*) checks and answers: the gate's dialog, banner or page,
  else a line (`semverSpotCheckAndReport`, the words of
  `semverSpotCheckWords`); that check skips every cache
  (`checkNow(fresh: true)`).
