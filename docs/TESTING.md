# Testing

The map of every automated-test surface in this repo: what exists, exactly how to run it,
and what gates a PR.

This file is **authoritative for commands**. It is a *pointer* for depth — the wallet-load
tiers live in [WALLET_LOAD_MEASUREMENT.md](WALLET_LOAD_MEASUREMENT.md), the KDF probes in
[tool/README.md](../tool/README.md), the QA rig's design in
[automated_testing/gleec-qa-architecture.md](../automated_testing/gleec-qa-architecture.md).
If a command here drifts from reality, fix it here first.

```bash
# unit + widget (gates every PR)
flutter test test_units/main.dart \
  --dart-define=TRON_GASLESS_ENABLED=true \
  --dart-define=TRON_GASLESS_RECEIVE_ENABLED=true \
  --dart-define=TRON_GASLESS_BASE_URL=https://quicknode.gleec.com/gasfree/tron \
  --dart-define=TRON_GASLESS_SERVICE_PROVIDER=TLntW9Z59LYY5KEi9cmwk3PKjQga828ird

# integration / GUI (gates every PR)
dart run_integration_tests.dart

# KDF wallet-load harness, replay tier (gates every PR)
cd sdk/packages/komodo_defi_harness && flutter test --exclude-tags bench

# SDK package tests (gates PRs updating the sdk gitlink or sdk/**)
cd sdk/packages/komodo_defi_sdk && KDF_HARNESS="" flutter test
```

## 1. Suite map

| Suite | Where | Command | CI workflow | Gates? |
|---|---|---|---|---|
| Unit + widget | `test_units/` | `flutter test test_units/main.dart` **+ 4 defines** | `unit-tests-on-pr.yml` | Yes |
| App workspace packages | `packages/komodo_ui_kit/test`, `packages/komodo_persistence_layer/test` | `flutter test --no-pub packages/komodo_ui_kit/test packages/komodo_persistence_layer/test` | `unit-tests-on-pr.yml` | Yes |
| Integration / GUI | `test_integration/` | `dart run_integration_tests.dart` | `ui-tests-on-pr.yml` | Yes |
| KDF harness — replay | `sdk/packages/komodo_defi_harness` | `flutter test --exclude-tags bench` | `kdf-harness-on-pr.yml` | Yes |
| KDF harness — bench | same | `flutter test --tags bench` + `compare_bench.dart` | `kdf-harness-on-pr.yml` | Yes, at 30% regression |
| KDF harness — process | same | `KDF_HARNESS=1 … --tags process -j 1` | `kdf-harness-nightly.yml` | Never |
| Fiat providers — live | `test_live/` | `flutter test test_live/fiat_provider_health_test.dart` | `fiat-provider-health.yml` (daily, and PRs to `main`) | Release PRs only; never `test_units/main.dart`, because it calls the production proxy |
| SDK — `komodo_defi_sdk` | `sdk/packages/komodo_defi_sdk` | `KDF_HARNESS="" flutter test` | `sdk-unit-tests-on-pr.yml` | Yes |
| SDK — other packages | `sdk/packages/*` | `flutter test` per package | — | No |
| Browser-only unit | `test/` | `flutter test --platform chrome test/…` | — | No |
| Linux security-key bridge | `linux/test/` | `bash linux/test/check_security_key_bridge.sh` (Linux with `libfido2-dev`; a scripted `libfido2.so.1`, no key) | `desktop-builds.yml` (Linux) | Yes |
| Skyvern QA | `automated_testing/` | `python -m runner.runner` | — | No |
| Frame timing | `test_integration/tests/perf_tests/` | `-t perf_tests/perf_tests.dart -D macos -m profile` | — | No |
| Live swaps with funds | the PR's Firebase preview | manual: [SWAP_LIVE_TEST_BRIEF.md](SWAP_LIVE_TEST_BRIEF.md), "How a round runs" | `firebase-hosting-pull-request.yml` deploys the preview | Release checklist only |
| Signed-device smoke run | TestFlight iPhone, signed Mac, Android phone, Windows PC | manual: [RELEASE_SIGNED_DEVICE_SMOKE.md](RELEASE_SIGNED_DEVICE_SMOKE.md) | — | Yes: every release candidate, before testers get it |

## 2. Unit and widget tests

