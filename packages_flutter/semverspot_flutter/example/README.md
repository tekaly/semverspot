# SemverSpot demo

The example of `semverspot_flutter`: what the users of an app see when
SemverSpot checks its version, and why. A simulated server with the rules
of *Demo app*, the app itself in a phone, desktop or browser frame showing
the real dialogs of `semverspot_flutter`, and the exchange between the two.

Try it: https://tkhostelio-dev.web.app/semverspot_demo/ (the demo on its
own: no api, no Firebase, no database).

```sh
flutter run -d chrome                         # lib/main.dart: the demo and the live mode
flutter run -d chrome -t lib/main_demo.dart   # the demo on its own
```

## A walkthrough

The page has three columns (on a narrow screen, three tabs, the app
first):

- **The server**: the scenarios and the rules of Demo app, as the console
  of its project edits them.
- **The app**: Demo app installed on a device, and the device's settings.
- **The exchange**: what the app asks, what the service answers, what the
  app keeps.

At the top, the language (EN, FR), the dark mode and *Copy the link*.

### 1. An update is available

The demo opens on the scenario *Update available*: Demo app 1.0.0 on
Android, from Google Play, while the server knows 1.1.0. The app checks at
start and shows the dialog *Update available*: the new version, its notes,
*Skip this version*, *Later* and *Update*.

- **Update** opens the store page (*Demo Store*), **Update** there installs
  1.1.0: the app starts again as 1.1.0, *up to date*.
- **Later**, then **Restart app** (under the frame): no dialog, the app
  waits before asking again. **Reset device** is a fresh install: the
  dialog again.
- The version row of the demo app (*Version 1.0.0*, *update available
  (1.1.0)*): a tap checks again and answers, the dialog when it shows
  again, else a line at the bottom (*Version 1.0.0: update available
  (1.1.0)* and *Update* after **Later**; *up to date*, *could not check*
  in the scenarios that give them).
- **Skip this version**: no dialog for 1.1.0 any more; a newer release
  will show it again.

### 2. An update is required

Pick *Update required*. The server's *Minimum* is 2.0.0, so 1.0.0 gets the
blocking page *Update required*: *Update* is the only way out. *Blocked
version* blocks a bad release by its version: its users must update.
*OS too old for the latest* offers the latest release the device's OS can
install; *Required, but the OS is too old* is the dead end of a device that
cannot install the required version.

### 3. Change the rules

Each track (a platform and a store) has its *Minimum*, its *Recommended
below*, its *Blocked* versions and its *Releases*, each with its rollout
(%), a pause and a remove button; *Add a release* adds one. Change any of
them: the app starts again and checks. *What each version sees* is the
verdict of every version under these rules, and *Rule errors* lists the
mistakes the console refuses before saving (one there could lock users
out). Changed rules are kept in the link (*Custom
rules*); *Back to the scenario* drops them.

### 4. Other platforms

- *Web app: reload*: a browser frame; the new version comes as a banner,
  *Reload* loads it.
- *Windows: download for ARM64*: a desktop window; the dialog offers
  *Download for Windows (ARM64)*, the download page names the ARM64
  installer (the track has one link per CPU).
- Under **Device**, change the *Version*, the *Platform*, the *Source* (the
  store), the *OS* or the *CPU*: the app starts again and checks as that
  install.

### 5. Rollout, schedule, messages

- *Rollout at 30 %*: each install draws its **Bucket** (0 to 99) once, and
  sees the release when its bucket is below the rollout. Move the *Bucket*
  slider across 30: the dialog comes and goes.
- *Release scheduled tomorrow*: a release with a future date is not offered
  yet.
- *Maintenance notice*: a message of the project, shown as a banner until
  its end date.
- *Beta ahead of the store*: 1.2.0-beta, ahead of the store's 1.1.0: nothing
  to offer.
- *Project period over: nothing shown*: a project past its paid period
  answers *up to date* to every version; the app runs as before.

### 6. A bad network

Under **Network**: *Slow 2 s* delays the answer, *Down* cuts it.

- *Service down: the app runs*: no answer; a check without an answer never
  blocks the app, even below a minimum.
- *Required, then offline: still blocked*: the app keeps its last verdict;
  offline, a required update stays required.

*Opt in* makes the app check only once turned on in its settings (for an
app that promises to send nothing unless asked).

### 7. The exchange

- **Direct (app key)**: the app asks SemverSpot with its app key, public, it
  ships in the app. **Through your backend (server key)**: the app asks your
  backend with your own sign in, your backend asks SemverSpot with its
  server key, kept on the server.
- *Server track: the app key sees nothing*: a beta track answers the server
  key only. Switch to *Through your backend*: the beta 1.1.0-rc1 is offered.
- **Request**: the url the app asks, and the same request as a `curl`
  command for the real service. A tap on the version row adds `fresh`
  (the time): a new url, so no cache answers it, where the automatic
  checks share an answer the CDN keeps 5 minutes.
- **Answer**: the JSON the service answers (its status: up to date,
  available, recommended, required).
- **On the device**: the verdict, the bucket and what the app shows.
- **Evaluation**: the steps of the rule engine for this question.
- **Latest versions**: the lookup any page can do (the latest release per
  track, no version sent), with *Refresh*.

### 8. Share a state

The link of the page is the install: the scenario, the version, the
platform, the language and any changed rule. *Copy the link* to send
exactly what you see.

## The live mode (`lib/main.dart`)

*Live: a real api*, at the top of **The server**: the api url and the app
key of a project (public), and a server key (secret, optional, for *Through
the backend*: kept in the page, never in its link), then *Ask this api*.
The app asks the real api; its rules are changed in the console of the
project, then *Restart app*. *Back to the simulated server* returns to the
scenarios. A link can name them too: `?api=<api url>&key=<app key>`, as the
console opens it from the *Integrate* tab of a project.

`lib/main_demo.dart` has no live mode: an `api=` in its link is ignored.

## Where the device keeps its values

The verdict, the bucket, the snoozes and the skipped version:

- `lib/main.dart`: in a `SemverSpotSdbStore`, as an app keeps them: in the
  browser's IndexedDB on the web (a database of the site), in a memory
  database elsewhere; *Reset device* empties it.
- `lib/main_demo.dart`: in a `SemverSpotMemoryStore`, no database: a
  reload is a fresh install.
