# Counter

A simple tally counter app for Android, written in Flutter.

Create any number of named counters and tap to count. Every tap is stored as a
timestamped event, so each counter also has a history that can be annotated and
corrected.

## Features

- Any number of named counters; the list shows each counter's value and how
  long ago it was last incremented.
- Detail page with the counter's full event history, newest first.
- Per event: add or edit a note (tap), change the date and time (long press),
  delete.
- Rename or remove a counter.
- Export all data to a JSON file through the system share sheet, and import it
  back from a file.
- Light and dark theme, following the system setting.

## Platform

Android only — the repository contains just the `android/` platform folder.

- Application ID: `eu.zkkn.app.counter`
- Debug builds get the suffix `.debug`, so a debug build installs next to a
  release build and keeps its own data.
- The release build type has no signing config in the repository.

## How it works

| Concern | Solution |
|---|---|
| User interface | `material_ui` — Flutter's Material widgets as a standalone package; import `package:material_ui/material_ui.dart`, not the deprecated `package:flutter/material.dart` |
| State | `provider` — a single `ChangeNotifier`, `AppModel`, provided above `MyApp` in `main()` |
| Storage | `sqflite` — SQLite database `counter.db` |
| Dates | `jiffy` — date formatting and "5 minutes ago" texts |
| First day of the week | Android's own setting (Settings > System > Languages > Regional preferences, Android 14 and newer; without it the default of the system locale). `MainActivity` reads it with `LocalePreferences` and answers on the method channel `eu.zkkn.app.counter/locale`; the date picker asks each time it opens |
| Export | `path_provider` (temporary file) + `share_plus` (share sheet) |
| Import | `file_picker` |
| About dialog | `package_info_plus` (app version); `url_launcher` opens the two links, "Privacy policy" (the project's wiki page) and "Source code" (the GitHub repository), in the default browser of the device |

### Source layout

```text
lib/
  main.dart                 app entry, light/dark themes, routes
  model/
    app_model.dart          ChangeNotifier; in-memory cache over the repository
    repository.dart         all SQL: schema, migrations, queries
    objects/counter.dart    Counter
    objects/event.dart      Event
  pages/
    home/home.dart          counter list (route "/")
    home/dialogs.dart       new counter, export/import, about
    detail/detail.dart      one counter and its events (route "/detail")
    detail/dialogs.dart     rename, remove, event note, event time
  utils/                    small extensions, shared widgets, first day of the week
test/                       unit and widget tests, see "Tests" below
android/app/src/main/kotlin/eu/zkkn/app/counter/
  MainActivity.kt           the app's only Android code: tells Dart the first day of the week
```

The UI never talks to the database directly: pages call `AppModel`, which calls
the static methods of `Repository` and then notifies its listeners.

### Data model

Schema version 3, defined in `lib/model/repository.dart`:

| Table | Columns |
|---|---|
| `counter` | `id` (primary key, autoincrement), `name` |
| `event` | `id` (primary key, autoincrement), `counter_id` → `counter.id` (cascade on delete and update), `time` (milliseconds since epoch, defaults to now), `note` |

- A counter's value is not stored; it is the number of its events.
- Foreign keys are switched on in `onConfigure`, so removing a counter removes
  its events.
- There is an index on `event.counter_id`.
- Migrations: version 2 introduced the `event` table (databases created with
  version 1 still carry an obsolete `counter.value` column); version 3 added
  `event.note`.

To change the schema, raise `version` in `Repository`, write the new shape
into `onCreate` and add an `if (oldVersion < n)` step to `onUpgrade`. The steps
run in order, so a database of any earlier version ends up current. Installed
apps hold their users' data, so a migration has to keep it. `Repository` has
no automated tests: try a migration on a device, starting from a database made
by the previous version.

### Export format

The export is a JSON array with one object per counter. The file is named
`counter-data-export_<yyyy-MM-dd>.json`.

```json
[
  {
    "id": 1,
    "name": "Coffee",
    "events": [
      { "id": 10, "time": "2026-12-04T08:15:30.123", "note": null }
    ]
  }
]
```

- `time` is ISO 8601 in local time; events are sorted by `id`.
- Import always adds: every counter in the file becomes a new counter and the
  IDs in the file are ignored. Importing the same file twice duplicates the
  data.

## Development

```sh
flutter pub get
flutter run
flutter analyze
flutter test
flutter build apk --debug
```

What a machine needs:

- The Flutter SDK from the stable channel, in the version named by
  `FLUTTER_VERSION` in `.github/workflows/build.yml`. `pubspec.lock` belongs
  to that version; another one may want other package versions.
- The Android SDK, and a JDK that the project's Gradle version runs on (see
  "JDK").

Build with the Flutter tool, not with Gradle directly. The Gradle wrapper
(`gradlew`, `gradle-wrapper.jar`) is not in the repository; the Flutter tool
puts it into `android/` when it builds.

### Tests

