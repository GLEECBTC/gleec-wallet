# Gleec Wallet 0.11.0 release checklist

## Initial release candidate — 2 December 2026

The release branch starts at reviewed wallet `dev` `2fc929d27a5c46dce454d12d74dbab5ad2b5b3bd`
and includes the published `0.10.0` ancestry. The resolved source matches
`dev` before the version and release-document changes. The earlier Trezor test
part and locked-swap test are each present once, and the browser settlement
test waits for its own swap UUID to appear in History.

- [x] Set the app version to `0.11.0+0` and prepare the [release notes](RELEASE_0.11.0.md).
- [x] Record the SDK, KDF, bundled coins, lockfile and toolchain used for this
  preview in the [input manifest](RELEASE_0.11.0_INPUTS.json).
- [x] Qualify the initial draft with the protected-branch preview and code
  guideline checks. [Wallet staging #3658](https://github.com/GLEECBTC/gleec-wallet/pull/3658)
- [x] Carry [wallet #3660](https://github.com/GLEECBTC/gleec-wallet/pull/3660)
  and the [SDK 0.10.0 RC](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/464)
  containing the published Solana catalog. Refresh only the wallet lockfile's
  SDK path-package versions for this preview pin.
- [x] Verify SwiftPM packaging on preview head `6f8d0efd`. The iOS device
  binary exported the KDF entry points. The macOS library matched CI byte
  for byte and passed 8/8 lifecycle checks on arm64 and 8/8 on x86_64.
  [SwiftPM carry](https://github.com/GLEECBTC/gleec-wallet/pull/3668) · [RC evidence](https://github.com/GLEECBTC/gleec-wallet/pull/3659#issuecomment-7405086672)
- [x] Record exact-head CI and preview identity for `6f8d0efd`. Unit,
  guideline, browser, mobile, desktop and both replay checks passed. The
  recorded browser preview ran six acceptance suites and matched the app,
  SDK and KDF configuration in the build provenance.
  [RC checks](https://github.com/GLEECBTC/gleec-wallet/pull/3659/checks) · [RC evidence](https://github.com/GLEECBTC/gleec-wallet/pull/3659#issuecomment-7405086672)
- [ ] Verify manual Devnet swaps and recovery, iOS/Android phone moves, and
  eligible Windows/Linux passkey reuse. Passkey backup still needs a configured
  backup domain and signed app association, with separate OAuth setup for Drive.
  [Authentication release gates](AUTH_RELEASE_GATES.md)

The initial RC uses `charl-temp/solana-combined` at `fd8249c9` for preview. The
[KDF release guard](../.github/workflows/kdf-pin-releasable.yml) is expected to
fail on that pin, and remains required for promotion. The current preview SDK
pin is on the long-lived SDK `release-0.10.0` branch.

## Wallet code lock

- [ ] Carry the reviewed Windows runner and WebView2 shutdown fixes. Record
  the accepted dev and release commits in [Wallet RC #3659](https://github.com/GLEECBTC/gleec-wallet/pull/3659).
- [ ] Carry the Settings fix that reports the bundled and active coin
  catalogs separately. [Wallet #3670](https://github.com/GLEECBTC/gleec-wallet/pull/3670)
- [ ] Record the exact Wallet commit, tree, merge-preview identity and
  completed checks on the RC PR as the Opsec review baseline. Run the
  Wallet checks on the frozen preview inputs.
- On the tested Windows 11 x64 RTX 5090 host, the runner and WebView2 changes
  passed both close cases with the KDF DLL unloaded. Loading the preview
  DLL still produced `0xC0000409` in all four close cases. Fresh startup with
  P2P off reached RPC in 0/10 attempts. A loopback peer reached RPC 10/10
  and the disposable wallet reopened with the same identity.
  [Windows test record](AUTH_WINDOWS_VALIDATION.md) · [KDF #51](https://github.com/GLEECBTC/kdf-internal/issues/51)

## Official input freeze

- [ ] Qualify the official equivalent KDF release after Bitcoin/TRON routes
  land. Check that the release engine includes Solana, production EVM LI.FI and
  Bitcoin/TRON LI.FI behavior. Verify the official source revision and build,
  all seven archive hashes and contents, and matching engine markers on each
  platform. [KDF #35](https://github.com/GLEECBTC/kdf-internal/pull/35) · [KDF #49](https://github.com/GLEECBTC/kdf-internal/pull/49)
- [ ] On the official Windows x64 DLL, rerun fresh startup with P2P off and
  with a loopback peer, wallet reopen, and all six isolated Wallet close cases.
  Start the full Wallet UI from a different working directory and check DLL
  loading, wallet startup and normal close on the NVIDIA host.
  [Windows test record](AUTH_WINDOWS_VALIDATION.md) · [KDF #51](https://github.com/GLEECBTC/kdf-internal/issues/51)
- [x] Carry the published catalog `b4e3fbfb`, with wallet-only SOL and
  USDC-SOL, plus the testnet assets TESTSOL, TESTUSDC-TESTSOL and MARTY.
  The preview manifest records the generated file hashes. [SDK #463](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/463)
- [ ] Verify the packaged and served catalog and icons with the official
  engine, including wallet startup offline and with updates available.
  [Solana catalog integration](SOLANA_INTEGRATION.md)
- [ ] Update both SDK engine manifests, requalify the SDK and promote it first
  under [Gitflow](GITFLOW_BRANCHING.md). Read back the published SDK tag and
  main commit, squash the app repin into `dev`, and carry that accepted change
  into the release branch via a focused merge PR. Update
  `SolanaBuildConfig.productionEngineCommit` and keep the new pin in
  `enginesWithOpenWithdrawalDefects` until the corresponding withdrawal tests
  pass. Document the versioned-history and late-token backfill disposition.
  [Solana engine dependencies](SOLANA_KDF_DEPENDENCIES.md)
- [ ] Replace the preview input record with final source, package, archive and
  catalog evidence, and rerun the gates on the repinned head. Verify the
  released SDK pin and KDF guard, sealed app build provenance, and hosted
  preview source identity with the legal availability bypass off. Reconfirm
  production LI.FI and GasFree TRON configuration in every build.

## Distribution qualification

- [ ] On the exact final candidate, exercise [the funded swap round](SWAP_LIVE_TEST_BRIEF.md),
  including Bitcoin/TRON sources and destinations, restart recovery, and
  production fee collection. The operator presses each control that commits
  funds. Confirm provider capacity and approved legal terms before promotion.
- [ ] Verify Solana receive and exact SOL/SPL sends, history and explorer links,
  wallet-only trading policy, and handling of the disabled operations on the
  exact release engine and catalog.
- [ ] Complete the signed install and 0.10.0 upgrade rounds on distributed
  platforms. Cover wallet identity and recovery, existing wallet-file reads,
  new wallet-file reads, the first-run desktop migration, iOS backup exclusions,
  physical authenticators and rollback with retained credential readers.
  [Authentication release gates](AUTH_RELEASE_GATES.md) · [Signing](SIGN_RELEASE.md)
- [ ] Record signed packages, detached signatures and signed `SHA256SUMS` for
  the distribution set. For store artifacts, verify signing identity and
  build-number continuity with the last submitted artifact. Set the store
  build numbers with `--build-number` when packaging the signed AAB and IPA.
  The release owner promotes the approved branch via a merge commit and tags
  the verified main SHA before distribution.
