# Windows authentication release gate

## Windows x64 release evidence

The reported 4 December 2026 run used Windows 11 x64 build `26300.9974`,
a GeForce RTX 5090 and NVIDIA Studio driver `621.40`.

| Component | Tested revision |
| --- | --- |
| Wallet `dev` | `0fd4813ac` |
| SDK | `77ac019d62a7155fa1ef866869cfc589f0e9199b` |
| KDF | `fd8249c904ae1c75d66fce1c1e361686f13d723c` |

| Check | Result | Observation |
| --- | --- | --- |
| Windows x64 release packaging | **PASS** | The release built with the checksum-verified `kdflib.dll`. |
| KDF startup and wallet lifecycle with P2P enabled and a loopback peer | **PASS** | Launched from a different working directory, the isolated Flutter runner loaded the DLL from beside its executable. KDF reached RPC-ready, created a disposable wallet, stopped, and reopened the wallet with the same identity. |
| Direct3D 11 smoke test | **PASS** | The two-minute test verified 3,881 readbacks. Windows logged zero new GPU timeouts during the test. |
| KDF lifecycle during Direct3D rendering | **PASS** | A separate KDF lifecycle probe passed with Direct3D rendering active in the same process. |

Full wallet UI, live balances and Windows Hello were outside this run. NVIDIA
driver attribution remains unverified.

## Open triage

Use the [NVIDIA validation prompt](WINDOWS_NVIDIA_VALIDATION_PROMPT.md) to
run the Windows follow-up.

### KDF startup before wallet creation with P2P disabled

**KDF ownership fix required.** Starting with no wallet and P2P disabled
panicked before RPC became ready. The Rust worker reported `ffi_handle … is dead`.

