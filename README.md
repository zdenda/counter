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

Not covered by tests: the SQL in `Repository`, the caching in `AppModel`,
export and import (they call plugins and the database directly), and
everything that happens on Android itself, which includes `MainActivity`'s
answer about the first day of the week (the tests answer in its place).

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
