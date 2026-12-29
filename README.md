# QR Code Buba

<img src="fastlane/metadata/android/en-US/images/icon.png" width="256" alt="Buba with a QR code of this project">

A safe QR code scanner for Android. It is easy to use, works without Google
services, and never opens anything by itself.

- In 16 languages: English, French, German, Spanish, Italian, Latvian,
  Lithuanian, Polish, Portuguese (Brazil and Portugal), Slovak, Swedish, Ukrainian,
  Chinese, Japanese and Korean.
- Live scan, torch, copy, and the last 100 codes.
- Shows the real site, all parameters and warnings before a link opens.
- Opens only `http` and `https`. Does not open sites on the lists of
  dangerous sites: CERT Polska and Phishing.Database.
- The scanned codes stay on the phone. The app downloads whole lists, and
  does not send the address that it checks.

| Scan | A site on a list | No danger found | Several codes | Settings | About |
|---|---|---|---|---|---|
| <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/1_scan.png" width="140" alt="Scan"> | <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/2_danger.png" width="140" alt="A site on a list"> | <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/3_safe.png" width="140" alt="No danger found"> | <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/4_choose.png" width="140" alt="Several codes"> | <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/5_settings.png" width="140" alt="Settings"> | <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/6_about.png" width="140" alt="About"> |

Application ID: `io.github.pawciobiel.buba`.

[Privacy policy](PRIVACY.md): the app does not collect data.

## Translations: help wanted

All translations were made by Claude Code. A native speaker checked only the
Polish texts, so mistakes are possible in the other languages. The warnings are
the most important texts.

