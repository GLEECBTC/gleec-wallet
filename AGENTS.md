# Repository Guidelines for Agents

This repository is a Flutter project. The environment has all Dart and Flutter dependencies pre-fetched during setup, but network access is disabled afterwards. Use the commands below to work with the project.

## Setup

```bash
flutter pub get --enforce-lockfile
```

If the above fails due to the offline environment, add the `--offline` flag.

## Static Analysis and Formatting

Run analysis and formatting (only on changed files) before committing code:

```bash
flutter analyze

dart format [files]

```

## Running Tests

Unit tests pass and gate every PR. Run them:

```bash
flutter test test_units/main.dart \
  --dart-define=TRON_GASLESS_ENABLED=true \
  --dart-define=TRON_GASLESS_RECEIVE_ENABLED=true \
  --dart-define=TRON_GASLESS_BASE_URL=https://quicknode.gleec.com/gasfree/tron \
  --dart-define=TRON_GASLESS_SERVICE_PROVIDER=TLntW9Z59LYY5KEi9cmwk3PKjQga828ird
```

GasFree is on by default, so a plain run passes too; the four dart-defines pin the production values as CI does. A build that turns GasFree off (`TRON_GASLESS_ENABLED=false`) makes ~36 GasFree tests hang rather than fail and wedge the whole run. CI runs *only* `test_units/main.dart`, so a new test file must be imported there or it never runs.

Integration/GUI tests (`dart run_integration_tests.dart`), the KDF harness, the SDK package suites, and the full CI map are documented in `docs/TESTING.md`. If a suite is red, name the failing test — do not generalise it to the others.

Live swap tests with real funds are a manual round on the PR's preview: follow "How a round runs" in `docs/SWAP_LIVE_TEST_BRIEF.md`. A person presses every control that commits funds; an agent prepares each swap up to its review, notifies them, and verifies everything else.

Device-only behaviour counts as tested only on a signed build on a real device: Keychain and Keystore access, Face ID and Touch ID, Password AutoFill, capture protection, the clipboard, iOS archive stripping and App Store processing. The Simulator, unsigned builds and test fakes don't count. A PR that changes such behaviour lists its signed-device checks, and a maintainer runs them before the merge. Anything left "not covered on a signed device" blocks a release. Before a release candidate reaches testers, run `docs/RELEASE_SIGNED_DEVICE_SMOKE.md`.

## Additional Documentation

### Code Styles/Standards

Follow the existing architecture and style of the codebase: BLoC where applicable, general OOP/SOLID guidelines. Commit messages and PR titles follow Conventional Commits (`type(scope): summary`).

### Platform interop

Prefer implementing platform interop in Dart as far as supported APIs allow. Use `dart:ffi` or generated platform bindings for native APIs, and `dart:js_interop` with `package:web` in browsers. Keep required host-language code thin behind a Dart interface and keep orchestration and tests in Dart where practical.

### Gleec Wallet

Detailed instructions for building and running the app can be found in `docs/BUILD_RUN_APP.md` and other files in the `docs/` directory. See `README.md` for an overview of available documentation, and `docs/TESTING.md` for every test surface.

Agents may pass `--dart-define=GEO_BLOCK=disabled` to Flutter for any local Gleec Wallet build, including release-mode qualification builds.

The majority of the crypto/API-related operations are abstracted out to the `komodo_defi_sdk` and its associated packages e.g. `komodo_defi_types`.

### Komodo DeFi Flutter SDK

The SDK is vendored into this repo as the `sdk/` submodule (upstream: `komodo-defi-sdk-flutter`). Its packages live in `sdk/packages/` — `komodo_defi_sdk`, `komodo_defi_types`, `komodo_defi_framework`, `komodo_defi_rpc_methods` and others. The top-level `packages/` directory is *not* the SDK; it holds app-owned packages (`komodo_ui_kit`, `komodo_persistence_layer`).

For features involving RPC requests, the typed request/response classes in `sdk/packages/komodo_defi_rpc_methods/lib/src/rpc_methods/` are the reference — they are grouped by domain (`activation/`, `hd_wallet/`, `transaction_history/`, `trading/`, …). Read the applicable request, its response shape, and its existing callers before adding one.

## KDF is read-only

KDF, the Komodo DeFi Framework engine, belongs to the KDF team. Agents never write to a KDF repository: `GLEECBTC/kdf-internal`, `GLEECBTC/komodo-defi-framework` or `KomodoPlatform/komodo-defi-framework`.

- No pushes, branches, tags, pull requests, merges, reviews, comments, issues or CI runs there, whether by git, `gh`, the GitHub API, an MCP tool or a browser.
- Write KDF code only to debug a problem locally. Never commit it to a KDF branch or to any other repository, and never ship it in a build meant for others.
- Hand what you find to the maintainer you work for: the problem, the evidence and your local patch if you have one. The KDF team decides what changes in KDF.
- Reading KDF is fine, and so is building a downloaded copy locally for tests.
- Wallet and SDK code that uses KDF changes as usual. The SDK's `komodo_defi_framework` package is SDK code, and moving the SDK's KDF pin to a build the KDF team published is an SDK change.
- If a task seems to need a change in KDF, stop and say what would have to change there.

## PR Guidance

Commit messages should be clear and descriptive. When opening a pull request, summarize the purpose of the change and reference related issues when appropriate. Ensure commit messages and PR title follow the Conventional Commits standard.

<!-- The following sections are automatically generated during environment setup -->