```bash
flutter test test_units/main.dart \
  --dart-define=TRON_GASLESS_ENABLED=true \
  --dart-define=TRON_GASLESS_RECEIVE_ENABLED=true \
  --dart-define=TRON_GASLESS_BASE_URL=https://quicknode.gleec.com/gasfree/tron \
  --dart-define=TRON_GASLESS_SERVICE_PROVIDER=TLntW9Z59LYY5KEi9cmwk3PKjQga828ird
```

### The four defines pin GasFree on

GasFree defaults to these production values (`lib/shared/constants.dart`), so a plain
run passes too; the defines pin them, as CI does. A build that turns GasFree off, or
empties `tronGaslessServiceProvider`, fails every GasFree provider-identity check closed,
and ~36 gas-free tests never reach the state they `await`. They **hang rather than fail**
— an unbounded `bloc.stream.firstWhere` has no deadline — so the symptom is a wedged
runner and a CI timeout, not a red test. The values are non-secret; the source of record
is `.github/workflows/unit-tests-on-pr.yml:9-20` and `test_units/main.dart:101-114`.

`LIFI_PROXY_URL` ([BUILD_RUN_APP.md](BUILD_RUN_APP.md#lifi_proxy_url)) is not one of them.
The suite never starts KDF, so leave it unset; `tests/mm2/lifi_proxy_url_test.dart` covers
how the app reads it.

### The aggregator trap

The app unit/widget step runs *only* `test_units/main.dart`. **A new file under
`test_units/` that is not reachable from it does not run in CI.** Add an import
there when adding a test. Two files are orphaned today — see §9.

The same workflow separately runs the two app-owned workspace package test
directories. This includes the persistence close/reopen regression and the UI
scrollbar focus regression; SDK package suites remain separate.

### Coverage

`unit-tests-on-pr.yml` runs `flutter test` twice: the suite, then a `--coverage` pass via
`.github/actions/code-coverage` with the same four defines. Both are
`continue-on-error: false`, so a wedged coverage run reds the PR just as the suite would.
Change the defines in one place and you must change them in both.

## 3. Integration / GUI tests

`dart run_integration_tests.dart` wraps `flutter drive` and manages the browser
driver. See [Integration and GUI testing](TESTING_INTEGRATION.md) for runner flags,
compile-time definitions, suite selection, test-wallet setup and run recipes.

The guide also separates the MARTY testnet withdrawal from the real-platform
clipboard diagnostic. Supply policy and GasFree configuration explicitly for
the behavior being tested; the runner does not supply those values by default.

## 4. KDF wallet-load harness

Measures wallet load. **Why** the numbers are what they are lives in
[WALLET_LOAD_MEASUREMENT.md](WALLET_LOAD_MEASUREMENT.md); the package internals are in
[its README](../sdk/packages/komodo_defi_harness/README.md). Only the commands live here.

```bash
cd sdk/packages/komodo_defi_harness

# replay tier — what the PR gate runs, per wallet type
KDF_HARNESS_WALLET_TYPE=hd     flutter test --exclude-tags bench
KDF_HARNESS_WALLET_TYPE=iguana flutter test --exclude-tags bench

# benchmark + the gate's own comparison
KDF_HARNESS_WALLET_TYPE=hd BENCH_OUT=build/bench_result.json flutter test --tags bench
dart run tool/compare_bench.dart \
  --baseline tool/bench_baseline.json \
  --current build/bench_result.json \
  --max-regression 0.30

# process tier — nightly only, real binary, real electrum
KDF_HARNESS=1 KDF_TEST_SEED='<throwaway funded seed>' flutter test --tags process -j 1
```

- A bare `flutter test` here runs replay **and** bench; the process tier self-skips
  without `KDF_HARNESS`.
- `-j 1` on the process tier: the RPC port is shared and concurrent files race for it.
- `KDF_TEST_SEED` may only come from the environment. Never upload the harness workspace
  as a CI artifact — it contains a real wallet database.
- **Revert your tree afterwards.** `flutter test` rewrites `pubspec.lock`,
  `sdk/pubspec.lock`, and `sdk/packages/komodo_defi_framework/app_build/build_config.json`;
  the PR gate fails on a dirty tree.

### LI.FI production CI gate

Run `bash .github/scripts/test_lifi_profiles.sh` after resolving the locked Wallet
dependencies. The existing required `validate_code_guidelines` job runs this on
every PR. It runs the public configuration/command regressions and compiles the
Dart policy tests for the compiled default and explicit production profile, checking the expected identity,
178/22 bps, the proxy and serialized KDF startup fields. Staging requests must fail before Flutter starts. No API key, server or
funded wallet is required. The SDK reference YAML must match its canonical JSON;
release event, artifact naming and pinned-action checks are included. The Dart
tests are also imported by `test_units/main.dart`.

The separate `lifi_profile_validation` workflow is a quick Python-only check,
not the required merge gate. See [LI.FI build configuration](LIFI_PRODUCTION_SETUP.md)
for the public artifact records and verification tools.

### LI.FI read-only native smoke

From the wallet root after generating native KDF/coin assets:

```sh
mkdir -p .lifi/evidence
python3 tool/kdf_lifi_quote_smoke.py --json .lifi/evidence/lifi-quote-report.json
```

Generated reports and local log indexes belong in the ignored `.lifi/evidence/`
directory. Keep reusable instructions, validation summaries and frozen-input
manifests in `docs/`; do not link versioned Markdown to local-only reports.

Requires Python 3.9+, generated native KDF/coin assets and live network/proxy
access; optional `--kdf` and `--coins` select those assets. The runner starts a
fresh unfunded wallet, verifies the engine version against the manifest and
activates Arbitrum/Base ETH and USDC. It checks concrete exact amounts, positive
provider minimums, required funding versus estimated gas, one included combined
2% fee and typed unfunded Max rejection naming the native coin.

The RPC allowlist permits version, activation, quote and stop; it rejects init,
approval, withdrawal and broadcast. No existing wallet or seed is read. The runner
deletes its temporary wallet and logs, records failed phases/startup exceptions
and exits nonzero on failure. JSON output contains public quote figures and coin
configuration digests without seeds, credentials or wallet addresses. Its Base
normalization mirrors SDK policy; SDK tests separately cover bundled, cached and
refreshed configurations. See the handover for
[current validation](KDF_LIFI_DECKER_HANDOVER_2026-10-27.md#fresh-validation) and
[historical results](KDF_LIFI_DECKER_HANDOVER_2026-10-27.md#historical-validation-before-the-combined-candidate).

### Solana development acceptance

The [integration guide](SOLANA_INTEGRATION.md) records the candidate manifest,
immutable catalog, isolation requirements and validation evidence. Keep the
[engine dependencies](SOLANA_KDF_DEPENDENCIES.md) open until corrected-engine
runtime checks pass; fixtures do not close them.

```sh
# Safe runner/manifest unit checks, from the wallet root
python3 -m unittest discover -s tool -p 'test_solana*.py'

# Isolated, fresh, unfunded native wallet; never points at existing wallet data
KDF_BINARY="$PWD/.solana/kdf-candidate" python3 tool/solana_smoke.py \
  --coins .solana/coins_config.json \
  --manifest .solana/candidate-manifest.json \
  --json .solana/unfunded-smoke-report.json
```

Solana wallet tests, including deterministic atomic lifecycle/recovery cases,
are registered in `test_units/main.dart`. SDK Solana fixtures run within the
types, RPC, core SDK and harness package suites above. Registry scanner/generator
tests live in the separate coins candidate checkout and run with
`python3 -B -m unittest discover -s utils/tests -p 'test_solana_registry.py'`.
Funded devnet rounds follow the existing live-swap brief and require a person to
commit funds. Production artifacts and catalog pins are not changed by these checks.

## 5. SDK package tests

```bash
cd sdk/packages/komodo_defi_sdk && KDF_HARNESS="" flutter test
```

`KDF_HARNESS` must stay empty: the suite has no process-tier tests, but asset generation
fetches the KDF binary, so anything keying off binary-existence would spawn a real KDF.
The workflow is path-scoped to the `sdk` submodule gitlink and `sdk/**`, so an app-only PR never runs it.

Every other SDK package has tests and **no CI**: `komodo_cex_market_data`,
`komodo_defi_types`, `komodo_coin_updates`, `komodo_defi_rpc_methods`,
`komodo_wallet_build_transformer`, `komodo_coins`, `komodo_defi_framework`,
`dragon_charts_flutter`, `komodo_wallet_cli`, `komodo_ui`, `dragon_logs`,
`komodo_symbol_converter`, `komodo_legacy_wallet_migration`. Run them by hand or they ship
unverified. `komodo_defi_local_auth` has its own suite and must be run separately for auth changes.

### RC lifecycle and persistence validation

Use the version pinned by `.fvmrc` (`fvm flutter`), including when the integration
runner invokes Flutter through `PATH`. Run complete local-auth and changed
RPC/type package suites alongside the SDK suite. Generate test assets at least
once before using `--no-test-assets`; the harness requires the BIP39 word list.

Browser storage and locks need a real browser:

```bash
cd sdk/packages/komodo_defi_sdk
CHROME_EXECUTABLE="$PWD/../../tool/flutter_test_chrome.sh" \
FLUTTER_TEST_CHROME_BINARY='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome' \
fvm flutter test --no-pub --platform chrome --wasm \
  test/withdrawals/gasless_submission_lock_web_test.dart \
  test/withdrawals/pending_gasless_transfer_repository_web_test.dart \
  test/transaction_history/hive_transaction_cache_web_test.dart \
  test/transaction_history/history_cache_platform_key_web_test.dart
```

The wrapper enables software WebGL for headless Wasm tests. Override the binary
path for your platform. Native harness secure-storage mocks verify SDK behavior
and cache continuity, not operating-system keychain protection. The browser
platform-key test registers the real WebCrypto storage implementation.

Full application acceptance must also exercise Dart2Wasm when validating a
Flutter upgrade. A passing Wasm compilation or SDK transport test does not
cover the app's authentication transitions. From the wallet root:

```bash
fvm flutter build web --release --no-pub --wasm --csp \
  --no-web-resources-cdn --output=build/web-wasm \
  --dart-define-from-file=docs/LIFI_PRODUCTION_BUILD_DEFINES.json \
  --dart-define=ANALYTICS_DISABLED=true \
  --dart-define=BYPASS_LEGAL_DOCUMENT_GATE=false \
  --dart-define=TRON_GASLESS_ENABLED=true \
  --dart-define=TRON_GASLESS_RECEIVE_ENABLED=true \
  --dart-define=TRON_GASLESS_BASE_URL=https://quicknode.gleec.com/gasfree/tron \
  --dart-define=TRON_GASLESS_SERVICE_PROVIDER=TLntW9Z59LYY5KEi9cmwk3PKjQga828ird
python3 tool/prepare_wallet_web_assets.py build/web-wasm
GLEEC_TEST_WEB_COMPILER=wasm \
  node test_units/services/wallet_access/web_wallet_recovery.browser.test.js
```

Use Node 22 or later and an installed Chrome, optionally selected with
`GLEEC_TEST_CHROME`. The disposable local server serves Wasm JavaScript modules
with the correct MIME type. The driver fingerprints `main.dart.wasm`, requires
that runtime to load and rejects JavaScript fallback. The recovery flow creates
only unfunded test wallets and checks phrase/file restoration, identity,
derivation and diagnostic canaries. Hosted acceptance remains tied to the
deployed JavaScript digest. See [passkey migration and Android bridge
checks](AUTH_PASSKEY_REUSE.md#automated-regression-checks) for the pre-#3641
migration round and signed-emulator instrumentation.

The PR preview job (`build_and_preview`) runs every browser suite in order with
`python3 tool/run_auth_browser_acceptance.py`, against a JavaScript build in
`build/web`: the build above without `--wasm` and `--output`, then
`python3 tool/prepare_wallet_web_assets.py build/web`. To reproduce a timing
failure from a slower runner, set `GLEEC_TEST_CPU_THROTTLE` (for example `6`).
The driver then slows every tab's CPU by that factor through CDP. A failed wait
in `web_credential_release` prints `STEP_STATUS` with each open tab's lock
client id and the ids that hold or wait for the vault lock.

The explicit geo-disable branch has a separate compile-time regression. From
the wallet root, run:

```bash
fvm flutter test --no-pub --dart-define=GEO_BLOCK=disabled \
  test_units/bloc/trading_status/trading_status_disabled_policy_test.dart
```

It uses the real repository/service with a network client that throws if called.
The normal aggregator registers this case but skips it without that define.

## 6. Skyvern QA runner

Vision-based E2E against a **deployed** web build. See
[automated_testing/README.md](../automated_testing/README.md) for the runbook and
prerequisites; the architecture is in `automated_testing/gleec-qa-architecture.md`.

```bash
cd automated_testing
python -m runner.runner --tag smoke --single
```

It is **not wired into CI** — nothing under `.github/` references `automated_testing`.

## 7. Frame timing

Frame-rate and jank measurement. Two tiers, both opt-in.

```bash
# automated: opt-in target, native profile build
dart run_integration_tests.dart -t perf_tests/perf_tests.dart -D macos -m profile
cat build/frame_result.json

# field: in-app recorder, writes into the diagnostic log
fvm flutter run -d macos --profile --dart-define=FRAME_TIMING_CAPTURE=true
# then Settings -> Diagnostic Logging, reproduce, Download Logs
dart run tool/parse_wallet_load_log.dart ~/Downloads/<log-file>
```

A jank frame is one where `max(buildDuration, rasterDuration)` exceeds the frame budget
(`1000 / refreshRate` ms); severe at 3×. **The budget is device-dependent** — 16.67ms at
60Hz, 8.33ms at 120Hz ProMotion — so every result carries its own `refresh_hz`, and
results measured against different budgets are different quantities, not noisier ones.

`-D macos -m profile` is the authoritative target. Debug timings are meaningless (JIT,
asserts on); web CanvasKit raster is a different quantity and KDF shares the main thread
there; headless Linux CI rasterizes in software.

### Read the yield, not just the jank ratio

Build and raster durations only describe frames that **happened**. On web a long task
stops the frame happening at all — the browser never fires the rAF — so a blocked main
thread produces *fewer* frames rather than slower ones, and the jank ratio reads as
healthy while the UI is visibly frozen. Both capture paths therefore also report the
frame-arrival view, from `computeFrameGapMetrics`:

| field | reads as |
|---|---|
| `gap_p50_ms` | when the app painted, did it paint on time — **the gate** |
| `gap_worst_ms` | longest single stretch with nothing painted |
| `yield_pct` | frames painted ÷ frames offered — informational, see below |
| `stall_ms` / `missed_frames` | total time, and refresh slots, that painted nothing |
| `ui_ms` / `raster_total_ms` | Flutter's own share of the span |

**Yield is not a gate.** It only means "the UI froze" in a window where
something animated the whole time. The hermetic scroll flow measures ~30% yield
across runs with a median gap of one frame budget — it painted perfectly and had
nothing to do between flings. The median gap is the honest test, because idle
cannot move it; `gap_worst_ms` catches outright freezes.

`ui` and `raster` are reported separately and **must not be summed on native**, where
raster is a different thread that pipelines with the next frame's build — the two can
exceed the span. On web they are the same thread and do add up to Flutter's share.

A capture can legitimately show `PASS` on jank and `FAIL` on yield. That combination is
the signature of a blocked main thread, not a contradiction.

The `frames[<span>][attrib]` line names what blocked it, from a `long-animation-frame`
observer. Chrome-only, with a 50ms floor, and it credits a task to its entry point — so
wasm called synchronously from Dart is charged to `dart-app` and the KDF figure is a
**floor**. Non-Chrome reports `attribution none` rather than zeroes.

### Spans

| span | window |
|---|---|
| `wallet_load` | `signed_in` → `first_balance` |
| `activation_storm` | the whole initial activation fan-out, from `CoinsBloc` |
| `login_activation_storm` | the driven equivalent, integration suite only |

`activation_storm` exists because `first_balance` is defined as *one* asset having both a
balance and a price, so `wallet_load` closes while the rest of the fan-out is still
running — which is where the jank is.

Spans report **600ms after they close**, not immediately: the engine only flushes
`FrameTiming` when a new frame is submitted and the batch is over ~100ms old, so reporting
on close silently discards the tail — the jankiest part of a stall.

### The login flow

Off by default; it needs a funded seed and network, takes minutes, and is not repeatable
inside one app instance (the second login activates from warm caches):

```bash
dart run_integration_tests.dart -t perf_tests/perf_tests.dart -m profile \
  --dart-define=PERF_LOGIN_ACTIVATION=true
```

Login is driven *before* the measured window opens. `measureFramesUntil` switches the
binding to `benchmarkLive`, under which `pump()` requests are ignored — otherwise the
driving loop manufactures the very frames it is counting — and `restoreWalletToTest` needs
those pumps honoured. The two cannot share a window.

### Running it here: use the pinned SDK

`run_integration_tests.dart` invokes bare `flutter`, which resolves through `PATH`, while
`.fvmrc` pins the project to a different version. The mismatch surfaces as a compile error
inside `flutter_test` (`_TestFlutterView` missing a `FlutterView` member), which looks like
a code problem and is not. Until the runner is taught to respect FVM, drive it directly:

```bash
chromedriver --port=4444 --silent &
fvm flutter drive --driver=test_driver/integration_test.dart \
  --target=test_integration/tests/perf_tests/perf_tests.dart \
  -d web-server --browser-name chrome --no-headless --driver-port=4444 \
  --profile --dart-define=testing_mode=true --dart-define=CI=true \
  --dart-define=ANALYTICS_DISABLED=true
```

**Check the artifact, not the exit code** (§9.1): the runner has been observed exiting 0
on a run whose build failed outright. Confirm `END PERF TESTS` printed and that
`build/frame_result.json` has a fresh mtime.

This is deliberately **not** in the default suite list: it costs seconds per measurement
window, asserts nothing about correctness, and a perf target that reds a functional CI run
trains people to ignore functional CI.

### There is no baseline yet, on purpose

`tool/frame_baseline.json` does not exist. Recording one requires an authoritative run,
and `-D macos -m profile` currently cannot build here — the Debug/Profile configuration
has no provisioning profile (§9). Committing a web-measured baseline would be worse than
having none: it would pin a number from a different renderer on a thread KDF shares.

When the macOS provisioning is fixed, take a run, commit it as `tool/frame_baseline.json`
mirroring the shape of `sdk/packages/komodo_defi_harness/tool/bench_baseline.json`, and
give it a `_comment` block stating which display it was measured on, that it is **never
auto-updated**, and which flows are structurally un-gateable (activation is network-bound;
route-open always carries the first-frame outlier).

Phase 2 — the activation and chart-render flows, a `tool/compare_frames.dart` comparator,
and an informational job in `kdf-harness-nightly.yml` — is deliberately deferred. Gating
needs ~20 nightly samples first: a 30% tolerance on a 3ms p90 is a 0.9ms band, narrower
than scheduling noise on a shared runner, and a flaky perf gate gets ignored within a
fortnight. The chart flow additionally needs keys added to
`packages/komodo_ui_kit/lib/src/inputs/time_period_selector.dart`, which today has none.

## 8. Which suite do I run?

| Change | Run | Also consider |
|---|---|---|
| Pure Dart logic in `lib/` | unit | — |
| A BLoC or its states/events | unit | integration, if it drives a screen a suite touches |
| A widget carrying a `Key` a test uses | unit **and** integration | grep `test_integration/` for the key first |
| Anything GasFree / TRON | unit **with all four defines** | integration requires explicit defines and a GasFree-specific scenario |
| The LI.FI proxy (`LIFI_PROXY_URL`, [BUILD_RUN_APP.md](BUILD_RUN_APP.md#lifi_proxy_url)) | unit, plus the `komodo_defi_framework`, `komodo_defi_local_auth`, `komodo_defi_sdk` and harness replay suites | a routed quote through the proxy, the default, or another one with `fvm flutter run --dart-define=LIFI_PROXY_URL=<proxy URL>`. KDF does not check the URL when it starts, so a wrong one shows up as failed quotes, not a failed start. A proxy that refuses KDF's signature fails them the same way |
| Auth, activation, pubkeys, balances, storage | SDK **and** harness replay | nightly process tier if it touches the real binary |
| Anything that could move wallet-load timing | harness replay + bench | update `tool/bench_baseline.json` by hand in the same PR |
| An RPC request/response type | SDK + harness replay | serialisation bugs surface only on transports that `jsonEncode` |
| An `sdk/packages/*` package other than `komodo_defi_sdk` | that package's own `flutter test` | not gated — run it or it ships unverified |
| Login / wallet-manager / DEX / fiat UI flows | integration | `-t` a single suite while iterating |
| `linux/security_key_channel*` | the Linux security-key bridge check (§1), as a non-root user so the no-access case runs | the acceptance round in [AUTH_PASSKEY_REUSE.md](AUTH_PASSKEY_REUSE.md) with a real key |
| List, chart, or animation rendering | frame timing (§7) | unit for the logic underneath |
| Full regression on a deployed build | Skyvern | needs the rig; not CI |
| Docs, comments, CI YAML only | none | `flutter analyze` still gates |

## 9. Known-broken and not-run

Current as of the last audit. Each is a real defect, not a caveat.

> Three entries were removed on 2026-08-27 after verifying they had been fixed on this
> branch: the `pumpUntilDisappear` timeout is now a `timeout` parameter defaulting to 60s
> (`widget_tester_pump_extension.dart:55`), `clearNativeAppsData()` uses the Gleec bundle
> ids (`app_data.dart:16-17`), and nothing references `active-coin-item-` any more.
> On 2026-09-05, test-mode startup was also corrected to preserve the integration
> binding's error handler and zone. Previously, application error reporting could
> swallow a test exception and produce a false green run. Regression tests in
> `test_units/services/initializer/app_error_handling_test.dart` cover framework
> and asynchronous failures. For older builds, confirm the suite's final marker
> in the browser log before trusting its reported success.

1. **Legacy migration coverage is registered in the unit gate.** The cleanup
   plate and compatibility dialog suites run from `test_units/main.dart`,
   including default strong-password validation, explicit weak-password opt-in,
   and cancellation. `testTruncateDecimal()` remains commented out.
2. **The macOS Debug/Profile configuration has no provisioning profile.** A
   `-D macos -m profile` run fails at `No profiles for 'com.GleecDEX.wallet' were found`.
   Only the Release configuration (bundle id `com23.GleecDEX.wallet`, Developer ID
   signing) is set up. Until that is fixed, the native perf target of §7 cannot run
   locally, and web is the only path — with the caveat there that web frame numbers are
   not baseline-worthy.
3. **`--timeout=600` is inert.** `flutter drive` only arms that timer when `--screenshot`
   is passed, which the runner never does. A hung integration test has no wrapper-level
   cap; only a test's own `Timeout` bounds it.
4. **`suspended_assets_test` is hardcoded off** (`getTestsList(false)`). The `*.cipig.net`
   URL-blocking machinery is intact but unreachable.
5. **`nfts_tests` and `no_login_tests` are not in the default list** — `-t` only, so they
   run only when someone remembers.
6. **Integration coverage is disabled** in `ui-tests-on-pr.yml` — Hive and other storage
   providers need mocking, and `flutter drive` is deprecated upstream.
7. **`komodo_defi_local_auth` is not in the wallet unit gate.** Run its
   package suite separately. Keep exact per-revision results with the release
   validation artifacts; an older passing count is not current evidence.
8. **`test/gasless_journal_web_key_discovery_test.dart` is `@TestOn('browser')`** and no
   workflow runs it: `flutter test --platform chrome test/…`.
9. **No integration coverage of the GasFree rail** — §3.
10. **Skyvern is not in CI** — §6.
11. **Buy has no working provider.** The fiat-ramps proxy's Banxa key is refused
    (provider code 40104) and its Ramp host key too
    (`AUTH.ACCESS.INVALID_HOST_API_KEY`), so `test_live/fiat_provider_health_test.dart`
    fails and the Banxa case in `fiat_onramp_tests.dart` is deferred until a fixed
    date ([#3559](https://github.com/GLEECBTC/gleec-wallet/issues/3559)). Only new keys on the proxy fix this.

## 10. See also

| Doc | Authoritative for |
|---|---|
| [WALLET_LOAD_MEASUREMENT.md](WALLET_LOAD_MEASUREMENT.md) | the wallet-load tiers, what to measure and why, baseline policy |
| [../tool/README.md](../tool/README.md) | the KDF probes and the log parser |
| [../sdk/packages/komodo_defi_harness/README.md](../sdk/packages/komodo_defi_harness/README.md) | harness internals and its API |
| [TESTING_INTEGRATION.md](TESTING_INTEGRATION.md) | integration runner, test-wallet flows and browser configuration |
| [MANUAL_TESTING_DEBUGGING.md](MANUAL_TESTING_DEBUGGING.md) | debug login, web debugging, crash logs |
| [../automated_testing/README.md](../automated_testing/README.md) | running the Skyvern rig |
| [CONTRIBUTION_GUIDE.md](CONTRIBUTION_GUIDE.md) | the PR checklist |