In the pinned source, `mm2_main` passes only a numeric context handle to
the `lp_run` thread. The caller can drop its strong `MmArc` before the worker
upgrades the weak reference. The error shows that the upgrade failed.
The P2P-enabled path captures a strong reference in the swarm callback. The
Unix signal task also retains a strong reference on macOS and Linux and is
compiled out on Windows. These sources of ownership can hide the race in other
configurations.
[Native worker](https://github.com/GLEECBTC/kdf-internal/blob/fd8249c904ae1c75d66fce1c1e361686f13d723c/mm2src/mm2_bin_lib/src/mm2_native_lib.rs#L96-L138) ·
[Handle lookup](https://github.com/GLEECBTC/kdf-internal/blob/fd8249c904ae1c75d66fce1c1e361686f13d723c/mm2src/mm2_core/src/mm_ctx.rs#L772-L815) ·
[P2P initialization](https://github.com/GLEECBTC/kdf-internal/blob/fd8249c904ae1c75d66fce1c1e361686f13d723c/mm2src/mm2_main/src/lp_native_dex.rs#L552-L591) ·
[Signal-task platform guard](https://github.com/GLEECBTC/kdf-internal/blob/fd8249c904ae1c75d66fce1c1e361686f13d723c/mm2src/mm2_main/src/mm2.rs#L201-L213).

The KDF fix is to move the strong `MmArc` returned by `lp_main` into the native
worker and pass it directly to `lp_run`. Wrap that worker closure in
`AssertUnwindSafe` at the existing panic boundary. Keep the FFI handle for
status and stop callers. The SDK's standard no-auth startup enables P2P. The
checked-in DLL pin still contains the weak handoff.
[SDK no-auth startup configuration](https://github.com/GLEECBTC/komodo-defi-sdk-flutter/blob/77ac019d62a7155fa1ef866869cfc589f0e9199b/packages/komodo_defi_framework/lib/src/config/kdf_startup_config.dart#L222-L268).

Run the pinned and candidate Windows x64 DLLs in a native host with a fresh
temporary data directory for each cold start. Test with P2P off and with P2P on
using the loopback peer. Record the `mm2_main` return code, status transitions,
first successful `version` RPC, and stop result. Require RPC-ready and a clean
stop/restart on the candidate in both modes. Repeat the disposable-wallet
identity check as a regression control and exercise the full Wallet's standard
onboarding from a clean profile.

### Flutter runner crash on normal window close

**Wallet cleanup corrected in source. Windows runtime retest pending.** After
the isolated runner rendered a frame, normal window close crashed in both runs.

| Runner configuration | Observed on close |
| --- | --- |
| KDF unloaded | `0xC0000005` access violation in `flutter_windows.dll` |
| KDF enabled | Wallet checks completed before the process exited with `0xC0000409` |

On the full Wallet Windows path, `flutter_window_close` 1.3.0 called
`DestroyWindow` from a Flutter method-call handler and replied after native
teardown. Wallet now handles Flutter's cancelable exit request. Close
notifications also route through that request when another window is open.
Wallet presents one confirmation and waits for SDK disposal before allowing
exit. The runner then leaves the message loop and tears down the channels and
controller while the host window and COM are still live. The teardown is
idempotent and a late font-change message cannot dispatch through a missing
controller.

Rebuild with the same Flutter engine and test on the reported NVIDIA PC. Start
with the isolated runner with KDF unloaded. Repeat with KDF active, and with
KDF explicitly stopped before close. On the full release Wallet, verify cancel
keeps the window usable, confirm exits with code zero, and reopen the same test
wallet. Repeat with the in-app browser open. If any close still crashes, capture
the module and offset, symbolized stacks and exception parameters. The first
parameter of `0xC0000409` gives the
fail-fast reason. Compare a stock runner using the same engine and a second
driver or adapter to investigate the remaining crashes.
[Access violation reference](https://learn.microsoft.com/en-us/shows/inside/c0000005) ·
[Fail-fast reference](https://learn.microsoft.com/en-us/cpp/intrinsics/fastfail?view=msvc-170).

## Follow-up validation

- The updated Windows runner compiled with `/W4 /WX /std:c++20` against the
  current worktree's Flutter 3.41.4 and against the tested `dev` baseline's
  Flutter 3.50.0. Both x64 harnesses linked against the Windows SDK.
- Three close widget regressions passed in Flutter's test engine on macOS with
  both Flutter versions, including the path with multiple native windows.
- Eighteen SDK startup configuration and native library path checks passed
  against the pinned SDK.
- The ten packaging checks passed, and the production CMake guard accepted the
  original DLL from the checksum-verified Windows x64 archive.
- A local Rust ownership test held the worker until the caller dropped its
  reference. The weak reference expired. Moving ownership into the worker retained
  the context until worker exit. The replacement DLL still needs Windows
  startup and restart validation.
- The full Wallet unit suite stopped during setup for `clean Windows extraction
  verifies the approved DLL before build` because the sandbox denied the
  fixture's loopback listener.

## Implemented and checked locally

The credential vault uses user-scoped DPAPI. Windows Hello supplies a separate
application authorization check; this is **not Hello-bound decryption**. A
correct Windows account can use DPAPI independently of Hello. The envelope
authenticates its immutable credential key, protection policy and revision.

The desktop Hello ceremony is bound to the app window. Capabilities report
authentication unavailable when that interop or the user's configured device
method is unavailable. Cancellation, session locking and record replacement
revoke pending results and deletion grants. Password-manager saving currently
reports unavailable on Windows rather than silently creating another credential
copy. [Microsoft desktop verification API](https://learn.microsoft.com/en-us/windows/win32/api/userconsentverifierinterop/nf-userconsentverifierinterop-iuserconsentverifierinterop-requestverificationforwindowasync),
[DPAPI contract](https://learn.microsoft.com/en-us/windows/win32/api/dpapi/nf-dpapi-cryptprotectdata).

Validation on 2026-11-08 used clang-cl 23.1.4, the cached Windows SDK 10.0.26100,
MSVC 14.44 CRT headers/import libraries, LLVM lld-link from Rust 1.95, and Flutter
3.41.4's actual C++ wrapper sources. No Windows API was mocked for compilation
or linking.

- The production credential channel and FlutterWindow integration compile to
  Windows x64 objects with `/W4 /WX /std:c++20`.
- A standalone x64 PE harness links against real DPAPI, WinRT and WTS imports.
  It supplies an in-memory Flutter messenger and uses Flutter's actual codec
  and ReplyManager implementation. It is not a complete Flutter application.
- Compilation found an ambiguous ABI/C++-WinRT `AsyncStatus` name; the channel
  now uses a distinct projected enum alias. The runner requests C++20 to avoid
  obsolete experimental coroutine headers.
- The installed pinned `kdflib.dll` is an x64 PE DLL and exports `mm2_main`,
  `mm2_main_status` and `mm2_stop`. Its full runtime-set digest matches the
  immutable manifest/provenance marker.
- The SDK now resolves that DLL only beside the application executable. It
  previously returned no Windows library candidates. Missing or incompatible
  libraries fail safely; credential-bearing executable argument transport is
  never restored.
- Windows CMake rejects missing DLLs, wrong commits/checksums, changed or extra
  runtime files, invalid/truncated PE files, ARM64 DLLs in this x64 distribution,
  and executable images disguised as DLLs. Ten synthetic packaging cases pass,
  including rejection of an ARM64 app paired with the x64 library.

The November checks covered compilation, linking and artifact verification on
macOS. Historical SDK comments about crashes on NVIDIA motivated the December
KDF startup check on an NVIDIA-equipped PC.

## Repeatable automated checks

Use explicitly supplied toolchains; the script downloads nothing and contains
no machine-specific defaults:

```sh
python3 windows/runner/test/check_windows_vault.py \
  --flutter-sdk /path/to/flutter-3.41.4 \
  --xwin-sdk /path/to/cargo-xwin/xwin \
  --compiler /path/to/clang-cl \
  --linker /path/to/lld-link \
  --output /path/to/temporary-validation-output
```

The script compiles the channel and runner and links two Windows x64 tests.
On a Windows host, pass `--run` or execute the test binaries directly.

| Test binary | Coverage |
| --- | --- |
| `credential_vault_envelope_test.exe` | DPAPI round trips, wallet/policy/revision binding, tampering, atomic persistence, and channel teardown/lock-message routing. |
| `win32_window_close_test.exe` | Real Win32 messages and windows for normal close, direct `DestroyWindow`, and failed startup. Flutter's DPI query is fixed in the test. |

The Dart regressions in `test_units/sdk/window_close_handler_test.dart` cover
cancel, repeated close requests, approval after engine disposal and forwarding a
native close when another window is open. The app unit suite includes them.

SDK package checks (set `GLEEC_CMAKE` if CMake is not on PATH):

```sh
flutter test --no-pub test/operations/native_library_paths_test.dart \
  test/operations/windows_library_packaging_test.dart
```

Run from `sdk/packages/komodo_defi_framework`. A missing CMake executable is
reported as a skipped packaging check, never counted as runtime validation.
The production packaging guard can also run independently:

```sh
cmake -DKDF_FRAMEWORK_DIR=/path/to/komodo_defi_framework \
  -P /path/to/komodo_defi_framework/windows/validate_native_library.cmake
```

## Remaining Windows host/device checks

Provide a Windows 11 **x64** PC with Windows Hello PIN configured and, for the
biometric checks, a working fingerprint reader or Hello camera. Use a disposable
unfunded wallet and keep its recovery phrase private. A second disposable Windows
account is needed for the DPAPI isolation check. Use the December NVIDIA
configuration for the crash follow-up where available.

1. Build the complete app with the Flutter version in `.fvmrc`, Visual Studio
   2022's Desktop C++ workload and Windows SDK 10.0.26100. Run `flutter build windows --release`
   after the repository's normal dependency/assets setup. Verify the packaged
   directory includes `kdflib.dll`, then launch the complete Wallet UI from a
   different working directory. Create and reopen an unfunded wallet, check
   live balance loading, and close the window normally. Record OS/build,
   GPU/driver, app commit and the process exit result.
2. Exercise enrollment and return with biometrics and PIN, cancellation,
   repeated incorrect attempts/lockout, and unavailable/unconfigured Hello.
   Return must use the last successful immutable wallet with at most one
   automatic challenge. Cancellation must leave manual unlock and switching
   usable. Declining new enrollment must accurately retain the initial
   unprotected application state.
3. Unlock, press **Win+L**, then return: the app must require fresh unlock
   immediately. Also test ordinary 29/31-second app background returns and
   immediate-lock settings. Lock or switch wallets while a Hello prompt is
   pending; the late completion must not reopen or authorize the wrong wallet.
4. Confirm generated-password phrase backup/export/password change/deletion
   require fresh configured authorization without asking for an unknown
   password. Cancel each action. Prepare deletion, then cancel/lock/wait over
   60 seconds/change the record; the old grant must fail. Successful deletion
   must not prompt again after engine destruction; failed cleanup must remain
   visible and retryable. Verify explicit sign-out remains signed out after
   restarting the app.
5. Run the native harness under the first Windows account. For cross-account
   validation, create a **synthetic** probe with
   `credential_vault_envelope_test.exe --write-account-probe <shared-path>`.
   Under the second account, run
   `credential_vault_envelope_test.exe --verify-foreign-account <shared-path>`;
   it must report that decryption failed. Remove the probe afterward. This
   checks account isolation, not resistance to malware in the original account.
6. Change/remove Hello enrollment and exercise canceled/failed OS verification,
   restart and reinstall. Existing wallet data must survive failed unlock;
   a verified existing password or independently backed-up phrase remains the
   recovery path. Inspect synthetic canaries in process arguments, diagnostics,
   support exports and app-data files; credentials must not appear as plaintext.

Report each case as pass/fail with the OS/build and reproducible steps, without
attaching passwords, phrases, plaintext credential records or PRF output.
