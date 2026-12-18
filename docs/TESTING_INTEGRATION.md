# Integration and GUI testing

This guide covers the wallet integration runner, its configuration and test-wallet
flows. See [Testing](TESTING.md) for the complete suite map and unit, SDK, replay
and performance gates. Run the commands below from the wallet checkout root.

`dart run_integration_tests.dart` wraps `flutter drive`. It starts and stops the browser
driver itself, so no manual `chromedriver` step is needed for Chrome.

## Flags

| Flag | Short | Default | Allowed | Notes |
|---|---|---|---|---|
| `--help` | `-h` | — | — | prints usage, exits 0 |
| `--verbose` | `-v` | false | — | passes `-v` to `flutter drive` |
| `--testToRun` | `-t` | `''` | path under `test_integration/tests/` | **replaces** the whole default list |
| `--browserDimension` | `-b` | `1024,1400` | `H,W` | rewritten to `HxW`. Web only |
| `--displayMode` | `-d` | `no-headless` | `headless`, `no-headless` | local default opens a visible browser. Web only |
| `--device` | `-D` | `web-server` | `web-server`, `chrome`, `linux`, `macos`, `windows`, `ios`, `android` | anything but `web-server` takes the native path |
| `--runMode` | `-m` | `profile` | `release`, `debug`, `profile` | `profile` also emits `--profile-memory=memory_profile.json` |
| `--browser-name` | `-n` | `chrome` | `chrome`, `safari`, `firefox` | `CHROME_EXECUTABLE` pins the Chrome binary |
| `--driver-port` | `-p` | `4444` | — | web only |
| `--pub` | — | false | — | `flutter pub get` before each group |
| `--concurrent` | `-c` | false | — | not recommended with the current build steps |
| `--keep-running` | `-k` | false | — | maps to `--keep-app-running` |
| `--dart-define` | — | none | `KEY=VALUE`, repeatable | forwarded to native and web Flutter builds; commas remain part of the value |

**`-d` is display mode; `-D` is device.** They are not `flutter`'s letters. Getting them
backwards is the classic mistake here.

## What the runner injects — and what it does not

Three defaults, on both the native and web paths, followed by explicitly supplied
`--dart-define` values:

```
--dart-define=testing_mode=true       # lib/shared/constants.dart -> isTestMode
--dart-define=CI=true                 # -> isCiEnvironment
--dart-define=ANALYTICS_DISABLED=true # -> analyticsDisabled
```

GasFree is compiled off unless all required `TRON_GASLESS_*` values are supplied.
`testing_mode` itself changes error handling and log verbosity; it does not supply
authentication, geo-policy or KDF configuration. Without geo-provider credentials,
policy stays unavailable and activation waits. Use the configured provider to test
live restrictions, or explicitly select the supported `GEO_BLOCK=disabled` behavior
for other wallet-flow checks. Record that choice with the result.

The balance/receive diagnostic does not submit a withdrawal:

```sh
dart run_integration_tests.dart \
  -t wallets_tests/test_withdraw_balance.dart -D web-server -d headless -m release \
  --dart-define=GEO_BLOCK=disabled
```

This mode does not validate live geo-service responses. The policy unit and Wasm
regressions separately cover delayed lookup, failure, late restrictions and recovery.

The withdrawal integration is independent of clipboard support:

```sh
dart run_integration_tests.dart \
  -t wallets_tests/test_withdraw.dart -D web-server -d headless -m release \
  --dart-define=GEO_BLOCK=disabled
```

It uses the funded test-wallet fixture and submits 0.01 MARTY. Before sending it
checks the runtime asset is MARTY with `is_testnet=true`, the amount is exactly
0.01, the max-amount option is off, and the recipient matches the entered fixture
address. It verifies the submission receipt and records its transaction hash;
it does not wait for blockchain confirmation. This exercises standard UTXO
withdrawal, not the TRON GasFree rail.

The separate receive diagnostic forwards the actual copy-button request to the
platform delegate and verifies its response and address. It bypasses Flutter's
default test clipboard mock and records success-message visibility separately.

## Suites

