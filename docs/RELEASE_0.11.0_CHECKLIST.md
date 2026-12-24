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
- [x] Verify the SwiftPM builds on the candidate. Check the iOS device exports
  and the bundled KDF library on both macOS architectures. The 4 December
  [RC record](https://github.com/GLEECBTC/gleec-wallet/pull/3659#issuecomment-7405086672)
  at `6f8d0efd` found the iOS device exports present and the macOS KDF universal,
  with lifecycle 8/8 on both architectures. Later carries don't change Apple packaging.
  [Wallet #3666](https://github.com/GLEECBTC/gleec-wallet/pull/3666) · [SDK #469](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/469)
- [ ] Record current-head unit, code guideline, Chrome/Safari, mobile and
  desktop build checks and deployed preview identity on [wallet RC #3659](https://github.com/GLEECBTC/gleec-wallet/pull/3659)
  for each new head. The 4 December record covers `6f8d0efd` only.
- [ ] Verify manual Devnet swaps and recovery, iOS/Android phone moves, and
  eligible Windows/Linux passkey reuse. Passkey backup still needs a configured
  backup domain and signed app association, with separate OAuth setup for Drive.
  These were still open at the 7 December hand-over, with no results recorded.
  [Authentication release gates](AUTH_RELEASE_GATES.md)

The initial RC used `charl-temp/solana-combined` at `fd8249c9` for preview, and
then `temp-preview/dev-lifi-utxo-tron` at `887a3c24`, then KDF's release
build of kdf-internal `dev` at `e4003149`. It now uses KDF's `v3.3.0-beta`
release at `bbe81f87` on `main`, which the
[KDF release guard](../.github/workflows/kdf-pin-releasable.yml) accepts. The
SDK pin is on the long-lived SDK `release-0.10.0` branch.

## Review hand-over — 7 December 2026

The candidate went to code review on 7 December. The [tester and reviewer
handoff](RC_0.11.0_TESTER_REVIEWER_HANDOFF.md) gives the scope, pins and open gates.

- [x] Carry the Windows runner and WebView2 shutdown fixes and the Wallet-owned
  Windows engine from [Wallet #3674](https://github.com/GLEECBTC/gleec-wallet/pull/3674)
  and [SDK #472](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/472).
  The Windows build sets `GLEEC_WINDOWS_EXECUTABLE_KDF=true`, so the Wallet
  starts the pinned `kdf.exe` and passes its startup settings through a
  current-user named pipe. CI fails if the bundle lacks `kdf.exe`.
- [x] Pin SDK `71f6a3b7d81c276318f284f0e73b44bef702858b`, the merge of SDK #472
  on `release-0.10.0` and the head of [SDK RC #464](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/464).
  #3674 had pinned `86cbb3e2` from the SDK #472 branch. The merge adds the fix
  that keeps the local event stream off any system proxy, and a test change.
- [x] Pin SDK `de4e006d6be8541832e8004c9b8b1ca1671b9961`, the merge of
  [SDK #476](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/476) on `release-0.10.0`.
  It carries the KDF preview `887a3c24` from `temp-preview/dev-lifi-utxo-tron`,
  with the seven archive digests and the macOS `native-v2` archive.
- [x] Carry the bundled versus active coins readout from
  [Wallet #3670](https://github.com/GLEECBTC/gleec-wallet/pull/3670) (dev squash
  `c5cdeb40`) and the agent rule that KDF is read-only
  ([Wallet #3675](https://github.com/GLEECBTC/gleec-wallet/pull/3675)) as fresh commits.
- [x] Leave KDF #52 out of 0.11.0. Its Windows DLL startup and shutdown changes
  were reverted in KDF `dev` by [KDF #53](https://github.com/GLEECBTC/kdf-internal/pull/53).
  The Wallet no longer loads the DLL on Windows, so the DLL fix tracked in
  [KDF #51](https://github.com/GLEECBTC/kdf-internal/issues/51) doesn't gate this release.
- [x] Carry the Swap entry fix from [Wallet #3683](https://github.com/GLEECBTC/gleec-wallet/pull/3683)
  as a fresh commit. The coin page and the wallet home's long-press sheet offer
  Swap for wallet-only coins a route takes, such as TRX and USDT-TRC20, as the
  Swap form already does.
- [x] Pin SDK `79c0857be9daee37fa0c13e63d73d3b9c2263e92`, the merge of
  [SDK #478](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/478) on `release-0.10.0`.
  It carries KDF `e4003149` on kdf-internal `dev`, built by KDF's [Release builds run](https://github.com/GLEECBTC/kdf-internal/actions/runs/48615219629),
  with the seven archive digests. The archives come from devbuilds.gleec.com,
  with nebula.decker.im as the fallback; the SDK no longer lists the Nitride
  mirror. The repin reached `dev` through
  [Wallet #3695](https://github.com/GLEECBTC/gleec-wallet/pull/3695) and this branch through
  [Wallet #3696](https://github.com/GLEECBTC/gleec-wallet/pull/3696).
- [x] Pin SDK `09d0294a4b6ab44e35a185b5845383399c9f14ac`, the merge of
  [SDK #481](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/481) on `release-0.10.0`.
  It carries KDF's [`v3.3.0-beta` release](https://github.com/GLEECBTC/kdf-internal/releases/tag/v3.3.0-beta) (`bbe81f87` on kdf-internal
  `main`) with the seven archive digests, taken from the `main/` folders of
  devbuilds.gleec.com and nebula.decker.im, and the bundled coins `43c696e9`.
  The repin reached `dev` through
  [Wallet #3697](https://github.com/GLEECBTC/gleec-wallet/pull/3697) and this branch through
  [Wallet #3698](https://github.com/GLEECBTC/gleec-wallet/pull/3698).
- [x] Pin SDK `c8dc3a101ccc0ff798002404cc6208c06daccff6`, the merge of
  [SDK #492](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/492) on `release-0.10.0`.
  It merges SDK `dev` `41644de2` into the release line and keeps its Windows
  executable engine, KDF `v3.3.0-beta` (`bbe81f87`) and the bundled coins
  `43c696e9`. Before it, the line took the device vault from
  [SDK #486](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/486) and flutter-action v2.24.0 from
  [SDK #484](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/484). The pin reached this branch with the
  17 December merge of `dev`, which also changes the wallet lockfile:
  flutter_inappwebview 6.2.0-beta.3 from
  [Wallet #3715](https://github.com/GLEECBTC/gleec-wallet/pull/3715) and `komodo_device_vault` from
  [Wallet #3722](https://github.com/GLEECBTC/gleec-wallet/pull/3722).
- [x] Pin SDK `ed341545ad19fab69ecd072cf84afa7397cda4ae`, SDK `main` after
  [SDK RC #464](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/464) merged on 24 December, tagged
  [`komodo_defi_sdk-v0.10.0`](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/releases/tag/komodo_defi_sdk-v0.10.0).
  Only Markdown files differ from `c8dc3a10`, so the KDF, coins and package
  versions and the wallet lockfile are unchanged.
- [ ] Repeat the Windows close and startup checks with the executable engine and
  the release defines, including on the NVIDIA host. The 4 December results
  cover the DLL only. [Windows evidence](AUTH_WINDOWS_VALIDATION.md)

## Official input freeze

- [x] Qualify the official equivalent KDF release after Bitcoin/TRON routes
  land. Check that the release engine includes Solana, production EVM LI.FI and
  Bitcoin/TRON LI.FI behavior. Verify the official source revision and build,
  all seven archive hashes and contents, and matching engine markers on each
  platform. [KDF #35](https://github.com/GLEECBTC/kdf-internal/pull/35) · [KDF #49](https://github.com/GLEECBTC/kdf-internal/pull/49)
  - Source: the `v3.3.0-beta` release `bbe81f87` on kdf-internal `main` is
    `dev` at `e4003149`, which has KDF #35 and #49 merged, plus the release's
    changelog, `Cargo.lock` and version. Apart from those three files and
    KDF's two build workflow files, its tree is identical to the tested
    preview `887a3c24`.
  - Build: KDF published the [`v3.3.0-beta` release](https://github.com/GLEECBTC/kdf-internal/releases/tag/v3.3.0-beta) on 11 December
    with the seven archives. The `dev` build `e4003149` before it came from
    KDF's [Release builds run](https://github.com/GLEECBTC/kdf-internal/actions/runs/48615219629) on 10 December.
  - Archives: all seven match the release's asset digests and their `.sha256`
    files, on devbuilds.gleec.com and nebula.decker.im alike. macOS is
    `native-v2` (universal `kdf` and `libkdflib.dylib`, `@rpath` install name),
    Linux `native-v1`, and Windows holds only `kdf.exe` and `kdflib.dll`.
  - Markers: all ten binaries report `3.3.0-beta_bbe81f8`.
  - Behavior: the LI.FI quote smoke passed on the macOS engine with the
    `43c696e9` catalog (ETH-ARB20 and ETH-BASE to USDC). Bitcoin/TRON routes and Solana weren't exercised on this
    build; the funded rounds still cover them.
- [x] Carry the published catalog `b4e3fbfb`, with wallet-only SOL and
  USDC-SOL, plus the testnet assets TESTSOL, TESTUSDC-TESTSOL and MARTY.
  The preview manifest records the generated file hashes. [SDK #463](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/463)
- [x] Roll the bundled catalog to `43c696e9`, coins master on 14 December.
  It lists MEOWS and PEPEW, removes EMC2, delists FLUX and keeps only TRX
  nodes that serve the TRON HTTP API; no coin config gains a new key. The
  SDK's provider parses 752 of 788 coins, leaving out the same 36 as at
  `b4e3fbfb`. The input manifest records the new file hashes.
  [SDK #481](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/481)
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
  - Done on 11 December: both SDK manifests
    ([SDK #477](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/477),
    [SDK #478](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/478)),
    the app repin into `dev` and its carry here, and the Solana constants.
    Repeated on 14 December for `v3.3.0-beta`
    ([SDK #480](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/480),
    [SDK #481](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/481)).
    On 24 December the SDK was promoted to `main` (`ed341545`) and tagged, and
    this branch was repinned to it. The app repin wasn't squashed into `dev`:
    `dev` pins SDK `dev` `386f4099`, which has
    [SDK #495](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/495), and SDK `main` doesn't.
    Still open: the history disposition.
- [ ] Replace the preview input record with final source, package, archive and
  catalog evidence, and rerun the gates on the repinned head. Verify the
  released SDK pin and KDF guard, sealed app build provenance, and hosted
  preview source identity with the legal availability bypass off. Reconfirm
  production LI.FI and GasFree TRON configuration in every build.
- [ ] Build the Windows release with `--dart-define=GLEEC_WINDOWS_EXECUTABLE_KDF=true`
  and check that the bundle holds `kdf.exe` from the official archive. Without
  the define the Wallet loads `kdflib.dll` instead, the setup that failed the
  4 December close checks.

## Feature gates

The [production build](RELEASE_0.11.0_PRODUCTION_BUILD.md) opens every gate
the release can support. Native passkey reuse on Android, iPhone, iPad and Mac
needs the site association first. Passkey backup needs a backup domain.

- [x] Put the Play app signing key's SHA-256 in `web/.well-known/assetlinks.json`
  on [#3678](https://github.com/GLEECBTC/gleec-wallet/pull/3678). It was read
  on 8 December from GleecDEX 0.10.0 installed from Google Play.
- [x] Squash #3678 (the Android asset links and the macOS entitlement) into
  `dev` (`5379373e`) and carry it here as a fresh commit. CI signs no macOS
  build, so this didn't wait for the Apple profiles.
- [ ] Before any signed build, enable Associated Domains on the
  `com.GleecDEX.wallet` App ID and regenerate the iOS App Store, macOS
  Developer ID and macOS development profiles. iOS needs this whatever the
  gates: its entitlements claim `webcredentials:dex.gleec.com` since #3612.
- [ ] Deploy the web app from the tagged `main` commit. Check that
  `tool/verify_web_deploy.sh https://dex.gleec.com` passes and that Google's
  and Apple's caches show both association files.
- [ ] Run [round 6](AUTH_RELEASE_GATES.md#6-native-reuse-of-a-web-passkey--signed-builds)
  on signed Android, iOS and macOS builds made with
  `WALLET_EXISTING_PASSKEY_ENABLED=true`, and on Windows and Linux. Rebuild a
  platform that fails with its gate closed, and take it out of the passkey
  reuse line in the release notes and `CHANGELOG.md`.
- [ ] Passkey backup: register a backup domain outside `gleec.com`, deploy
  `hosting/passkey-backup/` for it, add its `webcredentials` entitlement on iOS
  and macOS, build with `WALLET_BACKUP_RP_ID`, and run round 7's backup steps.
  Without a domain, backups stay off: then drop "Configured builds can also
  create and restore encrypted passkey backups" from the release notes and
  `CHANGELOG.md`.
- [x] Leave Google Drive backups out of 0.11.0. No Google OAuth integration is
  registered for Drive's app-data folder.

Solana SPL Max and Token-2022 can't open in this release: production builds
ignore both defines while the pinned engine has open withdrawal defects.

## Distribution qualification

- [ ] Before the next candidate reaches testers, run the [signed-device smoke
  run](RELEASE_SIGNED_DEVICE_SMOKE.md) on the builds they will get, and again
  on the final build if anything changed. A failure, or an item left not
  covered on a signed device, blocks the release.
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
  build-number continuity with the last submitted artifact. The release owner
  promotes the approved branch via a merge commit and tags the verified main
  SHA before distribution.
