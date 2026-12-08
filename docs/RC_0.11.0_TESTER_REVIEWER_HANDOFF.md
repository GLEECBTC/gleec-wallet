# Gleec Wallet 0.11.0 RC: tester and reviewer handoff

Updated 7 December 2026. The candidate is ready for code review. Promotion to
`main` waits for review and for the gates under "Before promotion". The release
owner requests reviews; this document doesn't.

## Review entry points and identity

| Component | Review / pinned input |
| --- | --- |
| App 0.11.0+0 | [Release PR #3659][#3659], `main...release-0.11.0` |
| Exact head | The latest RC record on #3659 gives the head, GitHub's test merge and their tree. Review that head. |
| SDK 0.10.0 | [SDK RC #464][SDK #464], `main...release-0.10.0` |
| SDK gitlink | `de4e006d6be8541832e8004c9b8b1ca1671b9961`, the head of SDK `release-0.10.0`: the KDF preview carry from [SDK #476] merged onto `71f6a3b7`, which merged the SDK RC `595f96a6` from [SDK #470] with the Windows executable engine from [SDK #472] |
| KDF | Preview `887a3c24810d1fcf54a7463da5d231d80742836d` from `temp-preview/dev-lifi-utxo-tron`: kdf-internal `dev` with KDF PR 49 merged in. The official release build is still to come. |
| Bundled coins | `b4e3fbfb0d3071a3045ef6bd7d45af6569d5955e`; runtime updates enabled |
| Toolchain | Flutter 3.50.0, Dart 3.14.0 |
| Inputs | The [input manifest](RELEASE_0.11.0_INPUTS.json), with archive, catalog and lockfile hashes |

The preview's `rc-test-build.json` records its app and SDK commits, JavaScript
hash, KDF configuration hash and Actions run. Record that identity with every
report and compare it with the release PR head. A version number alone isn't
enough.

## What changed since the 4 December lock

The [4 December RC record][rc-record] covers head `6f8d0efd`. Since then:

- [Wallet #3674][#3674] brought the Windows runner and WebView2 shutdown fixes
  and the Wallet-owned Windows engine. On Windows the Wallet starts the pinned
  `kdf.exe` as its own process and passes its startup settings through a
  current-user named pipe, instead of loading `kdflib.dll`. The release build
  turns this on with `--dart-define=GLEEC_WINDOWS_EXECUTABLE_KDF=true`. Without
  the define the Wallet loads the DLL.
- The SDK gitlink moved from `86cbb3e2`, the SDK #472 branch commit #3674
  pinned, to `71f6a3b7`, the merge of SDK #472. The merge adds a fix that keeps
  the local event stream's authenticated requests off any system proxy and
  stops them following redirects, plus a test change. The SDK package versions
  and the Wallet lockfile are unchanged.
- The KDF preview moved from `fd8249c9` to `887a3c24`, through [SDK #476]
  (SDK `de4e006d`). The new preview is kdf-internal `dev` with KDF PR 49 merged
  in. It adds KDF PR 18 (concurrent HD scans and EVM/TRON RPCs with rate-limit
  backoff) and PR 49's newer Bitcoin fixes. The library's startup code and the
  Solana withdrawal and activation sources are unchanged. macOS now uses the
  `native-v2` archive.
- [Wallet #3670][#3670] shows the commit built into the app as Bundled, and the
  commit in use as Active, in Settings > Coin Assets.
- `AGENTS.md` now says KDF is read-only for agents, and `CLAUDE.md` imports it
  ([Wallet #3675][#3675]).
- [Wallet #3683][#3683] offers Swap on the coin page and in the wallet home's
  long-press sheet for wallet-only coins a route takes, such as TRX and
  USDT-TRC20. Before, only the Swap form offered them.
- The release notes, changelog, checklist, input manifest and Windows records
  describe these changes.
- KDF #52, which changed the Windows DLL's startup and shutdown, is not part of
  0.11.0. It was reverted in KDF `dev` by [KDF #53]. The Wallet no longer loads
  the DLL on Windows, so the DLL issue, [KDF #51], doesn't gate this release.

## Where to look

The PR changes more than 1,000 files against `main`. These areas carry the
most risk, so give them the most time:

1. **Wallet secrets and unlock.** One-step creation with a generated password,
   device unlock, passkeys, the automatic lock and the cover shown when you
   leave the app ([#3612], [#3636], [#3637], [#3642]). Check what is stored
   where, and that every way back into the wallet asks for the unlock.
2. **Encrypted wallet files.** The Argon2id and AES-256-GCM export, old-format
   import, and the wallet type stored in the file ([#3625], [#3645]).
3. **Moving data.** The iOS backup exclusion and the deletion of old export
   copies ([#3626], [SDK #456]), the Windows and Linux move out of Documents
   and its rollback ([#3631], [SDK #458]), and the phone-to-phone move and
   passkey backup ([#3624], [#3660]).
4. **Engine lifecycle.** macOS and Linux load the engine in the app process
   ([SDK #448]). Windows runs `kdf.exe` with the named-pipe handoff and bounded
   shutdown waits ([SDK #472], [#3674]). Check that credentials never reach a
   command line, a log or a pipe other users can open, and that closing the app
   leaves no process or port behind.
5. **Solana.** Sends, fees and token-account deposits, the memo limit,
   uncertain sends and the wallet-only mainnet policy ([#3611], [#3635],
   [#3655], [SDK #463]).
6. **Swap.** Bitcoin and TRON routes through LI.FI ([#3654]), quote selection
   ([#3661]), Max ([#3638], [#3652]) and swap progress ([#3615], [#3640]).

For a systematic pass over the whole diff, follow the
[full-diff review prompt](SDK_APP_FULL_DIFF_REVIEW_PROMPT.md). It was written
for 0.10.0, so use this candidate's ranges: `main...release-0.11.0` in the
Wallet, and `main...release-0.10.0` in the SDK, which is SDK RC #464. Record
the files you actually reviewed and the open findings. Don't turn the checklist
into an approval claim.

## Validation on record

- **Head `6f8d0efd`, 4 December:** 19 of 20 hosted checks green, browser
  acceptance 6/6 on the preview, iOS device exports present, the macOS
  universal KDF with lifecycle 8/8 on both architectures, and an Android
  emulator round. [RC record][rc-record]
- **#3674's head `3f163c44`:** every required check passed, along with all
  mobile and desktop builds, Wallet and SDK units, HD and Legacy replay, both
  browser integrations and the dependency scans.
- **#3670's head `cc2c66e5`:** all 16 hosted checks that ran passed. Its new
  tests cover the mislabelled commit (QA finding F2).
- **The final head** gets its own RC record on #3659 once its checks finish.
  Pending or running jobs are not passes.

`kdf_pin_releasable` passes on the preview KDF `887a3c24`. The check rejects
only the `local/` and `charl-temp/` labels, and this preview uses
`temp-preview/`. The pass doesn't make it a release engine: KDF PR 49 is still
unmerged, and promotion still waits for the official KDF build.

## Owner-authorized exceptions

None of the merges that built this candidate had an independent approval. Each
was merged from the owner's account with the review bypass. Review them with
the rest of the candidate.

- Into `release-0.11.0`: [#3662], [#3663], [#3665], [#3668], [#3669], [#3674]
  and the 7 December review-prep carry.
- Into `dev`, then carried to the release: [#3660], [#3661], [#3664], [#3666],
  [#3667], [#3670] and [#3675]. The fix from [#3672] reached the release
  through #3674.
- Into SDK `release-0.10.0`: [SDK #466], [SDK #469], [SDK #470] and
  [SDK #472]. SDK #472 had only an automated Codex review comment.

## Open at hand-over

These have no recorded results yet. Report them as open, not as passes.

- Windows: the close and startup checks with `kdf.exe` and the release
  defines, including on the NVIDIA host ([Windows records](AUTH_WINDOWS_VALIDATION.md));
  Windows Hello; and passkey reuse on Windows and Linux.
- Devnet swaps and recovery, physical phone-to-phone moves and passkey backup.
- macOS GUI and iOS device runs, and the physical Android Keystore.

## Before promotion

The [release checklist](RELEASE_0.11.0_CHECKLIST.md) has the full list. In order:

1. Qualify the official KDF. It must include Solana, production EVM LI.FI and
   Bitcoin/TRON LI.FI ([KDF #49]). Verify its source, build and all seven
   archive hashes.
2. Promote the SDK first, repin the Wallet to SDK `main`, update
   `SolanaBuildConfig.productionEngineCommit` and requalify.
   `kdf_pin_releasable` must then pass.
3. Build Windows with `--dart-define=GLEEC_WINDOWS_EXECUTABLE_KDF=true` and
   check that the bundle holds `kdf.exe` from the official archive.
4. Run the funded swap round, the Solana sends, and the signed install and
   0.10.0 upgrade rounds. Record the signed packages, detached signatures and a
   signed `SHA256SUMS`.
5. Merge #3659 into `main` with a merge commit after an independent approval,
   then tag the verified `main` commit.

## Changing the frozen branch

Only verified blockers change `release-0.11.0`. Squash the focused fix into
`dev`, carry only that change to the release as fresh commits in a focused PR,
and repeat the affected checks. Never merge `dev` into the release branch.

## Report a finding

Include the preview or run, the full app and SDK commits, the platform or
browser, the profile type, the network and token contract, the steps, the
expected and actual behavior, the impact, and whether any approval or payment
was submitted. Name the exact failing test or blocked dependency. Keep seeds,
keys, wallet databases, private balances and receipts out of public reports.

[rc-record]: https://github.com/GLEECBTC/gleec-wallet/pull/3659#issuecomment-7405086672
[#3611]: https://github.com/GLEECBTC/gleec-wallet/pull/3611
[#3612]: https://github.com/GLEECBTC/gleec-wallet/pull/3612
[#3615]: https://github.com/GLEECBTC/gleec-wallet/pull/3615
[#3624]: https://github.com/GLEECBTC/gleec-wallet/pull/3624
[#3625]: https://github.com/GLEECBTC/gleec-wallet/pull/3625
[#3626]: https://github.com/GLEECBTC/gleec-wallet/pull/3626
[#3631]: https://github.com/GLEECBTC/gleec-wallet/pull/3631
[#3635]: https://github.com/GLEECBTC/gleec-wallet/pull/3635
[#3636]: https://github.com/GLEECBTC/gleec-wallet/pull/3636
[#3637]: https://github.com/GLEECBTC/gleec-wallet/pull/3637
[#3638]: https://github.com/GLEECBTC/gleec-wallet/pull/3638
[#3640]: https://github.com/GLEECBTC/gleec-wallet/pull/3640
[#3642]: https://github.com/GLEECBTC/gleec-wallet/pull/3642
[#3645]: https://github.com/GLEECBTC/gleec-wallet/pull/3645
[#3652]: https://github.com/GLEECBTC/gleec-wallet/pull/3652
[#3654]: https://github.com/GLEECBTC/gleec-wallet/pull/3654
[#3655]: https://github.com/GLEECBTC/gleec-wallet/pull/3655
[#3659]: https://github.com/GLEECBTC/gleec-wallet/pull/3659
[#3660]: https://github.com/GLEECBTC/gleec-wallet/pull/3660
[#3661]: https://github.com/GLEECBTC/gleec-wallet/pull/3661
[#3662]: https://github.com/GLEECBTC/gleec-wallet/pull/3662
[#3663]: https://github.com/GLEECBTC/gleec-wallet/pull/3663
[#3664]: https://github.com/GLEECBTC/gleec-wallet/pull/3664
[#3665]: https://github.com/GLEECBTC/gleec-wallet/pull/3665
[#3666]: https://github.com/GLEECBTC/gleec-wallet/pull/3666
[#3667]: https://github.com/GLEECBTC/gleec-wallet/pull/3667
[#3668]: https://github.com/GLEECBTC/gleec-wallet/pull/3668
[#3669]: https://github.com/GLEECBTC/gleec-wallet/pull/3669
[#3670]: https://github.com/GLEECBTC/gleec-wallet/pull/3670
[#3672]: https://github.com/GLEECBTC/gleec-wallet/pull/3672
[#3674]: https://github.com/GLEECBTC/gleec-wallet/pull/3674
[#3675]: https://github.com/GLEECBTC/gleec-wallet/pull/3675
[#3683]: https://github.com/GLEECBTC/gleec-wallet/pull/3683
[SDK #448]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/448
[SDK #456]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/456
[SDK #458]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/458
[SDK #463]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/463
[SDK #464]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/464
[SDK #466]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/466
[SDK #469]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/469
[SDK #470]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/470
[SDK #472]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/472
[SDK #476]: https://github.com/GLEECBTC/komodo-defi-sdk-flutter/pull/476
[KDF #49]: https://github.com/GLEECBTC/kdf-internal/pull/49
[KDF #51]: https://github.com/GLEECBTC/kdf-internal/issues/51
[KDF #53]: https://github.com/GLEECBTC/kdf-internal/pull/53