| Suite (`-t` path) | In the default run | Logs in via `restoreWalletToTest` |
|---|---|---|
| `wallets_tests/wallets_tests.dart` | yes | yes |
| `wallets_manager_tests/wallets_manager_tests.dart` | yes | **no** — it *is* the auth test; drives import directly |
| `dex_tests/dex_tests.dart` | yes | yes |
| `misc_tests/misc_tests.dart` | yes | yes, after the theme and feedback tests |
| `fiat_onramp_tests/fiat_onramp_tests.dart` | yes | yes |
| `nfts_tests/nfts_tests.dart` | **no** — `-t` only | yes |
| `no_login_tests/no_login_tests.dart` | **no** — `-t` only | mostly no, but see below |
| `suspended_assets_test/suspended_assets_test.dart` | **no** — hardcoded off | n/a |
| `perf_tests/perf_tests.dart` | **no** — `-t` only, by design ([frame timing](TESTING.md#7-frame-timing)) | no |

### On-ramp checks

The default `fiat_onramp_tests/fiat_onramp_tests.dart` target opens Buy, waits
up to a minute for the on-ramp to price the default purchase or to say why it
can't, then switches to Sell and back. It never opens a checkout. While the
fiat-ramps proxy has no working provider the on-ramp settles on its
unavailable message, which passes: this target checks that the page works, not
that a provider is up. Whether a provider is up is the live check's job.

The on-ramp's providers live in the SDK's `komodo_fiat_onramp` package, with
its own tests; `shippedFiatProviders()` in `lib/bloc/fiat/fiat_onramp_config.dart`
lists the ones Buy offers. Debug builds use the providers' test environments;
profile and release builds use production.

### Live provider check

`test_live/fiat_provider_health_test.dart` calls fiat-ramps.gleec.com with the
providers Buy ships, in production mode, and fails unless each one lists
currencies, sells this wallet's Bitcoin and Litecoin, and prices 100 USD → BTC,
100 EUR → BTC and 100 EUR → LTC at positive amounts. It reads response bodies
on purpose: the proxy relays provider errors, including refused credentials,
inside HTTP 200 replies. It runs in seconds, needs no browser or wallet, and
sends only GET requests, so it can't open an order. It reads the coins config
the build generates, so generate the assets first:

```bash
flutter test test_live/fiat_provider_health_test.dart
```

`.github/workflows/fiat-provider-health.yml` runs it every day and on pull
requests to `main`. A failure that says a provider "refused the fiat-ramps
proxy credentials" needs new keys on the proxy; no app change can fix it. Until
the proxy serves Transak's `/api/v1/transak` route, the check fails with
"unavailable".

No automated target completes a purchase. A person presses Buy and pays in any
live round.

### Live KDP browser diagnostic

The explicit `kdf_tests/lifi_proxy_quote_smoke.dart` target checks the frozen
`35f0bde` WASM engine against the live LI.FI proxy. It activates Arbitrum assets
and verifies an exact quote, a positive minimum and the included 2% commission.
Its RPC allowlist permits only version, activation and quoting. It submits no
approval or swap and is not in the default GUI suite.

```bash
dart run_integration_tests.dart \
  -t kdf_tests/lifi_proxy_quote_smoke.dart \
  -d headless -n chrome -m profile \
  --dart-define GEO_BLOCK=disabled \
  --dart-define LIFI_PROXY_URL=https://quicknode.gleec.com/lifi
```

Use the candidate's default commission settings. An intentional engine repin or
commission-policy change requires reviewing this frozen-candidate assertion.
Like the native quote smoke, this is a live connectivity check, not funded
execution or production-capacity evidence.

`no_login_tests` is not entirely login-free: `no_login_taker_form_test.dart` calls
`restoreWalletToTest` and must stay last in its group.

## The test wallet

`test_integration/helpers/restore_wallet.dart` imports wallet `my-wallet` with password
`Y7!m9pQ2rV4#sT6z` in iguana mode. The seed is a randomly chosen **funded WIF key**
from `helpers/get_funded_wif.dart` — RICK/MORTY testnet keys, not secrets, not a BIP39
mnemonic. Because it is not a mnemonic, the helper must confirm the app's custom-seed
dialog. Legal acceptance is tied to the normal Create, final Import, Log in, or hardware
Continue submission beside the linked notice. Updated terms add an inline notice
to those same forms; there is no checkbox or separate acceptance step. Opening a
form or legal document does not record acceptance. Legal state, notice, and form
regressions are included in `test_units/main.dart`.

## Web vs native

The web path (`-D web-server`, the default) serves the app and drives a real browser via
chromedriver, which issues a **fresh browser profile per session** — so storage is clean
every run. The native path (`-D macos|linux|windows|…`) first calls `clearNativeAppsData()`.
Check that the paths in `test_integration/runners/app_data.dart` match the build
being tested before assuming a clean native profile. See the
[known limitations](TESTING.md#9-known-broken-and-not-run) for native build issues.

## Recipes

```bash
dart run_integration_tests.dart -t 'wallets_tests/wallets_tests.dart'
dart run_integration_tests.dart -n safari -m release
dart run_integration_tests.dart -d headless -b '1600,1024' -n chrome -m profile  # = the Linux CI leg
dart run_integration_tests.dart -D macos -m debug
```

`Process.run` buffers all output until the run exits — nothing streams, not even the
build. With `-d no-headless` the visible browser window is your progress signal.