Do you speak one of the languages? Please test the app and
[open an issue](https://github.com/pawciobiel/qr-code-buba/issues/new) or a pull
request. The texts are in the `lib/**/*.i18n.dart` files, and the store pages are
in `fastlane/metadata/android`.

## Development

    go-task check             # format, analysis, tests
    go-task emulator:create   # once
    go-task run:debug         # hot reload; starts the emulator if necessary
    go-task run:release
    go-task emulator          # only the emulator
    go-task apk:debug
    go-task apk:release
    go-task phone             # release APK to a phone with USB

| | debug | release |
|---|---|---|
| ID | `io.github.pawciobiel.buba.debug` | `io.github.pawciobiel.buba` |
| Name | Buba DEBUG, yellow icon | QR Code Buba, green icon |
| Key | debug | `android/key.properties`, or debug if there is no file |

Both versions can be on one phone. `key.properties` is not in the repository. It
has `storeFile`, `storePassword`, `keyAlias` and `keyPassword`.

### Release

1. `go-task release:key` makes the key and `android/key.properties` (once). Keep a
   copy of both in a safe place: without them, no update of the app is possible.
2. `gh auth login` (once).
3. `go-task release` does the checks, builds, and publishes the version from
   `pubspec.yaml` on GitHub.
4. `go-task play` collects the files for Google Play in `build/play`.

F-Droid can build exactly the same APKs (checked on 2026-12-29 in its build image), so
it can publish them with our signature. `go-task release` builds in
`/tmp/qr-code-buba`, because the C++ libraries contain the paths of their sources.
Do not change this directory, and keep the exact version of Flutter in `pubspec.yaml`.

The version is in `pubspec.yaml` and in `lib/settings/about_page.dart`. The number
after `+` must increase for each release.

### Environment

- Alpine (musl) has no Flutter debug engine. All Flutter commands run in the
  Ubuntu chroot: `tool/chroot.sh <command>`, or `go-task`.
- The Ubuntu base `/opt/chroots/ubuntu_lts` is shared with another project. The SDK
  is not: this project uses `/opt/flutter-3.50.4`. Do not upgrade `/opt/flutter`.
- `tool/chroot.sh` uses Java 21: the lint of the Android Gradle Plugin 9 fails
  on Java 17.
- Material is the package `material_ui`, not `package:flutter/material.dart`.
- `tool/emulator.sh` starts its own Xwayland if the desktop has none that works.

## Decisions

- **Scanner:** `flutter_zxing`. No ML Kit and no Google services: the scan works
  offline and sends no usage data, and F-Droid is possible.
- **State:** Riverpod 3 without code generation. **Navigation:** `Navigator`.
- **Storage:** Hive CE without encryption. Backup is off in the manifest,
  because the history can have Wi-Fi passwords.
- **i18n:** `i18n_extension`, the English text is the key, one `*.i18n.dart` next
  to each page. The page tests fail if a text in any language is missing.
- **Themes:** green, pink, dark. Buttons are at least 68 px high, with a label
  and space between them. Colour is never the only sign: add an icon and a text.

## Safety rules

- The camera view does nothing with a code until the user presses "Scan". If
  several codes are in view, the user chooses one.
- Nothing opens without a press on "Open". Only `WebContent` can open.
- `analyzeLink` returns `null` for a link that is not strictly correct. Browsers
  and Dart repair broken links differently, so do not repair them.
- The screen shows `LinkReport.uri`, and the same `uri` goes to the browser.
- A hit on a blocklist removes "Open". Other warnings ask one more time.
- The app checks each list that is on in the settings. If one of them is missing
  or older than 7 days, or if all are off, the result is "Be careful", never "No danger found".
- Links to social media and video sites open after a warning. The user can turn
  them off in the settings: then they have no "Open". There is no PIN: parental
  control is a task for the phone.
- The app does not follow short links: that would contact the site.
- Do not send a scanned address to a service. To add a list, add a source to
  `blocklistSources`; the app downloads the whole list.
- A community list has mistakes, and a hit removes "Open". Before you add one,
  compare it with the most popular sites (Tranco), and put the mistakes in
  `ignored`.
- Each new link rule needs a unit test in `test/link_safety`.

## Terms of the lists

Checked on 2026-12-27.

- [CERT Polska](https://cert.pl/en/warning-list/): any purpose, also commercial,
  no warranty. Attribution is not necessary. Do not suggest that CERT Polska or
  NASK supports the app, and do not use their logos.
- [Phishing.Database](https://github.com/Phishing-Database/Phishing.Database):
  MIT, keep the notice with a copy. About 6 downloads per minute per IP address.
  The authors cannot guarantee that no entry has terms of a third party.
- Why we have a copy of Phishing.Database: the authors ask apps to use their own
  server, and all phones on one Wi-Fi network (a school) share the limit above.
  `.github/workflows/lists.yml` puts a daily copy with the notice in the release
  `lists`. CERT Polska has no such limit: the app downloads it directly. GitHub stops the daily run
  after 60 days without activity in the repository: start it again on the page
  "Actions". The app does not accept a copy older than 7 days as current.

The app asks for the CERT list each hour (12 hours on mobile data) and for the
copy each day, when the user opens the app.

## TODO

- [x] Test on a real phone: camera, torch, speed of the scan (moto g56 5G).
- [x] Make the release signing key: `go-task release:key`.
- [ ] Add lists of dangerous sites for Slovakia, Italy and Ukraine.
- [ ] Ask native speakers to check the languages other than Polish and English.
- [x] Publish `v1.0.0` on GitHub: `go-task release`.
- [ ] Publish on F-Droid (its policy asks for 6 months of public development:
      June 2027, or some users before that).
- [ ] Publish on Google Play: a closed test with 12 persons for 14 days, then
      production.
- [ ] Add iOS and publish on the App Store: needs a Mac with Xcode, an iPhone for
      tests, and an Apple developer account.

## Licence

Copyright (C) 2026 pawciobiel

QR Code Buba is free software: you can redistribute it and/or modify it under
the terms of the GNU General Public License, version 3 or (at your option) any
later version (`GPL-3.0-or-later`), with an additional permission for app stores.
It comes with no warranty. See [LICENSE](LICENSE) and
[LICENSE-EXCEPTION.md](LICENSE-EXCEPTION.md).

Contributions are accepted under the same terms, with the exception. If you
publish a changed version, give it a different name and mascot, so that users do
not take it for this app.
