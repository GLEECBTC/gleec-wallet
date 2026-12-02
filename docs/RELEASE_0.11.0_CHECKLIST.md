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
- [x] Keep `WALLET_EXISTING_PASSKEY_ENABLED`, `WALLET_MOVE_ENABLED` and
  `WALLET_PASSKEY_BACKUP_ENABLED` at their default `false`. Signed-platform and
  domain/provider checks for later enablement are in [the authentication release gates](AUTH_RELEASE_GATES.md).
- [ ] Record the initial draft PR head, hosted Flutter units, code guidelines,
  Chrome and Safari, web preview identity and mobile/desktop build jobs on the PR.
  PR #3657's checks qualify that dev change only. [Wallet #3657](https://github.com/GLEECBTC/gleec-wallet/pull/3657)

The initial RC uses `charl-temp/solana-combined` at `fd8249c9` for preview. The
[KDF release guard](../.github/workflows/kdf-pin-releasable.yml) is expected to
fail on that pin, and remains required for promotion. Wallet SDK ancestry can
pass because the preview SDK pin is on SDK `dev`.

## Official input freeze

- [ ] Qualify the official equivalent KDF release after Bitcoin/TRON routes
  land. Check that the release engine includes Solana, production EVM LI.FI and
  Bitcoin/TRON LI.FI behavior. Verify the official source revision and build,
  all seven archive hashes and contents, and matching engine markers on each
  platform. [KDF #35](https://github.com/GLEECBTC/kdf-internal/pull/35) · [KDF #49](https://github.com/GLEECBTC/kdf-internal/pull/49)
- [ ] Confirm the generated production catalog contains `SOL` and `USDC-SOL`,
  with the intended wallet-only and network metadata. Pin the verified catalog
  in the SDK, record file and icon hashes, and test with updates both available
  and offline on first start. The initial candidate still bundles `cc8249e8`.
  [Solana catalog integration](SOLANA_INTEGRATION.md) · [Coins #2103](https://github.com/GLEECBTC/coins/pull/2103)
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
  build-number continuity with the last submitted artifact. The release owner
  promotes the approved branch via a merge commit and tags the verified main
  SHA before distribution.