`flutter test` runs everything in `test/` on the development machine; no
device or emulator is needed.

| Folder | What it tests |
|---|---|
| `test/model/` | `Counter` and `Event`, including the export format |
| `test/utils/` | the extensions, the shared dialog button and the first day of the week |
| `test/pages/` | the home page, the detail page and their dialogs |
| `test/support/` | helpers, not tests: `FakeAppModel`, the app starter and `FakeUrlLauncher` |

The page tests run the real UI on top of `FakeAppModel`, an `AppModel` that
keeps counters and events in memory. The real `AppModel` needs the sqflite
plugin, which exists only on a device. `FakeUrlLauncher` takes the place of
the platform side of `url_launcher`: it opens nothing and records the address.

`FakeAppModel` extends `AppModel` and overrides every method that reaches the
database. A new `AppModel` method that calls `Repository` needs an override
there as well; without it the page tests would call the sqflite plugin.

Not covered by tests: the SQL in `Repository`, the caching in `AppModel`,
export and import (they call plugins and the database directly), and
everything that happens on Android itself, which includes `MainActivity`'s
answer about the first day of the week (the tests answer in its place).

### Checking a change

Before a change is handed over:

1. `flutter analyze` reports nothing new. What it reports today is all of the
   level "info"; [issue 12](https://github.com/zdenda/counter/issues/12) is
   about clearing it.
2. `flutter test` passes. New behaviour of a page gets a test in `test/pages/`.
3. `flutter build apk --debug` builds, and the change was tried in the running
   app, on an emulator or a phone. Nothing else checks the database, the
   plugins and the Android side (see "Tests").
4. After the push, the GitHub build of the commit is green.

The debug build is an app of its own with its own data (see "Platform"), so
trying it does not touch an installed release. Never uninstall the release app
or clear its data on a device to make room for a test: it may hold real data.

### Trying a release build on a device

A release build differs from a debug build in more than speed:

- Flutter's Gradle plugin shrinks it with R8. The project's own keep rules are
  in `android/app/proguard-rules.pro`.
- It has no `INTERNET` permission. Only the debug build has one, from
  `android/app/src/debug/AndroidManifest.xml`, because the Flutter tool needs
  it.

So a change on the Android side (the Gradle files, the manifest,
`MainActivity`, a new or upgraded plugin) is tried as a release build too. The
release files of this project cannot be installed as they are: they are
unsigned, and under the real application ID Android would not install them
over an app signed with another key, such as the one from Google Play. For one
build, add two lines to the `release` build type in
`android/app/build.gradle.kts`, and do not commit them:

```kotlin
applicationIdSuffix = ".reltest"
signingConfig = signingConfigs.getByName("debug")
```

`flutter build apk --release` then makes an APK that installs as
`eu.zkkn.app.counter.reltest`, beside the real app and the debug build.
Afterwards remove the two lines, uninstall the test app and build again, so
that the build folder holds the real release files.

### Where versions are defined

| What | Where |
|---|---|
| Dart SDK constraint, package versions, app version | `pubspec.yaml` |
| Android Gradle Plugin, Kotlin Gradle Plugin | `android/settings.gradle.kts` |
| Gradle | `android/gradle/wrapper/gradle-wrapper.properties` |
| compileSdk, minSdk, targetSdk | Flutter's defaults (`flutter.*` in `android/app/build.gradle.kts`) |
| `androidx.core`, used by `MainActivity` | `dependencies` in `android/app/build.gradle.kts` — the lowest version the code needs; Flutter's plugins bring in a newer one |
| Flutter SDK and JDK of the GitHub build | `.github/workflows/build.yml` |

Each Flutter release supports only a range of Android Gradle Plugin, Gradle and
Kotlin versions, so these files have to move together with the Flutter SDK.

### JDK

Gradle only runs on JDK versions it knows (for example, Gradle 8.14.x runs on
Java up to 24). By default Flutter uses the JDK bundled with Android Studio,
which can be newer than the project's Gradle supports. `flutter doctor -v`
shows which JDK is used; `flutter config --jdk-dir <path>` selects another one.

### Upgrading Flutter

Plan a Flutter upgrade before `flutter upgrade` is run: a new SDK can refuse
the project's build files. Flutter 3.50.3, for one, stops every Android build
with an Android Gradle Plugin below 9.1.1, Gradle below 9.3.1 or a Kotlin
plugin below 2.4.10. What the upgrade from 3.35 to 3.50 in December 2026
taught:

- The limits of a Flutter version are in its own source. In 3.50.3 that is
  `packages/flutter_tools/gradle/src/main/kotlin/DependencyVersionChecker.kt`
  (`error…` is the lowest accepted version, `warn…` the recommended one),
  with `packages/flutter_tools/lib/src/android/gradle_utils.dart` and the
  project templates in `packages/flutter_tools/templates/app/`.
- The SDK and the build tools can change in separate steps only if one set of
  build tools is accepted by both SDK versions. Otherwise they change in one
  commit, together with `pubspec.lock` and `FLUTTER_VERSION` in the workflow.
- Check every plugin against the new build tools: its changelog, and its
  `android/build.gradle(.kts)` in the pub cache. (Android Gradle Plugin 9
  needed `file_picker` 12 or newer, which changed the import code.)
- Framework changes: https://docs.flutter.dev/release/breaking-changes, one
  section per skipped release, each item checked against the code.
- Order the steps so that the app builds and can be tried after each one, and
  make each step one commit.
- Run `flutter upgrade` from a folder that is not a Flutter project, with
  Android Studio closed. The command also upgrades the packages of the project
  it is started in, and on Windows it fails while the IDE keeps the Dart SDK
  in use.

### Continuous integration

`.github/workflows/build.yml` rebuilds the project on GitHub Actions, in a
clean environment that does not depend on the local machine.

| When | What is built | Artifact |
|---|---|---|
| Every push, any branch | `flutter pub get --enforce-lockfile`, `flutter analyze` (fails on errors only), `flutter test`, debug APK | `counter-debug-apk`, kept 14 days |
| A `v*` tag, or a manual run with "release" ticked | The same, plus a release APK and app bundle | `counter-release-unsigned`, kept 30 days |

- The Flutter SDK and the JDK are pinned at the top of the workflow file
  (`FLUTTER_VERSION`, `JAVA_VERSION`). Change `FLUTTER_VERSION` in the same
  commit as the SDK the project is developed with. A manual run can override
  it for that one run.
- Flutter is cloned by tag and the checkout is then named `stable`. Without
  that name the Flutter tool reports the channel "[user-branch]" and uses the
  master channel's feature defaults, which differ from those of a local SDK on
  the stable channel (with 3.50.3 the builds got `EnableHcpp=true` in the
  Android manifest). The run fails if the channel is not `stable`.
- The workflow holds no keys. Release files come out **unsigned** and are
  signed locally, see "Releasing".
- Every run signs its debug APK with a new throwaway key, so it cannot be
  installed over a debug build from another run or from a local machine:
  uninstall `eu.zkkn.app.counter.debug` first.

### Releasing

The release build type has no signing config on purpose, so every release
build, local or from GitHub, is unsigned. (Flutter's documentation signs inside
the Gradle build with an `android/key.properties` file instead; that would need
the keys wherever the build runs.)

1. Set `version:` in `pubspec.yaml` (name and build number, for example
   `1.1.0+13`) and commit it.
2. Tag that commit on `master` as `v<name>-<build number>`, for example
   `v1.1.0-13`, and push the tag. The GitHub build of the tag also produces the
   unsigned release files.
3. Build: `flutter build appbundle --release` (and `flutter build apk --release`
   if an APK is wanted), or take the files from the tag's GitHub run.
4. Sign the app bundle:
   `apksigner sign --ks <keystore> --min-sdk-version 24 --out app-release-<build number>.aab app-release.aab`.
   `--min-sdk-version` is the app's minSdk; `apksigner` cannot read it from a
   bundle. Android's documentation names `jarsigner` for bundles, but
   `apksigner` writes the same JAR signature (plus a v2/v3 block), and Google
   Play accepts it. `jarsigner -verify <file>.aab` checks the result;
   `apksigner verify` does not work on a bundle.
5. Sign an APK, if wanted:
   `apksigner sign --ks <keystore> --out counter.apk app-release.apk`. The
   unsigned APK is already aligned (`zipalign -c -P 16 4 app-release.apk`
   confirms it), so no `zipalign` step is needed.
6. Upload the signed bundle to Google Play.

## Conventions

- Package versions in `pubspec.yaml` are pinned exactly (no `^`), so every
  upgrade is deliberate.
- `.artifacts/` holds local working documents. It is git-ignored.
- This README is the project's documentation. A change that makes something
  here untrue corrects it in the same commit.
- Commits: one topic each. The title says in the imperative what the commit
  does ("Add …", "Upgrade …"), the body says why. A commit that settles an
  issue ends its title with `[fix #<number>]`, which closes the issue on
  GitHub when the commit reaches `master`.
- Texts of the user interface are English and written directly in the
  widgets. The page tests find widgets by these texts, so a changed text
  usually means a changed test.
- The app keeps its data on the device and sends nothing anywhere; the
  [privacy policy](https://github.com/zdenda/counter/wiki/Privacy-policy) says
  so. A change in what the app does with data (a permission, network access,
  backup) needs the policy and the app's Data safety answers on Google Play to
  change with it.
- Signing keys and their passwords never enter the repository, the build
  scripts or the GitHub workflow. The owner signs and uploads the releases.

## Planned work

Ideas and planned changes are the repository's
[issues](https://github.com/zdenda/counter/issues). An issue describes how the
app behaves today, what is proposed and how to check the result. Points under
"To decide" are questions for the owner; they are answered before the work
starts.
