# Gleec Wallet 0.11.0 production build

This is for the release owner who builds, signs and publishes 0.11.0 on a
private machine with every new feature open that the release can support. No
workflow in this repository publishes or signs: CI builds unsigned validation
artifacts, because the repository holds none of the signing secrets its
workflows read. Every value below was checked against `release-0.11.0` on
17 December 2026, after `dev` at `20505c3a` was merged into it. The SDK pin is
SDK `main` at `ed341545`, tagged `komodo_defi_sdk-v0.10.0`. Its code is the same
as at `c8dc3a10`, the pin those checks ran on, and it keeps KDF's `v3.3.0-beta`
release `bbe81f87` and the bundled coins `43c696e9` from 14 December. Finish the
[official input freeze](RELEASE_0.11.0_CHECKLIST.md#official-input-freeze) first.

## Feature gates

Most new features are on in a plain release build. These are the gates:

| Feature | Define | Compiled default | Release build | Before it opens |
| --- | --- | --- | --- | --- |
| Device unlock and web passkeys | `WALLET_DEVICE_ENROLLMENT_ENABLED`, `WALLET_PASSKEY_ENROLLMENT_ENABLED` | on | leave unset | — |
| Move a wallet between phones (iOS, Android) | `WALLET_MOVE_ENABLED` | on | leave unset | Round 7 |
| Reuse a web passkey on Windows and Linux | `WALLET_EXISTING_PASSKEY_ENABLED` | on | leave unset | Round 6 |
| Reuse a web passkey on Android, iPhone, iPad and Mac | `WALLET_EXISTING_PASSKEY_ENABLED` | off | `true` | [Site association](#1-site-association) live, the [accounts](#2-apple-and-google-accounts) ready, round 6 |
| Passkey backup (iOS, Android, macOS) | `WALLET_BACKUP_RP_ID` | empty, so off | the backup domain | [A backup domain](#passkey-backups), round 7 |
| Google Drive as a backup store | `WALLET_BACKUP_GOOGLE_DRIVE_ENABLED` | off | **leave unset** | Google OAuth clients and `drive.appdata` verification. None is registered, so Drive is not in 0.11.0. |
| Solana SPL Max and Token-2022 | `SOLANA_SPL_MAX_ENABLED`, `SOLANA_TOKEN_2022_ENABLED` | off | **leave unset** | Production builds ignore both. The pinned engine has open withdrawal defects. |

Rounds 6 and 7 are in the [authentication release gates](AUTH_RELEASE_GATES.md#6-native-reuse-of-a-web-passkey--signed-builds).
A platform that fails its round ships with its gate closed. The passkey flag
only stops new bindings; existing ones keep working.

## Order

1. **Official inputs.** Finish the checklist's official input freeze: the SDK
   promoted first, the Wallet repinned to SDK `main` and `kdf_pin_releasable`
   passing. The KDF release and
   `SolanaBuildConfig.productionEngineCommit` were done on 14 December.
2. **Accounts.** Regenerate the Apple profiles
   ([accounts](#2-apple-and-google-accounts)). The Play app signing
   fingerprint is already committed.
3. **Gate changes.** Done: the [site association](#1-site-association)
   changes ([#3678](https://github.com/GLEECBTC/gleec-wallet/pull/3678)) went
   into `dev` as `5379373e` and into `release-0.11.0` as a fresh commit. A
   later gate change lands on `dev` first and reaches the release branch in a
   carry or in a merge of `dev`, as on 17 December.
4. **Promote.** Merge [#3659](https://github.com/GLEECBTC/gleec-wallet/pull/3659)
   into `main` with a merge commit after an independent approval, and tag the
   verified `main` commit.
5. **Hosting first.** Build the web app from that commit, [deploy and verify
   it](#8-deploy-the-web-app). The gate-open builds can't pass their rounds
   until the association is live and Google's and Apple's caches hold it.
   This publishes the web app before the native apps. If the web release has
   to wait, the association can go live sooner through a separately reviewed
   deploy of the current production build with the two files and this
   release's `.well-known` hosting rules.
6. **Build and sign** every native target from the same commit with the
   release gates.
7. **Run rounds 6 and 7** on the signed builds.
8. **Close what failed.** Rebuild a platform that failed without its gate.
9. **Publish** after the [remaining checks](#before-and-after-publishing) and
   the owner's go-ahead.

## 1. Site association

Passkeys made on the web wallet belong to `dex.gleec.com`. An app may use them
only while the site names it. The 0.11.0 web build holds both association
files in `web/.well-known/`, and its `firebase.json` serves them unchanged.
Production still runs the 0.10.0 deploy, whose generated files name no app: on
7 December Google's Digital Asset Links API listed no statements for the site.
[Passkey reuse](AUTH_PASSKEY_REUSE.md) has the background.

- **Android** ([#3678](https://github.com/GLEECBTC/gleec-wallet/pull/3678)).
  It adds `web/.well-known/assetlinks.json` for the Play app signing key and
  teaches `tool/verify_web_deploy.sh` to check both files. The key's SHA-256,
  `F4:9A:…:00:99`, was read on 8 December from GleecDEX 0.10.0 installed
  from Google Play.
- **iPhone and iPad.** Nothing to change: `ios/Runner/Runner.entitlements`
  claims `webcredentials:dex.gleec.com`, and the site's Apple file names
  `B52ZCS7TMQ.com.GleecDEX.wallet`.
- **Mac** (also [#3678](https://github.com/GLEECBTC/gleec-wallet/pull/3678)).
  It adds the same entitlement to `macos/Runner/Release.entitlements`. CI
  can't check it: every CI macOS build is unsigned, so the entitlement is
  never embedded there. A dispatched Desktop Builds run on 7 December skipped
  the certificate and profile steps for lack of secrets. The first build to
  use the entitlement is the signed `Release-production` build, so regenerate
  the macOS profiles before signing. With a stale profile, signing fails or
  macOS refuses to launch the app.

## 2. Apple and Google accounts

- **Google Play:** `assetlinks.json` holds the SHA-256 of the **app signing**
  key, read on 8 December from the Play Store build. It is not the upload key,
  and it is public, so it is committed. Play Console lists it under App
  integrity. To check it again, on a phone with the Play Store build:

  ```bash
  adb shell pm path --user 0 com.gleec.gleecdex
  adb pull <base.apk path from above> base.apk
  apksigner verify --print-certs base.apk
  ```

  The signer's certificate SHA-256 digest is the same value, in lower case
  without colons. Skip the source stamp certificate in the same output: that
  key is Play's own. `--user 0` avoids a permission error on phones with a
  Samsung Secure Folder.
- **Apple Developer (team `B52ZCS7TMQ`):** enable Associated Domains on the
  App ID `com.GleecDEX.wallet`, which iOS and macOS share. Then regenerate:
  - the iOS App Store profile. 0.11.0 needs this whatever the gates, because
    its iOS entitlements claim `webcredentials:dex.gleec.com` (new in #3612);
  - the macOS Developer ID profile `GleecDEX-B52ZCS7TMQ-Provisioning-Profile`,
    for `Release-production`;
  - the macOS development profile (`MAC_APP_DEVELOPMENT`, for `Release`) and
    any local development profiles. Desktop Builds would download that
    profile from App Store Connect, but the repository has no App Store
    Connect key, so CI never signs.

  Once the capability is on, another domain, such as a backup domain, needs
  no new profiles.

## 3. Machine and toolchain

- **Source:**

  ```bash
  git clone https://github.com/GLEECBTC/gleec-wallet.git && cd gleec-wallet
  git checkout <app main commit>
  git submodule update --init --recursive
  test "$(git -C sdk rev-parse HEAD)" = "$(git rev-parse HEAD:sdk)"
  ```

- **Flutter 3.50.0** (Dart 3.14.0), as `.fvmrc` pins.
  `flutter pub get --enforce-lockfile` must leave `pubspec.lock` unchanged.
- **Android:** JDK 21. The project brings AGP 9.3.2, Gradle 9.5.0 and Kotlin
  2.4.20, and gives Gradle 4 GB (`android/gradle.properties`).
- **Apple:** Xcode with Swift Package Manager, which `pubspec.yaml` turns on.
  Building the macOS app needs Xcode 27: Xcode 26.6 rejects the macOS sources
  of flutter_inappwebview 6.2.0-beta.3
  ([#3715](https://github.com/GLEECBTC/gleec-wallet/pull/3715)). CI builds
  macOS with Xcode 27.2, and iOS on `macos-latest`. Keep CocoaPods installed:
  Flutter still runs it for plugins that need it, so don't run `pod install`
  yourself. Deployment targets are iOS 15.6 and macOS 13.5.
- **Windows:** Visual Studio 2022, as CI's `windows-2022` image. The VS 2026
  toolchain breaks the build. Git must be on `PATH` for the WebView shutdown
  step.
- **Linux:** build on Ubuntu 22.04, so the bundle runs on glibc 2.35. Install
  the packages in `.github/scripts/setup_linux_dependencies.sh`, which include
  `libfido2-dev`. Without it CMake only warns and builds a stub, and the
  release check refuses the bundle. Docker builds with `.docker/build.sh`
  install `libfido2-dev` in their image and run `tool/verify_linux_runtime.py`
  on the bundle
  ([#3677](https://github.com/GLEECBTC/gleec-wallet/pull/3677)).
- **GitHub token:** `export GITHUB_API_PUBLIC_READONLY_TOKEN=<any GitHub token>`,
  so the SDK build transformer isn't held to 60 unauthenticated requests an
  hour.
- **Firebase:** apply the production configuration patch in
  [FIREBASE_SETUP.md](FIREBASE_SETUP.md). The committed placeholders turn
  Analytics off without a warning.

## 4. Defines

Pass these to every build (bash or zsh):

```bash
DEFINES=(
  --dart-define-from-file=docs/LIFI_PRODUCTION_BUILD_DEFINES.json
  --dart-define=TRON_GASLESS_ENABLED=true
  --dart-define=TRON_GASLESS_RECEIVE_ENABLED=true
  --dart-define=TRON_GASLESS_BASE_URL=https://quicknode.gleec.com/gasfree/tron
  --dart-define=TRON_GASLESS_SERVICE_PROVIDER=TLntW9Z59LYY5KEi9cmwk3PKjQga828ird
  --dart-define=COMMIT_HASH="$(git rev-parse HEAD | cut -c1-7)"
  --dart-define=BUILD_DATE="$(date -u '+%Y-%m-%dT%H:%MZ')"
  --dart-define=FEEDBACK_API_KEY="$FEEDBACK_API_KEY"
  --dart-define=FEEDBACK_PRODUCTION_URL="$FEEDBACK_PRODUCTION_URL"
  --dart-define=TRELLO_BOARD_ID="$TRELLO_BOARD_ID"
  --dart-define=TRELLO_LIST_ID="$TRELLO_LIST_ID"
  --dart-define=TRELLO_API_KEY="$TRELLO_API_KEY"
  --dart-define=TRELLO_TOKEN="$TRELLO_TOKEN"
  --dart-define=MATOMO_URL="$MATOMO_URL"
  --dart-define=MATOMO_SITE_ID="$MATOMO_SITE_ID"
)
```

Then set `EXTRA` for the platform:

| Platform | `EXTRA` |
| --- | --- |
| Web, Linux | `EXTRA=()` |
| Windows | `EXTRA=(--dart-define=GLEEC_WINDOWS_EXECUTABLE_KDF=true)` |
| Android, iOS, macOS | `EXTRA=(--dart-define=WALLET_EXISTING_PASSKEY_ENABLED=true)` |

- With a live [backup domain](#passkey-backups), Android, iOS and macOS also
  take `--dart-define=WALLET_BACKUP_RP_ID=<backup domain>`.
- Without `GLEEC_WINDOWS_EXECUTABLE_KDF=true`, Windows loads `kdflib.dll`, the
  setup that failed the 4 December close checks.
- **`FEEDBACK_API_KEY` is required:** without it the geo-policy lookup fails
  and no coin activates. The secrets come from their owner; never commit or
  log them.
- The LI.FI file pins the production profile, and the four `TRON_GASLESS_*`
  values equal the compiled defaults. Add no other LI.FI defines.
- Leave these unset:
  - `GEO_BLOCK`, `BYPASS_LEGAL_DOCUMENT_GATE`, `ANALYTICS_DISABLED`, `CI` and
    `DEBUG_WALLET_FILE`;
  - `WALLET_PASSKEY_RP_ID` (the default is `dex.gleec.com`);
  - `WALLET_IMMEDIATE_LOCK_REQUIRED`, which removes the lock delay;
  - the `WALLET_BACKUP_GOOGLE_*` pair;
  - every `SOLANA_*` define and `KDF_COINS_STORAGE_NAMESPACE`. Their defaults
    are the production setting, and the commit and catalog defines make a
    preview candidate.

## 5. Build

Every target needs two passes. The first downloads the KDF and coin assets and
is expected to fail. The second registers them. CI repeats the first pass up to
three times until `assets/config/coins.json`, `assets/config/coins_config.json`
and `assets/coin_icons/png/kmd.png` exist under
`sdk/packages/komodo_defi_framework/`. Native targets fetch and verify the
pinned engine before the first pass.

```bash
flutter pub get --enforce-lockfile
dart run tool/prefetch_native_kdf.dart <engine>  # native targets only
flutter build <target> --no-pub --release <flags> "${DEFINES[@]}" "${EXTRA[@]}" || true  # first pass
find build -mindepth 1 -maxdepth 1 ! -name native_assets -exec rm -rf {} +
flutter pub get --enforce-lockfile
flutter build <target> --no-pub --release <flags> "${DEFINES[@]}" "${EXTRA[@]}"
python3 tool/prepare_wallet_web_assets.py build/web  # web only
python3 tool/verify_wallet_artifacts.py build
```

| Platform | `<engine>` | `<target> <flags>` | Output |
| --- | --- | --- | --- |
| Web | — | `web --csp --no-web-resources-cdn` | `build/web` |
| macOS | `macos` | `macos --flavor production` | `build/macos/Build/Products/Release-production/Gleec DEX.app` |
| Windows | `windows` | `windows` | `build/windows/x64/runner/Release` |
| Linux | `linux` | `linux` | `build/linux/x64/release/bundle` |
| Android | `android` | `appbundle --build-number <N>` | `build/app/outputs/bundle/release/app-release.aab` |
| iOS | `ios` | `ipa --build-number <N>` | `build/ios/ipa` |

The web flags are required. The hosting policy allows scripts only from the
site itself, and these flags keep the renderer and every script local. CI's
web builds and previews use the same flags.

## 6. Sign and package

Follow [SIGN_RELEASE.md](SIGN_RELEASE.md) and the 0.10.0 process, with these
changes:

- **macOS:** `--flavor production` selects Developer ID signing, the
  `GleecDEX-B52ZCS7TMQ-Provisioning-Profile` profile and the hardened runtime.
  Notarize as in [contrib/README.md](../contrib/README.md). There is no
  separate KDF helper to sign any more: the engine is
  `Contents/Frameworks/libkdflib.dylib`. Never use `codesign --deep`.
- **Android:** put the Play **upload** key in `android/key.properties`
  (`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). An incomplete file
  fails the build, and a release build never falls back to the debug key.
  Without the file the bundle is unsigned. Never pass
  `-PgleecInternalTesting`: it builds the debug-signed internal app
  `com.gleec.gleecdex.onboardinginternal`. `<N>` must exceed the current Play
  versionCode of `com.gleec.gleecdex`; `0.11.0+0` alone gives versionCode 1.
  Play re-signs the bundle with the app signing key that `assetlinks.json`
  names.
- **iOS:** sign with the distribution identity and the App Store profile
  that has Associated Domains. Any re-upload needs a higher `--build-number`.
- **Desktop archives:** `gleecdex_macos_0.11.0.dmg`,
  `gleec_wallet_windows_0.11.0.zip` and `gleec_wallet_linux_0.11.0.tar.gz`,
  each with a detached `.asc`, and a signed `SHA256SUMS.asc`.

## 7. Verify every output

1. **CI's checks.** `tool/verify_wallet_artifacts.py build` runs in the build
   step above. Also, as CI does:
   - **macOS:** `xcrun lipo -archs` on `Contents/Frameworks/libkdflib.dylib`
     lists `arm64` and `x86_64`. For each, `xcrun nm -arch <arch> -gjU` lists
     `_mm2_main`, `_mm2_main_status` and `_mm2_stop`.
   - **iOS:** before upload, run the script of the "Verify iOS KDF exports"
     step in `.github/workflows/mobile-builds.yml`
     ([#3705](https://github.com/GLEECBTC/gleec-wallet/pull/3705)) with bash,
     from the repository root. It reads the archived app,
     `build/ios/archive/Runner.xcarchive/Products/Applications/Runner.app`,
     and requires every function the SDK's bindings name to be exported by the
     app or an embedded framework. Then run
     `python3 tool/verify_ios_purpose_strings.py` on the same app
     ([#3723](https://github.com/GLEECBTC/gleec-wallet/pull/3723)). It fails
     when code in the app can ask for location without the matching
     `Info.plist` key, which App Store Connect reports as ITMS-90683.
   - **Android:** `python3 android/verify_apk.py <apk>`. It reads an APK, so
     run it on a universal APK made from the bundle with bundletool.
   - **Linux:** `python3 tool/verify_linux_runtime.py build/linux/x64/release/bundle`.
   - **Windows:** the bundle holds `kdf.exe`, from the official archive.
2. **Integrator:** on each unpacked output (unzip AAB, APK and IPA packages
   first), `grep -r -a -o -h 'gleec-dex-[a-z]*' <output> | sort -u` prints
   only `gleec-dex-production`.
3. **GasFree (web):**
   `grep -a -o -h 'gleec-gasfree-build-policy-v1:[a-z=;]*' build/web/main.dart.js | sort -u`
   prints `gleec-gasfree-build-policy-v1:send=enabled;receive=enabled`.
4. **Bundled inputs:** the engine archives, catalog files and lockfile match the
   final [input manifest](RELEASE_0.11.0_INPUTS.json), once it records the
   official inputs.
5. **App:** Settings shows 0.11.0 and the commit, a fresh install asks for the
   legal consents, and coins activate. On Android, iOS and macOS, with a
   protected wallet, Settings offers **Use an existing passkey**.

## 8. Deploy the web app

```bash
firebase deploy --only hosting:web --project gleec-wallet-official
tool/verify_web_deploy.sh https://dex.gleec.com
```

Always pass `--project`: the default is the preview project. The verifier
checks the wrappers, the headers and both association files, and exits 0 only
when all pass. Then check what devices will read:

```bash
curl -s "https://digitalassetlinks.googleapis.com/v1/statements:list?source.web.site=https://dex.gleec.com&relation=delegate_permission/common.get_login_creds"
curl -s https://app-site-association.cdn-apple.com/a/v1/dex.gleec.com
```

The first must list `com.gleec.gleecdex` with the Play app signing
fingerprint. Google's API caches it for about an hour. The second must show the
`webcredentials` app. Apple's CDN can take a day or more; start the Apple
rounds only after it does.

## 9. Acceptance rounds

Use the signed builds: TestFlight for iOS, Play's internal testing track for
Android (so Play signs it with the app signing key), the notarized Mac app, and
the Windows and Linux packages.

- **Round 6,** [reuse of a web passkey](AUTH_PASSKEY_REUSE.md#acceptance-round):
  iPhone with Apple Passwords and an iPad, both on iOS 18 or later, a Mac on
  macOS 15 or later, Android 11+ with Google Password Manager, Android 9 or
  10, Windows 11 with a FIDO2 key and with Hello, and Ubuntu 22.04 and a
  current Fedora with a PIN-protected key.
- **Round 7,** [move and backup](AUTH_SEED_MOVE_AND_BACKUP.md#acceptance-round):
  moves both ways between iPhone and Android. Run the backup steps only with a
  backup domain, and skip the Google Drive step.
- Return the evidence the [release gates](AUTH_RELEASE_GATES.md#evidence-to-return)
  ask for. A failure in identity, recovery, stale authorization, private data
  or protection blocks that platform's gate.

Rebuild a platform that failed: Android and Apple without
`WALLET_EXISTING_PASSKEY_ENABLED=true`, Windows and Linux with
`WALLET_EXISTING_PASSKEY_ENABLED=false`. Then take it out of the passkey reuse
line in the [release notes](RELEASE_0.11.0.md) and `CHANGELOG.md`.

## Passkey backups

Backups stay off without a backup domain. To turn them on:

1. Register a domain outside `gleec.com`. The app refuses `gleec.com`, its
   subdomains, and any parent or child of `dex.gleec.com`.
2. In `hosting/passkey-backup/`, replace `BACKUP_DOMAIN` in
   `public/.well-known/passkey-endpoints`, and
   `PLAY_APP_SIGNING_SHA256_FINGERPRINT` in
   `public/.well-known/assetlinks.json` with the fingerprint in
   `web/.well-known/assetlinks.json`. Deploy the folder to a Hosting site of its
   own (`firebase target:apply hosting passkey-backup <site>` maps its target),
   and connect the domain.
3. Add `webcredentials:<backup domain>` to `ios/Runner/Runner.entitlements` and
   `macos/Runner/Release.entitlements`, through `dev` and a carry as above.
4. Check the domain with the two cache queries in [step 8](#8-deploy-the-web-app),
   with the backup domain in place of `dex.gleec.com`.
5. Build Android, iOS and macOS with
   `--dart-define=WALLET_BACKUP_RP_ID=<backup domain>` and run round 7's
   backup steps.

## Before and after publishing

- **Before:**
  - The checklist's [distribution qualification](RELEASE_0.11.0_CHECKLIST.md#distribution-qualification)
    is complete, including approved legal terms and provider capacity.
  - Install fresh and upgrade from 0.10.0 on every platform you publish.
  - The release notes name only the platforms whose gates opened.
- **After:**
  - Update `https://defistats.gleec.com/api/v3/dex_version`. The in-app update
    check reads it.
  - After any later web deploy, run `tool/verify_web_deploy.sh` again.

## Changed since the 0.10.0 build

- Android release builds sign with `android/key.properties` and never with
  the debug key.
- Web builds need `--csp --no-web-resources-cdn`.
- Native targets prefetch the engine before the first pass. iOS and macOS take
  it from a checksum-verified XCFramework through Swift Package Manager, and CI
  no longer runs `pod install`.
- macOS has no KDF helper to sign. Release builds use `Release.entitlements`,
  which drops the JIT exception 0.10.0 release builds carried. Building the
  macOS app needs Xcode 27.
- Windows needs `GLEEC_WINDOWS_EXECUTABLE_KDF=true` and ships `kdf.exe`.
- Linux needs `libfido2-dev`, and the bundle must pass
  `tool/verify_linux_runtime.py`.
- iOS needs an App Store profile with Associated Domains, and the archive
  must pass the export and purpose-string checks in
  [step 7](#7-verify-every-output) before upload.
- The web deploy serves the association files, so verify them after every
  deploy.

Known limits are in the [release notes](RELEASE_0.11.0.md#compatibility-and-known-limits).
